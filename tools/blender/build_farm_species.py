"""Build the Farm prototype species as swappable Head/Body/Legs parts.

Run (headless):
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" -b --python tools/blender/build_farm_species.py

Outputs:
  assets/Farm/<Species>/<Species>_<Part>.fbx   one FBX per part, part origin per the socket contract
  assets/source/farm_species.blend             editable source (parts at origin, one collection per part)
  out/previews/farm_hybrids.png                pure-breds + hybrids side by side, for the art go/no-go

Socket contract (Blender units, model faces +X, Z up). Every body MUST accept these:
  Body origin = body center. NECK = (0.9, 0, 0.35), HIP = (0, 0, -0.45) relative to body origin.
  Head origin = neck joint. Legs origin = hip joint; legs hang down LEG_LEN[species].
"""

import math
import os

import bpy
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
NECK = Vector((0.9, 0, 0.35))
HIP = Vector((0, 0, -0.45))
LEG_LEN = {"Cow": 0.8, "Chicken": 0.95, "Pig": 0.55}
SPECIES_NAMES = {  # mirrors src/shared/Config/Species.luau
    "Cow": ("Moolini", "Moolo", "Moolini"),
    "Chicken": ("Cluckaroni", "Clucko", "Cluckaroni"),
    "Pig": ("Oinkello", "Oinko", "Porkello"),
}

_mats = {}


def mat(name, rgb):
    if name in _mats:
        return _mats[name]
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)  # Workbench preview
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*rgb, 1)  # FBX export
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.8
    _mats[name] = m
    return m


def M():
    return {
        "white": mat("White", (0.92, 0.92, 0.88)),
        "black": mat("Black", (0.05, 0.05, 0.05)),
        "pink": mat("Pink", (1.0, 0.55, 0.62)),
        "pigpink": mat("PigPink", (1.0, 0.62, 0.70)),
        "snout": mat("Snout", (0.92, 0.42, 0.52)),
        "cream": mat("Cream", (0.95, 0.88, 0.70)),
        "red": mat("Red", (0.90, 0.12, 0.10)),
        "yellow": mat("Yellow", (1.0, 0.78, 0.15)),
        "orange": mat("Orange", (1.0, 0.55, 0.10)),
        "grey": mat("Grey", (0.80, 0.80, 0.80)),
        "hoof": mat("Hoof", (0.25, 0.18, 0.15)),
    }


def _finish(obj, name, material, rot=(0, 0, 0), kind="box"):
    obj.name = name
    obj.rotation_euler = rot
    obj.data.materials.append(material)
    obj["kind"] = kind  # Roblox primitive used by SpeciesParts.luau: box | ball | cyl
    return obj


def box(name, loc, size, material, bevel=0.08, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=loc)
    obj = bpy.context.active_object
    obj.scale = Vector(size) / 2
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 1
    return _finish(obj, name, material, rot)


def ball(name, loc, scale, material, sub=2):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1, location=loc)
    obj = bpy.context.active_object
    obj.scale = scale if isinstance(scale, (tuple, list)) else (scale, scale, scale)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _finish(obj, name, material, kind="ball")


def cyl(name, loc, r, depth, material, rot=(0, 0, 0), verts=8):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc)
    return _finish(bpy.context.active_object, name, material, rot, kind="cyl")


# shortcut: Roblox has no cone primitive, so in-game cones are ellipsoids; real cones arrive with the mesh pass.
def cone(name, loc, r, depth, material, rot=(0, 0, 0), verts=8):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=0, depth=depth, location=loc)
    return _finish(bpy.context.active_object, name, material, rot, kind="ball")


def googly_eyes(o, x, y, z, r=0.13):
    m = M()
    out = []
    for s in (1, -1):
        out.append(ball("EyeWhite", o + Vector((x, s * y, z)), r, m["white"]))
        out.append(ball("Pupil", o + Vector((x + r * 0.75, s * y, z + 0.02)), r * 0.5, m["black"]))
    return out


# ---------- species parts (o = part origin per the contract) ----------


def cow_body(o):
    m = M()
    return [
        box("Torso", o, (2.0, 1.2, 1.1), m["white"], 0.18),
        box("Spot1", o + Vector((0.3, 0.6, 0.15)), (0.6, 0.04, 0.4), m["black"], 0.02),
        box("Spot2", o + Vector((-0.5, -0.6, 0.0)), (0.5, 0.04, 0.45), m["black"], 0.02),
        box("Spot3", o + Vector((-0.2, 0.1, 0.55)), (0.5, 0.4, 0.04), m["black"], 0.02),
        ball("Udder", o + Vector((-0.3, 0, -0.55)), (0.25, 0.25, 0.15), m["pink"]),
        cyl("Tail", o + Vector((-1.15, 0, 0.1)), 0.05, 0.6, m["white"], rot=(0, math.radians(35), 0)),
        ball("TailTuft", o + Vector((-1.32, 0, -0.18)), 0.1, m["black"], 1),
    ]


def cow_head(o):
    m = M()
    out = [
        box("Skull", o + Vector((0.35, 0, 0.3)), (0.8, 0.7, 0.65), m["white"], 0.12),
        box("Snout", o + Vector((0.78, 0, 0.12)), (0.25, 0.62, 0.36), m["pink"], 0.08),
        ball("NostrilL", o + Vector((0.91, 0.13, 0.16)), 0.05, m["black"], 1),
        ball("NostrilR", o + Vector((0.91, -0.13, 0.16)), 0.05, m["black"], 1),
        cone("HornL", o + Vector((0.25, 0.3, 0.75)), 0.07, 0.3, m["cream"]),
        cone("HornR", o + Vector((0.25, -0.3, 0.75)), 0.07, 0.3, m["cream"]),
        box("EarL", o + Vector((0.3, 0.45, 0.45)), (0.15, 0.28, 0.1), m["white"], 0.03),
        box("EarR", o + Vector((0.3, -0.45, 0.45)), (0.15, 0.28, 0.1), m["white"], 0.03),
    ]
    return out + googly_eyes(o, 0.68, 0.2, 0.47)


def cow_legs(o):
    m = M()
    out = []
    for x in (0.6, -0.6):
        for y in (0.35, -0.35):
            out.append(cyl("Leg", o + Vector((x, y, -0.35)), 0.14, 0.7, m["white"]))
            out.append(cyl("Hoof", o + Vector((x, y, -0.75)), 0.16, 0.1, m["black"]))
    return out


def chicken_body(o):
    m = M()
    return [
        ball("Torso", o, (1.0, 0.75, 0.8), m["white"]),
        ball("WingL", o + Vector((-0.05, 0.72, 0.05)), (0.5, 0.12, 0.35), m["grey"]),
        ball("WingR", o + Vector((-0.05, -0.72, 0.05)), (0.5, 0.12, 0.35), m["grey"]),
        ball("Tail1", o + Vector((-0.95, 0, 0.45)), (0.15, 0.1, 0.35), m["white"], 1),
        ball("Tail2", o + Vector((-0.9, 0.15, 0.4)), (0.12, 0.08, 0.3), m["white"], 1),
        ball("Tail3", o + Vector((-0.9, -0.15, 0.4)), (0.12, 0.08, 0.3), m["white"], 1),
    ]


def chicken_head(o):
    m = M()
    out = [
        ball("Skull", o + Vector((0.2, 0, 0.5)), (0.38, 0.36, 0.42), m["white"]),
        cone("Beak", o + Vector((0.62, 0, 0.48)), 0.11, 0.3, m["yellow"], rot=(0, math.radians(90), 0)),
        ball("Wattle", o + Vector((0.5, 0, 0.28)), (0.07, 0.06, 0.12), m["red"], 1),
    ]
    for i, dx in enumerate((-0.12, 0.02, 0.16)):
        out.append(ball(f"Comb{i}", o + Vector((0.15 + dx, 0, 0.95 - abs(dx) * 0.5)), 0.1, m["red"], 1))
    return out + googly_eyes(o, 0.45, 0.17, 0.62, 0.11)


def chicken_legs(o):
    m = M()
    out = []
    for y in (0.25, -0.25):
        out.append(cyl("Leg", o + Vector((0, y, -0.45)), 0.06, 0.9, m["orange"], verts=6))
        out.append(box("ToeFront", o + Vector((0.14, y, -0.92)), (0.34, 0.08, 0.05), m["orange"], 0))
        out.append(box("ToeBack", o + Vector((-0.08, y, -0.92)), (0.14, 0.08, 0.05), m["orange"], 0))
    return out


def pig_body(o):
    m = M()
    bpy.ops.mesh.primitive_torus_add(
        major_radius=0.12, minor_radius=0.04, location=o + Vector((-1.08, 0, 0.2)), rotation=(math.radians(90), 0, 0)
    )
    tail = _finish(bpy.context.active_object, "Tail", m["pigpink"], (math.radians(90), 0, 0), kind="ball")
    return [ball("Torso", o, (1.05, 0.75, 0.68), m["pigpink"]), tail]


def pig_head(o):
    m = M()
    out = [
        ball("Skull", o + Vector((0.3, 0, 0.25)), (0.48, 0.45, 0.45), m["pigpink"]),
        cyl("Snout", o + Vector((0.78, 0, 0.18)), 0.2, 0.15, m["snout"], rot=(0, math.radians(90), 0), verts=10),
        ball("NostrilL", o + Vector((0.86, 0.07, 0.18)), 0.04, m["black"], 1),
        ball("NostrilR", o + Vector((0.86, -0.07, 0.18)), 0.04, m["black"], 1),
        cone("EarL", o + Vector((0.25, 0.3, 0.68)), 0.12, 0.22, m["pigpink"], rot=(math.radians(-20), 0, 0)),
        cone("EarR", o + Vector((0.25, -0.3, 0.68)), 0.12, 0.22, m["pigpink"], rot=(math.radians(20), 0, 0)),
    ]
    return out + googly_eyes(o, 0.68, 0.2, 0.42)


def pig_legs(o):
    m = M()
    out = []
    for x in (0.55, -0.55):
        for y in (0.35, -0.35):
            out.append(cyl("Leg", o + Vector((x, y, -0.22)), 0.14, 0.45, m["pigpink"]))
            out.append(cyl("Hoof", o + Vector((x, y, -0.5)), 0.15, 0.1, m["hoof"]))
    return out


PARTS = {
    "Cow": {"Head": cow_head, "Body": cow_body, "Legs": cow_legs},
    "Chicken": {"Head": chicken_head, "Body": chicken_body, "Legs": chicken_legs},
    "Pig": {"Head": pig_head, "Body": pig_body, "Legs": pig_legs},
}

# ---------- helpers ----------


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for coll in list(bpy.data.collections):
        bpy.data.collections.remove(coll)


def build_part(species, part, origin):
    objs = PARTS[species][part](Vector(origin))
    bpy.ops.object.empty_add(location=origin)
    root = bpy.context.active_object
    root.name = f"{species}_{part}"
    for obj in objs:
        obj.parent = root
        obj.matrix_parent_inverse = root.matrix_world.inverted()
    return root, objs


def build_hybrid(head, body, legs, pos):
    body_z = HIP.length + LEG_LEN[legs]  # legs touch z=0
    base = Vector(pos) + Vector((0, 0, body_z))
    build_part(body, "Body", base)
    build_part(head, "Head", base + NECK)
    build_part(legs, "Legs", base + HIP)


def hybrid_name(head, body, legs):
    if head == body == legs:
        return SPECIES_NAMES[head][0]
    return f"{SPECIES_NAMES[head][1]} {SPECIES_NAMES[legs][2]}"


# Blender (X fwd, Y left, Z up) -> Roblox (-Z fwd, +X right, Y up)
C = Matrix(((0, -1, 0), (0, 0, 1), (-1, 0, 0)))


def hexcol(rgb):
    return "#%02X%02X%02X" % tuple(round(max(0.0, min(1.0, c)) * 255) for c in rgb)


def fmt(values, digits):
    return ", ".join(f"{v:.{digits}f}" for v in values)


def emit_part(objs):
    bpy.context.view_layer.update()
    lines = []
    for obj in objs:
        mw = obj.matrix_world
        pos = C @ mw.translation
        rot = C @ mw.to_3x3().normalized() @ C.transposed()
        d = obj.dimensions
        nums = [pos.x, pos.y, pos.z] + [rot[i][j] for i in range(3) for j in range(3)]
        lines.append(
            f'\t\t\t\t{{ k = "{obj["kind"]}", s = {{ {fmt((d.y, d.z, d.x), 3)} }}, '
            f'cf = {{ {fmt(nums, 4)} }}, c = "{hexcol(obj.data.materials[0].diffuse_color[:3])}" }},'
        )
    return lines


# ---------- 1. library + FBX export + Roblox primitive config ----------

luau = [
    "--!strict",
    "-- GENERATED by tools/blender/build_farm_species.py. Do not edit by hand.",
    "-- Roblox space, Blender units (AnimalBuilder scales to studs). cf = x, y, z, then row-major rotation.",
    "return {",
    f"\tneck = {{ {fmt(C @ NECK, 3)} }},",
    f"\thip = {{ {fmt(C @ HIP, 3)} }},",
    "\tspecies = {",
]

clear_scene()
for species in PARTS:
    luau.append(f"\t\t{species} = {{")
    luau.append(f"\t\t\tlegLen = {LEG_LEN[species]},")
    for part in ("Head", "Body", "Legs"):
        root, objs = build_part(species, part, (0, 0, 0))
        luau.append(f"\t\t\t{part} = {{")
        luau.extend(emit_part(objs))
        luau.append("\t\t\t},")
        bpy.ops.object.select_all(action="DESELECT")
        root.select_set(True)
        for obj in objs:
            obj.select_set(True)
        out_dir = os.path.join(ROOT, "assets", "Farm", species)
        os.makedirs(out_dir, exist_ok=True)
        bpy.ops.export_scene.fbx(
            filepath=os.path.join(out_dir, f"{species}_{part}.fbx"),
            use_selection=True,
            object_types={"EMPTY", "MESH"},
            use_mesh_modifiers=True,
        )
        # keep library tidy in the .blend: one collection per part, hidden except Cow
        coll = bpy.data.collections.new(f"{species}_{part}")
        bpy.context.scene.collection.children.link(coll)
        for obj in [root, *objs]:
            for c in obj.users_collection:
                c.objects.unlink(obj)
            coll.objects.link(obj)
        if species != "Cow":
            coll.hide_viewport = True
    luau.append("\t\t},")

luau += ["\t},", "}", ""]
with open(os.path.join(ROOT, "src", "shared", "Config", "SpeciesParts.luau"), "w", newline="\n") as f:
    f.write("\n".join(luau))

os.makedirs(os.path.join(ROOT, "assets", "source"), exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "assets", "source", "farm_species.blend"))

# ---------- 2. preview render ----------

clear_scene()
COMBOS = [
    ("Cow", "Cow", "Cow"),
    ("Chicken", "Chicken", "Chicken"),
    ("Pig", "Pig", "Pig"),
    ("Chicken", "Cow", "Pig"),
    ("Pig", "Chicken", "Cow"),
    ("Cow", "Pig", "Chicken"),
]
SPACING = 4.2
x0 = -SPACING * (len(COMBOS) - 1) / 2

bpy.ops.object.camera_add(location=(4, -16, 6.5))
cam = bpy.context.active_object
cam.data.type = "ORTHO"
cam.data.ortho_scale = 27
bpy.context.scene.camera = cam
bpy.ops.object.empty_add(location=(0, 0, 1.2))
target = bpy.context.active_object
track = cam.constraints.new("TRACK_TO")
track.target = target
track.track_axis = "TRACK_NEGATIVE_Z"
track.up_axis = "UP_Y"

for i, (h, b, l) in enumerate(COMBOS):
    x = x0 + i * SPACING
    build_hybrid(h, b, l, (x, 0, 0))
    bpy.ops.object.text_add(location=(x, -1.8, 0.05))
    label = bpy.context.active_object
    label.data.body = hybrid_name(h, b, l)
    label.data.align_x = "CENTER"
    label.data.size = 0.42
    label.data.materials.append(M()["black"])
    t = label.constraints.new("TRACK_TO")
    t.target = cam
    t.track_axis = "TRACK_Z"
    t.up_axis = "UP_Y"

bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, 0))
bpy.context.active_object.data.materials.append(mat("Ground", (0.55, 0.78, 0.45)))

scene = bpy.context.scene
scene.render.engine = "BLENDER_WORKBENCH"
shading = scene.display.shading
shading.light = "STUDIO"
shading.color_type = "MATERIAL"
shading.show_shadows = True
shading.show_cavity = True
shading.show_object_outline = True
scene.world = scene.world or bpy.data.worlds.new("World")
scene.world.color = (0.62, 0.82, 1.0)
scene.render.resolution_x = 2400
scene.render.resolution_y = 760
out_png = os.path.join(ROOT, "out", "previews", "farm_hybrids.png")
os.makedirs(os.path.dirname(out_png), exist_ok=True)
scene.render.filepath = out_png
bpy.ops.render.render(write_still=True)
print("PREVIEW", out_png)
