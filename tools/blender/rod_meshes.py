"""29 fishing rod meshes (sculpts 1..17 first, 18..29 added later: Willow Reed Cork Brass Ember Glacier Atlantean Bone Dragonscale Stormforged Starlight Void). Roblox axes: x right, y up, tip at -z, grip at z = +3.

Every rod is 7 studs long (z +3.5 .. -3.5, the size of the start rod made in FishingFx.makeRod), so the hand weld
(rod z +3 on the hand) and the line start (tip at z -3.5) are the same for all of them.
Output: assets/rods/rods.glb, rods.json, preview_rods.png. Each rod is `<id>_body` plus, when it has a glowing
part, `<id>_glow` (make that one Neon in Roblox). Vertex colors only.

Run: "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" -b --python tools/blender/rod_meshes.py
"""
import json
import math
import os

import bmesh
import bpy
import numpy as np
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "rods")
GRIP, TIP = (0, 0, 3), (0, 0, -3.5)
Y, Z = (0, 1, 0), (0, 0, 1)


def H(h):
    return np.array([int(h[i : i + 2], 16) / 255 for i in (1, 3, 5)])


def lin(c):  # sRGB -> linear, so Blender shows the colors we mean
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def unit(v):
    v = np.asarray(v, float)
    return v / max(np.linalg.norm(v), 1e-9)


def sweep(pts, radii, sides=6, caps=(True, True), ref=Y, closed=False):
    """Tube through pts with a radius per point. Returns (verts, faces)."""
    pts = np.asarray(pts, float)
    n = len(pts)
    radii = np.broadcast_to(np.asarray(radii, float), (n,))
    V, F = [], []
    for i in range(n):
        a, b = (pts[(i + 1) % n], pts[i - 1]) if closed else (pts[min(i + 1, n - 1)], pts[max(i - 1, 0)])
        t = unit(a - b)
        n1 = unit(np.cross(t, ref))
        n2 = np.cross(t, n1)
        for s in range(sides):
            ang = 2 * math.pi * s / sides + math.pi / sides
            V.append(pts[i] + radii[i] * (math.cos(ang) * n1 + math.sin(ang) * n2))
    for i in range(n if closed else n - 1):
        j = (i + 1) % n
        for s in range(sides):
            s2 = (s + 1) % sides
            F.append([i * sides + s, j * sides + s, j * sides + s2, i * sides + s2])
    for on, i in ((caps[0], 0), (caps[1], n - 1)):
        if on and not closed:
            V.append(pts[i])
            F += [[i * sides + s, i * sides + (s + 1) % sides, len(V) - 1] for s in range(sides)]
    return np.array(V), F


def blob(c, r, half=None, axis=Z, sides=6, rings=3):
    """Ellipsoid: radius r, half-length `half` along axis."""
    half = half or r
    c, ax = np.asarray(c, float), unit(axis)
    th = np.linspace(0.12, math.pi - 0.12, rings + 2)
    return sweep([c + ax * half * math.cos(t) for t in th], [r * math.sin(t) for t in th], sides, (True, True), ref=Y if abs(ax[1]) < 0.9 else (1, 0, 0))


def cone(base, tip, r, sides=5):
    return sweep([base, tip], [r, 0.004], sides, (True, False), ref=Y if abs(unit(np.subtract(tip, base))[1]) < 0.9 else (1, 0, 0))


def cyl(c, axis, length, r, sides=6):
    c, ax = np.asarray(c, float), unit(axis)
    return sweep([c - ax * length / 2, c + ax * length / 2], [r, r], sides, ref=Y if abs(ax[1]) < 0.9 else (1, 0, 0))


def box(c, s):
    x, y, z = (np.asarray(s, float) / 2)
    V = np.array([[sx * x, sy * y, sz * z] for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]) + c
    return V, [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]


def ring(c, R, r, sides=4, n=10):
    t = np.linspace(0, 2 * math.pi, n, endpoint=False)
    return sweep([np.add(c, [R * math.cos(a), R * math.sin(a), 0]) for a in t], r, sides, closed=True, ref=Z)


def helix(z0, z1, r0, r1, turns, rad0, rad1, n=22, sides=5, phase=0.0):
    t = np.linspace(0, 1, n)
    pts = [[(r0 + (r1 - r0) * u) * math.cos(phase + turns * 2 * math.pi * u), (r0 + (r1 - r0) * u) * math.sin(phase + turns * 2 * math.pi * u), z0 + (z1 - z0) * u] for u in t]
    return sweep(pts, rad0 + (rad1 - rad0) * t, sides, ref=Z)


class Rod:
    def __init__(self):
        self.parts = {"body": [], "glow": []}

    def add(self, vf, color, part="body"):
        V, F = vf
        self.parts[part].append((V, F, np.tile(H(color) if isinstance(color, str) else color, (len(V), 1))))

    def rad(self, z):  # shaft radius at z
        return 0.15 - 0.105 * (3.5 - z) / 7

    def shaft(self, color, stripes=(), stripe_color=None, r_scale=1.0):
        self.rs = r_scale
        pts = [[0, 0, 3.5 - 7 * k / 6] for k in range(7)]
        self.add(sweep(pts, [self.rad(p[2]) * r_scale for p in pts]), color)
        for z in stripes:
            self.band(z, 0.07, stripe_color)

    def band(self, z, w, color, grow=0.018, part="body"):
        self.add(cyl([0, 0, z], Z, w, self.rad(z) * getattr(self, "rs", 1) + grow), color, part)

    def grip(self, color, collar, knob, bands=0, band_color=None):
        self.add(sweep([[0, 0, 3.35], [0, 0, 1.7]], [0.19, 0.17]), color)
        self.add(cyl([0, 0, 1.65], Z, 0.14, 0.21), collar)
        self.add(blob([0, 0, 3.4], 0.21, 0.14), knob)
        for k in range(bands):
            self.add(cyl([0, 0, 3.0 - 1.15 * k / max(bands, 1)], Z, 0.07, 0.2), band_color or collar)

    def reel(self, r, color, accent, detail, glow=None):
        c = [0, -0.38, 1.0]
        self.add(box([0, -0.2, 1.0], [0.12, 0.2, 0.5]), accent)  # foot
        self.add(cyl(c, (1, 0, 0), 0.26, r, 8), color)
        if detail >= 2:
            for sx in (-1, 1):
                self.add(cyl([sx * 0.15, -0.38, 1.0], (1, 0, 0), 0.05, r * 1.12, 8), accent)
        if detail >= 3:
            self.add(blob([0.2, -0.38, 1.0], r * 0.45, 0.07, (1, 0, 0)), accent)
            self.add(box([0.27, -0.38 - r * 0.6, 1.0], [0.05, r * 1.2, 0.07]), accent)
            self.add(blob([0.27, -0.38 - r * 1.25, 1.0], 0.07), accent)  # crank knob
        else:
            self.add(box([0.2, -0.38 - r * 0.5, 1.0], [0.05, r, 0.06]), accent)
        if detail >= 4 and glow:
            self.add(cyl([0, -0.38, 1.0], (1, 0, 0), 0.31, r * 0.8, 8), glow, "glow")

    def guides(self, n, color, loop=0.095):
        zs = np.linspace(0.2, -3.2, n)
        for z in zs:
            s = self.rad(z)
            self.add(ring([0, -s - loop - 0.01, z], loop * (1 - 0.0 * z), 0.022, 4, 10), color)
            self.add(box([0, -s - 0.02, z], [0.03, 0.05, 0.05]), color)

    def gems(self, zs, color, r=0.1, part="glow", side=1):
        for z in zs:
            self.add(blob([0, self.rad(z) + r * 0.6, z] if side else [0, -self.rad(z) - r * 0.6, z], r, r * 1.3, sides=6, rings=2), color, part)

    def finish(self):
        out = {}
        for part, items in self.parts.items():
            if not items:
                continue
            V, F, C, off = [], [], [], 0
            for v, f, c in items:
                V.append(v)
                C.append(c)
                F += [[i + off for i in face] for face in f]
                off += len(v)
            out[part] = (np.vstack(V), F, np.vstack(C))
        return out


# --- the first 17 rods -----------------------------------------------------------------------------------------------

def twig(b):
    # Same as FishingFx.makeRod: 0.25 x 0.25 x 7 brown beam, a 0.3 x 0.3 x 0.6 yellow tip.
    b.add(box([0, 0, 0], [0.25, 0.25, 7]), "#8B5A2B")
    b.add(box([0, 0, -3.5], [0.3, 0.3, 0.6]), "#FFD23F", "glow")


def bamboo(b):
    b.shaft("#C8B560", stripes=[2.4, 1.2, 0.0, -1.2, -2.4], stripe_color="#7A6A2E")
    b.grip("#6B4A2A", "#8A6A3A", "#6B4A2A", 3, "#E0C98A")
    b.reel(0.2, "#9AA0A6", "#6B6F73", 1)
    b.guides(3, "#555555")
    b.add(blob([0, 0, -3.55], 0.07), "#6B4A2A")


def driftwood(b):
    b.shaft("#9C8A70")
    for z, s in ((-0.4, 1), (-1.6, -1), (-2.7, 1)):
        b.add(blob([0.05 * s, 0.08, z], 0.13, 0.17, sides=6, rings=2), "#6E5F4A")
    b.grip("#7A6A52", "#6E5F4A", "#6E5F4A", 4, "#D9C9A0")
    b.reel(0.22, "#6E5F4A", "#4A3F30", 1)
    b.guides(4, "#444444")
    b.add(cone([0, 0, -3.45], [0.12, 0.1, -3.95], 0.05), "#6E5F4A")
    b.add(cone([0, 0, -3.45], [-0.1, -0.05, -3.85], 0.045), "#8A7A60")


def fiberglass(b):
    b.shaft("#F2F6F8", stripes=[2.5, 1.4, 0.3, -0.8, -1.9, -3.0], stripe_color="#2F7FD1")
    b.grip("#2B2B2B", "#FF8A1F", "#FF8A1F", 3, "#FF8A1F")
    b.reel(0.26, "#FF8A1F", "#C9D1D6", 2)
    b.guides(5, "#C9D1D6")
    b.add(blob([0, 0, -3.55], 0.09), "#FF8A1F")


def seaglass(b):
    b.shaft("#5EC9B0", stripes=[0.8, -0.6, -2.0], stripe_color="#E8F7F2")
    b.grip("#2E6F63", "#E8F7F2", "#BFE9DE", 3, "#9FE3CF")
    b.reel(0.27, "#3A8F82", "#BFE9DE", 2)
    b.guides(5, "#BFE9DE")
    b.gems([-0.3, -1.5, -2.7], "#9FFFE0", 0.1)
    b.add(blob([0, 0, -3.62], 0.1, 0.17, sides=6, rings=2), "#9FFFE0", "glow")


def carbon(b):
    b.shaft("#1E1F24", stripes=np.linspace(2.9, -3.1, 9), stripe_color="#3A3C44")
    b.grip("#121212", "#D62828", "#D62828", 4, "#D62828")
    b.reel(0.28, "#2A2B30", "#D62828", 3)
    b.guides(5, "#C9D1D6")
    for z in (-0.8, -2.2):
        b.band(z, 0.07, "#FF3B3B", 0.03, "glow")
    b.add(cone([0, 0, -3.45], [0, 0, -4.1], 0.06), "#1E1F24")
    b.add(blob([0, 0, -4.15], 0.07), "#FF3B3B", "glow")


def coral(b):
    b.shaft("#F2766B", stripes=[1.0, -1.0, -2.6], stripe_color="#FFE3D8")
    b.grip("#F7C6B8", "#FF9AA2", "#FF9AA2", 3, "#FFD6CC")
    for k in range(5):
        a = 2 * math.pi * k / 5
        b.add(cone([0.18 * math.cos(a), 0.18 * math.sin(a), 2.5 - 0.3 * (k % 2)], [0.5 * math.cos(a), 0.5 * math.sin(a), 2.0 - 0.3 * (k % 2)], 0.07), "#FF9AA2")
    b.reel(0.28, "#FF9AA2", "#FFE3D8", 3)
    b.guides(5, "#FFE3D8")
    b.gems([-0.2, -1.8], "#FFFFFF", 0.07, "body")
    for dx, dz in ((0, -4.05), (0.14, -3.85), (-0.14, -3.85)):
        b.add(cone([0, 0, -3.4], [dx * 2, 0.05, dz], 0.07), "#FF5E6C")
        b.add(blob([dx * 2, 0.05, dz - 0.04], 0.05), "#FFD0D6", "glow")


def tidecaller(b):
    b.shaft("#2F6FD0", stripes=[1.4, 0.0, -1.4, -2.8], stripe_color="#7FD6FF")
    b.grip("#1C3F7A", "#7FD6FF", "#7FD6FF", 4, "#7FD6FF")
    b.reel(0.3, "#1C3F7A", "#7FD6FF", 4, "#7FD6FF")
    b.guides(6, "#7FD6FF")
    b.add(blob([0, 0.05, -3.8], 0.17, 0.3, sides=8, rings=3), "#F4D6B8")  # conch
    b.add(cone([0, 0.05, -3.55], [0, 0.05, -4.5], 0.12), "#EFC09A")
    b.add(cone([0.07, 0.12, -3.7], [0.12, 0.28, -3.9], 0.05), "#EFC09A")
    for z, r in ((-2.6, 0.2), (-3.0, 0.27)):
        b.add(ring([0, 0, z], r, 0.018, 4, 12), "#7FD6FF", "glow")


def pearl(b):
    b.shaft("#F4E8EE", stripes=[1.8, 0.4, -1.0, -2.4], stripe_color="#E3C4DA")
    b.grip("#D6A5C8", "#E8D08A", "#E8D08A", 3, "#F4E8EE")
    for k in range(5):
        b.add(blob([0, 0.2, 3.0 - 0.28 * k], 0.07), "#FFF4FA")
    b.reel(0.3, "#F4E8EE", "#E8D08A", 4, "#FFE6F2")
    b.guides(6, "#E8D08A")
    b.gems([-0.2, -1.4, -2.6], "#FFF4FA", 0.09, "body")
    for k in range(5):
        a = 2 * math.pi * k / 5
        b.add(cone([0.05 * math.cos(a), 0.05 * math.sin(a), -3.4], [0.2 * math.cos(a), 0.2 * math.sin(a), -3.95], 0.05), "#E8D08A")
    b.add(blob([0, 0, -3.8], 0.17), "#FFF4FA", "glow")


def riptide(b):
    b.shaft("#14AFC4", stripes=[1.2, -0.2, -1.6, -3.0], stripe_color="#7DF3FF")
    b.grip("#0B6A78", "#7DF3FF", "#7DF3FF", 4, "#7DF3FF")
    b.reel(0.3, "#0B6A78", "#7DF3FF", 4, "#7DF3FF")
    b.guides(6, "#7DF3FF")
    for k, (z, s) in enumerate(((1.2, 1), (0.2, -1), (-0.8, 1))):  # swept fins
        b.add(box([0.15 * s, 0.13, z], [0.04, 0.22, 0.45]), "#0B6A78")
    b.add(helix(-0.3, -3.3, 0.15, 0.2, 2.5, 0.025, 0.02), "#7DF3FF", "glow")
    b.add(cone([0, 0, -3.4], [0.05, 0.25, -4.3], 0.1), "#7DF3FF", "glow")


def storm(b):
    b.shaft("#4A5568", stripes=[1.6, 0.4, -0.8, -2.0, -3.1], stripe_color="#FFD23F")
    b.grip("#20242C", "#FFD23F", "#FFD23F", 4, "#FFD23F")
    for dx, dy, dz in ((0.22, 0.12, 2.3), (-0.2, 0.1, 2.5), (0.0, 0.25, 2.0)):
        b.add(blob([dx, dy, dz], 0.13, 0.11, sides=6, rings=2), "#8A94A6")
    b.reel(0.3, "#2A2F3A", "#FFD23F", 4, "#FFD23F")
    b.guides(7, "#C9D1D6")
    zig = [[0, 0.2, 0.0], [0.0, 0.3, -0.5], [0, 0.18, -0.6], [0, 0.32, -1.3], [0, 0.2, -1.4], [0, 0.34, -2.2], [0, 0.22, -2.3], [0, 0.34, -3.1]]
    b.add(sweep(zig, 0.03, 4, ref=(1, 0, 0)), "#FFE24F", "glow")
    b.add(cone([0, 0, -3.45], [0, 0, -4.3], 0.08), "#20242C")
    b.add(blob([0, 0, -4.35], 0.1), "#FFE24F", "glow")


def nautilus(b):
    b.shaft("#B07A3A", stripes=[1.7, 0.5, -0.7, -1.9, -3.0], stripe_color="#E8C078")
    b.grip("#6B4423", "#E8C078", "#E8C078", 4, "#E8C078")
    b.reel(0.3, "#F2DDB0", "#E39A5A", 4, "#FFD9A0")
    b.add(sweep([[0.27 + 0.0, -0.38 + 0.2 * math.cos(a), 1.0 + 0.2 * math.sin(a)] for a in np.linspace(0, 5, 12)], np.linspace(0.07, 0.025, 12), 4, ref=(1, 0, 0)), "#E39A5A")
    b.guides(7, "#E8C078")
    b.add(blob([0, 0.05, -3.85], 0.2, 0.15, (1, 0, 0), sides=8, rings=3), "#F2DDB0")
    b.add(sweep([[0.0, 0.05 + 0.13 * math.cos(a), -3.85 + 0.13 * math.sin(a)] for a in np.linspace(0, 5, 12)], np.linspace(0.07, 0.03, 12), 4, ref=(1, 0, 0)), "#E39A5A")
    b.add(blob([0, 0, -3.5], 0.08), "#FFD9A0", "glow")
    b.add(blob([0, 0.05, -3.85], 0.07), "#FFD9A0", "glow")


def abyssal(b):
    b.shaft("#1B2255", stripes=[1.6, 0.0, -1.6, -3.0], stripe_color="#7B3FE4")
    b.grip("#0E1230", "#7B3FE4", "#7B3FE4", 4, "#7B3FE4")
    b.reel(0.32, "#0E1230", "#7B3FE4", 4, "#B388FF")
    b.guides(7, "#A78BFA")
    for k in range(7):
        s = 1 if k % 2 else -1
        z = 0.2 - 0.5 * k
        b.add(cone([0.04 * s, 0.1, z], [0.4 * s, 0.38, z - 0.2], 0.05), "#2E3B8A")
    b.gems([-0.1, -1.3, -2.5], "#B388FF", 0.1)
    stalk = [[0, 0, -3.45], [0, 0.35, -3.7], [0, 0.55, -4.0], [0, 0.4, -4.3]]
    b.add(sweep(stalk, 0.025, 4, (True, True), ref=(1, 0, 0)), "#2E3B8A")
    b.add(blob([0, 0.4, -4.4], 0.16), "#C9A8FF", "glow")


def kraken(b):
    b.shaft("#5A3C7A", stripes=[0.8, -0.4], stripe_color="#7A4FA0")
    b.grip("#3A8F6A", "#7A4FA0", "#7A4FA0", 0)
    b.add(helix(3.3, -1.7, 0.23, 0.11, 3, 0.085, 0.03, 20, 5), "#7A4FA0")
    for k in range(6):  # suckers
        u = k / 6
        a = 3 * 2 * math.pi * u
        r = 0.23 - 0.12 * u
        b.add(blob([r * 1.1 * math.cos(a), r * 1.1 * math.sin(a), 3.3 - 5.0 * u], 0.045), "#E7D5F2")
    b.reel(0.32, "#3A2255", "#7A4FA0", 4, "#7CFFB2")
    b.guides(7, "#C9E8D8")
    for a in (0, 2.1, 4.2):
        c = [[0.04 * math.cos(a), 0.04 * math.sin(a), -3.4 - 0.25 * k] for k in range(4)]
        c = [[p[0] + 0.1 * k * math.cos(a) * k, p[1] + 0.1 * k * math.sin(a) * k, p[2]] for k, p in enumerate(c)]
        b.add(sweep(c, [0.06, 0.05, 0.035, 0.02], 5, (True, True), ref=Y), "#7A4FA0")
    b.add(blob([0, 0, -3.65], 0.14), "#7CFFB2", "glow")


def maelstrom(b):
    b.shaft("#1F4E8C", stripes=[1.7, 0.6, -0.5, -1.6, -2.7], stripe_color="#E6F4FF")
    b.grip("#0C2548", "#E6F4FF", "#E6F4FF", 5, "#E6F4FF")
    b.reel(0.34, "#0C2548", "#E6F4FF", 4, "#6FC3FF")
    b.guides(7, "#E6F4FF")
    b.add(helix(-0.4, -3.3, 0.14, 0.55, 3, 0.03, 0.02, 20, 4), "#6FC3FF", "glow")
    b.add(helix(-0.4, -3.3, 0.14, 0.55, 3, 0.03, 0.02, 20, 4, math.pi), "#BDE6FF", "glow")
    for z, r in ((-3.9, 0.3), (-4.2, 0.18)):
        b.add(ring([0, 0, z], r, 0.03, 4, 12), "#6FC3FF", "glow")
    b.add(blob([0, 0, -3.6], 0.1), "#E6F4FF")


def leviathan(b):
    b.shaft("#1F5F5F")
    for k in range(7):
        b.add(blob([0, self_r(-3.3 + 0 * k), 3.0 - 0.9 * k], 0.12, 0.1, sides=6, rings=2), "#2E8F8F")
    b.grip("#123B3B", "#E8D8A0", "#E8D8A0", 0)
    for k in range(6):
        b.add(cone([0, 0.18, 3.0 - 0.28 * k], [0, 0.42, 3.05 - 0.28 * k - 0.1], 0.05), "#E8D8A0")
    b.reel(0.34, "#123B3B", "#E8D8A0", 4, "#FFC83D")
    for k in range(8):  # teeth around the reel
        a = 2 * math.pi * k / 8
        b.add(cone([0.0, -0.38 + 0.34 * math.cos(a), 1.0 + 0.34 * math.sin(a)], [0.0, -0.38 + 0.52 * math.cos(a), 1.0 + 0.52 * math.sin(a)], 0.05), "#E8D8A0")
    b.guides(7, "#E8D8A0")
    for k in range(6):
        z = 0.5 - 0.6 * k
        b.add(cone([0, b.rad(z), z + 0.12], [0, b.rad(z) + 0.38, z - 0.18], 0.06), "#E8D8A0")
    for s in (-1, 1):  # jaws
        b.add(sweep([[0.05 * s, 0, -3.45], [0.2 * s, 0, -3.8], [0.14 * s, 0, -4.25], [0.0, 0, -4.5]], [0.08, 0.06, 0.04, 0.01], 5, (True, False)), "#E8D8A0")
    b.add(blob([0, 0.12, -3.75], 0.13), "#FFC83D", "glow")


def self_r(_):
    return 0.12


def trident(b):
    b.shaft("#E8B923", stripes=[1.8, 0.6, -0.6, -1.8, -3.0], stripe_color="#1B5E9B")
    b.grip("#1B5E9B", "#E8B923", "#E8B923", 4, "#E8B923")
    b.reel(0.34, "#E8B923", "#1B5E9B", 4, "#2BD9FF")
    b.guides(7, "#E8B923")
    b.gems([-0.2, -1.2, -2.2, -3.0], "#2BD9FF", 0.09)
    b.add(box([0, 0, -3.5], [0.7, 0.07, 0.1]), "#E8B923")  # crossbar
    b.add(cone([0, 0, -3.5], [0, 0, -4.7], 0.07), "#F6D55C")
    for s in (-1, 1):
        b.add(sweep([[0.35 * s, 0, -3.5], [0.38 * s, 0, -3.8], [0.35 * s, 0, -4.2]], [0.06, 0.06, 0.05], 5, (True, False)), "#E8B923")
        b.add(cone([0.35 * s, 0, -4.15], [0.35 * s, 0, -4.65], 0.06), "#F6D55C")
        b.add(blob([0.35 * s, 0, -4.7], 0.05), "#2BD9FF", "glow")
    b.add(blob([0, 0, -3.5], 0.12), "#2BD9FF", "glow")
    b.add(blob([0, 0, -4.78], 0.05), "#2BD9FF", "glow")


# --- 12 more rods (sculpts 18..29): the four cheap early rods and the eight deep ones after Trident -----------------

def willow(b):
    b.shaft("#8F8A3E", r_scale=0.85)
    b.add(helix(2.2, -3.0, 0.14, 0.075, 4, 0.03, 0.022), "#6FB24A")  # leaf-green wrap
    for z, a in ((1.4, 0.4), (-0.2, 2.6), (-1.7, 4.4)):  # three leaves
        b.add(blob([0.17 * math.cos(a), 0.17 * math.sin(a), z], 0.09, 0.26, axis=(math.cos(a) * 0.5, math.sin(a) * 0.5, -0.8), sides=6, rings=2), "#7ED35A")
    b.grip("#7A5C34", "#6FB24A", "#6FB24A", 3, "#A8D870")
    b.reel(0.2, "#7A5C34", "#A8D870", 1)
    b.guides(3, "#4F6A2E")
    b.add(blob([0, 0, -3.6], 0.1, 0.16, sides=6, rings=2), "#FFEA8C", "glow")


def reed(b):
    b.shaft("#E4DFA8", r_scale=0.95)
    for z in (2.4, 1.2, 0.0, -1.2, -2.4):  # nodes of the reed
        b.band(z, 0.12, "#B9B26A", 0.035)
    b.grip("#5E7A3A", "#B9B26A", "#8FB35A", 3, "#C9D88A")
    b.reel(0.22, "#B9B26A", "#5E7A3A", 1)
    b.guides(4, "#6B6F46")
    for dx, dy in ((0, -1), (0.8, -0.8), (-0.8, -0.8), (0.5, -0.4), (-0.5, -0.4)):  # tassel
        b.add(cone([0, 0, -3.4], [dx * 0.3, dy * 0.6, -3.8], 0.07), "#8FB35A")
    b.add(blob([0, 0, -3.55], 0.1), "#FFEC9A", "glow")


def cork(b):
    b.shaft("#EDE3CF")
    for z in (1.5, 0.2, -1.1, -2.4):
        b.band(z, 0.07, "#C9A577", 0.02)
    b.add(sweep([[0, 0, 3.35], [0, 0, 1.6]], [0.27, 0.25]), "#C9A577")  # fat cork grip
    for k in range(5):
        b.add(cyl([0, 0, 3.0 - 0.34 * k], Z, 0.07, 0.275), "#A67C4E")
    b.add(cyl([0, 0, 1.55], Z, 0.14, 0.28), "#6B4A2A")
    b.add(blob([0, 0, 3.42], 0.26, 0.16), "#6B4A2A")
    b.reel(0.24, "#8A5A36", "#C9A577", 2)
    b.guides(4, "#8A5A36")
    b.add(blob([0, 0, -3.78], 0.17, 0.2), "#FF5A4A")  # bobber
    b.add(cyl([0, 0, -3.78], Z, 0.06, 0.18), "#FFFFFF")
    b.add(blob([0, 0, -3.62], 0.07), "#FFEEA8", "glow")


def brass(b):
    b.shaft("#C9A23A")
    for z, w in ((2.1, 0.12), (0.7, 0.16), (-0.7, 0.12), (-2.1, 0.12)):  # polished ring ornaments
        b.add(ring([0, 0, z], b.rad(z) + 0.06, 0.04, 4, 12), "#F2D26B")
        b.band(z + 0.18, 0.07, "#8A6A20", 0.02)
    b.grip("#5A4630", "#F2D26B", "#F2D26B", 3, "#C9A23A")
    b.reel(0.27, "#C9A23A", "#8A6A20", 3)
    b.guides(5, "#F2D26B")
    b.add(blob([0, 0, -3.6], 0.12), "#F2D26B")
    b.add(blob([0, 0, -3.78], 0.09), "#FFF0B4", "glow")


def ember(b):
    b.shaft("#4A1A0C")
    for z, a in ((2.2, 0.5), (1.3, 3.0), (0.4, 5.2), (-0.5, 1.7), (-1.4, 4.1), (-2.3, 0.2), (-3.0, 2.8)):  # glowing cracks
        r = b.rad(z) + 0.01
        b.add(blob([r * math.cos(a), r * math.sin(a), z], 0.055, 0.3, sides=5, rings=2), "#FF6D00", "glow")
    b.grip("#2A0A04", "#FF6D00", "#3A140A", 3, "#6A2A10")
    b.reel(0.3, "#2A0A04", "#6A2A10", 4, "#FF6D00")
    b.guides(5, "#8A3A18")
    b.add(blob([0, 0, -3.55], 0.17, 0.2), "#2A0A04")
    for dx, dy, l in ((0, 0.0, 0.8), (0.1, 0.12, 0.55), (-0.1, 0.1, 0.5)):  # a flame
        b.add(cone([dx * 0.5, dy * 0.5, -3.55], [dx, dy, -3.55 - l], 0.1), "#FFB300", "glow")


def glacier(b):
    b.shaft("#CFEFFF", r_scale=1.1)
    for z, s, a in ((2.4, 1, 0.0), (1.2, -1, 3.1), (0.0, 1, 0.4), (-1.2, -1, 3.5), (-2.3, 1, -0.2)):  # ice shards
        b.add(cone([0.1 * s, 0.05, z], [0.42 * s, 0.22 * math.cos(a) + 0.1, z - 0.5], 0.11, 4), "#9AD8F2")
    b.grip("#2A5A7A", "#CFEFFF", "#9AD8F2", 3, "#80E8FF")
    b.reel(0.28, "#2A5A7A", "#CFEFFF", 3)
    b.guides(5, "#9AD8F2")
    b.add(cone([0, 0, -3.35], [0, 0, -4.5], 0.17, 4), "#E6F8FF")  # tip crystal
    b.add(cone([0, 0, -3.35], [0, 0, -3.0], 0.17, 4), "#9AD8F2")
    b.add(blob([0, 0, -3.8], 0.1, 0.35, sides=4, rings=2), "#80E8FF", "glow")
    b.add(blob([0, 0, -2.4], 0.1, 0.1), "#80E8FF", "glow")


def atlantean(b):
    b.shaft("#2FB8B0", stripes=[2.0, 0.8, -0.4, -1.6], stripe_color="#F2D26B")
    b.grip("#C9A227", "#F2D26B", "#F2D26B", 3, "#2FB8B0")
    b.reel(0.3, "#2FB8B0", "#F2D26B", 4, "#4DD0E1")
    b.guides(6, "#F2D26B")
    b.add(cone([0, 0, -3.4], [0, 0, -4.8], 0.08), "#F6D55C")  # three-pronged fork
    for s in (-1, 1):
        b.add(sweep([[0.05 * s, 0, -3.4], [0.34 * s, 0, -3.7], [0.4 * s, 0, -4.2], [0.3 * s, 0, -4.55]], [0.075, 0.07, 0.06, 0.012], 5, (True, False)), "#E8B923")
    for k, (x, y) in enumerate(((0.22, 0.12), (-0.2, 0.14), (0.0, -0.2), (0.12, -0.1))):  # coral sprigs
        b.add(cone([0, 0, -2.9 + 0.1 * k], [x * 1.8, y * 1.8, -3.15 + 0.1 * k], 0.07), "#FF7A8A")
    b.add(blob([0, 0, -3.4], 0.14), "#4DD0E1", "glow")
    b.add(blob([0, 0, -4.85], 0.06), "#4DD0E1", "glow")


def bone(b):
    b.shaft("#E8E8D0")
    for z in (1.9, 0.6, -0.7, -2.0):  # knuckle joints
        b.add(blob([0, 0, z], 0.2, 0.15, sides=6, rings=2), "#D4D2B2")
    b.grip("#3A3A2A", "#E8E8D0", "#E8E8D0", 3, "#E8E8D0")
    b.add(blob([0, 0.02, 3.7], 0.33, 0.3, sides=8, rings=3), "#F2F0DC")  # skull knob
    b.add(box([0, -0.2, 3.9], [0.28, 0.14, 0.2]), "#F2F0DC")
    for s in (-1, 1):
        b.add(blob([0.13 * s, 0.07, 3.95], 0.09, 0.07, sides=6, rings=2), "#1E1E12")
        b.add(blob([0.13 * s, 0.07, 4.0], 0.055, 0.05, sides=5, rings=1), "#76FF03", "glow")
    b.reel(0.26, "#E8E8D0", "#3A3A2A", 2)
    b.guides(4, "#3A3A2A")
    b.add(sweep([[0, 0, -3.4], [0, 0.0, -3.9], [0, 0.18, -4.35], [0, 0.4, -4.45]], [0.1, 0.09, 0.07, 0.01], 5, (True, False)), "#F2F0DC")  # hook of bone
    b.add(blob([0, 0, -3.55], 0.15), "#76FF03", "glow")


def dragonscale(b):
    b.shaft("#B71C1C", r_scale=1.1)
    for k in range(8):  # scale plates along the spine
        z = 2.7 - 0.8 * k
        b.add(blob([0, b.rad(z) * 1.1 + 0.03, z], 0.1, 0.24, sides=6, rings=2), "#2E8B3A")
        if k % 3 == 0:
            for s in (-1, 1):
                b.add(blob([0.09 * s, b.rad(z) * 1.1 - 0.03, z - 0.3], 0.07, 0.2, sides=6, rings=2), "#7A1010")
    b.grip("#3E1010", "#FFD54F", "#FFD54F", 3, "#2E8B3A")
    b.reel(0.3, "#7A1010", "#FFD54F", 4, "#FFD54F")
    b.guides(5, "#FFD54F")
    for s, v in ((-1, 0.0), (1, 0.0), (0, 1)):  # claw around a gem
        x, y = (0.3 * s, 0) if v == 0 else (0, 0.3)
        b.add(sweep([[0, 0, -3.4], [x * 0.6, y * 0.6, -3.8], [x, y, -4.3], [x * 0.35, y * 0.35, -4.7]], [0.1, 0.08, 0.06, 0.012], 5, (True, False)), "#F2E6C8")
    b.add(blob([0, 0, -4.0], 0.17), "#FFD54F", "glow")


def stormforged(b):
    b.shaft("#455A64", r_scale=1.15)
    pts = [[0.07 * (1 if k % 2 else -1), b.rad(2.6 - 0.85 * k) * 1.15 + 0.01, 2.6 - 0.85 * k] for k in range(7)]
    b.add(sweep(pts, 0.035, 4), "#FFE94F", "glow")  # lightning inlay
    for z in (1.9, -0.3, -2.5):  # steel collars with rivets
        b.band(z, 0.2, "#2E3F48", 0.04)
        b.add(blob([0, b.rad(z) * 1.15 + 0.07, z], 0.05), "#FFE94F")
    b.grip("#1A2A35", "#78909C", "#78909C", 3, "#FFE94F")
    b.reel(0.3, "#2E3F48", "#78909C", 4, "#FFE94F")
    b.guides(5, "#78909C")
    bolt = [[0.0, 0, -3.4], [0.18, 0.05, -3.8], [-0.1, 0.0, -4.0], [0.2, -0.05, -4.45], [0.0, 0, -4.85]]  # bolt at the tip
    b.add(sweep(bolt, [0.1, 0.09, 0.08, 0.07, 0.015], 4, (True, False)), "#FFE94F", "glow")
    b.add(blob([0, 0, -3.45], 0.15), "#78909C")


def starlight(b):
    b.shaft("#2A1A5E", r_scale=1.05)
    for k, (z, s) in enumerate(((2.2, 1), (1.0, -1), (-0.2, 1), (-1.4, -1), (-2.5, 1))):  # gold sparkle stars
        x = s * (b.rad(z) * 1.05 + 0.03)
        b.add(box([x, 0, z], [0.04, 0.34, 0.1]), "#FFD54F", "glow")
        b.add(box([x, 0, z], [0.04, 0.1, 0.34]), "#FFD54F", "glow")
        b.add(blob([x, 0, z], 0.07), "#FFFFFF", "glow")
    b.grip("#FFD54F", "#2A1A5E", "#E040FB", 3, "#2A1A5E")
    b.reel(0.3, "#FFD54F", "#2A1A5E", 4, "#E040FB")
    b.guides(5, "#FFD54F")
    b.add(ring([0, 0, -3.3], 0.36, 0.045, 4, 14), "#FFD54F", "glow")  # halo ring
    b.add(blob([0, 0, -3.55], 0.17), "#E040FB", "glow")
    b.add(box([0, 0, -3.55], [0.05, 0.55, 0.12]), "#FFD54F")
    b.add(box([0, 0, -3.55], [0.05, 0.12, 0.55]), "#FFD54F")


def void(b):
    b.shaft("#120A18", r_scale=1.1)
    b.add(helix(3.0, -3.0, 0.2, 0.12, 3, 0.035, 0.03, n=30, sides=4), "#A24BFF", "glow")  # violet swirl
    b.add(helix(3.0, -3.0, 0.2, 0.12, 3, 0.03, 0.025, n=30, sides=4, phase=math.pi), "#7B2FD6", "glow")
    b.grip("#4A148C", "#120A18", "#6A2FB0", 3, "#A24BFF")
    b.reel(0.3, "#120A18", "#4A148C", 4, "#A24BFF")
    b.guides(5, "#6A2FB0")
    b.add(blob([0, 0, -3.65], 0.26), "#120A18")  # black orb with a halo
    b.add(ring([0, 0, -3.65], 0.4, 0.04, 4, 14), "#A24BFF", "glow")
    for a in (0.4, 2.5, 4.6):  # drifting motes
        b.add(blob([0.5 * math.cos(a), 0.5 * math.sin(a), -3.2 - 0.3 * math.sin(a * 2)], 0.08), "#C58BFF", "glow")


RODS = [
    ("Twig", "Twig Rod", twig, "#FFD23F"), ("Bamboo", "Bamboo Rod", bamboo, None),
    ("Driftwood", "Driftwood Rod", driftwood, None), ("Fiberglass", "Fiberglass Rod", fiberglass, None),
    ("Seaglass", "Seaglass Rod", seaglass, "#9FFFE0"), ("Carbon", "Carbon Rod", carbon, "#FF3B3B"),
    ("Coral", "Coral Rod", coral, "#FFD0D6"), ("Tidecaller", "Tidecaller Rod", tidecaller, "#7FD6FF"),
    ("Pearl", "Pearl Rod", pearl, "#FFF4FA"), ("Riptide", "Riptide Rod", riptide, "#7DF3FF"),
    ("Storm", "Storm Rod", storm, "#FFE24F"), ("Nautilus", "Nautilus Rod", nautilus, "#FFD9A0"),
    ("Abyssal", "Abyssal Rod", abyssal, "#B388FF"), ("Kraken", "Kraken Rod", kraken, "#7CFFB2"),
    ("Maelstrom", "Maelstrom Rod", maelstrom, "#6FC3FF"), ("Leviathan", "Leviathan Rod", leviathan, "#FFC83D"),
    ("Trident", "Trident Rod", trident, "#2BD9FF"),
    ("Willow", "Willow Rod", willow, "#FFEA8C"), ("Reed", "Reed Rod", reed, "#FFEC9A"),
    ("Cork", "Cork Rod", cork, "#FFEEA8"), ("Brass", "Brass Rod", brass, "#FFF0B4"),
    ("Ember", "Ember Rod", ember, "#FF6D00"), ("Glacier", "Glacier Rod", glacier, "#80E8FF"),
    ("Atlantean", "Atlantean Rod", atlantean, "#4DD0E1"), ("Bone", "Bone Rod", bone, "#76FF03"),
    ("Dragonscale", "Dragonscale Rod", dragonscale, "#FFD54F"), ("Stormforged", "Stormforged Rod", stormforged, "#FFE94F"),
    ("Starlight", "Starlight Rod", starlight, "#E040FB"), ("Void", "Void Rod", void, "#A24BFF"),
]


def conv(v):  # Roblox axes -> Blender axes (glTF export turns them back), as build_animals.py does
    return np.column_stack([v[:, 0], -v[:, 2], v[:, 1]])


def make_object(name, V, F, C):
    me = bpy.data.meshes.new(name)
    me.from_pydata(conv(V).tolist(), [], F)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    att = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    att.data.foreach_set("color", np.column_stack([lin(np.clip(C, 0, 1)), np.ones(len(C))]).ravel())
    me.set_sharp_from_angle(angle=math.radians(45))
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def tris(F):
    return sum(len(f) - 2 for f in F)


def preview(objs, path):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.view_settings.view_transform = "Standard"
    sh = sc.display.shading
    sh.light, sh.color_type, sh.show_cavity, sh.show_shadows = "STUDIO", "VERTEX", False, False
    sc.render.resolution_x, sc.render.resolution_y = 3400, 1000
    sc.world = bpy.data.worlds.new("w")
    sc.world.color = (0.16, 0.2, 0.26)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    bpy.context.scene.collection.objects.link(cam)
    cam.data.type, cam.data.ortho_scale = "ORTHO", 32
    cam.location, cam.rotation_euler = (0, -30, 0.2), (math.radians(90), 0, 0)
    sc.camera = cam
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    info, made = [], []
    for i, (rid, name, fn, glow) in enumerate(RODS):
        b = Rod()
        fn(b)
        parts = b.finish()
        meshes, n, bounds = [], 0, {}
        for part, (V, F, C) in parts.items():
            ob = make_object(f"Rod{i + 1}_{part.capitalize()}", V, F, C)
            made.append((i, ob))
            meshes.append(ob.name)
            n += tris(F)
            lo, hi = V.min(0), V.max(0)
            bounds[part.capitalize()] = dict(size=[round(x, 3) for x in hi - lo], pos=[round(x, 3) for x in (hi + lo) / 2])
        info.append(dict(level=i + 1, id=rid, name=name, meshes=meshes, glow=f"Rod{i + 1}_Glow" if "glow" in parts else None, glowColor=glow, parts=bounds, grip=list(GRIP), tip=list(TIP), tris=n))
        print("ROD", rid, n, flush=True)
        assert n < 2000, (rid, n)
    for i, ob in made:  # lay them out upright, side by side, for the picture
        ob.location, ob.rotation_euler = ((i - 14) * 1.12, 0, 0), (math.radians(90), 0, 0)
    preview([o for _, o in made], os.path.join(OUT, "preview_rods.png"))
    for _, ob in made:
        ob.location, ob.rotation_euler = (0, 0, 0), (0, 0, 0)
        data = ob.data.color_attributes["Col"].data  # Roblox reads vertex colors as sRGB, although glTF says linear
        c = np.empty(len(data) * 4, np.float32)
        data.foreach_get("color", c)
        rgb = np.clip(c, 0, 1).reshape(-1, 4)
        rgb[:, :3] = np.where(rgb[:, :3] <= 0.0031308, rgb[:, :3] * 12.92, 1.055 * rgb[:, :3] ** (1 / 2.4) - 0.055)
        data.foreach_set("color", rgb.ravel())
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "rods.glb"), use_selection=True, export_format="GLB", export_vertex_color="ACTIVE", export_yup=True, export_animations=False, export_cameras=False)
    with open(os.path.join(OUT, "rods.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump({str(r["level"]): r for r in info}, fh, indent=1)


main()
