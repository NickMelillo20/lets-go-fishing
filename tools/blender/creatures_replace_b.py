"""Zones 3 and 4 replacement creatures (roster.md "replace-new"): 8 animals. Writes assets/fish/replace_b.glb.

  blender -b --python tools/blender/creatures_replace_b.py -- [--only Pupfish] [--preview <folder>] [--swim <folder>] [--no-export]
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from animals_reef import DARK, WHITE, limb, pair  # noqa: E402
from creature_kit import creature, run  # noqa: E402
from mesh_kit import UP, V3, mix, rgb, shade  # noqa: E402

GOLD = rgb("#FFC93C")
RED = rgb("#D6322E")
NAVY = rgb("#23263A")


def tricorn(k, x, hr, col=NAVY, band=GOLD, size=1.0, tilt=0.0):
    """Captain's hat on a quadruped head (x.crown is the top of the head)."""
    p, _ = x.crown
    p = p + V3(0, -0.1 * hr, 0.04)
    w = 2.1 * hr * size
    k.ball("Body", p + V3(0, 0.03, 0), (w, 0.2 * hr, 1.7 * hr * size), col, seg=18, rows=6)  # brim
    k.ball("Body", p + V3(0, 0.32 * hr, 0), (1.25 * hr * size, 0.85 * hr * size, 1.25 * hr * size), col, seg=16, rows=8)  # crown
    k.tube("Glow", [[*(p + V3(0, 0.12 * hr, 0)), 0.64 * hr * size, 0.64 * hr * size], [*(p + V3(0, 0.3 * hr, 0)), 0.62 * hr * size, 0.62 * hr * size]], band, 3, 18, ao=False)
    for sx in (-1, 1):  # turned-up brim points
        k.cone("Body", p + V3(sx * 0.85 * hr * size, 0.05, 0), p + V3(sx * 1.2 * hr * size, 0.34 * hr, 0), 0.22 * hr * size, col, 8)
    k.ball("Glow", p + V3(0, 0.34 * hr, -0.64 * hr * size), (0.36 * hr, 0.36 * hr, 0.1 * hr), band, V3(0, 0, -1), 10, 6, ao=False)


def collar(k, hc, hr, col, tag=True):
    k.tube("Fin", [[hc[0], hc[1] - 0.2 * hr, hc[2] + 0.62 * hr - 0.07, 0.86 * hr, 0.8 * hr], [hc[0], hc[1] - 0.2 * hr, hc[2] + 0.62 * hr + 0.07, 0.86 * hr, 0.8 * hr]], col, 3, 22)
    if tag:
        k.ball("Glow", V3(hc[0], hc[1] - 0.2 * hr - 0.8 * hr, hc[2] + 0.62 * hr - 0.2 * hr), (0.34 * hr, 0.34 * hr, 0.1 * hr), GOLD, V3(0, -0.3, -1), 10, 6, ao=False)


def head_c(k, x, hr):
    """Head center of a quadruped from its crown anchor."""
    return x.crown[0] - V3(0, 0.92 * hr, -0.1 * hr)


# ---------------------------------------------------------------- extras


def pup(k, c, x):
    hr = 0.68 * 1.1
    hc = head_c(k, x, hr)
    collar(k, hc, hr, rgb("#E53935"))
    # white blaze down the face and a white chest patch
    k.ball("Body", hc + V3(0, 0.62 * hr, -0.5 * hr), (0.26 * hr, 0.1 * hr, 0.9 * hr), WHITE, V3(0, 1, -0.3), 10, 6)
    k.ball("Body", hc + V3(0, -0.7 * hr, 0.7 * hr), (0.9 * hr, 0.7 * hr, 0.4 * hr), WHITE, V3(0, -1, 0.3), 12, 6)
    # pink tongue
    p, d = x.mouth
    k.ball("Body", p + V3(0, -0.16, 0.04), (0.2, 0.08, 0.34), rgb("#FF7A9A"), seg=10, rows=6, ao=False)
    # brown ear patch + eye spot
    k.ball("Body", hc + V3(0.5 * hr, 0.3 * hr, -0.55 * hr), (0.5 * hr, 0.5 * hr, 0.1 * hr), shade(c.f, 1.0), V3(0.8, 0.4, -0.5), 10, 6)


def kitty(k, c, x):
    hr = 0.68
    hc = head_c(k, x, hr)
    collar(k, hc, hr, rgb("#2E7DFF"))
    # forehead tabby M and white muzzle shine
    for i in (-1, 0, 1):
        k.ball("Body", hc + V3(i * 0.2 * hr, 0.72 * hr, -0.32 * hr), (0.1 * hr, 0.1 * hr, 0.55 * hr), shade(c.f, 1.0), V3(i * 0.2, 1, -0.4), 8, 5)
    # fat fluffy cheek tufts
    for sx in (-1, 1):
        for j in range(2):
            tip = hc + V3(sx * (0.95 + 0.2 * j) * hr, (-0.15 - 0.15 * j) * hr, -0.25 * hr)
            k.cone("Body", hc + V3(sx * 0.75 * hr, (-0.15 - 0.15 * j) * hr, -0.25 * hr), tip, 0.2 * hr, c.belly, 6)


def bunny_ray(k, c, x):
    s, r = x.body, x.r
    pink = rgb("#FFB3C6")

    def wing(sx):
        ang = 8 if sx > 0 else 172
        roots = [s.at(0.2, ang)[0], s.at(0.45, ang)[0], s.at(0.72, ang)[0]]
        tip = [roots[0] + V3(sx * 2.2 * r, -0.1 * r, -0.2 * r), roots[1] + V3(sx * 3.0 * r, 0.05 * r, 0.7 * r), roots[2] + V3(sx * 1.7 * r, 0.0, 1.5 * r)]
        k.fin("Fin", roots, tip, 0.2 * r, mix(c.b, c.belly, 0.4), shade(c.f, 1.15), 5, 0.1)

    limb(k, wing, "Fin")
    p, _ = x.crown

    def ear(sx):
        base = p + V3(sx * 0.4 * r, 0.1 * r, 0.3 * r)
        tip = base + V3(sx * 0.25 * r, 3.0 * r, 0.5 * r)
        k.cone("Body", base, tip, 0.5 * r, c.b, 10, bend=V3(sx * 0.2 * r, 0.1 * r, 0.1 * r), flatx=0.5, rings=8)
        k.cone("Body", base + V3(0, 0.1 * r, -0.12 * r), tip + V3(0, -0.4 * r, -0.12 * r), 0.3 * r, pink, 10, bend=V3(sx * 0.2 * r, 0.1 * r, 0.1 * r), flatx=0.5, rings=8)

    limb(k, ear, "Ear")
    pm, dm = x.mouth
    k.ball("Body", pm + V3(0, 0.12 * r, -0.05), (0.34 * r, 0.26 * r, 0.3 * r), pink, seg=10, rows=6, ao=False)  # bunny nose
    pair(lambda sx: k.ball("Body", pm + V3(sx * 0.2 * r, -0.12 * r, 0), (0.5 * r, 0.4 * r, 0.4 * r), c.belly, seg=12, rows=6))  # cheeks
    pt, dt, _ = x.tail
    k.ball("Body", pt + V3(0, 0.1 * r, 0.7 * r), (1.0 * r, 1.0 * r, 1.0 * r), WHITE, seg=14, rows=8)  # pom-pom tail
    for sx in (-1, 1):  # blush
        k.ball("Glow", s.at(0.17, 30 if sx > 0 else 150)[0], (0.36 * r, 0.2 * r, 0.08), pink, s.at(0.17, 30 if sx > 0 else 150)[1], 8, 5, ao=False)


def peacock(k, c, x):
    e, d, _ = x.tail
    gold, glow = c.f, c.a
    n = 7
    for lay, (scale, col, up) in enumerate(((1.0, c.b, 0.0), (0.72, shade(c.b, 1.2), 0.1))):
        tip = []
        for i in range(n):
            a = math.radians(-82 + 164 * i / (n - 1))
            tip.append(e + V3(math.sin(a) * 1.9 * scale, 0.35 + math.cos(a) * 1.7 * scale + up, 0.75 + 0.5 * lay))
        k.fin("Fin", [e + V3(-0.15, 0.05, 0), e + V3(0.15, 0.05, 0)], tip, 0.12, c.b, mix(c.b, glow, 0.35 + 0.2 * lay), 7, 0.1)
    for i in range(1, n - 1):  # eye spots along the fan edge
        a = math.radians(-82 + 164 * i / (n - 1))
        q = e + V3(math.sin(a) * 1.55, 0.35 + math.cos(a) * 1.4, 0.8)
        k.ball("Glow", q, (0.5, 0.5, 0.1), glow, V3(0, 0, 1), 12, 6, ao=False)
        k.ball("Body", q + V3(0, 0, 0.04), (0.3, 0.3, 0.1), shade(c.b, 0.8), V3(0, 0, 1), 10, 5, ao=False)
        k.ball("Fin", q + V3(0, 0, 0.07), (0.15, 0.15, 0.1), gold, V3(0, 0, 1), 8, 5, ao=False)


def polly(k, c, x):
    hs = x.head
    p, n = hs.at(0.34, 32)
    k.ball("Body", p + n * 0.02, (0.4, 0.4, 0.1), DARK, n, 12, 6)  # eye patch
    k.line("Body", hs, [(0.1 + 0.28 * i / 6, 32 + (90 - 32) * (i / 6)) for i in range(7)], 0.03, DARK, rings=18)
    k.line("Body", hs, [(0.34 - 0.18 * i / 4, 32 - 85 * (i / 4)) for i in range(5)], 0.03, DARK, rings=14)
    pc, _ = x.crown
    for sx in (-1, 1):  # golden earring-ish cheek spot
        k.ball("Glow", hs.at(0.5, 20 if sx > 0 else 160)[0], (0.14, 0.14, 0.06), c.f, hs.at(0.5, 20 if sx > 0 else 160)[1], 8, 5, ao=False)
    k.ball("Body", pc + V3(0, -0.12, 0.12), (0.62, 0.2, 0.7), RED, seg=14, rows=6)  # bandana


def bilge(k, c, x):
    hr = 0.68
    hc = head_c(k, x, hr)
    pink = rgb("#FFB3C6")
    red = RED
    # bandana: ring around the neck and a hanging point
    k.tube("Fin", [[hc[0], hc[1] - 0.15 * hr, hc[2] + 0.6 * hr - 0.08, 0.88 * hr, 0.82 * hr], [hc[0], hc[1] - 0.15 * hr, hc[2] + 0.6 * hr + 0.08, 0.88 * hr, 0.82 * hr]], red, 3, 22)
    k.cone("Fin", hc + V3(0, -0.5 * hr, -0.2 * hr), hc + V3(0, -1.25 * hr, -0.1 * hr), 0.42 * hr, red, 6, flatx=1.0)
    k.ball("Glow", hc + V3(0, -0.72 * hr, -0.28 * hr), (0.2 * hr, 0.2 * hr, 0.06), WHITE, V3(0, -0.2, -1), 8, 5, ao=False)
    # long thin pink tail curling out to a small fin
    t0 = x.tail[0] + V3(0, 0.0, 0.0)
    pts = [t0 + V3(0.5 * math.sin(t) * 0.8, 0.12 * t - 0.12, 0.35 * t) for t in range(0, 8)]
    k.tube("Body", [[*p, 0.11 * (1 - 0.45 * i / 7)] for i, p in enumerate(pts)], pink, 40, 8)
    end = pts[-1]
    k.fin("Fin", [end + V3(-0.04, 0, 0), end + V3(0.04, 0, 0)], [end + V3(-0.5, 0.45, 0.6), end + V3(0, 0.6, 0.85), end + V3(0.5, 0.45, 0.6)], 0.1, pink, c.f, 4, 0.15)
    # buck teeth
    pm, _ = x.mouth
    pair(lambda sx: k.ball("Body", pm + V3(sx * 0.06, -0.12, 0.0), (0.1, 0.18, 0.06), WHITE, seg=8, rows=5, ao=False))
    # round pink ear insides and a bigger pink nose
    k.ball("Body", pm + V3(0, 0.2, -0.05), (0.18, 0.13, 0.16), pink, seg=10, rows=6, ao=False)


def sea_goat(k, c, x):
    hr = 0.68
    hc = head_c(k, x, hr)
    s, r = x.body, x.r
    teal = rgb("#2FA8B8")
    tealf = rgb("#7CE3E8")
    # goatee
    k.cone("Body", hc + V3(0, -0.5 * hr, -0.85 * hr), hc + V3(0, -1.45 * hr, -0.75 * hr), 0.24 * hr, WHITE, 8, bend=V3(0, 0, 0.1))
    # fish half: a fat scaly tail swelling out of the rear, curling up into a big fluke
    p0 = s.at(0.55, 90)[0] + V3(0, -0.25, 0)
    keys = [
        [*p0, 0.52, 0.5],
        [*(p0 + V3(0, -0.35, 0.65)), 0.55, 0.5],
        [*(p0 + V3(0, -0.4, 1.35)), 0.42, 0.4],
        [*(p0 + V3(0, 0.0, 2.0)), 0.25, 0.22],
        [*(p0 + V3(0, 0.55, 2.35)), 0.12, 0.1],
    ]
    k.tube("Body", keys, lambda u, v, p: mix(teal, shade(teal, 1.3), v), 30, 20, side=V3(1, 0, 0))
    end = p0 + V3(0, 0.55, 2.35)
    for sy in (-1, 1):
        tip = [end + V3(0, sy * 1.0, 0.95), end + V3(0, sy * 0.62, 0.75), end + V3(0, sy * 0.06, 0.35)]
        k.fin("Fin", [end + V3(0, sy * 0.2, -0.1), end], tip, 0.16, teal, tealf, 5, 0.08)
    for i in range(4):  # scale plates along the fish half
        q = p0 + V3(0, -0.12 - 0.04 * i, 0.4 + 0.4 * i)
        for sx in (-1, 1):
            k.ball("Body", q + V3(sx * (0.5 - 0.05 * i), 0, 0), (0.12, 0.34, 0.34), tealf, V3(sx, 0, 0), 8, 5)
    tricorn(k, x, hr, NAVY, GOLD, 1.0)


def walrus(k, c, x):
    hr = 0.68 * 1.1
    hc = head_c(k, x, hr)
    ivory = rgb("#FFE9A8")
    # long gold-ivory tusks
    for sx in (-1, 1):
        base = hc + V3(sx * 0.35 * hr, -0.55 * hr, -0.8 * hr)
        k.cone("Fin", base, base + V3(sx * 0.12 * hr, -1.35 * hr, -0.15 * hr), 0.2 * hr, ivory, 8, bend=V3(0, -0.05, -0.1), rings=7)
        k.ball("Glow", base + V3(sx * 0.12, -1.3 * hr, -0.1), (0.1 * hr, 0.1 * hr, 0.1 * hr), c.a, seg=6, rows=4, ao=False)
    # moustache pad
    pm, _ = x.mouth
    pair(lambda sx: k.ball("Body", pm + V3(sx * 0.25 * hr, 0.1 * hr, 0.0), (0.7 * hr, 0.45 * hr, 0.55 * hr), shade(c.b, 1.25), seg=12, rows=6))
    # gold hoop earring and eye patch strap
    p = hc + V3(0.95 * hr, -0.2 * hr, 0.35 * hr)
    k.tube("Glow", [[*(p + V3(0, math.sin(t) * 0.14, math.cos(t) * 0.14)), 0.03] for t in [i * 0.9 for i in range(8)]], GOLD, 20, 6, ao=False)
    # wrinkle belly patch and a gold belt
    s = x.body
    k.tube("Fin", [[0, 1.4 + 0.07, s.at(0.4, 90)[0][2], 0.7, 0.66], [0, 1.4 + 0.07, s.at(0.4, 90)[0][2] + 0.18, 0.7, 0.66]], rgb("#3E2723"), 3, 22)
    k.ball("Glow", s.at(0.4, -90)[0] + V3(0, 0.03, -0.1), (0.4, 0.34, 0.1), GOLD, V3(0, -1, -0.2), 10, 6, ao=False)
    tricorn(k, x, hr, rgb("#1B1B24"), GOLD, 1.0)


BATCH = [
    creature("Pupfish", "quadruped", body="#D9A066", belly="#FFF4E0", fin="#8D5A2B", accent="#FFFFFF", iris="#2A1A08",
             features=["tailfin", "pecs", "gills"], snout="dog", ears="flop", head=1.1, extra=pup),
    creature("Catfish", "quadruped", body="#FFA726", belly="#FFFFFF", fin="#E65100", accent="#FFFFFF", iris="#3F7A1F",
             features=["tailfin", "pecs", "whiskers", "gills"], snout="cat", ears="point", spots="#E65100", hoof="#FFFFFF", head=1.05, extra=kitty),
    creature("BunnyRay", "fish", body="#F8F8FF", belly="#FFD3DF", fin="#B0BEC5", accent="#FFB3C6", iris="#E0457B",
             tall=0.62, wide=1.35, long=0.85, eye=1.2, extra=bunny_ray),
    creature("PeacockFish", "bird", body="#1565C0", belly="#2E9BD8", fin="#FFD54F", accent="#00E5A0", iris="#FFD54F",
             beak="short", beak_col="#FFD54F", crest=True, neck=0.9, features=["gills", "glowdots"], extra=peacock),
    creature("PollyParrot", "bird", body="#2ECC40", belly="#9BE86A", fin="#FFD700", accent="#FF3B30", iris="#2A1A08",
             beak="hook", beak_col="#FFB43A", crest=True, features=["tailfin", "gills"], extra=polly),
    creature("BilgeRat", "quadruped", body="#8D8D8D", belly="#C9C9C9", fin="#5A5A5A", accent="#FFB3C6", iris="#2A1A08",
             snout="cat", ears="round", long=0.9, features=["gills", "whiskers", "pecs"], tail=None, extra=bilge),
    creature("SeaGoat", "quadruped", body="#C8B89A", belly="#FFFFFF", fin="#5D4037", accent="#FFC93C", iris="#7A5A10",
             snout="dog", ears="point", horns="ram", horn_col="#5D4037", legs=0.55, tail=None, size=4.2, features=["gills"], extra=sea_goat),
    creature("WalrusPirate", "quadruped", body="#8D6E63", belly="#B79A8B", fin="#3E2723", accent="#FFF8E1", iris="#1A1208",
             snout="cow", ears=None, fat=1.3, long=1.05, head=1.1, legs=0.35, hoof="#6D4C41", size=4.4, tail=None,
             features=["pecs", "tailfin", "whiskers"], extra=walrus),
]

if __name__ == "__main__":
    run("replace_b", BATCH)
