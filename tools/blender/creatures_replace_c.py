"""Replacement creatures for zones 5 and 6 (roster.md, batch replace_c)."""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from creature_kit import creature, run  # noqa: E402
from mesh_kit import UP, V3, mix, rgb, shade  # noqa: E402


def head_of(c, x, hr):
    """Head centre from the crown anchor (quadruped crown = hc + (0, 0.92 hr, -0.1 hr); bird = hc + (0, 0.95 hr, 0))."""
    return x.crown[0] - V3(0, 0.92 * hr, -0.1 * hr)


# ---- GlowBat: big glowing bat ears ----
def bat_ears(k, c, x):
    top = x.crown[0] - V3(0, 0.05, 0)
    for sx in (-1, 1):
        base = top + V3(sx * 0.26, 0, 0.1)
        tip = base + V3(sx * 0.3, 0.6, 0.1)
        k.cone("Body", base, tip, 0.36, c.b, 8, flatx=0.5, rings=6)
        k.cone("Glow", base + V3(0, 0.04, -0.1), tip + V3(-sx * 0.02, -0.14, -0.08), 0.22, c.a, 8, flatx=0.4, rings=6)
    k.ball("Body", x.mouth[0] + V3(0, -0.05, 0.12), (0.2, 0.1, 0.1), rgb("#F4F0FF"), ao=False)  # tiny fang smile


# ---- Owlfish: moon-eye face discs and ear tufts ----
def moon_eyes(k, c, x):
    hc = x.crown[0] - V3(0, 0.95 * 0.5, 0)
    disc = mix(c.a, rgb("#FFFFFF"), 0.35)
    for sx in (-1, 1):
        p = hc + V3(sx * 0.25, 0.0, -0.36)
        k.ball("Body", p, (0.58, 0.58, 0.18), shade(c.b, 1.15), V3(sx * 0.15, 0, -1), 16, 7)
        k.ball("Glow", p + V3(sx * 0.01, 0, -0.07), (0.46, 0.46, 0.1), c.a, V3(sx * 0.15, 0, -1), 16, 7)
        k.eyeball(p + V3(sx * 0.01, 0, -0.1), V3(sx * 0.1, 0, -1), 0.17, rgb("#2A1A10"), False, None)
        base = hc + V3(sx * 0.32, 0.38, 0.02)
        k.cone("Body", base, base + V3(sx * 0.3, 0.5, 0.0), 0.16, c.b, 6, rings=5)
    # chest feather scallops
    for i in range(5):
        k.ball("Body", V3((i - 2) * 0.17, 1.02 + 0.04 * (i % 2), -0.55 + 0.03 * (i % 2)), (0.2, 0.24, 0.1), disc, V3((i - 2) * 0.25, -0.3, -1), 10, 5)


# ---- MoonWolf: glow crescent on the brow, chest ruff ----
def moon_mark(k, c, x):
    hs = x.head
    arc = [(0.3 - 0.07 * math.sin(t), 90 + 40 * math.cos(t)) for t in np.linspace(0.2, math.pi - 0.2, 9)]
    k.line("Glow", hs, arc, 0.055, c.a, rings=18, lift=0.01)
    k.line("Glow", hs, [(0.3 - 0.015 - 0.07 * math.sin(t) * 0.3, 90 + 24 * math.cos(t)) for t in np.linspace(0.3, math.pi - 0.3, 6)], 0.03, c.a, rings=12, lift=0.01)
    for sx in (-1, 1):
        k.ball("Body", V3(sx * 0.16, 1.2, -0.85), (0.5, 0.6, 0.5), c.belly, seg=12, rows=6)
    k.ball("Body", V3(0, 1.1, -0.95), (0.55, 0.65, 0.5), c.belly, seg=12, rows=6)


# ---- NineTailFox: nine glowing fan tails ----
def nine_tails(k, c, x):
    p0, _, sz = x.tail
    p0 = p0 + V3(0, 0.1, 0.0)
    for i in range(9):
        a = math.radians(-76 + 19 * i)
        d = V3(math.sin(a) * 0.95, math.cos(a) * 0.55 + 0.35, 0.7 - 0.25 * abs(math.sin(a)))
        d = d / np.linalg.norm(d)
        side = V3(math.cos(a) * 0.1, -math.sin(a) * 0.1, 0)
        ln = 1.55 - 0.22 * abs(i - 4) / 4
        pts = [p0, p0 + d * ln * 0.35 + side, p0 + d * ln * 0.7 + side * 2, p0 + d * ln + side * 3]
        keys = [[*pts[0], 0.09], [*pts[1], 0.2], [*pts[2], 0.21], [*pts[3], 0.07]]
        tip_col = mix(c.f, c.a, 0.4)
        k.tag = "FinL" if i < 4 else ("FinR" if i > 4 else None)
        k.tube("Fin", keys, lambda u, v, p, t=tip_col: mix(c.b, t, u * u), 16, 9)
        k.ball("Glow", pts[3] + d * 0.05, (0.2, 0.2, 0.2), c.a, seg=8, rows=5)
        k.tag = None
    # fox mask: pale cheeks and a forehead flame
    k.ball("Body", x.mouth[0] + V3(0, 0.12, 0.35), (0.7, 0.4, 0.5), c.belly, seg=12, rows=6)


# ---- ArmadilloFish: banded shell ----
def shell_bands(k, c, x):
    s = x.body
    band = rgb("#6D4C41")
    for i, u in enumerate((0.32, 0.4, 0.48, 0.56, 0.64, 0.72)):
        path = [(u, a) for a in range(-22, 203, 15)]
        k.line("Fin", s, path, 0.085, band, rings=24, lift=0.03)
    # helmet plate over the head
    hs = x.head
    k.line("Fin", hs, [(0.45, a) for a in range(10, 171, 20)], 0.06, band, rings=16, lift=0.02)


# ---- RhinoFish: nose horn and thick skin folds ----
def rhino_horn(k, c, x, head=1.1):
    hr = 0.68 * head
    m = x.mouth[0]
    horn = rgb("#E8DCC4")
    base = m + V3(0, 0.55 * hr, 0.25 * hr)
    k.cone("Fin", base, base + V3(0, 0.95, -0.35), 0.3, horn, 10, bend=V3(0, 0.0, -0.1), rings=8)
    base2 = m + V3(0, 0.75 * hr, 0.85 * hr)
    k.cone("Fin", base2, base2 + V3(0, 0.45, -0.1), 0.18, horn, 8, rings=6)
    for i in range(3):
        z = -0.5 + 0.55 * i
        k.line("Body", x.body, [(0.3 + 0.19 * i, a) for a in range(-30, 211, 20)], 0.06, shade(c.b, 0.75), rings=22, lift=0.015)


# ---- ShadowPanther: smoky glow wisps and violet stripes ----
def shadow_wisps(k, c, x):
    s = x.body
    for i, u in enumerate((0.3, 0.45, 0.6, 0.75)):
        path = [(u, a) for a in range(20, 161, 20)]
        k.line("Glow", s, path, 0.04, c.a, rings=16, lift=0.01)
    for i in range(4):
        u = 0.35 + 0.17 * i
        p, n = s.at(u, 90)
        k.cone("Glow", p + n * 0.05, p + n * 0.55 + V3(0, 0.0, 0.25 + 0.05 * i), 0.1, c.a, 6, bend=V3(0, 0.1, 0.15), rings=6)


# ---- MedusaJelly: stone face and snake hair ----
def medusa(k, c, x):
    stone = rgb("#B0A8A0")
    dark = rgb("#6E6860")
    # stone face plate
    k.ball("Body", V3(0, 2.1, -0.66), (1.3, 1.5, 0.34), stone, V3(0, 0.05, -1), 18, 8)
    k.ball("Body", V3(0, 1.98, -0.9), (0.28, 0.42, 0.2), shade(stone, 0.9), V3(0, 0, -1), 10, 5)  # nose
    for sx in (-1, 1):
        k.ball("Body", V3(sx * 0.28, 2.42, -0.84), (0.44, 0.22, 0.1), dark, V3(0, 0, -1), 12, 5)  # brow
        k.eyeball(V3(sx * 0.28, 2.33, -0.86), V3(sx * 0.1, 0, -1), 0.17, rgb("#FFD54F"), True, None)
    k.tube("Body", [[-0.28, 1.74, -0.84, 0.04], [0, 1.66, -0.88, 0.05], [0.28, 1.74, -0.84, 0.04]], dark, 10, 6, ao=False)
    # snake hair
    for i in range(7):
        a = math.radians(i * 51.4 + 22)
        d = V3(math.cos(a), 0.0, math.sin(a))
        base = V3(0, 3.0, 0.38) + d * 0.35
        wob = V3(-d[2], 0, d[0]) * 0.28 * (-1) ** i
        pts = [base, base + d * 0.4 + UP * 0.25, base + d * 0.7 + wob + UP * 0.6, base + d * 0.55 + wob * 0.2 + UP * 1.0, base + d * 0.75 + UP * 1.18]
        keys = [[*p, r] for p, r in zip(pts, (0.15, 0.15, 0.13, 0.12, 0.13))]
        k.tube("Fin", keys, lambda u, v, p: mix(rgb("#1B5E20"), rgb("#76FF8A"), u * 0.8), 12, 6)
        k.ball("Fin", pts[-1] + V3(0, 0.1, 0), (0.28, 0.2, 0.34), rgb("#4CD964"), seg=8, rows=5)
        for sx in (-1, 1):
            k.ball("Glow", pts[-1] + V3(sx * 0.07, 0.15, 0) - d * 0.05, (0.06, 0.06, 0.06), c.a, seg=6, rows=4, ao=False)


BATCH = [
    creature("GlowBat", "bird", body="#3A2F5A", belly="#7A62B0", fin="#1A1030", accent="#B388FF", iris="#FFE45C",
             features=["tailfin", "glowdots", "pecs"], beak="short", beak_col="#B388FF", extra=bat_ears, long=0.9),
    creature("Owlfish", "bird", body="#8D6E63", belly="#D7B98E", fin="#4E342E", accent="#FFE082", iris="#FFE082",
             features=["tailfin", "gills", "scales"], beak="hook", beak_col="#FFB300", extra=moon_eyes, long=1.05),
    creature("MoonWolf", "quadruped", body="#90A4AE", belly="#E3F2FD", fin="#37474F", accent="#FFF59D", iris="#FFF59D",
             features=["dorsal", "tailfin", "gills", "glowdots"], snout="dog", ears="point", head=1.05, neck=0.25,
             long=1.1, extra=moon_mark, hoof="#37474F"),
    creature("NineTailFox", "quadruped", body="#FF9800", belly="#FFF3E0", fin="#7C4DFF", accent="#B388FF", iris="#7C4DFF",
             features=["pecs", "gills"], snout="dog", ears="point", tail=None, head=1.0, hoof="#5D2E0A", extra=nine_tails),
    creature("ArmadilloFish", "quadruped", body="#A1887F", belly="#D7CCC8", fin="#5D4037", iris="#2A1A10",
             features=["scales", "tailfin", "gills"], snout="dog", ears="round", fat=1.15, head=0.95, legs=0.8,
             hoof="#5D4037", extra=shell_bands),
    creature("RhinoFish", "quadruped", body="#78909C", belly="#CFD8DC", fin="#37474F", iris="#2A1A10",
             features=["dorsal", "tailfin", "gills"], snout="cow", ears="round", fat=1.2, head=1.1, legs=0.85,
             hoof="#37474F", extra=lambda k, c, x: rhino_horn(k, c, x, 1.1)),
    creature("ShadowPanther", "quadruped", body="#1E1830", belly="#3C2E66", fin="#00E5FF", accent="#7C4DFF", iris="#C9A6FF",
             features=["dorsal", "tailfin", "glowdots", "pecs"], snout="cat", ears="round", fat=0.9, long=1.2,
             head=0.95, neck=0.15, hoof="#7C4DFF", extra=shadow_wisps, size=4.0),
    creature("MedusaJelly", "tentacled", body="#00C853", belly="#A6F5C4", fin="#1B5E20", accent="#FFD54F", iris="#FFD54F",
             arms=6, features=["glowdots"], tall=1.15, extra=medusa, size=3.8),
]

if __name__ == "__main__":
    run("replace_c", BATCH)
