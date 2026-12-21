-- Turns the animals (and the hatch egg) imported in Studio into the model file the game uses.
-- 1. In Studio: Import 3D, assets/fish/the changed files (region<n>.glb, <batch>.glb, egg.glb), default settings. Save
--    the place. Models that are not in the place are kept as they were packed before.
-- 2. lune run tools/pack_animals.luau "<saved place>.rbxlx"
-- Studio merges the skeletons of animals in one file, so the bones are rebuilt here from parts.json.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local CFrame, Color3, Instance, Vector3 = roblox.CFrame, roblox.Color3, roblox.Instance, roblox.Vector3
local OUT = "assets/fish/AnimalModels.rbxm"
local TURN = CFrame.Angles(0, math.pi, 0) -- the importer turns models to face +Z; the game faces -Z

local xml = fs.readFile(process.args[1] or error("give the saved place file (.rbxlx)"))
-- Studio saves mesh ids in a newer form that Lune 0.8.9 cannot read; the old form means the same.
xml = xml:gsub('name="MeshContent"', 'name="MeshId"'):gsub("(</?)uri>", "%1url>")
xml = xml:gsub('<SharedString name="Tags">.-</SharedString>', "") -- also a newer form; imports have no tags
local place = roblox.deserializePlace(xml)
local want = serde.decode("json", fs.readFile("assets/fish/parts.json"))
-- creature batches (tools/blender/creatures_<batch>.py) write assets/fish/parts/<batch>.json
if fs.isDir("assets/fish/parts") then
	for _, file in fs.readDir("assets/fish/parts") do
		if string.match(file, "%.json$") then
			for id, animal in serde.decode("json", fs.readFile(`assets/fish/parts/{file}`)) do
				assert(want[id] == nil, `{id} is in two parts files`)
				want[id] = animal
			end
		end
	end
end

local function offset(info)
	return CFrame.new(table.unpack(info.pos))
end

local found = {}
for _, import in place:GetService("Workspace"):GetChildren() do
	local root = import:FindFirstChild("RootPart")
	local first
	for _, d in import:GetDescendants() do
		if d.ClassName == "MeshPart" then
			first = d
			break
		end
	end
	local id, part = string.match(first and first.Name or "", "^(%w+)_(%w+)$")
	if root == nil and id and want[id] then -- no skeleton (the egg): the origin follows from its first part
		root = { CFrame = first.CFrame * (TURN * offset(want[id].parts[part]) * TURN):Inverse() }
	end
	if root then
		for _, p in import:GetDescendants() do
			if p.ClassName == "MeshPart" then
				assert(found[p.Name] == nil, `{p.Name} is imported twice`)
				found[p.Name] = { part = p, at = TURN * root.CFrame:ToObjectSpace(p.CFrame) }
			end
		end
	end
end

local folder = Instance.new("Folder")
folder.Name = "AnimalModels"
local old = fs.isFile(OUT) and roblox.deserializeModel(fs.readFile(OUT))[1]
local meshes = 0
for id, animal in want do
	local kept = old and old:FindFirstChild(id)
	if kept and found[`{id}_{next(animal.parts)}`] == nil then
		kept.Parent = folder
		continue
	end
	local model = Instance.new("Model")
	model.Name = id
	for name, info in animal.parts do
		local got = assert(found[`{id}_{name}`], `{id}_{name} is not in the place`)
		local size, pos = Vector3.new(table.unpack(info.size)), Vector3.new(table.unpack(info.pos))
		assert((got.part.Size - size).Magnitude < 0.02, `{id}_{name} has the wrong size: {got.part.Size}`)
		assert((got.at.Position - pos).Magnitude < 0.02, `{id}_{name} is in the wrong place: {got.at.Position}`)
		local p = got.part:Clone()
		p:ClearAllChildren()
		p.Name = name
		p.Color = Color3.new(1, 1, 1) -- the colors are in the mesh
		p.CFrame = got.at
		p.Anchored = true
		p.Parent = model
		meshes += 1
	end
	local body = model:FindFirstChild("Body")
	assert(body or next(animal.bones) == nil, `{id} has no Body`)
	local made = {}
	local function bone(name)
		if made[name] then
			return made[name]
		end
		local parent, pos = animal.bones[name][1], animal.bones[name][2]
		local b = Instance.new("Bone")
		b.Name = name
		local at = CFrame.new(table.unpack(pos)) * TURN
		local up = parent and bone(parent)
		b.CFrame = (if up then up.at else body.CFrame):ToObjectSpace(at)
		b.Parent = if up then up.bone else body
		made[name] = { bone = b, at = at }
		return made[name]
	end
	for name in animal.bones do
		bone(name)
	end
	model.Parent = folder
end

fs.writeFile(OUT, roblox.serializeModel({ folder }))
print(`{#folder:GetChildren()} models, {meshes} new meshes -> {OUT}`)
