# Contact sheet on the shop's dark tile colour: 256 px row, 64 px row, 64 px grey row.
from PIL import Image, ImageDraw, ImageOps
R = "C:/Users/nicho/Projects/splice-zoo/assets/robux/"
groups = [["bundle1", "bundle3", "bundle6"], ["luck1", "luckyBoost"]]
BG = (15, 23, 54)  # ShopPanel NAVY #0F1736
pad, gap = 24, 72
names = [n for g in groups for n in g]
W = pad * 2 + 256 * len(names) + pad * (len(names) - 1) + gap
sheet = Image.new("RGB", (W, pad + 256 + 20 + 30 + 64 + 30 + 64 + pad), BG)
d = ImageDraw.Draw(sheet)
x = pad
for gi, g in enumerate(groups):
    for n in g:
        im = Image.open(R + n + ".png").convert("RGBA")
        big = im.resize((256, 256), Image.LANCZOS)
        small = im.resize((64, 64), Image.LANCZOS)
        sheet.paste(big, (x, pad), big)
        d.text((x + 128, pad + 256 + 6), n, fill=(230, 235, 255), anchor="ma")
        sx = x + 96
        sheet.paste(small, (sx, pad + 306), small)
        grey = Image.merge("RGBA", (*[ImageOps.grayscale(small.convert("RGB"))] * 3, small.getchannel("A")))
        sheet.paste(grey, (sx, pad + 400), grey)
        x += 256 + pad
    x += gap - pad
d.text((pad, pad + 290), "64 px", fill=(150, 160, 200))
d.text((pad, pad + 384), "64 px grey", fill=(150, 160, 200))
sheet.save(R + "check/new_icons_2026-12-21b.png")
print(sheet.size)
