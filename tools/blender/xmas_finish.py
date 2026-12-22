"""Paints the skies, faces and effects for xmas_thumbs.py and joins its layers. See that file for the steps.

python tools/blender/xmas_finish.py art            faces and shirt pattern (before the first render)
python tools/blender/xmas_finish.py egg [...]      out/xmas_thumbs/<name>.png
"""

import json, math, os, random, sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "out", "xmas_thumbs")
FONT = os.path.join(ROOT, "tools", "blender", "fonts", "LuckiestGuy-Regular.ttf")
INK = (12, 12, 24)


def hexc(c):
    return tuple(int(c[i : i + 2], 16) for i in (1, 3, 5))


# --- painted faces, like a Roblox face decal ---------------------------------------------------------------------
def face(kind):
    S = 4
    im = Image.new("RGBA", (512 * S, 512 * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    p = lambda *v: [x * S for x in v]
    ink = (18, 14, 18, 255)

    def eye(cx, cy, rx, ry):
        d.ellipse(p(cx - rx, cy - ry, cx + rx, cy + ry), fill=ink)
        d.ellipse(p(cx - rx * 0.62, cy - ry * 0.72, cx + rx * 0.12, cy - ry * 0.1), fill=(255, 255, 255, 255))

    def stroke(pts, w=15):
        d.line(p(*[c for q in pts for c in q]), fill=ink, width=int(w * S), joint="curve")
        for x, y in (pts[0], pts[-1]):
            d.ellipse(p(x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=ink)

    def mouth(outer, teeth, tongue):
        """Outline polygon with rounded corners, then flat teeth and tongue clipped to it."""
        m = Image.new("L", im.size, 0)
        ImageDraw.Draw(m).polygon(p(*[c for q in outer for c in q]), fill=255)
        m = m.filter(ImageFilter.GaussianBlur(9 * S)).point(lambda v: 255 if v > 127 else 0).filter(ImageFilter.GaussianBlur(S))
        fat = m.filter(ImageFilter.GaussianBlur(6 * S)).point(lambda v: min(255, max(0, (v - 12) * 12)))
        im.paste(Image.new("RGBA", im.size, ink), (0, 0), fat)
        inside = Image.new("RGBA", im.size, (120, 16, 32, 255))
        di = ImageDraw.Draw(inside)
        di.ellipse(p(*tongue), fill=(255, 104, 122, 255))
        di.rectangle(p(*teeth), fill=(255, 255, 255, 255))
        im.paste(inside, (0, 0), m)

    if kind == "scream":
        eye(168, 216, 32, 48)
        eye(344, 216, 32, 48)
        stroke([(112, 152), (150, 128), (200, 126)])
        stroke([(400, 152), (362, 128), (312, 126)])
        mouth([(184, 304), (328, 304), (360, 436), (328, 466), (184, 466), (152, 436)], (100, 270, 420, 334), (184, 412, 328, 520))
    elif kind == "strain":
        eye(172, 226, 30, 40)
        eye(340, 226, 30, 40)
        stroke([(106, 140), (212, 176)], 19)
        stroke([(406, 140), (300, 176)], 19)
        mouth([(136, 312), (376, 312), (388, 366), (352, 424), (160, 424), (124, 366)], (0, 280, 512, 460), (0, 0, 1, 1))
        for x in (176, 216, 256, 296, 336):
            d.line(p(x, 314, x, 420), fill=ink, width=5 * S)
        d.line(p(126, 366, 386, 366), fill=ink, width=5 * S)
    else:  # joy
        eye(168, 216, 32, 48)
        eye(344, 216, 32, 48)
        stroke([(112, 148), (164, 126), (214, 140)])
        stroke([(400, 148), (348, 126), (298, 140)])
        mouth([(116, 298), (396, 298), (380, 372), (326, 446), (186, 446), (132, 372)], (80, 262, 432, 342), (184, 390, 328, 510))
    im.resize((1024, 1024), Image.LANCZOS).save(os.path.join(OUT, f"face_{kind}.png"))


def vest():
    """The vest as a flat shirt print: an open collar, a zip line, two straps with buckles."""
    im = Image.new("RGBA", (1024, 1024), hexc("#FF6A13") + (255,))
    d = ImageDraw.Draw(im)
    d.polygon([(330, 0), (694, 0), (548, 420), (548, 1024), (476, 1024), (476, 420)], fill=hexc("#2C6BE0"))
    for q in ([(330, 0), (476, 420), (476, 1024)], [(694, 0), (548, 420), (548, 1024)]):
        d.line(q, fill=hexc("#D94E06"), width=30, joint="curve")
    for y in (470, 730):
        d.rectangle((0, y, 1024, y + 78), fill=hexc("#23242C"))
        d.rectangle((426, y - 22, 598, y + 100), fill=hexc("#23242C"))
        d.rectangle((456, y + 6, 568, y + 72), fill=hexc("#AEB6C8"))
    im.save(os.path.join(OUT, "vest.png"))


# --- light and air -----------------------------------------------------------------------------------------------
def gradient(size, stops):
    w, h = size
    y = np.linspace(0, 1, h)
    a = np.stack([np.interp(y, [s[0] for s in stops], [hexc(s[1])[k] for s in stops]) for k in range(3)], -1)
    return np.repeat(a[:, None, :], w, 1) / 255


def grid(size, c):
    w, h = size
    x, y = np.meshgrid((np.arange(w) - c[0] * w) / h, (np.arange(h) - c[1] * h) / h)
    return x, y


def screen(a, b):
    return 1 - (1 - a) * (1 - np.clip(b, 0, 1))


def glow(size, c, r, color, power=1.0, fall=2.0):
    x, y = grid(size, c)
    return np.clip(np.exp(-((np.hypot(x, y) / r) ** fall)) * power, 0, 1)[..., None] * (np.array(hexc(color)) / 255)


def rays(size, c, n, color, power, seed, reach=1.4):
    x, y = grid(size, c)
    a, d = np.arctan2(y, x), np.hypot(x, y)
    rnd = random.Random(seed)
    v = np.zeros_like(a)
    for _ in range(n):
        at, w = rnd.uniform(-math.pi, math.pi), rnd.uniform(0.035, 0.12)
        dd = np.abs((a - at + math.pi) % (2 * math.pi) - math.pi)
        v = np.maximum(v, np.clip((1 - dd / w) * 2.2, 0, 1) * rnd.uniform(0.45, 1))
    return (v * np.clip(1 - d / reach, 0, 1) * power)[..., None] * (np.array(hexc(color)) / 255)


def dilate(m, px):
    """Grow a mask by px, round corners, soft edge."""
    b = m.filter(ImageFilter.GaussianBlur(px * 0.72))
    return ImageChops.lighter(m, b.point(lambda v: int(min(255, max(0, (v - 20) * 9)))))


class Picture:
    def __init__(self, name, size, sky):
        self.name, self.size = name, size
        self.info = json.load(open(os.path.join(OUT, "layers", f"{name}.json")))
        self.pt = self.info["points"]
        self.a = gradient(size, sky)
        self.k = size[1] / 1080

    def layer(self, g):
        return Image.open(os.path.join(OUT, "layers", f"{self.name}_{g}.png")).convert("RGBA").resize(self.size, Image.LANCZOS)

    def add(self, light):
        self.a = screen(self.a, light)

    def burst(self, c, r, color="#FFBE0A", core="#FFF09A", power=1.0):
        """Warm light behind the hero. Painted over, not added: added gold on blue turns gray."""
        self.over(np.array(hexc("#A6ECFF")) / 255, glow(self.size, c, r * 1.2, "#FFFFFF", 0.75 * power**3, 2.4)[..., :1])
        self.over(np.array(hexc(color)) / 255, glow(self.size, c, r * 0.82, "#FFFFFF", power, 4)[..., :1])
        self.over(np.array(hexc(core)) / 255, glow(self.size, c, r * 0.5, "#FFFFFF", power, 2.2)[..., :1])

    def over(self, rgb, mask):
        m = (np.asarray(mask, float) / 255)[..., None] if isinstance(mask, Image.Image) else mask
        self.a = self.a * (1 - m) + rgb * m

    def put(self, g, ink=0, line=INK, edge=0, halo=None, sat=1.12, blur=0, haze=None, contrast=1.05, gain=1.0, floor=1.0):
        """One layer: colored halo behind, white edge, black ink outline, then the picture."""
        im = self.layer(g) if isinstance(g, str) else g
        if floor < 1:  # ink lines are drawn through the water: cut them at the waterline
            im.paste((0, 0, 0, 0), (0, int(self.size[1] * floor), *self.size))
        alpha = im.getchannel("A")
        k = self.k
        if halo:
            color, r, power = halo
            h = np.asarray(dilate(alpha, 10 * k).filter(ImageFilter.GaussianBlur(r * k)), float) / 255
            self.add(np.clip(h * power, 0, 1)[..., None] * (np.array(hexc(color)) / 255))
        if edge:
            self.over(np.ones(3), dilate(alpha, (ink + edge) * k))
        if ink:
            self.over(np.array(line) / 255, dilate(alpha, ink * k))
        if blur:
            im = im.filter(ImageFilter.GaussianBlur(blur * k))
            alpha = im.getchannel("A")
        rgb = np.asarray(im.convert("RGB"), float) / 255
        gray = rgb @ np.array([0.3, 0.59, 0.11])
        rgb = np.clip(gray[..., None] + (rgb - gray[..., None]) * sat, 0, 1)
        rgb = np.clip((rgb - 0.5) * contrast + 0.5, 0, 1)
        rgb = 1 - (1 - rgb) ** gain  # lifts the middle, keeps white and black
        if haze:
            c, f = haze
            rgb = rgb * (1 - f) + np.array(hexc(c)) / 255 * f
        self.over(rgb, alpha)

    def snow(self, n, r, seed, blur=0.0, keep=(), alpha=1.0, stretch=0.0):
        """Flakes; none lands on a point in keep = (x, y, radius) in picture units."""
        rnd = random.Random(seed)
        m = Image.new("L", self.size, 0)
        d = ImageDraw.Draw(m)
        w, h = self.size
        for _ in range(n):
            x, y, q = rnd.random(), rnd.random(), rnd.uniform(*r) * self.k
            if any(math.hypot((x - a) * w / h, y - b) < c for a, b, c in keep):
                continue
            X, Y = x * w, y * h
            if stretch:
                d.line((X, Y, X + stretch * q, Y - stretch * q * 1.6), fill=230, width=max(1, int(q * 1.4)))
            d.ellipse((X - q, Y - q, X + q, Y + q), fill=255)
        if blur:
            m = m.filter(ImageFilter.GaussianBlur(blur * self.k))
        self.over(np.ones(3), np.asarray(m, float)[..., None] / 255 * alpha)

    def sparkle(self, spots, color="#FFFFFF"):
        w, h = self.size
        for x, y, r in spots:
            X, Y, r = x * w, y * h, r * self.k
            m = Image.new("L", (w, h), 0)
            pts = []
            for i in range(8):
                q = r if i % 2 == 0 else r * 0.16
                pts.append((X + math.cos(i * math.pi / 4) * q, Y + math.sin(i * math.pi / 4) * q))
            ImageDraw.Draw(m).polygon(pts, fill=255)
            self.add(glow(self.size, (x, y), r * 0.8 / h, "#FFE9A0", 0.7))
            self.over(np.array(hexc(color)) / 255, m.filter(ImageFilter.GaussianBlur(1)))

    def string_lights(self, ropes, size=15, blur=0.0, bright=1.0):
        """Christmas lights on sagging wires. ropes: (x0, y0, x1, y1, sag, bulbs)."""
        S, (w, h) = 2, self.size
        colors = ("#FF3344", "#FFD23F", "#2EE66B", "#38B6FF", "#FF6FD0")
        im = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        spots = []
        for x0, y0, x1, y1, sag, n in ropes:
            f = lambda t: ((x0 + (x1 - x0) * t) * w * S, (y0 + (y1 - y0) * t + sag * 4 * t * (1 - t)) * h * S)
            d.line([f(i / 60) for i in range(61)], fill=INK + (255,), width=int(6 * self.k * S))
            d.line([f(i / 60) for i in range(61)], fill=(22, 92, 60, 255), width=int(3 * self.k * S))
            for i in range(n):
                X, Y = f((i + 0.5) / n)
                spots.append((X, Y, colors[len(spots) % 5]))
        q = size * self.k * S
        for X, Y, c in spots:
            col = hexc(c)
            d.rectangle((X - q * 0.42, Y - q * 0.2, X + q * 0.42, Y + q * 0.5), fill=(30, 60, 44, 255), outline=INK + (255,), width=int(2 * self.k * S))
            d.ellipse((X - q * 0.86, Y + q * 0.3, X + q * 0.86, Y + q * 2.5), fill=INK + (255,))
            d.ellipse((X - q * 0.68, Y + q * 0.48, X + q * 0.68, Y + q * 2.32), fill=col + (255,))
            d.ellipse((X - q * 0.4, Y + q * 0.7, X + q * 0.05, Y + q * 1.45), fill=tuple(int(v + (255 - v) * 0.75) for v in col) + (255,))
        im = im.resize(self.size, Image.LANCZOS)
        if blur:
            im = im.filter(ImageFilter.GaussianBlur(blur))
        halo = Image.new("RGB", self.size)
        dh = ImageDraw.Draw(halo)
        for X, Y, c in spots:
            dh.ellipse((X / S - q * 0.8, Y / S - q * 0.1, X / S + q * 0.8, Y / S + q * 1.5), fill=hexc(c))
        self.add(np.asarray(halo.filter(ImageFilter.GaussianBlur(20 * self.k)), float) / 255 * 1.3 * bright)
        self.over(np.asarray(im.convert("RGB"), float) / 255, im.getchannel("A"))

    def words(self, text, at, size, top="#FFF83A", low="#FFB400", tilt=4, snow=True, align="mm"):
        """Fat letters: dark drop, black edge, two-tone fill, a shine and a little snow on top."""
        S, (w, h) = 2, self.size
        q = int(size * self.k * S)
        font = ImageFont.truetype(FONT, q)
        X, Y = at[0] * w * S, at[1] * h * S
        def ink(width, dy=0):
            m = Image.new("L", (w * S, h * S), 0)
            ImageDraw.Draw(m).text((X, Y + dy), text, font=font, fill=255, stroke_width=int(width), anchor=align)
            return m
        fill, edge = ink(0), ink(q * 0.1)
        for i in range(1, 8):
            edge = ImageChops.lighter(edge, ImageChops.offset(ink(q * 0.1), 0, int(q * 0.012 * i)))
        box = fill.getbbox()
        a = np.zeros((h * S, w * S, 3))
        t = np.clip((np.arange(h * S) - box[1]) / (box[3] - box[1]), 0, 1)[:, None, None]
        a[:] = np.array(hexc(top)) * (1 - t) + np.array(hexc(low)) * t
        shine = np.asarray(ImageChops.subtract(fill, ImageChops.offset(fill, 0, int(q * 0.045))), float)[..., None] / 255
        a = a * (1 - shine * 0.85) + 255 * shine * 0.85
        dark = np.asarray(ImageChops.subtract(fill, ImageChops.offset(fill, 0, -int(q * 0.045))), float)[..., None] / 255
        a = a * (1 - dark * 0.28)
        im = Image.fromarray(a.astype("uint8")).convert("RGBA")
        im.putalpha(fill)
        base = Image.new("RGBA", im.size, INK + (255,))
        base.putalpha(edge)
        base.alpha_composite(im)
        if snow:  # caps where the letters have a flat top
            cap = ImageChops.subtract(fill, ImageChops.offset(fill, 0, int(q * 0.1)))
            wave = Image.new("L", im.size, 0)
            dw = ImageDraw.Draw(wave)
            rnd = random.Random(3)
            x = box[0]
            while x < box[2]:
                r = rnd.uniform(0.07, 0.12) * q
                dw.ellipse((x - r, box[1] - r * 1.3, x + r, box[1] + r * 1.15), fill=255)
                x += r * 1.1
            m = ImageChops.multiply(wave, dilate(fill, q * 0.03))
            rim = Image.new("RGBA", im.size, (150, 205, 245, 255))
            rim.putalpha(ImageChops.multiply(ImageChops.offset(m, 0, int(q * 0.02)), fill))
            base.alpha_composite(rim)
            top_ = Image.new("RGBA", im.size, (255, 255, 255, 255))
            top_.putalpha(m)
            base.alpha_composite(top_)
        base = base.rotate(tilt, Image.BICUBIC, center=(X, Y)).resize(self.size, Image.LANCZOS)
        shade = np.asarray(ImageChops.offset(base.getchannel("A"), 0, int(8 * self.k)).filter(ImageFilter.GaussianBlur(9 * self.k)), float)[..., None] / 255
        self.a *= 1 - 0.45 * shade
        self.over(np.asarray(base.convert("RGB"), float) / 255, base.getchannel("A"))

    def save(self, vignette=0.22):
        x, y = grid(self.size, (0.5, 0.5))
        self.a *= (1 - vignette * np.clip(np.hypot(x * 0.62, y) * 1.5 - 0.35, 0, 1) ** 1.5)[..., None]
        # last grade: richer color and deeper darks, so it holds up next to the painted favorites
        g = (self.a @ np.array([0.3, 0.59, 0.11]))[..., None]
        self.a = np.clip(g + (self.a - g) * 1.28, 0, 1)
        self.a = self.a * 0.6 + (self.a**2 * (3 - 2 * self.a)) * 0.4
        im = Image.fromarray((np.clip(self.a, 0, 1) * 255).astype("uint8"))
        bloom = im.point(lambda v: max(0, v - 205) * 5).filter(ImageFilter.GaussianBlur(14 * self.k))
        im = ImageChops.screen(im, bloom.point(lambda v: int(v * 0.16)))
        path = os.path.join(OUT, self.name + ".png")
        im.filter(ImageFilter.UnsharpMask(2, 45, 2)).save(path)
        return path


FULL = (1920, 1080)


SEA_INK = (8, 66, 140)
SKY = ((0, "#0B2FA8"), (0.35, "#1668E8"), (0.62, "#2FA9FA"), (1, "#8FDCFF"))
DAY = ((0, "#0657E6"), (0.35, "#118DFA"), (0.62, "#38BDFF"), (1, "#A5ECFF"))
TOP_LIGHTS = ((-0.02, 0.0, 0.34, 0.0, 0.05, 7), (0.34, 0.0, 0.68, 0.0, 0.05, 7), (0.68, 0.0, 1.02, 0.0, 0.05, 7))


def egg():
    p = Picture("egg", FULL, DAY)
    c = p.pt["egg"]
    c = (c[0], c[1] - 0.12)
    p.add(rays(FULL, c, 26, "#FFE79A", 0.6, 4, 1.7))
    p.snow(150, (2, 4), 1, alpha=0.8)
    p.burst(c, 0.6)
    p.put("bg", haze=("#3FA4F0", 0.05), blur=1.2, sat=1.3)
    p.add(glow(FULL, p.pt["star"], 0.09, "#FFE27A", 0.9))
    p.burst(c, 0.42, power=0.75)
    p.add(rays(FULL, c, 20, "#FFE9A8", 0.5, 9, 1.3))
    p.put("floor", sat=1.1)
    p.string_lights(TOP_LIGHTS)
    p.put("shards", ink=5, halo=("#FFB52E", 14, 0.5))
    p.put("hero", ink=8, edge=5, halo=("#FFD23F", 34, 0.8))
    h = p.pt["head"]
    p.put("man", gain=1.22, ink=8, edge=5, halo=("#BFEFFF", 22, 0.5))
    p.sparkle(((0.45, 0.42, 46), (0.95, 0.62, 40), (0.52, 0.72, 28), (0.4, 0.6, 24)))
    keep = ((h[0], h[1], 0.2), (*p.pt["dragon"], 0.25))
    p.snow(36, (4, 8), 7, blur=1, keep=keep)
    p.snow(7, (16, 26), 5, blur=7, keep=keep, alpha=0.75)
    p.words("CHRISTMAS EGG!", (0.255, 0.165), 113, tilt=3)
    return p.save()


def lake():
    p = Picture("lake", FULL, DAY)
    c = p.pt["clown"]
    p.add(rays(FULL, c, 24, "#FFF2B8", 0.45, 14, 1.6))
    p.snow(150, (2, 4), 2, alpha=0.8)
    p.burst(c, 0.6)
    p.put("bg", haze=("#3FA4F0", 0.05), blur=1.0, sat=1.3)
    p.add(glow(FULL, p.pt["tree"], 0.24, "#FFC04A", 0.4))
    p.add(glow(FULL, p.pt["star"], 0.1, "#FFF0A0", 1.0))
    p.put("sea", sat=1.15)
    p.burst(c, 0.42, power=0.75)
    p.add(rays(FULL, c, 20, "#FFE9A8", 0.5, 9, 1.3))
    p.string_lights(TOP_LIGHTS)
    p.put("back", ink=4, line=SEA_INK)
    p.put("hero", floor=0.925, ink=8, edge=5, halo=("#FFE27A", 34, 0.8))
    p.put("splash", ink=4, line=SEA_INK)
    p.put("floor", ink=6)
    p.put("line", ink=2)
    p.put("man", gain=1.22, ink=8, edge=5, halo=("#BFEFFF", 22, 0.5))
    h = p.pt["head"]
    p.sparkle(((0.5, 0.3, 40), (0.95, 0.4, 44), (0.47, 0.62, 24)))
    keep = ((h[0], h[1], 0.2), (*c, 0.3))
    p.snow(40, (4, 8), 3, blur=1, keep=keep)
    p.snow(7, (16, 26), 6, blur=7, keep=keep, alpha=0.75)
    p.words("ENDS DEC 26!", (0.255, 0.135), 128, tilt=3)
    return p.save()


def tank():
    p = Picture("tank", FULL, SKY)
    p.snow(150, (2, 4), 2, alpha=0.8)
    p.put("bg", blur=1.6, sat=1.25)
    p.add(glow(FULL, p.pt["tree"], 0.24, "#FFC04A", 0.4))
    p.add(glow(FULL, p.pt["star"], 0.1, "#FFF0A0", 1.0))
    # water: light from above, darker at the foot, only inside the tank
    before = p.a.copy()
    p.put("back", sat=1.2)
    box = np.asarray(p.layer("back").getchannel("A"), float)[..., None] / 255
    water = gradient(FULL, ((0.15, "#C9FBFF"), (0.4, "#2CC8F7"), (0.9, "#0B4FC4")))
    p.a = p.a * 0.35 + water * 0.65
    p.add(rays(FULL, (0.62, 0.02), 26, "#E8FFFF", 0.4, 3, 1.1))
    fish = p.layer("fish")
    halo = np.asarray(fish.convert("RGB"), float) / 255 * np.asarray(fish.getchannel("A"), float)[..., None] / 255
    g = Image.fromarray((halo * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(26))
    p.add(np.asarray(g, float) / 255 * 1.3)
    p.a = before * (1 - box) + p.a * box
    p.put("fish", ink=5, edge=5, halo=("#FFF6B8", 16, 0.75), sat=1.2)
    rnd = random.Random(8)
    p.sparkle([(rnd.uniform(0.36, 0.95), rnd.uniform(0.28, 0.75), rnd.uniform(12, 30)) for _ in range(12)])
    p.put("frame", ink=7, halo=("#FFD23F", 22, 0.5))
    p.put("cap", ink=5)
    ground = np.asarray(p.layer("floor").getchannel("A"), float)[..., None] / 255
    p.put("floor")
    y = np.linspace(0, 1, FULL[1])[:, None, None]
    p.a *= 1 - ground * np.clip((y - 0.78) / 0.22, 0, 1) * np.array([0.42, 0.2, 0.03])  # snow turns blue toward the viewer
    p.string_lights(TOP_LIGHTS)
    p.put("man", gain=1.22, ink=8, edge=5, halo=("#BFEFFF", 22, 0.5))
    h = p.pt["head"]
    keep = ((h[0], h[1], 0.2),)
    p.snow(30, (4, 8), 3, blur=1, keep=keep)
    p.snow(5, (16, 26), 6, blur=7, keep=(*keep, (0.65, 0.5, 0.6)), alpha=0.75)
    p.words("32 CHRISTMAS FISH", (0.52, 0.11), 130, tilt=1.5)
    return p.save()


SQUARE = (1024, 1024)


def icon_dragon():
    p = Picture("icon_dragon", SQUARE, DAY)
    c = (0.6, 0.45)
    p.burst(c, 0.62)
    p.add(rays(SQUARE, c, 22, "#FFF0B8", 0.6, 9, 1.2))
    p.string_lights(((-0.05, 0.0, 0.5, 0.0, 0.06, 5), (0.5, 0.0, 1.05, 0.0, 0.06, 5)), size=24)
    p.put("hero", ink=11, edge=7, halo=("#FFE27A", 34, 0.8))
    p.put("man", gain=1.22, ink=11, edge=7, halo=("#BFEFFF", 22, 0.5))
    p.snow(26, (5, 9), 7, blur=1, keep=((*p.pt["head"], 0.3), (*p.pt["dragon"], 0.3)))
    return p.save(0.15)


def icon_clown():
    p = Picture("icon_clown", SQUARE, DAY)
    c = (0.58, 0.42)
    p.put("sea", sat=1.15)
    p.burst(c, 0.6)
    p.add(rays(SQUARE, c, 22, "#FFF0B8", 0.6, 9, 1.2))
    p.string_lights(((-0.05, 0.0, 0.5, 0.0, 0.06, 5), (0.5, 0.0, 1.05, 0.0, 0.06, 5)), size=24)
    p.put("hero", ink=11, edge=7, halo=("#FFE27A", 34, 0.8))
    p.put("splash", ink=5, line=SEA_INK)
    p.put("man", gain=1.22, ink=11, edge=7, halo=("#BFEFFF", 22, 0.5))
    p.snow(26, (5, 9), 7, blur=1, keep=((*p.pt["head"], 0.3), (*p.pt["clown"], 0.3)))
    return p.save(0.15)


def man():
    """Before (out/xmas_thumbs/before) and after of the man on a plain sky."""
    s = Image.new("RGB", (1920, 1500), hexc("#2E9BF5"))
    for y, folder in ((40, "before"), (760, "layers")):
        for i, n in enumerate(("egg", "lake", "tank")):
            im = Image.open(os.path.join(OUT, folder, f"{n}_man.png")).convert("RGBA")
            q = Picture("egg", im.size, ((0, "#2E9BF5"), (1, "#2E9BF5")))
            q.put(im, gain=1.22, ink=8, edge=5)
            box = im.getbbox()
            cut = Image.fromarray((np.clip(q.a, 0, 1) * 255).astype("uint8")).crop((max(0, box[0] - 14), max(0, box[1] - 14), min(im.width, box[2] + 14), min(im.height, box[3] + 14)))
            cut.thumbnail((620, 680), Image.LANCZOS)
            s.paste(cut, (20 + 640 * i + (620 - cut.width) // 2, y))
    path = os.path.join(OUT, "man.png")
    s.save(path)
    return path


def sheet():
    """Copies the finals to assets/thumbnails/2026-12-22-christmas and draws the overview with small sizes."""
    ends = {"egg": "xmas_01_christmas_egg", "lake": "xmas_02_santa_clownfish", "tank": "xmas_03_32_fish",
            "icon_dragon": "xmas_icon_01_holly_dragon", "icon_clown": "xmas_icon_02_santa_clownfish"}
    s = Image.new("RGB", (1960, 1400), (34, 38, 52))
    x = y = 20
    for name, file in ends.items():
        im = Image.open(os.path.join(OUT, name + ".png")).convert("RGB")
        icon = name.startswith("icon")
        if icon:
            im = im.resize((512, 512), Image.LANCZOS)
        im.save(os.path.join(ROOT, "assets", "thumbnails", "2026-12-22-christmas", file + ".png"), optimize=True)
        if name == "tank":
            x, y = 20, 540
        if name == "icon_dragon":
            x, y = 980, 540
        s.paste(im.resize((460, 460) if icon else (920, 518), Image.LANCZOS), (x, y))
        x += 480 if icon else 960
    x = 20
    for name in ends:
        im = Image.open(os.path.join(OUT, name + ".png")).convert("RGB")
        for v in (im, im.convert("L").convert("RGB")):
            if name.startswith("icon"):
                s.paste(v.resize((64, 64), Image.LANCZOS), (x, 1090))
                s.paste(v.resize((150, 150), Image.LANCZOS), (x, 1170))
                x += 165
            else:
                s.paste(v.resize((160, 90), Image.LANCZOS), (x, 1090))
                s.paste(v.resize((200, 112), Image.LANCZOS), (x, 1200))
                x += 210
    s.save(os.path.join(OUT, "sheet.png"))
    return os.path.join(OUT, "sheet.png")


if __name__ == "__main__":
    for name in sys.argv[1:]:
        if name == "art":
            for k in ("scream", "strain", "joy"):
                face(k)
            vest()
        else:
            print(globals()[name]())
