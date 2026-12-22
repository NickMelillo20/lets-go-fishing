"""Remakes the lobby shops from WorldService (Rod Shop, Upgrades, Shop, Sell Stand, Zone sign, Expand + Hero stands)
as low-poly Blender meshes with the same sizes, colors and layout. Writes assets/world/{shops.glb,shops.json,preview_shops.png}.

  blender -b --python tools/blender/world_shops.py [-- --no-export]

Coordinates are Roblox ones (x right, y up, studs = units). Every piece is modelled in its own local frame:
origin on the ground at the model pivot, the same frame as `at()` in WorldService.buildStall / buildSellStand.
In the glb each piece sits at a glbOffset along +X so they do not overlap (see shops.json).
"""
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "world")


def hexc(h):
    return np.array([int(h[i : i + 2], 16) / 255 for i in (1, 3, 5)])  # sRGB, as Roblox reads it


def tint(c, k):
    return np.clip(c * k, 0, 1)


WOOD, PATH_INK = hexc("#B27D52"), hexc("#14161F")
GREEN, GOLD, CREAM = hexc("#2BD46B"), hexc("#FFC93C"), hexc("#FFF6D6")


class Piece:
    """Mesh under construction, Roblox axes. Primitives are convex, so faces are flipped to point outward."""

    def __init__(self):
        self.v, self.c, self.f = [], [], []

    def _add(self, verts, faces, col, center):
        verts = np.asarray(verts, float)
        base = len(self.v)
        for tri in faces:
            a, b, d = (verts[i] for i in tri[:3])
            if np.dot(np.cross(b - a, d - a), verts[list(tri)].mean(0) - center) < 0:
                tri = tri[::-1]
            n = len(self.v)
            idx = []
            for i in tri:  # own vertices per face: flat shading and per-face color
                self.v.append(verts[i])
                k = 0.82 + 0.18 * min(max(verts[i][1] / 3.0, 0), 1)  # soft ground darkening, no texture needed
                self.c.append(np.clip(np.asarray(col) * k, 0, 1))
                idx.append(n + len(idx))
            self.f.append(idx)
        return base

    def box(self, center, size, col, rot=None):
        c, h = np.asarray(center, float), np.asarray(size, float) / 2
        pts = np.array([[sx * h[0], sy * h[1], sz * h[2]] for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)])
        if rot is not None:
            pts = pts @ rot.T
        pts = pts + c
        quads = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        faces = []
        for q in quads:
            faces += [q[:3], (q[0], q[2], q[3])]
        self._add(pts, faces, col, c)

    def cyl(self, center, height, diam, col, seg=24):
        """Upright cylinder (axis y)."""
        c, r = np.asarray(center, float), diam / 2
        ang = np.linspace(0, 2 * math.pi, seg, endpoint=False)
        ring = np.array([[math.cos(a) * r, 0, math.sin(a) * r] for a in ang])
        pts = np.vstack([ring + [0, -height / 2, 0], ring + [0, height / 2, 0], [[0, -height / 2, 0], [0, height / 2, 0]]]) + c
        faces = []
        for i in range(seg):
            j = (i + 1) % seg
            faces += [(i, j, seg + j), (i, seg + j, seg + i), (2 * seg, j, i), (2 * seg + 1, seg + i, seg + j)]
        self._add(pts, faces, col, c)

    def disc_cyl(self, center, thick, diam, col, seg=28):
        """Upright coin: cylinder whose axis is z (faces the viewer at -z)."""
        n = len(self.v)
        self.cyl((0, 0, 0), thick, diam, col, seg)
        R = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float)  # y axis -> z axis
        for i in range(n, len(self.v)):
            self.v[i] = R @ self.v[i] + center

    def sphere(self, center, size, col, rings=8, seg=14):
        c = np.asarray(center, float)
        rad = np.asarray(size, float) / 2
        pts = [[0, rad[1], 0]]
        for r in range(1, rings):
            t = math.pi * r / rings
            for s in range(seg):
                a = 2 * math.pi * s / seg
                pts.append([math.sin(t) * math.cos(a) * rad[0], math.cos(t) * rad[1], math.sin(t) * math.sin(a) * rad[2]])
        pts.append([0, -rad[1], 0])
        pts = np.array(pts) + c
        faces = [(0, 1 + (s + 1) % seg, 1 + s) for s in range(seg)]
        for r in range(rings - 2):
            for s in range(seg):
                a, b = 1 + r * seg + s, 1 + r * seg + (s + 1) % seg
                faces += [(a, b, b + seg), (a, b + seg, a + seg)]
        last = len(pts) - 1
        faces += [(last, last - seg + s, last - seg + (s + 1) % seg) for s in range(seg)]
        self._add(pts, faces, col, c)  # convex: outward test is safe


def rx(deg):
    a = math.radians(deg)
    return np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])


def stall(stripe):
    """buildStall: counter 10x3x3 at (0,1.5,-1), 4 posts 0.6x7x0.6, 6 awning strips tilted -14 deg. Front is -z."""
    p = Piece()
    for i, y in enumerate((0.5, 1.5, 2.5)):  # three planks stand in for the WoodPlanks texture
        p.box((0, y, -1), (10, 0.98, 3), tint(WOOD, 0.94 + 0.05 * (i % 2) * 2 - 0.03 * i))
    p.box((0, 3.04, -1), (10.2, 0.12, 3.2), tint(WOOD, 1.12))  # worn top edge, tiny; counter stays at y 0..3
    for x in (-4.6, 4.6):
        for z in (-2.2, 2.2):
            p.box((x, 3.5, z), (0.6, 7, 0.6), tint(WOOD, 0.88))
    for i in range(6):
        col = hexc(stripe) if i % 2 == 0 else hexc("#FFF0D9")
        p.box((-5 + (i + 0.5) * 10 / 6, 7.4, -0.5), (10 / 6, 0.3, 6), col, rx(-14))
    return p


def sell_stand():
    body, coins, board, coin, face = Piece(), Piece(), Piece(), Piece(), Piece()
    body.box((0, 1.5, -1), (9, 3, 3), GREEN)
    body.box((0, 3.25, -1), (9.6, 0.5, 3.6), CREAM)
    for x in (-4, 4):
        body.box((x, 4, 1.2), (0.8, 8, 0.8), GREEN)
    coins.sphere((-1.6, 3.7, -1), (4.2, 1.6, 2.4), GOLD)
    for i, x in enumerate((1.6, 2.9), 1):
        h = 0.6 + i * 0.5
        coins.cyl((x, 3.5 + h / 2, -1.2), h, 1.3, GOLD, 18)
    board.box((0, 8.8, 1.2), (10, 3, 0.6), GOLD)
    coin.disc_cyl((0, 12.4, 1.2), 0.7, 4, GOLD)
    face.disc_cyl((0, 12.4, 1.2), 0.8, 2.8, hexc("#FFE27A"))
    return {"SellStand": body, "SellStand_Coins": coins, "SellStand_Board": board, "SellStand_BigCoin": coin, "SellStand_CoinFace": face}


def zone_sign():
    p = Piece()
    p.box((0, 5.5, 0), (13, 9, 0.5), WOOD)
    for x in (-5.5, 5.5):  # posts: the board floats in WorldService; they ground it (visual only)
        p.box((x, 0.5, -0.1), (0.7, 1.0, 0.3), tint(WOOD, 0.8))
    return p


def expand_stand():
    base, top = Piece(), Piece()
    base.cyl((0, 0.5, 0), 1, 5, hexc("#2F9BFF"), 28)
    top.box((0, 2.7, 0), (2.4, 3.4, 2.4), hexc("#FFD23D"))
    return {"ExpandBase": base, "ExpandStand": top}


def hero_stand():
    base, top = Piece(), Piece()
    base.cyl((0, 1, 0), 2, 5.5, hexc("#E2DAEE"), 28)
    top.cyl((0, 2.2, 0), 0.4, 4.6, hexc("#B0B4C8"), 28)
    return {"HeroBase": base, "HeroTop": top}


def to_blender(piece, name, offset, mat):
    v = np.array(piece.v)
    v = np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)  # Roblox -> Blender axes; the exporter turns them back
    me = bpy.data.meshes.new(name)
    me.from_pydata(v.tolist(), [], piece.f)
    me.update()
    att = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    cols = np.ones((len(v), 4))
    cols[:, :3] = np.array(piece.c)
    att.data.foreach_set("color", cols.ravel().astype(np.float32))
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    ob.location = (offset, 0, 0)
    bpy.context.scene.collection.objects.link(ob)
    for poly in me.polygons:
        poly.use_smooth = False
    return ob


def material():
    m = bpy.data.materials.new("World")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    nt.links.new(vc.outputs[0], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.6
    return m


def tris(ob):
    return len(ob.data.polygons)


def render(path, extent):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.view_settings.view_transform = "Standard"
    sc.world = sc.world or bpy.data.worlds.new("World")
    sc.world.use_nodes = True
    bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value, bg.inputs[1].default_value = (0.5, 0.7, 0.85, 1), 1.0
    # preview only: the vertex colors hold sRGB values, so undo the display transform with a gamma node
    for m in bpy.data.materials:
        nt = m.node_tree
        vc = next(n for n in nt.nodes if n.type == "VERTEX_COLOR")
        g = nt.nodes.new("ShaderNodeGamma")
        g.inputs["Gamma"].default_value = 2.2
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        nt.links.new(vc.outputs[0], g.inputs[0])
        nt.links.new(g.outputs[0], bsdf.inputs["Base Color"])
    ground = bpy.data.objects.new("g", bpy.data.meshes.new("g"))
    bpy.context.scene.collection.objects.link(ground)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.rotation_euler = 2.6, (math.radians(55), 0, math.radians(205))
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = extent
    # view from the front (-z in Roblox = +y in Blender) and a bit above
    cam.matrix_world = Matrix.Translation((60, 70, 40)) @ Matrix.Rotation(math.radians(180), 4, "Z") @ Matrix.Rotation(math.radians(70), 4, "X")
    for o in (sun, cam):
        bpy.context.scene.collection.objects.link(o)
    sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y = 2400, 640
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat = material()
    os.makedirs(OUT, exist_ok=True)

    # (key, pieces, glbOffset, replaces, pivot, notes)
    stalls = [("RodShop", "#FF9F1C"), ("Upgrades", "#2F9BFF"), ("Shop", "#FF5468")]
    jobs = []  # (mesh name, Piece, glb offset x)
    meta = {}
    x = 0
    for name, stripe in stalls:
        jobs.append((f"Stall_{name}", stall(stripe), x))
        x += 20
    for n, pc in sell_stand().items():
        jobs.append((n, pc, x))
    x += 20
    jobs.append(("ZoneSign", zone_sign(), x))
    x += 20
    for n, pc in expand_stand().items():
        jobs.append((n, pc, x))
    x += 20
    for n, pc in hero_stand().items():
        jobs.append((n, pc, x))

    objs = [to_blender(pc, n, off, mat) for n, pc, off in jobs]
    for ob in objs:
        meta[ob.name] = tris(ob)
        assert meta[ob.name] < 5000, ob.name

    def stall_entry(name, pos, sign):
        return {
            "replaces": f"WorldService.buildStall(map, \"{name}\", Vector3.new{pos}, ...): the parts Counter, Post x4 and Awning x6 of Model \"{name}\"",
            "pivot": f"model origin = CFrame.new{pos} * CFrame.Angles(0, math.rad(90 * math.sign(pos.X)), 0), on the ground; front is local -Z (faces the dock path x=0)",
            "glbOffset": [jobs_off[f"Stall_{name}"], 0, 0],
            "tris": meta[f"Stall_{name}"],
            "keepInLua": "Apron part (its length depends on pos.X), the billboard sign, the ProximityPrompt",
            "collision": "one invisible Part for the counter: size (10,3,3) at local (0,1.5,-1); posts size (0.6,7,0.6) at local (+-4.6,3.5,+-2.2) collide in the original, awning (y 7.2..8.2, local z -3.5..2.5) can be CanCollide=false (above head)",
            "prompt": "ProximityPrompt named \"" + name + "\" on the Counter collision part: local (0,1.5,-1)",
            "sign": sign,
        }

    jobs_off = {n: off for n, _, off in jobs}
    info = {
        "_note": "Studs = Blender units 1:1, Roblox axes in the glb (y up, -Z front). Each mesh has its own glbOffset on X; subtract it to get the model-local frame. Vertex colors are sRGB values (the Roblox importer reads them as sRGB). Material on every mesh is plain; set Roblox Material per piece as listed.",
        "meshes": {
            "Stall_RodShop": {**stall_entry("RodShop", "(19,0,-13)", "billboard '🎣 ROD SHOP' offset 8.5 above the Counter: local (0,10,-1), size 9x2.2 studs, text color #FF9F1C"), "stripeColor": "#FF9F1C", "robloxMaterial": "WoodPlanks body is baked (SmoothPlastic mesh is fine)"},
            "Stall_Upgrades": {**stall_entry("Upgrades", "(14,0,-30)", "billboard '⭐ UPGRADES' offset 8.5 above the Counter, text color #2F9BFF"), "stripeColor": "#2F9BFF", "robloxMaterial": "SmoothPlastic"},
            "Stall_Shop": {**stall_entry("Shop", "(-14,0,-33)", "billboard '🛒 SHOP' offset 8.5 above the Counter, text color #FF5468"), "stripeColor": "#FF5468", "robloxMaterial": "SmoothPlastic"},
            "SellStand": {
                "replaces": "WorldService.buildSellStand: Counter, CounterTop, Post x2 of Model \"SellStand\"",
                "pivot": "model origin = CFrame.new(16,0,1) * CFrame.Angles(0, math.rad(90), 0), on the ground; front (-Z) faces the path at x=0",
                "glbOffset": [jobs_off["SellStand"], 0, 0], "tris": meta["SellStand"], "robloxMaterial": "SmoothPlastic",
                "keepInLua": "Apron part (reach = pos.X - 8.5), tag SellStand on the Model",
                "collision": "Counter size (9,3,3) at local (0,1.5,-1) and CounterTop (9.6,0.5,3.6) at (0,3.25,-1) block; posts (0.8,8,0.8) at (+-4,4,1.2) block",
                "prompt": "ProximityPrompt \"SellPrompt\" (HoldDuration 0.5) on the Counter collision part, local (0,1.5,-1)",
            },
            "SellStand_Coins": {"replaces": "Coins (squashed gold sphere 4.2x1.6x2.4 at local (-1.6,3.7,-1)) + CoinStack x2 (cylinders dia 1.3, h 1.1 / 1.6 at x 1.6 / 2.9)", "pivot": "same as SellStand", "glbOffset": [jobs_off["SellStand_Coins"], 0, 0], "tris": meta["SellStand_Coins"], "robloxMaterial": "SmoothPlastic, Reflectance 0.2, CastShadow false", "collision": "none (CanCollide false is fine, they sit on the counter)", "attach": "ParticleEmitter sparkle (Rate 3) stays parented to this mesh part"},
            "SellStand_Board": {"replaces": "Board part 10x3x0.6 at local (0,8.8,1.2), gold", "pivot": "same as SellStand", "glbOffset": [jobs_off["SellStand_Board"], 0, 0], "tris": meta["SellStand_Board"], "robloxMaterial": "SmoothPlastic", "collision": "none needed", "sign": "SurfaceGui Face Front (local -Z), PixelsPerStud 40, text SELL; billboard '💰 SELL FISH' offset 7 above the board"},
            "SellStand_BigCoin": {"replaces": "BigCoin cylinder 0.7 thick, dia 4 at local (0,12.4,1.2), disc faces +-Z", "pivot": "same as SellStand", "glbOffset": [jobs_off["SellStand_BigCoin"], 0, 0], "tris": meta["SellStand_BigCoin"], "robloxMaterial": "SmoothPlastic, Reflectance 0.25", "collision": "none needed"},
            "SellStand_CoinFace": {"replaces": "CoinFace cylinder 0.8 thick, dia 2.8, color #FFE27A, Neon (the one glowing accent)", "pivot": "same as SellStand", "glbOffset": [jobs_off["SellStand_CoinFace"], 0, 0], "tris": meta["SellStand_CoinFace"], "robloxMaterial": "Neon, CastShadow false", "collision": "none"},
            "ZoneSign": {
                "replaces": "Part \"ZoneSign\" 13x9x0.5 (plus two visual posts that the original does not have)",
                "pivot": "ground below the board center: world (29,0,-38) (LAKE_NEAR+4); board center local (0,5.5,0), no rotation",
                "glbOffset": [jobs_off["ZoneSign"], 0, 0], "tris": meta["ZoneSign"], "robloxMaterial": "Wood",
                "collision": "CanCollide false (as today)",
                "sign": "SurfaceGui Face Back (+Z, toward the shore), PixelsPerStud 40, the OCEAN ZONES list; needs a part: keep the old 13x9x0.5 Part (Transparency 1) or use this MeshPart as the SurfaceGui host",
            },
            "ExpandBase": {
                "replaces": "ExpandBase cylinder h1 dia 5 at standPos+(0,0.5,0), color #2F9BFF (per plot, inside Plot model)",
                "pivot": "standPos = (plotX+10, 0, PLOT_Z - PLOT_SIZE.Z/2 + 3 - 9), ground level, no rotation",
                "glbOffset": [jobs_off["ExpandBase"], 0, 0], "tris": meta["ExpandBase"], "robloxMaterial": "Plastic", "collision": "collides (round, h 1)",
            },
            "ExpandStand": {
                "replaces": "ExpandStand 2.4x3.4x2.4 Neon #FFD23D at standPos+(0,2.7,0)",
                "pivot": "standPos as ExpandBase", "glbOffset": [jobs_off["ExpandStand"], 0, 0], "tris": meta["ExpandStand"], "robloxMaterial": "Neon",
                "collision": "collides", "prompt": "ProximityPrompt \"ExpandTank\" + ParticleEmitter \"Burst\" (EconomyService finds it via expandPrompt.Parent) must stay on the part named ExpandStand; billboard offset 3.4 above it",
                "note": "EconomyService reads Parent of the prompt, so if this becomes a MeshPart keep the name ExpandStand",
            },
            "HeroBase": {"replaces": "HeroBase cylinder h2 dia 5.5 at heroPos+(0,1,0), #E2DAEE", "pivot": "heroPos = (plotX-10, 0, frontZ-9), ground level", "glbOffset": [jobs_off["HeroBase"], 0, 0], "tris": meta["HeroBase"], "robloxMaterial": "SmoothPlastic", "collision": "collides"},
            "HeroTop": {"replaces": "HeroTop cylinder h0.4 dia 4.6 at heroPos+(0,2.2,0), Neon #B0B4C8", "pivot": "heroPos", "glbOffset": [jobs_off["HeroTop"], 0, 0], "tris": meta["HeroTop"], "robloxMaterial": "Neon, CastShadow false", "collision": "CanCollide false", "attach": "invisible HeroAnchor part (unrotated) at heroPos+(0,2.4,0) holds the billboard (offset 6); keep it in Lua. AquariumService may recolor/fill the stand per owner, check before swapping"},
        },
        "notStaged": "DockSign and PlotsSign are invisible anchors for billboards only (no board to model). Apron/PathNorth etc. stay Parts.",
    }
    with open(os.path.join(OUT, "shops.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump(info, fh, indent=1, ensure_ascii=False)
    print("TRIS", meta, flush=True)

    render(os.path.join(OUT, "preview_shops.png"), 150)

    if "--no-export" in args:
        return
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "shops.glb"), use_selection=True, export_format="GLB", export_vertex_color="ACTIVE", export_yup=True, export_animations=False)


main()
