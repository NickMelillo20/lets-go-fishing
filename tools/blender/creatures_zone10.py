"""Zone 10 Glacier Depths creatures (roster.md)."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from creature_kit import creature, run  # noqa: E402


def tusk(k, c, x):
    p, d = x.mouth
    k.crystal("Glow", p, d, x.r * 2.4, x.r * 0.16, c.a)


def beard(k, c, x):
    for i, u in enumerate((0.05, 0.12, 0.2)):
        for ang in (-60, -90, -120):
            p, n = x.head.at(u, ang)
            k.crystal("Glow", p, n, x.r * (0.45 - 0.05 * i), x.r * 0.07, c.a)


BATCH = [
    creature("PenguinFish", "bird", body="#37474F", belly="#FFFFFF", fin="#FFA000", iris="#1A1A1A",
             beak="short", beak_col="#FFA000", features=["tailfin", "pecs", "gills"]),
    creature("Snowpup", "quadruped", body="#F4FAFF", belly="#FFFFFF", fin="#90A4AE", accent="#B3E5FC", iris="#1A2A3A",
             snout="dog", ears="round", tail="fluffy", fat=1.2, legs=0.6, features=["tailfin", "pecs", "bubbles"]),
    creature("IceNarwhal", "fish", body="#B3E5FC", belly="#FFFFFF", fin="#4FC3F7", accent="#E1F5FE", iris="#0D47A1",
             tall=1.1, wide=1.1, features=["pecs", "tailfin", "scales"], extra=tusk),
    creature("Yetifin", "humanoid", body="#FFFFFF", belly="#E1F5FE", fin="#81D4FA", iris="#263238", hair="#E1F5FE",
             lower="tail", bulky=1.3, features=["pecs", "tailfin", "gills", "dorsal"]),
    creature("FrostWolf", "quadruped", body="#E3F2FD", belly="#FFFFFF", fin="#4FC3F7", accent="#4FC3F7", iris="#1565C0",
             snout="dog", ears="round", tail="fluffy", long=1.1, features=["dorsal", "tailfin", "crest"]),
    creature("IceWyvern", "dragon", body="#81D4FA", belly="#FFFFFF", fin="#01579B", accent="#E1F5FE", iris="#FFFFFF",
             legs=0.7, features=["tailfin", "crest", "pecs"]),
    creature("FrostSerpent", "serpent", body="#E1F5FE", belly="#FFFFFF", fin="#00B0FF", accent="#40C4FF", iris="#01579B",
             head="dragon", thick=1.2, features=["fins", "frills", "crest", "glowdots", "tailfin"]),
    creature("Ymir", "humanoid", body="#B3E5FC", belly="#FFFFFF", fin="#0D47A1", accent="#80D8FF", iris="#0D47A1",
             hair="#FFFFFF", lower="tail", rocky=True, bulky=1.5, crown=True, size=5.5,
             features=["scales", "tailfin", "crest", "glowdots"], extra=beard),
]

if __name__ == "__main__":
    run("zone10", BATCH)
