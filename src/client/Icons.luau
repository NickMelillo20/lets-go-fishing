--!strict
-- Drawn icon set built from GUI primitives (no image assets): Frames + UICorner + UIStroke + UIGradient.
-- Every piece is placed in 0..1 scale of a square root, so icons scale cleanly from 24 to 96 px.
-- Look: bright saturated fill, thick dark outline, light-from-top gradient.
-- Overlapping pieces of one shape go through union(): outlines drawn first, fills on top, so seams vanish.

local Icons = {}

local OUTLINE = Color3.fromRGB(27, 27, 47)
local C = {
	gold = Color3.fromRGB(255, 200, 40),
	goldDark = Color3.fromRGB(235, 150, 20),
	orange = Color3.fromRGB(255, 140, 50),
	pink = Color3.fromRGB(255, 95, 150),
	red = Color3.fromRGB(255, 70, 80),
	green = Color3.fromRGB(80, 210, 100),
	greenDark = Color3.fromRGB(40, 160, 80),
	blue = Color3.fromRGB(60, 150, 255),
	cyan = Color3.fromRGB(90, 220, 250),
	purple = Color3.fromRGB(160, 100, 255),
	brown = Color3.fromRGB(190, 115, 60),
	grey = Color3.fromRGB(170, 185, 210),
	paper = Color3.fromRGB(255, 240, 200),
	light = Color3.fromRGB(245, 245, 255),
	ink = Color3.fromRGB(60, 60, 90),
}

type Opt = {
	rot: number?, -- degrees, clockwise
	r: number?, -- corner radius as scale of the piece (0.5 = circle/pill)
	z: number?,
	noStroke: boolean?,
	noGrad: boolean?,
	ring: boolean?, -- transparent fill, outline only
	t: number?, -- fill transparency
}

-- Painted icons (ChatGPT sheets, cut by tools/cut_icon_sheet.py into assets/icons/, uploaded 2026-12-20).
-- A name here draws its image; the others fall back to the GUI drawings below.
local IMAGES: { [string]: string } = {
	-- ChatGPT art 2026-12-21 (assets/icons, tools/cut_grid.py); robux.png drawn in Python after the user's reference
	["capacity"] = "rbxassetid://124321863119897",
	["dice"] = "rbxassetid://119534348337788",
	["plants"] = "rbxassetid://97989127622067",
	["robux"] = "rbxassetid://100639851437584",
	["water"] = "rbxassetid://90519171329366",
	["aquarium"] = "rbxassetid://137483059292862",
	["bolt"] = "rbxassetid://76868599626028",
	["boostCoins"] = "rbxassetid://123800510644500",
	["boostLuck"] = "rbxassetid://72449134145279",
	["boostReach"] = "rbxassetid://97051050888337",
	["chat"] = "rbxassetid://105587885156705",
	["close"] = "rbxassetid://82711873156509",
	["coin"] = "rbxassetid://130706166023611",
	["egg"] = "rbxassetid://85554691379714",
	["gift"] = "rbxassetid://131597017456538",
	["index"] = "rbxassetid://96234388413281",
	["inventory"] = "rbxassetid://84627529647956",
	["lock"] = "rbxassetid://77447445745085",
	["luck"] = "rbxassetid://135227753806256",
	["moneybag"] = "rbxassetid://108720143016534",
	["new"] = "rbxassetid://119623438916836",
	["odds"] = "rbxassetid://119534348337788",
	["pond"] = "rbxassetid://111758580022641",
	["quest-daily"] = "rbxassetid://81884357893905",
	["quest-weekly"] = "rbxassetid://84464100330786",
	["quests"] = "rbxassetid://99457289730800",
	["reach"] = "rbxassetid://109955978913670",
	["region"] = "rbxassetid://123929895257846",
	["rewards"] = "rbxassetid://137996185230588",
	["rods"] = "rbxassetid://117525859157534",
	["sell"] = "rbxassetid://133157613137990",
	["sellAll"] = "rbxassetid://93391358822102",
	["settings"] = "rbxassetid://114649563642596",
	["shine"] = "rbxassetid://118925722001570",
	["shop"] = "rbxassetid://124897936707079",
	["tank"] = "rbxassetid://111345141847555",
	["title"] = "rbxassetid://102441327694327",
	["upgrade"] = "rbxassetid://81411922288549",
	-- catch art (assets/icons/hook.png, hook_gold.png, hook_glow.png, catch_burst.png, sparkle.png): "" until it is
	-- uploaded; DiveScene / HookModel / CatchFx draw the old shapes while a value is empty
	["hook"] = "rbxassetid://110161483626040",
	["hookGold"] = "rbxassetid://135912460982767",
	["hookGlow"] = "rbxassetid://109568601277795",
	["catchBurst"] = "rbxassetid://96191267846511",
	["sparkle"] = "rbxassetid://120717420804112",
}

-- The uploaded image of an icon, or nil while it has none (an empty id counts as none).
function Icons.image(name: string): string?
	local id = IMAGES[name]
	return if id and id ~= "" then id else nil
end

local stroke = 2 -- px, set per make() from the icon size

local function shape(root: Frame, x: number, y: number, w: number, h: number, color: Color3, opt: Opt?): Frame
	local o: Opt = opt or {}
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.Rotation = o.rot or 0
	f.ZIndex = o.z or 1
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.BackgroundTransparency = if o.ring then 1 else (o.t or 0)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(o.r or 0.25, 0)
	corner.Parent = f
	if not o.noStroke then
		local s = Instance.new("UIStroke")
		s.Color = OUTLINE
		s.Transparency = 0.2
		s.Thickness = if o.ring then stroke * 1.5 else stroke
		s.LineJoinMode = Enum.LineJoinMode.Round
		s.Parent = f
	end
	if not o.noGrad and not o.ring then
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 200))
		g.Rotation = 90 - (o.rot or 0) -- keep the light on top even when the piece is rotated
		g.Parent = f
	end
	f.Parent = root
	return f
end

type Piece = { number } -- x, y, w, h, rot?, r?

-- Several overlapping pieces read as one outlined silhouette.
local function union(root: Frame, pieces: { Piece }, color: Color3, z: number)
	for pass = 0, 1 do
		for _, p in pieces do
			shape(root, p[1], p[2], p[3], p[4], color, { rot = p[5], r = p[6], z = z + pass, noStroke = pass == 1 })
		end
	end
end

-- Arrow pointing up (dir = -1) or down (dir = 1), centered at cx, cy.
local function arrow(root: Frame, cx: number, cy: number, s: number, dir: number, color: Color3, z: number)
	union(root, {
		{ cx, cy - dir * 0.12 * s, 0.2 * s, 0.56 * s, 0, 0.5 },
		{ cx - 0.13 * s, cy + dir * 0.06 * s, 0.46 * s, 0.18 * s, dir * 45, 0.5 },
		{ cx + 0.13 * s, cy + dir * 0.06 * s, 0.46 * s, 0.18 * s, -dir * 45, 0.5 },
	}, color, z)
end

local draw: { [string]: (Frame) -> () } = {}

draw.shop = function(root) -- shopping bag
	shape(root, 0.5, 0.32, 0.38, 0.4, C.gold, { ring = true, r = 0.5 })
	shape(root, 0.5, 0.62, 0.74, 0.6, C.pink, { r = 0.22, z = 2 })
	shape(root, 0.5, 0.48, 0.5, 0.08, C.light, { r = 0.5, z = 3, noStroke = true, t = 0.35 })
	shape(root, 0.5, 0.66, 0.24, 0.24, C.gold, { r = 0.5, z = 3 })
end

draw.index = function(root) -- open book
	shape(root, 0.5, 0.6, 0.92, 0.62, C.blue, { r = 0.18 })
	shape(root, 0.29, 0.54, 0.4, 0.58, C.paper, { r = 0.15, rot = -6, z = 2 })
	shape(root, 0.71, 0.54, 0.4, 0.58, C.paper, { r = 0.15, rot = 6, z = 2 })
	for i = 0, 1 do
		local y = 0.44 + i * 0.16
		shape(root, 0.3, y, 0.24, 0.06, C.grey, { r = 0.5, rot = -6, z = 3, noStroke = true, noGrad = true })
		shape(root, 0.7, y, 0.24, 0.06, C.grey, { r = 0.5, rot = 6, z = 3, noStroke = true, noGrad = true })
	end
	shape(root, 0.5, 0.56, 0.05, 0.6, OUTLINE, { r = 0.5, z = 4, noStroke = true, noGrad = true, t = 0.2 })
end

draw.rewards = function(root) -- trophy
	shape(root, 0.2, 0.34, 0.26, 0.28, C.gold, { ring = true, r = 0.5 })
	shape(root, 0.8, 0.34, 0.26, 0.28, C.gold, { ring = true, r = 0.5 })
	union(root, {
		{ 0.5, 0.36, 0.58, 0.46, 0, 0.35 },
		{ 0.5, 0.66, 0.16, 0.2, 0, 0.2 },
	}, C.gold, 2)
	shape(root, 0.5, 0.86, 0.52, 0.14, C.brown, { r = 0.3, z = 4 })
	shape(root, 0.38, 0.3, 0.1, 0.2, C.light, { r = 0.5, z = 5, noStroke = true, noGrad = true, t = 0.3 })
end

draw.inventory = function(root) -- backpack
	shape(root, 0.5, 0.17, 0.3, 0.24, C.green, { ring = true, r = 0.5 })
	shape(root, 0.5, 0.56, 0.68, 0.74, C.green, { r = 0.32, z = 2 })
	shape(root, 0.5, 0.36, 0.68, 0.16, C.greenDark, { r = 0.4, z = 3 })
	shape(root, 0.5, 0.7, 0.44, 0.28, C.greenDark, { r = 0.3, z = 3 })
	shape(root, 0.5, 0.62, 0.14, 0.12, C.gold, { r = 0.3, z = 4 })
end

draw.coin = function(root)
	shape(root, 0.5, 0.5, 0.88, 0.88, C.goldDark, { r = 0.5 })
	shape(root, 0.5, 0.5, 0.62, 0.62, C.gold, { r = 0.5, z = 2 })
	shape(root, 0.5, 0.5, 0.14, 0.36, C.goldDark, { r = 0.5, z = 3, noGrad = true })
	shape(root, 0.33, 0.3, 0.12, 0.24, C.light, { r = 0.5, rot = 40, z = 4, noStroke = true, noGrad = true, t = 0.15 })
end

draw.luck = function(root) -- four-leaf clover
	shape(root, 0.68, 0.78, 0.1, 0.36, C.greenDark, { r = 0.5, rot = -30 })
	union(root, {
		{ 0.5, 0.27, 0.38, 0.38, 0, 0.5 },
		{ 0.27, 0.5, 0.38, 0.38, 0, 0.5 },
		{ 0.73, 0.5, 0.38, 0.38, 0, 0.5 },
		{ 0.5, 0.73, 0.38, 0.38, 0, 0.5 },
	}, C.green, 2)
	shape(root, 0.5, 0.5, 0.14, 0.14, C.greenDark, { r = 0.5, z = 4, noStroke = true })
end

draw.reach = function(root) -- arrow diving through waves
	shape(root, 0.5, 0.2, 0.84, 0.12, C.cyan, { r = 0.5 })
	shape(root, 0.5, 0.38, 0.6, 0.12, C.cyan, { r = 0.5 })
	arrow(root, 0.5, 0.6, 1, 1, C.blue, 2)
end

draw.settings = function(root) -- gear
	local teeth: { Piece } = { { 0.5, 0.5, 0.66, 0.66, 0, 0.5 } }
	for i = 0, 3 do
		table.insert(teeth, { 0.5, 0.5, 0.92, 0.2, i * 45, 0.2 })
	end
	union(root, teeth, C.grey, 1)
	shape(root, 0.5, 0.5, 0.28, 0.28, C.ink, { r = 0.5, z = 3, noGrad = true })
end

draw.rods = function(root) -- rod, reel, line, bobber with hook
	shape(root, 0.44, 0.54, 0.92, 0.11, C.brown, { r = 0.5, rot = -45 })
	shape(root, 0.32, 0.7, 0.22, 0.22, C.grey, { r = 0.5, z = 2 })
	shape(root, 0.8, 0.42, 0.05, 0.36, OUTLINE, { r = 0.5, z = 2, noStroke = true, noGrad = true, t = 0.2 })
	shape(root, 0.8, 0.86, 0.14, 0.16, C.grey, { ring = true, r = 0.5, z = 2 })
	shape(root, 0.8, 0.64, 0.2, 0.2, C.red, { r = 0.5, z = 3 })
	shape(root, 0.8, 0.59, 0.2, 0.08, C.light, { r = 0.5, z = 4, noStroke = true, noGrad = true })
end

draw.quests = function(root) -- checklist
	shape(root, 0.5, 0.5, 0.72, 0.88, C.paper, { r = 0.16 })
	for i = 0, 2 do
		local y = 0.28 + i * 0.22
		shape(root, 0.32, y, 0.16, 0.16, C.green, { r = 0.3, z = 2 })
		shape(root, 0.6, y, 0.3, 0.08, C.grey, { r = 0.5, z = 2, noStroke = true, noGrad = true })
	end
end

draw.upgrade = function(root) -- up arrow in a circle
	shape(root, 0.5, 0.5, 0.9, 0.9, C.green, { r = 0.5 })
	arrow(root, 0.5, 0.5, 0.78, -1, C.light, 2)
end

draw.aquarium = function(root) -- tank with a fish
	shape(root, 0.5, 0.54, 0.9, 0.72, C.cyan, { r = 0.16 })
	shape(root, 0.5, 0.82, 0.9, 0.16, C.paper, { r = 0.3, z = 2, noStroke = true })
	shape(root, 0.28, 0.5, 0.2, 0.2, C.orange, { r = 0.2, rot = 45, z = 3 })
	shape(root, 0.54, 0.5, 0.44, 0.32, C.orange, { r = 0.5, z = 4 })
	shape(root, 0.64, 0.46, 0.1, 0.1, C.light, { r = 0.5, z = 5, noGrad = true })
	shape(root, 0.5, 0.18, 0.9, 0.06, C.light, { r = 0.5, z = 2, noStroke = true, noGrad = true, t = 0.4 })
end

draw.odds = function(root) -- red die showing five
	shape(root, 0.5, 0.5, 0.8, 0.8, C.red, { r = 0.22, rot = 8 })
	local pips = { { -1, -1 }, { 1, -1 }, { 0, 0 }, { -1, 1 }, { 1, 1 } }
	local a = math.rad(8)
	for _, p in pips do
		local dx, dy = p[1] * 0.2, p[2] * 0.2
		local x = 0.5 + dx * math.cos(a) - dy * math.sin(a)
		local y = 0.5 + dx * math.sin(a) + dy * math.cos(a)
		shape(root, x, y, 0.15, 0.15, C.light, { r = 0.5, z = 2, noStroke = true, noGrad = true })
	end
end

draw.gift = function(root) -- present with a bow
	shape(root, 0.34, 0.2, 0.3, 0.22, C.gold, { ring = true, r = 0.5, rot = -20 })
	shape(root, 0.66, 0.2, 0.3, 0.22, C.gold, { ring = true, r = 0.5, rot = 20 })
	shape(root, 0.5, 0.64, 0.74, 0.56, C.pink, { r = 0.15, z = 2 })
	shape(root, 0.5, 0.4, 0.88, 0.2, C.pink, { r = 0.25, z = 3 })
	shape(root, 0.5, 0.62, 0.16, 0.64, C.gold, { r = 0.15, z = 4 })
	shape(root, 0.5, 0.26, 0.16, 0.14, C.gold, { r = 0.5, z = 5 })
end

draw.close = function(root) -- X
	union(root, {
		{ 0.5, 0.5, 0.92, 0.24, 45, 0.5 },
		{ 0.5, 0.5, 0.92, 0.24, -45, 0.5 },
	}, C.red, 1)
end

-- Robux mark (the official symbol): white rounded hexagon outline, pointy top, around a white rounded square,
-- both with the dark outline. A pointy-top hexagon of radius R = three R*sqrt3 x R bars at 0/60/120 degrees.
draw.robux = function(root)
	local outer, gap = 0.48, 0.33
	union(root, {
		{ 0.5, 0.5, outer * math.sqrt(3), outer, 0, 0.2 },
		{ 0.5, 0.5, outer * math.sqrt(3), outer, 60, 0.2 },
		{ 0.5, 0.5, outer * math.sqrt(3), outer, 120, 0.2 },
	}, C.light, 1)
	for _, rot in { 0, 60, 120 } do -- dark inner hexagon turns the white one into a ring
		shape(
			root,
			0.5,
			0.5,
			gap * math.sqrt(3),
			gap,
			OUTLINE,
			{ rot = rot, r = 0.2, z = 3, noStroke = true, noGrad = true }
		)
	end
	shape(root, 0.5, 0.5, 0.34, 0.34, C.light, { r = 0.22, z = 4 })
end

Icons.names = {
	"robux",
	"shop",
	"index",
	"rewards",
	"inventory",
	"coin",
	"luck",
	"reach",
	"settings",
	"rods",
	"quests",
	"upgrade",
	"aquarium",
	"odds",
	"close",
	"gift",
}

local function fallback(root: Frame)
	shape(root, 0.5, 0.5, 0.88, 0.88, C.purple, { r = 0.5 })
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.52)
	t.Size = UDim2.fromScale(0.7, 0.7)
	t.Font = Enum.Font.FredokaOne
	t.Text = "?"
	t.TextScaled = true
	t.TextColor3 = C.light
	t.ZIndex = 2
	local s = Instance.new("UIStroke")
	s.Color = OUTLINE
	s.Thickness = stroke
	s.Parent = t
	t.Parent = root
end

-- Returns a transparent size x size Frame holding the drawing. Unknown names draw a "?" badge.
function Icons.make(name: string, size: number): Frame
	stroke = math.clamp(math.round(size / 24) + 1, 2, 3)
	-- Inset so the outline is not cut at the edges of the box.
	local root = Instance.new("Frame")
	root.Name = "Icon_" .. name
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(size, size)
	local art = Instance.new("Frame")
	art.Name = "Art"
	art.BackgroundTransparency = 1
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.new(1, -stroke * 2, 1, -stroke * 2)
	art.Parent = root
	local image = Icons.image(name)
	if image then
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.Image = image
		img.ScaleType = Enum.ScaleType.Fit
		img.Parent = art
	else
		local fn = draw[name] or fallback
		fn(art)
	end
	return root
end

-- Preview grid: every icon at 64 px and 24 px plus its name, and the fallback at the end.
return Icons
