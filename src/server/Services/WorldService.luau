--!strict
-- Builds the demo map in code (no hand-made place file) and hands out one plot per player.
-- Layout: spawn hub at origin, fishing lake + dock to -Z, player zoo plots in a row to +Z.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Eggs = require(ReplicatedStorage.Shared.Config.Eggs)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)

local PLOT_COUNT = 6 -- set the place's Max Players to 6 to match
local PLOT_SPACING = 34
local PLOT_Z = 42 -- tanks start 20 studs south of spawn
local PLOT_SIZE = Vector3.new(30, 0.6, 44)
local PAD_COLUMNS, PAD_ROWS, PAD_GAP = 4, 5, 7

-- Lake: a hole in the ground filled with terrain water. X and Z ranges in studs.
local LAKE_X = 42 -- half width, also the half width of the dock lawn
local LAKE_NEAR, LAKE_FAR = -42, -126 -- z of shore and far side
local LAKE_DEPTH = 24
local DOCK_LENGTH = 34
-- The world is a T: the dock lawn and lake (|x| < LAKE_X), then the wider aquarium row south of LAWN_END.
local ROW_X = 102 -- half width of the aquarium row
local LAWN_END, ROW_END = -4, 66 -- z where the row opens up, and the line behind the tanks
local HILL_OUT = 24 -- hill centers sit this far outside the border

export type Plot = {
	index: number,
	model: Model,
	pads: { BasePart },
	animals: Folder,
	decor: Folder, -- owner's decorations (ZooService)
	plants: Folder, -- owner's Plants upgrade tier (ZooService; client AquariumLife sways them)
	water: BasePart, -- tinted per owner by the Water upgrade (ZooService)
	signText: TextLabel,
	signIncome: TextLabel,
	signAvatar: ImageLabel,
	base: BasePart,
	expandLabel: TextLabel, -- set per owner by ZooService
	expandPrompt: ProximityPrompt, -- handled by EconomyService
	-- hero stand: the owner's top earner (ZooService)
	heroTop: BasePart,
	heroAnchor: BasePart,
	heroName: TextLabel,
	heroRate: TextLabel,
	heroModel: Folder,
	owner: Player?,
}

local plots: { Plot } = {}
local byPlayer: { [Player]: Plot } = {}
local dockPart: BasePart? = nil
local TRAIN_CENTER = Vector3.new(-20, 0, -16) -- left of the dock path, across from the Rod Shop

local WOOD = Color3.fromHex("#B27D52") -- soft honey wood; the dock deck is brighter
local INK = Color3.fromHex("#14161F")
local GRASS = Color3.fromHex("#7DB855")
local SAND = Color3.fromHex("#D6AE78")
-- blue-grey paths: yellow and white guide arrows on top read clearly (sand washed them out)
local PATH = Color3.fromHex("#56609C") -- dusty indigo: dark and cool against the warm grass, so the arrows read

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		if k ~= "Parent" then
			(p :: any)[k] = v
		end
	end
	p.Parent = props.Parent
	return p
end

local function billboard(adornee: BasePart, text: string, offsetY: number, size: UDim2): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.StudsOffsetWorldSpace = Vector3.new(0, offsetY, 0)
	gui.MaxDistance = 200
	gui.Adornee = adornee
	gui.Parent = adornee
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = text
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = INK
	stroke.Parent = label
	return label
end

-- Closed outline of the playable area, pushed `out` studs outward. The last leg is the far shore.
local function outline(out: number): { Vector3 }
	local lawn, row, far = LAKE_X + out, ROW_X + out, LAKE_FAR - out
	local shoulder, back = LAWN_END - out, ROW_END + out
	return {
		Vector3.new(lawn, 0, far),
		Vector3.new(lawn, 0, shoulder),
		Vector3.new(row, 0, shoulder),
		Vector3.new(row, 0, back),
		Vector3.new(-row, 0, back),
		Vector3.new(-row, 0, shoulder),
		Vector3.new(-lawn, 0, shoulder),
		Vector3.new(-lawn, 0, far),
		Vector3.new(lawn, 0, far),
	}
end

-- Ground only under the playable area and its ring of hills, with a rectangular hole for the lake.
local function buildGround()
	-- smooth terrain grass (top at y = 0); the lake basin is carved out of it below
	local terrain = Workspace.Terrain
	terrain:SetMaterialColor(Enum.Material.Grass, GRASS)
	terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromHex("#F1D39A"))
	pcall(function()
		(terrain :: any).Decoration = true -- animated grass blades (not settable everywhere)
	end)
	-- voxels are 4 studs with partial occupancy: this block puts the smooth surface at y = 0
	local margin = HILL_OUT + 20 -- past the outer foot of the hills
	for _, area in
		{
			{ LAKE_X + margin, LAKE_FAR - margin, LAWN_END },
			{ ROW_X + margin, LAWN_END - margin, ROW_END + margin },
		}
	do
		local halfX, z0, z1 = area[1], area[2], area[3]
		terrain:FillBlock(CFrame.new(0, -6, (z0 + z1) / 2), Vector3.new(halfX * 2, 8, z1 - z0), Enum.Material.Grass)
	end
	-- rolling hills hide everything past the border (terrain, so no parts)
	local ring, n = outline(HILL_OUT), 0
	for i = 1, #ring - 1 do
		local a, b = ring[i], ring[i + 1]
		local steps = math.ceil((b - a).Magnitude / 20)
		for k = 0, steps - 1 do
			n += 1
			local height = 10 + (n * 7) % 5
			terrain:FillBall(a:Lerp(b, k / steps) + Vector3.new(0, height - 20, 0), 20, Enum.Material.Grass)
		end
	end
	local lakeCenterZ = (LAKE_NEAR + LAKE_FAR) / 2
	local lakeSize = Vector3.new(LAKE_X * 2, LAKE_DEPTH, LAKE_NEAR - LAKE_FAR)
	-- sand walls under the ground slabs, so looking into the water doesn't show the void
	terrain:FillBlock(
		CFrame.new(0, -(LAKE_DEPTH + 4) / 2 - 1, lakeCenterZ),
		Vector3.new(lakeSize.X + 16, LAKE_DEPTH + 2, lakeSize.Z + 16),
		Enum.Material.Sand
	)
	-- water won't replace solid voxels, so carve the basin to air first
	terrain:FillBlock(CFrame.new(0, -LAKE_DEPTH / 2, lakeCenterZ), lakeSize, Enum.Material.Air)
	terrain:FillBlock(CFrame.new(0, -LAKE_DEPTH / 2, lakeCenterZ), lakeSize, Enum.Material.Water)
	terrain:FillBlock(
		CFrame.new(0, -LAKE_DEPTH - 2, lakeCenterZ),
		Vector3.new(lakeSize.X, 4, lakeSize.Z),
		Enum.Material.Sand
	)
end

-- Invisible walls all the way round (lake included) and a toy fence along the land side.
local function buildBorder(map: Folder)
	local folder = Instance.new("Folder")
	folder.Name = "Border"
	folder.Parent = map
	local function fence(name: string, cf: CFrame, size: Vector3, color: string)
		part({
			Name = name,
			Size = size,
			CFrame = cf,
			Color = Color3.fromHex(color),
			CanCollide = false, -- the wall around it does the blocking
			CanQuery = false,
			CastShadow = false,
			Parent = folder,
		})
	end
	local ring = outline(1)
	for i = 1, #ring - 1 do
		local a, b = ring[i], ring[i + 1]
		part({
			Name = "Wall",
			Size = Vector3.new(2, 100, (b - a).Magnitude + 2),
			CFrame = CFrame.lookAt((a + b) / 2, b) + Vector3.new(0, 20, 0),
			Transparency = 1,
			CastShadow = false,
			Parent = folder,
		})
		if i < #ring - 1 then -- no fence on the far shore; the lawn's sides stop at the water
			a = Vector3.new(a.X, 0, math.max(a.Z, LAKE_NEAR))
			b = Vector3.new(b.X, 0, math.max(b.Z, LAKE_NEAR))
			local cf, length = CFrame.lookAt((a + b) / 2, b), (b - a).Magnitude
			for _, y in { 1.5, 3 } do
				fence("Rail", cf + Vector3.new(0, y, 0), Vector3.new(0.5, 0.8, length), "#FFFFFF")
			end
			local steps = math.ceil(length / 12)
			for k = 0, steps do
				if k > 0 or i == 1 then -- corners belong to the leg that ends there
					fence(
						"FencePost",
						CFrame.new(a:Lerp(b, k / steps) + Vector3.yAxis * 2),
						Vector3.new(1.4, 4.4, 1.4),
						"#FF6B5E"
					)
				end
			end
		end
	end
end

local function buildDock(map: Folder)
	local deckZ = LAKE_NEAR - DOCK_LENGTH / 2 + 2
	dockPart = part({
		Name = "Dock",
		Size = Vector3.new(14, 1, DOCK_LENGTH),
		Position = Vector3.new(0, 0.5, deckZ),
		Color = Color3.fromHex("#E08A3C"),
		Material = Enum.Material.WoodPlanks,
		Parent = map,
	})
	-- glowing edge marks the fishing zone: standing anywhere on the dock shows the CAST button
	for _, edge in
		{
			{ Vector3.new(-7, 1.05, deckZ), Vector3.new(0.4, 0.1, DOCK_LENGTH) },
			{ Vector3.new(7, 1.05, deckZ), Vector3.new(0.4, 0.1, DOCK_LENGTH) },
			{ Vector3.new(0, 1.05, deckZ - DOCK_LENGTH / 2), Vector3.new(14, 0.1, 0.4) },
			{ Vector3.new(0, 1.05, deckZ + DOCK_LENGTH / 2), Vector3.new(14, 0.1, 0.4) },
		}
	do
		part({
			Name = "ZoneEdge",
			Position = edge[1],
			Size = edge[2],
			Color = Color3.fromHex("#FFB020"),
			Material = Enum.Material.Neon,
			CanCollide = false,
			CanQuery = false,
			Parent = map,
		})
	end
	for _, z in { LAKE_NEAR - 8, LAKE_NEAR - 20, LAKE_NEAR - DOCK_LENGTH + 4 } do
		for _, x in { -6.5, 6.5 } do
			part({
				Name = "Post",
				Size = Vector3.new(1, LAKE_DEPTH, 1),
				Position = Vector3.new(x, -LAKE_DEPTH / 2 + 1, z),
				Color = WOOD,
				Material = Enum.Material.Wood,
				Parent = map,
			})
		end
	end

	-- crates along the dock (decoration)
	local i = 0
	for _, z in { LAKE_NEAR - 10, LAKE_NEAR - 18, LAKE_NEAR - 26 } do
		for _, x in { -5.5, 5.5 } do
			i += 1
			part({
				Name = `Crate{i}`,
				Size = Vector3.new(2, 1.2, 2),
				Position = Vector3.new(x, 1.6, z),
				Color = Color3.fromHex("#C9A26B"),
				Material = Enum.Material.Wood,
				Parent = map,
			})
		end
	end

	local sign = part({
		Name = "DockSign",
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CanCollide = false,
		Position = Vector3.new(0, 15, LAKE_NEAR + 4),
		Color = WOOD,
		Material = Enum.Material.Wood,
		Parent = map,
	})
	local dockTitle = billboard(sign, "🎣 FISHING DOCK\nStand on the dock + press E", 0, UDim2.fromScale(14, 4))
	dockTitle.TextColor3 = Color3.fromHex("#FFD23F")
	-- zone list on a board on the shore right of the dock entrance, facing spawn. Out of the
	-- fishing camera's view (it looks out over the lake).
	local zones = part({
		Name = "ZoneSign",
		Size = Vector3.new(12, 6, 0.5),
		Position = Vector3.new(15, 5, LAKE_NEAR + 4),
		Color = WOOD,
		Material = Enum.Material.Wood,
		CanCollide = false,
		Parent = map,
	})
	local zoneText = {}
	for n, egg in Eggs do
		table.insert(zoneText, `{egg.name} {NumberFormat.short(egg.minDepth)}m`)
		table.insert(zoneText, if n % 2 == 0 then "\n" else "   ")
	end
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Back -- +Z, toward the shore
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 40
	surface.Parent = zones
	local zoneLabel = Instance.new("TextLabel")
	zoneLabel.Size = UDim2.fromScale(0.94, 0.9)
	zoneLabel.Position = UDim2.fromScale(0.03, 0.05)
	zoneLabel.BackgroundTransparency = 1
	zoneLabel.Font = Enum.Font.FredokaOne
	zoneLabel.TextScaled = true
	zoneLabel.TextColor3 = Color3.new(1, 1, 1)
	zoneLabel.TextStrokeTransparency = 0.2
	zoneLabel.Text = "EGG ZONES (cast depth)\n" .. table.concat(zoneText)
	zoneLabel.Parent = surface
end

-- Market stall with a striped awning; its prompt (named `name`) opens a panel on the client (WorldHints).
local function buildStall(map: Folder, name: string, pos: Vector3, stripe: string, label: string, objectText: string)
	local model = Instance.new("Model")
	model.Name = name
	local side = math.sign(pos.X)
	local origin = CFrame.new(pos) * CFrame.Angles(0, math.rad(90 * side), 0) -- faces the dock path (x = 0)
	local reach = math.abs(pos.X) - 7.5 -- path edge (x = 5) to the counter
	part({
		Name = "Apron",
		Size = Vector3.new(reach, 0.2, 8),
		Position = Vector3.new(side * (5 + reach / 2), 0.1, pos.Z),
		Color = PATH,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	local function at(x: number, y: number, z: number): CFrame
		return origin * CFrame.new(x, y, z)
	end
	local counter = part({
		Name = "Counter",
		Size = Vector3.new(10, 3, 3),
		CFrame = at(0, 1.5, -1),
		Color = WOOD,
		Material = Enum.Material.WoodPlanks,
		Parent = model,
	})
	for _, x in { -4.6, 4.6 } do
		for _, z in { -2.2, 2.2 } do
			part({
				Name = "Post",
				Size = Vector3.new(0.6, 7, 0.6),
				CFrame = at(x, 3.5, z),
				Color = WOOD,
				Parent = model,
			})
		end
	end
	for i = 0, 5 do -- stripes, tilted toward the front
		part({
			Name = "Awning",
			Size = Vector3.new(10 / 6, 0.3, 6),
			CFrame = at(-5 + (i + 0.5) * 10 / 6, 7.4, -0.5) * CFrame.Angles(math.rad(-14), 0, 0),
			Color = if i % 2 == 0 then Color3.fromHex(stripe) else Color3.fromHex("#FFF0D9"),
			Parent = model,
		})
	end
	local sign = billboard(counter, label, 8.5, UDim2.fromScale(9, 2.2))
	sign.TextColor3 = Color3.fromHex(stripe)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = "Open"
	prompt.ObjectText = objectText
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter
	model.Parent = map
end

-- AFK fishing pond: standing within Economy.training.radius raises Reach every second
-- (FishingService); the client plays an auto-fishing loop into the pond (PondFishing).
local function buildTrainingPond(map: Folder)
	local r = Economy.training.radius
	local model = Instance.new("Model")
	model.Name = "TrainingPond"
	local function disc(name: string, radius: number, height: number, color: Color3, props: { [string]: any }?)
		local p = part({
			Name = name,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(height, radius * 2, radius * 2),
			CFrame = CFrame.new(TRAIN_CENTER + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = color,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = model,
		})
		for k, v in props or {} do
			(p :: any)[k] = v
		end
		return p
	end
	disc("Ring", r + 0.6, 0.22, Color3.fromHex("#FF8A3D"), { Material = Enum.Material.Neon })
	disc("Beach", r, 0.3, Color3.fromHex("#F1D39A"), { Material = Enum.Material.Sand })
	disc("Water", 6, 0.45, Color3.fromHex("#3DB8FF"), {
		Material = Enum.Material.Glass,
		Transparency = 0.1,
		Reflectance = 0.15,
		CanCollide = true,
	})
	-- rock rim keeps players on the beach, facing the water
	local rocks = 16
	for i = 1, rocks do
		local angle = i / rocks * math.pi * 2
		part({
			Name = "Rock",
			Size = Vector3.new(2.6, 1 + (i % 3) * 0.3, 1.6),
			CFrame = CFrame.new(TRAIN_CENTER + Vector3.new(math.cos(angle) * 6.6, 0.5, math.sin(angle) * 6.6))
				* CFrame.Angles(0, -angle + math.rad(90), math.rad((i % 2) * 8)),
			Color = Color3.fromHex(if i % 2 == 0 then "#A0968A" else "#B9AE9F"),
			Material = Enum.Material.Slate,
			Parent = model,
		})
	end
	-- billboards need an unrotated adornee: on the rotated cylinders their world offset goes sideways
	local anchor = part({
		Name = "SignAnchor",
		Size = Vector3.new(1, 1, 1),
		Position = TRAIN_CENTER,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		Parent = model,
	})
	local sign =
		billboard(anchor, "🎣 AFK FISHING POND\nStand by the water: Reach goes up", 9, UDim2.fromScale(16, 3.4))
	sign.TextColor3 = Color3.fromHex("#FFB36B")
	model.Parent = map
end

-- Flat chevrons on the ground along a route; the client runs a light along them (WorldHints).
local function buildGuide(map: Folder, route: string, from: Vector3, to: Vector3, color: Color3)
	local folder = map:FindFirstChild("Guides") or Instance.new("Folder")
	folder.Name = "Guides"
	folder.Parent = map
	local dir = (to - from).Unit
	local count = math.floor((to - from).Magnitude / 6)
	for i = 0, count - 1 do
		local tip = from + dir * (i * 6 + 4)
		local cf = CFrame.lookAt(tip, tip + dir)
		for _, side in { -1, 1 } do
			part({
				Name = `Guide_{route}_{i + 1}`,
				Size = Vector3.new(0.7, 0.12, 3.2),
				CFrame = cf * CFrame.Angles(0, math.rad(40 * side), 0) * CFrame.new(0, 0.25, 1.5),
				Color = color,
				Material = Enum.Material.Neon,
				CanCollide = false,
				CanQuery = false,
				CastShadow = false,
				Parent = folder,
			})
		end
	end
end

local function buildMap()
	Lighting.ClockTime = 13
	Lighting.GeographicLatitude = 20
	Lighting.Brightness = 2.4
	-- cartoon preset: dark sides stay light grey-blue, soft shadows, mobile keeps view distance
	Lighting.Ambient = Color3.fromRGB(145, 148, 165)
	Lighting.OutdoorAmbient = Color3.fromRGB(158, 160, 172)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 0.5
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.4
	pcall(function() -- newer Lighting properties; not settable on every engine build
		(Lighting :: any).LightingStyle = (Enum :: any).LightingStyle.Soft;
		(Lighting :: any).PrioritizeLightingQuality = false
	end)
	local function effect(className: string, props: { [string]: any })
		local e = Instance.new(className)
		for k, v in props do
			(e :: any)[k] = v
		end
		e.Parent = Lighting
	end
	effect(
		"ColorCorrectionEffect",
		{ Saturation = 0.14, Contrast = 0.08, Brightness = 0, TintColor = Color3.fromRGB(255, 249, 240) }
	)
	effect("BloomEffect", { Intensity = 0.3, Size = 24, Threshold = 1.2 }) -- only Neon glows
	effect("Atmosphere", {
		Density = 0.24,
		Offset = 0.1,
		Color = Color3.fromRGB(196, 222, 242),
		Decay = Color3.fromRGB(146, 180, 214),
		Glare = 0,
		Haze = 1.2,
	})
	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.45
	clouds.Density = 0.8
	clouds.Color = Color3.fromHex("#FFF6EA")
	clouds.Parent = Workspace.Terrain

	local map = Instance.new("Folder")
	map.Name = "Map"
	map.Parent = Workspace

	buildGround()
	buildBorder(map)
	buildDock(map)
	-- staggered so no two signs overlap from the spawn view
	buildStall(map, "RodShop", Vector3.new(19, 0, -13), "#FF9F1C", "🎣 ROD SHOP", "Fishing Rods")
	buildStall(map, "Upgrades", Vector3.new(14, 0, -30), "#2F9BFF", "⭐ UPGRADES", "Reel & Income")
	buildStall(map, "Shop", Vector3.new(-14, 0, -33), "#FF5468", "🛒 SHOP", "Boosts & Lucky Charms")
	buildTrainingPond(map)
	-- yellow = the main goal (fish), white = everything else
	local yellow, white = Color3.fromHex("#FFD23F"), Color3.new(1, 1, 1)
	buildGuide(map, "Dock", Vector3.new(0, 0.2, -6), Vector3.new(0, 0.2, LAKE_NEAR + 2), yellow)
	local pondEdge = TRAIN_CENTER + Vector3.new(Economy.training.radius, 0.2, 0)
	buildGuide(map, "Train", Vector3.new(-5, 0.2, TRAIN_CENTER.Z), pondEdge, white)
	buildGuide(map, "Zoo", Vector3.new(0, 0.2, 6), Vector3.new(0, 0.2, PLOT_Z - PLOT_SIZE.Z / 2 - 8), white)

	part({
		Name = "PathNorth",
		Size = Vector3.new(10, 0.2, -LAKE_NEAR - 2),
		Position = Vector3.new(0, 0.1, (LAKE_NEAR - 2) / 2),
		Color = PATH,
		Material = Enum.Material.SmoothPlastic,
		Parent = map,
	})
	part({
		Name = "PathPond",
		Size = Vector3.new(-5 - pondEdge.X, 0.2, 6),
		Position = Vector3.new((pondEdge.X - 5) / 2, 0.1, TRAIN_CENTER.Z),
		Color = PATH,
		Material = Enum.Material.SmoothPlastic,
		Parent = map,
	})
	part({
		Name = "PathSouth", -- ends where PlotRoad starts
		Size = Vector3.new(10, 0.2, 4),
		Position = Vector3.new(0, 0.1, 7),
		Color = PATH,
		Material = Enum.Material.SmoothPlastic,
		Parent = map,
	})
	part({
		Name = "PlotRoad",
		Size = Vector3.new(PLOT_SPACING * PLOT_COUNT, 0.2, 10),
		Position = Vector3.new(0, 0.1, PLOT_Z - PLOT_SIZE.Z / 2 - 6),
		Color = SAND,
		Material = Enum.Material.Sand,
		Parent = map,
	})

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = Vector3.new(0, 0.5, 0)
	spawn.Color = Color3.fromHex("#EBCB94")
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = map

	local plotSign = part({
		Name = "PlotsSign",
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CanCollide = false,
		Position = Vector3.new(-14, 18, PLOT_Z - PLOT_SIZE.Z / 2 - 12),
		Color = WOOD,
		Material = Enum.Material.Wood,
		Parent = map,
	})
	billboard(plotSign, "🐠 YOUR AQUARIUM\nFish here earn coins", 0, UDim2.fromScale(14, 4))
end

-- Aquarium tank: glass walls (the front wall has a doorway so the owner can walk in among the fish),
-- a translucent water volume, a glowing rim, sand floor, coral, rocks, seaweed and bubble vents.
local TANK_H = 13
local WATER_COLOR = Color3.fromHex("#1E90FF") -- empty plot; owners get Config/Aquarium.water colors
local SAND_COLOR = Color3.fromHex("#D9B877") -- tank floor; tintWater shifts it toward the water color
local function aquarium(parent: Instance, cx: number, cz: number, sx: number, sz: number, gap: number): BasePart
	local y0 = PLOT_SIZE.Y
	local rim = Color3.fromHex("#4FD8FF")
	local function wall(a: Vector3, b: Vector3)
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt((a + b) / 2, b)
		part({
			Name = "Glass",
			Size = Vector3.new(0.4, TANK_H, len),
			CFrame = cf + Vector3.new(0, y0 + TANK_H / 2, 0),
			Color = Color3.fromHex("#BFF3FF"),
			Material = Enum.Material.Glass,
			Transparency = 0.75,
			CastShadow = false,
			Parent = parent,
		})
		part({
			Name = "Rim",
			Size = Vector3.new(0.9, 0.6, len + 0.9),
			CFrame = cf + Vector3.new(0, y0 + TANK_H, 0),
			Color = rim,
			Material = Enum.Material.Neon,
			Parent = parent,
		})
		part({
			Name = "Trim",
			Size = Vector3.new(1.4, 1.4, len + 1),
			CFrame = cf + Vector3.new(0, y0 + 0.7, 0),
			Color = Color3.fromHex("#2F7BFF"),
			Material = Enum.Material.SmoothPlastic,
			Parent = parent,
		})
	end
	local x0, x1, z0, z1 = cx - sx / 2, cx + sx / 2, cz - sz / 2, cz + sz / 2
	-- chunky toy frame: candy-pink round posts with sunny ball caps at the corners and the doorway
	local function post(x: number, z: number)
		part({
			Name = "Post",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(TANK_H + 0.6, 1.8, 1.8),
			CFrame = CFrame.new(x, y0 + (TANK_H + 0.6) / 2, z) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromHex("#FF5FA2"),
			Material = Enum.Material.SmoothPlastic,
			Parent = parent,
		})
		part({
			Name = "PostCap",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 2.6,
			Position = Vector3.new(x, y0 + TANK_H + 1, z),
			Color = Color3.fromHex("#FFD23F"),
			Material = Enum.Material.SmoothPlastic,
			CastShadow = false,
			Parent = parent,
		})
	end
	for _, c in { { x0, z0 }, { x1, z0 }, { x0, z1 }, { x1, z1 }, { cx - gap / 2, z0 }, { cx + gap / 2, z0 } } do
		post(c[1], c[2])
	end
	wall(Vector3.new(x0, 0, z0), Vector3.new(x0, 0, z1))
	wall(Vector3.new(x1, 0, z0), Vector3.new(x1, 0, z1))
	wall(Vector3.new(x0, 0, z1), Vector3.new(x1, 0, z1))
	wall(Vector3.new(x0, 0, z0), Vector3.new(cx - gap / 2, 0, z0))
	wall(Vector3.new(cx + gap / 2, 0, z0), Vector3.new(x1, 0, z0))
	part({
		Name = "Arch",
		Size = Vector3.new(gap + 1, 1.2, 1.2),
		Position = Vector3.new(cx, y0 + TANK_H, z0),
		Color = rim,
		Material = Enum.Material.Neon,
		Parent = parent,
	})
	local water = part({
		Name = "Water",
		Size = Vector3.new(sx - 0.8, TANK_H - 0.6, sz - 0.8),
		Position = Vector3.new(cx, y0 + (TANK_H - 0.6) / 2, cz),
		Color = WATER_COLOR,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.7, -- clear water, light tint
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
		Parent = parent,
	})
	local light = Instance.new("PointLight")
	light.Color = WATER_COLOR
	light.Range = 30
	light.Brightness = 0.8
	light.Shadows = false
	light.Parent = water
	local tierBurst = Instance.new("ParticleEmitter") -- aquarium upgrade celebration (WorldService.celebrate)
	tierBurst.Name = "TierBurst"
	tierBurst.Enabled = false
	tierBurst.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	tierBurst.LightEmission = 1
	tierBurst.Size = NumberSequence.new(1.2, 0)
	tierBurst.Lifetime = NumberRange.new(1.5, 2.5)
	tierBurst.Speed = NumberRange.new(4, 9)
	tierBurst.SpreadAngle = Vector2.new(60, 60)
	tierBurst.Parent = water

	-- decor along the side and back walls, clear of the pads
	local rng = Random.new(math.floor(cx * 7 + cz))
	local coralColors = { "#FF6B8A", "#FF9A3D", "#B05CFF", "#FFE45C", "#3ED3B0" }
	local function spot(): Vector3
		local side = rng:NextInteger(1, 3)
		if side == 1 then
			return Vector3.new(x0 + rng:NextNumber(1.2, 2.4), y0, rng:NextNumber(z0 + 4, z1 - 2))
		elseif side == 2 then
			return Vector3.new(x1 - rng:NextNumber(1.2, 2.4), y0, rng:NextNumber(z0 + 4, z1 - 2))
		end
		return Vector3.new(rng:NextNumber(x0 + 2, x1 - 2), y0, z1 - rng:NextNumber(1.2, 2.4))
	end
	for _ = 1, 4 do -- seaweed (the client sways it: AquariumLife); kept sparse so Plants tiers stand out
		local base = spot()
		local h = rng:NextNumber(3, 6)
		part({
			Name = "Seaweed",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(h, 0.9, 0.9),
			CFrame = CFrame.new(base + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromHex(if rng:NextNumber() < 0.5 then "#2EBE5A" else "#1E9E4A"),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			CastShadow = false,
			Parent = parent,
		})
	end
	for _ = 1, 4 do
		local base = spot()
		local r = rng:NextNumber(1, 2.2)
		part({
			Name = "Coral",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * r,
			Position = base + Vector3.new(0, r * 0.35, 0),
			Color = Color3.fromHex(coralColors[rng:NextInteger(1, #coralColors)]),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = parent,
		})
	end
	for _ = 1, 5 do
		local base = spot()
		part({
			Name = "Rock",
			Size = Vector3.new(rng:NextNumber(1.5, 3), rng:NextNumber(0.8, 1.6), rng:NextNumber(1.5, 3)),
			CFrame = CFrame.new(base + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0),
			Color = Color3.fromHex("#8A93A6"),
			Material = Enum.Material.Slate,
			CanCollide = false,
			Parent = parent,
		})
	end
	local pebbleColors = { "#FFFFFF", "#FFB3C7", "#9FE6FF", "#FFE08A", "#C7A6FF" }
	for _ = 1, 12 do -- candy pebbles on the sand
		local s = rng:NextNumber(0.7, 1.1)
		part({
			Name = "Pebble",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * s,
			Position = spot() + Vector3.new(0, s * 0.15, 0), -- half-buried
			Color = Color3.fromHex(pebbleColors[rng:NextInteger(1, #pebbleColors)]),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			CastShadow = false,
			Parent = parent,
		})
	end
	-- toy castle in the back-left corner: a keep, two round towers with ball roofs, a dark door
	local castle = Vector3.new(x0 + 3, y0, z1 - 2.3) -- tucked in the corner, behind decorSpot 1
	local function castlePart(name: string, shape: Enum.PartType, size: Vector3, cf: CFrame, hex: string)
		part({
			Name = name,
			Shape = shape,
			Size = size,
			CFrame = cf,
			Color = Color3.fromHex(hex),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = parent,
		})
	end
	local up = CFrame.Angles(0, 0, math.rad(90))
	castlePart(
		"Castle",
		Enum.PartType.Block,
		Vector3.new(3.4, 3, 2.4),
		CFrame.new(castle + Vector3.new(0, 1.5, 0)),
		"#FFE3B3"
	)
	for _, dx in { -1.9, 1.9 } do
		castlePart(
			"Castle",
			Enum.PartType.Cylinder,
			Vector3.new(4.4, 1.6, 1.6),
			CFrame.new(castle + Vector3.new(dx, 2.2, 0)) * up,
			"#FFC9DE"
		)
		castlePart(
			"Castle",
			Enum.PartType.Ball,
			Vector3.one * 2,
			CFrame.new(castle + Vector3.new(dx, 4.6, 0)),
			"#7B5CFF"
		)
	end
	castlePart(
		"Castle",
		Enum.PartType.Block,
		Vector3.new(1.1, 1.6, 0.3),
		CFrame.new(castle + Vector3.new(0, 0.8, -1.25)),
		"#5A3A8C"
	)
	for i = 1, 3 do
		local ventPos = Vector3.new(x0 + sx * i / 4, y0, z1 - 1.5)
		part({
			Name = "VentRing",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.5, 1.8, 1.8),
			CFrame = CFrame.new(ventPos + Vector3.new(0, 0.25, 0)) * up,
			Color = Color3.fromHex("#3ED3B0"),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			CastShadow = false,
			Parent = parent,
		})
		local vent = part({
			Name = "Vent",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 1.1,
			Position = ventPos + Vector3.new(0, 0.5, 0),
			Color = Color3.fromHex("#9FFFF0"),
			Material = Enum.Material.Neon,
			CanCollide = false,
			CastShadow = false,
			Parent = parent,
		})
		local bubbles = Instance.new("ParticleEmitter")
		bubbles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		bubbles.Size = NumberSequence.new(0.35)
		bubbles.Transparency = NumberSequence.new(0.3, 1)
		bubbles.Lifetime = NumberRange.new(3, 4)
		bubbles.Rate = 6
		bubbles.Speed = NumberRange.new(3, 4)
		bubbles.SpreadAngle = Vector2.new(8, 8)
		bubbles.Parent = vent
	end
	return water
end

-- Owner badge over a plot: round avatar headshot, name, coins per second.
local function ownerBadge(adornee: BasePart): (TextLabel, TextLabel, ImageLabel)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(12, 6)
	gui.MaxDistance = 220
	gui.Adornee = adornee
	gui.Parent = adornee
	local avatar = Instance.new("ImageLabel")
	avatar.AnchorPoint = Vector2.new(0.5, 0)
	avatar.Position = UDim2.fromScale(0.5, 0.18)
	avatar.Size = UDim2.fromScale(0.52, 0.52)
	avatar.SizeConstraint = Enum.SizeConstraint.RelativeYY
	avatar.BackgroundColor3 = Color3.fromHex("#2F9BFF")
	avatar.Visible = false
	avatar.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = avatar
	local ring = Instance.new("UIStroke")
	ring.Thickness = 4
	ring.Color = Color3.fromHex("#7CFF4F")
	ring.Parent = avatar
	-- reuse billboard()'s label styling, then move each label into the shared gui
	local function line(text: string, y: number, h: number): TextLabel
		local l = billboard(adornee, text, 0, UDim2.fromScale(1, 1))
		local tmp = l.Parent :: Instance
		l.Parent = gui
		tmp:Destroy()
		l.Position = UDim2.fromScale(0, y)
		l.Size = UDim2.fromScale(1, h)
		return l
	end
	local name = line("Empty plot", 0, 0.18)
	local income = line("", 0.72, 0.26)
	income.TextColor3 = Color3.fromHex("#7CFF4F")
	return name, income, avatar
end

local function buildPlots()
	local folder = Instance.new("Folder")
	folder.Name = "Plots"
	folder.Parent = Workspace

	for i = 1, PLOT_COUNT do
		local x = (i - (PLOT_COUNT + 1) / 2) * PLOT_SPACING
		local model = Instance.new("Model")
		model.Name = `Plot{i}`
		model.Parent = folder

		local base = part({
			Name = "Base",
			Size = PLOT_SIZE,
			Position = Vector3.new(x, PLOT_SIZE.Y / 2, PLOT_Z),
			Color = SAND_COLOR,
			Material = Enum.Material.Sand,
			Parent = model,
		})
		local water = aquarium(model, x, PLOT_Z, PLOT_SIZE.X, PLOT_SIZE.Z, 8)

		local frontZ = PLOT_Z - PLOT_SIZE.Z / 2 + 3
		local signPost = part({
			Name = "Sign",
			Size = Vector3.new(1, 1, 1),
			Transparency = 1,
			CanCollide = false,
			Position = Vector3.new(x, TANK_H + 5, frontZ - 3),
			Parent = model,
		})
		local signText, signIncome, signAvatar = ownerBadge(signPost)

		-- where a fresh catch teleports you (client CastGame), facing the tank's doorway
		local entrancePos = Vector3.new(x, 3, frontZ - 9)
		part({
			Name = "Entrance",
			Size = Vector3.new(1, 1, 1),
			Transparency = 1,
			CanCollide = false,
			CFrame = CFrame.lookAt(entrancePos, entrancePos + Vector3.zAxis),
			Parent = model,
		})
		-- Expand Tank stand: coins -> +1 fish slot (the "pens" upgrade), price grows exponentially
		local standPos = Vector3.new(x + 10, 0, frontZ - 9)
		part({
			Name = "ExpandBase",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(1, 5, 5),
			CFrame = CFrame.new(standPos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromHex("#2F9BFF"),
			Parent = model,
		})
		local stand = part({
			Name = "ExpandStand",
			Size = Vector3.new(2.4, 3.4, 2.4),
			Position = standPos + Vector3.new(0, 2.7, 0),
			Color = Color3.fromHex("#FFD23D"),
			Material = Enum.Material.Neon,
			Parent = model,
		})
		local expandLabel = billboard(stand, "🐟 EXPAND TANK", 4.5, UDim2.fromScale(8, 2.6))
		expandLabel.TextColor3 = Color3.fromHex("#FFD23D")
		local burst = Instance.new("ParticleEmitter") -- capacity purchase burst (EconomyService)
		burst.Name = "Burst"
		burst.Enabled = false
		burst.Color = ColorSequence.new(Color3.fromHex("#FFD23D"), Color3.fromHex("#7CFF4F"))
		burst.LightEmission = 1
		burst.Size = NumberSequence.new(0.8, 0)
		burst.Lifetime = NumberRange.new(0.8, 1.4)
		burst.Speed = NumberRange.new(14, 22)
		burst.SpreadAngle = Vector2.new(180, 180)
		burst.Parent = stand
		local expandPrompt = Instance.new("ProximityPrompt")
		expandPrompt.Name = "ExpandTank"
		expandPrompt.ActionText = "Upgrade Capacity"
		expandPrompt.ObjectText = "+1 fish slot"
		expandPrompt.HoldDuration = 0
		expandPrompt.MaxActivationDistance = 10
		expandPrompt.RequiresLineOfSight = false
		expandPrompt.Parent = stand

		-- Hero stand (mirror of the Expand stand): the owner's top earner on a glowing pedestal, with a
		-- big rarity-colored tag readable from the road. ZooService fills it per owner.
		local heroPos = Vector3.new(x - 10, 0, frontZ - 9)
		part({
			Name = "HeroBase",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(2, 5.5, 5.5),
			CFrame = CFrame.new(heroPos + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromHex("#E2DAEE"),
			Material = Enum.Material.SmoothPlastic,
			Parent = model,
		})
		local heroTop = part({
			Name = "HeroTop",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.4, 4.6, 4.6),
			CFrame = CFrame.new(heroPos + Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromHex("#B0B4C8"),
			Material = Enum.Material.Neon,
			CanCollide = false,
			CastShadow = false,
			Parent = model,
		})
		-- the top is rotated, so the tag hangs off an invisible unrotated anchor
		local heroAnchor = part({
			Name = "HeroAnchor",
			Size = Vector3.new(1, 1, 1),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Position = heroPos + Vector3.new(0, 2.4, 0),
			Parent = model,
		})
		local heroGui = Instance.new("BillboardGui")
		heroGui.Size = UDim2.fromScale(11, 4)
		heroGui.StudsOffsetWorldSpace = Vector3.new(0, 7.5, 0)
		heroGui.MaxDistance = 200
		heroGui.Adornee = heroAnchor
		heroGui.Parent = heroAnchor
		local function heroLine(y: number, h: number): TextLabel
			local l = billboard(heroAnchor, "", 0, UDim2.fromScale(1, 1))
			local tmp = l.Parent :: Instance
			l.Parent = heroGui
			tmp:Destroy()
			l.Position = UDim2.fromScale(0, y)
			l.Size = UDim2.fromScale(1, h)
			return l
		end
		local heroTitle = heroLine(0, 0.22)
		heroTitle.Text = "👑 TOP EARNER"
		heroTitle.TextColor3 = Color3.fromHex("#FFD23D")
		local heroName = heroLine(0.22, 0.4)
		local heroRate = heroLine(0.62, 0.38)
		heroRate.TextColor3 = Color3.fromHex("#7CFF4F")
		local heroModel = Instance.new("Folder")
		heroModel.Name = "Hero"
		heroModel.Parent = model

		local pads = {}
		for row = 1, PAD_ROWS do
			for col = 1, PAD_COLUMNS do
				local px = x + (col - (PAD_COLUMNS + 1) / 2) * PAD_GAP
				local pz = frontZ + 6 + (row - 1) * PAD_GAP
				table.insert(
					pads,
					part({
						Name = "Pad",
						Size = Vector3.new(6, 0.2, 6),
						Position = Vector3.new(px, PLOT_SIZE.Y + 0.1, pz),
						Transparency = 1, -- home spots for the fish (client AquariumLife swims them around)
						CanCollide = false,
						Parent = model,
					})
				)
			end
		end

		local animals = Instance.new("Folder")
		animals.Name = "Animals"
		animals.Parent = model
		local decor = Instance.new("Folder")
		decor.Name = "Decor"
		decor.Parent = model
		local plants = Instance.new("Folder")
		plants.Name = "Plants"
		plants.Parent = model

		table.insert(plots, {
			index = i,
			model = model,
			pads = pads,
			animals = animals,
			decor = decor,
			plants = plants,
			water = water,
			signText = signText,
			signIncome = signIncome,
			signAvatar = signAvatar,
			base = base,
			expandLabel = expandLabel,
			expandPrompt = expandPrompt,
			heroTop = heroTop,
			heroAnchor = heroAnchor,
			heroName = heroName,
			heroRate = heroRate,
			heroModel = heroModel,
			owner = nil,
		})
	end
	-- middle tanks are handed out first: the shortest walk back to the dock
	table.sort(plots, function(a, b)
		return math.abs(a.base.Position.X) < math.abs(b.base.Position.X)
	end)
end

local function assign(player: Player)
	for _, plot in plots do
		if plot.owner == nil then
			plot.owner = player
			byPlayer[player] = plot
			plot.model:SetAttribute("OwnerUserId", player.UserId)
			plot.signText.Text = player.DisplayName
			plot.signAvatar.Image = `rbxthumb://type=AvatarHeadShot&id={player.UserId}&w=150&h=150`
			plot.signAvatar.Visible = true
			return
		end
	end
	warn(`[WorldService] no free plot for {player.UserId}`)
end

-- The owner's Water upgrade color on everything readable from the dock: water volume, its light,
-- the neon rims and arch, the glass and the sand under the water.
local WHITE = Color3.new(1, 1, 1)
local function tintWater(plot: Plot, color: Color3)
	plot.water.Color = color
	local light = plot.water:FindFirstChildOfClass("PointLight")
	if light then
		light.Color = color
	end
	plot.base.Color = SAND_COLOR:Lerp(color, 0.3)
	for _, child in plot.model:GetChildren() do
		if child.Name == "Rim" or child.Name == "Arch" then
			(child :: BasePart).Color = color:Lerp(WHITE, 0.2)
		elseif child.Name == "Glass" then
			(child :: BasePart).Color = color:Lerp(WHITE, 0.6)
		end
	end
end

-- One-shot celebration in the tank (aquarium upgrade bought), in the given color.
local function celebrate(plot: Plot, color: Color3)
	local burst = plot.water:FindFirstChild("TierBurst") :: ParticleEmitter?
	if burst then
		burst.Color = ColorSequence.new(color:Lerp(WHITE, 0.3), color)
		burst:Emit(120)
	end
end

local function release(player: Player)
	local plot = byPlayer[player]
	if plot == nil then
		return
	end
	byPlayer[player] = nil
	plot.owner = nil
	plot.model:SetAttribute("OwnerUserId", nil)
	plot.signText.Text = "Empty plot"
	plot.signIncome.Text = ""
	plot.signAvatar.Visible = false
	plot.expandLabel.Text = "🐟 EXPAND TANK"
	plot.heroName.Text = ""
	plot.heroRate.Text = ""
	plot.heroTop.Color = Color3.fromHex("#B0B4C8")
	plot.heroModel:ClearAllChildren()
	plot.animals:ClearAllChildren()
	plot.decor:ClearAllChildren()
	plot.plants:ClearAllChildren()
	plot.plants:SetAttribute("Level", nil)
	plot.water:SetAttribute("Level", nil)
	tintWater(plot, WATER_COLOR)
end

local WorldService = {}

WorldService.tintWater = tintWater
WorldService.celebrate = celebrate

function WorldService.plotOf(player: Player): Plot?
	return byPlayer[player]
end

function WorldService.allPlots(): { Plot }
	return plots
end

-- Default home spot { x, z } (studs from the floor's center) for the i-th placed animal: the pad grid.
function WorldService.defaultSpot(plot: Plot, i: number): { x: number, z: number }
	local pad = plot.pads[(i - 1) % #plot.pads + 1]
	local p = plot.base.CFrame:PointToObjectSpace(pad.Position)
	local ring = (i - 1) // #plot.pads -- past the grid: nudge so fish don't stack
	return { x = p.X + ring * 1.5, z = p.Z + ring * 1.5 }
end

-- Floor offset for the d-th decoration: along the back wall, alternating sides.
function WorldService.decorSpot(plot: Plot, d: number): CFrame
	local half = plot.base.Size / 2
	local side = if d % 2 == 1 then -1 else 1
	local step = (d + 1) // 2
	return CFrame.new(side * (half.X - 4 - (step - 1) * 7), half.Y, half.Z - 4)
end

-- Floor offsets for up to 14 plants, the same every call for a plot (seeded by its index).
-- Two side bands, clear of the doorway, the centre walking lane and the back-wall decorations.
local PLANT_BANDS = { 1, 5, 3, 7, 2, 6, 4 } -- spread order: the first few already cover the floor
function WorldService.plantSpots(plot: Plot, n: number): { CFrame }
	local rng = Random.new(plot.index * 7919)
	local half = plot.base.Size / 2
	local zMin, zMax = -half.Z + 7, half.Z - 8
	local bandH = (zMax - zMin) / #PLANT_BANDS
	local spots = {}
	for i = 1, math.min(n, #PLANT_BANDS * 2) do
		local side = if i % 2 == 1 then -1 else 1
		local band = PLANT_BANDS[(i + 1) // 2]
		local x = side * rng:NextNumber(5.5, half.X - 3)
		local z = zMin + (band - rng:NextNumber(0.2, 0.8)) * bandH
		table.insert(spots, CFrame.new(x, half.Y, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
	end
	return spots
end

-- True when pos is over the plot's sand floor (inside the tank).
function WorldService.inPlot(plot: Plot, pos: Vector3): boolean
	local p = plot.base.CFrame:PointToObjectSpace(pos)
	return math.abs(p.X) <= plot.base.Size.X / 2 and math.abs(p.Z) <= plot.base.Size.Z / 2 and p.Y < 20
end

function WorldService.setPlotIncome(player: Player, perSecond: number)
	local plot = byPlayer[player]
	if plot then
		plot.signIncome.Text = `+{NumberFormat.short(perSecond)}/s`
	end
end

-- True when pos is on the dock (with a little slack for jumping and network lag).
function WorldService.onDock(pos: Vector3): boolean
	local dock = dockPart
	if dock == nil then
		return false
	end
	local p = dock.CFrame:PointToObjectSpace(pos)
	local half = dock.Size / 2
	return math.abs(p.X) <= half.X + 3 and math.abs(p.Z) <= half.Z + 3 and p.Y > -2 and p.Y < 14
end

-- True when pos is within the AFK training pond area.
function WorldService.inTrainingPond(pos: Vector3): boolean
	local d = pos - TRAIN_CENTER
	return Vector3.new(d.X, 0, d.Z).Magnitude <= Economy.training.radius and d.Y < 12
end

function WorldService.start()
	buildMap()
	buildPlots()
	Players.PlayerAdded:Connect(assign)
	for _, player in Players:GetPlayers() do
		assign(player)
	end
	Players.PlayerRemoving:Connect(release)
end

return WorldService
