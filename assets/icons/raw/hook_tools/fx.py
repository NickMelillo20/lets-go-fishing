# white effect sprites with soft alpha, drawn 4x and scaled down
import sys, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = sys.argv[1]; S = 512; B = S * 4
def save(a, name):  # a: alpha 0..1, BxB or SxS
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8"), "L")
    if im.size[0] != S: im = im.resize((S, S), Image.LANCZOS)
    rgba = Image.merge("RGBA", [Image.new("L", (S, S), 255)] * 3 + [im])
    rgba.save(f"{OUT}/{name}.png"); print(name, rgba.getbbox())
y, x = np.mgrid[0:S, 0:S].astype("float32"); x = (x - S / 2 + .5) / (S / 2); y = (y - S / 2 + .5) / (S / 2)
r = np.hypot(x, y); t = np.arctan2(y, x)
edge = np.clip((1 - r) / 0.25, 0, 1) ** 1.5  # fades to 0 at the border: no hard edge
# hook_glow: soft core + 12 rays, alternating long and short
rays = np.maximum(np.cos(t * 6) ** 2 ** 5, 0.55 * np.cos(t * 6 + math.pi / 2) ** 2 ** 5)
glow = (np.exp(-(r / 0.34) ** 2) * 0.9 + rays * np.exp(-(r / 0.62) ** 2) * 0.75) * edge
save(glow, "hook_glow")
# sparkle: 4-point star, concave sides, small soft halo
star = np.clip(1 - (np.abs(x) ** 0.42 + np.abs(y) ** 0.42) / 0.94 ** 0.42, 0, 1)
star = np.clip(star * 14, 0, 1)
im = Image.fromarray((star * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(1.2))
save(np.maximum(np.asarray(im) / 255, np.exp(-(r / 0.22) ** 2) * 0.35 * edge), "sparkle")
# catch_burst: comic impact ring: jagged star ring with a hollow middle + flying drops
im = Image.new("L", (B, B), 0); d = ImageDraw.Draw(im); c = B / 2
def star_poly(n, r_out, r_in, rot=0.0):
    return [(c + math.cos(rot + i * math.pi / n) * (r_out if i % 2 == 0 else r_in) * c,
             c + math.sin(rot + i * math.pi / n) * (r_out if i % 2 == 0 else r_in) * c) for i in range(2 * n)]
d.polygon(star_poly(14, 0.80, 0.58, -math.pi / 2), fill=255)
d.polygon(star_poly(14, 0.50, 0.36, -math.pi / 2 + math.pi / 14), fill=0)  # hollow, so the fish shows through
for i in range(14):  # a drop beyond every second spike, a dash beyond the others
    a = -math.pi / 2 + i * 2 * math.pi / 14
    ca, sa = math.cos(a), math.sin(a)
    if i % 2 == 0:
        px, py, rr = c + ca * 0.90 * c, c + sa * 0.90 * c, 0.045 * c
        d.ellipse([px - rr, py - rr, px + rr, py + rr], fill=255)
    else:
        d.line([c + ca * 0.85 * c, c + sa * 0.85 * c, c + ca * 0.95 * c, c + sa * 0.95 * c], fill=255, width=int(0.035 * c))
save(np.asarray(im.resize((S, S), Image.LANCZOS)) / 255, "catch_burst")
