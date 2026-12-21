"""Phone-size check: every picture at 160 x 90 in color, with the same picture in gray under it.
blender -b --python tools/blender/thumb_check.py -- <folder> <out.png>
Gray shows light and dark only: if the hero is lost there, color alone will not save it. The dark strip marks
the bottom 15% (our own estimate) that the player count can cover on Roblox: keep text and faces out of it.
"""
import os
import sys

import bpy
import numpy as np

folder, out = sys.argv[sys.argv.index("--") + 1:]
W, H, GAP, COLS = 160, 90, 8, 6
names = sorted(f for f in os.listdir(folder) if f.endswith(".png") and not f.startswith("icon"))
assert names, f"no pictures in {folder}"
rows = -(-len(names) // COLS)
sheet = np.full((rows * 2 * (H + GAP), COLS * (W + GAP), 4), (0.07, 0.08, 0.09, 1), np.float32)
for i, name in enumerate(names):
    image = bpy.data.images.load(os.path.abspath(os.path.join(folder, name)))
    w, h = image.size
    px = np.empty(w * h * 4, np.float32)
    image.pixels.foreach_get(px)
    # average whole blocks, as a phone does; Image.scale skips pixels and looks sharper than it will be
    k = min(w // W, h // H)
    assert k, f"{name} is smaller than {W} x {H}"
    small = px.reshape(h, w, 4)[: H * k, : W * k].reshape(H, k, W, k, 4).mean((1, 3))
    gray = small.copy()
    gray[..., :3] = (small[..., :3] @ np.array([0.2126, 0.7152, 0.0722], np.float32))[..., None]
    small[: round(H * 0.15), :, :3] *= 0.45
    row, col = divmod(i, COLS)
    x, y = col * (W + GAP), (rows - 1 - row) * 2 * (H + GAP)  # Blender images start at the bottom
    sheet[y + H + GAP : y + 2 * H + GAP, x : x + W] = small
    sheet[y : y + H, x : x + W] = gray
    bpy.data.images.remove(image)
result = bpy.data.images.new("sheet", sheet.shape[1], sheet.shape[0])
result.pixels.foreach_set(sheet.ravel())
result.filepath_raw, result.file_format = os.path.abspath(out), "PNG"
result.save()
print("SAVED", len(names), out)
