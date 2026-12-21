"""Remakes the scenery WorldService.luau builds from Parts (dock, paths, training pond, fence, rocks, crates)
as low-poly meshes with vertex colors. Terrain, tanks, plots, stalls and shops are not here.
Writes assets/world/map.glb, assets/world/map.json and assets/world/preview_map.png.

  blender -b --python tools/blender/world_map.py

Coordinates are Roblox ones (1 stud = 1 unit). Blender (x, y, z) = Roblox (x, -z, y); the glTF exporter turns that back.
"""
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
from mesh_kit import rgb  # noqa: E402

OUT = os.path.join(ROOT, "assets", "world")
os.makedirs(OUT, exist_ok=True)

# Constants copied from WorldService.luau / Config/Economy.luau
LAKE_X, LAKE_NEAR, LAKE_FAR, LAKE_DEPTH, DOCK_LENGTH = 42, -42, -126, 24, 34
ROW_X, LAWN_END, ROW_END = 68, -4, 66
PLOT_SPACING, PLOT_COUNT, PLOT_Z, PLOT_SIZE_Z = 34, 4, 42, 44
TRAIN_CENTER = (-20, 0, -16)
TRAIN_R = 10  # Economy.training.radius
WOOD, DECK, CRATE, PATH, SAND = "#B27D52", "#E08A3C", "#C9A26B", "#56609C", "#D6AE78"

CUBE = [  # unit-cube faces, counter-clockwise seen from outside
    ((1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)),
    ((-1, -1, 1), (-1, 1, 1), (-1, 1, -1), (-1, -1, -1)),
    ((-1, 1, -1), (-1, 1, 1), (1, 1, 1), (1, 1, -1)),
    ((-1, -1, 1), (-1, -1, -1), (1, -1, -1), (1, -1, 1)),
    ((1, -1, 1), (1, 1, 1), (-1, 1, 1), (-1, -1, 1)),
    ((-1, -1, -1), (-1, 1, -1), (1, 1, -1), (1, -1, -1)),
]
TOP_LIGHT = (1.0, 1.0, 1.12, 0.8, 0.93, 0.93)  # per-face brightness, so boxes read as solid


class Mesh:
    """Flat-shaded polygons with one color each. Roblox axes."""

    def __init__(self):
        self.V, self.F, self.C = [], [], []

    def poly(self, pts, col):
        n = len(self.V)
        self.V += [tuple(float(x) for x in p) for p in pts]
        self.F.append(tuple(range(n, n + len(pts))))
        self.C += [col] * len(pts)

    def box(self, center, size, hexcol, top=1.0, jitter=0.0, seed=0):
        """Box; `top` < 1 pulls the +Y corners in (a rock), `jitter` nudges every corner."""
        rng = np.random.default_rng(seed)
        base = rgb(hexcol)
        corner = {}
        for f in CUBE:
            for c in f:
                if c not in corner:
                    s = top if c[1] > 0 else 1.0
                    j = rng.uniform(-jitter, jitter, 3)
                    corner[c] = np.array([c[0] * s, c[1], c[2] * s]) * 0.5 * np.asarray(size) + np.asarray(center) + j
        for f, k in zip(CUBE, TOP_LIGHT):
            self.poly([corner[c] for c in f], np.clip(base * k, 0, 1))

    def cyl(self, center, radius, height, hexcol, seg=24):
        base = rgb(hexcol)
        cx, cy, cz = center
        ring = [(cx + radius * math.cos(a), cz + radius * math.sin(a)) for a in (i / seg * math.tau for i in range(seg))]
        lo, hi = cy - height / 2, cy + height / 2
        for i in range(seg):
            (x0, z0), (x1, z1) = ring[i], ring[(i + 1) % seg]
            self.poly([(x0, lo, z0), (x0, hi, z0), (x1, hi, z1), (x1, lo, z1)][::-1], base * 0.85)
        self.poly([(x, hi, z) for x, z in ring][::-1], np.clip(base * 1.1, 0, 1))
        self.poly([(x, lo, z) for x, z in ring], base * 0.7)

    def bounds(self):
        a = np.array(self.V)
        return a.min(0), a.max(0)


def legs():
    """Fence legs: WorldService.outline(1) minus the far-shore leg, ends clamped to the shore, as (a, b)."""
    out = 1
    lawn, row, far = LAKE_X + out, ROW_X + out, LAKE_FAR - out
    shoulder, back = LAWN_END - out, ROW_END + out
    ring = [(lawn, far), (lawn, shoulder), (row, shoulder), (row, back), (-row, back), (-row, shoulder), (-lawn, shoulder), (-lawn, far), (lawn, far)]
    res = []
    for i in range(len(ring) - 2):  # the last leg is the far shore: no fence
        (ax, az), (bx, bz) = ring[i], ring[i + 1]
        res.append(((ax, max(az, LAKE_NEAR)), (bx, max(bz, LAKE_NEAR))))
    return res


def build():
    """Returns {name: (Mesh, info)}; info holds the json fields except bounds/placements."""
    M = {}
    deckZ = LAKE_NEAR - DOCK_LENGTH / 2 + 2  # -57

    m = Mesh()  # deck: 14 planks, alternating shade like WoodPlanks
    for k in range(14):
        m.box((-6.5 + k, 0.5, deckZ), (1, 1, DOCK_LENGTH), DECK if k % 2 else "#D07F36")
    M["Dock"] = (m, dict(replaces="buildDock: Part 'Dock' (WoodPlanks)", pivot="world origin; mesh is already at its Roblox position"))

    m = Mesh()
    for (x, z), (sx, sz) in [((-7, deckZ), (0.4, DOCK_LENGTH)), ((7, deckZ), (0.4, DOCK_LENGTH)), ((0, deckZ - 17), (14, 0.4)), ((0, deckZ + 17), (14, 0.4))]:
        m.box((x, 1.05, z), (sx, 0.1, sz), "#FFB020")
    M["DockEdge"] = (m, dict(replaces="buildDock: 4 'ZoneEdge' Neon strips", pivot="world origin", glow=True))

    m = Mesh()
    m.box((0, 0, 0), (1, LAKE_DEPTH, 1), WOOD)
    posts = [dict(pos=[x, -LAKE_DEPTH / 2 + 1, z]) for z in (LAKE_NEAR - 8, LAKE_NEAR - 20, LAKE_NEAR - DOCK_LENGTH + 4) for x in (-6.5, 6.5)]
    M["DockPost"] = (m, dict(replaces="buildDock: 6 'Post' Parts (1x24x1, run down into the lake)", pivot="center", placements=posts))

    m = Mesh()
    m.box((0, 0, 0), (2, 1.2, 2), CRATE)
    m.box((0, 0.66, 0), (2.1, 0.12, 2.1), "#B98E55")  # lid rim
    crates = [dict(pos=[x, 1.6, z]) for z in (LAKE_NEAR - 10, LAKE_NEAR - 18, LAKE_NEAR - 26) for x in (-5.5, 5.5)]
    M["DockCrate"] = (m, dict(replaces="buildDock: 6 'Crate1..6' Parts (2x1.2x2)", pivot="center", placements=crates))

    m = Mesh()  # paths, in world position
    pondEdgeX = TRAIN_CENTER[0] + TRAIN_R
    m.box((0, 0.1, (LAKE_NEAR - 2) / 2), (10, 0.2, -LAKE_NEAR - 2), PATH)
    m.box(((pondEdgeX - 5) / 2, 0.1, TRAIN_CENTER[2]), (-5 - pondEdgeX, 0.2, 6), PATH)
    m.box((0, 0.1, 7), (10, 0.2, 4), PATH)
    m.box((0, 0.1, PLOT_Z - PLOT_SIZE_Z / 2 - 6), (PLOT_SPACING * PLOT_COUNT, 0.2, 10), SAND)
    M["Paths"] = (m, dict(replaces="buildMap: Parts PathNorth, PathPond, PathSouth (indigo) and PlotRoad (sand)", pivot="world origin"))

    c = TRAIN_CENTER
    m = Mesh()
    m.cyl((0, 0.11, 0), TRAIN_R + 0.6, 0.22, "#FF8A3D")
    M["PondRing"] = (m, dict(replaces="buildTrainingPond: Part 'Ring' (Neon disc)", pivot="pond center on the ground", glow=True, placements=[dict(pos=list(c))]))
    m = Mesh()
    m.cyl((0, 0.15, 0), TRAIN_R, 0.3, "#F1D39A")
    M["PondBeach"] = (m, dict(replaces="buildTrainingPond: Part 'Beach' (Sand disc)", pivot="pond center on the ground", placements=[dict(pos=list(c))]))
    m = Mesh()
    m.cyl((0, 0.225, 0), 6, 0.45, "#3DB8FF")
    M["PondWater"] = (m, dict(replaces="buildTrainingPond: Part 'Water' (Glass, Transparency 0.1, CanCollide true)", pivot="pond center on the ground", placements=[dict(pos=list(c))]))

    for tag, col in (("A", "#A0968A"), ("B", "#B9AE9F")):  # even i is A, odd i is B
        m = Mesh()
        m.box((0, 0, 0), (1, 1, 1), col, top=0.78, jitter=0.05, seed=ord(tag))
        pl = []
        for i in range(1, 17):
            if (i % 2 == 0) == (tag == "A"):
                ang = i / 16 * math.tau
                pl.append(dict(pos=[c[0] + math.cos(ang) * 6.6, 0.5, c[2] + math.sin(ang) * 6.6], yawDeg=round(math.degrees(-ang + math.pi / 2), 3), rollDeg=(i % 2) * 8, scale=[2.6, round(1 + (i % 3) * 0.3, 3), 1.6]))
        M[f"PondRock{tag}"] = (m, dict(replaces=f"buildTrainingPond: 'Rock' Parts, i {'even' if tag == 'A' else 'odd'}", pivot="center; unit size, scale = Part size", placements=pl))

    ls = legs()
    m = Mesh()
    m.box((0, 0, 0), (0.5, 0.8, 1), "#FFFFFF")
    rails = []
    for (ax, az), (bx, bz) in ls:
        L = math.hypot(bx - ax, bz - az)
        if L < 1e-6:
            continue
        for y in (1.5, 3):
            rails.append(dict(pos=[(ax + bx) / 2, y, (az + bz) / 2], yawDeg=round(math.degrees(math.atan2(bx - ax, bz - az)), 3), scale=[1, 1, round(L, 3)]))
    M["FenceRail"] = (m, dict(replaces="buildBorder: 'Rail' Parts (2 per leg); unit length on Z, scale.z = leg length", pivot="center", placements=rails))

    m = Mesh()
    m.box((0, 0, 0), (1.4, 4.4, 1.4), "#FF6B5E")
    m.box((0, 2.3, 0), (1.7, 0.3, 1.7), "#E0564A")  # cap
    fp = []
    for i, ((ax, az), (bx, bz)) in enumerate(ls):
        L = math.hypot(bx - ax, bz - az)
        steps = math.ceil(L / 12)
        for k in range(steps + 1):
            if k > 0 or i == 0:  # corners belong to the leg that ends there
                t = k / steps
                fp.append(dict(pos=[round(ax + (bx - ax) * t, 3), 2, round(az + (bz - az) * t, 3)]))
    M["FencePost"] = (m, dict(replaces="buildBorder: 'FencePost' Parts (1.4x4.4x1.4)", pivot="center", placements=fp))
    return M


def to_blender(mesh, name, glow):
    V = np.array(mesh.V)
    V = np.column_stack([V[:, 0], -V[:, 2], V[:, 1]])  # Roblox -> Blender
    me = bpy.data.meshes.new(name)
    me.from_pydata(V.tolist(), [], mesh.F)
    me.polygons.foreach_set("use_smooth", [False] * len(mesh.F))
    C = np.clip(np.array(mesh.C), 0, 1)
    lin = np.where(C <= 0.04045, C / 12.92, ((C + 0.055) / 1.055) ** 2.4)
    att = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    att.data.foreach_set("color", np.column_stack([lin, np.ones(len(lin))]).ravel())
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.data.materials.append(material(name, 0.6, 1.6 if glow else 0.0))
    return ob


def material(name, rough, emit):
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


def plane(name, x0, x1, z0, z1, y, col):
    """Preview-only ground; never exported."""
    me = bpy.data.meshes.new(name)
    me.from_pydata([(x0, -z0, y), (x1, -z0, y), (x1, -z1, y), (x0, -z1, y)], [], [(0, 1, 2, 3)])
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (*(rgb(col) ** 2.2), 1)
    ob.data.materials.append(m)
    return ob


def preview(protos, M, path):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.view_settings.view_transform = "Standard"
    sc.world = sc.world or bpy.data.worlds.new("World")
    sc.world.use_nodes = True
    bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value, bg.inputs[1].default_value = (0.55, 0.75, 0.95, 1), 0.9
    temp = [plane("grass", -110, 110, -150, 90, -0.05, "#7DB855"), plane("lake", -LAKE_X, LAKE_X, LAKE_FAR, LAKE_NEAR, 0.0, "#1E90FF")]
    for name, (mesh, info) in M.items():
        pl = info.get("placements")
        ob = protos[name]
        if pl is None:
            continue
        ob.hide_render = True  # prototype hidden; drawn through the placements
        for p in pl:
            o = bpy.data.objects.new(name, ob.data)
            bpy.context.scene.collection.objects.link(o)
            x, y, z = p["pos"]
            o.matrix_world = (
                Matrix.Translation((x, -z, y))
                @ Matrix.Rotation(-math.radians(p.get("yawDeg", 0)), 4, "Z")  # Roblox yaw about +Y is -Z in Blender
                @ Matrix.Rotation(math.radians(p.get("rollDeg", 0)), 4, "Y")
                @ Matrix.Diagonal((*(np.array(p.get("scale", [1, 1, 1]))[[0, 2, 1]]), 1))
            )
            temp.append(o)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.rotation_euler = 3.2, (math.radians(50), 0, math.radians(-30))
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", 150
    cam.data.clip_end = 1000
    tilt = math.radians(58)
    d = np.array([0, math.sin(tilt), -math.cos(tilt)])
    cam.location = np.array([0, 40, 0]) - d * 300
    cam.rotation_euler = (tilt, 0, 0)
    for o in (sun, cam):
        sc.collection.objects.link(o)
    sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y = 1600, 1200
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    for o in temp + [sun, cam]:
        bpy.data.objects.remove(o)
    for ob in protos.values():
        ob.hide_render = False


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    M = build()
    protos, meta = {}, {}
    tris = 0
    for name, (mesh, info) in M.items():
        protos[name] = to_blender(mesh, name, info.get("glow", False))
        lo, hi = mesh.bounds()
        n = sum(len(f) - 2 for f in mesh.F)
        tris += n * (len(info["placements"]) if info.get("placements") else 1)
        meta[name] = dict(
            replaces=info["replaces"],
            pivot=info["pivot"],
            size=[round(float(x), 3) for x in hi - lo],
            bboxCenter=[round(float(x), 3) for x in (hi + lo) / 2],  # importer puts the MeshPart origin here
            tris=n,
        )
        for k in ("placements", "glow"):
            if k in info:
                meta[name][k] = info[k]
    preview(protos, M, os.path.join(OUT, "preview_map.png"))
    for ob in protos.values():  # Roblox reads vertex colors as sRGB, although glTF says linear
        data = ob.data.color_attributes["Col"].data
        c = np.empty(len(data) * 4, np.float32)
        data.foreach_get("color", c)
        rgbv = np.clip(c, 0, 1).reshape(-1, 4)[:, :3]
        rgbv[:] = np.where(rgbv <= 0.0031308, rgbv * 12.92, 1.055 * rgbv ** (1 / 2.4) - 0.055)
        data.foreach_set("color", np.clip(c, 0, 1))
    bpy.ops.object.select_all(action="DESELECT")
    for ob in protos.values():
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "map.glb"), use_selection=True, export_format="GLB", export_vertex_color="ACTIVE", export_yup=True, export_animations=False)
    deckZ = LAKE_NEAR - DOCK_LENGTH / 2 + 2
    doc = dict(
        note="Roblox axes, 1 stud = 1 unit. Placements: pos is the part center; yawDeg is Part rotation about +Y (CFrame.Angles); scale multiplies the unit mesh.",
        dock=dict(
            deckCenter=[0, 0.5, deckZ],
            deckSize=[14, 1, DOCK_LENGTH],
            deckX=[-7, 7],
            deckZ=[round(deckZ - DOCK_LENGTH / 2, 3), round(deckZ + DOCK_LENGTH / 2, 3)],
            deckTopY=1,
            serverCheck="WorldService.onDock: |x| <= 7 + 3, |z - (-57)| <= 17 + 3, y in (-2, 14) relative to the 'Dock' Part. The Part named 'Dock' must stay, same size and place, for the check to work.",
        ),
        collision=dict(
            solid=["Dock", "DockPost", "DockCrate", "Paths", "PondBeach", "PondWater", "PondRockA", "PondRockB"],
            noCollide=["DockEdge", "PondRing", "FenceRail", "FencePost"],
            notes="Fence is decoration; the invisible Wall Parts (outline(1), 100 tall) still block, and stay Parts. Keep the 'Dock' Part for onDock. Training check is distance from (-20,0,-16) <= 10, not a part.",
        ),
        notReplaced="Terrain and hills, tanks and plots, stalls and shops, spawn pad (SpawnLocation), Guides chevrons (WorldHints finds them by name), ZoneSign, all billboards. WorldService builds no trees, lamps or plants on the map, so there are none.",
        totalTris=tris,
        meshes=meta,
    )
    with open(os.path.join(OUT, "map.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump(doc, fh, indent=1)
    print("DONE tris", tris)


if __name__ == "__main__":
    main()
