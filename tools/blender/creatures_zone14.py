"""Zone 14 Thunder Fjord creatures (roster.md)."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from creature_kit import creature, run  # noqa: E402
from animals_reef import limb, pair  # noqa: E402
from mesh_kit import UP, V3, mix, rgb, shade  # noqa: E402


def bolt(k, x, c, u, ang, n=3, w=0.12, col=None):
    """Zigzag lightning on the body surface (Glow)."""
    path = [(u + 0.045 * i, ang + (16 if i % 2 else -16)) for i in range(n * 2)]
    k.line("Glow", x.body, path, w, col if col is not None else c.a, 5, 12)


def puffin(k, c, x):
    bolt(k, x, c, 0.12, 60, 3, 0.07, rgb("#FFEB3B"))
    bolt(k, x, c, 0.2, 90, 3, 0.07, rgb("#FFEB3B"))
    for sx in (-1, 1):  # white face patch
        p, n = x.head.at(0.32, 0 if sx > 0 else 180)
        k.ball("Body", p + n * 0.02, (0.34, 0.3, 0.1), rgb("#FFFFFF"), n, 12, 6)


def goat(k, c, x):
    r = x.r
    p, n = x.head.at(0.9, -90)  # chin beard as a fin
    k.fin("Fin", [p + V3(-0.12, 0, 0), p + V3(0.12, 0, 0)], [p + V3(-0.18, -0.45, 0.1), p + V3(0, -0.6, 0.12), p + V3(0.18, -0.45, 0.1)], 0.1, c.f, c.a, 3, 0.15)
    for sx in (-1, 1):  # spark on each horn
        k.crystal("Glow", x.crown[0] + V3(sx * 0.3, -0.05, 0.1), V3(sx * 0.5, 1, 0), 0.4, 0.09, c.a)
    bolt(k, x, c, 0.4, 70, 3, 0.09)


def raven(k, c, x):
    for i, (u, a) in enumerate([(0.3, 55), (0.5, 60), (0.38, 125), (0.55, 120)]):
        p, n = x.body.at(u, a)
        k.plate("Glow", p, n, UP, 0.14, 0.1, 0.04, c.a, 4)
    p = x.crown[0]
    for sx in (-1, 1):
        k.cone("Fin", p + V3(sx * 0.18, -0.1, 0.1), p + V3(sx * 0.3, 0.25, 0.4), 0.07, c.f, 5)


def sleipnir(k, c, x):
    h, cy = 1.08, 1.4
    z0 = -1.1
    foot = cy - 0.55 * h - 0.32
    hoof = rgb("#37474F")

    def pairleg(z):
        def f(sx):
            top = V3(sx * 0.34 * h, cy - 0.25 * h, z)
            k.tube("Body", [[*top, 0.24 * h], [*(top + V3(sx * 0.02, -0.3 * h, 0)), 0.22 * h], [sx * 0.36 * h, foot + 0.12, z, 0.21 * h]], shade(c.b, 0.92), 10, 12)
            k.ball("Body", V3(sx * 0.36 * h, foot + 0.07, z - 0.03), (0.48 * h, 0.25 * h, 0.52 * h), hoof, seg=12, rows=6)

        return f

    limb(k, pairleg(z0 + 2.2 * 0.42), "Leg")
    limb(k, pairleg(z0 + 2.2 * 0.6), "Hind")
    p, n = x.body.at(0.2, 90)  # glowing rune on the flank
    bolt(k, x, c, 0.4, 25, 3, 0.1)
    for j in range(5):  # mane flames
        q, nn = x.body.at(0.02 + 0.06 * j, 90)
        k.crystal("Glow", q + V3(0, 0.3, -0.2 * (1 - j / 5)), V3(0, 1, -0.5), 0.4, 0.09, c.a)


def valkyrie(k, c, x):
    cy = 2.45
    for sx in (-1, 1):
        pass

    def wing(sx):
        sh = V3(sx * 0.3, cy, 0.3)
        tips = [V3(sx * 1.7, cy + 1.2, 0.5), V3(sx * 2.0, cy + 0.6, 0.9), V3(sx * 1.5, cy - 0.1, 1.1)]
        k.fin("Fin", [sh, sh + V3(0, -0.4, 0.2)], tips, 0.12, rgb("#FFFFFF"), c.f, 4, 0.3)

    limb(k, wing, "Wing")
    hc = V3(0, 3.08, -0.04)
    for sx in (-1, 1):  # small helm wings
        k.fin("Fin", [hc + V3(sx * 0.55, 0.2, 0), hc + V3(sx * 0.5, 0.05, 0.1)], [hc + V3(sx * 1.05, 0.7, 0.05), hc + V3(sx * 1.2, 0.35, 0.1)], 0.07, c.f, rgb("#FFFFFF"), 2, 0.2)
    k.ball("Fin", hc + V3(0, 0.38, -0.05), (1.25, 0.5, 1.2), rgb("#90A4AE"), seg=16, rows=8)
    # shield-like chest plate
    k.ball("Fin", V3(0, 2.25, -0.38), (0.7, 0.55, 0.12), c.a, V3(0, 0, -1), 14, 6)
    k.ball("Glow", V3(0, 2.25, -0.46), (0.28, 0.28, 0.06), c.f, V3(0, 0, -1), 10, 5)


def fenrir(k, c, x):
    cy, l = 1.4, 2.2 * 1.1
    z0 = -l / 2
    for i in range(9):  # chain collar
        a = i / 9 * 2 * math.pi
        p = V3(math.cos(a) * 0.5, cy + 0.12 + math.sin(a) * 0.48, z0 + 0.35)
        k.ball("Body", p, (0.17, 0.17, 0.12), rgb("#90A4AE") if i % 2 else rgb("#546E7A"), seg=8, rows=5)
    # chain dangling
    for i in range(4):
        k.ball("Body", V3(0.05 * i, cy - 0.45 - 0.25 * i, z0 + 0.1 - 0.12 * i), (0.18, 0.18, 0.12), rgb("#78909C"), seg=8, rows=5)
    bolt(k, x, c, 0.35, 40, 3, 0.1)
    bolt(k, x, c, 0.5, 140, 3, 0.1)
    # glowing fangs
    m = x.mouth[0]
    for sx in (-1, 1):
        k.cone("Glow", m + V3(sx * 0.25, 0.12, 0.05), m + V3(sx * 0.27, -0.12, 0.0), 0.07, rgb("#FFFFFF"), 5)


def roc(k, c, x):
    cy = 1.3

    def wing(sx):
        sh = V3(sx * 0.4, cy + 0.4, -0.3)
        tips = [V3(sx * 2.8, cy + 1.6, -0.6), V3(sx * 3.6, cy + 0.9, 0.3), V3(sx * 3.0, cy + 0.1, 1.0), V3(sx * 1.8, cy - 0.1, 1.3)]
        k.fin("Fin", [sh, sh + V3(0, -0.1, 1.0)], tips, 0.14, c.b, c.f, 4, 0.3)
        for i, t in enumerate(tips[:3]):  # lightning feather tips
            k.crystal("Glow", t, V3(sx * 0.5, 0.1, 0.5 + 0.2 * i), 0.55, 0.12, c.a)

    limb(k, wing, "Wing")
    bolt(k, x, c, 0.3, 90, 4, 0.12)
    bolt(k, x, c, 0.35, 40, 3, 0.1)
    p = x.crown[0]
    for i in range(3):
        k.crystal("Glow", p + V3(0, 0.0, 0.1 * i), V3(0, 1, 0.5 + 0.4 * i), 0.55 - 0.08 * i, 0.1, c.a)


def jormungandr(k, c, x):
    # glowing rune rings round the body
    for u in (0.2, 0.3, 0.4, 0.5, 0.6, 0.7):
        k.line("Glow", x.body, [(u, a) for a in (-20, 20, 60, 100, 140, 180, 220)], 0.075, c.a, 6, 18)
    # golden belly plates
    k.line("Glow", x.body, [(0.12 + 0.05 * i, -90) for i in range(14)], 0.06, rgb("#FFD54F"), 5, 28)
    # a tail that curls up toward the jaw (biting its tail)
    e, d, _ = x.tail
    k.tube("Body", [[*e, 0.1], [*(e + V3(0, 0.4, 0.3)), 0.08], [*(e + V3(0, 0.9, 0.2)), 0.06]], c.b, 10, 8)
    p = x.crown[0]
    for i in range(4):
        k.crystal("Glow", p + V3(0, 0.05, 0.25 * i), V3(0, 1, 0.3), 0.5 - 0.07 * i, 0.1, c.a)


BATCH = [
    creature("StormPuffin", "bird", body="#263238", belly="#FFFFFF", fin="#FF7043", accent="#FFEB3B", iris="#FFFFFF",
             beak="short", beak_col="#FF7043", features=["pecs", "tailfin", "glowdots"], extra=puffin),
    creature("ThunderGoat", "quadruped", body="#9E9E9E", belly="#E0E0E0", fin="#64B5F6", accent="#64B5F6", iris="#FFC107",
             snout="dog", ears="point", horns="ram", horn_col="#64B5F6", tail="tuft", hoof="#424242",
             features=["tailfin", "pecs", "whiskers"], extra=goat),
    creature("RuneRaven", "bird", body="#212121", belly="#424242", fin="#40C4FF", accent="#40C4FF", iris="#40C4FF",
             beak="hook", beak_col="#616161", crest=True, features=["pecs", "tailfin"], extra=raven),
    creature("Sleipnir", "quadruped", body="#ECEFF1", belly="#FFFFFF", fin="#64B5F6", accent="#64B5F6", iris="#37474F",
             snout="horse", ears="point", tail="fluffy", neck=0.6, long=1.1, hoof="#37474F",
             features=["dorsal", "tailfin", "pecs"], extra=sleipnir),
    creature("Valkyrie", "humanoid", body="#CFD8DC", belly="#ECEFF1", fin="#FFD54F", accent="#1565C0", iris="#1565C0",
             hair="#FFD54F", lower="tail", features=["gills", "tailfin"], extra=valkyrie),
    creature("Fenrir", "quadruped", body="#37474F", belly="#78909C", fin="#40C4FF", accent="#40C4FF", iris="#40C4FF",
             snout="dog", ears="point", tail="fluffy", fat=1.15, long=1.1, head=1.2, hoof="#212121",
             features=["dorsal", "tailfin", "glowdots", "crest"], extra=fenrir, size=4.2),
    creature("StormRoc", "bird", body="#455A64", belly="#90A4AE", fin="#1565C0", accent="#FFEB3B", iris="#FFEB3B",
             beak="hook", beak_col="#FFEB3B", crest=True, long=1.3, neck=0.3, size=5.2,
             features=["pecs", "tailfin", "glowdots", "crest"], extra=roc),
    creature("Jormungandr", "serpent", body="#1B5E20", belly="#9CCC65", fin="#40C4FF", accent="#40C4FF", iris="#FFD54F",
             head="dragon", thick=1.35, size=7.0, features=["frills", "crest", "glowdots", "horn"], extra=jormungandr),
]

if __name__ == "__main__":
    run("zone14", BATCH)
