"""Replacement creatures for zones 1 and 2 (roster.md, status replace-new)."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from animals_reef import pair  # noqa: E402
from creature_kit import UP, V3, Z, creature, mix, rgb, run, shade, unit  # noqa: E402

RAINBOW = ["#FF6FA8", "#FF9A4D", "#FFE45C", "#6EE7A0", "#6EC6FF", "#B388FF"]


def ridge(k, pts, cols, lift, back, thick=0.2, part="Fin"):
    """A mane or tail ridge: one fin per color along the path pts (top of the body, front to back)."""
    n = len(cols)
    for i in range(n):
        a = pts[round(i * (len(pts) - 1) / n)]
        b = pts[round((i + 0.5) * (len(pts) - 1) / n)]
        c = pts[min(round((i + 1) * (len(pts) - 1) / n), len(pts) - 1)]
        wob = 0.12 * math.sin(i * 1.7)
        tips = [a + UP * lift * 0.8 + Z * back * 0.5, b + UP * lift * (1.0 + wob) + Z * back, c + UP * lift * 0.7 + Z * back * 1.2]
        col = rgb(cols[i])
        k.fin(part, [a, b, c], tips, thick, col, shade(col, 1.15), 3, 0.2)


def spots(k, s, col, n, u0, u1, size, seed_angles=(10, 60, 110)):
    for i in range(n):
        u, q = u0 + (u1 - u0) * k.r.random(), -10 + 100 * k.r.random()
        p, nn = s.at(u, q if i % 2 else 180 - q)
        r = size * (0.7 + 0.6 * k.r.random())
        k.ball("Body", p, (r * 1.3, r, 0.08), col, nn, 12, 5)


# ---------------------------------------------------------------- zone 1


def cluck_extra(k, c, x):
    p, d = x.mouth
    k.ball("Body", p + V3(0, -0.2, 0.3), (0.2, 0.34, 0.2), rgb("#FF3B30"), seg=10, rows=6)  # wattle
    pair(lambda sx: k.ball("Body", p + V3(sx * 0.26, 0.28, 0.5), (0.2, 0.14, 0.04), rgb("#FF8A7A"), seg=8, rows=5, ao=False))  # cheeks


def moo_shark_extra(k, c, x):
    spots(k, x.body, rgb("#1A1A1A"), 11, 0.28, 0.85, 0.32)
    p, d = x.mouth
    k.ball("Body", p + V3(0, 0.02, -0.02), (0.62, 0.3, 0.4), rgb("#FFB3C6"), seg=14, rows=7)  # pink snout
    pair(lambda sx: k.ball("Body", p + V3(sx * 0.12, 0.08, -0.2), (0.07, 0.07, 0.05), rgb("#C2185B"), ao=False))
    cr, _ = x.crown
    pair(lambda sx: k.cone("Fin", cr + V3(sx * 0.26, 0.0, 0.1), cr + V3(sx * 0.4, 0.4, 0.0), 0.12, rgb("#FFF1CC"), 8, bend=V3(sx * 0.05, 0, 0), rings=6))


def unicorn_extra(k, c, x):
    cr, _ = x.crown
    # gold horn
    base = cr + V3(0, -0.02, -0.38)
    k.crystal("Glow", base, unit(V3(0, 0.55, -1.0)), 1.15, 0.15, rgb("#FFD54F"))
    # rainbow mane down the neck and back
    s = x.body
    pts = [cr + V3(0, -0.12, 0.28), cr + V3(0, -0.3, 0.55)] + [s.at(u, 90)[0] for u in (0.06, 0.16, 0.28, 0.4, 0.52)]
    ridge(k, pts, RAINBOW, 0.55, 0.35, 0.22)
    # rainbow tail tuft over the fish tail root
    p, d, sz = x.tail
    for i, col in enumerate(RAINBOW[:4]):
        k.ball("Fin", p + V3(0, 0.1 * (i - 1.5), -0.1 + 0.05 * i), (0.14, 0.14, 0.14), rgb(col), seg=6, rows=4, ao=False)


# ---------------------------------------------------------------- zone 2


def calf_extra(k, c, x):
    s = x.body
    # bell on a pink collar under the neck
    cr, _ = x.crown
    chest = cr + V3(0, -1.0, 0.45)
    k.tube("Body", [[*(chest + V3(sx * 0.62, 0.3 - abs(sx) * 0.18, 0.0)), 0.06] for sx in (-1, -0.5, 0, 0.5, 1)], rgb("#FF5F8A"), 14, 6, ao=False)
    k.ball("Body", chest + V3(0, -0.3, 0.0), (0.34, 0.34, 0.34), rgb("#FFD54F"), seg=10, rows=6)
    k.ball("Body", chest + V3(0, -0.45, -0.03), (0.1, 0.1, 0.1), shade(rgb("#FFD54F"), 0.5), seg=6, rows=4, ao=False)


def sheep_extra(k, c, x):
    s = x.body
    wool, wool2 = rgb("#FFFFFF"), rgb("#EDEDE6")
    # fluffy wool all over the back
    for i in range(28):
        u, q = 0.28 + 0.6 * k.r.random(), 10 + 160 * k.r.random()
        if q > 130 and k.r.random() < 0.5:
            continue
        p, nn = s.at(u, q)
        r = 0.46 + 0.22 * k.r.random()
        k.ball("Body", p + nn * 0.12, (r, r * 0.95, r), mix(wool, wool2, k.r.random()), seg=9, rows=5)
    # dark sheep face on the front of the head
    p, d = x.mouth
    k.ball("Body", p + V3(0, 0.05, 0.42), (0.74, 0.62, 0.9), rgb("#2E2A2A"), seg=14, rows=8)
    k.ball("Body", p + V3(0, -0.12, 0.08), (0.34, 0.2, 0.46), rgb("#4A4242"), seg=10, rows=6)  # muzzle
    pair(lambda sx: k.ball("Body", p + V3(sx * 0.42, 0.18, 0.62), (0.5, 0.16, 0.3), rgb("#2E2A2A"), V3(sx, 0.3, 0.1), 10, 6))  # ears
    k.ball("Body", p + V3(0, 0.55, 0.62), (0.62, 0.42, 0.62), wool, seg=10, rows=6)  # head tuft
    # two big teeth: barracuda grin
    pair(lambda sx: k.cone("Body", p + V3(sx * 0.1, -0.2, 0.1), p + V3(sx * 0.1, -0.4, 0.02), 0.045, rgb("#FFF6E0"), 5))
    # woolly tail pom
    t, _, sz = x.tail
    k.ball("Body", t + V3(0, 0, -0.1), (0.42, 0.42, 0.42), wool, seg=8, rows=5)


def kelpie_extra(k, c, x):
    cr, _ = x.crown
    s = x.body
    pts = [cr + V3(0, -0.1, 0.25), cr + V3(0, -0.3, 0.55)] + [s.at(u, 90)[0] for u in (0.06, 0.16, 0.28, 0.4, 0.5)]
    # kelp ribbons: green and gold fins in a row, with a glow tuft
    ridge(k, pts, ["#2E7D32", "#43A047", "#FFD54F", "#2E7D32", "#66BB6A", "#FFD54F"], 0.7, 0.4, 0.2)
    for i in (0, 2, 4):
        p = pts[i + 1]
        k.ball("Glow", p + UP * 0.1, (0.2, 0.2, 0.2), rgb("#A5FFD0"), seg=8, rows=5, ao=False)
    # webbed gold fin on the front legs
    pair(lambda sx: k.ball("Fin", V3(sx * 0.46, 0.64, -0.6), (0.28, 0.5, 0.55), rgb("#FFD54F"), V3(sx, 0.3, 0), 10, 6))


def stag_extra(k, c, x):
    cr, _ = x.crown
    hr = 0.68 * c.o.get("head", 1)
    col = c.a
    leaf = rgb("#7CE8A0")
    for sx in (-1, 1):
        base = cr + V3(sx * 0.3, -0.06, 0.25)
        beam = [base, base + V3(sx * 0.25, 0.4, -0.12), base + V3(sx * 0.5, 0.78, -0.08), base + V3(sx * 0.56, 1.1, -0.2)]
        k.tube("Glow", [[*p, 0.11 * (1 - 0.5 * i / 3)] for i, p in enumerate(beam)], col, 20, 8, ao=False)
        for i, (j, out) in enumerate([(1, 0.5), (2, 0.55)]):
            tip = beam[j] + V3(sx * out, 0.6, -0.55 if i == 0 else 0.35)
            k.tube("Glow", [[*beam[j], 0.08], [*mix(beam[j], tip, 0.5), 0.065], [*tip, 0.03]], col, 12, 6, ao=False)
            k.ball("Fin", tip + UP * 0.05, (0.24, 0.12, 0.34), leaf, seg=8, rows=5, ao=False)  # kelp leaf
        k.ball("Fin", beam[3] + UP * 0.1, (0.24, 0.12, 0.34), leaf, seg=8, rows=5, ao=False)
    # kelp ribbons on the shoulders
    s = x.body
    pts = [s.at(u, 90)[0] for u in (0.08, 0.2, 0.32, 0.46)]
    ridge(k, pts, ["#7CE8A0", "#66FFCC", "#7CE8A0"], 0.4, 0.3, 0.16)


BATCH = [
    creature("Piggyfin", "quadruped", body="#FFB3C6", belly="#FFE3EE", fin="#FF6F91", accent="#FF8FAB", iris="#3A2A10",
             features=["tailfin", "pecs", "gills"], snout="pig", ears="flop", fat=1.12, head=1.1),
    creature("Cluckfish", "bird", body="#FFFFFF", belly="#FFF3E0", fin="#FFC107", accent="#FF3B30", iris="#3A2A10",
             features=["tailfin", "gills"], beak="short", beak_col="#FFB300", crest=True, long=0.9, extra=cluck_extra),
    creature("MooShark", "fish", body="#FFFFFF", belly="#FFE9F0", fin="#FFB3C6", accent="#1A1A1A", iris="#1A1A1A",
             features=["dorsal", "pecs", "tailfin", "gills"], long=1.4, tall=1.05, lips="big", extra=moo_shark_extra),
    creature("SeaUnicorn", "quadruped", body="#FFFFFF", belly="#F4EEFF", fin="#80E0FF", accent="#FF80DF", iris="#7A4DFF",
             features=["tailfin", "gills", "glowdots"], snout="horse", ears="point", neck=0.45, head=0.95, legs=1.2,
             hoof="#FFD54F", extra=unicorn_extra),
    creature("Moofish", "quadruped", body="#FFFFFF", belly="#FFE3EE", fin="#FFB3C6", accent="#1A1A1A", iris="#3A2A10",
             features=["tailfin", "pecs", "gills"], snout="cow", ears="flop", horns="cow", spots="#1A1A1A", hoof="#5A4636",
             fat=1.05, head=1.1, extra=calf_extra),
    creature("Baaracuda", "fish", body="#C9D2D8", belly="#F2F5F7", fin="#BDBDBD", accent="#2A2A2A", iris="#FFD54F",
             features=["dorsal", "pecs", "tailfin"], long=1.7, tall=0.95, wide=1.0, lips="big", extra=sheep_extra),
    creature("Kelpie", "quadruped", body="#2E7D32", belly="#A5D6A7", fin="#FFD54F", accent="#A5D6A7", iris="#E6FFB0",
             features=["tailfin", "gills", "glowdots"], snout="horse", ears="point", neck=0.55, long=1.1, legs=1.15,
             hoof="#FFD54F", extra=kelpie_extra),
    creature("SpiritStag", "quadruped", body="#E8FFF0", belly="#F7FFFB", fin="#FFD54F", accent="#66FFCC", iris="#2E9E7E",
             features=["tailfin", "glowdots", "gills"], snout="horse", ears="point", neck=0.7, legs=1.35, head=0.9,
             hoof="#66FFCC", extra=stag_extra),
]

if __name__ == "__main__":
    run("replace_a", BATCH)
