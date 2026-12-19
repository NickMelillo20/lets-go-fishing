"""Stylized fish base meshes for Lets Go Fishing -> assets/fish/<name>.fbx.

Each fish is a few soft ellipsoids (body, tail stalk, chunky lens fins) joined
into one smooth-shaded mesh, about 4 studs long, facing -Y in Blender
(-Z / forward in Roblox after the FBX axis conversion). Colors are applied in
game via MeshPart.Color, so the meshes carry no materials.

Run: "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" -b --python tools/blender/fish_meshes.py
"""

import math
import os

import bpy

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "fish")

# (location xyz, scale xyz, rotation xyz degrees); Blender: X = side, Y = length (front = -Y), Z = up
FISH = {
    "round": [
        ((0, 0, 0), (0.9, 1.1, 1.0), (0, 0, 0)),  # body
        ((0, 0.95, 0), (0.4, 0.55, 0.45), (0, 0, 0)),  # tail stalk
        ((0, 1.45, 0.35), (0.12, 0.45, 0.6), (-35, 0, 0)),  # tail lobes
        ((0, 1.45, -0.35), (0.12, 0.45, 0.6), (35, 0, 0)),
        ((0, 0.15, 0.95), (0.12, 0.55, 0.4), (-12, 0, 0)),  # dorsal
        ((0.8, -0.1, -0.25), (0.1, 0.35, 0.22), (-20, 0, 35)),  # pectorals
        ((-0.8, -0.1, -0.25), (0.1, 0.35, 0.22), (-20, 0, -35)),
    ],
    "long": [
        ((0, 0, 0), (0.55, 1.8, 0.6), (0, 0, 0)),
        ((0, 1.6, 0), (0.28, 0.6, 0.3), (0, 0, 0)),
        ((0, 2.2, 0.3), (0.1, 0.4, 0.45), (-40, 0, 0)),
        ((0, 2.2, -0.3), (0.1, 0.4, 0.45), (40, 0, 0)),
        ((0, 0.3, 0.55), (0.1, 1.0, 0.25), (-5, 0, 0)),
        ((0.5, -0.6, -0.2), (0.08, 0.3, 0.16), (-20, 0, 35)),
        ((-0.5, -0.6, -0.2), (0.08, 0.3, 0.16), (-20, 0, -35)),
    ],
    "ray": [
        ((0, 0, 0), (1.0, 0.9, 0.3), (0, 0, 0)),  # disc body
        ((1.0, 0.1, 0), (0.9, 0.55, 0.12), (0, 0, -15)),  # wings
        ((-1.0, 0.1, 0), (0.9, 0.55, 0.12), (0, 0, 15)),
        ((0, 1.3, 0), (0.12, 0.9, 0.12), (0, 0, 0)),  # tail (chunky, not a spike)
    ],
    "shark": [
        ((0, 0, 0), (0.75, 1.9, 0.8), (0, 0, 0)),
        ((0, -1.5, -0.1), (0.55, 0.7, 0.5), (0, 0, 0)),  # snout
        ((0, 1.75, 0.05), (0.3, 0.7, 0.32), (0, 0, 0)),
        ((0, 2.35, 0.55), (0.1, 0.4, 0.75), (-35, 0, 0)),  # tall upper tail lobe
        ((0, 2.3, -0.3), (0.1, 0.3, 0.4), (40, 0, 0)),
        ((0, -0.1, 0.95), (0.12, 0.5, 0.6), (-30, 0, 0)),  # signature dorsal
        ((0.75, -0.5, -0.45), (0.1, 0.55, 0.25), (-25, 0, 40)),
        ((-0.75, -0.5, -0.45), (0.1, 0.55, 0.25), (-25, 0, -40)),
    ],
}


def ellipsoid(loc, scale, rot):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, location=loc)
    ob = bpy.context.active_object
    ob.scale = scale
    ob.rotation_euler = [math.radians(a) for a in rot]
    return ob


def build(name, parts):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    obs = [ellipsoid(*p) for p in parts]
    for ob in obs:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()
    ob = bpy.context.active_object
    ob.name = f"Fish_{name}"
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.object.shade_smooth()
    bpy.ops.export_scene.fbx(
        filepath=os.path.join(OUT, f"{name}.fbx"),
        use_selection=True,
        apply_scale_options="FBX_SCALE_UNITS",
        mesh_smooth_type="FACE",
    )
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    print(f"fish_meshes: {name}.fbx  ~{tris} tris")


os.makedirs(OUT, exist_ok=True)
for fish_name, fish_parts in FISH.items():
    build(fish_name, fish_parts)
