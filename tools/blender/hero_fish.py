"""High-detail versions of the ocean animals, only for thumbnails (the game keeps its light models).

hero(id, look) -> dict(objects, size, middle, mouth). Sculpts use the Roblox axes of mesh_kit (head at -z); the result
has Blender axes. Differences from the game models: body pieces are fused into one skin, eyes are one round ball that
looks where `look` points, and mouths are really carved out, with gums and teeth that follow the lip.
"""

import math
import zlib

import animals_deep
import animals_reef
import bpy
import numpy as np
from animals_reef import pair, skin
from build_animals import linear, species
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mesh_kit import UP, V3, Kit, curve, mix, rgb, shade, smooth, unit

FWD = V3(0, 0, -1)
IVORY, PEARL = V3(0.93, 0.84, 0.62), V3(1, 0.99, 0.95)


class Hero(Kit):
    def __init__(self, seed, look):
        super().__init__(seed)
        self.look, self.mouths, self.voxel, self.paint = look, [], 0.016, None
        self.style = {}

    # the old sculpts call these; here they just get more detail
    def tube(self, part, keys, col, rings=20, seg=12, **kw):
        if part == "Glow" and rings == 14:  # dragon whiskers cross the face in a still picture
            return None
        return super().tube(part, keys, col, rings * 3, max(seg * 3, 24), **kw)

    def ball(self, part, c, size, col, n=None, seg=12, rows=7, flat=False, ao=True):
        fine = max(size) > 0.2
        super().ball(part, c, size, col, n, 36 if fine else 20, 24 if fine else 12, False, ao)

    def cone(self, part, base, tip, r, col, seg=6, bend=None, flat=False, ao=True, rings=3, flatx=1.0):
        base, tip = np.asarray(base, float), np.asarray(tip, float)
        if part == "Body" and flat:
            part = "Tooth"
        super().tube(part, [[*base, r * 1.15], [*((base + tip) / 2 + (0 if bend is None else np.asarray(bend))), r * 0.75], [*tip, r * 0.1]], col, 14, 18)

    def fin(self, part, root, tip, thick, col_root, col_tip, rays=5, scallop=0.12, rows=4, nu=None, sweep=None):
        """Soft fin: rays are gentle ridges and the edge is a smooth wave."""
        nu, rows = max(rays * 14, 60), 22
        a, b = curve(root, nu), curve(tip, nu)
        loops, cols = [], []
        for i in range(nu):
            u = i / (nu - 1)
            ray = 0.5 + 0.5 * math.cos(2 * math.pi * rays * u) if rays else 0.8
            end = a[i] + (b[i] - a[i]) * (1 - scallop * 0.8 * (1 - ray))
            i0, i1 = max(i - 1, 0), min(i + 1, nu - 1)
            n = unit(np.cross((a[i1] - a[i0]) + (b[i1] - b[i0]) * 0.5 + 1e-6, end - a[i]))
            edge = min(1, 0.25 + 6 * min(u, 1 - u)) ** 0.7
            top, bot = [], []
            for j in range(rows + 1):
                v = j / rows
                t = thick * 0.42 * (1 - 0.72 * v) * edge * (1 - 0.45 * smooth(0, 0.35, v) * (1 - ray)) * math.sqrt(max(1 - v**8, 0.02))
                p = a[i] + (end - a[i]) * v + (0 if sweep is None else np.asarray(sweep) * math.sin(v * math.pi))
                c = mix(col_root, col_tip, smooth(0.05, 0.95, v)) * (1 - 0.22 * (1 - ray) * smooth(0, 0.3, v))
                top.append((p + n * t, c))
                bot.append((p - n * t, c))
            loop = top + bot[::-1]
            loops.append([q[0] for q in loop])
            cols.append([q[1] for q in loop])
        R, S = len(loops), len(loops[0])
        self.rings(part, loops, lambda u, v, p: cols[round(u * (R - 1))][round(v * S) % S])

    def eyeball(self, p, n, r, iris, glow=False, lid=None):
        s = self.style
        self.eye_at(p, n, r * s.get("eye", 1.35), iris, shade(lid, 1.15) if lid is not None else V3(0.4, 0.4, 0.5), s.get("angry", 0.0), s.get("cover", 48))

    def eye_at(self, p, n, r, iris, lid, angry=0.0, cover=48, low=26, white=V3(1, 1, 1)):
        """One smooth ball: pupil and iris are painted around the gaze, lids are domes over it."""
        p, n = np.asarray(p, float), unit(n)
        g = unit(n * 0.42 + unit(self.look) * 0.9)
        side = 1 if p[0] > 0 else -1
        self.ball("Body", p - n * r * 0.3, (r * 2.55, r * 2.55, r * 2.0), lid, n)
        x = unit(np.cross(UP, g))
        y = np.cross(g, x)
        R, S = 90, 72
        loops = [[p + r * (g * math.cos(a) + (x * math.cos(b) + y * math.sin(b)) * math.sin(a)) for b in (2 * math.pi * j / S for j in range(S))] for a in (math.pi * (i + 0.3) / R for i in range(R))]
        rim, deep = shade(iris, 0.4, 1.1), shade(iris, 0.7, 1.1)
        bright = mix(iris, V3(1, 1, 1), 0.25)

        def col(u, v, q):
            a = math.degrees(u * math.pi)
            if a < 23:
                return V3(0.012, 0.012, 0.02)
            if a < 43:
                c = mix(deep, bright, smooth(0.3, -0.9, math.sin(2 * math.pi * v)))
                return mix(c, rim, smooth(36, 42, a))
            return mix(rim, white, smooth(43, 45, a))

        self.rings("Eye", loops, col, ao=False)
        for at, k in (((-0.30, 0.32), 0.19), ((0.26, -0.28), 0.08)):  # two catch lights, the same side in both eyes
            d = unit(g + x * at[0] + y * at[1])
            self.ball("Shine", p + d * r * 0.965, (r * k * 2, r * k * 2, r * 0.12), V3(1, 1, 1), d)
        up = unit(UP - g * np.dot(UP, g))
        inner = np.cross(up, g)
        inner = inner * (-side if inner[0] > 0 else side)
        for axis, cov, c in ((unit(up - g * 0.25 + inner * angry), cover + angry * 14, lid), (unit(-up - g * 0.3), low, shade(lid, 1.08))):
            ax = unit(np.cross(axis, g))
            ay = np.cross(axis, ax)
            q = math.radians(cov)
            ring = lambda a, k: [p + r * k * (axis * math.cos(a) + (ax * math.cos(b) + ay * math.sin(b)) * math.sin(a)) for b in (2 * math.pi * j / 60 for j in range(60))]
            self.rings("Skin", [ring(q * (i + 0.2) / 16, 1.07) for i in range(17)] + [ring(q * 1.05, 1.10), ring(q * 1.09, 1.07), ring(q * 1.1, 1.0)], c)

    def maw(self, c, n, w, h, depth, lip, teeth=8, tooth=0.12, tooth_col=None, fangs=False, smile=0.0):
        row = lambda jaw, m: dict(jaw=jaw, n=m, len=tooth * 1.1, w=tooth * 0.34, big=0.6 if fangs else 0.0)
        self.mouth(c, n, w, h, lip, smile, depth * 1.6, [row(1, teeth), row(-1, teeth - 1)] if teeth else [])

    def grin(self, surf, lip, u=0.07, w=72, back=0.12, r=0.075, teeth=14, tooth=0.1):
        p, n = surf.at(u + 0.02, -60)
        self.mouth(p, n + FWD, float(surf.rx[int(u * len(surf.rx))]) * 0.8, r * 2, lip, 0.05, 0.3, [dict(jaw=j, n=teeth, len=tooth, w=tooth * 0.4) for j in (1, -1)])

    def mouth(self, c, n, w, h, lip, smile=0.0, depth=0.4, teeth=(), lip_r=0.05, tongue=True, inside="#3A0712", gum="#B8324A"):
        self.mouths.append(dict(c=np.asarray(c, float), n=unit(n), w=w, h=h, lip=lip, smile=smile, depth=depth, teeth=teeth, lip_r=lip_r, tongue=tongue, inside=rgb(inside), gum=rgb(gum)))

    def tooth(self, base, d, side, length, w, thick, curl, blunt=False):
        """Smooth tooth: full at the gum, one clean point. curl bends the point."""
        d, f = unit(d), unit(np.cross(d, side))
        s = np.cross(f, d)
        loops = []
        for i in range(15):
            t = i / 14
            k = math.sqrt(max(1 - t**6, 0.001)) if blunt else max((1 - t) ** 0.8 * (1 - 0.12 * (1 - t) ** 6), 0.03)
            c = base + d * length * (t * 1.45 - 0.45) + curl * t * t
            loops.append([c + s * w * k * math.cos(a) + f * thick * k * math.sin(a) for a in (2 * math.pi * j / 20 for j in range(20))])
        self.rings("Tooth", loops, lambda u, v, p: mix(IVORY, PEARL, smooth(0.1, 0.6, u)), ao=False)


def inside(d, soft=0.014):
    """1 where d is negative, with a soft edge so marks do not show the mesh."""
    return 1 - smooth(-soft, soft, d)


def foil(k, root, tip, thick, col, bow=0.12):
    """Shark-like fin, fused with the body. root and tip are (front, back) points; the front edge bows forward."""
    (a, b), (c, d) = [[np.asarray(p, float) for p in q] for q in (root, tip)]
    n, loops = unit(np.cross(b - a, c - a)), []
    for i in range(50):
        v = i / 49
        lead = a + (c - a) * v + unit(a - b) * bow * math.sin(v * math.pi)
        trail = b + (d - b) * v + unit(a - b) * bow * 1.3 * math.sin(v * math.pi)
        mid, half = (lead + trail) / 2, (trail - lead) / 2 * math.sqrt(max(1 - v**7, 0.01))
        t = thick * (0.5 - 0.36 * v)
        loops.append([mid + half * math.cos(q) + n * t * math.sin(q) * (0.7 - 0.3 * math.cos(q)) for q in (2 * math.pi * j / 40 for j in range(40))])
    k.rings("Body", loops, col)


def to_mesh(name, verts, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata(np.asarray(verts).tolist(), [], faces)
    me.update()
    return me


def stack(pieces):
    V, F, C, n = [], [], [], 0
    for p in pieces:
        V.append(p[0])
        C.append(p[2])
        F += [tuple(i + n for i in f) for f in p[1]]
        n += len(p[0])
    return np.vstack(V), F, np.clip(np.vstack(C), 0, 1)


def tree_of(pieces):
    V, F, _ = stack(pieces)
    return BVHTree.FromPolygons([Vector(v) for v in V], F)


def lips(k, m, tree):
    """Find the mouth's rim on the skin, then add lip, gums and teeth there."""
    c, n, w, h = m["c"], m["n"], m["w"], m["h"]
    s = V3(1, 0, 0)
    up = unit(UP - n * np.dot(UP, n))
    N = 72
    flat = lambda a, q: c + s * w * q * math.cos(a) + up * (h * q * math.sin(a) + m["smile"] * math.cos(a) ** 2)

    def height(a, q=1.0):
        o = flat(a, q)
        hit = tree.ray_cast(Vector(o + n * 3), Vector(-n))[0]
        return np.dot(np.array(hit) - o, n) if hit else 0.0

    hs = np.array([height(2 * math.pi * i / N) for i in range(N)])
    for _ in range(6):
        hs = (np.roll(hs, 1) + hs * 2 + np.roll(hs, -1)) / 4
    lift = lambda a: float(np.interp((a / (2 * math.pi) % 1) * N, np.arange(N + 1), np.append(hs, hs[0])))
    at = lambda a, q=1.0, d=0.0: flat(a, q) + n * (lift(a) + d)
    m["at"], m["mean"], m["up"] = at, float(hs.mean()), up
    r = m["lip_r"]
    Kit.tube(k, "Body", [[*at(2 * math.pi * i / 48, 1 + r * 0.5 / max(w, h)), r] for i in range(49)], m["lip"], 140, 16)
    for row in m["teeth"]:
        jaw, cnt = row["jaw"], row["n"]
        Kit.tube(k, "Gum", [[*at(jaw * math.pi * (0.06 + 0.88 * i / 20), 0.96, -r * 0.7), r * row.get("gum", 1.0) * (0.12 + math.sin(math.pi * i / 20) ** 0.5)] for i in range(21)], m["gum"], 80, 14)
        for i in range(cnt):
            x = (-1 + 2 * (i + 0.5) / cnt) * row.get("span", 0.88)
            a = jaw * math.acos(x)
            size = 1 + row.get("big", 0) * (1 if i % 2 == (cnt // 2) % 2 else -1)
            size *= (1 - 0.45 * abs(x) ** 2.5) * (0.94 + 0.12 * k.r.random())
            length = row["len"] * size
            d = -up * jaw - s * x * 0.18 + n * row.get("out", 0.1)
            k.tooth(at(a, 0.94, -r * 0.85), d, s, length, row["w"] * (0.75 + 0.25 * size), row["w"] * row.get("flat", 0.8) * (0.75 + 0.25 * size), n * length * row.get("curl", -0.12), row.get("blunt", False))
    if m["tongue"]:
        k.ball("Gum", c + n * (m["mean"] - m["depth"] * 0.55) - up * h * 0.62, (w * 1.25, h * 0.7, m["depth"] * 1.0), rgb("#F0607A"), n)


def cutter(m):
    n, at, mean = m["n"], m["at"], m["mean"]
    loops = []
    for q, d, even in ((1.12, 0.6, 0), (1.06, 0.06, 0), (1.0, 0.0, 0), (0.98, -0.25, 0.1), (0.95, -0.55, 0.5), (0.8, -0.85, 1), (0.45, -1.0, 1)):
        ring = []
        for j in range(64):
            a = 2 * math.pi * j / 64
            p = at(a, q)
            lift = np.dot(p - m["c"], n)
            ring.append(p + n * ((mean - lift) * even + d * (m["depth"] if d < 0 else 1)))
        loops.append(ring)
    k = Kit(0)
    k.rings("Cut", loops, m["inside"])
    return k.parts["Cut"]


def skin_material(name, rough, coat=0.3, sss=0.06, metal=0.0, bump=0.0, emit=0.0, coat_rough=0.18):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b, a = nt.nodes["Principled BSDF"], nt.nodes.new("ShaderNodeVertexColor")
    a.layer_name = "Col"
    nt.links.new(a.outputs[0], b.inputs["Base Color"])
    for key, v in {"Roughness": rough, "Metallic": metal, "Coat Weight": coat, "Coat Roughness": coat_rough, "Subsurface Weight": sss, "Subsurface Scale": 0.1}.items():
        b.inputs[key].default_value = v
    if emit:
        nt.links.new(a.outputs[0], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = emit
    if bump:  # fine scales, so big smooth sides do not look like plastic
        t, v, u = nt.nodes.new("ShaderNodeTexCoord"), nt.nodes.new("ShaderNodeTexVoronoi"), nt.nodes.new("ShaderNodeBump")
        v.inputs["Scale"].default_value, u.inputs["Strength"].default_value, u.inputs["Distance"].default_value = 26, bump, 0.02
        nt.links.new(t.outputs["Object"], v.inputs["Vector"])
        nt.links.new(v.outputs["Distance"], u.inputs["Height"])
        nt.links.new(u.outputs[0], b.inputs["Normal"])
    return m


def plain_material(name, col):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value, b.inputs["Roughness"].default_value = (*linear(np.asarray(col)), 1), 0.55
    return m


def apply(ob, kind, **kw):
    mod = ob.modifiers.new("m", kind)
    for key, v in kw.items():
        setattr(mod, key, v)
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    ob.modifiers.clear()
    ob.data = me


def fused(k, mats):
    """All body pieces as one skin, coloured from the pieces, with the mouths cut out."""
    raw = k.parts.pop("Body")
    V, F, C = stack(raw)
    ob = bpy.data.objects.new("skin", to_mesh("skin", V, F))
    bpy.context.scene.collection.objects.link(ob)
    apply(ob, "REMESH", mode="VOXEL", voxel_size=k.voxel)
    apply(ob, "SMOOTH", factor=0.5, iterations=6)
    ob.data.materials.clear()
    ob.data.materials.append(mats["Skin"])
    for m in k.mouths:
        cv, cf, _ = stack(cutter(m))
        cut = bpy.data.objects.new("cut", to_mesh("cut", cv, cf))
        cut.data.materials.append(mats["Mouth"])
        bpy.context.scene.collection.objects.link(cut)
        apply(ob, "BOOLEAN", object=cut, operation="DIFFERENCE", solver="EXACT", material_mode="TRANSFER")
        bpy.data.objects.remove(cut)
    me, tris = ob.data, [(f[0], f[i], f[i + 1]) for f in F for i in range(1, len(f) - 1)]
    tree = BVHTree.FromPolygons([Vector(v) for v in V], tris)
    T = np.array(tris)
    co = np.array([v.co for v in me.vertices])
    out = np.empty((len(co), 3))
    for i, p in enumerate(co):
        q, _, f, _ = tree.find_nearest(Vector(p))
        a, b, c = V[T[f]]
        e0, e1, e2 = b - a, c - a, np.array(q) - a
        d00, d01, d11, d20, d21 = e0 @ e0, e0 @ e1, e1 @ e1, e2 @ e0, e2 @ e1
        den = d00 * d11 - d01 * d01
        v, w = ((d11 * d20 - d01 * d21) / den, (d00 * d21 - d01 * d20) / den) if den > 1e-14 else (0, 0)
        out[i] = np.clip(C[T[f]].T @ np.clip([1 - v - w, v, w], 0, 1), 0, 1)
    E = np.array([e.vertices for e in me.edges])
    count = np.bincount(E.ravel(), minlength=len(co))[:, None]
    for _ in range(5):  # melt the steps where two pieces met
        near = np.zeros_like(out)
        np.add.at(near, E[:, 0], out[E[:, 1]])
        np.add.at(near, E[:, 1], out[E[:, 0]])
        out = out * 0.4 + near / np.maximum(count, 1) * 0.6
    if k.paint is not None:
        out = np.array([k.paint(p, c) for p, c in zip(co, out)])
    return ob, co, out


# ---- animals with a sculpt of their own; the others use the game's sculpt with more detail ---------------------


def clownfish(k, L):
    b, f = rgb("#FF7410"), rgb("#1C1418")
    white, cy = V3(1, 1, 1), 0.0
    keys = [[0, -0.02, -1.12, 0.10, 0.12], [0, 0, -0.98, 0.27, 0.32], [0, 0.03, -0.62, 0.45, 0.56], [0, 0.05, -0.15, 0.50, 0.68], [0, 0.04, 0.35, 0.40, 0.56], [0, 0.0, 0.75, 0.22, 0.31], [0, 0, 1.02, 0.11, 0.2], [0, 0, 1.15, 0.07, 0.19]]
    s = Kit.tube(k, "Body", keys, skin(b, rgb("#FFB347"), shade(b, 0.82)), 90, 48, side=(1, 0, 0))
    pair(lambda sx: k.eye_at((sx * 0.335, 0.17, -0.70), (sx * 0.8, 0.12, -0.6), 0.185, rgb("#FF9A2A"), shade(b, 0.95), 0, 42, 24))
    k.mouth((0, -0.17, -1.05), (0, -0.1, -1), 0.17, 0.085, shade(b, 1.1, 0.85), 0.07, 0.22, lip_r=0.035)
    bands = ((-0.36, 0.13, 0.10), (0.26, 0.12, 0.16), (0.93, 0.07, 0.0))

    def paint(p, c):
        for z0, w, bulge in bands:
            d = abs(p[2] - z0 - bulge * math.cos(p[1] * 3.2) * 0.6 + bulge * 0.3) - w
            c = mix(mix(c, f, inside(d - 0.042)), white, inside(d))
        return c

    k.paint = paint
    tip = rgb("#FF8A1F")
    edge = lambda r, t, rays, sc=0.1: k.fin("Fin", r, t, 0.13, tip, f, rays, sc)
    edge([[0, -0.15, 1.08], [0, 0, 1.12], [0, 0.15, 1.08]], [[0, -0.42, 1.5], [0, -0.2, 1.72], [0, 0.2, 1.72], [0, 0.42, 1.5]], 7)
    top, bot = (lambda z, d=0: V3(0, np.interp(z, [x[2] for x in keys], [x[1] + x[4] for x in keys]) - 0.05 + d, z)), (lambda z, d=0: V3(0, np.interp(z, [x[2] for x in keys], [x[1] - x[4] for x in keys]) + 0.05 - d, z))
    edge([top(-0.45), top(-0.15), top(0.15)], [top(-0.28, 0.24), top(0.0, 0.34), top(0.27, 0.2)], 6)
    edge([top(0.2), top(0.45), top(0.7)], [top(0.38, 0.3), top(0.66, 0.42), top(0.92, 0.3)], 5)
    edge([bot(0.25), bot(0.45), bot(0.68)], [bot(0.42, 0.28), bot(0.66, 0.36), bot(0.88, 0.22)], 5)
    for sx in (-1, 1):
        edge([[sx * 0.44, 0.02, -0.12], [sx * 0.45, -0.22, -0.10]], [[sx * 0.80, 0.16, 0.20], [sx * 0.94, -0.12, 0.26], [sx * 0.78, -0.40, 0.14]], 6)
        edge([[sx * 0.2, -0.5, -0.3], [sx * 0.2, -0.54, -0.08]], [[sx * 0.34, -0.86, -0.12], [sx * 0.3, -0.84, 0.18]], 3)


def pufferfish(k, L):
    b, a, f = L["b"], L["a"], L["f"]
    k.voxel = 0.018
    s = Kit.tube(k, "Body", [[0, 0, -0.98, 0.28, 0.24], [0, 0, -0.84, 0.58, 0.54], [0, 0, -0.35, 0.93, 0.9], [0, 0, 0.15, 0.95, 0.91], [0, 0, 0.6, 0.62, 0.58], [0, 0.02, 0.92, 0.26, 0.25], [0, 0.02, 1.12, 0.14, 0.17]], skin(b, a, shade(f, 1.15), -0.1), 80, 64, side=(1, 0, 0))
    pair(lambda sx: k.eye_at((sx * 0.56, 0.30, -0.68), (sx * 0.75, 0.22, -0.8), 0.30, rgb("#19B5C9"), shade(b, 0.92), 0, 40, 22))
    k.mouth((0, -0.10, -1.0), (0, 0, -1), 0.20, 0.135, shade(b, 1.05, 0.8), 0.0, 0.3, [dict(jaw=1, n=2, len=0.10, w=0.078, span=0.40, flat=0.5, curl=0, blunt=True, gum=0.5), dict(jaw=-1, n=2, len=0.08, w=0.072, span=0.40, flat=0.5, curl=0, blunt=True, gum=0.5)], lip_r=0.065, tongue=False)
    for i, u in enumerate((0.30, 0.42, 0.54, 0.66, 0.77)):
        m = (11, 13, 13, 11, 8)[i]
        for j in range(m):
            q = (j + 0.5 * (i % 2)) * 360 / m
            if i == 0 and math.sin(math.radians(q)) > -0.2 and abs(math.cos(math.radians(q))) > 0.35:
                continue  # room for the eyes
            p, n = s.at(u, q)
            c = mix(a, f, smooth(-0.3, 0.5, math.sin(math.radians(q))))
            Kit.tube(k, "Body", [[*(p - n * 0.06), 0.12], [*(p + n * 0.05), 0.075], [*(p + n * 0.17 + V3(0, 0, 0.04)), 0.042], [*(p + n * 0.29 + V3(0, 0, 0.09)), 0.014]], lambda u_, v, q_, c=c: mix(c, V3(1, 1, 1), u_ * 0.5), 18, 16)
    k.fin("Fin", [[0, -0.12, 1.05], [0, 0.16, 1.05]], [[0, -0.38, 1.45], [0, 0.02, 1.6], [0, 0.42, 1.45]], 0.15, b, f, 6)
    k.fin("Fin", [[0, 0.5, 0.62], [0, 0.34, 0.86]], [[0, 0.88, 0.85], [0, 0.72, 1.15]], 0.14, b, f, 4)
    for sx in (-1, 1):
        k.fin("Fin", [[sx * 0.88, 0.14, 0.1], [sx * 0.88, -0.16, 0.1]], [[sx * 1.24, 0.30, 0.3], [sx * 1.42, 0, 0.36], [sx * 1.22, -0.32, 0.3]], 0.15, b, f, 6)


def manta(k, L):
    b, a, f = rgb("#FFC02E"), rgb("#FFF0B8"), rgb("#C07C08")
    k.voxel = 0.018
    back = skin(b, a, shade(b, 0.86), -0.35)
    Kit.tube(k, "Body", [[0, 0, -1.12, 0.42, 0.11], [0, 0.02, -0.95, 0.54, 0.22], [0, 0.05, -0.45, 0.56, 0.33], [0, 0.04, 0.15, 0.45, 0.27], [0, 0.02, 0.7, 0.2, 0.15], [0, 0.02, 1.1, 0.08, 0.08]], back, 80, 48, side=(1, 0, 0))
    for sx in (-1, 1):
        loops = []
        for i in range(60):  # wing: wing sections from the body out to a swept, raised tip
            v = i / 59
            w0 = min(v / 0.12, 1)
            lead = -0.92 + 0.22 * v + 1.0 * v**2.4
            trail = 0.72 - 0.75 * v**0.7 + 0.80 * v**2.2
            mid, half = (lead + trail) / 2, max((trail - lead) / 2, 0.03) * math.sqrt(max(1 - v**9, 0.01))
            x, y, th = sx * (-0.12 * (1 - w0) + 0.1 * w0 + 2.15 * v), 0.04 + 0.06 * math.sin(v * 3) + 0.62 * v**2.1, 0.22 * (1 - v) ** 0.9 + 0.03
            loops.append([V3(x, y + th * math.sin(q), mid + half * math.cos(q)) for q in (2 * math.pi * j / 48 for j in range(48))])
        k.rings("Body", loops, lambda u, v, p: mix(a, mix(b, f, smooth(0.45, 1, u)), smooth(-0.3, 0.2, math.sin(2 * math.pi * v))))
        Kit.tube(k, "Body", [[sx * 0.42, 0, -0.95, 0.12, 0.10], [sx * 0.52, -0.02, -1.22, 0.11, 0.07], [sx * 0.50, -0.07, -1.46, 0.085, 0.05], [sx * 0.40, -0.14, -1.6, 0.03, 0.025]], mix(b, f, 0.35), 30, 20, side=(1, 0, 0))
        k.eye_at((sx * 0.50, 0.15, -0.88), (sx * 0.75, 0.35, -0.8), 0.165, rgb("#FF6A1A"), shade(b, 0.92), 0, 40, 22)
        k.fin("Fin", [[sx * 0.05, 0.03, 0.85], [sx * 0.14, 0.03, 0.62]], [[sx * 0.22, 0.02, 1.2], [sx * 0.42, 0.04, 0.95]], 0.09, b, f, 3)
    k.mouth((0, -0.02, -1.1), (0, -0.05, -1), 0.29, 0.085, shade(b, 1.0, 0.8), 0.05, 0.4, lip_r=0.045, inside="#5A1420")
    Kit.tube(k, "Fin", [[0, 0.02, 1.0, 0.075], [0.05, 0.10, 1.6, 0.05], [-0.06, 0.2, 2.2, 0.035], [0.05, 0.42, 2.8, 0.015]], shade(b, 0.8), 70, 16)

    def paint(p, c):  # pale shoulder marks and a dark edge on top, like a real manta
        x, z = abs(p[0]), p[2]
        wing = min(max((x - 0.1) / 2.15, 0), 1)
        if np.abs(c - f).sum() > 0.02 and z > -1.0 and p[2] < 0.9:
            c = mix(a, mix(b, f, smooth(0.45, 1, wing)), smooth(-0.06, 0.03, p[1] - 0.04 - 0.06 * math.sin(wing * 3) - 0.62 * wing**2.1))
        if p[1] < 0.03 + 0.6 * wing**2.1:
            return c
        for j in range(3):
            d = abs(z + 0.36 - j * 0.24 - 0.42 * (x - 0.5) ** 2 + 0.05 * x) - 0.055 * math.sin(math.pi * min(max((x - 0.55) / (1.05 - 0.14 * j), 0), 1)) ** 0.5
            if 0.55 < x < 1.6 - 0.14 * j:
                c = mix(c, a, inside(d))
        return c

    k.paint = paint


def spikes(k, pts, col, gold=False):
    for base, d, length, r in pts:
        d = unit(d)
        b = np.asarray(base, float)
        Kit.tube(k, "Gold" if gold else "Horn", [[*(b - d * 0.12 * length), r], [*(b + d * 0.3 * length), r * 0.8], [*(b + d * 0.7 * length + V3(0, 0, 0.06 * length)), r * 0.42], [*(b + d * length + V3(0, 0, 0.16 * length)), r * 0.06]], lambda u, v, p: mix(shade(col, 0.75), mix(col, V3(1, 1, 1), 0.35), u), 24, 20)


def arm(k, pts, r, b, a, toward=V3(0, -0.35, -1), n=15, part="Body"):
    """Tentacle with two rows of cups on the side that faces `toward`."""
    pts = np.array(pts, float)
    m = len(pts) - 1
    rad = lambda t: r * (1 - t) ** 0.75 + 0.022
    Kit.tube(k, part, [[*p, rad(i / m)] for i, p in enumerate(pts)], lambda u, v, p: mix(b, shade(b, 0.85), smooth(0.2, 1, p[1])), 150, 28)
    fine = curve(pts, 400)
    T = np.gradient(fine, axis=0)
    t = 0.12
    while t < 0.93:
        i = int(t * 399)
        tan = unit(T[i])
        nn = unit(toward - tan * np.dot(toward, tan))
        side, rr = np.cross(tan, nn), rad(t)
        w = rr * 0.74
        for sg in (-1, 1):
            d = unit(nn + side * sg * 0.55)
            c = fine[i] + d * rr * 0.96
            k.ball("Skin", c, (w, w, w * 0.5), mix(b, a, 0.62), d)
            k.ball("Skin", c + d * w * 0.17, (w * 0.6, w * 0.6, w * 0.2), mix(b, a, 0.36), d)
        t += max(w * 1.25 / (np.linalg.norm(np.diff(fine, axis=0), axis=1).sum()), 0.012)


def curl(k, d, side, r=0.27, out=1.5, up=0.1, turn=1.15, size=0.34):
    """Path of one arm: down from the head, out along d, then a spiral tip."""
    P = [d * 0.22 + UP * 1.25, d * 0.5 + UP * 0.92, d * 0.85 + UP * 0.62 + side * 0.05, d * out * 0.78 + UP * (0.48 + up * 0.3) + side * 0.1]
    c = d * out + UP * (0.48 + up + size) + side * 0.16
    for i in range(16):
        t = i / 15
        q, s = -math.pi / 2 + turn * 2 * math.pi * t, size * (1 - 0.72 * t)
        P.append(c + (d * math.cos(q) + UP * math.sin(q)) * s + side * 0.12 * t)
    return P


def kraken(k, L):
    crystal = L["id"] == "CrystalKraken"
    b, a = (rgb("#4FC3F0"), rgb("#D6F8FF")) if crystal else (rgb("#12CF5C"), rgb("#D8FF5A"))
    k.voxel = 0.02
    dark = shade(b, 0.62, 1.15)
    col = lambda u, v, p: mix(mix(b, shade(b, 1.15, 0.85), smooth(1.6, 2.6, p[1])), dark, smooth(0.1, 0.9, p[2]))
    Kit.tube(k, "Body", [[0, 3.02, 0.50, 0.12, 0.12], [0, 2.92, 0.42, 0.42, 0.42], [0, 2.6, 0.28, 0.74, 0.74], [0, 2.18, 0.12, 0.83, 0.82], [0, 1.78, 0.0, 0.70, 0.68], [0, 1.42, -0.04, 0.66, 0.64], [0, 1.1, 0, 0.56, 0.54], [0, 0.95, 0, 0.4, 0.4]], col, 90, 56, side=(1, 0, 0))
    pair(lambda sx: k.ball("Body", (sx * 0.40, 1.42, -0.36), (0.5, 0.42, 0.45), b))  # cheeks
    pair(lambda sx: k.eye_at((sx * 0.43, 1.85, -0.47), (sx * 0.55, 0.12, -1), 0.265, rgb("#FF4FD8" if crystal else "#FFC21A"), shade(b, 0.72), 0.55, 50, 30))
    k.mouth((0, 1.36, -0.66), (0, 0, -1), 0.34, 0.17, shade(b, 0.8), 0.07, 0.42, [dict(jaw=1, n=7, len=0.15, w=0.052, big=0.25), dict(jaw=-1, n=6, len=0.12, w=0.048, big=0.2)], lip_r=0.055)
    for n in range(8):
        q = math.radians(22.5 + n * 45)
        d, sd = V3(math.cos(q), 0, math.sin(q)), V3(-math.sin(q), 0, math.cos(q)) * (-1) ** n
        front = d[2] < 0
        arm(k, curl(k, d, sd, out=1.25 + 0.2 * (n % 3), up=0.04 + 0.18 * ((n * 3) % 4) / 3, size=0.3 + 0.05 * (n % 2)), 0.27, b, a, V3(0, -0.2, -1) if front else V3(0, -0.6, -1))
    horn = rgb("#E9FBFF") if crystal else rgb("#F2E6B8")
    spikes(k, [(V3(math.cos(q) * 0.60, 2.66, 0.30 + math.sin(q) * 0.55), V3(math.cos(q) * 0.9, 0.95, math.sin(q) * 0.6), 0.55, 0.14) for q in (math.radians(x) for x in (0, 180, 45, 135))] + [(V3(0, 3.0, 0.42), V3(0, 1, 0.1), 0.6, 0.17), (V3(0.36, 2.86, 0.12), V3(0.45, 1, -0.2), 0.48, 0.13), (V3(-0.36, 2.86, 0.12), V3(-0.45, 1, -0.2), 0.48, 0.13)], horn)
    tree = tree_of(k.parts["Body"])
    for x, y, r in ((0, 2.52, 0.075), (0.2, 2.62, 0.055), (0.36, 2.48, 0.07), (0.13, 2.33, 0.045), (0.52, 2.3, 0.05), (0.28, 2.24, 0.04), (0.62, 2.55, 0.05)):
        for sx in (-1, 1):
            p, nn = tree.ray_cast(Vector((sx * x, y, -3)), Vector((0, 0, 1)))[:2]
            if p:
                nn = np.array(nn) * (1 if nn[2] < 0 else -1)
                k.ball("Glow", np.array(p), (r * 2, r * 2, r * 0.7), a, nn)


def kraken_arm(k, L):
    """One raised arm for the boat picture: KrakenArm stands right of the head, KrakenArmL left."""
    P = [[0, -2.6, 0], [-0.35, -1.6, 0], [-0.5, -0.5, 0], [-0.32, 0.5, 0], [0.1, 1.15, 0]]
    for i in range(15):
        t = i / 14
        q, s = math.radians(125 - 430 * t), 0.62 * (1 - 0.72 * t)
        P.append([0.62 + math.cos(q) * s, 0.88 + math.sin(q) * s, -0.15 * t])
    m = V3(-1 if L["id"].endswith("L") else 1, 1, 1)
    arm(k, np.array(P) * m, 0.52, rgb("#4FC3F0"), rgb("#D6F8FF"), V3(0.75, 0, -1) * m)
    k.voxel = 0.022


def sovereign(k, L):
    b, a, gold = rgb("#1B3FA8"), rgb("#00E5FF"), rgb("#FFC21A")
    k.voxel = 0.018
    belly = rgb("#3F8FE0")
    s = Kit.tube(k, "Body", [[0, -0.05, -0.98, 0.55, 0.52], [0, -0.02, -0.72, 0.84, 0.82], [0, 0.02, -0.2, 0.96, 0.94], [0, 0.02, 0.35, 0.74, 0.72], [0, 0, 0.85, 0.34, 0.36], [0, 0, 1.18, 0.13, 0.2]], skin(b, belly, shade(b, 0.55)), 80, 60, side=(1, 0, 0))
    Kit.tube(k, "Body", [[-0.62, -0.30, -0.45, 0.16], [-0.42, -0.66, -1.06, 0.2], [0, -0.76, -1.2, 0.22], [0.42, -0.66, -1.06, 0.2], [0.62, -0.30, -0.45, 0.16]], mix(b, belly, 0.4), 60, 24)  # under-bite
    k.mouth((0, -0.28, -1.1), (0, 0.06, -1), 0.60, 0.36, shade(b, 1.25), 0.10, 0.75, [dict(jaw=1, n=9, len=0.27, w=0.066, big=0.32, out=0.16, curl=-0.2), dict(jaw=-1, n=8, len=0.24, w=0.066, big=0.32, out=0.22, curl=-0.2)], lip_r=0.085, inside="#16020C", gum="#7A1E46")
    pair(lambda sx: k.eye_at((sx * 0.50, 0.40, -0.74), (sx * 0.55, 0.3, -1), 0.235, a, shade(b, 0.7), 0.7, 58, 24, V3(0.86, 1, 1)))
    pair(lambda sx: Kit.tube(k, "Skin", [[sx * 0.76, 0.66, -0.62, 0.05], [sx * 0.60, 0.67, -0.82, 0.085], [sx * 0.36, 0.54, -0.96, 0.10], [sx * 0.16, 0.36, -1.0, 0.05]], shade(b, 0.5), 50, 24))  # angry brow
    Kit.tube(k, "Body", [[0, 0.86, -0.35, 0.12], [0, 1.28, -0.55, 0.06], [0.25, 1.30, -1.0, 0.045], [0.42, 1.02, -1.28, 0.04]], b, 50, 18)
    k.ball("Glow", (0.46, 0.90, -1.34), (0.34, 0.34, 0.34), a)
    for q in range(5):  # crown
        x = (q - 2) * 0.23
        spikes(k, [(V3(x, 0.90 - x * x * 0.5, 0.02), V3(x * 0.9, 1, 0.1), 0.80 - abs(q - 2) * 0.12, 0.15)], gold, True)
        k.ball("Gold", V3(x * 1.0, 0.93 - x * x * 0.55, -0.11), (0.12, 0.12, 0.08), rgb("#FF3B5C"), V3(x, 0.4, -1))
    Kit.tube(k, "Gold", [[-0.62, 0.70, 0.02, 0.07], [-0.3, 0.88, -0.02, 0.085], [0, 0.94, -0.03, 0.09], [0.3, 0.88, -0.02, 0.085], [0.62, 0.70, 0.02, 0.07]], gold, 50, 20)
    for i in range(16):  # lights along the side
        for sg in (0, 1):
            p, n = s.at(0.36 + 0.034 * i, 180 - (8 + 22 * math.sin(i * 0.7)) if sg else 8 + 22 * math.sin(i * 0.7))
            r = 0.06 - 0.0022 * i
            k.ball("Glow", p, (r * 2, r * 2, r * 0.8), a, n)
    t = rgb("#35D0F5")
    k.fin("Fin", [[0, -0.18, 1.1], [0, 0.2, 1.1]], [[0, -0.6, 1.55], [0, 0, 1.8], [0, 0.62, 1.55]], 0.18, b, t, 7, 0.2)
    for sx in (-1, 1):
        k.fin("Fin", [[sx * 0.88, 0.1, 0.0], [sx * 0.9, -0.24, 0.0]], [[sx * 1.35, 0.42, 0.3], [sx * 1.58, -0.02, 0.38], [sx * 1.32, -0.5, 0.28]], 0.17, b, t, 7, 0.2)


def megalodon(k, L):
    b, a, f, lip = rgb("#56677E"), rgb("#E9EEF4"), rgb("#36435A"), rgb("#E2CDD3")
    k.voxel = 0.02
    keys = [[0, 0.16, -2.15, 0.10, 0.08], [0, 0.14, -2.02, 0.28, 0.20], [0, 0.1, -1.7, 0.5, 0.38], [0, 0.03, -1.2, 0.74, 0.64], [0, 0, -0.5, 0.86, 0.80], [0, 0, 0.2, 0.76, 0.72], [0, 0.02, 0.9, 0.48, 0.46], [0, 0.05, 1.55, 0.22, 0.22], [0, 0.06, 1.95, 0.13, 0.13]]
    plain = lambda u, v, p: b
    s = Kit.tube(k, "Body", keys, plain, 110, 60, side=(1, 0, 0))
    Kit.tube(k, "Body", [[0, -0.42, -0.95, 0.60, 0.30], [0, -0.56, -1.35, 0.50, 0.20], [0, -0.64, -1.65, 0.36, 0.13], [0, -0.66, -1.82, 0.16, 0.08]], plain, 50, 40, side=(1, 0, 0))  # dropped jaw
    k.mouth((0, -0.29, -1.62), (0, -0.28, -1), 0.46, 0.34, lip, -0.10, 0.8, [dict(jaw=1, n=11, len=0.23, w=0.098, flat=0.42, out=0.1, span=0.93), dict(jaw=-1, n=10, len=0.20, w=0.09, flat=0.42, out=0.1, span=0.9)], lip_r=0.05, gum="#D8566E", inside="#5A0F1E")
    pair(lambda sx: k.eye_at((sx * 0.50, 0.28, -1.42), (sx * 1, 0.2, -0.5), 0.18, rgb("#FF2A1A"), shade(b, 0.62), 0.95, 58, 30))
    pair(lambda sx: Kit.tube(k, "Body", [[sx * 0.60, 0.50, -1.02, 0.04], [sx * 0.59, 0.50, -1.26, 0.085], [sx * 0.50, 0.40, -1.52, 0.10], [sx * 0.33, 0.30, -1.78, 0.04]], shade(b, 0.5), 50, 24))  # angry brow
    for i in range(3):  # snarl: folds across the snout
        z, w = -1.98 + 0.13 * i, 0.15 + 0.05 * i
        top = [(x, 0.135 - 0.02 * i + (0.215 + 0.075 * i) * math.sqrt(max(1 - (x / (0.30 + 0.11 * i)) ** 2, 0))) for x in (-w, -w / 2, 0, w / 2, w)]
        Kit.tube(k, "Body", [[x, y - 0.012, z + 0.35 * abs(x), 0.012 if abs(x) == w else 0.034] for x, y in top], shade(b, 0.62), 40, 16)

    def paint(p, c):
        x, y, z = abs(p[0]), p[1], p[2]
        to = lip - b  # pieces melt into each other, so keep however much lip or eye lid is in this point
        t = min(max(float((c - b) @ to / (to @ to)), 0), 1)
        dark = min(float(c.sum() / b.sum()), 1)
        line = -0.10 + 0.05 * math.sin(z * 5) + 0.08 * smooth(-1.0, -1.8, z) + 0.1 * smooth(0.6, 1.8, z)
        c = mix(a, mix(b, shade(b, 0.72), smooth(0.3, 0.8, y)), smooth(line - 0.035, line + 0.035, y))
        c = mix(c, f, 0.8 * max(smooth(1.1, 1.7, x), smooth(0.9, 1.5, y), smooth(2.2, 2.7, z)))
        for g in range(5):  # gills
            if abs(z + 0.78 - g * 0.13 - 0.10 * y * y - 0.06 * y) < 0.035 and -0.4 < y < 0.42 and x > 0.4:
                e = abs(z + 0.78 - g * 0.13 - 0.10 * y * y - 0.06 * y) - 0.02 * math.sqrt(max(1 - (y / 0.4) ** 2, 0))
                c = mix(c, shade(b, 0.35), inside(e, 0.009))
        for g in range(3):  # old scars
            e = abs((z + 0.02 - g * 0.12) + 0.5 * (y - 0.4)) - 0.022 * math.sin(math.pi * min(max((y - 0.2) / 0.42, 0), 1))
            if x > 0.2 and 0.2 < y < 0.62:
                c = mix(c, rgb("#D9A7A7"), inside(e, 0.01))
        return mix(c * dark, lip, t)

    k.paint = paint
    pair(lambda sx: k.ball("Gum", (sx * 0.15, 0.09, -2.085), (0.07, 0.04, 0.06), V3(0.08, 0.08, 0.1)))
    fin = plain
    foil(k, ((0, 0.6, -0.6), (0, 0.5, 0.45)), ((0, 1.62, 0.28), (0, 1.5, 0.56)), 0.30, fin)
    foil(k, ((0, 0.25, 1.1), (0, 0.2, 1.45)), ((0, 0.6, 1.46), (0, 0.56, 1.6)), 0.14, fin, 0.04)
    for sx in (-1, 1):
        foil(k, ((sx * 0.5, -0.28, -0.6), (sx * 0.5, -0.3, 0.18)), ((sx * 1.85, -0.86, 0.36), (sx * 1.72, -0.84, 0.62)), 0.28, fin)
        foil(k, ((sx * 0.2, -0.28, 0.9), (sx * 0.18, -0.24, 1.25)), ((sx * 0.6, -0.55, 1.25), (sx * 0.54, -0.54, 1.42)), 0.13, fin, 0.04)
    foil(k, ((0, 0.0, 1.7), (0, 0.16, 2.12)), ((0, 1.22, 2.66), (0, 1.18, 2.86)), 0.22, fin)
    foil(k, ((0, 0.14, 1.75), (0, 0.0, 2.1)), ((0, -0.74, 2.42), (0, -0.72, 2.6)), 0.2, fin)


OWN = {"Clownfish": clownfish, "Pufferfish": pufferfish, "GoldenMantaRay": manta, "KelpKraken": kraken, "CrystalKraken": kraken, "KrakenArm": kraken_arm, "KrakenArmL": kraken_arm, "MidnightSovereign": sovereign, "Megalodon": megalodon}
GLOSS = dict(rough=0.2, coat=1.0, coat_rough=0.03, sss=0.04, bump=0)  # wet, like candy
SHINE = dict(GoldenMantaRay=dict(rough=0.26, metal=0.35, coat=0.6, sss=0), MidnightSovereign=dict(rough=0.5, coat=0.08), KelpKraken=GLOSS, CrystalKraken=GLOSS, KrakenArm=GLOSS, KrakenArmL=GLOSS)


def hero(name, look=(0, 0, -1), rainbow=False, glow=3.0, bend=0.0, lip=-90):
    looks = {s["id"]: s for s in species()}
    L = looks.get(name, dict(id=name))
    k = Hero(zlib.crc32(name.encode()), np.asarray(look, float))
    if name in OWN:
        OWN[name](k, L)
    else:
        k.style, k.voxel = dict(eye=1.45, angry=0.5), 0.02
        (getattr(animals_reef, L["plan"], None) or getattr(animals_deep, L["plan"]))(k, L, animals_reef.TWEAK.get(name, {}))
    own = {**dict(rough=0.36), **SHINE.get(name, {})}
    bump = own.pop("bump", 0.12)
    mats = {
        "Skin": skin_material("Skin", bump=bump, **own), "Fin": skin_material("Fin", **{**own, "sss": 0.12 if not own.get("metal") else 0}),
        "Eye": skin_material("Eye", 0.25, 0.0, 0, emit=0.22), "Shine": skin_material("Shine", 0.5, 0, 0, emit=1.5), "Tooth": skin_material("Tooth", 0.22, 0.5, 0.08),
        "Gum": skin_material("Gum", 0.25, 0.6, 0.1), "Mouth": plain_material("Mouth", k.mouths[0]["inside"] if k.mouths else V3(0, 0, 0)), "Glow": skin_material("Glow", 0.4, 0, 0, emit=glow),
        "Horn": skin_material("Horn", 0.25, 0.6, 0.1), "Gold": skin_material("Gold", 0.24, 0.3, 0, 0.5, emit=0.55),
    }  # fmt: skip
    if k.mouths:
        tree = tree_of(k.parts["Body"])
        for m in k.mouths:
            lips(k, m, tree)
    built = []
    skin_ob, co, col = fused(k, mats)
    built.append((skin_ob, "Body", co, col))
    for part, pieces in k.parts.items():
        V, F, C = stack(pieces)
        ob = bpy.data.objects.new(part, to_mesh(part, V, F))
        bpy.context.scene.collection.objects.link(ob)
        ob.data.materials.append(mats[part])
        built.append((ob, part, V, C))
    every = np.vstack([b[2] for b in built])
    lo, hi = every.min(0), every.max(0)
    anchor = k.mouths[0]["at"](math.radians(lip), 1.0, 0.02) if k.mouths else None
    twist = lambda V: V + np.column_stack([bend * np.clip((V[:, 2] - lo[2]) / (hi[2] - lo[2]), 0, 1) ** 2, np.zeros(len(V)), np.zeros(len(V))])
    turn = lambda V: np.column_stack([V[:, 0], -V[:, 2], V[:, 1]])
    done = []
    for ob, part, V, C in built:
        me = ob.data
        if rainbow and part in ("Body", "Fin", "Skin"):
            h = (V[:, 1] - lo[1]) / (hi[1] - lo[1])
            hue = np.interp(h, [0.12, 0.32, 0.48, 0.62, 0.76, 0.92], [0.97, 1.09, 1.17, 1.40, 1.56, 1.80]) % 1
            light = 0.72 + 0.28 * C.max(1)
            C = np.array([mix(rgb_of(x), V3(1, 1, 1), 0.04) * w for x, w in zip(hue, light)])
        C = linear(np.clip(C, 0, 1))
        me.vertices.foreach_set("co", turn(twist(V)).ravel())
        att = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        att.data.foreach_set("color", np.column_stack([C, np.ones(len(C))]).ravel())
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        if part == "Body":
            me.set_sharp_from_angle(angle=math.radians(60))
        me.update()
        done.append(ob)
    E = turn(twist(every))
    at = None if anchor is None else turn(twist(anchor[None]))[0]
    return dict(objects=done, size=float((E.max(0) - E.min(0)).max()), middle=(E.max(0) + E.min(0)) / 2, mouth=at)


def rgb_of(h):
    import colorsys

    return np.array(colorsys.hsv_to_rgb(h % 1, 0.92, 1.0))
