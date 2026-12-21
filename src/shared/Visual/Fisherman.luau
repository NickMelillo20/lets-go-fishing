--!strict
-- The Rod Shop keeper: the fisherman from the thumbnails (tools/blender/thumbnails.py `fisher`) as a blocky
-- R6-style rig built from Parts. Yellow bucket hat with a red band, orange life vest with yellow straps, white
-- sleeves, jeans, dark boots, big cartoon eyes. Holds a small rod (RodBuilder) in his right hand.
-- Real Humanoid (no name tag, no state machine) with Motor6D joints named like R6: RootJoint, Neck,
-- Left/Right Shoulder, Left/Right Hip. The client (src/client/ShopKeeper.luau) animates their C0 locally.
-- Root anchored, nothing collides or is queryable. Pivot = HumanoidRootPart, 3 studs above the feet. 25 parts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RodBuilder = require(ReplicatedStorage.Shared.Visual.RodBuilder)

local Fisherman = {}

local SKIN, HAIR = Color3.fromHex("#F7B277"), Color3.fromHex("#5B3216")
local VEST, STRAP, SHIRT = Color3.fromHex("#FF5A1F"), Color3.fromHex("#FFCB1F"), Color3.fromHex("#FFFFFF")
local JEANS, DARK, HAT, BAND =
	Color3.fromHex("#2457C5"), Color3.fromHex("#1E2430"), Color3.fromHex("#FFCB1F"), Color3.fromHex("#E8452C")

local function piece(model: Model, name: string, size: Vector3, at: CFrame, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = at
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.Anchored = false
	p.Parent = model
	return p
end

-- part welded to `to`, placed first (set the CFrame before the weld)
local function stuck(
	model: Model,
	to: BasePart,
	name: string,
	size: Vector3,
	at: CFrame,
	color: Color3,
	shape: Enum.PartType?
): Part
	local p = piece(model, name, size, at, color, shape)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = to, p
	w.Parent = p
	return p
end

local function motor(name: string, p0: BasePart, p1: BasePart, joint: Vector3)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0, m.Part1 = p0, p1
	m.C0 = p0.CFrame:ToObjectSpace(CFrame.new(joint))
	m.C1 = p1.CFrame:ToObjectSpace(CFrame.new(joint))
	m.Parent = p0
end

-- Built at the origin facing -Z, feet at y 0; move it with PivotTo.
function Fisherman.build(rodLevel: number): Model
	local model = Instance.new("Model")
	model.Name = "ShopKeeper"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- the client needs every joint at once
	local root = piece(model, "HumanoidRootPart", Vector3.new(2, 2, 1), CFrame.new(0, 3, 0), VEST)
	root.Transparency = 1
	root.Anchored = true
	local torso = piece(model, "Torso", Vector3.new(2, 2, 1), CFrame.new(0, 3, 0), VEST)
	torso.CastShadow = true
	for _, y in { 3.45, 2.6 } do
		stuck(model, torso, "Strap", Vector3.new(2.06, 0.24, 1.06), CFrame.new(0, y, 0), STRAP)
	end
	stuck(model, torso, "Zip", Vector3.new(0.16, 1.9, 0.08), CFrame.new(0, 3, -0.52), DARK)

	local head = piece(model, "Head", Vector3.new(1.3, 1.3, 1.2), CFrame.new(0, 4.65, 0), SKIN)
	stuck(model, head, "Hair", Vector3.new(1.36, 0.45, 1.26), CFrame.new(0, 5.1, 0.06), HAIR)
	for _, s in { -1, 1 } do -- eyes: white plus pupil, the cheapest charm
		stuck(model, head, "Eye", Vector3.new(0.36, 0.44, 0.12), CFrame.new(s * 0.27, 4.78, -0.6), SHIRT)
		stuck(model, head, "Pupil", Vector3.new(0.18, 0.24, 0.06), CFrame.new(s * 0.25, 4.76, -0.67), DARK)
	end
	stuck(model, head, "Mouth", Vector3.new(0.56, 0.2, 0.08), CFrame.new(0, 4.32, -0.6), Color3.fromHex("#9C2F2F"))
	local up = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis X -> Y
	stuck(model, head, "HatBrim", Vector3.new(0.16, 2.1, 2.1), CFrame.new(0, 5.36, 0) * up, HAT, Enum.PartType.Cylinder)
	stuck(
		model,
		head,
		"HatBand",
		Vector3.new(0.2, 1.42, 1.42),
		CFrame.new(0, 5.52, 0) * up,
		BAND,
		Enum.PartType.Cylinder
	)
	stuck(model, head, "HatTop", Vector3.new(0.62, 1.34, 1.34), CFrame.new(0, 5.8, 0) * up, HAT, Enum.PartType.Cylinder)

	local arms = {}
	for _, s in { -1, 1 } do
		local arm = piece(
			model,
			if s < 0 then "Left Arm" else "Right Arm",
			Vector3.new(1, 1.4, 1),
			CFrame.new(s * 1.5, 3.3, 0),
			SHIRT
		)
		stuck(model, arm, "Hand", Vector3.new(0.96, 0.62, 0.96), CFrame.new(s * 1.5, 2.29, 0), SKIN)
		motor(if s < 0 then "Left Shoulder" else "Right Shoulder", torso, arm, Vector3.new(s * 1.5, 3.7, 0))
		arms[s] = arm
		local leg = piece(
			model,
			if s < 0 then "Left Leg" else "Right Leg",
			Vector3.new(1, 2, 1),
			CFrame.new(s * 0.5, 1, 0),
			JEANS
		)
		stuck(model, leg, "Boot", Vector3.new(1.04, 0.5, 1.2), CFrame.new(s * 0.5, 0.25, -0.1), DARK)
		motor(if s < 0 then "Left Hip" else "Right Hip", torso, leg, Vector3.new(s * 0.5, 2, 0))
	end
	motor("RootJoint", root, torso, Vector3.new(0, 3, 0))
	motor("Neck", torso, head, Vector3.new(0, 4, 0))

	-- a small rod in the right fist, tip up and a little forward
	local rod = RodBuilder.build(rodLevel)
	for _, d in rod:GetDescendants() do
		if d:IsA("Light") then
			d:Destroy() -- one light per tank at most; the stall bulbs light the scene
		end
	end
	local _, size = rod:GetBoundingBox()
	rod:ScaleTo(3.2 / math.max(size.X, size.Y, size.Z))
	local grip = ((rod.PrimaryPart :: BasePart):FindFirstChild("Grip") :: Attachment).WorldCFrame
	local fist = CFrame.new(1.5, 2.2, -0.1) * CFrame.Angles(math.rad(40), 0, 0) -- rod tip (-Z) out over the counter, as in the thumbnail
	rod:PivotTo(fist * grip:ToObjectSpace(rod:GetPivot()))
	for _, p in rod:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
		end
	end
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = arms[1], rod.PrimaryPart
	w.Parent = rod.PrimaryPart
	rod.Name = "Rod"
	rod.Parent = model

	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.EvaluateStateMachine = false
	hum.BreakJointsOnDeath = false
	hum.Parent = model
	model.PrimaryPart = root
	return model
end

return Fisherman
