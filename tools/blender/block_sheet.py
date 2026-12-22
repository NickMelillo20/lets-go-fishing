"""Contact sheet of the block models in Visual/Blocks (a look check without Studio).

lune run tools/export_blocks.luau models.json Regions01to04
blender -b --python tools/blender/block_sheet.py -- models.json sheet.png [columns] [id,id,... or -] [turn: 143 = animals, 20 = hooks]
"""
import json
import math
import sys

import bpy
from mathutils import Euler, Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1 :]
models = json.load(open(args[0]))
cols = int(args[2]) if len(args) > 2 else 6
if len(args) > 3 and args[3] != "-":
    models = sorted((m for m in models if m["id"] in args[3].split(",")), key=lambda m: args[3].split(",").index(m["id"]))
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
FLIP = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox axes -> Blender
mats = {}


def material(color, glow):
    if (color, glow) not in mats:
        m = bpy.data.materials.new(color)
        m.use_nodes = True
        p = m.node_tree.nodes["Principled BSDF"]
        rgb = [((int(color[i : i + 2], 16) / 255) ** 2.2) for i in (1, 3, 5)] + [1]
        p.inputs["Base Color"].default_value = rgb
        p.inputs["Roughness"].default_value = 0.7
        if glow:
            p.inputs["Emission Color"].default_value = rgb
            p.inputs["Emission Strength"].default_value = 1.0
        mats[(color, glow)] = m
    return mats[(color, glow)]


CUBE = [Vector((x, y, z)) for x in (-0.5, 0.5) for y in (-0.5, 0.5) for z in (-0.5, 0.5)]
FACES = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
CELL = 7.0
for i, m in enumerate(models):
    verts, faces, slots, used = [], [], [], []
    for b in m["boxes"]:
        rot = Matrix.Identity(4)
        for axis, deg in (("X", b["rx"]), ("Y", b["ry"]), ("Z", b["rz"])):
            rot = rot @ Matrix.Rotation(math.radians(deg), 4, axis)
        at = Matrix.Translation((b["x"], b["y"], b["z"])) @ rot @ Matrix.Diagonal((b["w"], b["h"], b["l"], 1))
        base = len(verts)
        verts += [at @ v for v in CUBE]
        faces += [[base + k for k in f] for f in FACES]
        mat = material(b["color"], b["name"] == "Glow")
        if mat not in used:
            used.append(mat)
        slots += [used.index(mat)] * 6
    lo = Vector([min(v[k] for v in verts) for k in range(3)])
    hi = Vector([max(v[k] for v in verts) for k in range(3)])
    size = max(hi - lo)
    me = bpy.data.meshes.new(m["id"])
    me.from_pydata([tuple(v) for v in verts], [], faces)
    for mat in used:
        me.materials.append(mat)
    for poly, s in zip(me.polygons, slots):
        poly.material_index = s
    ob = bpy.data.objects.new(m["id"], me)
    scene.collection.objects.link(ob)
    col, row = i % cols, i // cols
    # same 3/4 front view as AnimalPreview: the head comes toward the camera
    ob.matrix_world = (
        Matrix.Translation((col * CELL, 0, -row * CELL))
        @ Matrix.Rotation(math.radians(float(args[4]) if len(args) > 4 else 143), 4, "Z")
        @ Matrix.Scale(5.0 / size, 4)
        @ FLIP
        @ Matrix.Translation(-(lo + hi) / 2)
    )
    curve = bpy.data.curves.new("t", "FONT")
    curve.body, curve.size, curve.align_x = m["id"], 0.55, "CENTER"
    t = bpy.data.objects.new("t", curve)
    t.location, t.rotation_euler = (col * CELL, -4, -row * CELL - 3.2), Euler((math.pi / 2, 0, 0))
    curve.materials.append(material("#17181F", False))
    scene.collection.objects.link(t)
rows = math.ceil(len(models) / cols)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
cam.data.type, cam.data.ortho_scale = "ORTHO", max(cols, rows + 0.4) * CELL
cx, cz = (cols - 1) * CELL / 2, -(rows - 1) * CELL / 2
cam.location, cam.rotation_euler = (cx, -60, cz + 16), Euler((math.radians(75), 0, 0))
scene.collection.objects.link(cam)
scene.camera = cam
for rot, power in (((50, 0, 30), 3.2), ((60, 0, -50), 1.2)):
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.rotation_euler = power, Euler([math.radians(a) for a in rot])
    scene.collection.objects.link(sun)
world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.35, 0.5, 0.75, 1)
scene.world = world
engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in engines else "BLENDER_EEVEE_NEXT"
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x, scene.render.resolution_y = cols * 330, rows * 330
scene.render.filepath = args[1]
bpy.ops.render.render(write_still=True)
