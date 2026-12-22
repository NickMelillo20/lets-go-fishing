--!strict
-- The sculpted egg (ReplicatedStorage.AnimalModels.Egg, made by tools/blender/build_egg.py) in a ViewportFrame:
-- two shell halves with a zig-zag seam, wave bands, a starfish, a coral crown, a glowing core and hidden crack lines. Used as the dive lure and the hatch egg in the reveal.
-- egg:idle(now, shake, calm) bobs, sways, spins and squashes it; egg:crack(0..1) shows the cracks;
-- egg:setQuality(shine) dresses it for the egg's quality roll (plain / gold Shiny / rainbow Prismatic).
-- EggModel.new(color, { galaxy = true }) is the bought Prismatic Egg: a dark space shell with a nebula arm, stars and a rainbow rim.
-- EggModel.new(color, { christmas = true }) is the bought Christmas Egg (Visual/ChristmasEgg), with its own fixed colors.
-- egg:pop(layer, power, calm) hides it and throws shell shards out (callers add flash/rings/sound).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")

local Ui = require(script.Parent.Ui)
local AnimalBuilder = require(ReplicatedStorage.Shared.Visual.AnimalBuilder)
local ChristmasEgg = require(ReplicatedStorage.Shared.Visual.ChristmasEgg)
local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)

local INK = Color3.fromRGB(40, 30, 50)
local CENTER = Vector3.new(0, 0.35, 0) -- middle of the egg (bottom -1, top 1.75)

-- Egg outline, the same formula as radius() in build_egg.py.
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
	idle: (self: Egg, now: number, shake: number, calm: boolean) -> (),
	pop: (self: Egg, layer: Instance, power: number, calm: boolean) -> (),
	color: Color3,
	quality: string,
	band: { from: number, span: number }?, -- the hues a rainbow tier cycles
	shell: { BasePart }, -- tinted in the egg color
	speckles: { BasePart }, -- bands and pearls, a lighter tint
	top: { BasePart }, -- everything that lifts off when it opens
	core: Part, -- the light inside
	cracks: { Part },
	seed: number,
	galaxy: boolean, -- a bought egg's own look: setColor / setQuality leave the shell alone
	christmas: boolean,
}

task.spawn(function() -- the first egg must not pop in piece by piece
	ContentProvider:PreloadAsync({ ReplicatedStorage:WaitForChild("AnimalModels"):WaitForChild("Egg") })
end)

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
	local count = 14 -- 1.5 turns from the base to the crown
	local function point(i: number): Vector3
		return onSurface(i * 0.673, -0.75 + i * 0.16, 0.05).Position
	end
	for i = 1, count do
		local a, b = point(i - 1), point(i)
		local mid = (a + b) / 2
		local seg = Instance.new("Part")
		seg.Name = "Nebula"
		seg.Anchored, seg.CanCollide, seg.CanQuery, seg.CanTouch, seg.CastShadow = true, false, false, false, false
		seg.Material = Enum.Material.Neon
		seg.Size = Vector3.new(0.16 + 0.16 * math.sin(math.pi * i / count), 0.14, (b - a).Magnitude + 0.06)
		seg.CFrame = CFrame.lookAt(mid, b, Vector3.new(mid.X, 0, mid.Z)) -- flat on the shell
		seg.Parent = model
		table.insert(arm, seg)
		if mid.Y > 0.55 then -- above the seam: lifts off with the top
			table.insert(self.top, seg)
		end
	end
	for _, p in self.speckles do
		p.Material = Enum.Material.Neon
	end
	for _, p in self.shell do
		p.Reflectance = 0.15
		local stars = Instance.new("ParticleEmitter")
		stars.Name = "Stars"
		stars.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		stars.Shape = Enum.ParticleEmitterShape.Sphere
		stars.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		stars.Rate = 5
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
		stars.ZOffset = 0.4
		stars.Parent = p
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(210, 120, 255), 14, 1.5, false
	light.Parent = self.core
	local rim = Instance.new("Highlight")
	rim.FillTransparency = 1
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.Parent = model

	local function paint(t: number)
		for i, p in self.shell do
			p.Color = Color3.fromHSV(0.7 + 0.05 * math.sin(t * 0.6 + i), 0.8, 0.36)
		end
		for i, p in self.speckles do
			p.Color = Color3.fromHSV(0.71 + 0.21 * math.sin(i * 2 + t * 0.5), 0.6, 1)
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

-- The Christmas Egg in place of the sculpted shell: same height, same middle, front toward the camera.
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
	self.shell = { self.core } -- the hatch hangs its light and sparkles here
end

-- holderProps: AnchorPoint/Position/Size/ZIndex/Parent of the (transparent) holder frame,
-- plus galaxy = true for the Prismatic Egg look, or christmas = true for the Christmas Egg.
function EggModel.new(color: Color3, holderProps: { [string]: any }): Egg
	local holder = Ui.make("Frame", { BackgroundTransparency = 1 })
	for k, v in holderProps do
		if k ~= "galaxy" and k ~= "christmas" then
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
		speckles = {},
		top = {},
		cracks = {},
		seed = math.random() * 10,
		galaxy = false,
		christmas = false,
	}, EggModel) :: any

	local sculpt = ReplicatedStorage:WaitForChild("AnimalModels"):WaitForChild("Egg") :: Model
	for _, part in if holderProps.christmas then {} else sculpt:GetChildren() do
		local p = part:Clone() :: BasePart
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = model
		if p.Name == "Top" or p.Name == "Bottom" then
			table.insert(self.shell, p)
		elseif p.Name == "TopTrim" or p.Name == "BottomTrim" then
			table.insert(self.speckles, p)
		end
		if p.Name == "Top" or p.Name == "TopTrim" or p.Name == "Crown" then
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
		seg.CFrame = onSurface(a, h, 0.01) * CFrame.Angles(0, 0, math.rad(if i % 2 == 0 then 55 else -55))
		seg.Transparency = 1
		seg.Parent = model
		table.insert(self.cracks, seg)
	end
	model.Parent = vp
	self:setColor(color)
	if holderProps.galaxy then
		galaxy(self, model)
	elseif holderProps.christmas then
		christmas(self, model)
	end

	local cam = Ui.make("Camera", { FieldOfView = 30, Parent = vp })
	cam.CFrame = CFrame.lookAt(CENTER + Vector3.new(0, 0.6, -8), CENTER)
	vp.CurrentCamera = cam
	return self
end

function EggModel.setColor(self: Egg, color: Color3)
	if self.galaxy then
		return
	end
	self.color = color
	for _, p in self.shell do
		p.Color = color
	end
	local spot = color:Lerp(Color3.new(1, 1, 1), 0.55)
	for _, p in self.speckles do
		p.Color = spot
	end
	self.core.Color = color:Lerp(Color3.new(1, 1, 1), 0.7)
end

-- "None" keeps the plain egg; "Shiny" = gold shell with glowing speckles; "Prismatic" = rainbow
-- (idle() cycles the hue, 1 turn per 2 s).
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
	for _, p in self.speckles do
		p.Color = Color3.fromHex("#FFF6C8")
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
		return onSurface(side * 0.42 + zig, -0.85 + step * 0.3, 0.02).Position * flat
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

-- Call every frame. shake 0..1 = anticipation (harder wobble, faster jitter).
function EggModel.idle(self: Egg, now: number, shake: number, calm: boolean)
	local t = now + self.seed
	if self.quality == "Prismatic" then
		local hue = self:hue(now)
		self.color = Color3.fromHSV(hue, 0.55, 1)
		for _, p in self.shell do
			p.Color = self.color
		end
		for _, p in self.speckles do
			p.Color = Color3.fromHSV((hue + 0.5) % 1, 0.4, 1)
		end
	end
	if calm then
		self.model:PivotTo(CFrame.Angles(0, t * 0.5, 0))
		return
	end
	local sway = math.sin(t * 2.1) * 0.14 + math.sin(t * 37) * shake * 0.35
	local tilt = math.sin(t * 1.6) * 0.08
	-- pivot around the base so it rocks like a real egg
	self.model:PivotTo(
		CFrame.new(0, -1, 0) * CFrame.Angles(tilt, 0, sway) * CFrame.new(0, 1, 0) * CFrame.Angles(0, t * 0.7, 0)
	)
	-- bob + squash/stretch on the viewport (inside a fixed holder, so layout stays put)
	local squash = math.sin(t * 4.2) * (0.04 + shake * 0.06)
	self.vp.Size = UDim2.fromScale(1 - squash, 1 + squash)
	self.vp.Position = UDim2.new(0.5, math.sin(t * 1.3) * 4, 0.5, math.sin(t * 2.6) * 6 * (1 - shake))
end

-- Hide the egg and throw shell shards out of the holder's center. power ~ rarity order (1..8).
function EggModel.pop(self: Egg, layer: Instance, power: number, calm: boolean)
	self.vp.Visible = false
	if calm then
		return
	end
	local center = self.holder.AbsolutePosition + self.holder.AbsoluteSize / 2
	local origin = layer:IsA("GuiObject") and (layer :: GuiObject).AbsolutePosition or Vector2.zero
	local at = center - origin
	local rng = Random.new()
	local count = 8 + power * 2
	local base = self.holder.AbsoluteSize.X * 0.22
	for i = 1, count do
		local a = (i / count) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local d = (160 + power * 30) * rng:NextNumber(0.6, 1.1)
		local s = base * rng:NextNumber(0.5, 1)
		local shard = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(at.X, at.Y),
			Size = UDim2.fromOffset(s, s * rng:NextNumber(0.6, 1)),
			Rotation = rng:NextNumber(0, 360),
			BackgroundColor3 = if i % 3 == 0 then self.color:Lerp(Color3.new(1, 1, 1), 0.55) else self.color,
			ZIndex = self.holder.ZIndex + 2,
			Parent = layer,
		}, { Ui.corner(math.floor(s * 0.3)), Ui.shine() })
		local edge = Ui.stroke(INK, 3)
		edge.Parent = shard
		local life = rng:NextNumber(0.5, 0.75)
		TweenService
			:Create(edge, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })
			:Play()
		local tw = TweenService:Create(shard, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(at.X + math.cos(a) * d, at.Y + math.sin(a) * d + 60),
			Rotation = shard.Rotation + rng:NextNumber(-360, 360),
			BackgroundTransparency = 1,
		})
		tw:Play()
		tw.Completed:Once(function()
			shard:Destroy()
		end)
	end
end

return EggModel
