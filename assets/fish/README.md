# Ocean animal models

- `<batch>.glb`: the animals, one file per creature batch `tools/blender/creatures_<batch>.py`. The batches use the creature kit (`tools/blender/creature_kit.py`, body plans fish, quadruped, bird, serpent, dragon, skeleton, humanoid and tentacled). `kept.glb` holds the 32 original animals that stay, built with their own sculpts (`animals_reef.py`, `animals_deep.py`) from the `look` in `src/shared/Config/Species.luau`. Colors are vertex colors, so there are no textures.
- `parts/<batch>.json`: size, position and triangle count of every part, plus the bones, in studs and Roblox axes (head at -Z). `parts.json` now only holds the egg.
- `region1.glb` .. `region8.glb`: the old 64 animals. They are no longer built or imported.
- Each animal has up to 4 meshes, named `<SpeciesId>_<Part>`: `Body`, `Fin`, `Eye` and `Glow` (neon).
- `egg.glb`: the egg (shell halves, trims, crown, shells and starfish), sculpted by `tools/blender/build_egg.py`. The shell is near white so `src/client/EggModel.luau` can color it per region and quality.
- Each animal also has a skeleton (`tools/blender/rig.py`). `src/shared/Visual/Swim.luau` bends it in the tank. Add `--swim <folder>` for pictures of the swim cycle.

Rebuild one batch (add `--only Clownfish,PigFish` for a few without exporting, `--preview <folder>` for pictures):

```
"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --python tools/blender/creatures_kept.py
```

`AnimalModels.rbxm` is what the game uses (`ReplicatedStorage.AnimalModels`, read by `Visual/AnimalBuilder`). It points at the meshes uploaded to Roblox. After a rebuild in Blender:

1. In Studio: Import, pick the changed `.glb` files, default settings, Start Import. Save the place.
2. `lune run tools/pack_animals.luau "<saved place>.rbxlx"`. It stops if a size or position does not match `parts.json`. Models that are not in that place stay as they were.
3. Rebuild the place with rojo.

A species without a model here is drawn from parts, as before.

`round.fbx`, `long.fbx`, `ray.fbx` and `shark.fbx` (from `fish_meshes.py`) are the earlier test shapes. The game does not use them.
