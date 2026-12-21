"""Zone 15 Starfall Rift creatures (roster.md)."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from creature_kit import creature, run  # noqa: E402

BATCH = [
    creature("StarBunny", "quadruped", body="#E1BEE7", belly="#FFFFFF", fin="#FFFFFF", accent="#FFD54F",
             features=["tailfin", "pecs", "glowdots"], snout="cat", ears="long", tail="fluffy", head=1.15, fat=1.1),
    creature("CometKoi", "fish", body="#82B1FF", belly="#FFFFFF", fin="#FFFFFF", accent="#FFD54F",
             features=["fins", "tailfin", "scales", "glowdots"], wide=1.1),
    creature("NebulaJelly", "tentacled", body="#E040FB", belly="#00E5FF", fin="#4A148C", accent="#00E5FF",
             iris="#FFFFFF", arms=6, features=["glowdots", "frills"], tall=1.2),
    creature("LunarOwl", "bird", body="#CFD8DC", belly="#FFF59D", fin="#5C6BC0", accent="#FFF59D", iris="#5C6BC0",
             beak="hook", beak_col="#FFD54F", crest=True, features=["pecs", "tailfin", "glowdots"]),
    creature("Qilin", "quadruped", body="#FFD54F", belly="#FFF3C4", fin="#D84315", accent="#4DD0E1",
             features=["scales", "dorsal", "tailfin", "horn", "frills"], snout="horse", ears="point", horns="ram",
             horn_col="#4DD0E1", tail="fluffy", neck=0.5, hoof="#4DD0E1"),
    creature("StarPegasus", "quadruped", body="#FFFFFF", belly="#EDE7FF", fin="#B388FF", accent="#FFD54F",
             features=["pecs", "tailfin", "glowdots", "horn"], snout="horse", ears="point", tail="fluffy", neck=0.6,
             long=1.1, hoof="#FFD54F"),
    creature("GalaxyWhale", "fish", body="#1A237E", belly="#7E57C2", fin="#E040FB", accent="#00E5FF",
             features=["fins", "tailfin", "glowdots", "crest", "bubbles"], wide=1.35, long=1.2, size=5.2),
    creature("Ryujin", "serpent", body="#FFFFFF", belly="#FFF3C4", fin="#E040FB", accent="#FFD54F", iris="#E040FB",
             features=["whiskers", "frills", "crest", "glowdots", "horn"], head="dragon", thick=1.8, size=7.0),
]

if __name__ == "__main__":
    run("zone15", BATCH)
