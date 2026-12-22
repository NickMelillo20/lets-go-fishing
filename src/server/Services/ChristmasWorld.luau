--!strict
-- Christmas look of the map while the event runs (Config/Christmas): big tree with presents, string lights on every
-- tank, stall, the pond, the dock and the shore, candy canes, snowmen, wreaths, bulbs on the corals. The snow ground
-- is in WorldService.buildGround. Only plain Parts without shadows or collisions; the client (ChristmasFx) lets
-- it snow and twinkles the bulbs (tag "XmasBulb").

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Christmas = require(ReplicatedStorage.Shared.Config.Christmas)
local ChristmasRules = require(ReplicatedStorage.Shared.Util.Christmas)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local AnimalBuilder = require(ReplicatedStorage.Shared.Visual.AnimalBuilder)
local WorldService = require(script.Parent.WorldService)

local BULBS = { "#FF4655", "#FFD23F", "#3EE06A", "#4FA3FF", "#FF7AD9" }
local RED, WHITE, GREEN, GOLD = "#E8313A", "#EAF0F8", "#1E9E4A", "#FFD23F"
local LAKE_NEAR, SHORE_X = -42, 40 -- WorldService: dock end of the lawn and its half width

local ChristmasWorld = {}

local folder: Folder
local bulbCount = 0

local function block(size: Vector3, cf: CFrame, color: string, parent: Instance?, props: { [string]: any }?): Part
	local p = WorldService.part({
		Name = "Decor",
		Size = size,
		CFrame = cf,
		Color = Color3.fromHex(color),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Parent = parent or folder,
	})
	for k, v in props or {} do
		(p :: any)[k] = v
	end
	return p
end

local function bulb(at: Vector3, size: number?)
	bulbCount += 1
	local p = block(Vector3.one * (size or 0.5), CFrame.new(at), BULBS[bulbCount % #BULBS + 1], nil, {
		Name = "Bulb",
		Material = Enum.Material.Neon,
	})
	p:AddTag("XmasBulb")
end

-- Hanging string of lights from a to b.
local function garland(a: Vector3, b: Vector3, n: number, sag: number)
	local function at(k: number): Vector3
		return a:Lerp(b, k) - Vector3.new(0, sag * 4 * k * (1 - k), 0)
	end
	for i = 1, n do
		local p, q = at((i - 1) / n), at(i / n)
		block(Vector3.new(0.12, 0.12, (q - p).Magnitude + 0.05), CFrame.lookAt((p + q) / 2, q), "#1F5B33")
		if i < n then
			bulb(q - Vector3.new(0, 0.28, 0))
		end
	end
end

-- Red and white striped cane, foot at cf; the hook bends toward cf's -Z. Returns the height of its top.
local function cane(cf: CFrame, s: number)
	local n = 0
	local function piece(at: CFrame, long: number)
		n += 1
		-- the stripes overlap in the bend: red is a little thicker, so no two faces share a plane and flicker
		local wide = if n % 2 == 0 then 0.66 else 0.76
		block(Vector3.new(wide, long, wide) * s, cf * at, if n % 2 == 0 then WHITE else RED)
	end
	for i = 0, 5 do
		piece(CFrame.new(0, (0.45 + i * 0.9) * s, 0), 0.92)
	end
	for i = 1, 4 do -- half circle, radius 1
		local angle = math.rad(i * 45 - 22.5)
		piece(CFrame.new(0, (5.4 + math.sin(angle)) * s, (math.cos(angle) - 1) * s) * CFrame.Angles(-angle, 0, 0), 0.86)
	end
end

local function present(cf: CFrame, size: number, color: string, ribbon: string)
	local h = size * 0.8
	block(Vector3.new(size, h, size), cf * CFrame.new(0, h / 2, 0), color, nil, { CanCollide = true })
	block(Vector3.new(size + 0.1, h + 0.1, size * 0.22), cf * CFrame.new(0, h / 2, 0), ribbon)
	block(Vector3.new(size * 0.22, h + 0.16, size + 0.16), cf * CFrame.new(0, h / 2, 0), ribbon)
	for _, side in { -1, 1 } do
		block(
			Vector3.new(size * 0.4, size * 0.18, size * 0.25),
			cf * CFrame.new(side * size * 0.2, h + size * 0.14, 0) * CFrame.Angles(0, 0, side * math.rad(28)),
			ribbon
		)
	end
end

local function snowman(cf: CFrame, scarf: string)
	local function ball(d: number, y: number)
		block(
			Vector3.one * d,
			cf * CFrame.new(0, y, 0),
			"#F7FBFF",
			nil,
			{ Shape = Enum.PartType.Ball, CanCollide = true }
		)
	end
	ball(3.4, 1.4)
	ball(2.5, 3.7)
	ball(1.9, 5.4)
	block(Vector3.new(2.2, 0.2, 2.2), cf * CFrame.new(0, 6.2, 0), "#22242E")
	block(Vector3.new(1.4, 1.2, 1.4), cf * CFrame.new(0, 6.85, 0), "#22242E")
	block(Vector3.new(1.46, 0.3, 1.46), cf * CFrame.new(0, 6.45, 0), RED)
	block(Vector3.new(0.3, 0.3, 1), cf * CFrame.new(0, 5.3, -1.3), "#FF8A2B")
	block(Vector3.new(1.9, 0.45, 1.9), cf * CFrame.new(0, 4.6, 0), scarf)
	block(Vector3.new(0.5, 1.4, 0.25), cf * CFrame.new(0.55, 4, -1.2), scarf)
	for _, side in { -1, 1 } do
		block(Vector3.new(0.28, 0.34, 0.2), cf * CFrame.new(side * 0.36, 5.75, -0.86), "#14161F")
		block(
			Vector3.new(2, 0.2, 0.2),
			cf * CFrame.new(side * 1.9, 4.2, 0) * CFrame.Angles(0, 0, side * math.rad(28)),
			"#7A4B2A"
		)
	end
	for i = 0, 2 do
		block(Vector3.one * 0.3, cf * CFrame.new(0, 3.2 + i * 0.5, -1.24 + math.abs(i - 1) * 0.08), "#14161F")
	end
end

-- Flat ring facing cf's -Z.
local function wreath(cf: CFrame, r: number)
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		local at = cf * CFrame.new(math.cos(a) * r, math.sin(a) * r, 0)
		block(Vector3.new(r * 0.62, r * 0.5, 0.7), at * CFrame.Angles(0, 0, a), if i % 2 == 0 then GREEN else "#2BBE5C")
		if i % 3 == 0 then
			bulb((at * CFrame.new(0, 0, -0.45)).Position, 0.4)
		end
	end
	for _, side in { -1, 1 } do
		block(
			Vector3.new(r * 0.6, r * 0.38, 0.4),
			cf * CFrame.new(side * r * 0.32, -r, -0.5) * CFrame.Angles(0, 0, side * math.rad(-24)),
			RED
		)
	end
	block(Vector3.new(r * 0.26, r * 0.32, 0.5), cf * CFrame.new(0, -r, -0.6), "#B81D28")
end

-- East lawn: the big tree. Walk in front of it to open the event panel.
local function bigTree()
	local at = Vector3.new(34, 0, -22)
	local tree = AnimalBuilder.build(Christmas.tree, 3)
	tree.Name = "ChristmasTree"
	tree:PivotTo(CFrame.new(at))
	tree.Parent = folder
	WorldService.part({
		Name = "TreeTrunk",
		Size = Vector3.new(6, 14, 6),
		Position = at + Vector3.new(0, 7, 0),
		Transparency = 1,
		CastShadow = false,
		Parent = folder,
	})
	local anchor = WorldService.part({
		Name = "TreeSign",
		Size = Vector3.one,
		Position = at + Vector3.new(0, 19.5, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		Parent = folder,
	})
	local sign = WorldService.billboard(
		anchor,
		`🎄 CHRISTMAS EVENT\nCatch all 32 fish: {Christmas.reward.luck}x Luck + {Christmas.reward.coins}x Gold FOREVER`,
		0,
		UDim2.fromScale(17, 4)
	)
	sign.TextColor3 = Color3.fromHex(Christmas.rarity.color)
	local colors = { { RED, GOLD }, { "#4FA3FF", WHITE }, { GREEN, RED }, { "#B05CFF", GOLD }, { WHITE, RED } }
	for i, spot in
		{
			{ -5.6, -4.8, 2.4 },
			{ -6.6, 4.2, 2 },
			{ -3, 6.6, 2.6 },
			{ -2.2, -7, 1.8 },
			{ 3.2, -6.8, 2.2 },
			{ 3.4, 6.8, 1.8 },
		}
	do
		local c = colors[(i - 1) % #colors + 1]
		present(CFrame.new(at + Vector3.new(spot[1], 0, spot[2])) * CFrame.Angles(0, i, 0), spot[3], c[1], c[2])
	end
	WorldService.walkZone(folder, CFrame.new(25.2, 0, -22) * CFrame.Angles(0, math.rad(90), 0), 7, 4.5, "christmas")
	snowman(CFrame.new(35, 0, -36) * CFrame.Angles(0, math.rad(70), 0), RED)
	snowman(CFrame.new(-38, 0, -33) * CFrame.Angles(0, math.rad(-120), 0), GREEN)
	snowman(CFrame.new(30, 0, -8) * CFrame.Angles(0, math.rad(60), 0), "#4FA3FF")
end

local function stalls(map: Instance)
	for _, name in { "RodShop", "Upgrades", "Shop" } do
		local model = map:FindFirstChild(name)
		local counter = model and model:FindFirstChild("Counter")
		if not (model and counter and counter:IsA("BasePart")) then
			continue
		end
		local origin = counter.CFrame * CFrame.new(0, -1.5, 1) -- buildStall's own origin
		local function at(x: number, y: number, z: number): Vector3
			return (origin * CFrame.new(x, y, z)).Position
		end
		garland(at(-5.2, 6.7, -3.7), at(5.2, 6.7, -3.7), 9, 0.3) -- front edge of the awning
		for _, x in { -5.3, 5.3 } do
			garland(at(x, 6.7, -3.6), at(x, 8.2, 2.4), 5, 0.2)
		end
		-- snow on the back half of the awning, its stripes still show in front
		block(
			Vector3.new(10.3, 0.5, 2.6),
			origin * CFrame.new(0, 8.15, 1.3) * CFrame.Angles(math.rad(-14), 0, 0),
			"#F4F9FF"
		)
	end
	for _, name in { "SellStand", "FeedbackStand" } do
		local model = map:FindFirstChild(name)
		local board = model and model:FindFirstChild("Board")
		if board and board:IsA("BasePart") then
			local w, h = board.Size.X / 2, board.Size.Y / 2
			local cf = board.CFrame * CFrame.new(0, -h, -0.35)
			garland((cf * CFrame.new(-w, 0, 0)).Position, (cf * CFrame.new(w, 0, 0)).Position, 8, 0.4)
			block(Vector3.new(w * 2 + 0.4, 0.4, 1), board.CFrame * CFrame.new(0, h + 0.2, 0), "#F4F9FF")
		end
	end
end

local function tanks()
	for _, plot in Workspace:WaitForChild("Plots"):GetChildren() do
		local base = plot:FindFirstChild("Base")
		if not (base and base:IsA("BasePart")) then
			continue
		end
		local corals = 0
		for _, p in plot:GetChildren() do
			if not p:IsA("BasePart") then
				continue
			end
			if p.Name == "Rim" then -- lights along the outside of every glass wall
				local out = p.CFrame:PointToObjectSpace(base.Position).X
				local x = if out > 0 then -0.7 else 0.7
				local n = math.max(2, math.round(p.Size.Z / 4))
				for i = 1, n do
					bulb((p.CFrame * CFrame.new(x, -0.45, ((i - 0.5) / n - 0.5) * p.Size.Z)).Position, 0.6)
				end
			elseif p.Name == "Arch" then
				wreath(CFrame.new(p.Position + Vector3.new(0, 0.2, -1.2)), 1.7)
			elseif p.Name == "Coral" and corals < 4 then
				corals += 1
				bulb(p.Position + Vector3.new(0, p.Size.Y / 2 + 0.15, 0), 0.45)
			end
		end
		local floor = base.CFrame * CFrame.new(0, base.Size.Y / 2, 0)
		for _, side in { -1, 1 } do -- a candy cane in the back corners, and one on each side of the door
			local x = side * (base.Size.X / 2 - 2.6)
			cane(floor * CFrame.new(x, 0, base.Size.Z / 2 - 2.6) * CFrame.Angles(0, math.rad(90 * side), 0), 0.9)
			cane(
				floor * CFrame.new(side * 6.4, -0.6, -base.Size.Z / 2 - 1.8) * CFrame.Angles(0, math.rad(90 * side), 0),
				1
			)
		end
	end
end

local function paths()
	-- candy canes along the way to the dock, lights between them
	for _, side in { -1, 1 } do
		local last: Vector3? = nil
		for _, z in { -8, -23, -39 } do
			local top = Vector3.new(side * 6.4, 5.2, z)
			if not (side < 0 and z == -8) then -- keep the way to the pond open
				cane(CFrame.new(side * 6.4, 0, z) * CFrame.Angles(0, math.rad(90 * side), 0), 1)
				if last then
					garland(last, top, 8, 0.9)
				end
				last = top
			end
		end
		-- along the shore, from the dock to the fence
		local a = Vector3.new(side * 9, 3.4, LAKE_NEAR + 0.8)
		for i = 1, 3 do
			local b = Vector3.new(side * (9 + i * (SHORE_X - 10) / 3), 3.4, LAKE_NEAR + 0.8)
			garland(a, b, 6, 0.7)
			cane(CFrame.new(b.X, 0, b.Z) * CFrame.Angles(0, math.rad(90 * side), 0), 0.62)
			a = b
		end
		cane(CFrame.new(side * 9, 0, LAKE_NEAR + 0.8) * CFrame.Angles(0, math.rad(90 * side), 0), 0.62)
		for z = LAKE_NEAR - 2, LAKE_NEAR - 30, -4 do -- dock edges
			bulb(Vector3.new(side * 7.1, 1.35, z), 0.6)
		end
	end
	local pond = Workspace.Map:FindFirstChild("TrainingPond")
	local center = pond and pond:FindFirstChild("SignAnchor")
	if center and center:IsA("BasePart") then
		local r = Economy.training.radius + 1.1
		for i = 1, 24 do
			local a = i / 24 * math.pi * 2
			bulb(center.Position + Vector3.new(math.cos(a) * r, 0.4, math.sin(a) * r), 0.6)
		end
		for i = 0, 3 do -- off the path side (east)
			local a = math.rad(70 + i * 73)
			cane(
				CFrame.new(center.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * (r + 0.9))
					* CFrame.Angles(0, -a, 0),
				0.8
			)
		end
	end
end

-- The Christmas road: icy blue cobbles with a few red and green ones, a candy stripe curb and a low snow bank, so it
-- stands out from the snow. Same routes as the dirt road it replaces (tools/blender/world_town.py, paths()).
local ROUTES = { -- x0, x1, z0, z1
	{ -5, 5, LAKE_NEAR - 2, 13 }, -- dock to the plot road
	{ -8, 8, -6, 10 }, -- spawn yard, into the road at the tanks
	{ -14, 0, -19.5, -12.5 }, -- pond
	{ 0, 16, -17, -9 }, -- Rod Shop
	{ 0, 11.5, -34, -26 }, -- Upgrades
	{ -11.5, 0, -37, -29 }, -- Shop
	{ 0, 13.5, -3.5, 5.5 }, -- sell stand
	{ -68, 68, 9, 19 }, -- in front of the tanks
}
local STONES = { "#7F97BE", "#7189B1", "#8DA4C9", "#7890B8" }
local GROUT = "#50648C"
local POND = Vector3.new(-20, 0, -16) -- WorldService TRAIN_CENTER

-- how far (x, z) is inside the road; negative outside
local function depth(x: number, z: number): number
	local best = -math.huge
	for _, r in ROUTES do
		best = math.max(best, math.min(x - r[1], r[2] - x, z - r[3], r[4] - z))
	end
	return best
end

local function road(map: Instance)
	for _, name in { "PathNorth", "PathPond", "PathSouth", "PlotRoad" } do
		local plain = map:FindFirstChild(name)
		if plain and plain:IsA("BasePart") then
			plain.Transparency = 1
		end
	end
	for _, slab in map:GetDescendants() do -- the plain slab in front of a stall would cover the cobbles
		if slab.Name == "Apron" and slab:IsA("BasePart") then
			slab.Transparency = 1
		end
	end
	local rng = Random.new(25)
	for i, r in ROUTES do -- a hair apart in height: they overlap
		block(
			Vector3.new(r[2] - r[1], 0.1, r[4] - r[3]),
			CFrame.new((r[1] + r[2]) / 2, 0.03 + i * 0.002, (r[3] + r[4]) / 2),
			GROUT
		)
	end
	local W, D = 3.4, 2.5
	for row = math.floor((LAKE_NEAR - 2) / D), math.ceil(19 / D) do
		local z = (row + 0.5) * D
		for col = -21, 21 do
			local x = (col + (row % 2) * 0.5) * W
			if depth(x, z) > 0.9 then
				local roll = rng:NextNumber()
				local color = if roll < 0.04
					then "#B8505C"
					elseif roll < 0.08 then "#4B8F6A"
					else STONES[rng:NextInteger(1, #STONES)]
				block(
					Vector3.new(W - 0.3 - rng:NextNumber() * 0.3, 0.1, D - 0.3 - rng:NextNumber() * 0.25),
					CFrame.new(x, 0.09 + rng:NextNumber() * 0.02, z)
						* CFrame.Angles(0, math.rad(rng:NextNumber(-2.5, 2.5)), 0),
					color
				)
			end
		end
	end
	-- candy stripe curb with small snow mounds, only where the other side is snow; the stall fronts stay open
	local function edge(x: number, z: number, outX: number, outZ: number, long: number, i: number)
		local tipX, tipZ = math.abs(outZ) * (long / 2 - 0.05), math.abs(outX) * (long / 2 - 0.05)
		if
			depth(x + outX * 0.2, z + outZ * 0.2) > 0
			or depth(x + outX * 0.2 + tipX, z + outZ * 0.2 + tipZ) > 0
			or depth(x + outX * 0.2 - tipX, z + outZ * 0.2 - tipZ) > 0
			or z < LAKE_NEAR + 1
			or (Vector3.new(x, 0, z) - POND).Magnitude < Economy.training.radius + 1
		then
			return
		end
		local out = Vector3.new(outX, 0, outZ)
		local curb = if outX == 0 then Vector3.new(long, 0.34, 0.5) else Vector3.new(0.5, 0.34, long)
		block(curb, CFrame.new(x, if outX == 0 then 0.11 else 0.12, z), if i % 2 == 0 then RED else WHITE)
		if i % 2 == 0 then
			local size = rng:NextNumber(2, 3) -- a ball sunk until only a low cap shows
			local at = Vector3.new(x, 0.36 - size / 2, z) + out * rng:NextNumber(1.2, 1.7)
			if depth(at.X, at.Z) < -0.9 then -- not on a neighbouring road
				block(Vector3.one * size, CFrame.new(at), "#D3DEED", nil, { Shape = Enum.PartType.Ball })
			end
		end
	end
	for _, r in { ROUTES[1], ROUTES[2], ROUTES[3], ROUTES[#ROUTES] } do
		local across = math.max(1, math.round((r[2] - r[1]) / 2))
		local along = math.max(1, math.round((r[4] - r[3]) / 2))
		local dx, dz = (r[2] - r[1]) / across, (r[4] - r[3]) / along
		for i = 1, across do
			edge(r[1] + (i - 0.5) * dx, r[3], 0, -1, dx, i)
			edge(r[1] + (i - 0.5) * dx, r[4], 0, 1, dx, i)
		end
		for i = 1, along do
			edge(r[1], r[3] + (i - 0.5) * dz, -1, 0, dz, i)
			edge(r[2], r[3] + (i - 0.5) * dz, 1, 0, dz, i)
		end
	end
end

function ChristmasWorld.start()
	if not ChristmasRules.active(Christmas, os.time()) then
		return
	end
	local map = Workspace:WaitForChild("Map")
	folder = Instance.new("Folder")
	folder.Name = "Christmas"
	road(map)
	bigTree()
	stalls(map)
	tanks()
	paths()
	folder.Parent = map
end

return ChristmasWorld
