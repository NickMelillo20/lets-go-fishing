# Fish base meshes

`round.fbx`, `long.fbx`, `ray.fbx`, `shark.fbx`: smooth stylized fish, about 2-4k triangles each, no materials (color comes from `MeshPart.Color` in game). Regenerate with:

```
"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --python tools/blender/fish_meshes.py
```

## Import into Roblox

1. In Studio: Home > Import 3D (3D Importer). Pick one `.fbx`. Turn off "Add rig", keep "Anchored". Import.
2. Select the new MeshPart. Copy its `MeshId` (`rbxassetid://...`). Publish the place or the asset so the id works in live servers.
3. Repeat for each file. Paste the ids into a config table, for example `FISH_MESH = { round = "rbxassetid://...", ... }` in `src/shared/Visual/AnimalBuilder.luau`, and swap the body part for a MeshPart with that id.

Until then the game uses the procedural ellipsoid fish in `AnimalBuilder`.
