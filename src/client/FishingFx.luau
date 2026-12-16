--!strict
-- Shared fishing visuals: a rod welded to the hand, a bobber with trail and line, its flight,
-- and a splash. Used by the dock cast (CastGame) and AFK pond fishing (PondFishing).

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local FishingFx = {}

function FishingFx.tween(obj: Instance, seconds: number, props: { [string]: any }, style: Enum.EasingStyle?): Tween
	local t = TweenService:Create(obj, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad), props)
	t:Play()
	return t
end

function FishingFx.handOf(character: Model): BasePart?
	return (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")) :: BasePart?
end

-- A simple rod welded to the hand. Returns (handle, weld, tip attachment).
function FishingFx.makeRod(hand: BasePart): (BasePart, Weld, Attachment)
	local handle = Instance.new("Part")
	handle.Name = "FishingRod"
	handle.Size = Vector3.new(0.25, 0.25, 7)
	handle.Color = Color3.fromHex("#8B5A2B")
	handle.Material = Enum.Material.Wood
	handle.CanCollide = false
	handle.CanQuery = false
	handle.Massless = true
	local tipPart = Instance.new("Part")
	tipPart.Size = Vector3.new(0.3, 0.3, 0.6)
	tipPart.Color = Color3.fromHex("#FFD23F")
	tipPart.Material = Enum.Material.Neon
	tipPart.CanCollide = false
	tipPart.CanQuery = false
	tipPart.Massless = true
	tipPart.CFrame = handle.CFrame * CFrame.new(0, 0, -3.5)
	local tipWeld = Instance.new("WeldConstraint")
	tipWeld.Part0 = handle
	tipWeld.Part1 = tipPart
	tipWeld.Parent = tipPart
	tipPart.Parent = handle
	local weld = Instance.new("Weld")
	weld.Part0 = hand
	weld.Part1 = handle
	weld.C1 = CFrame.new(0, 0, 3) -- grip near the rod's back end
	weld.Parent = handle
	handle.Parent = hand.Parent
	local tip = Instance.new("Attachment")
	tip.Position = Vector3.new(0, 0, -3.5)
	tip.Parent = handle
	return handle, weld, tip
end

-- Rod angle above horizontal, in degrees (90 = straight up, >90 = leaning back).
function FishingFx.setRodAngle(weld: Weld, degrees: number)
	weld.C0 = CFrame.new(0, -0.4, 0) * CFrame.Angles(math.rad(degrees), 0, 0)
end

function FishingFx.splash(at: Vector3, color: Color3)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.new(1, 1, 1)
	ring.Size = Vector3.new(0.2, 2, 2)
	ring.CFrame = CFrame.new(at + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = Workspace
	FishingFx.tween(ring, 0.7, { Size = Vector3.new(0.2, 16, 16), Transparency = 1 })
	local emitterHolder = Instance.new("Attachment")
	emitterHolder.WorldPosition = at
	emitterHolder.Parent = Workspace.Terrain
	local drops = Instance.new("ParticleEmitter")
	drops.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	drops.Color = ColorSequence.new(Color3.fromHex("#BFEFFF"), color)
	drops.LightEmission = 0.8
	drops.Size = NumberSequence.new(0.8, 0)
	drops.Speed = NumberRange.new(14, 26)
	drops.SpreadAngle = Vector2.new(35, 35)
	drops.EmissionDirection = Enum.NormalId.Top
	drops.Acceleration = Vector3.new(0, -60, 0)
	drops.Lifetime = NumberRange.new(0.6, 1)
	drops.Rate = 0
	drops.Parent = emitterHolder
	drops:Emit(45)
	task.delay(1.6, function()
		ring:Destroy()
		emitterHolder:Destroy()
	end)
end

-- Red neon bobber with a trail, tied to the rod tip by a line. Returns (bobber, line).
function FishingFx.makeBobber(tip: Attachment, trailColor: Color3): (BasePart, Beam)
	local bobber = Instance.new("Part")
	bobber.Name = "Bobber"
	bobber.Shape = Enum.PartType.Ball
	bobber.Size = Vector3.new(0.9, 0.9, 0.9)
	bobber.Color = Color3.fromHex("#FF4545")
	bobber.Material = Enum.Material.Neon
	bobber.Anchored = true
	bobber.CanCollide = false
	bobber.CanQuery = false
	bobber.CFrame = CFrame.new(tip.WorldPosition)
	bobber.Parent = Workspace
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.3, 0)
	a0.Parent = bobber
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.3, 0)
	a1.Parent = bobber
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(trailColor, Color3.new(1, 1, 1))
	trail.LightEmission = 1
	trail.Lifetime = 0.35
	trail.Transparency = NumberSequence.new(0, 1)
	trail.Parent = bobber
	local line = Instance.new("Beam")
	line.Attachment0 = tip
	line.Attachment1 = a0
	line.Width0, line.Width1 = 0.06, 0.06
	line.Color = ColorSequence.new(Color3.new(1, 1, 1))
	line.FaceCamera = true
	line.Segments = 12
	line.Parent = bobber
	return bobber, line
end

-- Arc the bobber from `from` to `to` (peak `height` studs up) over `seconds`; yields.
function FishingFx.fly(bobber: BasePart, line: Beam, from: Vector3, to: Vector3, seconds: number, height: number)
	local t0 = os.clock()
	while true do
		local t = math.min(1, (os.clock() - t0) / seconds)
		bobber.Position = from:Lerp(to, t) + Vector3.new(0, math.sin(t * math.pi) * height, 0)
		line.CurveSize0 = -3 * (1 - t)
		if t >= 1 then
			break
		end
		task.wait()
	end
	line.CurveSize0 = 2 -- slack line resting on the water
end

-- Wind the rod back over the shoulder, then whip it forward; yields ~0.4 s.
function FishingFx.swing(weld: Weld, from: number?)
	local swing = Instance.new("NumberValue")
	swing.Value = from or 60
	swing.Changed:Connect(function(v)
		FishingFx.setRodAngle(weld, v)
	end)
	FishingFx.tween(swing, 0.25, { Value = 130 }, Enum.EasingStyle.Quad)
	task.wait(0.25)
	FishingFx.tween(swing, 0.18, { Value = 20 }, Enum.EasingStyle.Back)
	task.wait(0.15)
	task.delay(0.2, function()
		swing:Destroy()
	end)
end

return FishingFx
