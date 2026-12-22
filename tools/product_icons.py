# Icons for the Creator Hub: Roblox shows them in a circle, so the item sits smaller on a colored glow.
#   python tools/product_icons.py
import os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
ITEMS = {  # product: (picture, middle color, edge color)
    "reachPack1": ("robux/reachPack1.png", "#3f8cff", "#10307a"),
    "reachPack2": ("robux/reachPack2.png", "#ffb13d", "#a3440c"),
    "reachPack3": ("robux/reachPack3.png", "#b05cff", "#3d1191"),
    "rainbowLure": ("icons/lures/RainbowLure.png", "#4aa3ff", "#1b3fa8"),
    "voidLure": ("icons/lures/VoidLure.png", "#ff9ad8", "#a02f8c"),
    "glitchLure": ("icons/lures/GlitchLure.png", "#ffe45c", "#d97a14"),
    "christmasEggs1": ("robux/christmasEggs1.png", "#54d98c", "#0f6b46"),
    "christmasEggs3": ("robux/christmasEggs3.png", "#5bb8ff", "#1c4fa8"),
    "christmasEggs10": ("robux/christmasEggs10.png", "#54d98c", "#0f6b46"),
    "christmasEggs50": ("robux/christmasEggs50.png", "#5bb8ff", "#1c4fa8"),
}
for name, (picture, middle, edge) in ITEMS.items():
    path = os.path.join(ROOT, picture)
    if not os.path.exists(path):
        print("missing", picture)
        continue
    glow = Image.radial_gradient("L").resize((512, 512))
    tile = Image.composite(Image.new("RGB", (512, 512), edge), Image.new("RGB", (512, 512), middle), glow.point(lambda v: min(255, int(v * 1.25))))
    rays = Image.new("L", (1024, 1024))
    pen = ImageDraw.Draw(rays)
    for a in range(0, 360, 30):
        pen.pieslice((-400, -400, 1424, 1424), a, a + 15, fill=38)
    tile = Image.composite(Image.new("RGB", (512, 512), "white"), tile, rays.resize((512, 512)))
    icon = Image.open(path).convert("RGBA").resize((384, 384), Image.Resampling.LANCZOS)
    layer = Image.new("RGBA", (512, 512))
    layer.paste(icon, (64, 64))
    halo = layer.getchannel("A").filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.GaussianBlur(2))
    tile.paste(Image.new("RGB", (512, 512), "white"), (0, 0), halo)
    tile.paste(layer, (0, 0), layer)
    tile.save(os.path.join(ROOT, "robux", "product", name + ".png"))
made = [n for n in ITEMS if os.path.exists(os.path.join(ROOT, "robux", "product", n + ".png"))]
sheet = Image.new("RGB", (5 * 200, 2 * 200), "#111216")
disc = Image.new("L", (180, 180))
ImageDraw.Draw(disc).ellipse((0, 0, 179, 179), fill=255)
for i, n in enumerate(made):
    sheet.paste(Image.open(os.path.join(ROOT, "robux", "product", n + ".png")).resize((180, 180)), (i % 5 * 200 + 10, i // 5 * 200 + 10), disc)
sheet.save(os.path.join(ROOT, "..", "out/icons/products.png"))
