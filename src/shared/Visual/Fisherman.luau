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

local hex = Color3.fromHex
local DARK, WHITE = hex("#1E2430"), hex("#FFFFFF")

-- Same blocky rig, three keepers (user 2026-12-21): the Rod Shop fisherman, the Shop merchant and the
-- Upgrades mechanic. Only colors, hat and the thing in the right hand change.
export type Style = "fisher" | "merchant" | "upgrader"
local LOOKS = {
	fisher = {
		skin = hex("#F7B277"),
		hair = hex("#5B3216"),
		vest = hex("#FF5A1F"),
		strap = hex("#FFCB1F"),
		shirt = WHITE,
		legs = hex("#2457C5"),
		hat = hex("#FFCB1F"),
		band = hex("#E8452C"),
	},
	merchant = { -- purple coat, gold trim, red fez, black mustache
		skin = hex("#E9A46F"),
		hair = hex("#2B1B12"),
		vest = hex("#7A3CFF"),
		strap = hex("#FFC83D"),
		shirt = hex("#FFF1D6"),
		legs = hex("#3B2A5C"),
		hat = hex("#D7263D"),
		band = hex("#FFC83D"),
	},
	upgrader = { -- blue overalls, orange shirt, yellow hard hat with goggles
		skin = hex("#C98B5E"),
		hair = hex("#3A2414"),
		vest = hex("#2F6FDF"),
		strap = hex("#9FC6FF"),
		shirt = hex("#FF8A3D"),
		legs = hex("#2F6FDF"),
		hat = hex("#FFD23F"),
		band = hex("#3DD6FF"),
	},
}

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
local finish: (Model, BasePart) -> Model

-- A coin sack (merchant) or a big wrench (upgrader), welded to the right fist.
local function holdItem(model: Model, hand: BasePart, style: Style)
	local fist = CFrame.new(1.5, 2.0, -0.35)
	if style == "merchant" then
		local sack = stuck(
			model,
			hand,
			"Sack",
			Vector3.new(1.1, 1.1, 1.1),
			fist * CFrame.new(0, -0.5, 0),
			hex("#B9894A"),
			Enum.PartType.Ball
		)
		stuck(model, sack, "SackTie", Vector3.new(0.5, 0.3, 0.5), fist * CFrame.new(0, 0.1, 0), hex("#7A5426"))
		local coin = stuck(
			model,
			sack,
			"Coin",
			Vector3.new(0.12, 0.6, 0.6),
			fist * CFrame.new(0, -0.5, -0.56) * CFrame.Angles(0, math.rad(90), 0),
			hex("#FFD23F"),
			Enum.PartType.Cylinder
		)
		coin.Material = Enum.Material.Neon
	else
		local metal = hex("#B8C2CC")
		local handle = stuck(model, hand, "Wrench", Vector3.new(0.3, 2.4, 0.2), fist * CFrame.new(0, 0.9, 0), metal)
		handle.Material = Enum.Material.Metal
		for _, x in { -0.32, 0.32 } do
			local jaw = stuck(model, handle, "Jaw", Vector3.new(0.24, 0.6, 0.22), fist * CFrame.new(x, 2.25, 0), metal)
			jaw.Material = Enum.Material.Metal
		end
		stuck(model, handle, "Grip", Vector3.new(0.36, 0.9, 0.26), fist * CFrame.new(0, 0.1, 0), hex("#E8452C"))
	end
end

function Fisherman.build(rodLevel: number, style: Style?): Model
	local kind: Style = style or "fisher"
	local look = LOOKS[kind]
	local model = Instance.new("Model")
	model.Name = "ShopKeeper"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- the client needs every joint at once
	local root = piece(model, "HumanoidRootPart", Vector3.new(2, 2, 1), CFrame.new(0, 3, 0), look.vest)
	root.Transparency = 1
	root.Anchored = true
	local torso = piece(model, "Torso", Vector3.new(2, 2, 1), CFrame.new(0, 3, 0), look.vest)
	torso.CastShadow = true
	if kind == "upgrader" then -- overall bib straps over an orange shirt
		for _, x in { -0.55, 0.55 } do
			stuck(model, torso, "Strap", Vector3.new(0.28, 2.02, 1.06), CFrame.new(x, 3, 0), look.strap)
		end
		stuck(model, torso, "Pocket", Vector3.new(0.9, 0.6, 0.08), CFrame.new(0, 2.9, -0.52), look.strap)
	else
		for _, y in { 3.45, 2.6 } do
			stuck(model, torso, "Strap", Vector3.new(2.06, 0.24, 1.06), CFrame.new(0, y, 0), look.strap)
		end
		stuck(model, torso, "Zip", Vector3.new(0.16, 1.9, 0.08), CFrame.new(0, 3, -0.52), DARK)
	end

	local head = piece(model, "Head", Vector3.new(1.3, 1.3, 1.2), CFrame.new(0, 4.65, 0), look.skin)
	stuck(model, head, "Hair", Vector3.new(1.36, 0.45, 1.26), CFrame.new(0, 5.1, 0.06), look.hair)
	for _, s in { -1, 1 } do -- eyes: white plus pupil, the cheapest charm
		stuck(model, head, "Eye", Vector3.new(0.36, 0.44, 0.12), CFrame.new(s * 0.27, 4.78, -0.6), WHITE)
		stuck(model, head, "Pupil", Vector3.new(0.18, 0.24, 0.06), CFrame.new(s * 0.25, 4.76, -0.67), DARK)
	end
	stuck(model, head, "Mouth", Vector3.new(0.56, 0.2, 0.08), CFrame.new(0, 4.32, -0.6), hex("#9C2F2F"))
	local up = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis X -> Y
	if kind == "merchant" then -- fez with a gold tassel, curly mustache
		stuck(
			model,
			head,
			"HatTop",
			Vector3.new(0.8, 1.1, 1.1),
			CFrame.new(0, 5.55, 0) * up,
			look.hat,
			Enum.PartType.Cylinder
		)
		stuck(
			model,
			head,
			"HatBand",
			Vector3.new(0.18, 1.14, 1.14),
			CFrame.new(0, 5.2, 0) * up,
			look.band,
			Enum.PartType.Cylinder
		)
		stuck(model, head, "Tassel", Vector3.new(0.18, 0.7, 0.18), CFrame.new(0.4, 5.6, 0.3), look.band)
		for _, s in { -1, 1 } do
			stuck(
				model,
				head,
				"Mustache",
				Vector3.new(0.42, 0.16, 0.1),
				CFrame.new(s * 0.2, 4.45, -0.64) * CFrame.Angles(0, 0, math.rad(s * 18)),
				look.hair
			)
		end
		stuck(model, torso, "Chain", Vector3.new(1.2, 0.14, 0.06), CFrame.new(0, 3.3, -0.54), look.strap)
	elseif kind == "upgrader" then -- hard hat with a brim and goggles on it
		stuck(
			model,
			head,
			"HatTop",
			Vector3.new(0.7, 1.5, 1.5),
			CFrame.new(0, 5.45, 0) * up,
			look.hat,
			Enum.PartType.Cylinder
		)
		stuck(
			model,
			head,
			"HatBrim",
			Vector3.new(0.14, 1.9, 1.9),
			CFrame.new(0, 5.12, -0.1) * up,
			look.hat,
			Enum.PartType.Cylinder
		)
		stuck(model, head, "Ridge", Vector3.new(0.2, 0.3, 1.5), CFrame.new(0, 5.82, 0), hex("#F2B705"))
		for _, s in { -1, 1 } do
			local g = stuck(
				model,
				head,
				"Goggle",
				Vector3.new(0.12, 0.42, 0.42),
				CFrame.new(s * 0.26, 5.25, -0.68) * CFrame.Angles(0, math.rad(90), 0),
				look.band,
				Enum.PartType.Cylinder
			)
			g.Material = Enum.Material.Neon
		end
		stuck(model, head, "GoggleStrap", Vector3.new(1.4, 0.14, 1.3), CFrame.new(0, 5.25, 0), DARK)
	else
		stuck(
			model,
			head,
			"HatBrim",
			Vector3.new(0.16, 2.1, 2.1),
			CFrame.new(0, 5.36, 0) * up,
			look.hat,
			Enum.PartType.Cylinder
		)
		stuck(
			model,
			head,
			"HatBand",
			Vector3.new(0.2, 1.42, 1.42),
			CFrame.new(0, 5.52, 0) * up,
			look.band,
			Enum.PartType.Cylinder
		)
		stuck(
			model,
			head,
			"HatTop",
			Vector3.new(0.62, 1.34, 1.34),
			CFrame.new(0, 5.8, 0) * up,
			look.hat,
			Enum.PartType.Cylinder
		)
	end

	local arms = {}
	local hands = {}
	for _, s in { -1, 1 } do
		local arm = piece(
			model,
			if s < 0 then "Left Arm" else "Right Arm",
			Vector3.new(1, 1.4, 1),
			CFrame.new(s * 1.5, 3.3, 0),
			look.shirt
		)
		hands[s] = stuck(model, arm, "Hand", Vector3.new(0.96, 0.62, 0.96), CFrame.new(s * 1.5, 2.29, 0), look.skin)
		motor(if s < 0 then "Left Shoulder" else "Right Shoulder", torso, arm, Vector3.new(s * 1.5, 3.7, 0))
		arms[s] = arm
		local leg = piece(
			model,
			if s < 0 then "Left Leg" else "Right Leg",
			Vector3.new(1, 2, 1),
			CFrame.new(s * 0.5, 1, 0),
			look.legs
		)
		stuck(model, leg, "Boot", Vector3.new(1.04, 0.5, 1.2), CFrame.new(s * 0.5, 0.25, -0.1), DARK)
		motor(if s < 0 then "Left Hip" else "Right Hip", torso, leg, Vector3.new(s * 0.5, 2, 0))
	end
	motor("RootJoint", root, torso, Vector3.new(0, 3, 0))
	motor("Neck", torso, head, Vector3.new(0, 4, 0))

	if kind ~= "fisher" then
		holdItem(model, hands[1], kind)
		return finish(model, root)
	end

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
	return finish(model, root)
end

-- Humanoid (no name tag, no state machine) and the pivot part.
function finish(model: Model, root: BasePart): Model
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
