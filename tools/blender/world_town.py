"""Lobby restyle to match the smooth Blender ground: soft dirt paths, a cobble plot road, cozy wooden market
stalls, a wooden sell stand and zone sign (assets/world/town.glb, preview assets/world/preview_town.png).

blender -b --python tools/blender/world_town.py [-- --preview <file.png>]

Same footprint as WorldService (it keeps every gameplay Part, invisible, with its prompts, guis and tags):
- Town_Paths: PathNorth, PathPond, PathSouth and the stall aprons as dirt, soft raised middle, wobbly edges.
- Town_Road: PlotRoad, the same dirt field as Town_Paths (one look from the dock to the tanks).
- Town_Stall_<name>: counter 10x3x3 at (0, 1.5, -1), posts at x +-4.6 / z +-2.2, awning at y ~7.4, in the
  stall's own frame (front = -Z, faces the dock path). Awning stripes in the stall color. The Rod Shop uses
  rod_shop(): deeper, back wall with rod ledge and shelves, light cord, front shelf, crates.
- Town_SellStand / Town_SellBoard: the sell stand in wood (counter 9x3x3, posts at x +-4, board 10x3 at
  (0, 8.8, 1.2)); the gold coins and big coin stay from shops.glb. The board's front sits 0.05 behind the
  hidden Board Part, so its SELL SurfaceGui draws on top.
- Town_ZoneSign: plank board 13x9 on two posts; front 0.05 behind the hidden ZoneSign Part (its SurfaceGui).
Vertex colors hold the hex values as they should look in Roblox (Roblox reads them as sRGB: no conversion).
Writes town.json (per mesh: center and size, in its own frame) for world.json.
"""
import json
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "world"))
args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []

# WorldService constants (keep in sync)
LAKE_NEAR, TRAIN_CENTER, TRAIN_R = -42, (-20, 0, -16), 10
ROW_X = 68
STALLS = {"RodShop": "#FF9F1C", "Upgrades": "#2F9BFF", "Shop": "#FF5468"}

WOOD, WOOD_DARK, WOOD_TOP, CREAM = "#A8724A", "#7E5233", "#C48E5E", "#FFF0D9"
# user 2026-12-20: paths blend into the grass: muted dirt, an olive rim that fades into GRASS (#4D7A35)
DIRT, DIRT_EDGE, COBBLE, COBBLE_DARK = "#7E6A4A", "#516D37", "#9C8E70", "#5F7040"


def hexc(h):
    return [int(h[i : i + 2], 16) / 255 for i in (1, 3, 5)]


def shade(c, k):
    return [min(max(v * k, 0), 1) for v in c]


class Mesh:
    """Accumulates pieces: Roblox axes, per-vertex colors."""

    def __init__(self):
        self.v, self.c, self.f = [], [], []

    def add_bm(self, bm, color_at):
        base = len(self.v)
        bm.verts.index_update()
        for v in bm.verts:
            p = (v.co.x, v.co.y, v.co.z)
            self.v.append(p)
            self.c.append(color_at(p))
        for f in bm.faces:
            self.f.append([base + v.index for v in f.verts])
        bm.free()

    def box(self, center, size, col, rot=None, bevel=0.12, wear=0.12, seed=0):
        """Beveled box. `wear` darkens the low corners and adds a little per-piece tint."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
        b = min(bevel, min(size) * 0.45)
        if b > 0.005:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=b, segments=2, profile=0.5, affect="EDGES")
        if rot is not None:
            bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=rot)
        bmesh.ops.translate(bm, vec=Vector(center), verts=bm.verts)
        rng = random.Random(seed)
        k = 1 + rng.uniform(-0.05, 0.05)
        lo = center[1] - size[1] / 2
        base = hexc(col)
        self.add_bm(bm, lambda p: shade(base, k * (1 - wear * max(0, 1 - (p[1] - lo) / max(size[1], 0.5)))))

    def cyl(self, center, radius, height, col, seg=20, bevel=0.1, wear=0.15):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=radius, radius2=radius, depth=height)
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "X"))  # axis -> Y
        rims = [e for e in bm.edges if len(e.link_faces) == 2 and abs(e.link_faces[0].normal.dot(e.link_faces[1].normal)) < 0.5]
        bmesh.ops.bevel(bm, geom=rims, offset=min(bevel, radius * 0.3), segments=2, profile=0.5, affect="EDGES")
        bmesh.ops.translate(bm, vec=Vector(center), verts=bm.verts)
        base, lo = hexc(col), center[1] - height / 2
        self.add_bm(bm, lambda p: shade(base, 1 - wear * max(0, 1 - (p[1] - lo) / height)))

    def ball(self, center, size, col):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=14, v_segments=8, radius=0.5)
        bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
        bmesh.ops.translate(bm, vec=Vector(center), verts=bm.verts)
        base = hexc(col)
        self.add_bm(bm, lambda p: base)

    def strip(self, x0, x1, z0, z1, mid, edge, height=0.06, base_y=0.004, seed=0, speckle=0.06):
        """Flat path on the ground along the long side of the rectangle: soft raised middle, wobbly rounded
        ends and edges, darker rim, a little color noise. Top at base_y + height."""
        rng = random.Random(seed)
        along_x = (x1 - x0) >= (z1 - z0)
        L = (x1 - x0) if along_x else (z1 - z0)
        half = ((z1 - z0) if along_x else (x1 - x0)) / 2
        n = max(2, int(L / 1.2))
        cols = 7
        cap = min(half, 3.0)
        ph = [rng.uniform(0, 6.3) for _ in range(4)]
        bm = bmesh.new()
        grid = []
        for i in range(n + 1):
            t = i / n * L
            end = min(t, L - t)
            capk = math.sqrt(max(0.0, 1 - ((cap - min(end, cap)) / cap) ** 2)) if cap > 0 else 1
            row = []
            for j in range(cols):
                u = -1 + 2 * j / (cols - 1)
                wob = 0.45 * math.sin(t * 0.37 + ph[0 if u < 0 else 1]) + 0.25 * math.sin(t * 1.1 + ph[2 if u < 0 else 3])
                w = (half + (wob if abs(u) > 0.99 else wob * abs(u))) * max(capk, 0.25 if abs(u) < 1 else capk)
                s = t + (0 if along_x else 0)
                a, b = (x0 + s, (z0 + z1) / 2 + u * w) if along_x else ((x0 + x1) / 2 + u * w, z0 + s)
                y = base_y + height * (1 - abs(u) ** 3) * min(1, capk * 1.5)
                row.append(bm.verts.new((a, y, b)))
            grid.append(row)
        for i in range(n):
            for j in range(cols - 1):
                bm.faces.new((grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bm.faces and bm.faces[0].normal.y < 0:
            for f in bm.faces:
                f.normal_flip()
        m, e = hexc(mid), hexc(edge)
        cx, cz = (x0 + x1) / 2, (z0 + z1) / 2

        def color(p):
            off = abs(p[2] - cz) if along_x else abs(p[0] - cx)
            k = min(1, max(0, (off / max(half, 0.1) - 0.3) / 0.7))  # long fade from the middle into the rim color
            c = [m[i] + (e[i] - m[i]) * k for i in range(3)]
            return shade(c, 1 + rng.uniform(-speckle, speckle))

        self.add_bm(bm, color)


def rx(deg):
    return Matrix.Rotation(math.radians(deg), 3, "X")


def stall(stripe, seed):
    m = Mesh()
    for i, y in enumerate((0.5, 1.5, 2.5)):  # chunky planks with a visible seam
        m.box((0, y, -1), (10, 0.94, 3), WOOD, bevel=0.14, seed=seed + i)
    m.box((0, 3.08, -1.1), (10.6, 0.28, 3.5), WOOD_TOP, bevel=0.1, wear=0.0, seed=seed + 5)  # overhanging top
    for x in (-4.6, 4.6):
        for z in (-2.2, 2.2):
            m.box((x, 3.6, z), (0.7, 7.2, 0.7), WOOD_DARK, bevel=0.14, seed=seed + int(x + z))
    m.box((0, 7.1, 2.2), (10, 0.5, 0.6), WOOD_DARK, bevel=0.12)  # back beam
    m.box((0, 6.6, -2.2), (10, 0.4, 0.5), WOOD_DARK, bevel=0.1)  # front beam under the awning
    for i in range(6):  # awning: thick stripes, tilted toward the front, scalloped front edge
        x = -5 + (i + 0.5) * 10 / 6
        col = stripe if i % 2 == 0 else CREAM
        m.box((x, 7.5, -0.5), (10 / 6 + 0.02, 0.32, 6.2), col, rx(-14), bevel=0.08, wear=0.0)
        m.ball((x, 6.72, -3.55), (10 / 6 * 0.98, 0.7, 0.45), col)
    m.box((0, 8.25, 2.6), (10.4, 0.36, 0.5), WOOD_TOP, bevel=0.1)  # ridge cap
    for k, (x, z) in enumerate(((-6.0, -1.3), (6.1, -0.6))):  # a crate and a barrel beside the counter
        if k == 0:
            m.box((x, 0.65, z), (1.3, 1.3, 1.3), WOOD, bevel=0.12, seed=seed + 9)
        else:
            m.cyl((x, 0.75, z), 0.65, 1.5, WOOD_DARK, bevel=0.08)
    return m


# Rod Shop light cord (keep in sync with WorldService ROD_LIGHTS): swags between these x, hung at y CORD_Y, z CORD_Z
CORD_XS, CORD_Y, CORD_Z, CORD_SAG = (-6, -3, 0, 3, 6), 7.55, -3.4, 0.4


def rod_shop(stripe, seed):
    """Rod Shop only (user 2026-12-20, market-stall reference): deeper and richer than stall(). The counter keeps the
    hidden Counter Part's place (10x3x3 at (0, 1.5, -1)) with a front shelf of tackle boxes; the keeper stands at
    z 1.7; the back wall has a rod ledge (top y 3.55, z 3.2) and a lean bar where WorldService stands real rods; a
    cord hangs under the scalloped awning edge for the Neon bulbs WorldService adds."""
    m = Mesh()
    for i, y in enumerate((0.5, 1.5, 2.5)):  # counter planks
        m.box((0, y, -1), (11, 0.94, 3), WOOD, bevel=0.14, seed=seed + i)
    m.box((0, 3.08, -1.1), (11.6, 0.28, 3.5), WOOD_TOP, bevel=0.1, wear=0.0, seed=seed + 5)
    m.box((0, 1.25, -3.0), (10.4, 0.24, 1.0), WOOD_TOP, bevel=0.08, wear=0.0)  # front shelf on brackets
    for x in (-4.6, 0, 4.6):
        m.box((x, 0.85, -2.75), (0.4, 0.6, 0.5), WOOD_DARK, bevel=0.08)
    for k, (x, col) in enumerate(((-3.7, "#3FA866"), (-1.3, "#2F9BFF"), (1.3, "#FF5468"), (3.7, "#FFCB1F"))):
        m.box((x, 1.65, -3.0), (1.5, 0.56, 0.8), col, bevel=0.12, wear=0.15, seed=seed + 20 + k)  # tackle boxes
        m.box((x, 1.95, -3.0), (1.56, 0.12, 0.86), CREAM, bevel=0.05, wear=0.0)  # lid band
    for x in (-5.6, 5.6):  # posts: short in front, tall at the back
        m.box((x, 4.1, -2.4), (0.75, 8.2, 0.75), WOOD_DARK, bevel=0.15, seed=seed + int(x))
        m.box((x, 4.5, 3.9), (0.75, 9.0, 0.75), WOOD_DARK, bevel=0.15, seed=seed + int(x) + 3)
    m.box((0, 7.95, -2.4), (11.6, 0.4, 0.5), WOOD_DARK, bevel=0.1)  # front beam
    m.box((0, 8.8, 3.9), (11.6, 0.4, 0.6), WOOD_DARK, bevel=0.1)  # back beam
    for i in range(8):  # back wall of vertical planks: a calm backdrop for the rods
        x = -5.2 + (i + 0.5) * 10.4 / 8
        m.box((x, 4.2, 3.75), (10.4 / 8 - 0.06, 8.2, 0.3), WOOD if i % 2 else "#9A6842", bevel=0.06, wear=0.25, seed=seed + 30 + i)
    for i in range(3):  # raised floor behind the counter: the keeper stands on it (top y 0.6)
        m.box((0, 0.3, 0.0 + i * 1.2), (10.4, 0.56, 1.16), WOOD_DARK, bevel=0.08, wear=0.1, seed=seed + 40 + i)
    m.box((0, 3.4, 3.2), (10.6, 0.3, 1.0), WOOD_TOP, bevel=0.08, wear=0.0)  # rod ledge
    m.box((0, 3.62, 2.72), (10.6, 0.18, 0.12), WOOD_DARK, bevel=0.04)  # its lip holds the rod butts
    m.box((0, 6.4, 3.45), (10.6, 0.3, 0.45), WOOD_DARK, bevel=0.08)  # lean bar
    for x in (-5.0, 0, 5.0):  # ledge brackets
        m.box((x, 3.0, 3.35), (0.3, 0.6, 0.6), WOOD_DARK, bevel=0.06)
    for i in range(6):  # awning: thick stripes, tilted toward the front, scalloped front edge
        x = -6 + (i + 0.5) * 2
        col = stripe if i % 2 == 0 else CREAM
        m.box((x, 8.75, 0.75), (2.02, 0.32, 8.6), col, rx(-7), bevel=0.08, wear=0.0)
        m.ball((x, 8.0, -3.5), (1.96, 0.7, 0.45), col)
    m.box((0, 9.45, 5.0), (12.4, 0.36, 0.5), WOOD_TOP, bevel=0.1)  # ridge cap
    for a, b in zip(CORD_XS, CORD_XS[1:]):  # light cord: sagging swags under the scallops
        pts = [(a + (b - a) * j / 6, CORD_Y - CORD_SAG * 4 * (j / 6) * (1 - j / 6)) for j in range(7)]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            ln = math.hypot(x1 - x0, y1 - y0)
            m.box(((x0 + x1) / 2, (y0 + y1) / 2, CORD_Z), (ln + 0.06, 0.1, 0.1), "#2B2B33", Matrix.Rotation(math.atan2(y1 - y0, x1 - x0), 3, "Z"), bevel=0.0, wear=0.0)
    m.box((-7.2, 0.7, -1.2), (1.4, 1.4, 1.4), WOOD, bevel=0.14, seed=seed + 9)  # crates and a barrel beside the counter
    m.box((-7.1, 1.9, -1.1), (1.0, 1.0, 1.0), "#C48E5E", Matrix.Rotation(math.radians(12), 3, "Y"), bevel=0.1, seed=seed + 10)
    m.box((-7.0, 0.55, 0.6), (1.1, 1.1, 1.1), "#9A6842", Matrix.Rotation(math.radians(-8), 3, "Y"), bevel=0.1, seed=seed + 11)
    m.cyl((7.1, 0.8, -0.9), 0.7, 1.6, WOOD_DARK, bevel=0.08)
    m.cyl((7.1, 1.25, -0.9), 0.74, 0.16, "#5A3A22", bevel=0.03, wear=0.0)  # barrel hoop
    m.box((7.0, 0.6, 1.0), (1.2, 1.2, 1.2), WOOD, Matrix.Rotation(math.radians(10), 3, "Y"), bevel=0.12, seed=seed + 12)
    return m


def sell_stand():
    body, board = Mesh(), Mesh()
    for i, y in enumerate((0.5, 1.5, 2.5)):
        body.box((0, y, -1), (9, 0.94, 3), WOOD, bevel=0.14, seed=40 + i)
    body.box((0, 3.25, -1), (9.6, 0.5, 3.6), "#3FA866", bevel=0.12, wear=0.0)  # green painted top, under the coins
    for x in (-4, 4):
        body.box((x, 4, 1.2), (0.85, 8, 0.85), WOOD_DARK, bevel=0.15, seed=int(x))
    # wooden SELL board: frame round a plank face whose front is 0.05 behind the hidden Board Part (z 0.9)
    for i, y in enumerate((7.8, 8.8, 9.8)):
        board.box((0, y, 1.25), (9.6, 0.96, 0.5), "#B9814F", bevel=0.08, wear=0.0, seed=50 + i)
    for y in (7.2, 10.4):
        board.box((0, y, 1.3), (10.4, 0.4, 0.7), WOOD_DARK, bevel=0.12)
    for x in (-5.0, 5.0):
        board.box((x, 8.8, 1.3), (0.4, 3.6, 0.7), WOOD_DARK, bevel=0.12)
    return body, board


def zone_sign():
    m = Mesh()
    for i in range(5):  # planks; their front is 0.05 behind the hidden ZoneSign Part (front z -0.25)
        m.box((0, 1.9 + i * 1.8, 0.05), (12.8, 1.74, 0.4), "#B9814F", bevel=0.1, wear=0.0, seed=60 + i)
    for x in (-6.9, 6.9):
        m.box((x, 5.2, 0.2), (0.8, 10.4, 0.8), WOOD_DARK, bevel=0.15, seed=int(x))
    m.box((0, 10.6, 0.15), (14.6, 0.5, 1.0), WOOD_DARK, bevel=0.12)  # little roof cap
    return m


# world_ground.py lawn colors (keep in sync): the path rim fades into exactly the grass under it, so no edge shows
G_GRASS, G_LOW, G_SAND = (0x4D, 0x7A, 0x35), (0x3F, 0x6A, 0x2B), (0xF1, 0xD3, 0x9A)


def grass_at(x, z):
    def smooth(a, b, v):
        t = max(0.0, min(1.0, (v - a) / (b - a)))
        return t * t * (3 - 2 * t)

    low = 0.5 + 0.5 * math.sin(x * 0.045 + 0.7) * math.sin(z * 0.038)
    t = 0.55 + 0.45 * low
    c = [G_LOW[i] + (G_GRASS[i] - G_LOW[i]) * t for i in range(3)]
    near = 1 - smooth(1.5, 4.5, max(z - LAKE_NEAR, 0)) if abs(x) < 42 else 0
    return [(c[i] + (G_SAND[i] - c[i]) * near) / 255 for i in range(3)]


def rounded_rect_sd(x, z, r):
    """Signed distance from (x, z) to a rounded rectangle (x0, x1, z0, z1): < 0 inside."""
    x0, x1, z0, z1 = r
    hx, hz = (x1 - x0) / 2, (z1 - z0) / 2
    rad = min(hx, hz) * 0.8
    qx, qz = abs(x - (x0 + x1) / 2) - hx + rad, abs(z - (z0 + z1) / 2) - hz + rad
    return math.hypot(max(qx, 0), max(qz, 0)) + min(max(qx, qz), 0) - rad


def paths():
    """All dirt, the plot road too, is ONE distance field over one grid (user 2026-12-20: the pieces showed where
    they met, and the aquarium road should look like the same path). Each vertex takes the distance to the
    nearest route, wobbled by noise; the color fades from dirt in the middle to the exact grass color at the
    edge. The field is cut on a grid line into Town_Paths (lobby) and Town_Road (plot row): both halves share
    the cut vertices and colors, so the join does not show."""
    pond_edge = TRAIN_CENTER[0] + TRAIN_R
    routes = [
        (-5, 5, LAKE_NEAR - 2, 13),  # trunk: under the dock, past spawn, into the plot road
        (-8, 8, -6, 8),  # spawn yard
        (pond_edge - 4, 0, TRAIN_CENTER[2] - 3.5, TRAIN_CENTER[2] + 3.5),  # pond branch, from under the beach
        (0, 16, -17, -9),  # RodShop apron
        (0, 11.5, -34, -26),  # Upgrades apron
        (-11.5, 0, -37, -29),  # Shop apron
        (0, 13.5, -3.5, 5.5),  # SellStand apron
        (-ROW_X, ROW_X, 9, 19),  # plot road in front of the tanks
    ]
    FADE, STEP, CUT = 3.0, 0.75, 7.5  # blend studs outside each route, grid spacing, z of the lobby/road split
    x0, z0 = -ROW_X - FADE - 1.5, LAKE_NEAR - 2 - FADE - 1.5
    x1, z1 = ROW_X + FADE + 1.5, 19 + FADE + 1.5
    m, e = hexc(DIRT), hexc(DIRT_EDGE)
    nx, nz = int((x1 - x0) / STEP), int((z1 - z0) / STEP)
    jcut = round((CUT - z0) / STEP)

    def field(x, z):
        d = min(rounded_rect_sd(x, z, r) for r in routes)
        return d + 0.6 * math.sin(x * 0.53 + z * 0.21) * math.sin(z * 0.47 - x * 0.17)  # wobbly, natural edge

    def color(pt):
        x, z = pt[0], pt[2]
        d = field(x, z)
        g = grass_at(x, z)
        t = max(0.0, min(1.0, (d + 2.0) / 2.0))  # 0 = dirt middle (2 studs in), 1 = rim
        rim = [m[k] + (e[k] - m[k]) * t for k in range(3)]
        k2 = max(0.0, min(1.0, d / FADE))  # outside the route: rim color -> the grass under it
        k2 = k2 * k2 * (3 - 2 * k2)
        c = [rim[k] + (g[k] - rim[k]) * k2 for k in range(3)]
        n = math.sin(x * 12.9898 + z * 78.233) * 43758.5453  # position hash: the same speckle on both halves
        return shade(c, 1 + 0.04 * (2 * (n - math.floor(n)) - 1) * (1 - k2))

    dist = {(i, j): field(x0 + i * STEP, z0 + j * STEP) for i in range(nx + 1) for j in range(nz + 1)}

    def build(j_lo, j_hi):
        bm = bmesh.new()
        grid = {}
        for i in range(nx + 1):
            for j in range(j_lo, j_hi + 1):
                if any(dist.get((i + a, j + b), 99) < FADE for a in (-1, 0, 1) for b in (-1, 0, 1)):
                    d = dist[i, j]
                    y = 0.012 + 0.03 * max(0.0, min(1.0, -d / 2.5))  # soft raised middle, flush at the rim
                    grid[i, j] = bm.verts.new((x0 + i * STEP, y, z0 + j * STEP))
        for i in range(nx):
            for j in range(j_lo, j_hi):
                q = [grid.get(k) for k in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
                if all(q) and min(dist[i, j], dist[i + 1, j], dist[i + 1, j + 1], dist[i, j + 1]) < FADE:
                    bm.faces.new(q)
        # loose verts widen the Blender box but not the Roblox mesh: pack_world's size check would fail
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bm.faces and bm.faces[0].normal.y < 0:
            for f in bm.faces:
                f.normal_flip()
        mesh = Mesh()
        mesh.add_bm(bm, color)
        return mesh

    return build(0, jcut), build(jcut, nz)


def to_blender(mesh, name):
    me = bpy.data.meshes.new(name)
    me.from_pydata([(x, -z, y) for x, y, z in mesh.v], [], mesh.f)  # Roblox -> Blender; the exporter turns it back
    me.update()
    att = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for i, c in enumerate(mesh.c):
        att.data[i].color = (c[0], c[1], c[2], 1)
    for poly in me.polygons:
        poly.use_smooth = True
    if hasattr(me, "set_sharp_from_angle"):
        me.set_sharp_from_angle(angle=math.radians(40))  # flat faces stay flat, bevels shade soft
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def bounds(mesh):
    lo = [min(v[i] for v in mesh.v) for i in range(3)]
    hi = [max(v[i] for v in mesh.v) for i in range(3)]
    return dict(center=[round((a + b) / 2, 3) for a, b in zip(lo, hi)], size=[round(b - a, 3) for a, b in zip(lo, hi)], tris=0)


def preview(objs, path):
    """Workbench render of the stalls side by side (sRGB colors shown as stored)."""
    sc = bpy.context.scene
    for k, o in enumerate(o for o in objs if o.name.startswith("Town_Stall") or o.name.startswith("Town_Sell") or o.name == "Town_ZoneSign"):
        o.location.x += k * 16 - 40
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    sc.collection.objects.link(cam)
    cam.location = (0, 60, 22)  # in front (Roblox -Z = Blender +Y)
    cam.rotation_euler = (math.radians(75), 0, math.radians(180))
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "VERTEX"
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 1600, 600
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    for k, o in enumerate(o for o in objs if o.name.startswith("Town_Stall") or o.name.startswith("Town_Sell") or o.name == "Town_ZoneSign"):
        o.location.x -= k * 16 - 40


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    meshes = {}
    for k, (name, color) in enumerate(STALLS.items()):
        meshes[f"Town_Stall_{name}"] = (rod_shop if name == "RodShop" else stall)(color, k * 10)
    meshes["Town_SellStand"], meshes["Town_SellBoard"] = sell_stand()
    meshes["Town_ZoneSign"] = zone_sign()
    meshes["Town_Paths"], meshes["Town_Road"] = paths()
    objs, meta = [], {}
    for name, mesh in meshes.items():
        ob = to_blender(mesh, name)
        objs.append(ob)
        meta[name] = bounds(mesh)
        meta[name]["tris"] = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        print(name, meta[name])
    if "--preview" in args:
        preview(objs, args[args.index("--preview") + 1])
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "town.glb"), use_selection=True, export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_animations=False)
    with open(os.path.join(OUT, "town.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump(meta, fh, indent=1)
    print("->", os.path.join(OUT, "town.glb"))


main()
