# contact sheet: hooks and effect sprites on dark water and on light, 256/64/32 px, tints = ImageColor3 multiply
import sys
from PIL import Image, ImageDraw, ImageChops
D, FX, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
TINTS = ["#E8854A", "#3ED34A", "#2FD6FF"]  # Economy.upgrades.reel.colors 3, 5, 7
def load(p): return Image.open(p).convert("RGBA")
def tint(im, hexc):
    c = Image.new("RGBA", im.size, hexc); c.putalpha(255)
    return ImageChops.multiply(im, c)
hook = load(f"{D}/hook.png")
cells = [("hook", hook), ("hook_alt", load(f"{D}/hook_alt.png")), ("hook_gold", load(f"{D}/hook_gold.png"))]
cells += [(f"hook x {t}", tint(hook, t)) for t in TINTS]
cells += [(n, load(f"{FX}/{n}.png")) for n in ("hook_glow", "catch_burst", "sparkle")]
combo = Image.new("RGBA", (512, 512), (0, 0, 0, 0))  # how the pieces stack on a catch
combo.alpha_composite(tint(load(f"{FX}/hook_glow.png"), "#FFE27A"))
combo.alpha_composite(load(f"{FX}/catch_burst.png"))
combo.alpha_composite(hook.resize((300, 300), Image.LANCZOS), (106, 106))
sp = load(f"{FX}/sparkle.png").resize((90, 90), Image.LANCZOS)
for xy in ((60, 70), (380, 40), (400, 380)): combo.alpha_composite(sp, xy)
cells.append(("catch (stacked)", combo))
W, ROW = 276, 256 + 64 + 32 + 60
sheet = Image.new("RGBA", (W * len(cells), ROW * 2), "#0E3A78")
d = ImageDraw.Draw(sheet)
for r, (bg, ink) in enumerate((("#0E3A78", "white"), ("#EAF4FF", "black"))):
    d.rectangle([0, r * ROW, sheet.width, (r + 1) * ROW], fill=bg)
    for i, (name, im) in enumerate(cells):
        x, y = i * W + 10, r * ROW + 22
        d.text((x, y - 16), name, fill=ink)
        for s in (256, 64, 32):
            sheet.alpha_composite(im.resize((s, s), Image.LANCZOS), (x, y)); y += s + 6
sheet.save(OUT); print(sheet.size)
