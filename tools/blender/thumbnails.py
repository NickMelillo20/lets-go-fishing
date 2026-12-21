"""Game page thumbnails and ads, rendered from the game's own animal models.

blender -b --python tools/blender/thumbnails.py -- [--only 01,04] [--draft] [--square] [--out folder]
--square renders the middle of the frame as a 512 x 512 icon (made for 01 and 09).

The frame is always x -6.17..6.17, z -3.47..3.47 at y = 0; the camera looks along +Y and the lens only changes
the perspective. Words and numbers on a picture must be true in the game (see docs/THUMBNAILS.md).
"""

import math
import os
import random
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from hero_fish import hero  # noqa: E402
FISH = os.path.join(HERE, "..", "..", "assets", "fish")
OUT = os.path.join(HERE, "..", "..", "assets", "thumbnails")
FONT = os.path.join(HERE, "fonts", "LuckiestGuy-Regular.ttf")
W, H = 6.17, 3.47

# ---- materials -------------------------------------------------------------------------------------------------


def lin(h):
    h = h.lstrip("#")
    c = [int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c) + (1.0,)


def mat(color, rough=0.45, metal=0.0, emit=0.0):
    m = bpy.data.materials.new("m")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = lin(color)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = lin(color)
        b.inputs["Emission Strength"].default_value = emit
    return m


def flat(color, strength=1.0):
    """Exactly this color on screen, whatever the light."""
    m = bpy.data.materials.new("flat")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    e, o = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeOutputMaterial")
    e.inputs[0].default_value, e.inputs[1].default_value = lin(color), strength
    nt.links.new(e.outputs[0], o.inputs[0])
    return m


# ---- shapes ----------------------------------------------------------------------------------------------------


def obj(name, data, parent=None, loc=(0, 0, 0), rot=(0, 0, 0), material=None, camera_only=False):
    o = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(o)
    o.parent, o.location, o.rotation_euler = parent, loc, [math.radians(a) for a in rot]
    if material:
        data.materials.append(material)
    if camera_only:
        o.visible_diffuse = o.visible_glossy = o.visible_shadow = o.visible_transmission = False
    return o


def empty(loc=(0, 0, 0), rot=(0, 0, 0), scale=1.0, parent=None):
    o = obj("empty", None, parent, loc, rot)
    o.scale = (scale,) * 3
    return o


def mesh(bm, smooth=True):
    me = bpy.data.meshes.new("mesh")
    for f in bm.faces:
        f.smooth = smooth
    bm.to_mesh(me)
    bm.free()
    return me


def box(size, material, bevel=0.12, **kw):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=6, profile=0.5, affect="EDGES")
    return obj("box", mesh(bm), material=material, **kw)


def ball(size, material, **kw):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=24, radius=0.5)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    return obj("ball", mesh(bm), material=material, **kw)


def cone(r1, r2, depth, material, bevel=0.04, **kw):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=48, radius1=r1, radius2=r2, depth=depth)
    rims = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-4]
    bmesh.ops.bevel(bm, geom=rims, offset=bevel, segments=3, profile=0.5, affect="EDGES")
    return obj("cone", mesh(bm), material=material, **kw)


def tube(points, radii, material, **kw):
    c = bpy.data.curves.new("tube", "CURVE")
    c.dimensions, c.bevel_depth, c.bevel_resolution, c.use_fill_caps = "3D", 1.0, 5, True
    s = c.splines.new("NURBS")
    s.points.add(len(points) - 1)
    for i, p in enumerate(points):
        s.points[i].co = (*p, 1)
        s.points[i].radius = radii[i] if isinstance(radii, (list, tuple)) else radii
    s.use_endpoint_u, s.order_u = True, min(4, len(points))
    return obj("tube", c, material=material, **kw)


def strip(w, top, bottom, material, parent, y, n=40):
    """A flat face shape between two curves over x: mouths, teeth, tongues."""
    bm = bmesh.new()
    rows = []
    for i in range(n + 1):
        x = -w + 2 * w * i / n
        t, b = top(x), min(bottom(x), top(x))
        rows.append((bm.verts.new((x, y, t)), bm.verts.new((x, y, b))))
    for a, b in zip(rows, rows[1:]):
        try:
            bm.faces.new((a[1], b[1], b[0], a[0]))
        except ValueError:
            pass
    return obj("strip", mesh(bm, False), parent=parent, material=material)


def star_shape(points, inner, r, material, depth=0.0, **kw):
    bm = bmesh.new()
    vs = []
    for i in range(points * 2):
        a, q = math.pi * i / points + math.pi / 2, r if i % 2 == 0 else r * inner
        vs.append(bm.verts.new((math.cos(a) * q, 0, math.sin(a) * q)))
    bm.faces.new(vs)
    return obj("star", mesh(bm, False), material=material, **kw)


# ---- the fisher ------------------------------------------------------------------------------------------------

SKIN, HAIR = "#F7B277", "#5B3216"


def face(head, mood):
    f = -0.73  # front of the head
    if mood == "cool":  # a grin behind sunglasses
        mood, shades = "joy", mat("#0B0B12", 0.06)
        for s in (-1, 1):
            box((0.60, 0.10, 0.40), shades, 0.1, parent=head, loc=(s * 0.33, f - 0.19, 0.17))
            box((0.07, 0.85, 0.09), shades, 0.03, parent=head, loc=(s * 0.78, f + 0.2, 0.22))
        box((0.30, 0.08, 0.09), shades, 0.03, parent=head, loc=(0, f - 0.19, 0.25))
    white, black = mat("#FFFFFF", 0.25, emit=0.25), mat("#0B0B12", 0.2)
    mouth_in, tongue, brow = mat("#4A0A12", 0.6), mat("#FF5A6E", 0.4), mat(HAIR, 0.6)
    eye_w, eye_h, pupil, look = 0.40, 0.46, 0.21, (0.0, 0.0)
    brow_z, brow_tilt = 0.50, -8
    if mood in ("scream", "awe"):
        eye_w, eye_h, pupil, brow_z, brow_tilt = 0.46, 0.60, 0.15, 0.63, -16
    if mood == "grit":
        eye_h, pupil, brow_z, brow_tilt = 0.40, 0.16, 0.39, 18
    if mood == "sad":
        eye_h, look, brow_z, brow_tilt = 0.40, (0.0, -0.07), 0.47, -24
    for s in (-1, 1):
        ball((eye_w, 0.16, eye_h), white, parent=head, loc=(s * 0.29, f, 0.16))
        px, pz = s * 0.29 - s * 0.03 + look[0], 0.16 + look[1]
        ball((pupil, 0.08, pupil * 1.15), black, parent=head, loc=(px, f - 0.075, pz))
        ball((0.07, 0.04, 0.07), mat("#FFFFFF", emit=2), parent=head, loc=(px + 0.045, f - 0.115, pz + 0.05))
        box((0.42, 0.10, 0.12), brow, 0.045, parent=head, loc=(s * 0.29, f - 0.04, brow_z), rot=(0, -s * brow_tilt, 0))
    if mood == "sad":
        tube([(-0.2, f - 0.02, -0.40), (-0.1, f - 0.03, -0.31), (0.1, f - 0.03, -0.31), (0.2, f - 0.02, -0.40)], 0.035, black, parent=head)
        return
    if mood == "grit":
        w, top, bot = 0.36, -0.14, -0.50
        edge = lambda x: 0.06 * (abs(x) / w) ** 4
        strip(w + 0.04, lambda x: top + 0.04 - edge(x), lambda x: bot - 0.04 + edge(x), black, head, f - 0.015)
        strip(w, lambda x: top - edge(x), lambda x: bot + edge(x), white, head, f - 0.03)
        for i in range(-2, 3):
            box((0.022, 0.02, bot * -1 + top), black, 0.004, parent=head, loc=(i * 0.13, f - 0.035, (top + bot) / 2))
        box((w * 2, 0.02, 0.026), black, 0.004, parent=head, loc=(0, f - 0.035, (top + bot) / 2))
        return
    if mood == "joy":
        w, top0, depth = 0.40, -0.12, 0.46
        top = lambda x: top0 + 0.05 * (x / w) ** 2
        bot = lambda x: top(x) - depth * math.sqrt(max(0, 1 - (x / w) ** 2)) ** 0.8
    else:  # scream, awe
        w, zc, hh = (0.31, -0.40, 0.27) if mood == "scream" else (0.20, -0.36, 0.20)
        top = lambda x: zc + hh * math.sqrt(max(0, 1 - (x / w) ** 2))
        bot = lambda x: zc - hh * math.sqrt(max(0, 1 - (x / w) ** 2))
    strip(w, top, bot, mouth_in, head, f - 0.015)
    strip(w, lambda x: bot(x) + 0.17 * (1 - (x / w) ** 2), bot, tongue, head, f - 0.022)
    if mood == "joy":
        strip(w * 0.97, top, lambda x: max(bot(x), top(x) - 0.12), white, head, f - 0.029)
        return
    # a round, open mouth: the teeth hang below a real upper lip, with a thinner lip underneath
    strip(w * 0.78, lambda x: top(x) - 0.03, lambda x: max(bot(x), top(x) - 0.145 + 0.05 * (x / w) ** 2), white, head, f - 0.029)
    ring = lambda a: (w * math.cos(a), f - 0.03, zc + hh * math.sin(a))
    for start, thick in ((0, 0.052), (math.pi, 0.036)):
        arc = [start + math.pi * i / 24 for i in range(25)]
        tube([ring(a) for a in arc], [0.026 + (thick - 0.026) * abs(math.sin(a)) for a in arc], mat("#C9684F", 0.4), parent=head)


def fisher(loc, scale=1.0, rot=(0, 0, 0), mood="joy", arms=((-1, 0, -1), (1, 0, -1)), legs=None, head=(0, 0, 0)):
    """Blocky fisher facing the camera. arms and legs are directions: screen left first. legs=() hides them."""
    root = empty(loc, rot, scale)
    vest, shirt, skin, jeans = mat("#FF5A1F", 0.5), mat("#FFFFFF", 0.6), mat(SKIN, 0.5), mat("#2457C5", 0.6)
    yellow, dark = mat("#FFCB1F", 0.45), mat("#1E2430", 0.5)
    box((2, 1, 2), vest, 0.16, parent=root)
    box((2.04, 1.04, 0.22), yellow, 0.05, parent=root, loc=(0, 0, 0.2))
    box((2.04, 1.04, 0.22), yellow, 0.05, parent=root, loc=(0, 0, -0.45))
    box((0.12, 0.1, 1.9), dark, 0.03, parent=root, loc=(0, -0.5, 0))
    for z in (0.2, -0.45):
        box((0.34, 0.12, 0.3), dark, 0.05, parent=root, loc=(0, -0.52, z))
    arms_made = []
    for s, d in zip((-1, 1), arms):
        arm = empty((s * 1.28, 0, 0.72), parent=root)
        arm.rotation_mode, arm.rotation_quaternion = "QUATERNION", Vector(d).to_track_quat("-Z", "Y")
        arms_made.append(arm)
        box((0.82, 0.82, 1.35), shirt, 0.16, parent=arm, loc=(0, 0, -0.42))
        box((0.80, 0.80, 0.85), skin, 0.2, parent=arm, loc=(0, 0, -1.35))
    for s, d in zip((-1, 1), ((-0.05, 0, -1), (0.05, 0, -1)) if legs is None else legs):
        leg = empty((s * 0.5, 0, -0.95), parent=root)
        leg.rotation_mode, leg.rotation_quaternion = "QUATERNION", Vector(d).to_track_quat("-Z", "Y")
        box((0.94, 0.94, 1.7), jeans, 0.14, parent=leg, loc=(0, 0, -0.75))
        box((0.98, 1.25, 0.5), dark, 0.14, parent=leg, loc=(0, -0.12, -1.75))
    h = empty((0, 0, 1.0), head, 1.28, root)
    h = empty((0, 0, 0.66), parent=h)
    box((1.5, 1.42, 1.5), skin, 0.36, parent=h)
    box((1.56, 1.2, 0.8), mat(HAIR, 0.7), 0.3, parent=h, loc=(0, 0.22, 0.42))
    hat = empty((0, 0.06, 0.13), (-7, 0, 0), parent=h)
    cone(1.22, 0.86, 0.34, yellow, 0.06, parent=hat, loc=(0, 0.02, 0.80))
    cone(0.86, 0.70, 0.62, yellow, 0.12, parent=hat, loc=(0, 0.02, 1.20))
    cone(0.885, 0.855, 0.16, mat("#E8452C", 0.5), 0.03, parent=hat, loc=(0, 0.02, 1.02))
    face(h, mood)
    bpy.context.view_layer.update()
    root["hands"] = [c for a in arms_made for c in a.matrix_world @ Vector((0, 0, -1.45))]
    return root


def hand(root, side):
    """World position of the fist: side 0 is screen left."""
    return Vector(root["hands"][side * 3 : side * 3 + 3])


# ---- animals and props -----------------------------------------------------------------------------------------


def vertex_paint(m):
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    a, g = nt.nodes.new("ShaderNodeVertexColor"), nt.nodes.new("ShaderNodeGamma")
    a.layer_name, g.inputs[1].default_value = "Color", 2.2  # the files hold sRGB for Roblox
    nt.links.new(a.outputs[0], g.inputs[0])
    nt.links.new(g.outputs[0], b.inputs["Base Color"])


def animal(name, loc, size, yaw=0, pitch=0, roll=0, bend=0, rainbow=False, glow=3.0, look=None, lip=-90):
    """yaw 0 faces the camera, + turns to screen right; pitch + looks up; size = longest side.

    The eyes look at `look`, or at the camera. Returns the world position on the lips at angle `lip`:
    -90 is the middle of the lower lip, 150 the upper right corner on screen."""
    cam = bpy.context.scene.camera.location
    spin = Matrix.Rotation(math.radians(180 + yaw), 4, "Z") @ Euler((math.radians(pitch), math.radians(roll), 0)).to_matrix().to_4x4()
    d = spin.inverted() @ (Vector(look or cam) - Vector(loc))
    h = hero(name, (d.x, d.z, -d.y), rainbow, glow, bend, lip)
    place = Matrix.Translation(loc) @ spin @ Matrix.Scale(size / h["size"], 4) @ Matrix.Translation(-Vector(h["middle"]))
    for o in h["objects"]:
        o.matrix_world = place
    return place @ Vector(h["mouth"]) if h["mouth"] is not None else None


def egg(loc, size, tint, rot=(0, 0, 0), gap=0.0, tilt=0.0):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(FISH, "egg.glb"))
    root = empty(loc, rot, size / 2.9)
    for o in [o for o in bpy.data.objects if o not in before and o is not root and o.type == "MESH"]:
        part = o.name.split("_")[-1].split(".")[0]
        m = o.data.materials[0].copy()
        o.data.materials[0] = m
        vertex_paint(m)
        m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.25
        if part in ("Top", "Bottom"):
            o.data.materials[0] = mat(tint, 0.25)  # the painted shell has baked shadows that look like dirt up close
        o.parent = root
        up = part in ("Top", "TopTrim", "Crown")
        o.matrix_local = Matrix.Rotation(math.pi, 4, "Z") @ (
            Matrix.Translation((0, 0, gap)) @ Matrix.Rotation(math.radians(tilt), 4, "Y") if up else Matrix.Identity(4)
        )
    return root


def boat(loc, scale=1.0, rot=(0, 0, 0)):
    """A small rowing boat, long side across the screen."""
    root = empty(loc, rot, scale)
    n, m, bm = 24, 10, bmesh.new()
    grid = []
    for i in range(n + 1):
        u = -1 + 2 * i / n
        half, keel, rim = 0.95 * (1 - abs(u) ** 2.6) ** 0.6 if abs(u) < 1 else 0.0, -0.9 + 0.5 * abs(u) ** 3, 0.12 + 0.38 * abs(u) ** 2.2
        grid.append([bm.verts.new((u * 2.6, -half * math.cos(math.pi * j / m), rim + (keel - rim) * math.sin(math.pi * j / m) ** 0.7)) for j in range(m + 1)])
    for a, b in zip(grid, grid[1:]):
        for j in range(m):
            bm.faces.new((a[j], b[j], b[j + 1], a[j + 1]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    hull = obj("hull", mesh(bm), root, material=mat("#E23B2E", 0.4))
    hull.modifiers.new("thick", "SOLIDIFY").thickness = 0.12
    for s in (-1, 1):
        rim = [(g * 2.6, s * (0.95 * (1 - abs(g) ** 2.6) ** 0.6 if abs(g) < 1 else 0), 0.14 + 0.38 * abs(g) ** 2.2) for g in [-1 + i / 12 for i in range(25)]]
        tube(rim, 0.09, mat("#FFFFFF", 0.4), parent=root)
    return root


def barb(end, k, out=(1, 0, 0), into=None):
    """A hook of size k hanging from `end`; its point bends towards `out`.

    With `into` (a point just inside the lips) only the straight part shows: the bend is inside the mouth."""
    steel, out, end = mat("#DDE6F0", 0.2, 0.9, 0.15), Vector(out).normalized(), Vector(end)
    if into:
        into = Vector(into)
        pts, radii = [end, end.lerp(into, 0.5), into, into + Vector((-0.04, 0.9, 0.02))], [0.09 * k] * 4
    else:
        pts = [end + (out * o + Vector((0, 0, z))) * k for o, z in ((0, 0.1), (0, -0.5), (0.05, -0.95), (0.42, -1.1), (0.72, -0.85), (0.72, -0.45))]
        radii = [0.09 * k] * 5 + [0.02 * k]
    tube(pts, radii, steel)
    ball((0.3 * k,) * 3, steel, loc=end + Vector((0, 0, 0.1)) * k)


def beam(loc, angle, length, width, color, strength=1.0):
    """A soft laser beam from `loc`; angle 0 points straight down, + swings to screen right."""
    o = halo(loc, 1.0, color, strength, 0.9)
    o.scale, o.rotation_euler = (width, length, 1), (math.radians(90), math.radians(-angle), 0)


def lightning(a, b, width, seed, glow="#4FB8FF", rim="#36D6FF", forks=5, rough=0.17):
    """An electric bolt from a to b: white-hot core, colored edge, glow, and forks that split off it."""
    g, a, b, cam = random.Random(seed), Vector(a), Vector(b), bpy.context.scene.camera.location  # the edge sits straight behind the core
    pts, size = [a, b], (b - a).length * rough
    while len(pts) < 17:  # break every straight piece in two and push the middle aside
        new = [pts[0]]
        for p, q in zip(pts, pts[1:]):
            side = Vector((q.z - p.z, 0, p.x - q.x)).normalized()
            new += [p.lerp(q, g.uniform(0.4, 0.6)) + side * g.choice((-1, 1)) * g.uniform(0.45, 1) * size, q]
        pts, size = new, size * 0.52
    for w, m, back in ((2.1, flat(rim, 1.3), width * 2.6), (1.0, flat("#FFFFFF", 3), 0)):
        line = tube([p + (p - cam).normalized() * back for p in pts], [width * w * (1 - 0.6 * i / 16) for i in range(17)], m, camera_only=True)
        line.data.splines[0].order_u = 2
    for p, q in zip(pts[::4], pts[4::4]) if forks > 1 else ():  # soft glow along a big bolt
        h = halo(p.lerp(q, 0.5) + Vector((0, g.uniform(0.5, 1.5), 0)), 1.0, glow, 0.9, 1.6)  # glows at one depth would cut each other off
        h.scale, h.rotation_euler = (width * 9, (q - p).length * 0.95, 1), (math.radians(90), math.atan2(q.x - p.x, q.z - p.z), 0)
    for _ in range(forks):
        p = pts[g.randrange(2, 13)]
        way = (b - a).normalized() + Vector((g.choice((-1, 1)) * g.uniform(0.6, 1.1), 0, 0))
        lightning(p, p + way * (b - a).length * g.uniform(0.18, 0.36), width * 0.42, g.random(), glow, rim, 0)


def rod(a, b, sag, color, thick=0.07, line_to=None, reel=True, hook=0.35, slack=0.0, line=0.026, out=(1, 0, 0), into=None):
    a, b, up = Vector(a), Vector(b), Vector(sag)
    pts = [a.lerp(b, t) + up * (t * t) for t in (0, 0.25, 0.5, 0.75, 1)]
    tube(pts, [thick, thick * 0.85, thick * 0.65, thick * 0.45, thick * 0.3], mat(color, 0.35))
    tube([a - (b - a) * 0.10, a, a + (b - a) * 0.12], thick * 1.7, mat("#22262F", 0.6))
    if reel:
        cone(thick * 3.4, thick * 3.4, thick * 3, mat("#C9D3E0", 0.25, 0.9), 0.02, loc=a + (b - a) * 0.16 + Vector((0, -0.06, -thick * 3.6)), rot=(90, 0, 0))
    if line_to:
        end = Vector(line_to)
        drop = Vector((0, 0, -0.10 * (end - pts[-1]).length * slack))
        tube([pts[-1], pts[-1].lerp(end, 0.33) + drop, pts[-1].lerp(end, 0.66) + drop, end], line, flat("#FFFFFF"))
        barb(end, hook, out, into)
    return pts[-1]


def coins(spots, r=0.5):
    gold, face_gold = mat("#FFC21A", 0.22, 0.75, 0.12), mat("#FFE169", 0.25, 0.6, 0.2)
    for i, (x, y, z) in enumerate(spots):
        g = random.Random(i)
        root = empty((x, y, z), (90 + g.uniform(-45, 45), g.uniform(-40, 40), g.uniform(0, 360)), r)
        cone(1, 1, 0.28, gold, 0.07, parent=root)
        for s in (-1, 1):
            cone(0.72, 0.72, 0.08, face_gold, 0.03, parent=root, loc=(0, 0, s * 0.13))


def bubbles(n, seed, area=(W, H), y=(-2, 4), r=(0.04, 0.22), top=None):
    m = bpy.data.materials.new("bubble")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    o, mix, t, e, f = (nt.nodes.new("ShaderNode" + k) for k in ("OutputMaterial", "MixShader", "BsdfTransparent", "Emission", "LayerWeight"))
    e.inputs[0].default_value, f.inputs[0].default_value = lin("#D8F8FF"), 0.25
    nt.links.new(f.outputs[1], mix.inputs[0])
    nt.links.new(t.outputs[0], mix.inputs[1])
    nt.links.new(e.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], o.inputs[0])
    g = random.Random(seed)
    for _ in range(n):
        q = r[0] + (r[1] - r[0]) * g.random() ** 2
        ball((q * 2,) * 3, m, loc=(g.uniform(-area[0], area[0]), g.uniform(*y), g.uniform(-area[1], area[1] if top is None else top)), camera_only=True)


def halo(loc, r, color, strength=1.0, power=2.0):
    """Soft glow that always faces the camera."""
    m = bpy.data.materials.new("halo")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N = lambda k: nt.nodes.new("ShaderNode" + k)
    o, add, t, e, c, g, p = N("OutputMaterial"), N("AddShader"), N("BsdfTransparent"), N("Emission"), N("TexCoord"), N("TexGradient"), N("Math")
    mp, mul = N("Mapping"), N("Math")
    g.gradient_type, p.operation, mul.operation = "SPHERICAL", "POWER", "MULTIPLY"
    mp.inputs["Scale"].default_value = (1 / r,) * 3
    p.inputs[1].default_value, mul.inputs[1].default_value, e.inputs[0].default_value = power, strength, lin(color)
    for a, b in ((c.outputs["Object"], mp.inputs[0]), (mp.outputs[0], g.inputs[0]), (g.outputs[1], p.inputs[0]), (p.outputs[0], mul.inputs[0]),
                 (mul.outputs[0], e.inputs[1]), (t.outputs[0], add.inputs[0]), (e.outputs[0], add.inputs[1]), (add.outputs[0], o.inputs[0])):
        nt.links.new(a, b)
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=r)
    return obj("halo", mesh(bm, False), loc=loc, rot=(90, 0, 0), material=m, camera_only=True)


def sparkles(spots, color="#FFFFFF"):
    m = flat(color, 1.5)
    for x, y, z, r in spots:
        star_shape(4, 0.16, r, m, loc=(x, y, z), rot=(0, 12, 0), camera_only=True)


def sea(z, color, y0=-2.0, depth=60, rough=0.06, height=0.16, foam=True, width=40):
    """Wavy water from y0 back to the horizon. Nothing in front of y0, so the camera sees below it."""
    bm, nx, ny = bmesh.new(), 260, 160
    rows = []
    for j in range(ny + 1):
        y = y0 + depth * (j / ny) ** 2
        row = []
        for i in range(nx + 1):
            x = (-1 + 2 * i / nx) * width * (0.35 + 0.65 * j / ny)
            h = noise.noise((x * 0.5, y * 0.5, z)) + 0.45 * noise.noise((x * 1.3, y * 1.3, 7)) + 0.2 * noise.noise((x * 3.1, y * 3.1, 3))
            row.append(bm.verts.new((x, y, z + h * height)))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for i in range(nx):
            bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    edge = [v.co.copy() for v in rows[0]]
    s = obj("sea", mesh(bm), material=mat(color, rough))
    s.visible_shadow = False
    if foam:
        tube([e + Vector((0, -0.02, 0)) for e in edge[::2]], 0.045, flat("#F2FDFF"), camera_only=True)


def splash(at, r, n, seed, up=3.0):
    g, white, blue = random.Random(seed), mat("#FFFFFF", 0.3, emit=0.5), mat("#9BE7FF", 0.15, emit=0.25)
    for i in range(n):
        a, k = g.uniform(0, math.tau), g.random()
        q = g.uniform(0.05, 0.26) * (1.1 - 0.6 * k)
        ball((q, q, q * g.uniform(1, 1.9)), white if i % 3 else blue, loc=(at[0] + math.cos(a) * r * (0.7 + 0.7 * k), at[1] + math.sin(a) * r * 0.6, at[2] + up * k * g.uniform(0.3, 1)), rot=(0, math.cos(a) * 40, 0))


def blobs(spots, material, res):
    """Round blobs that melt into one shape. spots: (x, y, z, radius)."""
    d = bpy.data.metaballs.new(f"blob{len(bpy.data.metaballs)}x")
    d.resolution = d.render_resolution = res
    for x, y, z, r in spots:
        e = d.elements.new()
        e.co, e.radius = (x, y, z), r * 1.5
    return obj(d.name, d, material=material)


def clouds(spots):
    m = mat("#FFFFFF", 0.9, emit=0.5)
    for k, (x, y, z, s) in enumerate(spots):
        g = random.Random(k + 5)
        blobs([(x + (i - 3) * s * 0.55, y, z + g.uniform(0, 0.35) * s + (0.35 * s if i in (2, 3, 4) else 0), s * g.uniform(0.5, 0.75) * (1 - 0.1 * abs(i - 3))) for i in range(7)], m, 0.12 * s)


# ---- background, light, words, camera --------------------------------------------------------------------------


def world(colors, kind="radial", center=(0.5, 0.5), rays=0, ray=0.12, split=None, ambient="#BFE3FF", power=0.42):
    """Screen-space backdrop that only the camera sees. split = (right colors, slant)."""
    w = bpy.data.worlds.new("w")
    bpy.context.scene.world = w
    w.use_nodes = True
    nt = w.node_tree
    nt.nodes.clear()
    N = lambda k: nt.nodes.new("ShaderNode" + k)
    L = nt.links.new

    def math_(op, a, b=0.0, c=0.0):
        n = N("Math")
        n.operation = op
        for s, v in zip(n.inputs, (a, b, c)):
            if hasattr(v, "links"):
                L(v, s)
            else:
                s.default_value = v
        return n.outputs[0]

    co, sep = N("TexCoord"), N("SeparateXYZ")
    L(co.outputs["Window"], sep.inputs[0])
    sx, sy = sep.outputs[0], sep.outputs[1]

    def paint(cols, cx, cy):
        dx, dy = math_("MULTIPLY", math_("SUBTRACT", sx, cx), 16 / 9), math_("SUBTRACT", sy, cy)
        t = math_("MULTIPLY", math_("SQRT", math_("ADD", math_("MULTIPLY", dx, dx), math_("MULTIPLY", dy, dy))), 1.05)
        if kind == "up":
            t = sy
        r = N("ValToRGB")
        while len(r.color_ramp.elements) < len(cols):
            r.color_ramp.elements.new(0.5)
        for i, c in enumerate(cols):
            r.color_ramp.elements[i].position, r.color_ramp.elements[i].color = i / (len(cols) - 1), lin(c)
        L(t, r.inputs[0])
        out = r.outputs[0]
        if rays:
            s = math_("SINE", math_("MULTIPLY", math_("ARCTAN2", dy, dx), rays))
            k = math_("MULTIPLY", math_("GREATER_THAN", s, 0.0), ray)
            mix = N("Mix")
            mix.data_type = "RGBA"
            L(k, mix.inputs["Factor"])
            L(out, mix.inputs[6])
            mix.inputs[7].default_value = (1, 1, 1, 1)
            out = mix.outputs[2]
        return out

    if split:
        a, b = paint(colors, 0.25, 0.45), paint(split[0], 0.75, 0.45)
        mix = N("Mix")
        mix.data_type = "RGBA"
        L(math_("GREATER_THAN", math_("ADD", sx, math_("MULTIPLY", math_("SUBTRACT", sy, 0.5), -split[1])), 0.5), mix.inputs["Factor"])
        L(a, mix.inputs[6])
        L(b, mix.inputs[7])
        shown = mix.outputs[2]
    else:
        shown = paint(colors, *center)
    cam, amb, lp, sw, out = N("Background"), N("Background"), N("LightPath"), N("MixShader"), N("OutputWorld")
    L(shown, cam.inputs[0])
    amb.inputs[0].default_value, amb.inputs[1].default_value = lin(ambient), power
    L(lp.outputs["Is Camera Ray"], sw.inputs[0])
    L(amb.outputs[0], sw.inputs[1])
    L(cam.outputs[0], sw.inputs[2])
    L(sw.outputs[0], out.inputs[0])


def light(loc, power, color="#FFFFFF", size=3.0, at=(0, 0, 0), spread=180):
    d = bpy.data.lights.new("l", "AREA")
    d.energy, d.color, d.size = power, lin(color)[:3], size
    d.spread = math.radians(spread)
    o = obj("light", d, loc=loc)
    o.rotation_euler = (Vector(at) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    o.visible_camera = False
    return o


def studio(key=1.0, rim="#7FE3FF", rim_power=1.0, warm="#FFF3DF"):
    light((-5, -10, 6), 1250 * key, warm, 4)
    light((6, -10, 1), 360 * key, "#DCEBFF", 5)
    light((-8, 5, 4), 1600 * rim_power, rim, 3)
    light((8, 5, 4), 1600 * rim_power, rim, 3)


def camera(lens=35, up=0.0):
    """up tilts the view from above while (0, 0, 0) stays in the middle."""
    c = bpy.data.cameras.new("cam")
    c.lens, c.sensor_width, c.clip_end = lens, 36, 500
    d = 2 * W * lens / 36
    o = obj("cam", c, loc=(0, -d * math.cos(math.radians(up)), d * math.sin(math.radians(up))), rot=(90 - up, 0, 0))
    bpy.context.scene.camera = o
    return o


def words(text, x, z, size, color="#FFFFFF", tilt=0):
    """Fat letters glued to the camera. x, z in frame units, size = letter height in frame units."""
    cam = bpy.context.scene.camera
    k = 36 / cam.data.lens / (2 * W)  # frame units, one unit in front of the camera
    f = bpy.data.curves.new("words", "FONT")
    f.body, f.align_x, f.align_y, f.space_character = text, "CENTER", "CENTER", 1.08
    f.font = bpy.data.fonts.load(FONT, check_existing=True)
    o = obj("words", f, cam, (x * k, z * k, -1), (0, 0, tilt), flat(color), True)
    o.scale = (size * 1.36 * k,) * 3
    o["size"], o.hide_render = size, True


def letter(path):
    """Second pass: render only the words, grow their mask into a black outline, lay both over the picture."""
    sc = bpy.context.scene
    text = [o for o in sc.objects if o.name.startswith("words")]
    if not text:
        return
    for o in sc.objects:
        o.hide_render = o not in text
    sc.render.film_transparent, sc.cycles.samples, sc.cycles.use_denoising = True, 64, False
    sc.render.filepath = path + ".words.png"
    bpy.ops.render.render(write_still=True)

    def load(p):
        im = bpy.data.images.load(p)
        a = np.empty(im.size[0] * im.size[1] * 4, np.float32)
        im.pixels.foreach_get(a)
        return im, a.reshape(im.size[1], im.size[0], 4)

    pic, under = load(path)
    _, over = load(sc.render.filepath)
    os.remove(sc.render.filepath)
    pad = 64  # np.roll wraps around, so grow the outline with room at the edges
    mask = np.pad(over[..., 3], pad)
    unit = over.shape[1] / (2 * W) * max(o["size"] for o in text)
    ink = mask.copy()
    for q in (0.045, 0.085):
        n = int(math.tau * q * unit) + 8
        for dx, dy in {(round(math.cos(math.tau * i / n) * q * unit), round(math.sin(math.tau * i / n) * q * unit)) for i in range(n)}:
            ink = np.maximum(ink, np.roll(mask, (dy, dx), (0, 1)))
    grown = ink.copy()
    for d in range(1, int(0.07 * unit) + 1):  # a short drop makes the letters sit on the picture
        ink = np.maximum(ink, np.roll(grown, -d, 0))
    ink, mask = ink[pad:-pad, pad:-pad], mask[pad:-pad, pad:-pad]
    rgb, a = under[..., :3], ink[..., None]
    rgb = rgb * (1 - a) + np.array([0.04, 0.04, 0.07], np.float32) * a
    under[..., :3] = rgb * (1 - mask[..., None]) + over[..., :3] * mask[..., None]
    pic.pixels.foreach_set(under.ravel())
    pic.save()


# ---- the pictures ----------------------------------------------------------------------------------------------


def s01_monster_below():
    """He hooked something. It is much too big, and now it is angry."""
    world(["#E4FAFF", "#A4E6FF", "#4CBcFF"], "up")
    camera(28)
    z = 0.95
    card = obj("deep", mesh(_card(60, 40)), loc=(0, 22, z - 20.2), rot=(90, 0, 0), material=gradient("#35D6EE", "#04183F", 13))
    card.visible_shadow = False
    sea(z, "#28B8EA", y0=-1.5)
    clouds([(-11, 30, 9, 2.2), (12, 34, 10.5, 2.6)])
    lip = animal("MidnightSovereign", (-0.2, 3.4, -1.8), 7.5, yaw=3, pitch=12, glow=4, look=(0.2, -10, 2), lip=158)
    boat((-1.3, 0.2, z + 0.34), 0.66, (0, 10, 0))
    man = fisher((-1.5, 0.2, z + 0.88), 0.38, (0, 9, 10), "scream", ((-0.9, -0.4, 0.8), (0.95, -0.5, 0.0)), ())
    at = hand(man, 1)
    rod(at, at + Vector((2.85, 0, 1.3)), (0.2, 0, -1.0), "#8A5A2B", 0.06, lip + Vector((0.20, -0.22, 0.62)), hook=0.72, line=0.03, into=lip + Vector((-0.17, -0.10, -0.42)))
    splash((1.88, -1.6, z - 0.1), 0.4, 34, 3, 0.9)
    words("!!", *((-2.7, 2.6, 1.15) if "--square" in sys.argv else (-3.9, 2.35, 1.6)), "#FF2E2E", 12)
    halo((0.4, 7, -1.8), 8, "#1FD8FF", 0.35)
    bubbles(30, 4, (W, 3.2), (5, 8), top=0.3)
    light((-4, -7, 7), 500, "#FFF1D8", 4, (-1, 0, 2))
    light((3, -9, -3), 650, "#BFEFFF", 5, (0, 2, -2))
    light((-7, 5, -2.5), 620, "#27E3FF", 3, (0, 2, -2.5), 50)
    light((8, 5, -2.5), 620, "#27E3FF", 3, (0, 2, -2.5), 50)


def s02_mythic_catch():
    """Proud face next to the huge rainbow Crystal Kraken he pulled out."""
    world(["#A6F1FF", "#27B4F5", "#0B5FD0"], center=(0.68, 0.55), rays=14, ray=0.13)
    camera(28)
    fisher((-3.35, 0.0, -2.45), 1.38, (0, 0, 20), "joy", ((-0.7, -0.4, 0.9), (0.9, -0.5, 0.45)), head=(-4, 0, 4))
    animal("CrystalKraken", (2.9, 2.2, 0.75), 9.6, yaw=-8, pitch=-2, rainbow=True, glow=2)
    light((-1.5, -6, 6), 500, "#FFFFFF", 1.2, (2.7, 2, 1.5))
    light((8, 3, 1), 900, "#FF5CF0", 2, (2.7, 2, 0.5))
    light((-1.5, 6, 0), 700, "#4DF3FF", 2, (2.7, 2, 0))
    halo((2.7, 3, 0.7), 6, "#FFF0A0", 0.7)
    sparkles([(0.2, -1, 2.5, 0.5), (5.5, -1, -0.6, 0.6), (0.3, -1, -0.9, 0.32), (5.6, -1, 2.8, 0.35)], "#FFF6B8")
    light((1.0, -7, -2.5), 220, "#FFE9A8", 3, (2.6, 0.6, 0.9))
    words("MYTHIC!", 2.6, -2.6, 1.5, "#FFD91F", 4)
    studio(1.0, "#FFE28A", 1.2)


def s03_mystery_egg():
    """The egg cracks open on the dock, and the sea below has noticed."""
    world(["#FFE7B8", "#F08BE0", "#5B2BC4"], "up")
    camera(28)
    z, deck = -1.0, -0.4
    card = obj("deep", mesh(_card(60, 40)), loc=(0, 22, z - 20.2), rot=(90, 0, 0), material=gradient("#1C86C8", "#030A2A", 12))
    card.visible_shadow = False
    sea(z, "#2E8FE0", y0=-1.9)
    wood = [mat(c, 0.7) for c in ("#B97A43", "#A86B38", "#C58A50")]
    for i in range(13):
        box((0.80, 3.2, 0.26), wood[i % 3], 0.05, loc=(-5.2 + i * 0.84, 0.0, deck - 0.13 + 0.02 * (i % 2)))
    for x in (-4.9, 0.95, 5.3):
        cone(0.2, 0.2, 5.5, wood[1], 0.04, loc=(x, -1.2, deck - 2.9))
    fisher((-2.4, -1.75, deck + 0.52), 0.62, (0, 0, 16), "scream", ((-0.5, -0.5, 1.0), (0.4, -0.5, 1.0)), ((-0.12, -1, -0.75), (0.12, -1, -0.6)), head=(0, 0, 6))
    egg((1.75, -0.4, deck + 1.02), 2.85, "#FFB12B", (4, -5, 110), 0.40, 13)
    halo((1.75, 2.2, deck + 1.7), 4.2, "#FFF3A0", 1.2)
    halo((1.7, 0.0, deck + 1.75), 1.5, "#FFFFFF", 2.2, 1.6)
    light((1.7, -0.4, deck + 1.8), 160, "#FFF0A0", 0.4, (-3, -1, 1))
    words("?", 1.85, deck + 0.95, 1.15, "#FFFFFF", 6)
    animal("Megalodon", (-0.45, 3.2, -3.0), 8.8, yaw=-40, pitch=20, roll=-4, bend=0.4, look=(-2, -6, 1))
    animal("MidnightSovereign", (3.75, 3.0, -2.95), 5.0, yaw=-12, pitch=22, glow=4, look=(0.5, -7, 1.5))
    animal("KrakenArm", (-5.5, 1.6, -2.75), 3.6)
    bubbles(26, 4, (W, 3.2), (-1, 2), top=-1.2)
    sparkles([(3.9, -1, 2.6, 0.36), (-0.2, -1, 2.9, 0.3), (5.2, -1, 1.2, 0.24)], "#FFF6B8")
    light((-4, -8, 7), 760, "#FFE9D0", 4, (-0.5, 0, 1))
    light((0, -9, -4), 420, "#9FD4FF", 5, (0, 2, -3))
    light((-8, 5, -3.5), 600, "#27E3FF", 3, (-2, 2, -3), 60)
    light((8, 5, -3.5), 600, "#B05CFF", 3, (2, 2, -3), 60)


def s04_common_vs_secret():
    """Before and after."""
    world(["#6E8CA8", "#3B536E", "#22344A"], rays=0, split=(["#FFF08A", "#FF8A1F", "#D81E1E"], 0.16))
    camera(32)
    divider()
    man = fisher((-3.75, 0.5, -2.45), 1.12, (0, 0, 12), "sad", ((-0.3, -0.2, -1), (0.45, -0.9, 0.55)), head=(6, 0, 0))
    animal("Clownfish", hand(man, 1) + Vector((0.05, -0.4, 0.95)), 1.75, yaw=-35, roll=4)
    animal("KelpKraken", (3.0, 1.4, -0.35), 6.6, yaw=-4, pitch=0, glow=1.5)
    fisher((4.45, -1.8, -2.75), 0.6, (0, 0, -14), "joy", ((-0.8, -0.1, 1), (0.8, -0.1, 1)))
    halo((3.1, 5, 0.6), 5.5, "#FFF6B0", 0.7)
    light((0.5, -5, 6), 520, "#FFFFFF", 1.0, (3, 1.4, 1))  # small and bright: hard, wet highlights
    light((7.5, 2.5, 1.5), 700, "#8CFFF0", 1.5, (3, 1.4, 0))
    light((-0.5, 4.5, 1), 500, "#F6FF8C", 1.5, (3, 1.4, 0))
    sparkles([(1.75, -1.2, 1.15, 0.34), (4.1, -1.2, 0.9, 0.22), (0.55, -1.2, -1.2, 0.26)])
    words("COMMON", -3.5, 2.62, 0.95, "#FFFFFF", 3)
    words("SECRET", 3.4, 2.6, 1.12, "#FFE01F", -4)
    studio(0.95, "#FFD27A", 1.0)


def s05_deepest():
    """One small diver, one enormous thing looking at him."""
    world(["#02040F", "#071A55", "#0F6DBB"], "up")
    camera(24)
    animal("TheForgottenOne", (8.6, 8.2, -2.3), 28, yaw=-46, pitch=7, glow=4)
    halo((1.5, 10, -1.0), 9, "#8A3BFF", 0.5)
    fisher((-4.0, -1.0, 0.5), 0.56, (-14, 16, 26), "scream", ((-0.9, -0.2, 0.7), (0.9, -0.3, 0.6)), ((-0.3, 0.5, -1), (0.4, 0.3, -1)))
    halo((-4.3, 1.5, 1.2), 3.2, "#8FEAFF", 0.55)
    bubbles(30, 9, y=(-2, 2))
    words("100,000 M", 2.4, 2.5, 1.25, "#FFFFFF", -3)
    light((-5, -7, 5), 420, "#D8F4FF", 3, (-4.3, -1, 1))
    light((-3, -9, -2), 900, "#CFE6FF", 4, (1, 2, -1))
    light((-7, 7, 2), 2200, "#B45CFF", 3, (1, 2, -1))
    light((6, 4, 7), 2600, "#37C8FF", 4, (1, 2, -1))


def s06_tug_of_war():
    """The catch is winning."""
    world(["#E8FBFF", "#8FDDFF", "#2A93EE"], "up")
    camera(26)
    sea(-3.05, "#1597DD", y0=-9, foam=False, height=0.3)
    clouds([(-2, 34, 13, 2.2), (14, 36, 11, 2.4)])
    wood = [mat(c, 0.7) for c in ("#B97A43", "#A86B38", "#C58A50")]
    for i in range(8):
        box((0.86, 4.6, 0.3), wood[i % 3], 0.05, loc=(-7.3 + i * 0.9, 0.4, -2.85 + 0.02 * (i % 2)))
    for y in (-1.8, 2.5):
        cone(0.28, 0.28, 2.4, wood[1], 0.05, loc=(-0.75, y, -3.0))
    man = fisher((-3.7, 0.0, -0.55), 0.92, (0, -20, 34), "grit", ((0.95, -0.75, -0.25), (0.75, -0.75, -0.05)), ((0.1, -0.2, -1), (0.75, -0.3, -0.8)), head=(0, 6, -8))
    lip = animal("Megalodon", (3.9, 1.4, 0.3), 9.0, yaw=-46, pitch=12, roll=-8, bend=0.5)
    at = hand(man, 1) + Vector((0, -0.45, 0))
    rod(at, at + Vector((1.15, 0, 2.5)), (0.35, 0, -0.8), "#FFCB1F", 0.1, lip + Vector((0.04, 0.02, 0.66)), hook=0.85, line=0.035, into=lip + Vector((0.12, 0.14, -0.10)))
    splash((3.6, 0.4, -3.0), 2.6, 150, 5, 4.0)
    halo((3.2, 8, 0.8), 6, "#FFFFFF", 0.4)
    studio(1.15, "#FFF0C8", 1.0)


def s07_rich_tank():
    """My fish pay me."""
    world(["#B43BFF", "#4A12B8", "#0B0636"], center=(0.5, 0.55))
    camera(28)
    neon = ("#FF2BD6", "#19F0FF", "#7CFF2B", "#FFE01F", "#FF6A1F")
    for x, n, off in ((-4.0, 9, 6), (4.0, 9, -6), (0, 8, 0)):  # a fan of lasers from each lamp
        for i in range(n):
            beam((x * 1.35, 7 + 0.1 * i, 4.2), off + (i - (n - 1) / 2) * 17, 13, 0.16 if i % 2 else 0.42, neon[(i + int(x)) % 5], 1.5 if i % 2 else 0.8)
    g = random.Random(8)
    for _ in range(46):  # spots of light from the mirror balls
        halo((g.uniform(-8, 8), 6.5, g.uniform(-4, 4)), g.uniform(0.14, 0.34), g.choice(neon), 1.6, 0.6)
    halo((0, 6, 0.3), 5, "#FF7BF2", 0.6)
    for x in (-3.75, 3.75):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=0.6)
        obj("mirror ball", mesh(bm, False), loc=(x, 2.4, 2.95), rot=(12, 0, 20 * x), material=mat("#E8ECFF", 0.08, 1.0, 0.12))
        sparkles([(x + 0.2, 1.2, 3.0, 0.3)])
    light((-7, 1, 2), 900, "#FF2BD6", 2, (0, 0, 0))
    light((7, 1, 2), 900, "#19F0FF", 2, (0, 0, 0))
    animal("CelestialLeviathan", (-4.7, 2.6, 1.6), 7.0, yaw=50, pitch=4)
    animal("GoldenMantaRay", (4.5, 2.6, 1.55), 5.0, yaw=-24, pitch=-16, roll=-12)
    animal("Pufferfish", (-4.0, -1.2, -0.4), 2.15, yaw=22)
    animal("Clownfish", (4.05, -1.2, -0.4), 2.5, yaw=-42)
    frame = mat("#FFC21A", 0.25, 0.6, 0.1)
    for x in (-6.75, 6.75):
        box((0.5, 0.5, 9), frame, 0.08, loc=(x, 1, 0))
    fisher((0, -0.6, -2.75), 1.3, (0, 0, 0), "joy", ((-0.62, -0.3, 1), (0.62, -0.3, 1)), head=(-4, 0, 4))
    g = random.Random(3)
    spots = [(x * 0.62 + g.uniform(-0.3, 0.3), g.uniform(-2.6, -1.6), -3.2 + g.uniform(-0.2, 0.9) * (0.35 + abs(x) / 9)) for x in range(-10, 11) for _ in range(5)]
    spots += [(-3.4, -2, -1.5), (3.4, -2, -1.6), (-5.6, -2, 0.75), (5.6, -2, 0.75)]
    coins(spots, 0.42)
    bubbles(22, 2, y=(0.5, 4))
    words("+400B/S", 0, 2.68, 1.15, "#5CFF4D", 0)
    studio(0.85, "#FF8CF5", 1.0)


def s08_free_vs_10b():
    """Same man, two rods."""
    world(["#7FD4FF", "#2C86DC", "#123F91"], split=(["#FFF6B0", "#FFC21A", "#F07A00"], 0.16))
    camera(30)
    divider()
    man = fisher((-4.0, 0.4, -2.4), 1.14, (0, 0, 10), "sad", ((-0.3, -0.2, -1), (0.5, -0.9, 0.5)), head=(4, 0, 0))
    at = hand(man, 1) + Vector((0, -0.55, 0))
    rod(at + Vector((0, 0, -0.5)), at + Vector((0.2, 0, 2.1)), (0.6, 0, -0.1), "#7A5130", 0.085, at + Vector((0.95, 0, -0.5)), False)
    man = fisher((2.3, 0.4, -2.4), 1.1, (0, 0, 2), "joy", ((-0.6, -0.6, 0.8), (0.5, -0.9, 0.25)))
    at = hand(man, 1) + Vector((0, -0.5, 0))
    gold = mat("#FFB400", 0.18, 0.85, 0.12)
    glow = mat("#22E4FF", 0.2, emit=1.6)
    r = empty(at, (0, 6, 0), 0.9)
    tube([(0, 0, -3.4), (0, 0, 1.3)], 0.13, gold, parent=r)
    for x in (-0.55, 0, 0.55):
        tip = 2.7 if x == 0 else 2.4
        tube([(0, 0, 1.15), (x, 0, 1.2), (x, 0, 1.6), (x, 0, tip - 0.35)], 0.10, gold, parent=r)
        cone(0.22, 0.0, 0.6, glow, 0.005, parent=r, loc=(x, 0, tip - 0.1))
    ball((0.5, 0.5, 0.5), glow, parent=r, loc=(0, -0.05, 1.15))
    halo(at + Vector((0.1, 1.6, 1.7)), 2.8, "#8FF8FF", 0.8)
    halo((3.2, 5, 0.2), 5.5, "#FFFFFF", 0.5)
    sparkles([(5.8, -2, -1.2, 0.32), (1.2, -2, 1.1, 0.4), (5.9, -2, 1.2, 0.3)], "#FFFFFF")
    words("FREE", -3.6, 2.6, 1.2, "#FFFFFF", 3)
    words("10 BILLION", 3.2, 2.65, 0.95, "#5CFF4D", -3)
    studio(1.0, "#FFE7A0", 1.0)


def s09_kraken():
    """Storm, small boat, very large problem."""
    world(["#1E8FC0", "#173F8C", "#0C0830"], "up")
    camera(24)
    halo((1.5, 13, 2.5), 11, "#7FB9FF", 0.45)
    animal("CrystalKraken", (0.9, 3.6, 0.3), 10.8, yaw=-8, pitch=-2, glow=1.2, look=(-1.6, -8, -1))
    sea(-2.55, "#0E7FB5", y0=-9, foam=False, height=0.32, rough=0.1)
    animal("KrakenArmL", (-5.2, 1.0, -0.7), 5.6)
    animal("KrakenArm", (5.5, 0.6, -0.9), 5.6)
    lightning((-4.6, 9, 8.2), (-8.6, 9, 3.8), 0.15, 4, forks=6)
    lightning((6.6, 9, 8.2), (8.9, 9, 3.2), 0.15, 11, "#A86BFF", "#B98CFF", 6)
    lightning((-2.2, 12, 9.5), (-4.4, 12, 0.4), 0.06, 7, "#8A6BFF", "#9FC8FF", 5)  # further away
    for x, z, color, rim, seed in ((-4.1, 1.75, "#4FD8FF", "#36D6FF", 3), (4.2, 1.5, "#B57BFF", "#B98CFF", 5)):
        halo((x, -0.9, z), 1.5, color, 1.5, 1.8)  # it strikes the arm
        halo((x, -0.95, z), 0.55, "#FFFFFF", 3, 1.5)
        g = random.Random(seed)
        for k in range(7):  # arcs crawl over the skin
            q = math.radians(200 + 140 * k / 6 + g.uniform(-12, 12)) if k < 5 else math.radians(g.uniform(20, 160))
            reach = g.uniform(0.7, 1.5)
            lightning((x, -1, z), (x + math.cos(q) * reach, -1, z + math.sin(q) * reach), 0.026, seed * 10 + k, color, rim, 1, 0.22)
    boat((-1.5, -2.6, -2.2), 0.72, (6, -9, 4))
    fisher((-1.6, -2.6, -1.55), 0.42, (0, -7, 0), "scream", ((-0.9, -0.2, 0.9), (0.9, -0.2, 0.9)))
    splash((-1.5, -2.6, -2.8), 1.8, 60, 8, 1.0)
    light((-3, -9, 2), 420, "#FFF1D8", 3, (0, -2, -1))
    light((5, -8, 3), 900, "#BFEFFF", 5, (0, 3, 1))
    light((-9, 6, 5), 3000, "#58F0FF", 4, (0, 3, 1))
    light((9, 6, 5), 3000, "#C07BFF", 4, (0, 3, 1))


def s10_prismatic():
    """A one in ten million color, right in your face."""
    world(["#FFFFFF", "#FF7BDD", "#7A22D8"], center=(0.36, 0.5), rays=16, ray=0.16)
    camera(26)
    fisher((3.6, 1.4, -2.2), 1.45, (0, 0, -20), "awe", ((-0.15, -0.7, 1.0), (0.35, -0.6, 1.0)), head=(0, 0, -6))
    animal("Pufferfish", (-2.15, -1.0, -0.15), 5.5, yaw=20, pitch=3, roll=-5, rainbow=True)
    halo((-1.75, 2.4, 0.0), 6, "#FFFFFF", 1.0)
    sparkles([(-5.4, -2.5, 1.5, 0.6), (0.75, -2.5, 2.1, 0.45), (-5.1, -2.5, -2.0, 0.45), (0.9, -2.5, -2.2, 0.4), (5.5, -2, 2.7, 0.35)])
    words("1 IN 10,000,000", 1.0, -2.65, 1.12, "#FFFFFF", 3)
    studio(1.0, "#FFD3FA", 1.2)


def s11_pond_cast():
    """A calm cast off the end of the dock, with the fish waiting below."""
    world(["#FFF6D8", "#A9E8FF", "#4CBCFF"], "up")
    camera(28)
    z, deck = -0.75, -0.3
    card = obj("deep", mesh(_card(60, 40)), loc=(0, 22, z - 20.2), rot=(90, 0, 0), material=gradient("#4FE0D8", "#0B4A7A", 12))
    card.visible_shadow = False
    sea(z, "#35C4DD", y0=-1.9)
    clouds([(-3, 34, 13, 1.8), (13, 36, 11.5, 2.2)])
    g = random.Random(5)
    for x in range(-26, 27, 4):  # the far bank
        ball((8, 6, 4.2 + g.random() * 2.4), mat(g.choice(("#58C24A", "#6BD457", "#49AE45")), 0.8, 0, 0.45), loc=(x, 31, 0.2))
    for x, k in ((-13, 1.0), (-8.5, 0.75), (9.5, 0.8), (14, 1.1)):
        cone(0.45 * k, 0.35 * k, 4 * k, mat("#8A5A33", 0.8), 0.05, loc=(x, 27, 2.6))
        for dx, dz, w in ((0, 5.6, 4.4), (-1.5, 4.7, 3.2), (1.5, 4.8, 3.2)):
            ball((w * k,) * 3, mat("#3FA548", 0.8, 0, 0.35), loc=(x + dx * k, 27, 0.6 + dz * k))
    wood = [mat(c, 0.7) for c in ("#B97A43", "#A86B38", "#C58A50")]
    for i in range(7):
        box((0.80, 3.2, 0.26), wood[i % 3], 0.05, loc=(-6.6 + i * 0.84, 0.0, deck - 0.13 + 0.02 * (i % 2)))
    for x, y in ((-5.2, -1.2), (-1.45, -1.2)):
        cone(0.2, 0.2, 5.5, wood[1], 0.04, loc=(x, y, deck - 2.5))
    man = fisher((-2.6, -0.6, deck + 1.18), 0.50, (0, 4, 26), "joy", ((0.15, -0.8, -0.7), (0.8, -0.6, 0.35)), ((-0.15, 0.1, -1), (0.2, -0.15, -1)), head=(0, 0, 4))
    at = hand(man, 1)
    cork = Vector((3.3, -1.7, z + 0.1))
    tip = rod(at, at + Vector((2.2, -0.3, 1.5)), (0.25, 0, -0.35), "#8A5A2B", 0.06)
    tube([tip, tip.lerp(cork, 0.3) + Vector((0.3, 0, 0.35)), tip.lerp(cork, 0.7) + Vector((0.35, 0, 0.3)), cork], 0.022, flat("#FFFFFF"))
    ball((0.36, 0.36, 0.36), mat("#FFFFFF", 0.25), loc=cork)
    ball((0.38, 0.38, 0.30), mat("#FF3B2E", 0.25), loc=cork + Vector((0, 0, 0.09)))
    end = cork + Vector((0, 0.1, -1.15))
    tube([cork, end], 0.022, flat("#FFFFFF"))
    barb(end, 0.4)
    animal("Clownfish", (1.55, 0.6, -2.2), 2.0, yaw=50, pitch=8, look=(5, -4, -1.8))
    animal("Pufferfish", (5.6, 0.8, -2.3), 2.0, yaw=-38, pitch=6, look=(2, -5, -1.6))
    animal("BlueTang", (-4.0, 1.2, -2.35), 2.5, yaw=66, pitch=4)
    animal("Clownfish", (-0.9, 3.4, -3.2), 1.5, yaw=62)
    bubbles(24, 12, (W, 3.2), (-1, 2), top=-1.2)
    light((-4, -8, 7), 620, "#FFF1D8", 4, (0, 0, 1))
    light((1, -9, -3), 480, "#D8FFFA", 5, (0, 1, -2.4))
    light((8, 5, -2.5), 420, "#7DFFF0", 3, (0, 2, -2.5), 60)


def s12_tiny_vs_giant_tank():
    """Where you start, and where it goes."""
    world(["#8C98A3", "#56626E", "#2C343D"], split=(["#FFE27A", "#FF8F1F", "#D8401A"], 0.16))
    camera(26)
    divider()
    man = fisher((-3.75, 0.7, -1.8), 0.94, (0, 0, 8), "sad", ((0.22, -1, -0.12), (-0.22, -1, -0.12)), head=(10, 0, 0))
    tank((-4.5, -2.35), (-1.95, -0.7), (-2.2, -0.9), mat("#5B4A3C", 0.7), 0.09, "#A9C9D6", "#5E8798")
    animal("Clownfish", (-3.42, -1.3, -1.5), 1.25, yaw=28, pitch=-6)
    tank((0.62, 9.5), (0.6, 4.6), (-2.85, 2.2), mat("#FFC21A", 0.22, 0.6, 0.12), 0.24, "#17B5FF", "#0B1470")
    halo((4.4, 4.5, 0.1), 5.0, "#49C8FF", 0.5)
    animal("TheForgottenOne", (5.75, 3.0, -0.3), 12.5, yaw=-42, pitch=5, glow=4)
    animal("CrystalKraken", (1.75, 3.6, 1.75), 2.9, yaw=10, glow=3)
    animal("GoldenMantaRay", (6.2, 2.4, 1.85), 2.7, yaw=-20, pitch=-18, roll=-8)
    bubbles(26, 4, area=(8, 2.6), y=(1.0, 2.0), r=(0.03, 0.13))
    for o in [o for o in bpy.data.objects if o.type == "MESH" and o.data.materials and o.data.materials[0].name.startswith("bubble") and o.location.x < 1]:
        bpy.data.objects.remove(o)
    g = random.Random(5)
    fisher((1.0, -1.3, -2.6), 0.5, (0, 0, 8), "cool", ((-0.8, -0.1, 1), (0.8, -0.1, 1)))
    coins([(x * 0.42 + g.uniform(-0.15, 0.15), g.uniform(-1.9, -0.6), -3.25 + g.uniform(-0.1, 0.1) + 0.03 * x) for x in range(0, 15) for _ in range(3)], 0.32)
    light((1.6, 0.8, 1.6), 130, "#7DF3FF", 1.5, (4.5, 3.0, -0.2))  # the tank lights what is in it, and the man in front
    light((1.0, 0.9, 0.2), 120, "#35E6FF", 1.5, (1.35, -1.3, -2.2))
    light((8.5, 4.4, 2.0), 500, "#A45CFF", 2, (5, 3.0, -0.2))
    words("5/S", -3.6, 2.62, 1.1, "#FFFFFF", 3)
    words("400K/S", 3.5, 2.68, 1.2, "#5CFF4D", -2)
    studio(0.6, "#FFE3A0", 0.7)
    light((-5, -8, 5), 170, "#E9F1F8", 4, (-3.8, 0.5, -1.5), 60)


def see_through(color, alpha, strength=1.0):
    m = flat(color, strength)
    nt = m.node_tree
    e, o = (next(n for n in nt.nodes if n.type == k) for k in ("EMISSION", "OUTPUT_MATERIAL"))
    mix, t = nt.nodes.new("ShaderNodeMixShader"), nt.nodes.new("ShaderNodeBsdfTransparent")
    mix.inputs[0].default_value = alpha
    for a, b in ((t.outputs[0], mix.inputs[1]), (e.outputs[0], mix.inputs[2]), (mix.outputs[0], o.inputs[0])):
        nt.links.new(a, b)
    return m


def tank(x, y, z, frame, t, top, bottom):
    """Glass box from (low, high) pairs: painted water behind, sand, a frame of thickness t and shine on the glass."""
    (x0, x1), (y0, y1), (z0, z1) = x, y, z
    w, h, d, mx, my = x1 - x0, z1 - z0, y1 - y0, (x0 + x1) / 2, (y0 + y1) / 2
    far = -bpy.context.scene.camera.location.y
    k = (far + y1) / (far + y0) if z1 > 0 else 1  # a tank above eye level: the water reaches as far as the front glass looks, so no backdrop shows inside
    (a0, a1), (b0, b1) = (min(x0, x0 * k), max(x1, x1 * k)), (min(z0, z0 * k), max(z1, z1 * k))
    back = _card(a1 - a0, b1 - b0)
    bmesh.ops.translate(back, vec=(0, 20 - (b1 - b0) / 2, 0), verts=back.verts)  # gradient() wants the top edge at 20
    obj("water", mesh(back, False), loc=((a0 + a1) / 2, y1 + 0.2, b1 - 20), rot=(90, 0, 0), material=gradient(top, bottom, b1 - b0), camera_only=True)
    obj("side", mesh(_card(d, h), False), loc=(x0, my, z0 + h / 2), rot=(90, 0, 90), material=see_through(top, 0.25), camera_only=True)
    box((w, d, t * 1.6), mat("#C9A468", 0.9), 0.02, loc=(mx, my, z0 + t * 0.8))
    for zz in (z0, z1):
        for yy in (y0, y1):
            box((w + t, t, t), frame, t * 0.2, loc=(mx, yy, zz))
        for xx in (x0, x1):
            box((t, d, t), frame, t * 0.2, loc=(xx, my, zz))
    for xx in (x0, x1):
        for yy in (y0, y1):
            box((t, t, h), frame, t * 0.2, loc=(xx, yy, z0 + h / 2))
    shine = see_through("#FFFFFF", 0.22)
    for k, wide in ((0.12, 0.10), (0.25, 0.04)):  # two slanted streaks across the front glass
        a, b, s = x0 + h * k, x0 + h * (k + wide), h * 0.3
        bm = bmesh.new()
        bm.faces.new([bm.verts.new(v) for v in ((a, y0, z1 - h * 0.42), (b, y0, z1 - h * 0.42), (b + s, y0, z1 - t), (a + s, y0, z1 - t))])
        obj("shine", mesh(bm, False), material=shine, camera_only=True)


def divider():
    """White line along the slant of a split world (0.16)."""
    tube([(-1.11, 0, -3.9), (0, 0, 0), (1.11, 0, 3.9)], 0.07, flat("#FFFFFF"), camera_only=True)


def _card(w, h):
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=0.5)
    bmesh.ops.scale(bm, vec=(w, h, 1), verts=bm.verts)
    return bm


def gradient(top, bottom, span):
    """Underwater backdrop: bright at the surface, dark `span` units down."""
    m = flat(top)
    nt = m.node_tree
    e = next(n for n in nt.nodes if n.type == "EMISSION")
    c, s, k, r = (nt.nodes.new("ShaderNode" + n) for n in ("TexCoord", "SeparateXYZ", "MapRange", "ValToRGB"))
    k.inputs[1].default_value, k.inputs[2].default_value = 20 - span, 20
    r.color_ramp.elements[0].color, r.color_ramp.elements[1].color = lin(bottom), lin(top)
    nt.links.new(c.outputs["Object"], s.inputs[0])
    nt.links.new(s.outputs[1], k.inputs[0])
    nt.links.new(k.outputs[0], r.inputs[0])
    nt.links.new(r.outputs[0], e.inputs[0])
    return m


def main():
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    opt = lambda k: args[args.index(k) + 1] if k in args else None
    only, draft, out = (opt("--only") or "").split(","), "--draft" in args, os.path.abspath(opt("--out") or OUT)
    for name, scene in sorted(globals().items()):
        if not (name[0] == "s" and name[1:3].isdigit()) or (only != [""] and name[1:3] not in only):
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.preferences.addon_enable(module="cycles")
        prefs = bpy.context.preferences.addons["cycles"].preferences
        prefs.compute_device_type = "OPTIX"
        prefs.get_devices()
        for d in prefs.devices:
            d.use = d.type == "OPTIX"
        sc = bpy.context.scene
        scene()
        sc.render.engine, sc.cycles.device = "CYCLES", "GPU"
        sc.cycles.samples, sc.cycles.use_denoising, sc.cycles.transparent_max_bounces = (32 if draft else 256), True, 64
        sc.view_settings.view_transform = "Standard"
        sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 1920, 1080, 40 if draft else 100
        if "--square" in args:
            sc.render.resolution_x = sc.render.resolution_y = 512
            sc.camera.data.lens *= 16 / 9
        sc.render.filepath = os.path.join(out, ("icon_" if "--square" in args else "") + name[1:] + ".png")
        bpy.ops.render.render(write_still=True)
        letter(sc.render.filepath)
        print("DONE", name)


if __name__ == "__main__":
    main()
