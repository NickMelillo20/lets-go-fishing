"""Zone 13 Dragon Trench creatures (roster.md)."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from creature_kit import creature, run  # noqa: E402
from mesh_kit import rgb  # noqa: E402

UP = np.array([0.0, 1.0, 0.0])


def hatch_shell(k, c, x):
    """Cream egg-shell rim around the baby's lower body."""
    cream = rgb("#FFF3D6")
    for i, a in enumerate(range(-165, -10, 22)):
        p, n = x.body.at(0.5, a)
        h = x.r * (1.2 if i % 2 else 1.8)
        b = p + n * 0.9 * x.r
        k.cone("Body", b, b + UP * h, 0.5 * x.r, cream, seg=5)


def lindworm_legs(k, c, x):
    """Two stubby front legs."""
    for sg, a in ((1, -15), (-1, -165)):
        p, n = x.body.at(0.3, a)
        k.tag = "Leg"
        k.ball("Body", p + n * 0.8 * x.r, (1.0 * x.r, 1.6 * x.r, 1.0 * x.r), c.b)
        k.ball("Fin", p + n * 1.5 * x.r + np.array([0, 0, -0.3 * x.r]), (1.0 * x.r, 0.5 * x.r, 1.4 * x.r), c.f)
        k.tag = None


def quetzal_feathers(k, c, x):
    """Rainbow feather crest down the back."""
    cols = ["#FF1744", "#FF9100", "#FFEA00", "#00E676", "#00B0FF", "#D500F9"]
    for i in range(12):
        p, n = x.body.at(0.3 + i * 0.055, 90)
        k.crystal("Fin", p, n * 0.8 + UP * 0.6, 1.1 * x.r, 0.22 * x.r, rgb(cols[i % 6]))
    p, n = x.head.at(0.3, 90)
    for j in range(3):
        k.crystal("Fin", p, np.array([0, 0.7, 0.5 + 0.3 * j]), 1.4 * x.r, 0.25 * x.r, rgb(cols[j * 2]))


def hydra_heads(k, c, x):
    """Four more necks and heads around the main one."""
    p0, d0 = x.crown
    r = x.r
    for i, sx in enumerate((-2.4, 2.4, -1.2, 1.2)):
        h = 3.2 + 0.8 * (i // 2)
        keys = [[p0[0], p0[1] - 0.5 * r, p0[2], 0.7 * r],
                [p0[0] + sx * 0.5 * r, p0[1] + h * 0.5 * r, p0[2] + 0.3 * r * sx, 0.6 * r],
                [p0[0] + sx * 1.1 * r, p0[1] + h * r, p0[2] - 0.5 * r, 0.5 * r]]
        k.tube("Body", keys, c.b, rings=14, seg=8)
        hp = np.array(keys[-1][:3]) + np.array([0, 0.1 * r, -0.2 * r])
        k.ball("Body", hp, (1.5 * r, 1.1 * r, 2.0 * r), c.b)
        k.crystal("Fin", hp + np.array([0, 0.3 * r, 0.1 * r]), UP + np.array([0, 0, 0.6]), 0.8 * r, 0.16 * r, c.f)
        for e in (-1, 1):
            k.eyeball(hp + np.array([e * 0.6 * r, 0.25 * r, -0.7 * r]), np.array([e * 0.5, 0.2, -1.0]), 0.3 * r, c.iris, glow=True)


def halo(k, c, x):
    """Golden halo over the king."""
    p, _ = x.crown
    r = x.r
    for i in range(10):
        a = i / 10 * 6.2832
        k.ball("Glow", p + np.array([np.cos(a) * 1.0 * r, 1.0 * r, np.sin(a) * 1.0 * r]), (0.5 * r,) * 3, c.a, seg=6, rows=4)


BATCH = [
    creature("DragonHatchling", "dragon", body="#66BB6A", belly="#FFF59D", fin="#2E7D32", accent="#FFF59D", iris="#FFB300",
             features=["tailfin", "pecs"], extra=hatch_shell, size=4.2),
    creature("WyrmlingKoi", "fish", body="#FF7043", belly="#FFFFFF", fin="#FFD54F", accent="#FFE082", iris="#3A2A10",
             features=["whiskers", "horn", "scales"], size=3.4),
    creature("Lindworm", "serpent", body="#8D6E63", belly="#FFD54F", fin="#3E2723", accent="#FFD54F", iris="#FFD54F",
             features=["frills", "scales"], head="dragon", extra=lindworm_legs),
    creature("SeaWyvern", "dragon", body="#26A69A", belly="#B2DFDB", fin="#004D40", accent="#B2DFDB", iris="#FFEB3B",
             features=["tailfin", "fins", "gills"], legs=0.7),
    creature("Quetzalcoatl", "serpent", body="#00C853", belly="#FFEB3B", fin="#D50000", accent="#FFEB3B", iris="#D50000",
             features=["pecs", "scales"], head="dragon", extra=quetzal_feathers),
    creature("Hydra", "serpent", body="#2E7D32", belly="#C6FF00", fin="#1B5E20", accent="#C6FF00", iris="#C6FF00",
             features=["crest", "fins"], head="snake", extra=hydra_heads, size=6.0),
    creature("ElderSeaDragon", "dragon", body="#1565C0", belly="#90CAF9", fin="#0D47A1", accent="#FFD54F", iris="#FFD54F",
             features=["tailfin", "fins", "whiskers", "horn", "glowdots"], size=6.6),
    creature("Bahamut", "dragon", body="#FFD54F", belly="#FFFFFF", fin="#FF6F00", accent="#FFFFFF", iris="#FF6F00",
             features=["tailfin", "fins", "horn"], extra=halo, size=7.0),
]

if __name__ == "__main__":
    run("zone13", BATCH)
