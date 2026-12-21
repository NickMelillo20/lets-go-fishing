# Robux item art: turn ForgeGUI downloads into upload-ready icons.
# Put each download in assets/robux/raw/<id>.png (id from Config/Shop.luau), then run:
#   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --python assets/robux/process.py
# Writes assets/robux/<id>.png (512x512, upload this) and assets/robux/check/<id>_64.png
# (look at it: if you can't tell the item at 64 px, regenerate).
import os

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "raw")
CHECK = os.path.join(HERE, "check")
os.makedirs(CHECK, exist_ok=True)


def save_scaled(src, size, out):
    img = bpy.data.images.load(src)
    img.scale(size, size)
    img.filepath_raw = out
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


for name in sorted(os.listdir(RAW) if os.path.isdir(RAW) else []):
    if not name.lower().endswith(".png"):
        continue
    src = os.path.join(RAW, name)
    probe = bpy.data.images.load(src)
    w, h = probe.size
    bpy.data.images.remove(probe)
    if w != h:
        print(f"SKIP {name}: {w}x{h} is not square, regenerate at 1:1")
        continue
    base = os.path.splitext(name)[0]
    save_scaled(src, 512, os.path.join(HERE, base + ".png"))
    save_scaled(src, 64, os.path.join(CHECK, base + "_64.png"))
    print(f"OK {base}.png ({w}px -> 512px)")
