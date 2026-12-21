"""Zone 11 Lost Atlantis creatures (roster.md): Greek myth with fish features."""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from creature_kit import DARK, TOOTH, UP, V3, creature, rgb, run, shade, unit  # noqa: E402
from mesh_kit import mix  # noqa: E402

GOLD = rgb("#FFD54F")
GOLD_D = rgb("#C79A1E")


def ring(k, part, ctr, ax, ay, r, tr, col, n=16):
    """Round band (torus-like tube) in the plane of ax and ay."""
    ctr, ax, ay = np.asarray(ctr, float), np.asarray(ax, float), np.asarray(ay, float)
    pts = [[*(ctr + ax * r * math.cos(t) + ay * r * math.sin(t)), tr] for t in np.linspace(0, 2 * math.pi * 1.02, n + 1)]
    k.tube(part, pts, col, n + 4, 6, ao=False)


def dog_head(k, c, ctr, f, hr, col, eye_col, ear_col, glow_eye=True):
    """A chunky dog head facing f (used by Cerberus and Scylla)."""
    ctr, f = np.asarray(ctr, float), unit(f)
    right = unit(np.cross(UP, f))
    up = np.cross(f, right)
    k.ball("Body", ctr, (hr * 2, hr * 1.85, hr * 2), col, f, 12, 7)
    k.ball("Body", ctr + f * hr * 0.95 - up * hr * 0.15, (hr * 1.0, hr * 0.8, hr * 1.1), shade(col, 1.25, 0.8), f, 10, 6)
    k.ball("Body", ctr + f * hr * 1.5 + up * hr * 0.08, (hr * 0.4, hr * 0.28, hr * 0.26), DARK, f, 10, 6, ao=False)
    for sx in (-1, 1):
        k.eyeball(ctr + f * hr * 0.58 + right * sx * hr * 0.5 + up * hr * 0.3, f + right * sx * 0.9, hr * 0.22, eye_col, glow_eye)
        base = ctr + right * sx * hr * 0.55 + up * hr * 0.75
        k.cone("Body", base, base + right * sx * hr * 0.25 + up * hr * 0.8 - f * hr * 0.15, hr * 0.32, ear_col, 8, flatx=0.55, rings=6)
        for j in (-0.28,):  # little fangs
            p = ctr + f * hr * 1.28 + right * (sx * hr * 0.3) - up * hr * 0.42 + f * hr * j * 0.1
            k.cone("Body", p, p - up * hr * 0.3, hr * 0.07, TOOTH, 5)


# ---------------------------------------------------------------- extras


def hippo_extra(k, c, x):
    """Mane of fin spikes down the neck and a gill-fin cheek."""
    cy, z0, hr = 1.4, -1.1, 0.68
    top = V3(0, cy + 0.3 + 0.55 * 0.6 + 0.35, z0 - hr * 0.45 - 0.15 + 0.35)
    low = V3(0, cy + 0.6, z0 + 0.45)
    for i in range(5):
        t = i / 4
        p = top + (low - top) * t
        k.cone("Fin", p, p + V3(0, 0.34 - 0.05 * t, 0.42), 0.12, c.f, 6, bend=V3(0, 0.06, 0.05), rings=6)
    # white sea-foam pearls on the chest
    for sx in (-1, 1):
        k.ball("Glow", V3(sx * 0.22, 1.45, -1.25), (0.14, 0.14, 0.14), c.a, ao=False)


def amphora_extra(k, c, x):
    """The Greek vase the octopus lives in, with two handles and a cream band."""
    vase = [[0, -1.0, 0, 0.45, 0.45], [0, -0.85, 0, 0.8, 0.8], [0, -0.35, 0, 1.18, 1.18], [0, 0.2, 0, 1.08, 1.08],
            [0, 0.65, 0, 0.7, 0.7], [0, 0.95, 0, 0.58, 0.58], [0, 1.08, 0, 0.74, 0.74]]
    k.tube("Fin", vase, c.f, 34, 22, side=V3(1, 0, 0))
    ring(k, "Fin", (0, -0.35, 0), V3(1, 0, 0), V3(0, 0, 1), 1.18, 0.11, c.a, 22)
    ring(k, "Fin", (0, -0.78, 0), V3(1, 0, 0), V3(0, 0, 1), 0.86, 0.08, c.a, 22)
    for sx in (-1, 1):
        k.tube("Fin", [[sx * 0.6, 0.8, 0, 0.13], [sx * 1.25, 0.8, 0, 0.13], [sx * 1.4, 0.3, 0, 0.13], [sx * 1.15, -0.1, 0, 0.13]], shade(c.f, 1.1), 18, 8)
    # chunky "meander" bumps on the band
    for i in range(10):
        a = i * math.tau / 10
        k.ball("Fin", V3(math.cos(a) * 1.2, -0.35, math.sin(a) * 1.2), (0.16, 0.16, 0.16), shade(c.a, 0.85), ao=False)


def siren_extra(k, c, x):
    """Golden lyre held at the chest, glowing strings."""
    z = -1.12
    g = GOLD
    for sx in (-1, 1):
        k.tube("Fin", [[sx * 0.1, 0.45, z, 0.07], [sx * 0.34, 0.55, z, 0.07], [sx * 0.44, 0.95, z, 0.07], [sx * 0.34, 1.3, z, 0.08], [sx * 0.26, 1.4, z, 0.11]], g, 18, 8)
    k.tube("Fin", [[-0.34, 1.32, z, 0.06], [0, 1.28, z, 0.06], [0.34, 1.32, z, 0.06]], g, 12, 8)
    k.ball("Fin", V3(0, 0.45, z), (0.3, 0.2, 0.2), GOLD_D, ao=False)
    for i in range(-2, 3):
        k.tube("Glow", [[i * 0.1, 0.55, z, 0.025], [i * 0.1, 1.28, z, 0.025]], c.a, 6, 5, ao=False)
    # music note puff above the head
    for j, (px, py) in enumerate([(0.55, 2.55), (0.9, 2.85)]):
        k.ball("Glow", V3(px, py, -0.9), (0.2, 0.16, 0.16), c.a, ao=False)
        k.tube("Glow", [[px + 0.08, py, -0.9, 0.025], [px + 0.08, py + 0.4, -0.9, 0.025]], c.a, 6, 5, ao=False)
    # flowing head plumes
    for i in range(3):
        base = V3(0, 1.3 + 0.55 + 0.45, -0.95 + 0.1 * i)
        k.cone("Fin", base, base + V3(0, 0.25, 0.4 + 0.18 * i), 0.1, c.f, 6, bend=V3(0, 0.1, 0.05), rings=6)


def cyclops_extra(k, c, x):
    """One huge forward eye with a heavy brow."""
    k.eyeball(V3(0, 1.45, -0.98), V3(0, 0.1, -1), 0.52, c.iris, False, shade(c.b, 0.7))
    k.tube("Body", [[-0.5, 2.0, -0.92, 0.07], [0, 2.1, -0.98, 0.09], [0.5, 2.0, -0.92, 0.07]], shade(c.b, 0.55), 14, 8)
    # glowing freckles along the cheek
    for sx in (-1, 1):
        for j in range(3):
            k.ball("Glow", V3(sx * (0.7 + 0.05 * j), 1.05 + 0.05 * j, -0.4 + 0.18 * j), (0.1, 0.1, 0.1), c.a, ao=False)


def minotaur_extra(k, c, x):
    """Bull head: horns, snout, ring, shark teeth; gold belt and cuffs."""
    hc, hr = V3(0, 3.08, -0.04), 0.58
    horn = rgb("#FFF1CC")
    for sx in (-1, 1):
        pts = [hc + V3(sx * 0.45, 0.4, 0.0), hc + V3(sx * 0.85, 0.5, 0.0), hc + V3(sx * 1.1, 0.85, -0.05), hc + V3(sx * 1.0, 1.25, -0.1)]
        k.tube("Fin", [[*p, 0.17 - 0.045 * i] for i, p in enumerate(pts)], lambda u, v, p: mix(horn, shade(horn, 0.7), u), 24, 9)
        k.ball("Body", hc + V3(sx * 0.65, 0.05, 0.1), (0.5, 0.2, 0.34), shade(c.b, 0.85), V3(sx, 0.3, 0), 12, 6)
    k.ball("Body", hc + V3(0, -0.16, -0.5), (0.62, 0.46, 0.5), shade(c.belly, 0.85, 0.7), V3(0, 0, -1), 14, 8)
    for sx in (-1, 1):
        k.ball("Body", hc + V3(sx * 0.12, -0.12, -0.78), (0.1, 0.14, 0.06), DARK, ao=False)
    ring(k, "Glow", hc + V3(0, -0.4, -0.7), V3(0, 1, 0), V3(0, 0, -1), 0.14, 0.035, c.a, 14)
    for i in range(7):  # shark teeth under the muzzle
        tx = (i - 3) * 0.075
        p = hc + V3(tx, -0.38, -0.62 + 0.012 * abs(i - 3) ** 2)
        k.cone("Body", p, p + V3(0, -0.15, 0), 0.035, TOOTH, 5)
    ring(k, "Fin", (0, 1.62, 0), V3(1, 0, 0), V3(0, 0, 1), 0.46, 0.09, GOLD, 22)
    k.ball("Glow", V3(0, 1.62, -0.48), (0.2, 0.2, 0.1), c.a, ao=False)
    for sx in (-1, 1):
        ring(k, "Fin", (sx * 0.75 * 1.0, 1.86, -0.12), V3(0, 1, 0), V3(0, 0, 1), 0.2, 0.06, GOLD, 12)


def cerberus_extra(k, c, x):
    """Two more dog heads, collars, red eyes."""
    hr = 0.68
    hc = V3(0, 1.7, -1.1 - hr * 0.45)
    for sx in (-1, 1):
        ctr = hc + V3(sx * hr * 1.45, -0.03, 0.18)
        f = V3(sx * 0.4, -0.02, -1)
        k.tube("Body", [[sx * 0.45, 1.5, -0.55, 0.42], [*(hc + V3(sx * hr * 0.9, -0.2, 0.4)), 0.38], [*(ctr + V3(0, -0.1, 0.35)), 0.34]], c.b, 14, 14)
        dog_head(k, c, ctr, f, hr * 0.82, c.b, c.iris, shade(c.b, 0.85))
        for i in range(3):
            p = ctr + V3(0, hr * 0.7, 0.05 + 0.1 * (i - 1))
            k.cone("Fin", p, p + V3(0, 0.3, 0.3 + 0.1 * i), 0.09, c.f, 6, rings=6)
        ring(k, "Fin", ctr + V3(0, -0.2, 0.4), V3(1, 0, 0), V3(0, 0, 1), 0.34, 0.07, GOLD, 14)
    ring(k, "Fin", hc + V3(0, -0.28, 0.5), V3(1, 0, 0), V3(0, 0, 1), 0.4, 0.08, GOLD, 14)
    for i in range(3):
        p = hc + V3(0, hr * 0.8, 0.05 + 0.1 * (i - 1))
        k.cone("Fin", p, p + V3(0, 0.34, 0.35 + 0.1 * i), 0.1, c.f, 6, rings=6)
    # fire embers on the fur
    for sx in (-1, 1):
        k.ball("Glow", V3(sx * 0.25, 1.3, -1.0), (0.12, 0.12, 0.12), c.a, ao=False)


def scylla_extra(k, c, x):
    """Three dog heads on stalks around the crown, gold collars."""
    for q in (-40, 220, 90):
        a = math.radians(q)
        d = V3(math.cos(a), 0, math.sin(a))
        pts = [d * 0.35 + V3(0, 2.1, 0), d * 0.8 + V3(0, 2.35, 0), d * 1.1 + V3(0, 2.8, 0)]
        k.tube("Body", [[*p, r] for p, r in zip(pts, (0.34, 0.28, 0.24))], shade(c.b, 1.05), 16, 12)
        ctr = d * 1.2 + V3(0, 3.05, 0)
        dog_head(k, c, ctr, d * 0.9 + V3(0, 0.12, 0), 0.4, shade(c.b, 1.12), c.iris, c.f)
        ring(k, "Glow", d * 0.95 + V3(0, 2.62, 0), V3(-d[2], 0, d[0]), V3(0, 1, 0), 0.26, 0.05, c.a, 12)


def triton_extra(k, c, x):
    """Golden trident, halo, shoulder shells."""
    hx = 0.95 * 1.2
    gold = rgb("#FFC83A")
    k.tube("Fin", [[hx, 0.9, -0.2, 0.065], [hx, 2.6, -0.2, 0.065], [hx, 3.75, -0.2, 0.07]], gold, 20, 10)
    k.ball("Fin", V3(hx, 1.55, -0.2), (0.2, 0.26, 0.2), GOLD_D, ao=False)
    k.ball("Fin", V3(hx, 3.8, -0.2), (0.24, 0.1, 0.24), gold, ao=False)
    k.cone("Glow", V3(hx, 3.8, -0.2), V3(hx, 4.5, -0.2), 0.09, c.a, 8, rings=5)
    for sx in (-1, 1):
        k.tube("Fin", [[hx, 3.8, -0.2, 0.06], [hx + sx * 0.33, 3.85, -0.2, 0.06], [hx + sx * 0.38, 4.15, -0.2, 0.055]], gold, 14, 8)
        k.cone("Glow", V3(hx + sx * 0.38, 4.1, -0.2), V3(hx + sx * 0.38, 4.5, -0.2), 0.08, c.a, 8, rings=5)
    ring(k, "Glow", (0, 3.1, 0.55), V3(1, 0, 0), V3(0, 1, 0), 1.05, 0.05, c.a, 28)
    for sx in (-1, 1):
        k.ball("Fin", V3(sx * 0.62, 2.45, 0), (0.46, 0.3, 0.46), gold, V3(sx, 0.6, 0), 12, 7)
        k.ball("Glow", V3(sx * 0.7, 2.55, -0.1), (0.14, 0.14, 0.14), c.a, ao=False)
    ring(k, "Fin", (0, 1.6, 0), V3(1, 0, 0), V3(0, 0, 1), 0.46, 0.08, gold, 22)
    k.ball("Glow", V3(0, 2.1, -0.46), (0.2, 0.2, 0.1), c.a, ao=False)


BATCH = [
    creature("HippocampusFoal", "quadruped", body="#4DD0E1", belly="#E8FBFF", fin="#00838F", accent="#FFFFFF", iris="#12404A",
             features=["tailfin", "dorsal", "pecs", "gills"], snout="horse", ears="point", neck=0.6, hoof="#00838F",
             extra=hippo_extra),
    creature("AmphoraOctopus", "tentacled", body="#FF8A65", belly="#FFD9C4", fin="#BF360C", accent="#FFF3E0", iris="#3A2010",
             arms=6, extra=amphora_extra),
    creature("SirenBird", "bird", body="#F8BBD0", belly="#FFF1F5", fin="#AD1457", accent="#FFD54F", iris="#7A1E4E",
             features=["tailfin", "pecs", "gills"], beak="short", beak_col="#FFD54F", crest=True, extra=siren_extra),
    creature("CyclopsFish", "fish", body="#8BC34A", belly="#F1F8D8", fin="#33691E", accent="#FFFFFF", iris="#FFB300",
             features=["scales", "gills"], tall=1.15, wide=1.25, lips="big", eye=0.05, extra=cyclops_extra),
    creature("MinotaurShark", "humanoid", body="#6D4C41", belly="#A1887F", fin="#546E7A", accent="#FFD54F", iris="#FFB300",
             lower="tail", bulky=1.2, features=["tailfin", "dorsal", "pecs"], extra=minotaur_extra),
    creature("Cerberus", "quadruped", body="#2B2B33", belly="#5A4A55", fin="#FFD54F", accent="#FF1744", iris="#FF1744",
             features=["tailfin", "crest", "pecs"], snout="dog", ears="point", hoof="#FFD54F", extra=cerberus_extra),
    creature("Scylla", "tentacled", body="#00897B", belly="#80CBC4", fin="#004D40", accent="#FFD54F", iris="#FFD54F",
             arms=4, maw=True, extra=scylla_extra),
    creature("TritonKing", "humanoid", body="#FFD54F", belly="#FFF1B8", fin="#E0F7FA", accent="#4DD0E1", iris="#1565C0",
             lower="tail", bulky=1.2, crown=True, hair="#E0F7FA", features=["tailfin", "gills", "glowdots"], extra=triton_extra),
]

if __name__ == "__main__":
    run("zone11", BATCH)
