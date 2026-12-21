-- Turns the fishing rods imported in Studio into the model file the game uses (ReplicatedStorage.RodModels,
-- read by src/shared/Visual/RodBuilder.luau).
-- 1. In Studio: Import 3D, assets/rods/rods.glb, default settings. Save the place.
-- 2. lune run tools/pack_rods.luau "<saved place>.rbxlx"
-- All 29 sculpts (1..29, see RODS in tools/blender/rod_meshes.py) are in the one glb; packing needs every one.
-- Sizes and places are checked against assets/rods/rods.json (made with the glb).
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local CFrame, Color3, Instance, Vector3 = roblox.CFrame, roblox.Color3, roblox.Instance, roblox.Vector3
local OUT = "assets/rods/RodModels.rbxm"
local TURN = CFrame.Angles(0, math.pi, 0) -- the importer turns models to face +Z; the game faces -Z

local xml = fs.readFile(process.args[1] or error("give the saved place file (.rbxlx)"))
-- Studio saves mesh ids in a newer form that Lune 0.8.9 cannot read; the old form means the same.
xml = xml:gsub('name="MeshContent"', 'name="MeshId"'):gsub("(</?)uri>", "%1url>")
xml = xml:gsub('<SharedString name="Tags">.-</SharedString>', "")
local place = roblox.deserializePlace(xml)
local want = serde.decode("json", fs.readFile("assets/rods/rods.json"))

local found = {}
for _, d in place:GetService("Workspace"):GetDescendants() do
	if d.ClassName == "MeshPart" and string.match(d.Name, "^Rod%d+_%w+$") then
		assert(found[d.Name] == nil, `{d.Name} is imported twice`)
		found[d.Name] = d
	end
end

local function vec(t)
	return Vector3.new(table.unpack(t))
end

local folder = Instance.new("Folder")
folder.Name = "RodModels"
local meshes = 0
for level, rod in want do
	local body = assert(found[`Rod{level}_Body`], `Rod{level}_Body is not in the place`)
	-- where the rod's origin was in the import, from its Body (same as the egg in pack_animals)
	local root = body.CFrame * (TURN * CFrame.new(vec(rod.parts.Body.pos)) * TURN):Inverse()
	local model = Instance.new("Model")
	model.Name = tostring(level)
	for name, info in rod.parts do
		local got = assert(found[`Rod{level}_{name}`], `Rod{level}_{name} is not in the place`)
		local at = TURN * root:ToObjectSpace(got.CFrame)
		assert((got.Size - vec(info.size)).Magnitude < 0.02, `Rod{level}_{name} has the wrong size: {got.Size}`)
		assert((at.Position - vec(info.pos)).Magnitude < 0.02, `Rod{level}_{name} is in the wrong place: {at.Position}`)
		local p = got:Clone()
		p:ClearAllChildren()
		p.Name = name
		p.Color = Color3.new(1, 1, 1) -- the colors are in the mesh
		p.CFrame = at
		p.Anchored = true
		p.Parent = model
		meshes += 1
	end
	model:SetAttribute("Tip", vec(rod.tip))
	model:SetAttribute("Grip", vec(rod.grip))
	model.Parent = folder
end

fs.writeFile(OUT, roblox.serializeModel({ folder }))
print(`{#folder:GetChildren()} rods, {meshes} meshes -> {OUT}`)
