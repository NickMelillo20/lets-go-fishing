"""Small modelling kit for the ocean animals. Coordinates are Roblox ones: x right, y up, head at -z."""
import colorsys
import math
import random

import numpy as np

V3 = lambda *a: np.array(a, float)
UP = V3(0, 1, 0)


def unit(v):
    v = np.asarray(v, float)
    return v / max(np.linalg.norm(v), 1e-9)


def rgb(h):
    return np.array([int(h[i : i + 2], 16) / 255 for i in (1, 3, 5)])


def mix(a, b, t):
    return a + (b - a) * min(max(t, 0), 1)


def smooth(a, b, x):
    t = min(max((x - a) / (b - a), 0), 1)
    return t * t * (3 - 2 * t)


def shade(c, val=1.0, sat=1.0, hue=0.0):
    h, s, v = colorsys.rgb_to_hsv(*c)
    return np.array(colorsys.hsv_to_rgb((h + hue) % 1, min(s * sat, 1), min(v * val, 1)))


def curve(keys, n):
    """Catmull-Rom through evenly spaced keys (rows of any width), resampled to n rows."""
    k = np.asarray(keys, float)
    if len(k) == 2:
        return np.array([k[0] + (k[1] - k[0]) * i / (n - 1) for i in range(n)])
    p = np.vstack([2 * k[0] - k[1], k, 2 * k[-1] - k[-2]])
    out = []
    for i in range(n):
        x = i / (n - 1) * (len(k) - 1)
        j = min(int(x), len(k) - 2)
        t = x - j
        a, b, c, d = p[j : j + 4]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t**3))
    return np.array(out)


class Surface:
    """A lofted tube that other pieces can sit on: at(u, angle) -> point, normal. angle 90 = back."""

    def __init__(self, pts, side, up, rx, ry):
        self.pts, self.side, self.up, self.rx, self.ry = pts, side, up, rx, ry

    def _pt(self, u, ang):
        x = min(max(u, 0), 1) * (len(self.pts) - 1)
        i = min(int(x), len(self.pts) - 2)
        t = x - i
        L = lambda a: a[i] + (a[i + 1] - a[i]) * t
        a = math.radians(ang)
        return L(self.pts) + L(self.side) * L(self.rx) * math.cos(a) + L(self.up) * L(self.ry) * math.sin(a)

    def at(self, u, ang):
        u = min(max(u, 0.012), 0.988)
        p = self._pt(u, ang)
        du = self._pt(u + 0.01, ang) - self._pt(u - 0.01, ang)
        da = self._pt(u, ang + 2) - self._pt(u, ang - 2)
        return p, unit(np.cross(da, du) * -1 if False else np.cross(du, da) * -1)


class Kit:
    def __init__(self, seed):
        self.parts = {}
        self.tag = None  # limb the next pieces belong to (see rig.py)
        self.r = random.Random(seed)

    def add(self, part, verts, faces, col, flat=False, ao=True):
        """col: one colour or one per vertex or one list per face corner."""
        verts = np.asarray(verts, float)
        vol = sum(np.dot(verts[f[0]], np.cross(verts[f[i]], verts[f[i + 1]])) for f in faces for i in range(1, len(f) - 1))
        col = np.asarray(col, float)
        if col.ndim == 1:
            col = np.tile(col, (len(verts), 1))
        if vol < 0:
            faces = [tuple(reversed(f)) for f in faces]
        self.parts.setdefault(part, []).append((verts, faces, col, flat, ao, self.tag))

    def rings(self, part, rings, col, flat=False, ao=True):
        """Skin a list of closed loops and cap both ends. col(u, v, point) or a colour."""
        R, S = len(rings), len(rings[0])
        verts, cols = [], []
        fn = col if callable(col) else (lambda u, v, p: col)
        for i, ring in enumerate(rings):
            for j, p in enumerate(ring):
                verts.append(p)
                cols.append(fn(i / (R - 1), j / S, p))
        faces = []
        for i in range(R - 1):
            for j in range(S):
                k = (j + 1) % S
                faces.append((i * S + j, i * S + k, (i + 1) * S + k, (i + 1) * S + j))
        for i, flip in ((0, True), (R - 1, False)):
            c = len(verts)
            verts.append(np.mean(rings[i], axis=0))
            cols.append(np.mean(cols[i * S : i * S + S], axis=0))
            for j in range(S):
                k = (j + 1) % S
                faces.append((c, i * S + k, i * S + j) if flip else (c, i * S + j, i * S + k))
        self.add(part, verts, faces, cols, flat, ao)

    def tube(self, part, keys, col, rings=20, seg=12, side=None, flat=False, ao=True, square=1.0, ridge=None):
        """keys: rows of x, y, z, rx[, ry]. side: fixed side axis (for curves in the yz plane)."""
        k = np.asarray(keys, float)
        if k.shape[1] == 4:
            k = np.hstack([k, k[:, 3:4]])
        c = curve(k, rings)
        pts, rx, ry = c[:, :3], np.maximum(c[:, 3], 0.004), np.maximum(c[:, 4], 0.004)
        if ridge:
            m = np.array([ridge(i / (rings - 1)) for i in range(rings)])
            rx, ry = rx * m, ry * m
        T = np.gradient(pts, axis=0)
        sides, ups, last = [], [], None
        for t in T:
            t = unit(t)
            if side is not None:
                s = np.asarray(side, float)
            elif last is None:
                s = np.cross(UP, t) if abs(t[1]) < 0.9 else V3(1, 0, 0)
            else:
                s = last
            s = unit(s - t * np.dot(s, t))
            last = s
            sides.append(s)
            ups.append(np.cross(t, s))
        surf = Surface(pts, np.array(sides), np.array(ups), rx, ry)
        loops = []
        for i in range(rings):
            loop = []
            for j in range(seg):
                a = 2 * math.pi * j / seg
                ca, sa = math.cos(a), math.sin(a)
                ca, sa = math.copysign(abs(ca) ** square, ca), math.copysign(abs(sa) ** square, sa)
                loop.append(pts[i] + surf.side[i] * rx[i] * ca + surf.up[i] * ry[i] * sa)
            loops.append(loop)
        if callable(col):
            g = lambda u, v, p: col(u, math.sin(2 * math.pi * v), p)
        else:
            g = col
        self.rings(part, loops, g, flat, ao)
        return surf

    def ball(self, part, c, size, col, n=None, seg=12, rows=7, flat=False, ao=True):
        """Ellipsoid. With a normal n, size = (width, height, depth along n)."""
        c, s = np.asarray(c, float), np.asarray(size, float) / 2
        if n is None:
            X, Y, Z = V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1)
        else:
            Z = unit(n)
            X = unit(np.cross(UP, Z)) if abs(Z[1]) < 0.95 else V3(1, 0, 0)
            Y = np.cross(Z, X)
        loops = []
        for i in range(rows):
            a = math.pi * (i + 0.35) / (rows - 0.3)
            z, r = math.cos(a), math.sin(a)
            loops.append(
                [c + X * s[0] * r * math.cos(b) + Y * s[1] * r * math.sin(b) + Z * s[2] * z for b in (2 * math.pi * j / seg for j in range(seg))]
            )
        self.rings(part, loops, col, flat, ao)

    def cone(self, part, base, tip, r, col, seg=6, bend=None, flat=False, ao=True, rings=3, flatx=1.0):
        base, tip = np.asarray(base, float), np.asarray(tip, float)
        mid = (base + tip) / 2 + (np.asarray(bend, float) if bend is not None else 0)
        if bend is None and rings <= 3:
            keys = [[*base, r * flatx, r], [*(base + (tip - base) * 0.98), 0.01, 0.01]]
            return self.tube(part, keys, col, 2, seg, flat=flat, ao=ao)
        return self.tube(part, [[*base, r * flatx, r], [*mid, r * 0.62 * flatx, r * 0.62], [*tip, 0.012, 0.012]], col, max(rings, 6), seg, flat=flat, ao=ao)

    def crystal(self, part, base, direction, length, r, col, ao=True):
        """Faceted gem spike: thin foot, wide shoulder, sharp point."""
        b, d = np.asarray(base, float), unit(direction)
        keys = [[*(b - d * 0.1 * length), r * 0.8], [*(b + d * length * 0.5), r], [*(b + d * length), 0.012]]
        k = np.array(keys)
        side = unit(np.cross(d, V3(0.3, 0.2, 1)))
        up = np.cross(d, side)
        loops = [[row[:3] + side * row[3] * math.cos(a) + up * row[3] * math.sin(a) for a in (2 * math.pi * j / 5 for j in range(5))] for row in k]
        light = mix(np.asarray(col), V3(1, 1, 1), 0.45)
        self.rings(part, loops, lambda u, v, p: mix(np.asarray(col), light, u), True, ao)

    def fin(self, part, root, tip, thick, col_root, col_tip, rays=5, scallop=0.12, rows=4, nu=None, sweep=None):
        """Thick fin between a root curve and a tip curve, with raised rays and a scalloped edge."""
        nu = nu or (rays * 4 + 1 if rays else 17)
        a, b = curve(root, nu), curve(tip, nu)
        loops, cols = [], []
        for i in range(nu):
            u = i / (nu - 1)
            ray = abs(math.cos(math.pi * rays * u)) if rays else 0.8
            end = a[i] + (b[i] - a[i]) * (1 - scallop * (1 - ray))
            i0, i1 = max(i - 1, 0), min(i + 1, nu - 1)
            along = unit((a[i1] - a[i0]) + (b[i1] - b[i0]) * 0.5 + 1e-6)
            n = unit(np.cross(along, end - a[i]))
            edge = min(1, 0.35 + 5 * min(u, 1 - u))
            top, bot = [], []
            for j in range(rows + 1):
                v = j / rows
                t = thick / 2 * (1 - 0.8 * v) * edge * (0.6 + 0.4 * ray)
                p = a[i] + (end - a[i]) * v
                if sweep is not None:
                    p = p + np.asarray(sweep) * math.sin(v * math.pi) ** 1.0
                top.append((p + n * t, v, ray))
                bot.append((p - n * t, v, ray))
            loop = top + bot[::-1]
            loops.append([q[0] for q in loop])
            cols.append([mix(col_root, col_tip, smooth(0.1, 1, q[1])) * (0.82 + 0.18 * q[2]) for q in loop])
        R, S = len(loops), len(loops[0])
        self.rings(part, loops, lambda u, v, p: cols[round(u * (R - 1))][round(v * S) % S])

    # --- details that sit on a body surface ---

    def plate(self, part, p, n, along, w, l, h, col, sides=6, tilt=0.0):
        """Raised faceted plate (a scale, a shell scute, a spot)."""
        n = unit(np.asarray(n) + unit(along) * -tilt)
        f = unit(along - n * np.dot(along, n))
        s = np.cross(n, f)
        ring = lambda k, up: [p + s * w * k * math.cos(a) + f * l * k * math.sin(a) + n * up for a in (2 * math.pi * (j + 0.5) / sides for j in range(sides))]
        dark, light = shade(np.asarray(col), 0.7), mix(np.asarray(col), V3(1, 1, 1), 0.12)
        self.rings(part, [ring(1.06, -h), ring(0.72, h)], lambda u, v, q: light if u > 0.5 else dark, True)

    def scales(self, surf, col, u0=0.36, u1=0.8, rows=7, angs=(-28, -8, 12, 32, 52), size=0.1, h=0.02, part="Body"):
        for i in range(rows):
            u = u0 + (u1 - u0) * i / max(rows - 1, 1)
            for a in angs:
                a += 10 if i % 2 else 0
                for sgn in (0, 1):
                    ang = 180 - a if sgn else a
                    p, n = surf.at(u, ang)
                    q, _ = surf.at(u + 0.03, ang)
                    x = min(u, 1) * (len(surf.rx) - 1)
                    k = size * float(surf.ry[int(x)]) / max(surf.ry)
                    tone = 0.95 + 0.14 * self.r.random()
                    self.plate(part, p, n, q - p, k, k * 1.15, h, np.clip(np.asarray(col) * tone, 0, 1), 6, 0.12)

    def line(self, part, surf, path, r, col, seg=5, rings=14, ao=False, lift=0.0):
        """Thin tube drawn on the surface through (u, angle) points."""
        keys = []
        for i, (u, a) in enumerate(path):
            p, n = surf.at(u, a)
            k = 0.25 if i in (0, len(path) - 1) else 1
            keys.append([*(p + n * lift), r * k])
        self.tube(part, keys, col, rings, seg, ao=ao)

    def eye(self, surf, u, ang, r, iris, sleepy=0.0, glow=False, lid=None):
        for sgn in (0, 1):
            p, n = surf.at(u, 180 - ang if sgn else ang)
            self.eyeball(p, n, r, iris, glow, lid)

    def eyeball(self, p, n, r, iris, glow=False, lid=None):
        n = unit(unit(n) + V3(0, 0.05, -0.28))
        black, white = V3(0.03, 0.03, 0.05), V3(1, 1, 1)
        if lid is not None:  # ring of skin around the eye, so it sits in a socket
            self.ball("Body", p - n * r * 0.12, (r * 2.5, r * 2.5, r * 1.3), lid, n, 18, 6)
        self.ball("Eye", p, (r * 2, r * 2, r * 1.7), white if not glow else shade(iris, 1.3, 0.5), n, 14, 7, ao=False)
        self.ball("Eye", p + n * r * 0.46, (r * 1.5, r * 1.5, r * 0.92), iris, n, 14, 6, ao=False)
        self.ball("Eye", p + n * r * 0.6, (r * 1.0, r * 1.12, r * 0.78), black, n, 12, 6, ao=False)
        up = unit(UP - n * np.dot(UP, n))
        s = np.cross(up, n)
        self.ball("Eye", p + n * r * 0.9 + up * r * 0.26 + s * r * 0.18, (r * 0.42, r * 0.42, r * 0.24), white, n, 8, 5, ao=False)

    def maw(self, c, n, w, h, depth, lip, teeth=8, tooth=0.12, tooth_col=None, fangs=False, smile=0.0):
        """Open mouth: dark inside, lip ring, teeth on both jaws. n points out of the mouth."""
        c, n = np.asarray(c, float), unit(n)
        s = V3(1, 0, 0)
        up = unit(np.cross(n, s)) * (1 if np.cross(n, s)[1] >= 0 else -1)
        curveup = lambda x: up * smile * (x * x)
        self.ball("Body", c - n * depth * 0.3, (w * 1.9, h * 1.9, depth), V3(0.16, 0.02, 0.05), n, 14, 6, ao=False)
        keys = []
        for i in range(17):
            a = 2 * math.pi * i / 16
            keys.append([*(c + s * w * math.cos(a) + up * h * math.sin(a) + curveup(math.cos(a))), min(w, h) * 0.2 + 0.015])
        self.tube("Body", keys, lip, 32, 6)
        col = V3(1, 0.98, 0.9) if tooth_col is None else tooth_col
        for jaw in (1, -1):
            for i in range(teeth):
                x = -0.82 + 1.64 * (i + 0.5) / teeth
                y = math.sqrt(max(1 - x * x, 0)) * jaw
                k = (1.5 if i % 2 else 0.75) if fangs else 1
                b = c + s * w * x + up * h * y + curveup(x) + n * depth * 0.12
                self.cone("Body", b, b - up * jaw * tooth * k + n * tooth * 0.15, tooth * 0.3, col, 4, flat=True, ao=False)

    def grin(self, surf, lip, u=0.07, w=72, back=0.12, r=0.075, teeth=14, tooth=0.1):
        """Wide toothy mouth wrapped around the front of a body, following its surface."""
        path = lambda x: surf.at(u + back * x * x, -90 + w * x)
        xs = [-1 + i / 6 for i in range(13)]
        rows = lambda lift, k: [[*(path(x)[0] + path(x)[1] * lift), r * k * (0.3 if abs(x) == 1 else 1)] for x in xs]
        self.tube("Body", rows(-0.01, 1.3), lip, 34, 8)
        self.tube("Body", rows(0.035, 0.95), V3(0.2, 0.02, 0.06), 34, 8, ao=False)
        for i in range(teeth):
            x = -0.88 + 1.76 * (i + 0.5) / teeth
            p, n = path(x)
            across = unit(np.cross(n, path(x + 0.02)[0] - path(x - 0.02)[0]))
            for s in (-1, 1):
                b = p + across * s * r * 0.95 + n * 0.07
                self.cone("Body", b, b - across * s * tooth + n * 0.03, tooth * 0.36, V3(1, 1, 0.94), 4, flat=True, ao=False)

    def cracks(self, surf, col, count=6, r=0.02, u0=0.15, u1=0.85):
        """Glowing zigzag veins over a body."""
        for _ in range(count):
            for side in (0, 1):
                u, a = u0 + (u1 - u0) * self.r.random(), -35 + 115 * self.r.random()
                path = [(u, a)]
                for _ in range(4):
                    u = min(max(u + self.r.choice((-1, 1, 1)) * (0.025 + 0.05 * self.r.random()), u0), u1)
                    a += self.r.choice((-1, 1)) * (12 + 22 * self.r.random())
                    path.append((u, a))
                pts = [(x, 180 - y if side else y) for x, y in path]
                for p0, p1 in zip(pts, pts[1:]):
                    mid = ((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2)
                    keys = [[*surf.at(*q)[0], r] for q in (p0, mid, p1)]
                    self.tube("Glow", keys, col, 4, 5, ao=False)
