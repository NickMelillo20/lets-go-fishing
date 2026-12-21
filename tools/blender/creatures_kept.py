"""The 32 original animals kept in the 128 roster (roster.md "keep"), with their own sculpts from
animals_reef.py / animals_deep.py and their Config/Species `look`. Writes assets/fish/kept.glb.

  blender -b --python tools/blender/creatures_kept.py -- [--only Clownfish] [--preview <folder>] [--swim <folder>] [--no-export]
"""
import os
import sys
from types import SimpleNamespace

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_animals  # noqa: E402
from creature_kit import run  # noqa: E402

KEEP = """Clownfish Pufferfish Lionfish GoldenMantaRay Garibaldi MorayEel LeafySeaDragon GiantOctopus
Parrotfish MoonJellyfish HammerheadShark AzureReefDragon Barracuda ElectricRay KrakenSquid PhantomGalleonWhale
Lanternfish VampireSquid SpermWhale EclipseSerpent Anglerfish DumboOctopus GoblinShark ColossalSquid
Fangtooth GhostShark BlueWhale CrystalKraken Bonefish Megalodon AncientWhale TheForgottenOne""".split()

if __name__ == "__main__":
    looks = {look["id"]: look for look in build_animals.species(False)}
    missing = [i for i in KEEP if i not in looks]
    assert not missing, f"not in Config/Species: {missing}"
    run("kept", [SimpleNamespace(id=i, plan=looks[i]["plan"], look=looks[i]) for i in KEEP])
