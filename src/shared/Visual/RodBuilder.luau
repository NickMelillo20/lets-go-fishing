--!strict
-- Builds the fishing rod Model for a rod level (1 = Twig Rod). Sculpted rods come from
-- ReplicatedStorage.RodModels (tools/pack_rods.luau): one Model per sculpt named "1".."29" with
-- MeshParts Body and Glow placed in rod space (tip toward -Z, origin mid-rod) and Vector3
-- attributes Tip and Grip. Without them the rod is drawn from parts, as before.
-- The result: Model "FishingRod", PrimaryPart "Handle" with Attachments "Tip" and "Grip",
-- every other part welded to the Handle, nothing collides. Display rods get the effects in Config/RodLooks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RodLooks = require(ReplicatedStorage.Shared.Config.RodLooks)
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

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SOFT = "rbxasset://textures/particles/smoke_main.dds"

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

local function addFx(handle: BasePart, tip: Attachment, look: RodLooks.RodLook)
	local fx, color = look.fx, Color3.fromHex(look.glow)
	if fx.light then
		local light = Instance.new("PointLight")
		light.Color = color
		light.Brightness = fx.light
		light.Range = 3 + fx.light -- small: a bigger light floods the rod and bleaches it
		light.Shadows = false
		light.Parent = tip
	end
	local function emitter(parent: Instance, rate: number, texture: string): ParticleEmitter
		local e = Instance.new("ParticleEmitter")
		e.Texture = texture
		e.Color = ColorSequence.new(color)
		e.LightEmission = 1
		e.Rate = math.min(rate, 8) -- every player carries one: keep phones fine
		e.Parent = parent
		return e
	end
	if fx.sparkles then
		local e = emitter(tip, fx.sparkles, SPARKLE)
		e.Size = NumberSequence.new(0.35, 0)
		e.Lifetime = NumberRange.new(0.6, 1)
		e.Speed = NumberRange.new(0.5, 1.5)
		e.SpreadAngle = Vector2.new(180, 180)
	end
	if fx.bubbles then
		local e = emitter(tip, fx.bubbles, SOFT)
		e.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
		e.LightEmission = 0.4
		e.Size = NumberSequence.new(0.12, 0.25)
		e.Transparency = NumberSequence.new(0.2, 1)
		e.Lifetime = NumberRange.new(0.8, 1.4)
		e.Speed = NumberRange.new(0.3, 0.8)
		e.Acceleration = Vector3.new(0, 3, 0)
		e.SpreadAngle = Vector2.new(60, 60)
	end
	if fx.aura then -- soft glow along the whole rod
		local e = emitter(handle, fx.aura, SOFT)
		e.Shape = Enum.ParticleEmitterShape.Box
		e.LightEmission = 0.7
		e.Size = NumberSequence.new(0.5, 1.1)
		e.Transparency = NumberSequence.new(0.6, 1)
		e.Lifetime = NumberRange.new(0.8, 1.2)
		e.Speed = NumberRange.new(0.1, 0.3)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-60, 60)
	end
	if fx.trail then
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.CFrame = tip.CFrame * CFrame.new(0, 0.2, 0)
		a1.CFrame = tip.CFrame * CFrame.new(0, -0.2, 0)
		a0.Parent, a1.Parent = handle, handle
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
		trail.LightEmission = 1
		trail.Lifetime = fx.trail
		trail.Transparency = NumberSequence.new(0.3, 1)
		trail.Parent = handle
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
		addFx(handle, tip, look)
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
