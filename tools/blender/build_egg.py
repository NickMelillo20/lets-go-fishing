"""Sculpts the hatch egg (assets/fish/egg.glb) in the style of the animals: smooth shapes, vertex colors, creases.

blender -b --python tools/blender/build_egg.py [-- --preview <file.png>]

The shell is two halves with a zig-zag seam, so the game can open it. Shell and trim are near white: the game
tints them (region color, quality tier). Crown keeps its own colors. Bottom at y = -1, top at y = 1.75.
"""
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(__file__))
from build_animals import OUT, linear, join, material, occlusion
from mesh_kit import V3, Kit, mix, rgb, unit

args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
SEG, TEETH, SEAM, TOOTH, WALL = 72, 9, 0.5, 0.13, 0.09


def radius(h):
    """Egg outline: round below, narrower on top (EggModel.radiusAt uses the same formula)."""
    t = min(max((h - 0.375) / 1.375, -1), 1)
    return 1.04 * math.sqrt(1 - t * t) * (1 - 0.17 * t)


def on(a, h, lift=0.0):
    r = radius(h)
    slope = (radius(h + 0.01) - radius(h - 0.01)) / 0.02
    n = unit([math.sin(a), -slope, -math.cos(a)])
    return V3(math.sin(a) * r, h, -math.cos(a) * r) + n * lift, n


def seam(j):
    x = (j * TEETH / SEG) % 1
    return SEAM + TOOTH * (4 * abs(x - 0.5) - 1)


def half(k, part, pole, rows=30):
    """Shell half: outside from the pole to the seam, then back along the inside."""
    rings = []
    for inside in (False, True):
        for i in range(rows):
            f = (rows - 0.8 - i if inside else i + 0.2) / (rows - 0.8)  # equal angles, so the poles stay round
            ring = []
            for j in range(SEG):
                up = 1 if pole > 0 else -1
                h = 0.375 + 1.375 * up * math.cos(max(f, 0.004) * math.acos(up * (seam(j) - 0.375) / 1.375))
                p, n = on(2 * math.pi * j / SEG, h)
                ring.append(p - n * WALL if inside else p)
            rings.append(ring)
    low, high = V3(0.66, 0.66, 0.72), V3(1, 1, 1)
    k.rings(part, rings, lambda u, v, p: mix(low, high, (p[1] + 1) / 1.9) * (0.6 if u > 0.5 else 1))


def band(k, part, h, wave, amp, r, phase=0.0):
    ring = []
    for i in range(96):
        a = 2 * math.pi * i / 96
        hh = h + amp * math.sin(a * wave + phase)
        p, n = on(a, hh)
        t = unit(on(a + 0.02, h + amp * math.sin((a + 0.02) * wave + phase))[0] - p)
        b = np.cross(n, t)
        ring.append([p + n * r * 0.75 * math.cos(q) + b * r * math.sin(q) for q in (2 * math.pi * s / 10 for s in range(10))])
    verts = [p for loop in ring for p in loop]
    faces = [(i * 10 + s, i * 10 + (s + 1) % 10, (i + 1) % 96 * 10 + (s + 1) % 10, (i + 1) % 96 * 10 + s) for i in range(96) for s in range(10)]
    k.add(part, verts, faces, V3(1, 1, 1))


def star(k, part, a, h, size):
    c, n = on(a, h, 0.02)
    x = unit(np.cross(V3(0, 1, 0), n))
    y = np.cross(n, x)
    for i in range(5):
        q = 2 * math.pi * i / 5 + 0.2
        tip = c + (x * math.sin(q) + y * math.cos(q)) * size - n * 0.05
        k.tube(part, [[*(c + n * 0.02), size * 0.36, 0.1], [*((c + tip) / 2 + n * 0.02), size * 0.24, 0.08], [*tip, 0.03, 0.03]], rgb("#FFC24D"), 8, 10)
        for s in (0.3, 0.55, 0.78):
            k.ball(part, c + (tip - c) * s + n * (0.1 - s * 0.05), (0.07, 0.07, 0.05), rgb("#FFF0C2"), n, 8, 5)


def sculpt():
    k = Kit(5)
    half(k, "Bottom", -1.0)
    half(k, "Top", 1.75)
    white = V3(1, 1, 1)
    band(k, "BottomTrim", -0.28, 6, 0.1, 0.07)
    band(k, "BottomTrim", -0.62, 5, 0.06, 0.05, 1.0)
    band(k, "TopTrim", 1.05, 5, 0.08, 0.06)
    for i in range(12):  # pearls riding between the bands
        a = 2 * math.pi * (i + 0.5) / 12
        p, n = on(a, 0.06 + 0.07 * math.sin(a * 6), 0.01)
        s = 0.2 if i % 2 else 0.14
        k.ball("BottomTrim", p, (s, s, s * 0.6), white, n, 12, 7)
    star(k, "Crown2", 0.45, 0.02, 0.4)
    # crown: coral sprigs around a pearl
    pink, orange, tip = rgb("#FF5F7E"), rgb("#FF8B4A"), rgb("#FFE3B8")
    for i in range(7):
        a = 2 * math.pi * i / 7 + 0.3
        base, n = on(a, 1.56, -0.03)
        out = V3(math.sin(a), 0, -math.cos(a))
        long = 0.55 if i % 2 else 0.4
        col = pink if i % 2 else orange
        end = base + out * 0.22 + V3(0, long, 0)
        k.cone("Crown", base, end, 0.1, lambda u, v, p, c=col: mix(c, tip, max(0, u * 1.6 - 0.6)), 10, out * 0.1, rings=8)
        k.ball("Crown", end, (0.09, 0.09, 0.09), tip, None, 8, 5)
        mid = base + (end - base) * 0.5 + out * 0.07
        twig = mid + np.cross(out, V3(0, 1, 0)) * (0.16 if i % 2 else -0.16) + V3(0, 0.16, 0)
        k.cone("Crown", mid, twig, 0.055, lambda u, v, p, c=col: mix(c, tip, max(0, u * 1.6 - 0.6)), 8, rings=6, bend=out * 0.03)
    k.ball("Crown", (0, 1.8, 0), (0.46, 0.46, 0.46), lambda u, v, p: mix(rgb("#F2D9F5"), V3(1, 1, 1), (p[1] - 1.6) / 0.3), None, 20, 14)
    k.parts["BottomDeco"] = k.parts.pop("Crown2")
    return k


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    k = sculpt()
    conv = lambda v: np.column_stack([v[:, 0], -v[:, 2], v[:, 1]])  # Roblox axes -> Blender axes
    pieces = [(part, conv(p[0]), *p[1:5]) for part, ps in k.parts.items() for p in ps]
    verts, faces = join([p[1] for p in pieces], [p[2] for p in pieces])
    tree = BVHTree.FromPolygons([Vector(p) for p in verts], faces)
    mat, objs, info = material("Egg", 0.35), [], {}
    for part in k.parts:
        mine = [p for p in pieces if p[0] == part]
        V, F = join([p[1] for p in mine], [p[2] for p in mine])
        cols = []
        for _, v, f, c, _, _ in mine:
            me = bpy.data.meshes.new("tmp")
            me.from_pydata(v.tolist(), [], f)
            cols.append(np.clip(c, 0, 1) * (0.55 + 0.45 * occlusion(me, tree, 0.16))[:, None])
        C = np.vstack(cols)
        me = bpy.data.meshes.new(f"Egg_{part}")
        me.from_pydata(V.tolist(), [], F)
        me.polygons.foreach_set("use_smooth", [True] * len(F))
        att = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        att.data.foreach_set("color", np.column_stack([linear(C), np.ones(len(C))]).ravel())
        me.set_sharp_from_angle(angle=math.radians(50))
        me.materials.append(mat)
        ob = bpy.data.objects.new(me.name, me)
        bpy.context.scene.collection.objects.link(ob)
        a, b = V.min(0), V.max(0)
        s, m = b - a, (a + b) / 2
        r = lambda *q: [round(float(x), 3) for x in q]
        info[part] = dict(size=r(s[0], s[2], s[1]), pos=r(m[0], m[2], -m[1]), tris=sum(len(f) - 2 for f in F))
        objs.append(ob)
    print("EGG", {n: i["tris"] for n, i in info.items()})
    if "--preview" in args:
        preview(objs, args[args.index("--preview") + 1])
        return
    path = os.path.join(OUT, "parts.json")
    with open(path, encoding="utf-8") as fh:
        parts = json.load(fh)
    parts["Egg"] = dict(parts=info, bones={})
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(parts, fh, indent=1)
    for o in objs:  # Roblox reads vertex colors as sRGB
        data = o.data.color_attributes["Col"].data
        c = np.empty(len(data) * 4, np.float32)
        data.foreach_get("color", c)
        q = c.reshape(-1, 4)[:, :3]
        q[:] = np.where(q <= 0.0031308, q * 12.92, 1.055 * np.maximum(q, 0) ** (1 / 2.4) - 0.055)
        data.foreach_set("color", c)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "egg.glb"), export_format="GLB", export_vertex_color="ACTIVE", export_yup=True, export_animations=False)


def preview(objs, path):
    """Three looks: whole, from the side, cracked open. Tinted like the game tints it."""
    sc = bpy.context.scene
    for i, (turn, lift, tint) in enumerate(((0, 0, "#FF8A65"), (70, 0, "#4DA6FF"), (-20, 0.45, "#FFE45C"))):
        for o in objs:
            c = o.copy()
            c.data = o.data.copy()
            sc.collection.objects.link(c)
            name = o.name.split("_")[1]
            if name in ("Top", "Bottom", "TopTrim", "BottomTrim"):
                t = rgb(tint)
                t = mix(t, V3(1, 1, 1), 0.55) if "Trim" in name else t
                d = c.data.color_attributes["Col"].data
                q = np.empty(len(d) * 4, np.float32)
                d.foreach_get("color", q)
                q.reshape(-1, 4)[:, :3] *= linear(t)
                d.foreach_set("color", q)
            up = lift if name in ("Top", "TopTrim", "Crown") else 0
            m = Matrix.Rotation(math.radians(8), 4, "X") @ Matrix.Rotation(math.radians(180 + turn), 4, "Z")
            c.matrix_world = Matrix.Translation((i * 2.9, 0, 0)) @ m @ Matrix.Translation((0, 0, up)) @ Matrix.Rotation(lift * 0.5, 4, "X")
    for o in objs:
        o.hide_render = True
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.rotation_euler = 3.2, (math.radians(48), 0, math.radians(-28))
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", 9
    cam.location, cam.rotation_euler = (2.9, -20, 0.6), (math.radians(90), 0, 0)
    sc.collection.objects.link(sun)
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.world = bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (0.5, 0.65, 0.8, 1)
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 1500, 700
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


main()
