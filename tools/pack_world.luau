-- Turns the world meshes imported in Studio into assets/world/WorldModels.rbxm (ReplicatedStorage.WorldModels).
-- 1. In Studio: Import 3D, the changed assets/world/<chunk>.glb files, default settings. Save the place.
-- 2. lune run tools/pack_world.luau "<saved place>.rbxlx" [out.rbxm]
-- Each mesh is placed from its manifest (assets/world/<chunk>.json: anchor, center, size, hides); WorldService
-- clones it onto the map or every plot and hides the Parts it replaces. Meshes not in the place are kept.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local CFrame, Color3, Enum, Instance, Vector3 =
	roblox.CFrame, roblox.Color3, roblox.Enum, roblox.Instance, roblox.Vector3
local DIR = "assets/world"
local OUT = process.args[2] or "assets/world/WorldModels.rbxm" -- a 2nd argument writes elsewhere (dry runs)
local TURN = CFrame.Angles(0, math.pi, 0) -- the importer turns models to face +Z; the game faces -Z

local xml = fs.readFile(process.args[1] or error("give the saved place file (.rbxlx)"))
-- Studio saves mesh ids in a newer form that Lune 0.8.9 cannot read; the old form means the same.
xml = xml:gsub('name="MeshContent"', 'name="MeshId"'):gsub("(</?)uri>", "%1url>")
xml = xml:gsub('<SharedString name="Tags">.-</SharedString>', "")
local place = roblox.deserializePlace(xml)

-- assets/world/world.json is { <mesh>: info }. info:
--   file: the .glb it comes from (the Studio import Model has that name; picks between same-named meshes);
--   anchor "map" (default), "plot", or "kit" (WorldService copies it onto every Part named in hides); size (bounding box, studs); center or bboxCenter (anchor space, or
--   offset from each placement); hides (list or "a,b" of Part names or "Parent/Part" paths);
--   placements (optional { pos, yawDeg?, rollDeg?, scale? }: one copy each, all one mesh);
--   material ("Glass"...), transparency, glow (Neon) or a name ending in _Neon.
local want = {}
for name, info in serde.decode("json", fs.readFile(`{DIR}/world.json`)) do
	if type(info) == "table" then
		want[name] = info
	end
end

-- imported MeshParts by name, with their rotation relative to the import (turned back to the game's facing)
local found = {}
for _, import in place:GetService("Workspace"):GetChildren() do
	local ok, pivot = pcall(function()
		return import.WorldPivot -- missing in some saves: then the import sits unturned at the origin
	end)
	local frame = if ok and pivot then pivot else CFrame.new()
	local file = string.lower(import.Name)
	local list = if import:IsA("MeshPart") then { import } else import:GetDescendants()
	for _, p in list do
		local info = p.ClassName == "MeshPart" and want[p.Name]
		if info and (info.file == nil or string.find(file, info.file, 1, true)) then
			assert(found[p.Name] == nil, `{p.Name} is imported twice`)
			found[p.Name] = { part = p, rot = TURN * frame:ToObjectSpace(p.CFrame).Rotation }
		end
	end
end

local function vec(t, default)
	return if t then Vector3.new(table.unpack(t)) else default
end

local folder = Instance.new("Folder")
folder.Name = "WorldModels"
local old = fs.isFile(OUT) and roblox.deserializeModel(fs.readFile(OUT))[1]
local added, kept = 0, 0
for name, info in want do
	local got = found[name]
	if got == nil then
		local any = false
		for _, prev in (if old then old:GetChildren() else {}) do
			if prev.Name == name then
				prev.Parent = folder
				kept += 1
				any = true
			end
		end
		assert(any, `{name} is not in the place and was never packed`)
		continue
	end
	local size = vec(info.size)
	local turned = got.rot:VectorToWorldSpace(got.part.Size)
	local s = Vector3.new(math.abs(turned.X), math.abs(turned.Y), math.abs(turned.Z))
	assert((s - size).Magnitude < 0.05, `{name} has the wrong size: {s}, manifest {size}`)
	local center = vec(info.center or info.bboxCenter, Vector3.zero)
	local hides = if type(info.hides) == "table" then table.concat(info.hides, ",") else info.hides or ""
	local material = if info.glow or name:match("_Neon$")
		then Enum.Material.Neon
		else Enum.Material[info.material or "SmoothPlastic"]
	for _, at in info.placements or { { pos = { 0, 0, 0 } } } do
		local scale = vec(at.scale, Vector3.one)
		local local_ = got.rot:VectorToObjectSpace(scale) -- the scale in the part's own axes
		local turn = CFrame.Angles(0, math.rad(at.yawDeg or 0), 0) * CFrame.Angles(0, 0, math.rad(at.rollDeg or 0))
		local p = got.part:Clone()
		p:ClearAllChildren()
		p.Size = got.part.Size * Vector3.new(math.abs(local_.X), math.abs(local_.Y), math.abs(local_.Z))
		p.Color = Color3.new(1, 1, 1) -- the colors are in the mesh
		p.Material = material
		p.Transparency = info.transparency or 0
		-- anchor space; WorldService adds the plot's frame for "plot" meshes
		p.CFrame = CFrame.new(vec(at.pos)) * turn * CFrame.new(center * scale) * got.rot
		p.Anchored = true
		p.CanCollide = false -- the hidden Parts still collide
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = p.Transparency == 0 and material ~= Enum.Material.Neon
		p:SetAttribute("Anchor", info.anchor or "map")
		p:SetAttribute("Hides", hides)
		p.Parent = folder
		hides = "" -- one copy hides them all
		added += 1
	end
end

fs.writeFile(OUT, roblox.serializeModel({ folder }))
print(`{added} new and {kept} kept mesh copies -> {OUT}`)
