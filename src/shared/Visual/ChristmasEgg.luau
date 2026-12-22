--!strict
-- The Christmas Egg (paid egg): red dragon scales on one half, a snowy midnight sky on the other. Blocks like the
-- animals (Blocks/Kit), front toward -Z. build() is anchored, `size` studs tall and centered on its pivot.

local Kit = require(script.Parent.Blocks.Kit)
local box, pair = Kit.box, Kit.pair

local NIGHT, NIGHT2, SCALE, HORN = "#1B2F8A", "#24409F", "#FF5A60", "#FFE27A"
-- center y, width, height of each step of the shell, bottom to top
local SHELL = {
	{ 0.85, 2.7, 0.9 },
	{ 1.8, 3.5, 1.1 },
	{ 2.85, 3.3, 1.1 },
	{ 3.75, 2.6, 0.8 },
	{ 4.35, 1.6, 0.5 },
}
local TOP = 5.9 -- horn tips; the fur stands on 0

local function draw()
	for i, s in SHELL do
		local y, w, h = s[1], s[2], s[3]
		local red, night = if i % 2 == 0 then Kit.RED else "#CC1F2B", if i % 2 == 0 then NIGHT2 else NIGHT
		box("Red", -w / 4, y, 0, w / 2, h, w * 0.7, red)
		box("Night", w / 4, y, 0, w / 2, h, w * 0.7, night)
		if i < #SHELL then -- a cross of two blocks per step rounds the shell
			box("Red", -w * 0.18, y, 0, w * 0.36, h - 0.04, w, red)
			box("Night", w * 0.18, y, 0, w * 0.36, h - 0.04, w, night)
		end
	end
	-- gold seam
	box("Gold", 0, 1.8, 0, 0.34, 1.9, 3.74, Kit.GOLD)
	box("Gold", 0, 3.05, 0, 0.34, 1.0, 3.5, Kit.GOLD)
	box("Gold", 0, 3.9, 0, 0.34, 1.5, 2.8, Kit.GOLD)
	-- scales, a snowflake and snow
	for _, p in { { -0.85, 2.0, -1.76 }, { -0.82, 3.15, -1.66 } } do
		box("Scale", p[1], p[2], p[3], 0.6, 0.6, 0.14, SCALE, 0, 0, 45)
	end
	box("Scale", -1.76, 2.0, 0, 0.14, 0.8, 0.8, SCALE, 45)
	box("Scale", -1.66, 3.15, 0, 0.14, 0.6, 0.6, SCALE, 45)
	for i = 0, 2 do
		box("Snow", 0.88, 3.0, -1.67, 0.15, 0.95, 0.1, Kit.WHITE, 0, 0, i * 60)
	end
	box("Snow", 1.0, 1.75, -1.76, 0.3, 0.3, 0.1, Kit.WHITE, 0, 0, 45)
	box("Snow", 1.76, 2.2, 0, 0.1, 0.4, 0.4, Kit.WHITE, 45)
	-- star clasp
	box("Star", 0, 2.35, -1.95, 0.42, 1.6, 0.2, HORN)
	box("Star", 0, 2.35, -1.95, 1.4, 0.42, 0.24, HORN)
	box("Star", 0, 2.35, -1.95, 0.66, 0.66, 0.32, Kit.WHITE, 0, 0, 45)
	-- horns and fur
	pair("Horn", 0.8, 4.7, 0, 0.5, 0.9, 0.5, Kit.GOLD, 0, 0, -38)
	pair("Horn", 1.12, 5.4, 0, 0.38, 0.9, 0.38, HORN, 0, 0, 6)
	box("Fur", 0, 0.36, 0, 3.4, 0.7, 2.6, Kit.WHITE)
	box("Fur", 0, 0.33, 0, 2.6, 0.66, 3.4, Kit.WHITE)
end

local ChristmasEgg = {}

function ChristmasEgg.build(size: number): Model
	local s = size / TOP
	local model = Instance.new("Model")
	model.Name = "ChristmasEgg"
	for _, b in Kit.build(draw) do
		local p = Instance.new("Part")
		p.Name = b.name
		p.Size = Vector3.new(b.w, b.h, b.l) * s
		p.CFrame = CFrame.new(b.x * s, (b.y - TOP / 2) * s, b.z * s)
			* CFrame.Angles(math.rad(b.rx), math.rad(b.ry), math.rad(b.rz))
		p.Color = Color3.fromHex(b.color)
		p.Material = if b.name == "Star" then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Parent = model
	end
	model.WorldPivot = CFrame.identity
	return model
end

return ChristmasEgg
