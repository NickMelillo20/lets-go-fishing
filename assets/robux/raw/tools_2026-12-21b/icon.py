# ChatGPT raw (transparent PNG) -> 512 px shop icon: drop stray specks outside the medallion, trim, pad square, scale.
# Usage: python icon.py <raw.png> <out.png> [fill=0.98]
import sys
from PIL import Image, ImageDraw, ImageFilter
raw, out = sys.argv[1], sys.argv[2]
fill = float(sys.argv[3]) if len(sys.argv) > 3 else 0.98
im = Image.open(raw).convert("RGBA")
a = im.getchannel("A")
solid = a.point(lambda v: 255 if v > 40 else 0)
ImageDraw.floodfill(solid, (im.width // 2, im.height // 2), 128)  # the medallion is one connected blob
main = solid.point(lambda v: 255 if v == 128 else 0).filter(ImageFilter.MaxFilter(5))  # keep 2 px of soft edge
assert main.getpixel((im.width // 2, im.height // 2)) == 255, "centre is not opaque"
im.putalpha(Image.composite(a, Image.new("L", im.size, 0), main))
box = im.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
art = im.crop(box)
side = round(max(art.size) / fill)
sq = Image.new("RGBA", (side, side))
sq.paste(art, ((side - art.width) // 2, (side - art.height) // 2))
sq = sq.resize((512, 512), Image.LANCZOS)
sq.putalpha(sq.getchannel("A").point(lambda v: 255 if v >= 245 else v))  # ChatGPT leaves the inside at 250-254
sq.save(out)
b = sq.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
assert sq.size == (512, 512) and sq.mode == "RGBA" and sq.getpixel((0, 0))[3] == 0
print(out, sq.size, sq.mode, "art bbox", b, "fill", round(max(b[2] - b[0], b[3] - b[1]) / 512, 3))
