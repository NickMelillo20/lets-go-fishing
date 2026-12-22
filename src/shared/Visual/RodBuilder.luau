--!strict
-- Builds the fishing rod Model for a rod level (1 = Twig Rod). Sculpted rods come from
-- ReplicatedStorage.RodModels (tools/pack_rods.luau): one Model per sculpt named "1".."29" with
-- MeshParts Body and Glow placed in rod space (tip toward -Z, origin mid-rod) and Vector3
-- attributes Tip and Grip. Without them the rod is drawn from parts, as before.
-- The result: Model "FishingRod", PrimaryPart "Handle" with Attachments "Tip" and "Grip",
-- every other part welded to the Handle, nothing collides. Display rods get the still layers of Config/RodFx.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RodLooks = require(ReplicatedStorage.Shared.Config.RodLooks)
local RodFx = require(ReplicatedStorage.Shared.Config.RodFx)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)

-- RodModels are named by sculpt number (tools/blender/rod_meshes.py RODS order): 1..17 Twig..Trident, then
-- 18..29 Willow, Reed, Cork, Brass, Ember, Glacier, Atlantean, Bone, Dragonscale, Stormforged, Starlight, Void.
local SCULPT: { [string]: number } = {}
for i, id in
	{
		"Twig",
		"Bamboo",
		"Driftwood",
		"Fiberglass",
		"Seaglass",
		"Carbon",
		"Coral",
		"Tidecaller",
		"Pearl",
		"Riptide",
		"Storm",
		"Nautilus",
		"Abyssal",
		"Kraken",
		"Maelstrom",
		"Leviathan",
		"Trident",
		"Willow",
		"Reed",
		"Cork",
		"Brass",
		"Ember",
		"Glacier",
		"Atlantean",
		"Bone",
		"Dragonscale",
		"Stormforged",
		"Starlight",
		"Void",
	}
do
	SCULPT[id] = i
end
-- Until RodModels is repacked with sculpts 18..29, those rods borrow the nearest older sculpt.
local BORROW: { [string]: number } = {
	Willow = 2,
	Reed = 2,
	Cork = 3,
	Brass = 4,
	Ember = 11,
	Glacier = 12,
	Atlantean = 13,
	Bone = 14,
	Dragonscale = 15,
	Stormforged = 16,
	Starlight = 16,
	Void = 17,
}

local RodBuilder = {}

local function visualOnly(p: BasePart)
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
end

local function block(model: Model, name: string, size: Vector3, z: number, color: string, neon: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = CFrame.new(0, 0, z)
	p.Color = Color3.fromHex(color)
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Parent = model
	return p
end

-- Rod 1 is exactly the old rod: a wooden stick with a yellow neon tip.
local function fromParts(model: Model, level: number, look: RodLooks.RodLook): (BasePart, Vector3, Vector3)
	local handle = block(model, "Body", Vector3.new(0.25, 0.25, 7), 0, look.body, false)
	handle.Material = if level == 1 then Enum.Material.Wood else Enum.Material.SmoothPlastic
	block(model, "Glow", Vector3.new(0.3, 0.3, 0.6), -3.5, look.glow, true)
	if level > 1 then
		block(model, "Grip", Vector3.new(0.36, 0.36, 1.6), 2.6, look.grip, false)
	end
	return handle, Vector3.new(0, 0, -3.5), Vector3.new(0, 0, 3)
end

local function colors(from: string, to: string?): ColorSequence
	return ColorSequence.new(Color3.fromHex(from), Color3.fromHex(to or from))
end

-- One Config/RodFx particle layer. Starts disabled.
function RodBuilder.puff(p: RodFx.Puff, parent: Instance): ParticleEmitter
	local kind = (RodFx.KINDS :: any)[p.kind]
	local e = Instance.new("ParticleEmitter")
	e.Texture = `rbxasset://textures/particles/{kind.texture}.dds`
	e.Color = colors(p.color, p.to)
	e.LightEmission = kind.glow
	e.Size = NumberSequence.new(kind.size[1], kind.size[2])
	e.Transparency = NumberSequence.new(kind.fade, 1)
	e.Lifetime = NumberRange.new(kind.life[1], kind.life[2])
	e.Speed = NumberRange.new(kind.speed * 0.5, kind.speed)
	e.Acceleration = Vector3.new(0, kind.rise, 0)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-60, 60)
	if parent:IsA("BasePart") then
		e.Shape = Enum.ParticleEmitterShape.Box
	end
	e.Rate = p.rate
	e.Enabled = false
	e.Parent = parent
	return e
end

-- The two light curves of a rod's `beam`, bulging to opposite sides. Start disabled.
function RodBuilder.beams(beam: RodFx.Beam, a0: Attachment, a1: Attachment, parent: Instance): { Beam }
	local made = {}
	for _, side in { 1, -1 } do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.Color = colors(beam.color, beam.to)
		b.LightEmission = 0.3 -- more washes the color out to white against a bright sky
		b.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.7),
			NumberSequenceKeypoint.new(0.5, 0.15),
			NumberSequenceKeypoint.new(1, 0.5),
		})
		b.FaceCamera = true
		b.Segments = 14
		b.Width0, b.Width1 = beam.width, beam.width
		b.CurveSize0, b.CurveSize1 = side * beam.size, side * beam.size
		b.Enabled = false
		b.Parent = parent
		table.insert(made, b)
	end
	return made
end

-- Where the beam starts and ends on the rod, both looking along it.
function RodBuilder.beamAxis(tip: Attachment, grip: Attachment): (CFrame, CFrame)
	local from = grip.Position:Lerp(tip.Position, 0.25)
	return CFrame.lookAt(from, tip.Position), CFrame.lookAt(tip.Position, tip.Position * 2 - from)
end

-- The soft shine around the rod: one camera-facing strip with a round spot stretched over it. Starts disabled.
function RodBuilder.glow(glow: { color: string, width: number }, tip: Attachment, grip: Attachment): { Instance }
	local along = tip.Position - grip.Position
	local out = along.Unit -- far past both ends, where the spot fades out; more at the tip, the hand hides the grip
	local a0, a1, b = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	a0.Position, a1.Position = grip.Position - out * 1.2, tip.Position + out * 3.2
	a0.Parent, a1.Parent = tip.Parent, tip.Parent
	b.Name = "Shine"
	b.Attachment0, b.Attachment1 = a0, a1
	b.Texture = "rbxasset://textures/particles/explosion01_implosion_main.dds"
	b.TextureMode = Enum.TextureMode.Stretch
	b.TextureLength = 1
	b.TextureSpeed = 0
	b.Color = colors(glow.color)
	b.Transparency = NumberSequence.new(0.15)
	b.LightEmission = 0.5
	b.FaceCamera = true
	b.Segments = 1
	b.Width0, b.Width1 = glow.width, glow.width
	b.Enabled = false
	b.Parent = tip.Parent
	return { b, a0, a1 }
end

function RodBuilder.light(fx: RodFx.Fx, tip: Attachment): PointLight
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex(if fx.tip then fx.tip.color else "#FFFFFF")
	light.Brightness = fx.light or 0
	light.Range = 4 + (fx.light or 0) * 2 -- small: a bigger light floods the rod and bleaches it
	light.Shadows = false
	light.Parent = tip
	return light
end

-- Rods on display (shop wall, shopkeepers): the still layers of the same Config/RodFx the held rod has.
local function display(handle: BasePart, tip: Attachment, grip: Attachment, fx: RodFx.Fx)
	local shine = RodBuilder.glow(fx.glow, tip, grip)[1] :: Beam
	shine.Enabled = true
	if fx.tip then
		RodBuilder.puff(fx.tip, tip).Enabled = true
	end
	if fx.shaft then
		RodBuilder.puff(fx.shaft, handle).Enabled = true
	end
	if fx.light then
		RodBuilder.light(fx, tip)
	end
	if fx.beam then
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.CFrame, a1.CFrame = RodBuilder.beamAxis(tip, grip)
		a0.Parent, a1.Parent = handle, handle
		for _, b in RodBuilder.beams(fx.beam, a0, a1, handle) do
			b.Enabled = true
		end
	end
end

-- bare: no effects. Held rods are bare: each client adds Config/RodFx itself (src/client/RodFx.luau).
function RodBuilder.build(level: number, bare: boolean?): Model
	level = math.clamp(level, 1, #RodLooks)
	local look = RodLooks[level]
	local model = Instance.new("Model")
	model.Name = "FishingRod"
	model:SetAttribute("Level", level)
	local folder = ReplicatedStorage:FindFirstChild("RodModels")
	local rod = Economy.rods[level]
	local sculptAt = rod and SCULPT[rod.id]
	local sculpt = folder and sculptAt and folder:FindFirstChild(tostring(sculptAt))
	if not sculpt and folder and rod and BORROW[rod.id] then
		sculpt = folder:FindFirstChild(tostring(BORROW[rod.id]))
	end
	local handle: BasePart, tipAt: Vector3, gripAt: Vector3
	if sculpt and sculpt:FindFirstChild("Body") then
		for _, p in sculpt:GetChildren() do
			if p:IsA("BasePart") then
				p:Clone().Parent = model
			end
		end
		handle = model:FindFirstChild("Body") :: BasePart
		tipAt = sculpt:GetAttribute("Tip") or Vector3.new(0, 0, -3.5)
		gripAt = sculpt:GetAttribute("Grip") or Vector3.new(0, 0, 3)
	else
		handle, tipAt, gripAt = fromParts(model, level, look)
	end
	handle.Name = "Handle"
	model.PrimaryPart = handle
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			visualOnly(p)
			if p.Name == "Glow" then
				p.Material = Enum.Material.Neon
			end
			if p ~= handle then -- parts are already in place (rod space): weld them as they are
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = handle, p
				w.Parent = p
			end
		end
	end
	handle.CastShadow = true
	local tip, grip = Instance.new("Attachment"), Instance.new("Attachment")
	tip.Name, grip.Name = "Tip", "Grip"
	-- in rod space, rotation included: a sculpted Body may be turned inside its own part (importer)
	tip.CFrame = handle.CFrame:ToObjectSpace(CFrame.new(tipAt))
	grip.CFrame = handle.CFrame:ToObjectSpace(CFrame.new(gripAt))
	tip.Parent, grip.Parent = handle, handle
	if not bare then
		display(handle, tip, grip, RodFx.rods[rod.id])
	end
	return model
end

-- Weld C0 for a rod angle above horizontal, in degrees (90 = straight up, >90 = leaning back).
-- The hand is in Roblox's tool-hold pose (FishingFx plays it): arm forward, hand pointing up,
-- so 0 degrees above horizontal is a quarter turn from the hand's own axis.
function RodBuilder.holdC0(degrees: number): CFrame
	return CFrame.new(0, -0.4, 0) * CFrame.Angles(math.rad(degrees - 90), 0, 0)
end

RodBuilder.HOLD_ANGLE = 60

-- Weld a built rod into a hand and parent it to the hand's character. Returns the Weld.
function RodBuilder.attach(model: Model, hand: BasePart): Weld
	local handle = model.PrimaryPart :: BasePart
	local weld = Instance.new("Weld")
	weld.Name = "RodWeld"
	weld.Part0 = hand
	weld.Part1 = handle
	weld.C0 = RodBuilder.holdC0(RodBuilder.HOLD_ANGLE)
	weld.C1 = (handle:FindFirstChild("Grip") :: Attachment).CFrame
	weld.Parent = handle
	model.Parent = hand.Parent
	return weld
end

return RodBuilder
