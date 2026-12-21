"""Map ground: the smooth grass island, rolling hills, sand beach and lake basin (assets/world/ground.glb).

blender -b --python tools/blender/world_ground.py [-- --preview <file.png>]

Same footprint and heights as WorldService.buildGround (terrain): the playable area (a T: lawn + aquarium
row, see `outline`) is flat at y = 0, hills rise past the fence ring, the lake is a 24-stud basin with sand
banks. Water stays Roblox terrain water (WorldService fills it), so swimming and the cast raycast still work.
Two tiles (lake half, aquarium half) sharing one edge, normals from the whole heightfield so there is no seam.
Vertex colors (sRGB): lighter grass on hilltops, darker in the valleys, sand in and around the lake.
Writes assets/world/ground.glb and assets/world/ground.json (bounds per tile, Roblox studs and axes).
"""
import json
import math
import os
import sys

import bmesh
import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "world"))
args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []

# WorldService constants (keep in sync)
LAKE_X, LAKE_NEAR, LAKE_FAR, LAKE_DEPTH = 42, -42, -126, 24
ROW_X, LAWN_END, ROW_END, HILL_OUT = 68, -4, 66, 24
MARGIN = HILL_OUT + 20
X0, X1 = -(ROW_X + MARGIN), ROW_X + MARGIN
Z0, Z1 = LAKE_FAR - MARGIN, ROW_END + MARGIN
BANK = 6  # studs from the lake edge to its full depth
SPLIT = LAKE_NEAR  # tile edge (z)

# user 2026-12-20: the first greens were too bright in game, these are about 25% darker
# user 2026-12-20 (again): about 15% darker still
GRASS, GRASS_TOP, GRASS_LOW = (0x4D, 0x7A, 0x35), (0x63, 0x8F, 0x41), (0x3F, 0x6A, 0x2B)
SAND, SAND_WET = (0xF1, 0xD3, 0x9A), (0xD9, 0xB7, 0x7A)


def outline():
    lawn, row, far, shoulder, back = LAKE_X, ROW_X, LAKE_FAR, LAWN_END, ROW_END
    return [(lawn, far), (lawn, shoulder), (row, shoulder), (row, back), (-row, back), (-row, shoulder), (-lawn, shoulder), (-lawn, far)]


POLY = outline()


def inside(x, z):
    hit = False
    for i in range(len(POLY)):
        (ax, az), (bx, bz) = POLY[i], POLY[(i + 1) % len(POLY)]
        if (az > z) != (bz > z) and x < ax + (z - az) * (bx - ax) / (bz - az):
            hit = not hit
    return hit


def edge_dist(x, z):
    best = 1e9
    for i in range(len(POLY)):
        (ax, az), (bx, bz) = POLY[i], POLY[(i + 1) % len(POLY)]
        dx, dz = bx - ax, bz - az
        t = max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)))
        best = min(best, math.hypot(x - ax - t * dx, z - az - t * dz))
    return best


def smooth(a, b, v):
    t = max(0.0, min(1.0, (v - a) / (b - a)))
    return t * t * (3 - 2 * t)


def lake_depth(x, z):
    """Studs inside the lake rectangle (0 outside it)."""
    if abs(x) > LAKE_X or not (LAKE_FAR <= z <= LAKE_NEAR):
        return 0.0
    return min(LAKE_X - abs(x), LAKE_NEAR - z, z - LAKE_FAR)


def height(x, z):
    inn = lake_depth(x, z)
    if inn > 0:
        return -LAKE_DEPTH * smooth(0, BANK, inn)
    if inside(x, z):
        return 0.0
    d = edge_dist(x, z)
    # rolling crest along the ring, about the old 10-14 stud terrain balls, never two hills alike
    crest = 12 + 2.5 * math.sin(x * 0.09 + z * 0.05) + 1.5 * math.sin(x * 0.031 - z * 0.083 + 1.3)
    return crest * smooth(3, HILL_OUT, d) + 1.2 * math.sin(x * 0.12) * math.sin(z * 0.1) * smooth(HILL_OUT, MARGIN, d)


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def color(x, z, h):
    near_lake = 0.0
    if lake_depth(x, z) <= 0:  # beach ring around the water
        dx = max(abs(x) - LAKE_X, 0)
        dz = max(z - LAKE_NEAR, LAKE_FAR - z, 0)
        near_lake = 1 - smooth(1.5, 4.5, math.hypot(dx, dz))
    if h < -0.05:
        c = mix(SAND, SAND_WET, smooth(0, LAKE_DEPTH, -h))
    else:
        low = 0.5 + 0.5 * math.sin(x * 0.045 + 0.7) * math.sin(z * 0.038)  # soft patches on the lawn
        c = mix(GRASS_LOW, GRASS, 0.55 + 0.45 * low) if h < 0.05 else mix(GRASS_LOW, GRASS_TOP, smooth(0, 13, h))
        c = mix(c, SAND, near_lake)
    return tuple(v / 255 for v in c)


def lines(lo, hi, step, keys):
    vals = set(round(lo + i * step, 3) for i in range(int((hi - lo) / step) + 1)) | set(keys) | {hi}
    out = sorted(v for v in vals if lo <= v <= hi)
    return [v for i, v in enumerate(out) if i == 0 or v - out[i - 1] > 0.5]


XS = lines(X0, X1, 4, [s * v for v in (LAKE_X, LAKE_X - BANK, LAKE_X - BANK / 2, ROW_X) for s in (-1, 1)])
ZS = lines(Z0, Z1, 4, [LAKE_NEAR, LAKE_NEAR - BANK, LAKE_NEAR - BANK / 2, LAKE_FAR, LAKE_FAR + BANK, LAKE_FAR + BANK / 2, LAWN_END, ROW_END])
H = [[height(x, z) for x in XS] for z in ZS]


def normal(i, j):
    """Roblox-space normal from the whole heightfield (same on both sides of a tile edge)."""
    i0, i1, j0, j1 = max(i - 1, 0), min(i + 1, len(ZS) - 1), max(j - 1, 0), min(j + 1, len(XS) - 1)
    dhx = (H[i][j1] - H[i][j0]) / (XS[j1] - XS[j0])
    dhz = (H[i1][j] - H[i0][j]) / (ZS[i1] - ZS[i0])
    n = (-dhx, 1.0, -dhz)
    k = math.sqrt(sum(v * v for v in n))
    return tuple(v / k for v in n)


def tile(name, zlo, zhi):
    rows = [i for i, z in enumerate(ZS) if zlo <= z <= zhi]
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    idx = {}
    for i in rows:
        for j, x in enumerate(XS):
            # Roblox (x, y, z) -> Blender (x, -z, y); the glTF export turns it back
            idx[i, j] = bm.verts.new((x, -ZS[i], H[i][j]))
    bm.verts.ensure_lookup_table()
    for a, b in zip(rows, rows[1:]):
        for j in range(len(XS) - 1):
            # Blender sees z flipped, so this order faces up
            bm.faces.new((idx[a, j], idx[a, j + 1], idx[b, j + 1], idx[b, j]))
    bm.to_mesh(me)
    bm.free()
    me.shade_smooth() if hasattr(me, "shade_smooth") else None
    for p in me.polygons:
        p.use_smooth = True
    if me.polygons and me.polygons[0].normal.z < 0:
        me.flip_normals()
    att = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    normals, k = [], 0
    for i in rows:
        for j, x in enumerate(XS):
            c = color(x, ZS[i], H[i][j])
            att.data[k].color = (c[0], c[1], c[2], 1)  # the hex colors are sRGB already, and Roblox reads them as sRGB
            n = normal(i, j)
            normals.append((n[0], -n[2], n[1]))
            k += 1
    me.normals_split_custom_set_from_vertices(normals)
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    hs = [H[i][j] for i in rows for j in range(len(XS))]
    zs = [ZS[i] for i in rows]
    lo, hi = (X0, min(hs), min(zs)), (X1, max(hs), max(zs))
    info = dict(
        center=[round((a + b) / 2, 3) for a, b in zip(lo, hi)],
        size=[round(b - a, 3) for a, b in zip(lo, hi)],
        tris=2 * (len(rows) - 1) * (len(XS) - 1),
    )
    return obj, info


def preview(path):
    """Workbench render with the vertex colors, seen from above the plots looking over the lake."""
    sc = bpy.context.scene
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.clip_end = 2000
    sc.collection.objects.link(cam)
    cam.location = (0, -190, 150)  # Roblox (0, 150, 190): behind the aquarium row
    cam.rotation_euler = (math.radians(52), 0, 0)
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "VERTEX"
    sc.display.shading.show_cavity = True
    sc.render.resolution_x, sc.render.resolution_y = 1280, 720
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    tiles = [tile("Ground_Lake", Z0, SPLIT), tile("Ground_Row", SPLIT, Z1)]
    os.makedirs(OUT, exist_ok=True)
    meta = {}
    for obj, info in tiles:
        print(obj.name, info)
        meta[obj.name] = info
    if "--preview" in args:
        preview(args[args.index("--preview") + 1])
    for obj, _ in tiles:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "ground.glb"), use_selection=True, export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_normals=True, export_animations=False)
    with open(os.path.join(OUT, "ground.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump(meta, fh, indent=1)
    print("->", os.path.join(OUT, "ground.glb"))


main()
