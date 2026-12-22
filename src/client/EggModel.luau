--!strict
-- The cube egg of an animal (Config/EggLooks drawn by Visual/Blocks/EggKit) in a ViewportFrame, with a glowing core and
-- hidden crack lines. Used as the hatch egg on the dock and in the Index.
-- EggModel.new(color, { species = id }) looks like that animal; setColor / setQuality / rainbow turn the whole egg into
-- one color and keep its light and dark cubes, so a gold egg still shows its face; egg:crack(0..1) shows the cracks.
-- EggModel.new(color, { galaxy = true }) is the bought Prismatic Egg: a dark space shell with a nebula arm, stars and a rainbow rim.
-- EggModel.new(color, { christmas = true }) is the bought Christmas Egg (Visual/ChristmasEgg), with its own fixed colors.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)
local AnimalBuilder = require(ReplicatedStorage.Shared.Visual.AnimalBuilder)
local ChristmasEgg = require(ReplicatedStorage.Shared.Visual.ChristmasEgg)
local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local EggKit = require(ReplicatedStorage.Shared.Visual.Blocks.EggKit)
local EggLooks = require(ReplicatedStorage.Shared.Config.EggLooks)

local INK = Color3.fromRGB(40, 30, 50)
local CENTER = Vector3.new(0, 0.35, 0) -- middle of the egg (bottom -1, top 1.75)
local CUBE = 2.75 / EggKit.HEIGHT -- studs
local GALAXY = { "#2A1760", "#8A5CF5!", "#4DF0FF!", "dots spots:3 dots:2" }
local SEAM = -1 + EggKit.SEAM * CUBE -- the top half lifts off here
local PLAIN = { "#FFF1D6", "#E8D3AE", "dots" }

-- Egg outline, the same formula as radius() in EggKit.
local function radiusAt(h: number): number
	local t = math.clamp((h - 0.375) / 1.375, -1, 1)
	return 1.04 * math.sqrt(1 - t * t) * (1 - 0.17 * t)
end

-- CFrame on the surface at angle a, height h, facing outward
local function onSurface(a: number, h: number, lift: number): CFrame
	local r = radiusAt(h) + lift
	local pos = Vector3.new(math.sin(a) * r, h, -math.cos(a) * r)
	return CFrame.lookAt(pos, pos + Vector3.new(pos.X, 0, pos.Z))
end

export type Egg = {
	holder: Frame,
	vp: ViewportFrame,
	model: Model,
	setColor: (self: Egg, color: Color3) -> (),
	setQuality: (self: Egg, shine: string) -> (),
	crack: (self: Egg, amount: number) -> (),
	veins: (self: Egg, color: Color3) -> (),
	rainbow: (self: Egg, hue: number) -> (),
	hue: (self: Egg, now: number) -> number,
	color: Color3,
	quality: string,
	band: { from: number, span: number }?, -- the hues a rainbow tier cycles
	shell: { BasePart }, -- every cube of the shell and the body parts
	shade: { number }, -- how light each of them is, 0..1
	top: { BasePart }, -- everything that lifts off when it opens
	core: Part, -- the light inside
	tall: number, -- top of the ears, horns or hat above the base, in studs
	cracks: { Part },
	seed: number,
	galaxy: boolean, -- a bought egg's own look: setColor / setQuality leave the shell alone
	christmas: boolean,
}

local EggModel = {}
EggModel.__index = EggModel

-- The Prismatic Egg (assets/robux/prismaticEgg.png): dark indigo shell, a nebula arm winding round it, star specks,
-- a purple-pink light and a rainbow rim. It paints itself, because the hatch poses the parts by hand and never
-- calls idle(); the loop ends when the model is destroyed. Reduced motion: painted once, no loop.
local function galaxy(self: any, model: Model)
	self.galaxy = true
	self.quality = "Galaxy"
	self.color = Color3.fromRGB(150, 90, 255) -- shards and shockwave
	self.core.Color = Color3.fromRGB(255, 200, 255)
	local arm: { BasePart } = {}
	local count = 26 -- cubes that wind 1.5 turns from the base to the crown
	for i = 1, count do
		local seg = Instance.new("Part")
		seg.Name = "Nebula"
		seg.Anchored, seg.CanCollide, seg.CanQuery, seg.CanTouch, seg.CastShadow = true, false, false, false, false
		seg.Material = Enum.Material.Neon
		seg.Size = Vector3.one * CUBE * (0.9 + 0.8 * math.sin(math.pi * i / count))
		seg.CFrame = CFrame.new(onSurface(i * 0.363, -0.75 + i * 0.086, 0.08).Position)
		seg.Parent = model
		table.insert(arm, seg)
		if seg.Position.Y > SEAM then -- lifts off with the top
			table.insert(self.top, seg)
		end
	end
	local stars = Instance.new("ParticleEmitter")
	stars.Name = "Stars"
	stars.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	stars.Shape = Enum.ParticleEmitterShape.Sphere
	stars.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	stars.Rate = 10
	stars.Lifetime = NumberRange.new(0.7, 1.3)
	stars.Speed = NumberRange.new(0)
	stars.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0.5),
		NumberSequenceKeypoint.new(1, 0),
	})
	stars.Color = ColorSequence.new(Color3.fromRGB(235, 225, 255))
	stars.LightEmission = 1
	stars.LockedToPart = true
	stars.ZOffset = 1.2 -- the core is inside the shell
	stars.Parent = self.core
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(210, 120, 255), 14, 1.5, false
	light.Parent = self.core
	local rim = Instance.new("Highlight")
	rim.FillTransparency = 1
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.Parent = model

	local function paint(t: number)
		for i, p in self.shell do
			p.Color = if p.Material == Enum.Material.Neon
				then Color3.fromHSV(0.71 + 0.21 * math.sin(i * 2 + t * 0.5), 0.6, 1)
				else Color3.fromHSV(0.7 + 0.05 * math.sin(t * 0.6 + i), 0.8, 0.36)
		end
		for i, seg in arm do -- teal, blue, violet, pink running up the arm: it looks like it turns
			seg.Color = Color3.fromHSV(0.71 + 0.21 * math.sin(i * 0.55 - t * 1.2), 0.7, 1)
		end
		rim.OutlineColor = Color3.fromHSV((t * 0.25) % 1, 0.8, 1)
	end
	paint(self.seed)
	if Ui.calm() then
		return
	end
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function()
		if model.Parent == nil then
			conn:Disconnect()
			return
		end
		paint(os.clock() + self.seed)
	end)
	model.Destroying:Once(function()
		conn:Disconnect()
	end)
end

-- The Christmas Egg in place of the cube shell: same height, same middle, front toward the camera.
local function christmas(self: any, model: Model)
	self.galaxy, self.christmas = true, true
	self.color = Color3.fromHex("#E8313A") -- shards and shockwave
	local egg = ChristmasEgg.build(2.75)
	for _, child in egg:GetChildren() do
		local p = child :: BasePart
		p.CFrame += Vector3.new(0, 0.375, 0)
		if p.Position.Y > 0.5 then -- above the seam: lifts off when it opens
			table.insert(self.top, p)
		end
		p.Parent = model
	end
	egg:Destroy()
	self.core.Size = Vector3.one * 1.2 -- inside the narrower shell
	self.core.Color = Color3.fromHex("#FFE27A")
	self.tall = 2.75
end

-- holderProps: AnchorPoint/Position/Size/ZIndex/Parent of the (transparent) holder frame,
-- plus one of: species = id for the egg of an animal, galaxy = true for the Prismatic Egg, christmas = true for the
-- Christmas Egg. The two bought eggs win over species: the animal inside is a surprise.
function EggModel.new(color: Color3, holderProps: { [string]: any }): Egg
	local holder = Ui.make("Frame", { BackgroundTransparency = 1 })
	for k, v in holderProps do
		if k ~= "galaxy" and k ~= "species" and k ~= "christmas" then
			(holder :: any)[k] = v
		end
	end
	local vp = Ui.make("ViewportFrame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(170, 170, 185),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-0.6, -1, 0.7),
		ZIndex = holder.ZIndex,
		Parent = holder,
	})
	local model = Instance.new("Model")
	local self = setmetatable({
		holder = holder,
		vp = vp,
		model = model,
		color = color,
		quality = "None",
		band = nil,
		shell = {},
		shade = {},
		tall = 0,
		top = {},
		cracks = {},
		seed = math.random() * 10,
		galaxy = false,
		christmas = false,
	}, EggModel) :: any

	local look = if holderProps.galaxy then GALAXY else EggLooks[holderProps.species] or PLAIN
	for _, b in if holderProps.christmas then {} else EggKit.build(look) do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Material = if b.glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Color = Color3.fromHex(b.color)
		p.Size = Vector3.new(b.w, b.h, b.l) * CUBE
		p.CFrame = CFrame.new(b.x * CUBE, -1 + b.y * CUBE, b.z * CUBE)
		p.Parent = model
		self.tall = math.max(self.tall, (b.y + b.h / 2) * CUBE)
		table.insert(self.shell, p)
		table.insert(self.shade, p.Color.R * 0.3 + p.Color.G * 0.59 + p.Color.B * 0.11)
		if b.top then
			table.insert(self.top, p)
		end
	end
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Shape = Enum.PartType.Ball
	core.Anchored, core.CanCollide, core.CanQuery, core.CanTouch, core.CastShadow = true, false, false, false, false
	core.Material = Enum.Material.Neon
	core.Size = Vector3.one * 1.5
	core.CFrame = CFrame.new(0, 0.35, 0)
	core.Parent = model
	self.core = core
	model.WorldPivot = CFrame.new()
	-- crack: zigzag ring around the front, hidden until crack()
	for i = 1, 14 do
		local a = -2.1 + (i - 1) * (4.2 / 13)
		local h = 0.55 + (if i % 2 == 0 then 0.14 else -0.14)
		local seg = Instance.new("Part")
		seg.Anchored = true
		seg.CanCollide = false
		seg.Material = Enum.Material.SmoothPlastic
		seg.Color = INK
		seg.Size = Vector3.new(0.07, 0.42, 0.05)
		seg.CFrame = onSurface(a, h, 0.12) * CFrame.Angles(0, 0, math.rad(if i % 2 == 0 then 55 else -55))
		seg.Transparency = 1
		seg.Parent = model
		table.insert(self.cracks, seg)
	end
	model.Parent = vp
	core.Color = color:Lerp(Color3.new(1, 1, 1), 0.7)
	if holderProps.galaxy then
		galaxy(self, model)
	elseif holderProps.christmas then
		christmas(self, model)
	elseif holderProps.species then
		self.color = Color3.fromHex(look[1])
	end

	local cam = Ui.make("Camera", { FieldOfView = 30, Parent = vp })
	cam.CFrame = CFrame.lookAt(CENTER + Vector3.new(-3.2, 1.4, -9.4), CENTER + Vector3.new(0, 0.15, 0))
	vp.CurrentCamera = cam
	return self
end

-- the whole egg in one color, light cubes lighter and dark cubes darker
function EggModel.setColor(self: Egg, color: Color3)
	if self.galaxy then
		return
	end
	self.color = color
	local dark, light = color:Lerp(Color3.new(0, 0, 0), 0.55), color:Lerp(Color3.new(1, 1, 1), 0.3)
	for i, p in self.shell do
		local shade = self.shade[i]
		p.Color = if shade < 0.4 then dark:Lerp(color, shade / 0.4) else color:Lerp(light, (shade - 0.4) / 0.6)
	end
	self.core.Color = color:Lerp(Color3.new(1, 1, 1), 0.7)
end

-- one step of the rainbow: the hue climbs up the egg
function EggModel.rainbow(self: Egg, hue: number)
	self.color = Color3.fromHSV(hue, 0.55, 1)
	for i, p in self.shell do
		p.Color = Color3.fromHSV((hue + i / #self.shell * 0.35) % 1, 0.6, 0.4 + 0.6 * self.shade[i])
	end
end

-- "None" keeps the egg as it is; "Shiny" = gold; "Prismatic" = rainbow (the owner calls rainbow(hue(now)) every frame).
function EggModel.setQuality(self: Egg, shine: string)
	local tier = AnimalStats.shine[shine]
	self.quality = if tier and tier.indexAs == "Prismatic" then "Prismatic" else shine -- rainbow tiers
	self.band = AnimalBuilder.HUES[shine]
	if self.galaxy then
		self.quality = "Galaxy" -- not "Prismatic": that would repaint the shell rainbow
		return
	end
	if shine == "None" or tier == nil then
		return
	end
	if self.quality ~= "Prismatic" then
		self:setColor(Color3.fromHex(tier.color :: string))
	end
end

-- 0 = whole, 1 = fully cracked (segments appear from the middle outward)
function EggModel.crack(self: Egg, amount: number)
	local n = #self.cracks
	local shown = math.floor(math.clamp(amount, 0, 1) * n + 0.5)
	for i, seg in self.cracks do
		local fromMid = math.abs(i - (n + 1) / 2) * 2
		seg.Transparency = if fromMid < shown then 0 else 1
	end
end

-- Turns the crack ring into two glowing jagged cracks that climb the front from the bottom (world hatch).
function EggModel.veins(self: Egg, color: Color3)
	local half = #self.cracks // 2
	local flat = if self.christmas then Vector3.new(0.85, 1, 0.85) else Vector3.one -- its shell is flatter in front
	local function point(side: number, step: number): Vector3
		local zig = if step % 2 == 0 then 0.17 else -0.17
		local lift = if self.christmas then 0.02 else 0.14 -- over the cubes
		return onSurface(side * 0.42 + zig, -0.85 + step * 0.3, lift).Position * flat
	end
	for i, seg in self.cracks do
		local side = if i <= half then 1 else -1
		local step = if i <= half then half - i else i - half - 1 -- crack() starts at the middle index = the bottom
		local a, b = point(side, step), point(side, step + 1)
		seg.Material = Enum.Material.Neon
		seg.Color = color
		seg.Size = Vector3.new(0.11, 0.09, (b - a).Magnitude + 0.05)
		seg.CFrame = CFrame.lookAt((a + b) / 2, b)
	end
end

-- Prismatic runs the whole wheel; Celestial and Cosmic swing inside their own colors, like the animals.
function EggModel.hue(self: Egg, now: number): number
	local band = self.band
	if band and band.span < 1 then
		return band.from + band.span * (0.5 + 0.5 * math.sin(now * 3))
	end
	return (now * 0.5) % 1
end

return EggModel
