"""Kit test sheet: one creature per body plan. Never exported (no ids in the game).

  blender -b --python tools/blender/creatures_samples.py -- --preview <folder> [--swim <folder>]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from creature_kit import creature, run  # noqa: E402

BATCH = [
    creature("PigFish", "quadruped", body="#FF9EC4", belly="#FFE3EE", fin="#FF5FA2", iris="#3A2A10",
             features=["tailfin", "fins", "gills"], snout="pig", ears="flop"),
    creature("CowFish", "quadruped", body="#FFF4E6", belly="#FFD9E4", fin="#6EC6FF", iris="#3A2A10", spots="#3A3340",
             features=["pecs", "scales", "bubbles"], snout="cow", ears="flop", horns="cow", tail="tuft", hoof="#5A4636"),
    creature("PupFish", "quadruped", body="#E8A25A", belly="#FFE8C8", fin="#5CC8FF", features=["frills", "tailfin", "pecs"],
             snout="dog", ears="flop", head=1.1),
    creature("Duckfin", "bird", body="#FFE14D", belly="#FFF6C4", fin="#FFB02E", beak="duck", features=["tailfin", "gills"]),
    creature("SeaDragon", "serpent", body="#3FD8A0", belly="#E9FFB8", fin="#2A8BFF", accent="#7CF3FF", iris="#FFD23F",
             features=["fins", "scales"], head="dragon"),
    creature("Wyrmling", "dragon", body="#8E5CFF", belly="#FFD27A", fin="#FF6FB5", accent="#FFE45C", iris="#FFE45C",
             features=["gills", "pecs"]),
    creature("BoneFish", "skeleton", body="#F3EAD2", accent="#5CFFE0", features=["bubbles"]),
    creature("BoneHound", "skeleton", body="#EFE3C8", accent="#FF5CF0", kind="beast"),
    creature("Merling", "humanoid", body="#7FD6FF", belly="#E8F8FF", fin="#2ECCB0", iris="#1F3A8A", hair="#FF7AB8",
             features=["gills", "tailfin", "pecs"]),
    creature("ReefGolem", "humanoid", body="#B88A6A", belly="#E0C2A0", fin="#FF8A5C", accent="#7CF3FF", lower="legs",
             rocky=True, bulky=1.3, features=["crest"]),
    creature("Krakenling", "tentacled", body="#FF6B5C", belly="#FFD0B8", fin="#FFB03A", iris="#FFD23F", maw=True,
             features=["frills", "horn"]),
]

if __name__ == "__main__":
    sys.argv.append("--no-export")
    run("samples", BATCH)
