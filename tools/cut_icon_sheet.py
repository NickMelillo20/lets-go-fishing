# Cut a 4x4 AI icon sheet (transparent PNG) into one 512 px PNG per icon in assets/icons/.
# Usage: python tools/cut_icon_sheet.py <sheet.png> name1 name2 ... name16   (needs Pillow)
import os
import sys

from PIL import Image

sheet = Image.open(sys.argv[1]).convert("RGBA")
names = sys.argv[2:]
assert len(names) == 16, "16 names, left to right, top to bottom"
out = os.path.join(os.path.dirname(__file__), "..", "assets", "icons")
os.makedirs(out, exist_ok=True)
cw, ch = sheet.width / 4, sheet.height / 4
for i, name in enumerate(names):
    cell = sheet.crop((round(i % 4 * cw), round(i // 4 * ch), round((i % 4 + 1) * cw), round((i // 4 + 1) * ch)))
    box = cell.getchannel("A").point(lambda a: 255 if a > 24 else 0).getbbox()
    assert box, f"{name}: empty cell"
    art = cell.crop(box)
    side = round(max(art.size) / 0.9)  # the icon fills 90% of the square
    sq = Image.new("RGBA", (side, side))
    sq.paste(art, ((side - art.width) // 2, (side - art.height) // 2))
    sq.resize((512, 512), Image.LANCZOS).save(os.path.join(out, f"{name}.png"))
    print(name, box)
