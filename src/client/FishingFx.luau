--!strict
-- Shared fishing visuals: the held rod's pose and swing, a bobber with trail and line, its flight,
-- and a splash. Used by the dock cast (CastGame) and AFK pond fishing (PondFishing).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local RodBuilder = require(ReplicatedStorage.Shared.Visual.RodBuilder)

local FishingFx = {}

function FishingFx.tween(obj: Instance, seconds: number, props: { [string]: any }, style: Enum.EasingStyle?): Tween
	local t = TweenService:Create(obj, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad), props)
	t:Play()
	return t
end

function FishingFx.handOf(character: Model): BasePart?
	return (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")) :: BasePart?
end

-- Start fishing with the rod the character holds (HeldRodService welds it on the server).
-- Returns (session, weld, tip attachment). `session` is a Folder "Fishing" in the character:
-- destroy it when done and the rod goes back to its held pose. If the held rod has not arrived
-- yet, a temporary rod is made inside the session and goes with it.
function FishingFx.makeRod(hand: BasePart): (Instance, Weld, Attachment)
	local character = hand.Parent :: Instance
	local session = Instance.new("Folder")
	session.Name = "Fishing"
	session.Parent = character
	local held = character:FindFirstChild("FishingRod") :: Model?
	local handle = held and held.PrimaryPart
	local weld = handle and handle:FindFirstChild("RodWeld") :: Weld?
	local tip = handle and handle:FindFirstChild("Tip") :: Attachment?
	if weld and tip then
		session.Destroying:Connect(function()
			FishingFx.setRodAngle(weld, RodBuilder.HOLD_ANGLE)
		end)
		return session, weld, tip
	end
	local rod = RodBuilder.build(1)
	local tempWeld = RodBuilder.attach(rod, hand)
	rod.Parent = session
	return session, tempWeld, (rod.PrimaryPart :: BasePart):FindFirstChild("Tip") :: Attachment
end

-- One angle value per rod weld, parented to it so it dies with the weld (no snaps, no leak).
local function angleOf(weld: Weld): NumberValue
	local v = weld:FindFirstChild("RodAngle") :: NumberValue?
	if v == nil then
		local nv = Instance.new("NumberValue")
		nv.Name = "RodAngle"
		nv.Value = RodBuilder.HOLD_ANGLE
		nv.Changed:Connect(function(a)
			weld.C0 = RodBuilder.holdC0(a)
		end)
		nv.Parent = weld
		v = nv
	end
	return v :: NumberValue
end

-- Ease the rod to an angle above horizontal, in degrees (90 = straight up, >90 = leaning back).
function FishingFx.setRodAngle(weld: Weld, degrees: number, seconds: number?)
	FishingFx.tween(angleOf(weld), seconds or 0.3, { Value = degrees }, Enum.EasingStyle.Sine)
end

-- The arms hold still while a rod is in hand, like a Roblox Tool: without this the walk
-- animation swings the hand and the long rod magnifies it into a wild flail.
local TOOL_HOLD = "rbxassetid://507768375" -- Roblox's own R15 "toolnone" pose (right arm only)
local function holdPose(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local animator = humanoid and humanoid:WaitForChild("Animator", 10) :: Animator?
	if animator == nil then
		return
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = TOOL_HOLD
	local track = animator:LoadAnimation(anim)
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = true
	local function update()
		if character:FindFirstChild("FishingRod", true) then
			if not track.IsPlaying then
				track:Play(0.2)
			end
		elseif track.IsPlaying then
			track:Stop(0.2)
		end
	end
	character.DescendantAdded:Connect(function(d)
		if d.Name == "FishingRod" then
			update()
		end
	end)
	character.DescendantRemoving:Connect(function(d)
		if d.Name == "FishingRod" then
			task.defer(update)
		end
	end)
	update()
end
local player = Players.LocalPlayer
player.CharacterAdded:Connect(holdPose)
if player.Character then
	task.spawn(holdPose, player.Character)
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
-- gentle: a small, slow flick (AFK pond), so the rod does not thrash every few seconds.
function FishingFx.swing(weld: Weld, gentle: boolean?)
	local v = angleOf(weld)
	local back, forward = if gentle then 90 else 130, if gentle then 40 else 20
	FishingFx.tween(v, if gentle then 0.45 else 0.25, { Value = back }, Enum.EasingStyle.Sine)
	task.wait(if gentle then 0.45 else 0.25)
	FishingFx.tween(
		v,
		if gentle then 0.3 else 0.18,
		{ Value = forward },
		if gentle then Enum.EasingStyle.Sine else Enum.EasingStyle.Back
	)
	task.wait(if gentle then 0.3 else 0.15)
end

return FishingFx
