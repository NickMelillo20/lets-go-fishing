"""Sculpts the original ocean animals (the plans in animals_reef.py and animals_deep.py) from Config/Species `look`.
Library for the creature batches: every animal ships through a batch file (tools/blender/creatures_<batch>.py,
see creature_kit.py), which writes assets/fish/<batch>.glb and assets/fish/parts/<batch>.json. The kept animals
are the batch creatures_kept.py. Run alone, this file only previews (it never exports):

  blender -b --python tools/blender/build_animals.py -- --only Clownfish,BlueWhale [--preview <folder>] [--swim <folder>]
"""
import json
import math
import os
import re
import sys
import zlib

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import animals_deep  # noqa: E402
import animals_reef  # noqa: E402
from mesh_kit import Kit, rgb  # noqa: E402
from rig import Rig  # noqa: E402

OUT = os.path.join(ROOT, "assets", "fish")
args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
opt = lambda name: args[args.index(name) + 1] if name in args else None
only = opt("--only").split(",") if opt("--only") else None

# Low y, high y and length z of the first, part-built animals: tanks, hatch and hold pose were made for these
FIT = dict(
    fish=(0.4, 2.2, 3.0), tang=(0.2, 2.8, 2.7), puffer=(0.4, 2.0, 2.2), seahorse=(0.1, 3.3, 1.7), lionfish=(0.5, 2.8, 3.0),
    shark=(0.5, 2.6, 4.7), ray=(0.8, 1.3, 4.9), serpent=(0.9, 2.4, 6.9), eel=(0.8, 1.6, 4.6), octopus=(0.6, 3.0, 3.2),
    turtle=(0.7, 1.5, 3.0), jelly=(0.6, 3.2, 1.6), squid=(0.8, 1.8, 5.4), whale=(0.5, 2.2, 5.8), angler=(0.4, 2.9, 2.5),
)
TALL = ("jelly", "seahorse", "octopus")  # fitted by height, the rest by length


def batch_ids():
    folder = os.path.join(OUT, "parts")
    names = os.listdir(folder) if os.path.isdir(folder) else []
    return {i for n in names if n.endswith(".json") for i in json.load(open(os.path.join(folder, n), encoding="utf-8"))}


def species(skip_batches=True):
    skip = batch_ids() if skip_batches else set()
    s = open(os.path.join(ROOT, "src/shared/Config/Species.luau"), encoding="utf-8").read()
    for m in re.finditer(r'id = "(\w+)",\s+name = "[^"]+",\s+rarity = "\w+",\s+baseIncome = \d+,\s+look = \{(.*?)\}', s, re.S):
        if m[1] in skip:
            continue
        look = dict(id=m[1])
        for key, v in re.findall(r"(\w+) = (\"[^\"]*\"|[\w.]+)", m[2]):
            look[key] = v.strip('"') if v[0] == '"' else (True if v == "true" else float(v))
        look.update(b=rgb(look["body"]), a=rgb(look["accent"]), f=rgb(look["fin"]))
        yield look


def linear(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


DIRS = []
for _i in range(20):
    _z = 1 - 2 * (_i + 0.5) / 20
    _r = math.sqrt(1 - _z * _z)
    DIRS.append(Vector((math.cos(_i * 2.4) * _r, math.sin(_i * 2.4) * _r, _z)))


def occlusion(me, tree, reach=0.6):
    """Open sky per vertex, 0..1: darkens creases and joints so the shape reads without a texture."""
    out = np.ones(len(me.vertices))
    for i, vert in enumerate(me.vertices):
        n, hit, total = vert.normal, 0.0, 0.0
        o = vert.co + n * 0.015
        for d in DIRS:
            w = d.dot(n)
            if w > 0.1:
                total += w
                dist = tree.ray_cast(o, d, reach)[3]
                if dist is not None:
                    hit += w * (1 - dist / reach)
        out[i] = 1 - hit / max(total, 1e-6)
    return out


def join(arrays, faces):
    """Stack vertex arrays and shift each face list to match."""
    out, n = [], 0
    for v, f in zip(arrays, faces):
        out += [tuple(i + n for i in q) for q in f]
        n += len(v)
    return np.vstack(arrays), out


def armature(name, rig):
    """One skeleton per animal; every bone points up so the axes are easy to follow."""
    arm = bpy.data.objects.new(name, bpy.data.armatures.new(name))
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for bone, (parent, pos) in rig.bones.items():
        eb = arm.data.edit_bones.new(bone)
        eb.head = (pos[0], -pos[2], pos[1])
        eb.tail = (pos[0], -pos[2], pos[1] + 0.15)
        if parent:
            eb.parent = arm.data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def swim_sheet(groups, path):
    """One row per animal, one column per moment of the swim cycle, bent with rig.py's motion."""
    shown = []
    for objs, info, _, rig in groups:
        for i in range(4):
            copies = []
            for o in objs:
                c = o.copy()
                c.data = o.data.copy()
                c.parent = None
                c.modifiers.clear()
                bpy.context.scene.collection.objects.link(c)
                v = np.array([x.co for x in o.data.vertices])
                w = np.array(o["weights"]).reshape(len(v), -1)
                d = rig.deform(np.column_stack([v[:, 0], v[:, 2], -v[:, 1]]), w, i * math.pi / 2)
                c.data.vertices.foreach_set("co", np.column_stack([d[:, 0], -d[:, 2], d[:, 1]]).ravel())
                c.data.update()
                copies.append(c)
            shown.append((copies, info))
    render(shown, path, 4)


def build(look, sculpt=None, fit=None):
    """sculpt(kit) and fit (low y, high y, length, by height?) default to the plan's own."""
    k = Kit(zlib.crc32(look["id"].encode()))
    plan = look["plan"]
    if sculpt is None:
        f = getattr(animals_reef, plan, None) or getattr(animals_deep, plan)
        sculpt = lambda kit: f(kit, look, animals_reef.TWEAK.get(look["id"], {}))
    sculpt(k)
    every = np.vstack([p[0] for pieces in k.parts.values() for p in pieces])
    lo, hi = every.min(0), every.max(0)
    y0, y1, length, tall = fit or (*FIT[plan], plan in TALL)
    scale = (y1 - y0) / (hi[1] - lo[1]) if tall else length / (hi[2] - lo[2])
    shift = np.array([0, (y0 + y1) / 2 / scale - (lo[1] + hi[1]) / 2, -(lo[2] + hi[2]) / 2])

    def conv(v):  # Roblox axes -> Blender axes (glTF export turns them back)
        v = (v + shift) * scale
        return np.column_stack([v[:, 0], -v[:, 2], v[:, 1]])

    raw = [(part, p) for part, ps in k.parts.items() for p in ps]
    rig = Rig(plan, [(part, p[5], (p[0] + shift) * scale) for part, p in raw])
    pieces = [(part, conv(p[0]), *p[1:5], w) for (part, p), w in zip(raw, rig.weights)]
    arm = armature(look["id"], rig)
    verts, faces = join([p[1] for p in pieces], [p[2] for p in pieces])
    tree = BVHTree.FromPolygons([Vector(p) for p in verts], faces)
    objs, info = [], {}
    names = list(rig.bones)
    for part in k.parts:
        mine = [p for p in pieces if p[0] == part]
        V, F = join([p[1] for p in mine], [p[2] for p in mine])
        cols, smooth = [], []
        for _, v, f, c, flat, ao, _ in mine:
            c = np.clip(c, 0, 1)
            if ao and part != "Glow":
                me = bpy.data.meshes.new("tmp")
                me.from_pydata(v.tolist(), [], f)
                c = c * (0.5 + 0.5 * occlusion(me, tree))[:, None]
                bpy.data.meshes.remove(me)
            cols.append(c)
            smooth += [not flat] * len(f)
        C = np.vstack(cols)
        me = bpy.data.meshes.new(f"{look['id']}_{part}")
        me.from_pydata(V.tolist(), [], F)
        me.polygons.foreach_set("use_smooth", smooth)
        att = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        att.data.foreach_set("color", np.column_stack([linear(C), np.ones(len(C))]).ravel())
        me.set_sharp_from_angle(angle=math.radians(50))
        ob = bpy.data.objects.new(me.name, me)
        bpy.context.scene.collection.objects.link(ob)
        W = np.vstack([p[6] for p in mine])
        ob["weights"] = W.ravel().tolist() if opt("--swim") else 0
        for j, name in enumerate(names):
            rows = np.nonzero(W[:, j] > 0.004)[0]
            if len(rows):
                g = ob.vertex_groups.new(name=name)
                for i in rows:
                    g.add([int(i)], float(W[i, j]), "REPLACE")
        ob.parent = arm
        ob.modifiers.new("Armature", "ARMATURE").object = arm
        a, b = V.min(0), V.max(0)
        size, mid = b - a, (a + b) / 2
        r = lambda *q: [round(float(x), 3) for x in q]
        info[part] = dict(size=r(size[0], size[2], size[1]), pos=r(mid[0], mid[2], -mid[1]), tris=sum(len(q) - 2 for q in F))
        objs.append(ob)
    return objs, info, arm, rig


def material(name, rough, emit=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    nt.links.new(vc.outputs[0], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = rough
    if emit:
        nt.links.new(vc.outputs[0], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = emit
    return m


def render(groups, path, cols):
    """Contact sheet: one 3/4 front view per animal, left to right in list order."""
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.view_settings.view_transform = "Standard"
    sc.world = sc.world or bpy.data.worlds.new("World")
    sc.world.use_nodes = True
    bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value, bg.inputs[1].default_value = (0.35, 0.55, 0.75, 1), 0.75
    rows, tw, th = math.ceil(len(groups) / cols), 2.6, 2.1
    turn = Matrix.Rotation(math.radians(16), 3, "X") @ Matrix.Rotation(math.radians(180 + 48), 3, "Z")
    M = np.array(turn)
    for i, (objs, *_) in enumerate(groups):
        q = np.array([v.co for o in objs for v in o.data.vertices]) @ M.T
        lo, hi = q.min(0), q.max(0)
        s = min((tw - 0.15) / (hi[0] - lo[0]), (th - 0.15) / (hi[2] - lo[2]))
        at = np.array([(i % cols) * tw, 0, -(i // cols) * th]) - (lo + hi) / 2 * s
        for o in objs:
            o.matrix_world = Matrix.Translation(at) @ (turn * s).to_4x4()
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.rotation_euler = 3.2, (math.radians(48), 0, math.radians(-28))
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", max(cols * tw, rows * th)
    cam.location = ((cols - 1) * tw / 2, -20, -(rows - 1) * th / 2)
    cam.rotation_euler = (math.radians(90), 0, 0)
    for o in (sun, cam):
        sc.collection.objects.link(o)
    sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y = int(cols * tw * 150), int(rows * th * 150)
    sc.render.filepath = path
    for o in sc.objects:
        o.hide_render = o not in (sun, cam) and not any(o in g[0] for g in groups)
    bpy.ops.render.render(write_still=True)
    for o in (sun, cam):
        bpy.data.objects.remove(o)
    for g in groups:
        for o in g[0]:
            o.matrix_world = Matrix.Identity(4)


def materials():
    return {"Body": material("Body", 0.42), "Fin": material("Fin", 0.5), "Eye": material("Eye", 0.12), "Glow": material("Glow", 0.4, 1.2)}


def export(groups, path):
    """Writes the animals to one .glb. Run after any preview: it turns the colors to sRGB in place."""
    for objs, *_ in groups:
        for o in objs:
            # Roblox reads vertex colors as sRGB, although glTF says linear.
            data = o.data.color_attributes["Col"].data
            c = np.empty(len(data) * 4, np.float32)
            data.foreach_get("color", c)
            c = np.clip(c, 0, 1)
            rgb = c.reshape(-1, 4)[:, :3]
            rgb[:] = np.where(rgb <= 0.0031308, rgb * 12.92, 1.055 * rgb ** (1 / 2.4) - 0.055)
            data.foreach_set("color", c)
    bpy.ops.object.select_all(action="DESELECT")
    for objs, _, arm, _ in groups:
        for o in (arm, *objs):
            o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB", export_vertex_color="ACTIVE", export_yup=True, export_skins=True, export_animations=False)


def main():
    if not only:
        raise SystemExit("give --only <ids>: animals are exported by the creature batches (tools/blender/creatures_*.py)")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = materials()
    groups = []
    for look in species(False):
        if look["id"] not in only:
            continue
        objs, info, arm, rig = build(look)
        for o in objs:
            o.data.materials.append(mats[o.name.split("_")[1]])
        groups.append((objs, info, arm, rig))
        print("BUILT", look["id"], sum(p["tris"] for p in info.values()), flush=True)
    if opt("--preview"):
        for i in range(0, len(groups), 16):
            render(groups[i : i + 16], os.path.join(opt("--preview"), f"fish_{i // 16 + 1}.png"), 4)
    if opt("--swim"):
        swim_sheet(groups, os.path.join(opt("--swim"), "swim.png"))


if __name__ == "__main__":
    main()
