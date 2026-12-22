-- Builds the shop models with the real ShopModels.build and prints their parts as JSON for shop_sheet.py.
-- Run: lune run tools/blender/shop_dump.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local ShopModels = luau.load(luau.compile(fs.readFile("src/shared/Visual/ShopModels.luau")), {
	debugName = "ShopModels",
	environment = {
		Instance = roblox.Instance,
		CFrame = roblox.CFrame,
		Vector3 = roblox.Vector3,
		Color3 = roblox.Color3,
		Enum = roblox.Enum,
	} :: any,
})()

local out = {}
for _, id in { "reachPack1", "reachPack2", "reachPack3" } do
	assert(ShopModels.has(id) and not ShopModels.has("nope"))
	local parts = {}
	for _, part in ShopModels.build(id):GetChildren() do
		assert(part.Anchored and not (part.CanCollide or part.CanTouch or part.CanQuery or part.CastShadow), id)
		table.insert(parts, {
			shape = part.Name,
			cf = { part.CFrame:GetComponents() },
			size = { part.Size.X, part.Size.Y, part.Size.Z },
			color = { part.Color.R * 255, part.Color.G * 255, part.Color.B * 255 },
			neon = part.Material == roblox.Enum.Material.Neon,
		})
	end
	assert(#parts <= 24, `{id} has {#parts} parts`)
	table.insert(out, { id = id, parts = parts })
end
print(serde.encode("json", out))
