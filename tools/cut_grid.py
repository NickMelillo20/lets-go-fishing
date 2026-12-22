# Cut a ChatGPT grid sheet into one PNG per cell.
# Usage: python tools/cut_grid.py <sheet.png> <icons|bg> <cols> <rows> name1 name2 ...  (left to right, top to bottom; needs Pillow)
#   icons: trims each cell to its art (alpha), pads to a square, 512 px, into assets/icons/
#   bg:    crops each cell, trims a 2% seam on every side, 1024 px wide, into assets/backgrounds/
import os
import sys

from PIL import Image

sheet = Image.open(sys.argv[1]).convert("RGBA")
mode, cols, rows, names = sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sys.argv[5:]
assert len(names) == cols * rows, f"{cols * rows} names"
root = os.path.join(os.path.dirname(__file__), "..", "assets")
out = os.path.join(root, "icons" if mode == "icons" else "backgrounds")
os.makedirs(out, exist_ok=True)
cw, ch = sheet.width / cols, sheet.height / rows
for i, name in enumerate(names):
    x0, y0 = i % cols * cw, i // cols * ch
    if mode == "icons":
        cell = sheet.crop((round(x0), round(y0), round(x0 + cw), round(y0 + ch)))
        box = cell.getchannel("A").point(lambda a: 255 if a > 24 else 0).getbbox()
        assert box, f"{name}: empty cell"
        art = cell.crop(box)
        side = round(max(art.size) / 0.9)  # the icon fills 90% of the square
        sq = Image.new("RGBA", (side, side))
        sq.paste(art, ((side - art.width) // 2, (side - art.height) // 2))
        sq.resize((512, 512), Image.LANCZOS).save(os.path.join(out, f"{name}.png"))
    else:
        m = 0.02  # painted cells can bleed a few px into their neighbors
        cell = sheet.crop((round(x0 + cw * m), round(y0 + ch * m), round(x0 + cw * (1 - m)), round(y0 + ch * (1 - m))))
        cell.convert("RGB").resize((1024, round(1024 * cell.height / cell.width)), Image.LANCZOS).save(
            os.path.join(out, f"{name}.png")
        )
    print(name)
