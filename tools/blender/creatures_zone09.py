"""Zone 9 Magma Rift creatures (roster.md).

  blender -b --python tools/blender/creatures_zone09.py -- [--only Id] [--preview <folder>] [--swim <folder>] [--no-export]
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from creature_kit import creature, run  # noqa: E402


def seams(count, r=0.02, u0=0.2, u1=0.8):
    """Glowing lava cracks over the body."""
    return lambda k, c, x: k.cracks(x.body, c.a, count=count, r=r * x.r, u0=u0, u1=u1)


def embers(us, size=0.3, ang=90):
    """Glowing crystal spikes along the back."""
    def f(k, c, x):
        for u in us:
            p, n = x.body.at(u, ang)
            k.crystal("Glow", p, n, size * x.r, 0.14 * x.r, c.a)
    return f


def both(*fns):
    return lambda k, c, x: [fn(k, c, x) for fn in fns]


def gem(k, c, x):
    """Glowing crystal crown."""
    p, d = x.crown
    for s in (-1, 0, 1):
        k.crystal("Glow", np.asarray(p, float), (0.4 * s, 1, 0.5 * s * s), 0.5 * x.r, 0.14 * x.r, c.a)


def horns(k, c, x):
    """Two glowing horns of smoke fire."""
    for ang in (50, 130):
        p, n = x.head.at(0.55, ang)
        k.crystal("Glow", p, np.asarray(n, float) + (0, 0.8, 0), 0.9 * x.r, 0.17 * x.r, c.a)


BATCH = [
    creature("MagmaNewt", "quadruped", body="#FF7043", belly="#FFD180", fin="#3E2723", accent="#FFAB40",
             features=["gills", "tailfin", "pecs"], snout=None, ears=None, fat=True, extra=seams(5)),
    creature("CinderHog", "quadruped", body="#5D4037", belly="#8D6E63", fin="#FF6D00", accent="#FFAB40",
             features=["fins", "tailfin"], snout="pig", ears="flop", extra=both(seams(4), embers((0.35, 0.5, 0.65)))),
    creature("ObsidianEel", "serpent", body="#212121", belly="#4A4A4A", fin="#FF3D00", accent="#FF9100", iris="#FF9100",
             head="snake", features=["fins", "glowdots"], extra=seams(6, u0=0.1, u1=0.9)),
    creature("BlazeRooster", "bird", body="#FF5722", belly="#FFEB3B", fin="#B71C1C", accent="#FFEB3B",
             beak="short", beak_col="#FFC107", crest=True, features=["tailfin", "pecs", "crest"]),
    creature("MagmaGolem", "humanoid", body="#4E342E", belly="#6D4C41", fin="#FF6D00", accent="#FFD180", iris="#FFD180",
             lower="legs", rocky=True, bulky=1.35, features=["crest", "gills"], extra=both(gem, embers((0.4, 0.55), 0.4), seams(9, 0.03, 0.1, 0.9))),
    creature("FireDrake", "dragon", body="#D84315", belly="#FFCC80", fin="#FF8A50", accent="#FFAB40", iris="#FFEB3B",
             features=["gills", "tailfin", "pecs"], extra=embers((0.3, 0.45, 0.6), 0.35)),
    creature("PhoenixKoi", "bird", body="#FF6F00", belly="#FFEB3B", fin="#FF1744", accent="#FFEB3B", iris="#B71C1C",
             beak="short", crest=True, long=True, features=["tailfin", "scales", "pecs", "crest", "glowdots"], extra=embers((0.2, 0.35, 0.5), 0.5, 40)),
    creature("MoltenIfrit", "humanoid", body="#FF3D00", belly="#FFAB40", fin="#212121", accent="#FFFF8D", iris="#212121",
             lower="tail", crown=True, bulky=1.2, features=["tailfin", "gills", "glowdots"], extra=both(horns, seams(5, 0.03, 0.1, 0.8))),
]

if __name__ == "__main__":
    run("zone09", BATCH)
