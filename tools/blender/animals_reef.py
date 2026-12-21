"""Sculpt functions: fish, tang, puffer, seahorse, lionfish, shark, ray.
Each takes the Kit, the species look and its tweaks."""
import math

import numpy as np

from mesh_kit import UP, V3, mix, rgb, shade, smooth, unit

WHITE, DARK = V3(1, 1, 1), V3(0.06, 0.05, 0.08)
TOOTH = V3(1, 1, 0.94)
X = (1, 0, 0)

# Per-species tweaks on top of Config/Species `look`
TWEAK = {
    "Clownfish": dict(h=1.25, tail="round", iris="#FF9A2A"),
    "Garibaldi": dict(h=1.35, tail="heart", iris="#FFD23F"),
    "KelpBass": dict(h=1.15, big_lips=True, spiny=True),
    "Parrotfish": dict(h=1.3, beak="#FFF3D6", scale_col="#FF8FC8", iris="#FFD23F"),
    "Barracuda": dict(h=0.8, w=0.66, l=3.0, jaw=True, iris="#FFD23F", bars=True),
    "Grouper": dict(h=1.5, w=1.25, big_lips=True, spiny=True, iris="#FFB03A"),
    "Lanternfish": dict(h=1.1, eye=1.35, iris="#7CF3FF"),
    "Viperfish": dict(h=0.8, w=0.6, l=3.0, jaw=True, fangs=True, iris="#7CF3FF"),
    "Barreleye": dict(h=1.2, dome=True, iris="#7CFF9A"),
    "Bonefish": dict(h=0.95, l=2.5, bones=True, iris="#5CFFE0"),
    "Hatchetfish": dict(deep=1.15, dots=True, iris="#7CF3FF"),
    "YellowTang": dict(iris="#3A2A10"),
    "BlueTang": dict(slash=True, iris="#FFD23F"),
}


def skin(body, belly, back=None, split=-0.25, stripes=None, tail=None):
    """Gradient: light belly, saturated sides, darker back; optional crisp bands along u."""
    back = shade(body, 0.62, 1.1) if back is None else back
    hi = shade(body, 1.12, 0.92)

    def fn(u, s, p):
        c = mix(belly, hi, smooth(split - 0.28, split + 0.22, s))
        c = mix(c, body, smooth(0.05, 0.5, s))
        c = mix(c, back, smooth(0.45, 1.0, s))
        if tail is not None:
            c = mix(c, tail, smooth(0.78, 1, u))
        for lo, hi_, col, edge in stripes or ():
            if lo <= u <= hi_:
                return col * (0.86 + 0.14 * (s + 1) / 2)
            if edge is not None and lo - 0.035 <= u <= hi_ + 0.035:
                return edge
        return c

    return fn


def pair(f):
    for sx in (-1, 1):
        f(sx)


def limb(k, f, name="Fin"):
    """Like pair, but the pieces get bones of their own: <name>L and <name>R."""
    for sx in (-1, 1):
        k.tag = name + ("L" if sx < 0 else "R")
        f(sx)
    k.tag = None


def mirror(path, sg):
    """(u, angle) path on the right side, or its mirror on the left."""
    return [(u, 180 - q if sg else q) for u, q in path]


def smile(k, s, u=0.06, w=62, r=0.022, back=0.05):
    k.line("Body", s, [(u + back * x * x, -90 + w * x) for x in (-1, -0.66, -0.33, 0, 0.33, 0.66, 1)], r, DARK, rings=18)


def gill(k, s, u, col, r=0.022, a=38):
    for sg in (0, 1):
        k.line("Body", s, mirror([(u - 0.03 * x * x, x * a) for x in (-1, -0.5, 0, 0.5, 1)], sg), r, col)


def side_pt(s, u, sx, q=0):
    """Surface point at angle q on the right (sx 1) or mirrored on the left."""
    return s.at(u, 180 - q if sx < 0 else q)[0]


def fish(k, L, t):
    h, w, l = t.get("h", 1.2), t.get("w", 0.9), t.get("l", 2.2)
    if L.get("fat"):
        w *= 1.1
    b, a, f = L["b"], L["a"], L["f"]
    z, jaw, clown = -l / 2, t.get("jaw"), L["id"] == "Clownfish"
    if jaw:
        hh = [0.08, 0.2, 0.36, 0.45, 0.46, 0.38, 0.2, 0.12]
        ww = [0.1, 0.28, 0.42, 0.48, 0.46, 0.36, 0.16, 0.06]
    else:
        hh = [0.1, 0.34, 0.47, 0.5, 0.42, 0.27, 0.13, 0.1]
        ww = [0.1, 0.36, 0.48, 0.5, 0.42, 0.26, 0.1, 0.05]
    cy = 1.3
    keys = [[0, cy + (0.03 * h if i == 0 else 0), z + l * i / 7, w * ww[i], h * hh[i]] for i in range(8)]
    stripes = None
    if clown:
        stripes = [(0.27, 0.37, a, f), (0.55, 0.66, a, f), (0.88, 0.95, a, f)]
    elif L.get("stripes") or t.get("bars"):
        stripes = [(0.3 + i * 0.13, 0.345 + i * 0.13, shade(f, 1.15), None) for i in range(5)]
    s = k.tube("Body", keys, skin(b, a, stripes=stripes), 48, 24, side=X, square=0.94)
    R = min(w, h) * 0.17 * t.get("eye", 1)
    iris = rgb(t.get("iris", "#F2B03A"))
    if t.get("dome"):
        k.ball("Body", (0, cy + h * 0.2, z + l * 0.2), (w * 0.86, h * 0.85, l * 0.42), mix(b, WHITE, 0.35), seg=16, rows=9)
        pair(lambda sx: k.eyeball(V3(sx * w * 0.2, cy + h * 0.6, z + l * 0.16), V3(sx * 0.5, 0.8, -0.8), R * 1.1, iris, True, shade(b, 0.7)))
    else:
        k.eye(s, *((0.17, 26) if not jaw else (0.2, 34)), R, iris, lid=shade(b, 0.72))
        gill(k, s, 0.24 if clown else 0.31, shade(b, 0.5))
    # mouth
    if t.get("beak"):
        c = rgb(t["beak"])
        k.ball("Body", (0, cy + 0.07, z), (0.3, 0.2, 0.3), c, flat=True)
        k.ball("Body", (0, cy - 0.1, z + 0.02), (0.25, 0.16, 0.24), shade(c, 0.88), flat=True)
    elif jaw:
        lower = [[0, cy - h * 0.1, z - l * 0.06, 0.05, 0.03], [0, cy - h * 0.2, z + l * 0.05, w * 0.22, h * 0.1], [0, cy - h * 0.2, z + l * 0.2, w * 0.3, h * 0.14]]
        k.tube("Body", lower, skin(shade(b, 0.9), a), 10, 14, side=X)
        for i in range(6):
            zz, x = z - l * 0.03 + i * l * 0.032, w * (0.08 + 0.028 * i)
            H = (0.3 if i % 3 == 0 else 0.14) if t.get("fangs") else 0.12
            for sx in (-1, 1):
                y = cy - h * 0.13
                k.cone("Body", (sx * x, y, zz), (sx * x * 1.1, y + H, zz - 0.02), 0.028, TOOTH, 4, flat=True, ao=False)
                y = cy + h * 0.02
                k.cone("Body", (sx * x, y, zz + 0.04), (sx * x * 1.1, y - H * 0.8, zz), 0.026, TOOTH, 4, flat=True, ao=False)
    else:
        g = 1.5 if t.get("big_lips") else 1
        k.ball("Body", (0, cy + 0.035 * g, z - 0.01), (w * 0.3 * g, 0.1 * g, 0.16 * g), shade(b, 0.92))
        k.ball("Body", (0, cy - 0.05 * g, z), (w * 0.26 * g, 0.09 * g, 0.15 * g), mix(b, a, 0.4))
        smile(k, s, 0.035, 80, 0.018, 0.07)
    # relief on the body
    if t.get("bones"):
        for sg in (0, 1):
            for i in range(6):
                u = 0.4 + i * 0.075
                k.line("Body", s, mirror([(u + 0.0005 * abs(q), q) for q in (-50, -20, 20, 55)], sg), 0.035, WHITE)
            k.line("Body", s, mirror([(0.35, 0), (0.6, 0), (0.95, 0)], sg), 0.03, WHITE)
    elif not stripes:
        k.scales(s, rgb(t["scale_col"]) if t.get("scale_col") else shade(b, 1.1), 0.38, 0.8, 8, (-24, -2, 20, 42), 0.1 * h / 1.2)
    if L.get("spots"):
        for i in range(11):
            q, r = (30, 62, 5, 48, -15)[i % 5], 0.06 + 0.025 * (i % 3)
            for sg in (0, 1):
                p, n = s.at(0.2 + 0.065 * i, 180 - q if sg else q)
                k.plate("Body", p, n, V3(0, 0, 1), r, r, 0.028, f, 8)
    if L.get("dots"):
        for i in range(7):
            for sg in (0, 1):
                p, n = s.at(0.2 + i * 0.1, 180 + 38 if sg else -38)
                k.ball("Glow", p, (0.13, 0.13, 0.08), a, n, 8, 5, ao=False)
    # fins
    ft = shade(f, 1.25) if max(f) > 0.25 else mix(f, b, 0.3)
    tz, kind = z + l * 0.95, t.get("tail", "fork")
    if kind == "round":
        tip = [[0, cy - h * 0.42, tz + l * 0.2], [0, cy - h * 0.2, tz + l * 0.31], [0, cy + h * 0.2, tz + l * 0.31], [0, cy + h * 0.42, tz + l * 0.2]]
        k.fin("Fin", [[0, cy - 0.12, tz], [0, cy, tz], [0, cy + 0.12, tz]], tip, 0.2, b, ft, 7, 0.1)
    else:
        heart = kind == "heart"
        for sy in (-1, 1):
            tip = [[0, cy + sy * h * 0.62, tz + l * 0.36], [0, cy + sy * h * (0.5 if heart else 0.42), tz + l * (0.34 if heart else 0.24)], [0, cy + sy * 0.05, tz + l * 0.14]]
            k.fin("Fin", [[0, cy + sy * 0.12, tz - 0.05], [0, cy, tz]], tip, 0.2, mix(b, f, 0.5), ft, 5, 0.08)
    top = lambda u: s.at(u, 90)[0] - UP * 0.06
    bot = lambda u: s.at(u, -90)[0] + UP * 0.06
    if t.get("spiny"):
        for i in range(8):
            p = top(0.28 + i * 0.045)
            k.cone("Fin", p, p + V3(0, h * (0.2 + 0.1 * math.sin(i / 7 * math.pi)), 0.16), 0.04, ft, 5)
    k.fin("Fin", [top(0.27), top(0.45), top(0.62), top(0.78)], [top(0.34) + UP * h * 0.2, top(0.52) + UP * h * 0.4, top(0.74) + UP * h * 0.33, top(0.9) + UP * h * 0.2], 0.2, mix(b, f, 0.6), ft, 8, 0.14)
    k.fin("Fin", [bot(0.58), bot(0.68), bot(0.8)], [bot(0.66) - UP * h * 0.2, bot(0.8) - UP * h * 0.28, bot(0.92) - UP * h * 0.12], 0.16, mix(b, f, 0.6), ft, 5)

    def paired(sx):
        p = side_pt(s, 0.38, sx, -14)
        k.fin("Fin", [p + V3(0, 0.1, -0.02), p + V3(0, -0.1, 0.02)], [p + V3(sx * 0.34, 0.14, l * 0.2), p + V3(sx * 0.4, -0.08, l * 0.24), p + V3(sx * 0.28, -0.3, l * 0.15)], 0.15, mix(b, f, 0.4), ft, 5, 0.12)
        q = side_pt(s, 0.4, sx, -62)
        k.fin("Fin", [q - V3(0, 0, 0.08), q + V3(0, 0, 0.08)], [q + V3(sx * 0.16, -h * 0.25, 0.1), q + V3(sx * 0.12, -h * 0.2, 0.34)], 0.12, mix(b, f, 0.6), ft, 3)

    limb(k, paired)


def tang(k, L, t):
    b, a, f = L["b"], L["a"], L["f"]
    cy, l, d = 1.45, 2.0, t.get("deep", 1.0)
    H = [0.1, 0.42, 0.76, 0.86, 0.74, 0.44, 0.15, 0.12]
    W = [0.09, 0.24, 0.34, 0.36, 0.3, 0.18, 0.08, 0.05]
    keys = [[0, cy - (0.1 if i < 2 else 0), -l / 2 + l * i / 7, W[i], H[i] * d * 0.94] for i in range(8)]
    s = k.tube("Body", keys, skin(b, mix(b, WHITE, 0.35), tail=f if L["id"] != "Hatchetfish" else None), 40, 24, side=X)
    k.eye(s, 0.2, 18, 0.21 if t.get("dots") else 0.15, rgb(t.get("iris", "#F2B03A")), lid=shade(b, 0.7))
    k.ball("Body", (0, cy - 0.07, -l / 2 - 0.02), (0.2, 0.1, 0.2), shade(b, 0.85))
    k.ball("Body", (0, cy - 0.16, -l / 2 + 0.01), (0.17, 0.08, 0.16), shade(b, 0.75))
    gill(k, s, 0.32, shade(b, 0.5), a=34)
    if t.get("slash"):
        for sg in (0, 1):
            k.line("Body", s, mirror([(0.3, 52), (0.42, 30), (0.58, 8), (0.74, 6), (0.92, 4)], sg), 0.1, a, 8, 22, True, -0.045)
            k.line("Body", s, mirror([(0.42, 30), (0.5, 52), (0.64, 50), (0.78, 30), (0.88, 10)], sg), 0.085, a, 8, 22, True, -0.04)
    else:
        k.scales(s, shade(b, 1.08), 0.38, 0.8, 7, (-30, -8, 14, 36), 0.12)
    if t.get("dots"):
        for i in range(7):
            for sg in (0, 1):
                p, n = s.at(0.25 + i * 0.09, 180 + 52 if sg else -52)
                k.ball("Glow", p, (0.12, 0.2, 0.08), rgb("#7CF3FF"), n, 8, 5, ao=False)
    top = lambda u: s.at(u, 90)[0] - UP * 0.06
    bot = lambda u: s.at(u, -90)[0] + UP * 0.06
    edge = a if t.get("slash") else f
    k.fin("Fin", [top(0.25), top(0.45), top(0.65), top(0.86)], [top(0.3) + UP * 0.2, top(0.52) + UP * 0.34, top(0.78) + UP * 0.4, top(0.96) + UP * 0.34], 0.17, b, edge, 10, 0.1)
    k.fin("Fin", [bot(0.4), bot(0.6), bot(0.86)], [bot(0.45) - UP * 0.16, bot(0.72) - UP * 0.34, bot(0.96) - UP * 0.3], 0.16, b, edge, 7, 0.1)
    tz = l / 2 - 0.05
    for sy in (-1, 1):
        tip = [[0, cy + sy * 0.72, tz + 0.72], [0, cy + sy * 0.4, tz + 0.5], [0, cy + sy * 0.04, tz + 0.4]]
        k.fin("Fin", [[0, cy + sy * 0.14, tz - 0.04], [0, cy, tz]], tip, 0.17, f, shade(f, 1.15), 5, 0.06)

    def pec(sx):
        p = side_pt(s, 0.38, sx)
        k.fin("Fin", [p + UP * 0.1, p - UP * 0.1], [p + V3(sx * 0.34, 0.22, 0.4), p + V3(sx * 0.36, -0.06, 0.48), p + V3(sx * 0.2, -0.28, 0.3)], 0.12, b, f, 5)

    limb(k, pec)


def puffer(k, L, t):
    b, a, f = L["b"], L["a"], L["f"]
    cy = 1.2
    keys = [[0, cy, -0.92, 0.2, 0.18], [0, cy, -0.66, 0.62, 0.6], [0, cy, -0.2, 0.86, 0.82], [0, cy, 0.25, 0.8, 0.76], [0, cy, 0.62, 0.46, 0.44], [0, cy, 0.95, 0.16, 0.17]]
    s = k.tube("Body", keys, skin(b, a, shade(f, 1.1), -0.1), 34, 28, side=X)
    k.eye(s, 0.2, 30, 0.25, rgb("#3FC1C9"), lid=shade(b, 0.82))
    k.ball("Body", (0, cy + 0.03, -0.95), (0.4, 0.14, 0.2), shade(b, 0.9))
    k.ball("Body", (0, cy - 0.09, -0.93), (0.36, 0.13, 0.2), shade(b, 0.8))
    k.ball("Body", (0, cy - 0.03, -1.0), (0.2, 0.12, 0.14), WHITE, ao=False)
    for i, u in enumerate((0.3, 0.42, 0.54, 0.66, 0.78)):
        for j in range(10):
            q = j * 36 + (18 if i % 2 else 0)
            p, n = s.at(u, q)
            c = mix(a, f, smooth(-0.3, 0.5, math.sin(math.radians(q))))
            k.cone("Fin", p - n * 0.03, p + n * 0.24 + V3(0, 0, 0.07), 0.075, lambda u_, v, q_, c=c: mix(c, WHITE, u_ * 0.6), 6)
    for i in range(7):
        q = (40, 65, 78)[i % 3]
        for sg in (0, 1):
            p, n = s.at(0.28 + i * 0.075, 180 - q if sg else q)
            k.plate("Body", p, n, V3(0, 0, 1), 0.08, 0.08, 0.02, shade(f, 0.8), 8)
    k.fin("Fin", [[0, cy - 0.1, 0.9], [0, cy + 0.1, 0.9]], [[0, cy - 0.34, 1.25], [0, cy, 1.36], [0, cy + 0.34, 1.25]], 0.14, b, f, 5)
    k.fin("Fin", [s.at(0.72, 90)[0], s.at(0.84, 90)[0]], [s.at(0.78, 90)[0] + UP * 0.3, s.at(0.95, 90)[0] + UP * 0.36], 0.13, b, f, 4)

    def pec(sx):
        p = side_pt(s, 0.5, sx) - V3(sx * 0.04, 0, 0)
        k.fin("Fin", [p + UP * 0.14, p - UP * 0.14], [p + V3(sx * 0.36, 0.28, 0.16), p + V3(sx * 0.42, 0, 0.24), p + V3(sx * 0.32, -0.26, 0.16)], 0.14, b, f, 5)

    limb(k, pec)


def seahorse(k, L, t):
    b, a, f, leafy = L["b"], L["a"], L["f"], L.get("leafy")
    body = [
        [0, 2.62, -0.1, 0.2, 0.2], [0, 2.35, 0.1, 0.22, 0.24], [0, 1.95, 0.06, 0.31, 0.36], [0, 1.5, -0.08, 0.33, 0.4],
        [0, 1.08, 0.04, 0.22, 0.25], [0, 0.66, 0.22, 0.15, 0.16], [0, 0.3, 0.1, 0.11, 0.11], [0, 0.2, -0.22, 0.085, 0.085],
        [0, 0.46, -0.38, 0.06, 0.06], [0, 0.6, -0.2, 0.045, 0.045], [0, 0.48, -0.1, 0.03, 0.03],
    ]
    wave = lambda u: abs(math.sin(u * math.pi * 20))
    col = lambda u, v, p: mix(mix(a, b, smooth(-0.9, 0.1, v)), shade(b, 0.65), smooth(0.4, 1, v)) * (0.86 + 0.14 * wave(u))
    s = k.tube("Body", body, col, 84, 14, side=X, ridge=lambda u: 0.945 + 0.11 * wave(u) ** 0.6)
    head = [[0, 2.72, 0.32, 0.12, 0.14], [0, 2.8, 0.08, 0.27, 0.3], [0, 2.74, -0.2, 0.24, 0.24], [0, 2.64, -0.42, 0.11, 0.11], [0, 2.6, -0.72, 0.09, 0.09], [0, 2.6, -0.9, 0.13, 0.13]][::-1]
    k.tube("Body", head, skin(b, a), 26, 18, side=X)
    pair(lambda sx: k.eyeball(V3(sx * 0.2, 2.82, -0.1), V3(sx, 0.1, -0.35), 0.135, rgb("#2E8B57" if leafy else "#7A3B12"), lid=shade(b, 0.8)))
    k.ball("Body", (0, 2.6, -0.93), (0.14, 0.14, 0.06), DARK, ao=False)
    for i, (y, z) in enumerate(((3.02, -0.18), (3.12, 0.0), (3.06, 0.18), (2.92, 0.34))):
        k.cone("Fin", (0, 2.95 - 0.03 * i, z * 0.9), (0, y + 0.22, z + 0.08), 0.075, shade(f, 1.1), 6)
    for i in range(9):
        p, n = s.at(0.1 + i * 0.06, 90)
        k.cone("Fin", p - n * 0.03, p + n * 0.15, 0.05, f, 5)
    r = [s.at(u, 90)[0] - V3(0, 0, 0.05) for u in (0.2, 0.28, 0.36)]
    k.fin("Fin", r, [r[0] + V3(0, 0.22, 0.4), r[1] + V3(0, 0.05, 0.58), r[2] + V3(0, -0.16, 0.4)], 0.12, b, shade(f, 1.2), 7)
    pair(lambda sx: k.fin("Fin", [[sx * 0.2, 2.58, 0.1], [sx * 0.2, 2.42, 0.12]], [[sx * 0.42, 2.72, 0.32], [sx * 0.48, 2.5, 0.38], [sx * 0.38, 2.34, 0.3]], 0.09, b, shade(f, 1.2), 4))
    if not leafy:
        return
    for u, q, ln in [(0.08, 90, 0.7), (0.2, 55, 0.6), (0.2, 125, 0.6), (0.3, 20, 0.5), (0.3, 160, 0.5), (0.4, 90, 0.7), (0.48, 60, 0.55), (0.48, 120, 0.55), (0.6, 90, 0.5), (0.35, -90, 0.5), (0.5, -90, 0.45)]:
        p, n = s.at(u, q)
        d = unit(n + V3(0, 0.35, 0))
        x = unit(np.cross(d, V3(0.2, 1, 0.1)))
        k.tube("Fin", [[*p, 0.035], [*(p + d * ln * 0.5 + UP * 0.05), 0.025], [*(p + d * ln), 0.015]], shade(f, 0.9), 6, 5)
        for j in (0.55, 1.0):  # two chunky leaves a side: reads at icon size, fewer triangles
            for sg in (-1, 1):
                c, e = p + d * ln * j, unit(d * 0.7 + x * sg) * 1.3
                k.fin("Fin", [c, c + d * 0.09], [c + e * 0.2 - d * 0.02, c + e * 0.3 + d * 0.06, c + e * 0.18 + d * 0.14], 0.06, f, mix(b, a, 0.4), 2, 0.05, rows=3)


def lionfish(k, L, t):
    b, a, f = L["b"], L["a"], L["f"]
    cy, l = 1.25, 2.1
    H = [0.12, 0.36, 0.5, 0.5, 0.4, 0.25, 0.14]
    bands = [(0.2 + i * 0.1, 0.235 + i * 0.1, a, None) for i in range(8)]
    s = k.tube("Body", [[0, cy, -1.1 + l * i / 6, H[i] * 0.82, H[i]] for i in range(7)], skin(b, mix(b, a, 0.6), stripes=bands), 60, 22, side=X)
    k.eye(s, 0.19, 34, 0.15, rgb("#FFC83D"), lid=f)
    k.ball("Body", (0, cy + 0.03, -1.11), (0.27, 0.1, 0.17), shade(b, 0.85))
    k.ball("Body", (0, cy - 0.06, -1.1), (0.24, 0.09, 0.16), mix(b, a, 0.3))
    smile(k, s, 0.035, 80, 0.018, 0.07)
    pair(lambda sx: k.cone("Fin", (sx * 0.2, cy + 0.42, -0.72), (sx * 0.36, cy + 0.85, -0.86), 0.05, a, 5, (0, 0.04, 0.1)))
    band = lambda u, v, p: a if int(u * 7) % 2 else b
    for i in range(11):
        p = s.at(0.22 + i * 0.05, 90)[0] - UP * 0.04
        tip = p + V3(0.05 * (-1) ** i, 0.95 - 0.04 * abs(i - 4) ** 1.3, 0.28 + 0.03 * i)
        k.cone("Fin", p, tip, 0.04, band, 5, (0, 0, -0.06), rings=14)
        k.fin("Fin", [p + UP * 0.02, p + V3(0, 0.02, 0.1)], [mix(p, tip, 0.62), mix(p, tip, 0.5) + V3(0, 0, 0.12)], 0.05, b, mix(b, a, 0.4), 1, 0.1, nu=5)

    def fan(sx):
        o = side_pt(s, 0.36, sx)
        for i in range(9):
            q = math.radians(78 - i * 19)
            d = V3(sx * (0.75 + 0.2 * math.cos(q)), math.sin(q) * 0.85, 0.35 + 0.3 * (1 - abs(math.sin(q))))
            base = o + V3(-sx * 0.03, 0.13 * math.sin(q), 0)
            tip = base + unit(d) * (1.0 - 0.025 * abs(i - 4))
            k.cone("Fin", base, tip, 0.035, band, 5, (0, 0, -0.1), rings=12)
            e = unit(np.cross(d, V3(sx, 0, 0.3))) * 0.11
            m = mix(base, tip, 0.78)
            k.fin("Fin", [base - e * 0.3, base + e * 0.3], [m - e, m + e], 0.045, shade(b, 0.8), mix(b, a, 0.3), 2, 0.1, sweep=(0, 0, -0.08))

    limb(k, fan)
    for sy in (-1, 1):
        k.fin("Fin", [[0, cy + sy * 0.12, 0.92], [0, cy, 0.95]], [[0, cy + sy * 0.52, 1.5], [0, cy + sy * 0.3, 1.68], [0, cy, 1.64]], 0.13, b, a, 4)
    bot = lambda u: s.at(u, -90)[0] + UP * 0.05
    k.fin("Fin", [bot(0.6), bot(0.72), bot(0.84)], [bot(0.68) - UP * 0.34, bot(0.82) - UP * 0.42, bot(0.94) - UP * 0.24], 0.12, b, a, 5)


SHARK_IRIS = {"GhostShark": "#7CF3FF", "Megalodon": "#FF4A3A", "BullShark": "#FFC83D", "GoblinShark": "#FF5C7A"}


def shark(k, L, t):
    b, a, f, i_ = L["b"], L["a"], L["f"], L["id"]
    fat, long = L.get("fat") or i_ == "Megalodon", L.get("long")
    l = 4.5 if long else 4.1
    W, H = (0.78, 0.74) if fat else ((0.5, 0.48) if long else (0.62, 0.6))
    cy, z = 1.35, -2.1
    prof = [0.1, 0.5, 0.86, 1.0, 0.95, 0.72, 0.42, 0.2, 0.13]
    if i_ == "GoblinShark":
        prof[0:2] = [0.06, 0.42]
    keys = [[0, cy + (0.05 if n < 1 else 0), z + l * n / 8, W * prof[n] * (1.12 if n == 1 else 1), H * prof[n]] for n in range(9)]
    s = k.tube("Body", keys, skin(b, a, split=-0.2), 48, 24, side=X, square=0.95)
    iris = rgb(SHARK_IRIS.get(i_, "#E8C25A"))
    if L.get("hammer"):
        rows = [(-1.12, 0.02, 0.5, 0.1, 0.07), (-0.95, 0.04, 0.32, 0.25, 0.13), (-0.45, 0.04, 0.2, 0.28, 0.16), (0, 0.04, 0.14, 0.3, 0.18), (0.45, 0.04, 0.2, 0.28, 0.16), (0.95, 0.04, 0.32, 0.25, 0.13), (1.12, 0.02, 0.5, 0.1, 0.07)]
        hcol = lambda u, v, p: mix(a, mix(b, shade(b, 0.65), smooth(0.03, 0.18, p[1] - cy)), smooth(-0.06, 0.04, p[1] - cy))
        k.tube("Body", [[x, cy + y, z + zz, rx, ry] for x, y, zz, rx, ry in rows], hcol, 34, 16)
        pair(lambda sx: k.eyeball(V3(sx * 1.08, cy + 0.06, z + 0.36), V3(sx, 0.1, -0.5), 0.17, iris, lid=shade(b, 0.7)))
    else:
        if i_ == "GoblinShark":
            k.tube("Body", [[0, cy + 0.22, z - 0.75, 0.05, 0.03], [0, cy + 0.22, z - 0.35, 0.17, 0.06], [0, cy + 0.2, z + 0.1, 0.28, 0.14], [0, cy + 0.15, z + 0.5, 0.3, 0.2]], skin(b, a), 14, 14, side=X)
        k.eye(s, 0.15, 26, 0.17, iris, lid=shade(b, 0.65))
        for sg in (0, 1):  # heavy brow
            k.line("Body", s, mirror([(0.1, 34), (0.15, 48), (0.21, 52)], sg), 0.06, shade(b, 0.7), 6, 8, True)
    k.grin(s, mix(a, b, 0.4), r=0.1 if fat else 0.075, tooth=0.13 if fat else 0.1)
    for g in range(6 if long else 4):
        for sg in (0, 1):
            k.line("Body", s, mirror([(0.29 + g * 0.022, q) for q in (-22, 0, 24)], sg), 0.024, shade(b, 0.4), rings=8)
    ft = shade(f, 1.35) if max(f) > 0.2 else mix(f, b, 0.35)
    top = lambda u: s.at(u, 90)[0] - UP * 0.1
    if i_ == "FrilledShark":
        k.fin("Fin", [top(0.62), top(0.75), top(0.88)], [top(0.7) + UP * 0.35, top(0.82) + UP * 0.42, top(0.94) + UP * 0.3], 0.2, b, ft, 4, 0.05)
        for g in range(3):
            for sx in (-1, 1):
                p = [side_pt(s, 0.25 + g * 0.035, sx, q) for q in (-50, 0, 45)]
                k.fin("Fin", p, [x + V3(sx * 0.1, 0, 0.2) for x in p], 0.07, rgb("#B8303A"), rgb("#FF8A80"), 5, 0.2)
    else:
        d = 0.72 if fat else 0.62
        k.fin("Fin", [top(0.34), top(0.44), top(0.54)], [top(0.47) + UP * d, top(0.53) + UP * (d + 0.06), top(0.58) + UP * (d - 0.06)], 0.3, b, ft, 0, 0)
        k.fin("Fin", [top(0.74), top(0.82)], [top(0.82) + UP * 0.24, top(0.87) + UP * 0.22], 0.16, b, ft, 0, 0, nu=9)

    def pec(sx):
        o = V3(-sx * 0.1, 0.02, 0)
        p, q = side_pt(s, 0.33, sx, -24), side_pt(s, 0.46, sx, -24)
        k.fin("Fin", [p + o, q + o], [p + V3(sx * 0.95, -0.42, 0.62), p + V3(sx * 0.98, -0.44, 0.78), p + V3(sx * 0.8, -0.38, 0.86)], 0.26, b, ft, 0, 0, nu=15)
        p = side_pt(s, 0.68, sx, -40)
        k.fin("Fin", [p, p + V3(0, 0, 0.26)], [p + V3(sx * 0.3, -0.2, 0.3), p + V3(sx * 0.26, -0.2, 0.42)], 0.14, b, ft, 0, 0, nu=9)

    limb(k, pec)
    tz = z + l - 0.1
    k.fin("Fin", [[0, cy - 0.04, tz - 0.12], [0, cy + 0.12, tz]], [[0, cy + 1.0, tz + 0.72], [0, cy + 0.94, tz + 0.84], [0, cy + 0.2, tz + 0.36]], 0.22, b, ft, 0, 0, nu=17)
    k.fin("Fin", [[0, cy - 0.12, tz - 0.12], [0, cy + 0.06, tz]], [[0, cy - 0.56, tz + 0.44], [0, cy - 0.5, tz + 0.54], [0, cy + 0.12, tz + 0.34]], 0.2, b, ft, 0, 0, nu=17)
    if L.get("spots"):
        for n in range(14):
            q, r = (22, 58, 38, 75)[n % 4], 0.1 - 0.004 * n
            for sg in (0, 1):
                p, nn = s.at(0.2 + n * 0.05, 180 - q if sg else q)
                k.plate("Body", p, nn, V3(0, 0, 1), r, r * 1.3, 0.025, f, 8)
    if i_ == "Megalodon":  # scars
        for n in range(5):
            for sg in (0, 1):
                k.line("Body", s, mirror([(0.4 + n * 0.03, q) for q in (20, 36, 54)], sg), 0.028, mix(a, rgb("#C98A8A"), 0.5), rings=8)
    if i_ == "GhostShark":
        k.cracks(s, rgb("#7CF3FF"), 5, 0.018)


RAY_IRIS = {"GoldenMantaRay": "#FF7A1A", "SapphireManta": "#7CF3FF", "GlowingMoonRay": "#E6D8FF"}


def ray(k, L, t):
    b, a, f, i_ = L["b"], L["a"], L["f"], L["id"]
    cy, disc = 1.05, i_ == "ElectricRay"
    s = k.tube("Body", [[0, cy, -1.2, 0.3, 0.09], [0, cy + 0.03, -0.95, 0.52, 0.22], [0, cy + 0.05, -0.4, 0.62, 0.34], [0, cy + 0.04, 0.2, 0.52, 0.28], [0, cy, 0.75, 0.28, 0.15], [0, cy, 1.15, 0.09, 0.08]], skin(b, a, split=-0.2), 30, 24, side=X)

    def wing(sx):
        x = sx * 0.36
        root = [[x * 0.8, cy, -0.98], [x, cy + 0.04, -0.45], [x, cy + 0.03, 0.2], [x * 0.5, cy, 0.85]]
        if disc:
            tip = [[sx * 0.7, cy - 0.02, -1.2], [sx * 1.5, cy + 0.02, -0.6], [sx * 1.45, cy + 0.02, 0.35], [sx * 0.6, cy, 1.0]]
        else:
            tip = [[sx * 1.2, cy + 0.12, -0.72], [sx * 2.2, cy + 0.42, 0.1], [sx * 1.5, cy + 0.2, 0.36], [sx * 0.55, cy + 0.02, 0.85]]
        k.fin("Body", root, tip, 0.5, b, mix(shade(b, 0.7), f, 0.5), 0, 0, 9, 28, sweep=(0, 0.03 if disc else 0.1, 0))
        if disc:
            return
        k.tube("Fin", [[sx * 0.34, cy, -0.98, 0.1, 0.08], [sx * 0.42, cy - 0.04, -1.28, 0.1, 0.06], [sx * 0.32, cy - 0.1, -1.52, 0.05, 0.04]], shade(f, 1.2), 10, 10)
        for j in range(4):  # ribs on the wing
            p0, p1 = V3(sx * 0.45, cy + 0.33 - j * 0.035, -0.6 + j * 0.28), V3(sx * 1.75, cy + 0.4, -0.12 + j * 0.13)
            q = [mix(p0, p1, v) + UP * 0.1 * math.sin(v * math.pi) for v in (0, 0.5, 1)]
            k.tube("Glow", [[*p, 0.035 * (1 - 0.3 * n)] for n, p in enumerate(q)], a, 10, 6, ao=False)

    limb(k, wing)
    pair(lambda sx: k.eyeball(V3(sx * 0.47, cy + 0.17, -0.86), V3(sx, 0.5, -0.8), 0.19, rgb(RAY_IRIS.get(i_, "#FFD23F")), lid=shade(b, 0.75)))
    back = V3(0, 0, 1)
    if disc:
        for r, u in ((0.2, 0.4), (0.16, 0.6)):
            for q in (70, 110):
                p, n = s.at(u, q)
                k.plate("Body", p, n, back, r, r, 0.04, f, 10)
                k.plate("Glow", p + n * 0.02, n, back, r * 0.5, r * 0.5, 0.05, a, 8)
        k.cracks(s, a, 4, 0.022, 0.2, 0.8)
        smile(k, s, 0.03, 60, 0.02)
        k.fin("Fin", [[0, cy, 1.5], [0, cy, 1.9]], [[0, cy + 0.25, 1.85], [0, cy + 0.22, 2.1]], 0.1, b, f, 3)
    else:
        k.maw((0, cy - 0.01, -1.19), (0, 0, -1), 0.24, 0.06, 0.1, shade(b, 0.8), 0)
        for j in range(5):
            p, n = s.at(0.3 + j * 0.11, 90)
            gem = j % 2 == 0
            k.plate("Glow" if gem else "Body", p, n, back, 0.13 - 0.012 * j, 0.17 - 0.015 * j, 0.06, a if gem else shade(b, 1.15), 8 if i_ == "GlowingMoonRay" else 4)
        k.cone("Fin", (0, cy + 0.04, 1.5), (0, cy + 0.3, 1.85), 0.06, a, 5)
    k.tube("Body", [[0, cy, 1.05, 0.09], [0.05, cy + 0.04, 1.8, 0.055], [-0.05, cy + 0.06, 2.6, 0.035], [0, cy + 0.16, 3.3, 0.015]], lambda u, v, p: mix(b, f, u), 22, 8)
