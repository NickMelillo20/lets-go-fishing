"""Christmas event pictures: renders each scene as see-through layers that xmas_finish.py joins and finishes.

lune run tools/blender/xmas_dump.luau out/xmas_thumbs/models.json
blender -b --python tools/blender/xmas_thumbs.py -- egg [lake tank icon_dragon icon_clown] [--draft] [--layer man]
python tools/blender/xmas_finish.py egg ...
Every layer uses the same camera, so the other layers still give light and shadow. All animals are the game's own
block models (Visual/Blocks/Christmas.luau); only poses and open mouths are made for the picture.
"""

import json, math, os, random, sys
from collections import defaultdict

import bpy
import bmesh
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Euler, Matrix, Vector, noise

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "out", "xmas_thumbs")
MODELS = json.load(open(os.path.join(OUT, "models.json")))
args = sys.argv[sys.argv.index("--") + 1 :]
DRAFT = "--draft" in args
ONLY = args[args.index("--layer") + 1] if "--layer" in args else None
SCENES = [a for i, a in enumerate(args) if not a.startswith("--") and (i == 0 or args[i - 1] != "--layer")]

T, R = Matrix.Translation, Matrix.Rotation
I4 = Matrix.Identity(4)
# Roblox (Y up, front -Z) to Blender (Z up, front -Y)
FLIP = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def rot(x=0, y=0, z=0):
    return Euler([math.radians(a) for a in (x, y, z)]).to_matrix().to_4x4()


def scl(x, y=None, z=None):
    return Matrix.Diagonal((x, x if y is None else y, x if z is None else z, 1))


def about(pivot, m):
    return T(pivot) @ m @ T(-Vector(pivot))


def lin(c):
    return [((int(c[i : i + 2], 16) / 255) ** 2.2) for i in (1, 3, 5)] + [1]


mats = {}
group = "bg"
groups = defaultdict(list)
points = {}


def mat(color, glow=0.1, rough=0.35, image=None, size=1.0):
    key = (color, glow, rough, image)
    if key in mats:
        return mats[key]
    m = bpy.data.materials.new(str(key)[:60])
    m.use_nodes = True
    nt, p = m.node_tree, m.node_tree.nodes["Principled BSDF"]
    p.inputs["Roughness"].default_value = rough
    p.inputs["Coat Weight"].default_value = 0.25 if rough < 0.6 else 0.0
    p.inputs["Coat Roughness"].default_value = 0.2
    p.inputs["Base Color"].default_value = p.inputs["Emission Color"].default_value = lin(color)
    p.inputs["Emission Strength"].default_value = glow
    if image:
        # painted straight through the block from the front, like a Roblox face decal
        tc, mp, im = (nt.nodes.new(n) for n in ("ShaderNodeTexCoord", "ShaderNodeMapping", "ShaderNodeTexImage"))
        im.image = bpy.data.images.load(image)
        mp.inputs["Rotation"].default_value = (math.radians(-90), 0, 0)
        mp.inputs["Scale"].default_value = (1 / size,) * 3
        mp.inputs["Location"].default_value = (0.5, 0.5, 0)
        nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
        nt.links.new(mp.outputs["Vector"], im.inputs["Vector"])
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.inputs["A"].default_value = lin(color)
        nt.links.new(im.outputs["Color"], mix.inputs["B"])
        fac = im.outputs["Alpha"]
        if "face" in os.path.basename(image):
            im.extension = "CLIP"
            geo, sep, less, mul = (
                nt.nodes.new(n) for n in ("ShaderNodeTexCoord", "ShaderNodeSeparateXYZ", "ShaderNodeMath", "ShaderNodeMath")
            )
            less.operation, less.inputs[1].default_value, mul.operation = "LESS_THAN", -0.15, "MULTIPLY"
            nt.links.new(geo.outputs["Normal"], sep.inputs[0])
            nt.links.new(sep.outputs["Y"], less.inputs[0])
            nt.links.new(less.outputs[0], mul.inputs[0])
            nt.links.new(fac, mul.inputs[1])
            fac = mul.outputs[0]
        nt.links.new(fac, mix.inputs["Factor"])
        nt.links.new(mix.outputs["Result"], p.inputs["Base Color"])
        nt.links.new(mix.outputs["Result"], p.inputs["Emission Color"])
    mats[key] = m
    return m


def link(ob, M=I4):
    ob.matrix_world = M
    if group not in bpy.data.collections:
        bpy.context.scene.collection.children.link(bpy.data.collections.new(group))
    bpy.data.collections[group].objects.link(ob)
    groups[group].append(ob)
    return ob


def mesh(verts, faces, material, M=I4, smooth=False):
    me = bpy.data.meshes.new("m")
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.materials.append(material)
    me.update()
    if smooth:
        me.shade_smooth()
    return link(bpy.data.objects.new("m", me), M)


def bevel(ob, width, segments=3):
    b = ob.modifiers.new("b", "BEVEL")
    b.width, b.segments, b.limit_method = width, segments, "ANGLE"
    ob.data.shade_smooth()
    w = ob.modifiers.new("w", "WEIGHTED_NORMAL")
    w.keep_sharp = False
    return ob


CUBE = [Vector((x, y, z)) for x in (-0.5, 0.5) for y in (-0.5, 0.5) for z in (-0.5, 0.5)]
FACES = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]


def block(w, d, h, color, M, b=0.12, seg=4, material=None):
    return bevel(mesh([Vector((v.x * w, v.y * d, v.z * h)) for v in CUBE], FACES, material or mat(color), M), b, seg)


def sweep(pts, radius, color, M=I4, flat=1.0, n=14, steps=24, material=None):
    """A smooth tube through a 3 or 4 point curve; radius(t) shapes it."""
    pts = [Vector(p) for p in pts]

    def at(t):
        ps = pts
        while len(ps) > 1:
            ps = [a.lerp(b, t) for a, b in zip(ps, ps[1:])]
        return ps[0]

    verts, faces, side = [], [], None
    for i in range(steps + 1):
        t = i / steps
        tan = (at(min(1, t + 0.01)) - at(max(0, t - 0.01))).normalized()
        if side is None:
            side = tan.cross(Vector((0, 0, 1)) if abs(tan.z) < 0.9 else Vector((0, 1, 0))).normalized()
        side = (side - tan * side.dot(tan)).normalized()
        up, r = tan.cross(side), max(radius(t), 0.002)
        for k in range(n):
            a = math.tau * k / n
            verts.append(at(t) + side * math.cos(a) * r + up * math.sin(a) * r * flat)
        if i:
            o = i * n
            faces += [(o - n + k, o - n + (k + 1) % n, o + (k + 1) % n, o + k) for k in range(n)]
    faces += [tuple(range(n))[::-1], tuple(range(steps * n, steps * n + n))]
    return mesh(verts, faces, material or mat(color), M, True)


def lathe(profile, color, M, n=48, material=None):
    verts, faces = [], []
    for r, z in profile:
        verts += [(r * math.cos(math.tau * k / n), r * math.sin(math.tau * k / n), z) for k in range(n)]
    for i in range(len(profile) - 1):
        o = i * n
        faces += [(o + k, o + (k + 1) % n, o + n + (k + 1) % n, o + n + k) for k in range(n)]
    ob = mesh(verts, faces, material or mat(color), M, True)
    s = ob.modifiers.new("s", "SOLIDIFY")
    s.thickness = 0.05
    return ob


def ball(r, color, M, bump=0.0, material=None, sub=4):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
    for v in bm.verts:
        v.co *= 1 + bump * noise.noise(v.co * 5 / r)
    me = bpy.data.meshes.new("ball")
    bm.to_mesh(me)
    me.materials.append(material or mat(color))
    me.shade_smooth()
    return link(bpy.data.objects.new("ball", me), M)


# --- the game's block models -------------------------------------------------------------------------------------
def boxes(name):
    return [dict(b) for b in MODELS[name]]


def bx(name, x, y, z, w, h, l, color, rx=0, ry=0, rz=0):
    return dict(name=name, x=x, y=y, z=z, w=w, h=h, l=l, color=color, rx=rx, ry=ry, rz=rz)


def blocks(bs, M, b=0.06, glow=0.12):
    """Box data to one mesh. A box may carry a pose matrix in "M" (model space)."""
    verts, faces, slots, used = [], [], [], []
    for i, x in enumerate(bs):
        r = I4
        for axis, deg in (("X", x["rx"]), ("Y", x["ry"]), ("Z", x["rz"])):
            r = r @ R(math.radians(deg), 4, axis)
        e = 0.0025 * (i % 9)  # boxes share planes; a hair of difference stops flicker
        at = x.get("M", I4) @ T((x["x"], x["y"], x["z"])) @ r @ scl(x["w"] + e, x["h"] + e, x["l"] + e)
        n = len(verts)
        verts += [at @ v for v in CUBE]
        faces += [[n + k for k in f] for f in FACES]
        m = mat(x["color"], 0.2 if x["name"] in ("Glow", "Star") else 0.0 if x["color"] == "#17181F" else glow)
        if m not in used:
            used.append(m)
        slots += [used.index(m)] * 6
    ob = mesh(verts, faces, used[0], M @ FLIP)
    for m in used[1:]:
        ob.data.materials.append(m)
    for p, s in zip(ob.data.polygons, slots):
        p.material_index = s
    return bevel(ob, b, 3)


def centered(name, M, size, **kw):
    bs = boxes(name)
    lo = [min(b[a] - b[s] / 2 for b in bs) for a, s in ("xw", "yh", "zl")]
    hi = [max(b[a] + b[s] / 2 for b in bs) for a, s in ("xw", "yh", "zl")]
    c = [(p + q) / 2 for p, q in zip(lo, hi)]
    for b in bs:
        b["x"], b["y"], b["z"] = b["x"] - c[0], b["y"] - c[1], b["z"] - c[2]
    return blocks(bs, M @ scl(size / max(q - p for p, q in zip(lo, hi))), **kw)


def dragon(M):
    """EggHollyDragon rearing up: wings spread, front paws up, jaw open (the closed snout is split in two)."""
    bs = boxes("EggHollyDragon")
    head = about((0, 4.6, 0.2), R(math.radians(-14), 4, "X") @ R(math.radians(14), 4, "Y") @ scl(1.32))
    jaw = head @ about((0, 4.72, -1.5), R(math.radians(-30), 4, "X"))
    out = []
    for i, b in enumerate(bs):
        if 21 <= i <= 42 and i not in (24, 34):
            b["M"] = head
        elif i in (24, 34) or i >= 63:  # the tail stays in the egg
            continue
        elif 43 <= i <= 62:
            s = 1 if b["x"] > 0 else -1
            b["M"] = about((s * 0.9, 4.1, 0.7), R(math.radians(s * 16), 4, "Z") @ R(math.radians(s * 14), 4, "Y") @ scl(1.12))
        elif i in (17, 18, 19, 20):  # paws reach out over the shell
            s = 1 if b["x"] > 0 else -1
            b["M"] = T((s * 0.75, 1.35, -0.75)) @ about((s * 0.62, 2.0, -0.7), R(math.radians(48), 4, "X") @ R(math.radians(s * 16), 4, "Z"))
        out.append(b)
    mouth = [
        bx("Body", 0, 4.98, -2.1, 1.4, 0.3, 0.92, "#FFFFFF"),
        bx("Eye", 0, 4.74, -1.72, 1.16, 0.4, 0.5, "#5A0A18"),
    ]
    for k in range(4):  # upper teeth along the front, fangs at the corners
        mouth.append(bx("T", -0.51 + k * 0.34, 4.8 - (0.05 if k in (0, 3) else 0), -2.47, 0.19, 0.26 + (0.12 if k in (0, 3) else 0), 0.15, "#FFFFFF"))
    for s in (-1, 1):
        mouth.append(bx("T", s * 0.6, 4.8, -2.1, 0.14, 0.24, 0.18, "#FFFFFF"))
    for b in mouth:
        b["M"] = head
    low = [
        bx("Body", 0, 4.5, -1.98, 1.24, 0.24, 0.98, "#FFFFFF"),
        bx("Eye", 0, 4.6, -1.92, 1.0, 0.1, 0.8, "#7A1020"),
        bx("Tongue", 0, 4.68, -1.98, 0.56, 0.12, 0.8, "#FF6F8F"),
        bx("Body", 0, 4.28, -1.9, 0.8, 0.34, 0.6, "#EAF4FF"),
    ]
    for s in (-1, 1):
        low.append(bx("T", s * 0.46, 4.7, -2.38, 0.17, 0.24, 0.14, "#FFFFFF"))
    for b in low:
        b["M"] = jaw
    points["dragon"] = M @ FLIP @ head @ Vector((0, 5.0, -1.5))
    return blocks(out + mouth + low, M, b=0.07)


def shell(M, cut=2.5, seed=3):
    """The lower half of the real Christmas Egg with a broken edge."""
    rnd = random.Random(seed)
    height = defaultdict(lambda: cut + rnd.uniform(-0.3, 0.45))
    out = []
    for b in boxes("ChristmasEgg"):
        if b["name"] == "Star":  # the clasp slides down so that the break does not cut it
            b.update(y=b["y"] - 0.5, w=b["w"] * 0.8, h=b["h"] * 0.8)
        top = b["y"] + b["h"] / 2
        if b["y"] - b["h"] / 2 > cut + (0.7 if b["name"] in ("Red", "Night") else -0.2):
            continue
        if b["name"] not in ("Red", "Night", "Gold") or top < cut - 0.6:
            out.append(b)
            continue
        nx, nz = max(1, round(b["w"] / 0.45)), max(1, round(b["l"] / 0.45))
        for i in range(nx):
            for k in range(nz):
                x = b["x"] + ((i + 0.5) / nx - 0.5) * b["w"]
                z = b["z"] + ((k + 0.5) / nz - 0.5) * b["l"]
                if math.hypot(x, z) < 1.05:
                    continue
                t = min(top, height[(round(x / 0.45), round(z / 0.45))] + 0.95 * min(1, abs(x) / 1.5) ** 2)
                lo = b["y"] - b["h"] / 2
                if t > lo + 0.08:
                    out.append(bx(b["name"], x, (t + lo) / 2, z, b["w"] / nx, t - lo, b["l"] / nz, b["color"]))
    blocks(out, M, b=0.045)
    ball(1.0, "#FFE27A", M @ T((0, 0, 1.4)) @ scl(1.45, 1.45, 0.6), material=mat("#FFD45A", 6))
    points["egg"] = M @ Vector((0, 0, 2.6))


def cap(M):
    """The top of the egg with its horns, flying away."""
    bs = [b for b in boxes("ChristmasEgg") if b["y"] > 3.4]
    for b in bs:
        b["y"] -= 4.4
    blocks(bs, M, b=0.05)


def shards(center, n, seed, near=()):
    rnd = random.Random(seed)
    spots = [(rnd.uniform(-20, 200), rnd.uniform(3.4, 6.2), rnd.uniform(-1.5, 2.5), rnd.uniform(0.5, 0.95)) for _ in range(n)]
    for i, (a, r, y, s) in enumerate(list(near) + spots):
        a = math.radians(a)
        c1, c2 = (("#E8313A", "#CC1F2B"), ("#24409F", "#1B2F8A"))[i % 2]
        bs = [bx("B", 0, 0, 0, 1, 0.8, 0.4, c1), bx("B", 0.45, 0.5, 0, 0.6, 0.7, 0.4, c2), bx("B", -0.55, -0.3, 0, 0.5, 0.6, 0.4, c1)]
        bs.append(bx("B", 0.05, 0.05, -0.2, 0.42, 0.42, 0.12, "#FF5A60" if i % 2 == 0 else "#FFFFFF", 0, 0, 45))
        if i % 3 == 0:
            bs.append(bx("B", 0.62, -0.1, 0, 0.26, 1.1, 0.46, "#FFC93C"))
        M = T(Vector(center) + Vector((math.cos(a) * r, y, math.sin(a) * r)))
        blocks(bs, M @ rot(rnd.uniform(-40, 40), rnd.uniform(0, 360), rnd.uniform(-50, 50)) @ scl(s), b=0.05)


# --- the fisher --------------------------------------------------------------------------------------------------
SKIN, SHIRT, PANTS, HAIR = "#FFC58F", "#2C6BE0", "#2F3752", ("#7A3E1A", "#935024", "#683212")


def two_tone(top, low, z):
    """One plain box in two flat colors, split at local height z: a sleeve and a bare hand."""
    key = (top, low, z)
    if key not in mats:
        m = mats[key] = mat(top, 0.1, 0.4).copy()
        nt, p = m.node_tree, m.node_tree.nodes["Principled BSDF"]
        tc, sep, less, mix = (nt.nodes.new(n) for n in ("ShaderNodeTexCoord", "ShaderNodeSeparateXYZ", "ShaderNodeMath", "ShaderNodeMix"))
        less.operation, less.inputs[1].default_value, mix.data_type = "LESS_THAN", z, "RGBA"
        mix.inputs["A"].default_value, mix.inputs["B"].default_value = lin(top), lin(low)
        nt.links.new(tc.outputs["Object"], sep.inputs[0])
        nt.links.new(sep.outputs["Z"], less.inputs[0])
        nt.links.new(less.outputs[0], mix.inputs["Factor"])
        for k in ("Base Color", "Emission Color"):
            nt.links.new(mix.outputs["Result"], p.inputs[k])
    return mats[key]


def limb(M, at, d, material):
    """A straight 1 x 1 x 2 box that turns about its joint; returns the middle of its hand end."""
    a = M @ T(at) @ toward(d)
    block(0.98, 0.98, 2.0, SKIN, a @ T((0, 0, -0.5)), 0.09, 4, material)
    return a @ Vector((0, 0, -1.12))


def toward(d, up="Y"):
    return Vector(d).normalized().to_track_quat("-Z", up).to_matrix().to_4x4()


def fisher(M, face, hat, arms, legs, head=(0, 0, 0)):
    """A classic Roblox avatar: torso 2 x 1 x 2, four plain 1 x 1 x 2 limbs, a round head with a flat printed face.
    arms / legs: one direction each, viewer-left first. Stands on z = 0, faces -Y. Returns both hands."""
    hip = M @ T((0, 0, 2.0))
    for s, d in zip((-1, 1), legs):
        limb(hip, (s * 0.5, 0, -0.5), d, mat(PANTS, 0.12, 0.45))
    block(2.0, 1.0, 2.0, SHIRT, hip @ T((0, 0, 1.0)), 0.09)
    # the vest is a thin shell with a flat print
    block(2.1, 1.1, 1.84, "#FF6A13", hip @ T((0, 0, 1.1)), 0.1, 4, mat("#FF6A13", 0.12, 0.4, os.path.join(OUT, "vest.png"), 2.1))
    hands = [limb(hip, (s * 1.54, 0, 1.5), d, two_tone(SHIRT, SKIN, -0.28)) for s, d in zip((-1, 1), arms)]
    h = hip @ T((0, 0, 1.98)) @ rot(*head) @ T((0, 0, 0.82)) @ scl(1.14)
    edge = [(0.52 + 0.26 * math.cos(math.radians(a)), 0.46 + 0.26 * math.sin(math.radians(a))) for a in range(0, 91, 10)]
    lathe([(0, -0.72)] + [(x, -z) for x, z in edge[::-1]] + edge + [(0, 0.72)], SKIN, h, 64,
          mat(SKIN, 0.16, 0.45, os.path.join(OUT, f"face_{face}.png"), 1.42))
    # bacon hair: a cap and a few chunky strands
    lathe([(0.8, 0.42), (0.84, 0.5), (0.8, 0.72), (0.6, 0.86), (0, 0.9)], HAIR[0], h)
    for k in range(13):
        a = math.radians(-168 + k * 28)
        front = math.cos(a) > 0.55
        low = 0.45 - 0.09 * (k % 2) if front else -0.2 - 0.22 * (k % 2)
        turn = (0.34 if front else 0.12) * (1 if k >= 6 else -1)  # strands lean away from the parting
        out = lambda r, z, q=0: (math.sin(a + q) * r, -math.cos(a + q) * r, z)
        w = 0.25 if front else 0.31
        sweep([out(0.5, 0.74), out(0.94, 0.72), out(0.86 if front else 0.98, low, turn)],
              lambda t: w * (1 - (0.55 if front else 0.25) * t) * (1 - t**10) ** 0.5, HAIR[k % 3], h, 0.62, 12)
    top = h @ T((0, 0.08, 0.68)) @ rot(-9, 0, 0) @ scl(0.95)
    if hat == "bucket":
        lathe([(1.42, -0.16), (1.44, -0.1), (1.18, 0.06), (0.99, 0.2), (0.97, 0.3), (0.9, 0.78), (0.8, 0.9), (0.6, 0.96), (0, 0.98)], "#FFC91F", top)
        lathe([(1.045, 0.16), (1.05, 0.2), (1.02, 0.42), (1.01, 0.43)], "#6B3A1B", top)
        lathe([(1.3, 0.0), (1.31, -0.02), (1.34, -0.04)], "#E0A200", top)
    else:
        sweep([(0, 0, 0.0), (0.0, 0.05, 1.1), (0.5, 0.1, 1.75), (1.45, 0.0, 1.0)], lambda t: 0.96 * (1 - t) ** 0.62 + 0.12, "#EE1C2E", top, n=32, steps=40)
        for k in range(26):  # fluffy band
            a = math.tau * k / 26
            ball(0.27, "#FFFFFF", top @ T((math.cos(a) * 0.93, math.sin(a) * 0.9, 0.06 + 0.03 * math.sin(k * 2.3))), 0, mat("#FFFFFF", 0.05, 0.9), 3)
        ball(0.38, "#FFFFFF", top @ T((1.5, 0.0, 0.92)), 0, mat("#FFFFFF", 0.05, 0.9))
    points["head"] = h.translation.copy()
    return hands


def rod(grip, axis, tip, bend):
    """Fishing rod from the hands to the tip with rings and a reel."""
    grip, tip = Vector(grip), Vector(tip)
    d = Vector(axis).normalized()
    butt = grip - d * 1.75
    sweep([butt, grip + d * 0.75], lambda t: 0.13, "#3A2114", n=16, steps=6)
    curve = [grip + d * 0.6, grip + d * bend, tip.lerp(grip + d * bend, 0.35) + Vector((0, 0, bend * 0.22)), tip]
    sweep(curve, lambda t: 0.1 * (1 - t) + 0.035, "#2B2D38", steps=48)
    ps = [c for c in curve]
    for t in (0.06, 0.3, 0.52, 0.72, 0.88, 0.99):
        q = ps
        while len(q) > 1:
            q = [a.lerp(b, t) for a, b in zip(q, q[1:])]
        ball(0.15 - 0.07 * t, "#FFC93C", T(q[0]), sub=3)
    side = d.cross(Vector((0, 1, 0))).normalized()
    at = grip + Vector((0.05, -0.34, -0.2))
    M = T(at) @ Vector((0, 1, 0)).to_track_quat("Z", "Y").to_matrix().to_4x4()
    lathe([(0, -0.16), (0.34, -0.16), (0.34, -0.1), (0.24, -0.08), (0.24, 0.08), (0.34, 0.1), (0.34, 0.16), (0, 0.16)], "#6C7388", M @ scl(0.8), 24)
    ball(0.12, "#E8313A", T(at + Vector((0.12, -0.22, -0.12))), sub=3)
    points["tip"] = tip


# --- places ------------------------------------------------------------------------------------------------------
SNOW = "#F3F9FF"


def snow_mat():
    return mat(SNOW, 0.03, 0.75)


def drift(w, d, z, y, amp, seed, x0=0, n=90, edge=None):
    """A soft snow surface; edge(x) lowers it, for shores and holes."""
    vs, fs = [], []
    for j in range(n + 1):
        for i in range(n + 1):
            x, yy = x0 + (i / n - 0.5) * w, y + (j / n) * d
            h = z + amp * noise.noise(Vector((x * 0.22, yy * 0.22, seed))) + amp * 0.25 * noise.noise(Vector((x, yy, seed)))
            vs.append((x, yy, h + (edge(x, yy) if edge else 0)))
            if i and j:
                k = j * (n + 1) + i
                fs.append((k - n - 2, k - n - 1, k, k - 1))
    return mesh(vs, fs, snow_mat(), smooth=True)


def pine(x, y, z, h, seed):
    rnd = random.Random(seed)
    block(0.16 * h, 0.16 * h, 0.3 * h, "#6B4226", T((x, y, z + 0.12 * h)), 0.02)
    for k in range(4):
        r, base = h * (0.36 - 0.075 * k), z + h * (0.2 + 0.19 * k)
        for rr, dz, c in ((r, 0, ("#17805A", "#1E9468")[k % 2]), (r * 0.8, 0.075 * h, SNOW)):
            n = 9
            a0 = rnd.random()
            vs = [(x, y, base + dz + h * 0.3)]
            for i in range(n * 2):
                q = rr * (1 if i % 2 == 0 else 0.76)
                a = math.tau * i / (2 * n) + a0
                vs.append((x + math.cos(a) * q, y + math.sin(a) * q, base + dz - (0.05 * h if i % 2 == 0 else 0)))
            bevel(mesh(vs, [(0, i + 1, (i + 1) % (2 * n) + 1) for i in range(2 * n)] + [tuple(range(1, 2 * n + 1))[::-1]], mat(c, 0.12, 0.7)), 0.012 * h, 2)


def lit_tree(x, y, z, h, turn=0):
    bs = boxes("ChristmasTree")
    blocks(bs, T((x, y, z)) @ rot(z=turn) @ scl(h / 5.4), b=0.05, glow=0.2)
    points["star"] = Vector((x, y, z + h * 0.94))
    points["tree"] = Vector((x, y, z + h * 0.45))


def dock(x0, x1, y0, y1, z, seed=1):
    rnd = random.Random(seed)
    x = x0
    while x < x1:
        w = rnd.uniform(0.8, 1.05)
        block(w - 0.07, y1 - y0, 0.3, rnd.choice(("#A8673A", "#9A5C33", "#B8744A")), T((x + w / 2, (y0 + y1) / 2, z - 0.15 + rnd.uniform(-0.02, 0.02))), 0.05)
        x += w


def snowballs(spots):
    for x, y, z, r in spots:
        ball(r, SNOW, T((x, y, z)) @ scl(1.3, 1.1, 0.62), 0.05, snow_mat())


def splash(center, r, seed, height=2.4, n=22, squash=0.6):
    """A crown of water: tongues and drops melted together, with foam lumps round the foot."""
    rnd = random.Random(seed)
    parts = []
    c = Vector(center)
    water = bpy.data.materials.get("water") or bpy.data.materials.new("water")
    if not water.use_nodes or "ColorRamp" not in "".join(n.name for n in water.node_tree.nodes):
        water.use_nodes = True
        nt, p = water.node_tree, water.node_tree.nodes["Principled BSDF"]
        geo, sep, mr, ramp = (nt.nodes.new(k) for k in ("ShaderNodeNewGeometry", "ShaderNodeSeparateXYZ", "ShaderNodeMapRange", "ShaderNodeValToRGB"))
        ramp.name = "ColorRamp"
        mr.inputs[1].default_value, mr.inputs[2].default_value = c.z - 0.2, c.z + height * 0.9
        e = ramp.color_ramp.elements
        e[0].color, e[1].color = lin("#23B7EE"), lin("#FFFFFF")
        e[1].position = 0.75
        e.new(0.35).color = lin("#9BE9FF")
        nt.links.new(geo.outputs["Position"], sep.inputs[0])
        nt.links.new(sep.outputs["Z"], mr.inputs[0])
        nt.links.new(mr.outputs[0], ramp.inputs[0])
        for k in ("Base Color", "Emission Color"):
            nt.links.new(ramp.outputs[0], p.inputs[k])
        p.inputs["Emission Strength"].default_value = 0.22
        p.inputs["Roughness"].default_value = 0.12
        p.inputs["Coat Weight"].default_value = 0.6
    for k in range(n):
        a = math.tau * (k + rnd.random() * 0.6) / n
        out = Vector((math.cos(a), math.sin(a) * squash, 0))
        h = height * rnd.uniform(0.45, 1.1)
        p0, tip = c + out * r * 0.92, c + out * (r + h * rnd.uniform(0.3, 0.75)) + Vector((0, 0, h))
        w = rnd.uniform(0.28, 0.5)
        parts.append(sweep([p0 - Vector((0, 0, 0.5)), p0 + Vector((0, 0, h * 0.75)), tip], lambda t: w * (1 - t) ** 0.7 + 0.07, "#FFFFFF", material=water))
        parts.append(ball(rnd.uniform(0.12, 0.22), "#FFFFFF", T(tip), material=water, sub=3))
        for _ in range(3 if squash > 0.5 or abs(out.x) > 0.75 else 0):  # none in front of the fish
            q = tip + Vector((out.x * rnd.uniform(0.1, 1.2), out.y, rnd.uniform(-0.3, 0.9)))
            ball(rnd.uniform(0.05, 0.16), "#FFFFFF", T(q) @ scl(1, 1, rnd.uniform(1, 1.6)), material=water, sub=3)
        foam = c + out * r * rnd.uniform(0.95, 1.2)
        parts.append(ball(rnd.uniform(0.4, 0.7), "#FFFFFF", T(foam) @ scl(1.25, 1, 0.75), 0.3, water, 3))
    for k in range(40):  # a closed foam line along the front
        a = -math.pi * (k + 0.5) / 40
        parts.append(ball(rnd.uniform(0.35, 0.6), "#FFFFFF", T(c + Vector((math.cos(a) * r * 1.03, math.sin(a) * r * squash, 0.1))) @ scl(1.2, 0.8, 0.9), 0.2, water, 3))
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
        groups[group].remove(p)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    ob = parts[0]
    groups[group].append(ob)
    m = ob.modifiers.new("r", "REMESH")
    m.mode, m.voxel_size, m.use_smooth_shade = "VOXEL", 0.055 if not DRAFT else 0.08, True
    s = ob.modifiers.new("s", "SMOOTH")
    s.iterations, s.factor = 5, 0.6


def sea(z, y0, y1, w, seed=2, color="#12A5DE", amp=0.16):
    n = 170
    vs, fs = [], []
    for j in range(n + 1):
        for i in range(n + 1):
            x, y = (i / n - 0.5) * w, y0 + (j / n) ** 1.6 * (y1 - y0)
            h = amp * (1 - abs(noise.noise(Vector((x * 0.5, y * 0.8, seed)))) * 2.6) + amp * 0.35 * noise.noise(Vector((x * 1.7, y * 2.4, seed)))
            vs.append((x, y, z + h))
            if i and j:
                k = j * (n + 1) + i
                fs.append((k - n - 2, k - n - 1, k, k - 1))
    m = mat(color, 0.18, 0.09)
    mesh(vs, fs, m, smooth=True)


# --- light, camera, layers ---------------------------------------------------------------------------------------
def lamp(at, look, power, color, size=4):
    d = bpy.data.lights.new("l", "AREA")
    d.energy, d.color, d.size = power, lin(color)[:3], size
    ob = bpy.data.objects.new("l", d)
    bpy.context.scene.collection.objects.link(ob)
    ob.matrix_world = T(at) @ (Vector(look) - Vector(at)).to_track_quat("-Z", "Y").to_matrix().to_4x4()


def camera(at, look, lens, roll=0):
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = lens
    cam.matrix_world = T(at) @ (Vector(look) - Vector(at)).to_track_quat("-Z", "Y").to_matrix().to_4x4() @ rot(z=roll)
    bpy.context.scene.collection.objects.link(cam)
    bpy.context.scene.camera = cam


def lights(hero, man, back="#FFD27A"):
    lamp((-7, -14, 13), (0, 0, 2.5), 1500, "#FFF3DF", 6)
    lamp((9, -13, 5), (1, 0, 2.5), 700, "#DCEBFF", 8)
    # rims, from behind on both sides
    lamp((hero[0] + 7, 7, 8), hero, 2600, "#7FE3FF", 3)
    lamp((hero[0] - 5, 8, 9), hero, 2400, back, 3)
    lamp((man[0] - 5, 5, 6), man, 1300, "#8FD8FF", 2)
    lamp((man[0] + 4, 5, 7), man, 1500, back, 2)


def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats.clear(), groups.clear(), points.clear()
    sc = bpy.context.scene
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = lin("#8FC4F5")
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.5
    sc.world = w
    return sc


def on(name):
    global group
    group = name


def render(name, w, h, water=None, plain=()):
    """water: a layer that hides what is under it in the others."""
    sc = bpy.context.scene
    sc.view_settings.view_transform = "Standard"
    bpy.ops.preferences.addon_enable(module="cycles")
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "OPTIX"
    prefs.get_devices()
    for d in prefs.devices:
        d.use = d.type == "OPTIX"
    sc.render.engine, sc.cycles.device = "CYCLES", "GPU"
    sc.cycles.samples, sc.cycles.use_denoising = (24 if DRAFT else 96), True
    sc.cycles.max_bounces = 4
    k = 0.5 if DRAFT else 1
    sc.render.resolution_x, sc.render.resolution_y = int(w * k), int(h * k)
    sc.render.film_transparent = True
    sc.render.image_settings.file_format, sc.render.image_settings.color_mode = "PNG", "RGBA"
    sc.render.use_freestyle = True
    layer = sc.view_layers[0]
    fs = layer.freestyle_settings
    fs.crease_angle = math.radians(120)
    ls = fs.linesets[0] if fs.linesets else fs.linesets.new("l")
    ls.linestyle = ls.linestyle or bpy.data.linestyles.new("l")
    ls.linestyle.color, ls.linestyle.thickness = (0.02, 0.02, 0.05), (3.4 if w > 1100 else 4.2) * k
    ls.select_silhouette = ls.select_border = True
    ls.select_crease = False
    ls.select_by_collection = True
    bpy.context.view_layer.update()
    for g, obs in list(groups.items()):
        if ONLY and g != ONLY:
            continue
        for g2, obs2 in groups.items():
            for ob in obs2:
                ob.visible_camera = g2 == g or g2 == water and g != "bg"
                ob.is_holdout = g2 != g
        sc.render.use_freestyle = g not in ("bg", "sea", "splash", "back", "line", *plain)
        ls.collection = bpy.data.collections[g]
        sc.render.filepath = os.path.join(OUT, "layers", f"{name}_{g}.png")
        bpy.ops.render.render(write_still=True)
        print("LAYER", name, g, flush=True)
    px = {n: list(world_to_camera_view(sc, sc.camera, p)) for n, p in points.items()}
    json.dump({"points": {n: (p[0], 1 - p[1]) for n, p in px.items()}, "layers": list(groups)}, open(os.path.join(OUT, "layers", f"{name}.json"), "w"))


UP, DOWN = (0, 0, 1), (0, 0, -1)


# --- scenes ------------------------------------------------------------------------------------------------------
def egg_place():
    on("bg")
    drift(70, 26, -0.4, 17, 2.4, 4.2, edge=lambda x, y: -0.8 + max(0, (y - 20) * 0.16) + 0.06 * abs(x))
    for i, (x, y, h) in enumerate(((-13, 23, 7), (-9.5, 26, 8), (-6.2, 28, 6), (12.5, 22, 7.5), (16, 25, 8.5), (-17, 24, 8), (9, 29, 6.5))):
        pine(x, y, 0.1 + (y - 20) * 0.12, h, i)
    lit_tree(-2.6, 20, 0.2, 9.5, 20)
    sea(-1.0, -3, 22, 60, color="#1AA9E8")
    on("floor")
    dock(-13, 14, -7, 3.2, 0)
    drift(30, 1.6, -0.05, 2.2, 0.35, 8, edge=lambda x, y: 0.25 * math.sin(max(0, min(1, (y - 2.2) / 1.6)) * math.pi))
    snowballs([(-8, 1.5, 0, 1.0), (-6.4, -0.6, 0, 0.5), (0.0, 1.8, 0, 0.8), (7.6, -1.8, 0, 0.9), (-1.2, -4.2, 0, 0.55), (-9, -3.6, 0, 0.8), (1, -4.9, 0, 0.4)])


def s_egg():
    start()
    egg_place()
    on("shards")
    shards((2.7, 0.6, 3.6), 9, 11, near=((186, 4.7, -2.5, 0.75), (166, 5.0, 1.0, 0.7), (-10, 4.9, -2.4, 0.8)))
    cap(T((7.2, 0.5, 6.7)) @ rot(x=12, y=34, z=-16) @ scl(1.15))
    on("hero")
    dragon(T((2.8, 0.5, 2.0)) @ rot(x=8, z=-14) @ scl(0.93))
    shell(T((2.8, 0, 0)) @ rot(z=8) @ scl(1.36), 2.35)
    on("man")
    fisher(T((-4.1, -1.6, 0.3)) @ rot(x=-10, y=-13, z=24) @ scl(0.87), "scream", "santa",
           ((-0.62, -0.3, 0.85), (0.6, -0.45, 0.8)), ((-0.16, 0.1, -1), (0.55, -0.75, -0.6)), head=(6, 6, 8))
    lamp((3.0, 0, 3.8), (-4, -3, 2.5), 500, "#FFC44D", 1.5)
    lights((3.0, 0, 4), (-4.0, -1, 3))
    camera((-0.2, -16.8, 1.9), (0.1, 0, 4.15), 33)
    render("egg", 1920, 1080)


def s_lake():
    start()
    on("bg")
    drift(80, 30, 0.1, 19, 2.6, 6.1, edge=lambda x, y: -1.4 + max(0, (y - 21) * 0.2) + 0.05 * abs(x))
    for i, (x, y, h) in enumerate(((-15, 24, 7.5), (-18, 27, 9), (-10.6, 26, 7), (3.5, 27, 8), (13, 24, 7.5), (17, 27, 9), (9.4, 29, 7), (0.6, 30, 6.5))):
        pine(x, y, 0.4 + (y - 21) * 0.12, h, i)
    lit_tree(-4.7, 21, 0.2, 11.5, 18)
    on("sea")
    sea(0, -9, 24, 64, color="#12A8E6", amp=0.2)
    on("back")
    splash((3.7, 2.6, 0), 3.2, 4, 3.8, 22)
    on("hero")
    clown(T((3.5, 0.6, 2.9)) @ rot(x=-24, y=10, z=-34) @ scl(2.2))
    on("splash")
    splash((3.5, -2.2, -0.15), 2.9, 9, 1.7, 26, 0.4)
    on("floor")
    F = T((-4.7, -1.5, 0.0)) @ scl(1, 0.8, 1)
    lathe([(2.66, -0.12), (2.7, 0.1), (2.5, 0.42), (0, 0.42)], "#6FCBF5", F)
    lathe([(2.62, 0.3), (2.72, 0.42), (2.5, 0.62), (1.8, 0.7), (0, 0.72)], SNOW, F)
    snowballs([(-6.6, -0.9, 0.7, 0.55), (-3.0, -0.6, 0.62, 0.42)])
    on("man")
    M = T((-4.3, -1.6, 0.9)) @ rot(x=-4, y=-20, z=26) @ scl(0.82)
    ends = fisher(M, "strain", "bucket",
                  ((0.5, -0.8, -0.5), (-0.4, -0.95, 0.2)), ((-0.2, 0.15, -1), (0.6, -0.65, -0.65)), head=(6, 2, 6))
    a, b = sorted(ends, key=lambda e: e.z)
    rod(a.lerp(b, 0.5), b - a + Vector((0.35, 0, 0.3)), (0.35, -1.6, 6.1), 2.6)
    on("line")
    q, tip = points["mouth"], points["tip"]
    sweep([tip, tip.lerp(q, 0.5) + Vector((0, 0, -0.12)), q], lambda t: 0.028, "#FFFFFF", material=mat("#FFFFFF", 1.0))
    lights((3.6, 0, 3.5), (-5.3, -1, 3))
    camera((-0.3, -16.5, 2.7), (0.0, 0, 3.75), 33)
    render("lake", 1920, 1080, water="sea", plain=("floor",))


def clown(M):
    """SantaClownfish with its mouth open: the white beard drops and shows the mouth."""
    out = []
    for i, b in enumerate(boxes("SantaClownfish")):
        if i == 12:
            continue
        b["y"] -= 1.4
        if i in (10, 11):
            b["x"] *= 1.12
        if i == 28:  # moustache
            b.update(y=-0.24, h=0.24, w=1.1, z=-1.36)
        if i == 29:  # beard, on the lower jaw
            b.update(y=-0.98, h=0.4, w=0.86, z=-1.34)
        if i in (23, 24, 25, 26, 27):
            b["y"] += 0.02
        out.append(b)
    out += [
        bx("Eye", 0, -0.58, -1.24, 0.86, 0.6, 0.3, "#6A0E20"),
        bx("Tongue", 0, -0.74, -1.36, 0.5, 0.2, 0.2, "#FF7D98"),
        bx("T", 0, -0.39, -1.4, 0.56, 0.12, 0.1, "#FFFFFF"),
    ]
    points["mouth"] = M @ FLIP @ Vector((0.4, -0.52, -1.42))
    points["clown"] = M @ FLIP @ Vector((0, 0, -1.3))
    blocks(out, M, b=0.05)


def s_tank():
    start()
    on("bg")
    drift(70, 24, 0.0, 12, 2.2, 7.7, edge=lambda x, y: -0.4 + max(0, (y - 16) * 0.16))
    for i, (x, y, h) in enumerate(((-12, 18, 7), (-15, 21, 8), (13.5, 18, 7), (16, 22, 9), (-3.5, 24, 6))):
        pine(x, y, 0.4, h, i + 20)
    lit_tree(-8.6, 15, 0.0, 9.0, 15)
    cx, w, z0, h = 2.55, 11.0, 0.75, 5.9
    on("back")
    pane = mesh([(cx - w / 2, -0.4, z0), (cx + w / 2, -0.4, z0), (cx + w / 2, -0.4, z0 + h), (cx - w / 2, -0.4, z0 + h)], [(0, 1, 2, 3)], mat("#19B9F2", 0.6))
    pane.visible_shadow = pane.visible_diffuse = False
    on("fish")
    fish = (
        ("FrostLeviathan", 0.9, 1.6, 5.35, 4.4, -34, 4), ("TinselDragon", 4.4, 0.6, 5.3, 3.5, -24, -6),
        ("JingleJelly", -1.75, 0.4, 5.15, 2.4, 14, -8), ("MistletoeKraken", 6.75, 0.8, 4.65, 2.8, -16, 5),
        ("SantaClownfish", 1.7, -0.6, 3.0, 3.0, -30, 4), ("NorthStarWhale", 4.35, 0.2, 2.55, 3.5, -30, -4),
        ("SnowmanPuffer", -1.3, 0.2, 2.35, 2.7, 24, 0), ("LanternAngler", 6.75, -0.2, 2.1, 2.3, -22, 0),
    )
    for n, x, y, z, s, turn, tilt in fish:
        centered(n, T((x, y, z)) @ rot(x=4, y=tilt, z=turn), s, b=0.05, glow=0.12)
    on("frame")
    for z, t in ((z0 - 0.25, 0.62), (z0 + h, 0.42)):
        block(w + 0.7, 0.5, t, "#FFC021", T((cx, -0.45, z)), 0.1)
        block(w + 0.72, 0.52, 0.12, "#FFE27A", T((cx, -0.47, z + t * 0.28)), 0.04)
    for x in (cx - w / 2 - 0.05, cx + w / 2 + 0.05):
        block(0.5, 0.5, h + 0.3, "#FFC021", T((x, -0.45, z0 + h / 2)), 0.1)
        for z in (z0 - 0.2, z0 + h):
            block(0.85, 0.7, 0.8, "#FFD84A", T((x, -0.45, z)), 0.14)
    on("floor")
    drift(34, 8, 0.0, -6.5, 0.5, 5.5, edge=lambda x, y: 0.75 * math.exp(-((y + 0.6) ** 2) * 1.2))
    on("cap")
    rnd = random.Random(4)
    x = cx - w / 2 - 0.4
    while x < cx + w / 2 + 0.4:
        r = rnd.uniform(0.36, 0.62)
        ball(r, SNOW, T((x, -0.6, z0 + h + 0.22)) @ scl(1.35, 1.0, 0.62), 0, mat(SNOW, 0.35, 0.8))
        x += r * 1.15
    on("man")
    fisher(T((-4.5, -3.0, 0.08)) @ rot(x=-3, y=-7, z=20) @ scl(0.84), "joy", "bucket",
           ((-0.5, -0.3, 0.9), (0.42, -0.3, 0.95)), ((-0.3, 0.05, -1), (0.5, -0.45, -0.8)), head=(4, 5, 4))
    lights((2.5, 0, 3.5), (-5.0, -3, 3))
    lamp((cx, -4, 9), (cx, 1, 3), 500, "#E8FBFF", 5)
    camera((-0.2, -16.8, 2.9), (0.0, 0, 3.95), 33)
    render("tank", 1920, 1080, plain=("floor",))


def s_icon_dragon():
    start()
    on("hero")
    dragon(T((1.0, 0.6, 1.5)) @ rot(x=10, z=-10) @ scl(1.02))
    shell(T((1.0, 0, 0)) @ rot(z=8) @ scl(1.5), 1.9)
    on("man")
    fisher(T((-2.0, -4.0, -1.05)) @ rot(x=-8, y=-12, z=20) @ scl(0.92), "scream", "santa",
           ((-0.62, -0.3, 0.85), (0.5, -0.4, 0.85)), ((-0.16, 0.1, -1), (0.55, -0.75, -0.6)), head=(4, 8, 8))
    lights((1.0, 0, 4), (-2.1, -3, 3))
    camera((-0.1, -16.5, 2.4), (0.05, 0, 4.75), 57)
    render("icon_dragon", 1024, 1024)


def s_icon_clown():
    start()
    on("sea")
    sea(-0.6, -9, 24, 60, color="#12A8E6", amp=0.2)
    on("hero")
    clown(T((1.0, 0.6, 3.7)) @ rot(x=-22, y=10, z=-28) @ scl(2.3))
    on("splash")
    splash((0.9, -2.2, -0.35), 3.2, 4, 1.7, 26, 0.4)
    on("man")
    fisher(T((-1.7, -4.0, -2.05)) @ rot(x=-3, y=-8, z=20) @ scl(0.84), "joy", "bucket",
           ((-0.5, -0.3, 0.9), (0.8, -0.35, -0.5)), ((-0.3, 0.05, -1), (0.5, -0.45, -0.8)), head=(4, 6, 6))
    lights((0.7, 0, 4), (-2.3, -4, 3))
    camera((-0.1, -16.5, 2.8), (0.0, 0, 3.6), 58)
    render("icon_clown", 1024, 1024, water="sea")


def s_man():
    """Only the man, big: the three faces and both hats."""
    start()
    on("man")
    fisher(T((-4.6, 0, 0)) @ rot(x=-8, y=-10, z=22), "scream", "santa",
           ((-0.62, -0.3, 0.85), (0.6, -0.45, 0.8)), ((-0.16, 0.1, -1), (0.55, -0.75, -0.6)), head=(6, 6, 8))
    ends = fisher(T((0, 0, 0)) @ rot(x=-4, y=-14, z=26), "strain", "bucket",
           ((0.5, -0.8, -0.5), (-0.4, -0.95, 0.2)), ((-0.2, 0.15, -1), (0.6, -0.65, -0.65)), head=(6, 2, 6))
    a, b = sorted(ends, key=lambda e: e.z)
    rod(a.lerp(b, 0.5), b - a + Vector((0.35, 0, 0.3)), (3.6, -1.6, 6.6), 2.6)
    fisher(T((5.0, 0, 0)) @ rot(x=-3, y=-7, z=20), "joy", "bucket",
           ((-0.5, -0.3, 0.9), (0.42, -0.3, 0.95)), ((-0.3, 0.05, -1), (0.5, -0.45, -0.8)), head=(4, 5, 4))
    lights((3, 0, 3.5), (-4, -1, 3))
    camera((0, -16.5, 2.9), (0.2, 0, 3.3), 33)
    render("man", 1920, 1080)


if __name__ == "__main__":
    os.makedirs(os.path.join(OUT, "layers"), exist_ok=True)
    for name in SCENES:
        globals()["s_" + name]()
