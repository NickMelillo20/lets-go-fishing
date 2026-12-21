"""Replace batch D: zones 7 and 8 replacements (roster.md).

  blender -b --python tools/blender/creatures_replace_d.py -- --preview <folder> [--no-export]
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from creature_kit import UP, V3, Z, creature, limb, mix, pair, rgb, run, shade, unit  # noqa: E402

IVORY = rgb("#FFF3D6")
DARKGLASS = rgb("#1A1A1A")


def qhead(c, x):
    """Head centre and radius of a quadruped, from the crown anchor."""
    hr = 0.68 * c.o.get("head", 1)
    return x.crown[0] - V3(0, 0.92 * hr, -0.1 * hr), hr


def ear_fins(k, c, x, hc, hr, size=1.0, up=0.0):
    """Big round fin ears with their own bones."""

    def ear(sx):
        r = hr * size
        root = [hc + V3(sx * hr * 0.8, hr * (0.3 + up), 0.0), hc + V3(sx * hr * 0.8, -hr * 0.1, 0.0)]
        tip = [hc + V3(sx * hr * 1.9, hr * (0.9 + up) * size, 0.15), hc + V3(sx * hr * 2.35, hr * 0.25, 0.25), hc + V3(sx * hr * 1.9, -hr * 0.45, 0.2)]
        k.fin("Fin", root, tip, 0.2 * r, mix(c.b, c.f, 0.4), shade(c.f, 1.15), 5, 0.12)

    limb(k, ear, "Ear")


def curl_tusk(k, hc, hr, sx, col, out=1.0):
    pts = [hc + V3(sx * hr * (0.32 + 0.55 * math.sin(t * 0.55) * out), -hr * 0.45 + hr * 0.5 * (1 - math.cos(t * 0.62)) * 0.9 - hr * 0.55 * (t < 2) * 0.0, -hr * (0.75 + 0.6 * math.sin(t * 0.5))) for t in np.linspace(0, 3.6, 8)]
    k.tube("Body", [[*p, 0.13 * hr * (1 - 0.75 * i / 7)] for i, p in enumerate(pts)], col, 24, 8)


def elephant(k, c, x):
    hc, hr = qhead(c, x)
    ear_fins(k, c, x, hc, hr, 1.0)
    # trunk, raised and curled at the tip
    offs = [(-0.05, -0.75), (-0.3, -1.1), (-0.5, -1.5), (-0.35, -1.85), (0.05, -2.05), (0.4, -2.0)]
    keys = [[0, hc[1] - 0.1 * hr + dy * hr, hc[2] + dz * hr, hr * (0.34 - 0.04 * i), hr * (0.32 - 0.04 * i)] for i, (dy, dz) in enumerate(offs)]
    k.tube("Body", keys, mix(c.b, c.belly, 0.2), 28, 14, side=V3(1, 0, 0))
    k.ball("Body", V3(0, keys[-1][1] + 0.03, keys[-1][2] - 0.04), (hr * 0.34, hr * 0.28, hr * 0.3), shade(c.f, 1.4), seg=10, rows=6)
    for sx in (-1, 1):  # little tusks
        b = hc + V3(sx * 0.3 * hr, -0.3 * hr, -0.85 * hr)
        k.cone("Body", b, b + V3(sx * 0.12 * hr, 0.05, -0.55 * hr), 0.1 * hr, IVORY, 8, bend=V3(0, 0.1 * hr, 0), rings=6)
    for sx in (-1, 1):  # toenails
        pass
    # forehead dome
    k.ball("Body", hc + V3(0, 0.55 * hr, -0.2 * hr), (hr * 1.0, hr * 0.8, hr * 0.9), c.b)


def sealion(k, c, x):
    hc, hr = qhead(c, x)
    mane = rgb("#8D4A10")
    tipc = rgb("#FFD54F")
    k.ball("Fin", hc + V3(0, -0.05 * hr, hr * 0.55), (hr * 2.3, hr * 2.2, hr * 1.1), mane, seg=16, rows=8)
    n = 16
    for layer, (rad, ln, zz) in enumerate(((1.0, 0.85, 0.3), (0.85, 0.7, 0.55))):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * layer) / n
            if math.sin(a) < -0.55:  # leave the chin free
                continue
            d = V3(math.cos(a), math.sin(a), 0)
            base = hc + d * hr * rad * 0.8 + V3(0, 0, hr * zz * 0.7)
            tip = base + d * hr * ln + V3(0, 0, hr * (0.25 + 0.2 * layer))
            k.cone("Fin", base, tip, 0.2 * hr, lambda u, v, p: mix(mane, tipc, u * u), 6, bend=V3(0, -0.15 * hr, 0.1 * hr), rings=6)
    # whisker dots
    pair(lambda sx: k.ball("Body", hc + V3(sx * 0.3 * hr, -0.22 * hr, -0.98 * hr), (0.05, 0.05, 0.05), DARKGLASS, ao=False))


def gorilla(k, c, x):
    s = x.body
    hc, hr = V3(0, 3.08, -0.04), 0.58
    k.ball("Body", hc + V3(0, -0.14, -0.4), (0.74, 0.5, 0.42), mix(c.b, c.belly, 0.35))  # muzzle
    pair(lambda sx: k.ball("Body", hc + V3(sx * 0.09, -0.08, -0.62), (0.08, 0.06, 0.05), DARKGLASS, ao=False))
    k.ball("Body", hc + V3(0, 0.2, -0.36), (0.98, 0.26, 0.36), shade(c.b, 0.7))  # brow
    k.ball("Body", hc + V3(0, 0.55, 0.02), (0.5, 0.42, 0.78), shade(c.b, 0.85))  # sagittal crest
    for i in range(7):  # silverback saddle
        u = 0.18 + 0.1 * i
        for ang in (80, 100):
            p, nn = s.at(u, ang)
            k.ball("Body", p, (0.42, 0.3, 0.2), c.belly, nn, 10, 5)
    k.ball("Body", V3(0, 2.15, -0.27), (0.9, 0.7, 0.3), shade(c.b, 1.18))  # chest
    # big knuckle fists already come from the arms; add gold wrist bands
    for sx in (-1, 1):
        k.tube("Fin", [[sx * 0.84, 1.78, -0.12, 0.2], [sx * 0.9, 1.7, -0.14, 0.22]], rgb("#FFD54F"), 6, 12, ao=False)


def mammoth(k, c, x):
    hc, hr = qhead(c, x)
    ear_fins(k, c, x, hc, hr, 0.85)
    fur = shade(c.b, 0.8)
    # short trunk hanging down between the tusks
    keys = [[0, hc[1] - 0.15 * hr, hc[2] - 0.75 * hr, 0.34 * hr], [0, hc[1] - 0.55 * hr, hc[2] - 1.0 * hr, 0.3 * hr], [0, hc[1] - 1.0 * hr, hc[2] - 1.05 * hr, 0.24 * hr], [0, hc[1] - 1.25 * hr, hc[2] - 0.85 * hr, 0.17 * hr]]
    k.tube("Body", keys, c.b, 22, 12, side=V3(1, 0, 0))
    for sx in (-1, 1):
        curl_tusk(k, hc, hr, sx, IVORY)
    # topknot
    for i in range(5):
        a = -0.5 + 0.25 * i
        b = hc + V3(0, hr * 0.85, -hr * 0.2)
        k.cone("Body", b, b + V3(a * hr, 0.7 * hr, -0.25 * hr), 0.2 * hr, fur, 6, bend=V3(0, 0.05 * hr, 0.2 * hr), rings=6)
    # shaggy skirt along both flanks
    s = x.body
    for i in range(6):
        u = 0.22 + 0.1 * i
        for ang in (-35, 215):
            p, nn = s.at(u, ang)
            k.cone("Body", p, p + V3(0.08 * math.copysign(1, math.cos(math.radians(ang))), -0.3 - 0.08 * (i % 2), 0.06), 0.17, mix(fur, c.b, 0.3), 6, rings=3)
    k.ball("Body", hc + V3(0, 0.5 * hr, 0.05 * hr), (hr * 1.3, hr * 0.7, hr * 1.1), fur)  # woolly head


def sabertooth(k, c, x):
    hc, hr = qhead(c, x)
    mouth = x.mouth[0]
    for sx in (-1, 1):  # sabre fangs
        b = mouth + V3(sx * 0.2 * hr, 0.14 * hr, 0.02)
        k.cone("Body", b, b + V3(sx * 0.03, -0.95 * hr, -0.12 * hr), 0.1 * hr, IVORY, 8, bend=V3(0, 0, -0.05 * hr), rings=6)


def dodo(k, c, x):
    hc = x.crown[0] - V3(0, 0.95 * 0.5, 0)
    bc = rgb("#FFEB3B")
    k.ball("Body", V3(0, 1.15, 0.1), (1.25, 1.1, 1.4), c.b, seg=16, rows=9)  # big round belly
    # bigger hooked beak on top of the small one
    tip0 = hc + V3(0, -0.06, -0.4)
    k.cone("Body", tip0 + V3(0, 0.12, 0.1), tip0 + V3(0, -0.5, -0.85), 0.3, bc, 10, bend=V3(0, -0.12, -0.12), rings=8)
    k.cone("Body", tip0 + V3(0, -0.12, 0.1), tip0 + V3(0, -0.28, -0.7), 0.2, shade(bc, 0.85), 8)
    k.ball("Body", tip0 + V3(0, -0.3, -0.6), (0.08, 0.06, 0.06), DARKGLASS, ao=False)
    # curly tail plume
    base = V3(0, 1.35, 0.8)
    for i, a in enumerate((-0.35, 0, 0.35)):
        k.tube("Fin", [[*(base + V3(a * 0.1, 0, 0)), 0.1], [*(base + V3(a * 0.5, 0.35, 0.3)), 0.09], [*(base + V3(a * 0.9, 0.7, 0.2)), 0.07], [*(base + V3(a * 1.0, 0.8, -0.1)), 0.04]], mix(c.f, rgb("#B2EBF2"), 0.4 * i), 14, 8)
    # feather crown
    for i in range(3):
        b = hc + V3(0.08 * (i - 1), 0.4, 0.0)
        k.cone("Fin", b, b + V3(0.25 * (i - 1), 0.5, 0.1), 0.07, mix(c.f, rgb("#B2EBF2"), 0.5), 6, bend=V3(0, 0, 0.1), rings=6)


def griffin(k, c, x):
    gold = rgb("#FFC107")
    white = rgb("#FFFFFF")
    l, cy, z0 = 2.6, 1.3, -1.3
    s = x.body
    hc = x.crown[0] - V3(0, 0.95 * 0.5, 0)
    # white eagle ruff around the neck
    for i in range(12):
        a = 2 * math.pi * i / 12
        d = V3(math.cos(a), math.sin(a), 0)
        b = hc + d * 0.4 + V3(0, 0, 0.25)
        k.cone("Body", b, b + d * 0.5 + V3(0, 0, 0.3), 0.17, white, 6, rings=3)
    # lion legs: front and hind with paws
    def leg(z, scale):
        def f(sx):
            top = V3(sx * 0.4, cy - 0.15, z)
            k.tube("Body", [[*top, 0.27 * scale], [*(top + V3(sx * 0.04, -0.4, -0.02)), 0.22], [sx * 0.42, 0.4, z - 0.04, 0.2]], shade(c.b, 0.96), 10, 12)
            k.ball("Body", V3(sx * 0.43, 0.3, z - 0.1), (0.5, 0.3, 0.7), rgb("#8D6E63"), seg=12, rows=6)
            for t in (-1, 0, 1):  # talons
                k.cone("Body", V3(sx * 0.43 + t * 0.12, 0.28, z - 0.4), V3(sx * 0.43 + t * 0.14, 0.12, z - 0.62), 0.05, IVORY, 5)

        return f

    limb(k, leg(z0 + l * 0.22, 1.0), "Leg")
    limb(k, leg(z0 + l * 0.78, 1.15), "Hind")
    # lion tail ending in a fin tuft
    t0 = s.at(0.97, 90)[0]
    keys = [[*t0, 0.1], [*(t0 + V3(0, 0.1, 0.4)), 0.09], [*(t0 + V3(0, 0.55, 0.8)), 0.08], [*(t0 + V3(0, 1.0, 0.7)), 0.07]]
    k.tube("Body", keys, c.b, 18, 8, side=V3(1, 0, 0))
    e = t0 + V3(0, 1.0, 0.7)
    k.fin("Fin", [e + V3(-0.1, 0, 0), e + V3(0.1, 0, 0)], [e + V3(-0.5, 0.5, 0.3), e + V3(0, 0.7, 0.35), e + V3(0.5, 0.5, 0.3)], 0.12, gold, rgb("#4DD0E1"), 3, 0.2)
    # gold armour: shoulder pads, back plates and a glowing breast gem
    for i in range(6):
        u = 0.22 + 0.12 * i
        p, nn = s.at(u, 90)
        k.plate("Fin", p, nn, V3(0, 0, 1), 0.3, 0.24, 0.07, rgb("#FFD54F") if i % 2 else gold, 6)
    for sx in (-1, 1):
        p, nn = s.at(0.28, 30 if sx > 0 else 150)
        k.plate("Fin", p, nn, V3(0, 0, 1), 0.34, 0.3, 0.08, gold, 6)
    p, nn = s.at(0.18, -70)
    k.ball("Glow", p + nn * 0.02, (0.34, 0.34, 0.14), c.a, nn, 10, 6, ao=False)
    k.plate("Fin", p + nn * 0.02, nn, UP, 0.33, 0.3, 0.05, gold, 6)


def plesio(k, c, x):
    cy = 1.45
    shell = shade(c.b, 0.9)
    k.ball("Body", V3(0, cy - 0.05, 0.2), (2.1, 1.3, 2.7), c.b, seg=20, rows=10)
    k.ball("Body", V3(0, cy - 0.3, 0.2), (1.8, 0.8, 2.4), c.belly, seg=16, rows=8)
    for zi in range(5):  # shell scutes over the back
        for xi in range(-1, 2):
            px, pz = 0.4 * xi + (0.2 if zi % 2 else 0), -0.75 + 0.4 * zi
            e = 1 - (px / 1.05) ** 2 - ((pz - 0.2) / 1.35) ** 2
            if e < 0.1:
                continue
            py = cy - 0.05 + 0.65 * math.sqrt(e)
            n = unit(V3(px / 1.05**2, 0.65 * math.sqrt(e) / 0.65**2, (pz - 0.2) / 1.35**2))
            k.plate("Body", V3(px, py, pz), n, Z, 0.24, 0.22, 0.06, shade(shell, 0.9 + 0.2 * ((xi + zi) % 2)), 6)

    def paddle(z, sz, ln, back):
        def f(sx):
            p = V3(sx * 0.95, cy - 0.35, z)
            out = V3(sx, -0.15, back)
            k.fin("Fin", [p + V3(0, 0, -sz), p + V3(0, 0.05, sz)], [p + unit(out) * ln * 0.7 + V3(0, -0.1, -sz * 0.6), p + unit(out) * ln + V3(0, -0.25, 0.1), p + unit(out) * ln * 0.55 + V3(0, -0.2, sz * 1.4)], 0.2, mix(c.b, c.f, 0.4), shade(c.f, 1.25), 5, 0.14)

        return f

    limb(k, paddle(-0.45, 0.4, 1.7, 0.3), "Leg")
    limb(k, paddle(0.95, 0.38, 1.5, 0.6), "Hind")
    for i in range(6):  # glowing crest up the neck
        q = V3(0, cy + 0.32, -1.9 + 0.2 * i + (0.0))
        k.crystal("Glow" if i % 2 == 0 else "Fin", q, V3(0, 1, 0.3), 0.42 - 0.03 * i, 0.08, c.a)


BATCH = [
    creature("ElephantFish", "quadruped", body="#9E9E9E", belly="#F5F5F5", fin="#78909C", accent="#FFD54F",
             features=["fins", "tailfin", "gills"], snout=None, ears=None, head=1.2, fat=1.1, legs=0.9,
             hoof="#616161", extra=elephant),
    creature("SeaLion", "quadruped", body="#E0A050", belly="#F6D79C", fin="#8D4A10", accent="#FFD54F",
             features=["pecs", "tailfin", "gills", "dorsal"], snout="cat", ears="round", head=1.1, hoof="#8D4A10",
             extra=sealion),
    creature("GorillaGrouper", "humanoid", body="#37474F", belly="#90A4AE", fin="#4F7A8C", accent="#FFD54F",
             iris="#FFD54F", lower="tail", bulky=1.5, crown=True, features=["dorsal", "tailfin", "gills", "crest"],
             extra=gorilla),
    creature("RoyalGriffin", "bird", body="#FFD54F", belly="#FFF8E1", fin="#FFFFFF", accent="#4DD0E1", iris="#FF6F00",
             beak="hook", beak_col="#FF8F00", crest=True, long=1.3, neck=0.35, features=["glowdots"], extra=griffin),
    creature("MammothFish", "quadruped", body="#8D6E63", belly="#FFF8E1", fin="#4E342E", accent="#FFD54F",
             features=["dorsal", "tailfin", "gills"], snout=None, ears=None, head=1.15, fat=1.15, legs=0.9,
             hoof="#4E342E", extra=mammoth),
    creature("SabertoothFish", "quadruped", body="#D7A060", belly="#FFF3E0", fin="#6D4C41", accent="#FFD54F",
             features=["fins", "tailfin", "gills"], snout="cat", ears="round", spots="#6D4C41", head=1.1, hoof="#6D4C41",
             extra=sabertooth),
    creature("DodoFish", "bird", body="#9E9E9E", belly="#E0E0E0", fin="#8D6E63", accent="#80DEEA", iris="#3A2A10",
             beak="hook", beak_col="#FFEB3B", crest=True, long=0.85, features=["tailfin", "gills"], extra=dodo),
    creature("Plesiosaur", "serpent", body="#4E7D5A", belly="#C5E1A5", fin="#2E7D52", accent="#B2FF59", iris="#FFEB3B",
             features=["tailfin", "glowdots"], head="snake", wiggle=0.2, thick=0.95, size=6.2, extra=plesio),
]

if __name__ == "__main__":
    run("replace_d", BATCH)
