"""Remakes the aquarium tanks, plot floor, Expand stand, Top Earner stand and tank decor from WorldService (aquarium() and
buildPlots()) as meshes. Writes assets/world/tanks.glb, tanks.json and preview_tanks.png.

  blender -b --python tools/blender/world_tanks.py [-- --no-preview]

Every mesh is built in Roblox axes (studs, y up) and turned into Blender axes (x, -z, y); the glTF export turns it back.
Each mesh has its origin where tanks.json says (usually the plot center on the ground, or the stand center on the ground).
"""
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
from mesh_kit import rgb  # noqa: E402

OUT = os.path.join(ROOT, "assets", "world")
args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []

# --- numbers copied from WorldService ---
PLOT_X, PLOT_Z, PLOT_H = 30, 44, 0.6  # PLOT_SIZE
TANK_H = 13
GAP = 8  # doorway width
Y0 = PLOT_H
X0, X1, Z0, Z1 = -PLOT_X / 2, PLOT_X / 2, -PLOT_Z / 2, PLOT_Z / 2  # plot-local, center at 0
SAND, WATER = "#D9B877", "#1E90FF"
GLASS, RIM, TRIM, POST, CAP = "#BFF3FF", "#4FD8FF", "#2F7BFF", "#FF5FA2", "#FFD23F"
STAND_OFF = (10, 0, -28)  # Expand stand, plot-local (frontZ - 9 - PLOT_Z)
HERO_OFF = (-10, 0, -28)
CASTLE_OFF = (X0 + 3, Y0, Z1 - 2.3)
VENT_OFFS = [(X0 + PLOT_X * i / 4, Y0, Z1 - 1.5) for i in (1, 2, 3)]


class Shape:
    """Vertices, faces and per-vertex sRGB colors, in Roblox axes."""

    def __init__(self):
        self.v, self.f, self.c, self.smooth = [], [], [], []

    def add(self, v, f, color, smooth):
        n = len(self.v)
        self.v += [list(p) for p in v]
        self.f += [[i + n for i in q] for q in f]
        self.c += [rgb(color)] * len(v)
        self.smooth += [smooth] * len(f)

    def box(self, center, size, color):
        sx, sy, sz = (s / 2 for s in size)
        v = [(x * sx, y * sy, z * sz) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
        v = np.array(v) + center
        f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        self.add(v, f, color, False)

    def cylinder(self, center, radius, height, color, segs=24, smooth_sides=True):
        ring = [(math.cos(a) * radius, math.sin(a) * radius) for a in (2 * math.pi * i / segs for i in range(segs))]
        lo, hi = -height / 2, height / 2
        v = np.array([(x, lo, z) for x, z in ring] + [(x, hi, z) for x, z in ring]) + center
        side = [(i, (i + 1) % segs, segs + (i + 1) % segs, segs + i) for i in range(segs)]
        self.add(v, side, color, smooth_sides)
        for y, order in ((lo, 1), (hi, -1)):  # caps get their own flat vertices
            cv = np.array([(x, y, z) for x, z in ring]) + center
            idx = list(range(segs))[::order]
            self.add(cv, [idx], color, False)

    def sphere(self, center, diameter, color, rings=8, segs=16):
        r = diameter / 2
        v = [(0, r, 0)]
        for i in range(1, rings):
            t = math.pi * i / rings
            v += [(math.sin(t) * math.cos(a) * r, math.cos(t) * r, math.sin(t) * math.sin(a) * r)
                  for a in (2 * math.pi * j / segs for j in range(segs))]
        v.append((0, -r, 0))
        f = [(0, 1 + (j + 1) % segs, 1 + j) for j in range(segs)]
        for i in range(rings - 2):
            a, b = 1 + i * segs, 1 + (i + 1) * segs
            f += [(a + j, a + (j + 1) % segs, b + (j + 1) % segs, b + j) for j in range(segs)]
        last = 1 + (rings - 2) * segs
        f += [(len(v) - 1, last + j, last + (j + 1) % segs) for j in range(segs)]
        self.add(np.array(v) + center, f, color, True)


def srgb_to_linear(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def make(name, shape):
    v = np.array(shape.v, float)
    v = np.column_stack([v[:, 0], -v[:, 2], v[:, 1]])  # Roblox axes -> Blender axes
    me = bpy.data.meshes.new(name)
    me.from_pydata(v.tolist(), [], [tuple(reversed(q)) if False else tuple(q) for q in shape.f])
    # the face lists above are wound for Roblox axes; flipping y<->z mirrors them, so flip back
    me.polygons.foreach_set("use_smooth", shape.smooth)
    bpy.ops.object.mode_set(mode="OBJECT") if bpy.context.object else None
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    C = np.array(shape.c, float)
    att = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    att.data.foreach_set("color", np.column_stack([srgb_to_linear(C), np.ones(len(C))]).ravel())
    me.set_sharp_from_angle(angle=math.radians(50))
    # winding: (x, y, z) -> (x, -z, y) has determinant +1, so winding is already right; fix normals anyway
    import bmesh

    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.set_sharp_from_angle(angle=math.radians(50))
    return ob


# --- the pieces ---
def walls():
    """(center, size) of each tank wall along its length: 5 walls, front split by the doorway. Plot-local, Roblox axes."""
    h = GAP / 2
    out = []
    for a, b in (
        ((X0, Z0), (X0, Z1)),
        ((X1, Z0), (X1, Z1)),
        ((X0, Z1), (X1, Z1)),
        ((X0, Z0), (-h, Z0)),
        ((h, Z0), (X1, Z0)),
    ):
        out.append(((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, abs(b[0] - a[0]), abs(b[1] - a[1])))
    return out  # cx, cz, dx, dz (one of them is the length)


def along(w, thick, height, y, extra=0.0):
    cx, cz, dx, dz = w
    size = (thick, height, dz + extra) if dz > dx else (dx + extra, height, thick)
    return (cx, y, cz), size


def build():
    pieces = {}
    base = Shape()
    base.box((0, PLOT_H / 2, 0), (PLOT_X, PLOT_H, PLOT_Z), SAND)
    pieces["PlotBase"] = base

    glass = Shape()
    for w in walls():
        c, s = along(w, 0.4, TANK_H, Y0 + TANK_H / 2)
        glass.box(c, s, GLASS)
    pieces["TankGlass"] = glass

    frame = Shape()
    for w in walls():
        c, s = along(w, 1.4, 1.4, Y0 + 0.7, 1)
        frame.box(c, s, TRIM)
    h = GAP / 2
    for x, z in ((X0, Z0), (X1, Z0), (X0, Z1), (X1, Z1), (-h, Z0), (h, Z0)):
        frame.cylinder((x, Y0 + (TANK_H + 0.6) / 2, z), 0.9, TANK_H + 0.6, POST, 24)
        frame.sphere((x, Y0 + TANK_H + 1, z), 2.6, CAP)
    pieces["TankFrame"] = frame

    rim = Shape()
    for w in walls():
        c, s = along(w, 0.9, 0.6, Y0 + TANK_H, 0.9)
        rim.box(c, s, RIM)
    rim.box((0, Y0 + TANK_H, Z0), (GAP + 1, 1.2, 1.2), RIM)  # doorway arch
    pieces["TankRim"] = rim

    castle = Shape()  # origin on the floor under the keep
    castle.box((0, 1.5, 0), (3.4, 3, 2.4), "#FFE3B3")
    for dx in (-1.9, 1.9):
        castle.cylinder((dx, 2.2, 0), 0.8, 4.4, "#FFC9DE", 20)
        castle.sphere((dx, 4.6, 0), 2, "#7B5CFF")
    castle.box((0, 0.8, -1.25), (1.1, 1.6, 0.3), "#5A3A8C")
    pieces["TankCastle"] = castle

    ring = Shape()  # origin: vent point on the floor
    ring.cylinder((0, 0.25, 0), 0.9, 0.5, "#3ED3B0", 20)
    pieces["VentRing"] = ring
    ball = Shape()
    ball.sphere((0, 0.5, 0), 1.1, "#9FFFF0", 6, 12)
    pieces["VentBall"] = ball

    weed = Shape()  # unit stalk: 4.5 tall, centered like the cylinder it replaces; Size scales it to the part's height
    n, hh = 5, 4.5
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        r = 0.45 * (1 - 0.45 * (t0 + t1) / 2)
        weed.cylinder((math.sin(t0 * 3) * 0.12, -hh / 2 + (t0 + t1) / 2 * hh, 0), r, hh / n, "#2EBE5A", 10)
    pieces["Seaweed"] = weed

    unit_ball = Shape()  # 1 stud wide, white: Coral and Pebble set their own Color
    unit_ball.sphere((0, 0, 0), 1, "#FFFFFF", 6, 12)
    pieces["BallUnit"] = unit_ball

    rock = Shape()  # 1x1x1 with a chipped top; Size makes each rock
    rock.box((0, 0, 0), (1, 1, 1), "#8A93A6")
    for i, v in enumerate(rock.v):
        if v[1] > 0:
            rock.v[i] = [v[0] * 0.78, v[1], v[2] * 0.78]
    pieces["RockUnit"] = rock

    expand = Shape()  # origin: stand center on the ground
    expand.cylinder((0, 0.5, 0), 2.5, 1, "#2F9BFF", 32)
    pieces["ExpandBase"] = expand
    stand = Shape()
    stand.box((0, 2.7, 0), (2.4, 3.4, 2.4), "#FFD23D")
    pieces["ExpandStand"] = stand

    hero = Shape()
    hero.cylinder((0, 1, 0), 2.75, 2, "#E2DAEE", 32)
    pieces["HeroBase"] = hero
    top = Shape()
    top.cylinder((0, 2.2, 0), 2.3, 0.4, "#B0B4C8", 32)
    pieces["HeroTop"] = top
    return pieces


def info():
    mid = TANK_H / 2 + Y0
    wall_boxes = []
    for w in walls():
        c, s = along(w, 0.4, TANK_H, mid)
        wall_boxes.append({"center": c, "size": s})
    return {
        "_notes": "Roblox axes, studs. Offsets are from the plot center on the ground (x, 0, PLOT_Z) unless the mesh says otherwise. "
        "Import each mesh as a MeshPart, set Material/Color/Transparency as listed (vertex colors carry the look). "
        "Vertex colors are sRGB.",
        "PlotBase": {
            "replaces": "buildPlots(): part 'Base' (PLOT_SIZE 30x0.6x44, Sand)",
            "pivot": "plot center on the ground",
            "offset": [0, 0, 0],
            "material": "Sand",
            "collision": {"separate": True, "why": "floor; use a Box part", "boxes": [{"center": [0, 0.3, 0], "size": [30, 0.6, 44]}]},
            "note": "AquariumService tints Base.Color; MeshPart.Color multiplies the vertex colors, so leave Color white to keep #D9B877 and set tints as a ratio.",
        },
        "TankGlass": {
            "replaces": "aquarium(): 5 'Glass' parts (0.4 thick, 13 tall, SmoothPlastic/Glass)",
            "pivot": "plot center on the ground",
            "offset": [0, 0, 0],
            "material": "Glass",
            "transparency": 0.75,
            "castShadow": False,
            "collision": {"separate": True, "why": "keep the 5 walls solid; make the mesh CanCollide false", "boxes": wall_boxes},
        },
        "TankFrame": {
            "replaces": "aquarium(): 'Trim' x5 (#2F7BFF), 'Post' x6 (#FF5FA2, TANK_H+0.6 tall, 1.8 dia) and 'PostCap' x6 (#FFD23F balls, 2.6)",
            "pivot": "plot center on the ground",
            "offset": [0, 0, 0],
            "material": "SmoothPlastic",
            "collision": {"separate": True, "why": "posts and trim blocked the player; use boxes or Hull fidelity", "boxes": []},
        },
        "TankRim": {
            "replaces": "aquarium(): 'Rim' x5 and 'Arch' (#4FD8FF)",
            "pivot": "plot center on the ground",
            "offset": [0, 0, 0],
            "material": "Neon",
            "collision": {"separate": False, "why": "rim sits 13 studs up; the mesh can collide or not"},
        },
        "TankCastle": {
            "replaces": "aquarium(): 5 'Castle' parts (keep, two towers, two ball roofs, door)",
            "pivot": "floor point under the keep center",
            "offset": list(CASTLE_OFF),
            "material": "SmoothPlastic",
            "collision": {"separate": False, "why": "originals were CanCollide false"},
        },
        "VentRing": {
            "replaces": "aquarium(): 3 'VentRing' parts (#3ED3B0, 1.8 dia, 0.5 tall)",
            "pivot": "vent point on the floor",
            "offsets": [list(o) for o in VENT_OFFS],
            "material": "SmoothPlastic",
            "collision": {"separate": False},
        },
        "VentBall": {
            "replaces": "aquarium(): 3 'Vent' parts (neon balls, 1.1). Bubbles ParticleEmitter stays on it",
            "pivot": "vent point on the floor",
            "offsets": [list(o) for o in VENT_OFFS],
            "material": "Neon",
            "collision": {"separate": False},
        },
        "Seaweed": {
            "replaces": "aquarium(): 'Seaweed' parts (4 per tank, h 3-6, 0.9 dia). AquariumLife sways children named 'Seaweed'",
            "pivot": "stalk center (like the old cylinder)",
            "offset": "random per tank (spot())",
            "meshHeight": 4.5,
            "material": "SmoothPlastic",
            "collision": {"separate": False},
            "note": "Set Size.Y = h and Size.X/Z = 1 for 0.9 dia. Old colors alternated #2EBE5A / #1E9E4A; the mesh is #2EBE5A, tint the second with Color (0.66, 0.9, 0.8).",
        },
        "BallUnit": {
            "replaces": "aquarium(): 'Coral' balls (Color from coralColors, 1-2.2) and 'Pebble' balls (0.7-1.1)",
            "pivot": "ball center",
            "offset": "random per tank (spot())",
            "meshSize": [1, 1, 1],
            "material": "SmoothPlastic",
            "collision": {"separate": False},
            "note": "Vertex color is white, so set MeshPart.Color to the old part color.",
        },
        "RockUnit": {
            "replaces": "aquarium(): 'Rock' parts (#8A93A6, Slate, 1.5-3 x 0.8-1.6 x 1.5-3)",
            "pivot": "box center",
            "offset": "random per tank (spot())",
            "meshSize": [1, 1, 1],
            "material": "Slate",
            "collision": {"separate": False},
        },
        "ExpandBase": {
            "replaces": "buildPlots(): 'ExpandBase' (blue disc, 5 dia, 1 tall)",
            "pivot": "stand center on the ground",
            "offset": list(STAND_OFF),
            "material": "Plastic",
            "collision": {"separate": False},
        },
        "ExpandStand": {
            "replaces": "buildPlots(): 'ExpandStand' (yellow neon block 2.4x3.4x2.4)",
            "pivot": "stand center on the ground",
            "offset": list(STAND_OFF),
            "material": "Neon",
            "collision": {"separate": True, "why": "the ProximityPrompt, billboard and burst emitter live on the part: keep a 2.4x3.4x2.4 transparent part at y 2.7 as the anchor and show the mesh on top", "boxes": [{"center": [0, 2.7, 0], "size": [2.4, 3.4, 2.4]}]},
        },
        "HeroBase": {
            "replaces": "buildPlots(): 'HeroBase' (pale disc, 5.5 dia, 2 tall)",
            "pivot": "stand center on the ground",
            "offset": list(HERO_OFF),
            "material": "SmoothPlastic",
            "collision": {"separate": False},
        },
        "HeroTop": {
            "replaces": "buildPlots(): 'HeroTop' (neon disc, 4.6 dia, 0.4 tall). AquariumService recolors it per rarity",
            "pivot": "stand center on the ground",
            "offset": list(HERO_OFF),
            "material": "Neon",
            "collision": {"separate": False},
            "note": "Keep it a white-vertex-colored mesh or keep the Part: AquariumService sets heroTop.Color to a rarity color, and MeshPart.Color multiplies the #B0B4C8 vertex color.",
        },
        "_notRemade": {
            "Water": "the tinted water box stays a Part (Color changes, PointLight, TierBurst emitter)",
            "Sign / Entrance / Pad / HeroAnchor": "invisible anchor parts, no geometry",
            "plot signs": "WorldService has no visible sign geometry: 'Sign' is a transparent part with a BillboardGui (owner badge)",
        },
    }


# --- preview ---
def preview(pieces_obj):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE_NEXT"
    scene.render.resolution_x, scene.render.resolution_y = 1400, 900
    scene.render.filepath = os.path.join(OUT, "preview_tanks.png")

    def mat(name, alpha=1.0, emit=0.0, base=None):
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        nt = m.node_tree
        for n in list(nt.nodes):
            nt.nodes.remove(n)
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        if base is None:
            att = nt.nodes.new("ShaderNodeAttribute")
            att.attribute_name = "Col"
            nt.links.new(att.outputs["Color"], bsdf.inputs["Base Color"])
            if emit:
                nt.links.new(att.outputs["Color"], bsdf.inputs["Emission Color"])
        else:
            bsdf.inputs["Base Color"].default_value = base
        bsdf.inputs["Alpha"].default_value = alpha
        bsdf.inputs["Roughness"].default_value = 0.6
        if emit:
            bsdf.inputs["Emission Strength"].default_value = emit
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
        try:
            m.surface_render_method = "BLENDED"
        except Exception:
            m.blend_method = "BLEND"
        return m

    solid, neon, clear = mat("solid"), mat("neon", emit=1.0), mat("glass", alpha=0.25)
    water = mat("water", alpha=0.12, base=(*srgb_to_linear(rgb(WATER)), 1))
    ground = mat("ground", base=(*srgb_to_linear(rgb("#7DB855")), 1))
    NEON = {"TankRim", "ExpandStand", "VentBall", "HeroTop"}

    def place(name, off, scale=(1, 1, 1), rot=0.0):
        src = pieces_obj[name]
        o = src.copy()
        o.data = src.data.copy()
        o.data.materials.clear()
        o.data.materials.append(clear if name == "TankGlass" else neon if name in NEON else solid)
        o.location = Vector((off[0], -off[2], off[1]))
        o.scale = (scale[0], scale[2], scale[1])
        o.rotation_euler = (0, 0, rot)
        bpy.context.scene.collection.objects.link(o)

    for n in ("PlotBase", "TankGlass", "TankFrame", "TankRim"):
        place(n, (0, 0, 0))
    place("TankCastle", CASTLE_OFF)
    for o in VENT_OFFS:
        place("VentRing", o)
        place("VentBall", o)
    place("ExpandBase", STAND_OFF)
    place("ExpandStand", STAND_OFF)
    place("HeroBase", HERO_OFF)
    place("HeroTop", HERO_OFF)
    for i, (x, z, h) in enumerate([(-12.5, -12, 5), (-13, -6, 3.5), (13, 3, 6), (12.5, 10, 4)]):
        place("Seaweed", (x, Y0 + h / 2, z), (1, h / 4.5, 1))
    rng = np.random.default_rng(3)
    for col, (x, z, s) in zip(("#FF6B8A", "#FF9A3D", "#B05CFF", "#3ED3B0"), [(-12.8, 0, 1.8), (13, -9, 1.4), (-10, 15, 2.0), (6, 19, 1.5)]):
        o = pieces_obj["BallUnit"].copy()
        o.data = o.data.copy()
        o.data.materials.append(mat("c" + col, base=(*srgb_to_linear(rgb(col)), 1)))
        o.location = Vector((x, -z, Y0 + s * 0.35))
        o.scale = (s, s, s)
        bpy.context.scene.collection.objects.link(o)
    for x, z in [(-13, 8), (13.2, -3), (3, 20.5)]:
        o = pieces_obj["RockUnit"].copy()
        o.data = o.data.copy()
        o.data.materials.append(solid)
        o.location = Vector((x, -z, Y0 + 0.4))
        o.scale = (2.2, 2.2, 1.2)
        o.rotation_euler = (0, 0, float(rng.uniform(0, 6)))
        bpy.context.scene.collection.objects.link(o)
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, Y0 + (TANK_H - 0.6) / 2))
    w = bpy.context.object
    w.scale = (PLOT_X - 0.8, PLOT_Z - 0.8, TANK_H - 0.6)
    w.data.materials.append(water)
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -0.01))
    bpy.context.object.data.materials.append(ground)
    # lights + camera from the front, above
    bpy.ops.object.light_add(type="SUN", location=(0, 0, 50))
    sun = bpy.context.object
    sun.data.energy = 4
    sun.rotation_euler = (math.radians(50), 0, math.radians(-35))
    scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.78, 1.0, 1)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    cam_d = bpy.data.cameras.new("cam")
    cam_d.lens = 40
    cam = bpy.data.objects.new("cam", cam_d)
    scene.collection.objects.link(cam)
    cam.location = Vector((22, 105, 62))  # Blender +y is Roblox -z: front of the plot
    target = Vector((0, 8, 2))
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    bpy.ops.render.render(write_still=True)


def main():
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pieces = {name: make(name, shape) for name, shape in build().items()}
    tris = {n: sum(len(p.vertices) - 2 for p in o.data.polygons) for n, o in pieces.items()}
    assert max(tris.values()) < 5000, tris
    print("tris", tris)
    with open(os.path.join(OUT, "tanks.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump({**{k: v for k, v in info().items()}, "_tris": tris}, fh, indent=1)
    if "--no-preview" not in args:
        preview(pieces)
    # Roblox reads vertex colors as sRGB, although glTF says linear.
    for o in pieces.values():
        data = o.data.color_attributes["Col"].data
        c = np.empty(len(data) * 4, np.float32)
        data.foreach_get("color", c)
        c = np.clip(c, 0, 1)
        rgbv = c.reshape(-1, 4)[:, :3]
        rgbv[:] = np.where(rgbv <= 0.0031308, rgbv * 12.92, 1.055 * rgbv ** (1 / 2.4) - 0.055)
        data.foreach_set("color", c)
    bpy.ops.object.select_all(action="DESELECT")
    for o in pieces.values():
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(OUT, "tanks.glb"), use_selection=True, export_format="GLB",
        export_vertex_color="ACTIVE", export_yup=True, export_animations=False, export_materials="NONE",
    )


if __name__ == "__main__":
    main()
