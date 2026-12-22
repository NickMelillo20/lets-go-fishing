--!strict
-- Every player's held rod, on this client: its effects (Config/RodFx), the arm that holds it, the idle and walk
-- sway, and the flourish when a rod is equipped or bought. The server only welds the bare rod (HeldRodService).
-- A scan four times a second finds rods, so spawns, rod changes, streaming and leaving all take the same path.
-- Quality: your own rod keeps every layer; another player's drops to half its particles past NEAR and turns off
-- past FAR. Weak devices halve all rates. Reduced motion keeps only the light and a faint tip.
-- HoldFish sets the attribute "Stowed" on your rod while you carry a fish: effects off, arm free.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.RodFx)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local RodBuilder = require(ReplicatedStorage.Shared.Visual.RodBuilder)
local Ui = require(script.Parent.Ui)

local NEAR, FAR = 45, 110 -- studs from the camera
local SCAN = 0.25 -- seconds
local STRIDE = 3.5 -- studs walked per footprint
local FLOURISH = 0.9 -- seconds
local BURST = 12 -- particles at the top of the flourish

type Layer = "tip" | "far" | "own" -- tip: always; far: also on distant rods; own: near rods only
type Emitter = { e: ParticleEmitter, rate: number, layer: Layer }
type Entry = {
	player: Player,
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	rod: Model,
	fx: Config.Fx,
	tip: Attachment,
	weld: Weld?,
	joints: { shoulder: any, elbow: any, wrist: any, r6: boolean }?,
	made: { Instance }, -- everything to destroy with the rod
	emitters: { Emitter },
	motion: { any }, -- trails and beams, switched together
	light: PointLight?,
	beams: { Beam },
	ends: { Attachment }, -- the two beam ends, turned round the shaft
	axis: { CFrame },
	jolt: number, -- next lightning shape
	orbs: { BasePart },
	step: ParticleEmitter?,
	stepAt: Attachment?,
	side: number,
	walked: number,
	stepped: number,
	last: Vector3,
	walk: number, -- 0 standing, 1 running
	phase: number,
	flourish: number, -- time it started, 0 = none
	burst: boolean, -- the flourish's particles are still to come
	jumped: boolean, -- teleported this frame: cut the streaks
	scale: number, -- particle rate multiplier; 0 = off
	full: boolean, -- beams, orbiting parts, ground and body layers on
}
local entries: { [Player]: Entry } = {}
local levels: { [Player]: number } = {} -- last rod seen per player: a different one gets the flourish
local rng = Random.new()

local function color(a: string, b: string?): ColorSequence
	return ColorSequence.new(Color3.fromHex(a), Color3.fromHex(b or a))
end

local function texture(name: string): string
	return `rbxasset://textures/particles/{name}.dds`
end

local function puff(p: Config.Puff, parent: Instance): ParticleEmitter
	local kind = (Config.KINDS :: any)[p.kind]
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture(kind.texture)
	e.Color = color(p.color, p.to)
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
	e.Enabled = false
	e.Parent = parent
	return e
end

-- A particle that lies flat on the ground.
local function flat(tex: string, hex: string, life: number, from: number, to: number, glow: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture(tex)
	e.Color = color(hex)
	e.LightEmission = glow
	e.Size = NumberSequence.new(from, to)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(life)
	e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	e.EmissionDirection = Enum.NormalId.Top
	e.Speed = NumberRange.new(0.02) -- the direction it faces; it does not travel
	e.SpreadAngle = Vector2.zero
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(20)
	e.Enabled = false
	return e
end

local function clear(player: Player)
	local en = entries[player]
	if en then
		entries[player] = nil
		for _, i in en.made do
			i:Destroy()
		end
	end
end

local function footY(en: Entry): number
	local legs = if en.humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else 0
	return -(en.humanoid.HipHeight + en.root.Size.Y / 2 + legs)
end

local function decorate(en: Entry, handle: BasePart, grip: Attachment)
	local fx, tip = en.fx, en.tip
	local function made<T>(i: T): T
		table.insert(en.made, i :: any)
		return i
	end
	local function attach(parent: Instance, cf: CFrame): Attachment
		local a = made(Instance.new("Attachment"))
		a.CFrame = cf
		a.Parent = parent
		return a
	end
	local function add(p: Config.Puff?, parent: Instance, layer: Layer)
		if p then
			table.insert(en.emitters, { e = made(puff(p, parent)), rate = p.rate, layer = layer })
		end
	end
	add(fx.tip, tip, "tip")
	add(fx.shaft, handle, "far")
	add(fx.body, en.root, "own")
	if fx.light then
		local light = made(Instance.new("PointLight"))
		light.Color = Color3.fromHex(if fx.tip then fx.tip.color else "#FFFFFF")
		light.Brightness = fx.light
		light.Range = 4 + fx.light * 2 -- small: a bigger light floods the rod and bleaches it
		light.Shadows = false
		light.Enabled = false
		light.Parent = tip
		en.light = light
	end
	local function trail(a0: Attachment, a1: Attachment, life: number, colors: ColorSequence, parent: Instance)
		local t = made(Instance.new("Trail"))
		t.Attachment0, t.Attachment1 = a0, a1
		t.Color = colors
		t.LightEmission = 0.8
		t.Lifetime = life
		t.Transparency = NumberSequence.new(0.25, 1)
		t.WidthScale = NumberSequence.new(1, 0.1)
		t.FaceCamera = true
		t.Enabled = false
		t.Parent = parent
		table.insert(en.motion, t)
	end
	if fx.trail then
		local a0 = attach(handle, tip.CFrame * CFrame.new(0, 0.3, 0))
		local a1 = attach(handle, tip.CFrame * CFrame.new(0, -0.3, 0))
		trail(a0, a1, fx.trail.life, color(fx.trail.color, fx.trail.to), handle)
	end
	if fx.beam then
		-- from above the hand to the tip; the ends turn round the shaft, so the two curves wind about it
		local from = grip.Position:Lerp(tip.Position, 0.25)
		en.axis = { CFrame.lookAt(from, tip.Position), CFrame.lookAt(tip.Position, tip.Position * 2 - from) }
		en.ends = { attach(handle, en.axis[1]), attach(handle, en.axis[2]) }
		for i = 1, 2 do
			local b = made(Instance.new("Beam"))
			b.Attachment0, b.Attachment1 = en.ends[1], en.ends[2]
			b.Color = color(fx.beam.color, fx.beam.to)
			b.LightEmission = 0.8
			b.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.7),
				NumberSequenceKeypoint.new(0.5, 0.15),
				NumberSequenceKeypoint.new(1, 0.5),
			})
			b.FaceCamera = true
			b.Segments = 14
			b.Width0, b.Width1 = fx.beam.width, fx.beam.width
			local curve = if i == 1 then fx.beam.size else -fx.beam.size
			b.CurveSize0, b.CurveSize1 = curve, curve
			b.Enabled = false
			b.Parent = handle
			table.insert(en.beams, b)
			table.insert(en.motion, b)
		end
	end
	local orbit = fx.orbit
	if orbit then
		local folder = made(Instance.new("Folder"))
		folder.Name = "RodOrbit"
		folder.Parent = Workspace
		for _ = 1, orbit.count do
			local p = Instance.new("Part")
			p.Size = Vector3.new(orbit.size[1], orbit.size[2], orbit.size[3])
			p.Color = Color3.fromHex(orbit.color)
			p.Material = if orbit.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.CFrame = tip.WorldCFrame
			if orbit.shape == "Ball" then
				local mesh = Instance.new("SpecialMesh") -- Shape.Ball can not stretch
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = p
			end
			p.Transparency = 1
			p.Parent = folder
			if orbit.tail then
				local half = math.max(orbit.size[1], orbit.size[2]) * 0.4
				local a0 = attach(p, CFrame.new(0, half, 0))
				local a1 = attach(p, CFrame.new(0, -half, 0))
				trail(a0, a1, 0.35, color(orbit.tail), p)
			end
			table.insert(en.orbs, p)
		end
	end
	if fx.steps then
		local kind = (Config.STEPS :: any)[fx.steps.kind]
		local size = fx.steps.size
		local e = flat(
			kind.texture,
			fx.steps.color,
			kind.life,
			size * math.min(1, 1 / kind.grow),
			size * kind.grow,
			kind.glow
		)
		local at = attach(Workspace.Terrain, CFrame.new(en.root.Position))
		e.Parent = at
		en.step, en.stepAt = e, at
	end
	if fx.ground then
		local size = fx.ground.size
		local e = flat("forcefield_vortex_main", fx.ground.color, Config.GROUND_LIFE, size * 0.8, size, 0.8)
		e.LockedToPart = true
		e.Parent = attach(en.root, CFrame.new(0, footY(en) + 0.12, 0))
		table.insert(en.emitters, { e = e, rate = Config.GROUND_RATE, layer = "own" })
	end
end

-- The right arm's joints. Newer avatars use AnimationConstraint instead of Motor6D; both have Transform.
local function findJoints(character: Model): { shoulder: any, elbow: any, wrist: any, r6: boolean }?
	local function joint(partName: string, name: string): any
		local p = character:FindFirstChild(partName)
		local j = p and p:FindFirstChild(name)
		return if j and (j:IsA("Motor6D") or j:IsA("AnimationConstraint")) then j else nil
	end
	local r6 = joint("Torso", "Right Shoulder")
	if r6 then
		return { shoulder = r6, r6 = true }
	end
	local shoulder = joint("RightUpperArm", "RightShoulder")
	local elbow, wrist = joint("RightLowerArm", "RightElbow"), joint("RightHand", "RightWrist")
	return if shoulder
			and elbow
			and wrist
		then { shoulder = shoulder, elbow = elbow, wrist = wrist, r6 = false }
		else nil
end

local function weak(): boolean
	local level = UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	if level == 0 then -- automatic: judge by the device
		return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	end
	return level <= 3
end

local function firstPerson(en: Entry): boolean
	local head = en.character:FindFirstChild("Head")
	return head ~= nil and head:IsA("BasePart") and head.LocalTransparencyModifier > 0.5
end

local function stowed(en: Entry): boolean
	return en.rod:GetAttribute("Stowed") == true
end

-- Decide what this rod shows now, and write only what changed.
local function apply(en: Entry, force: boolean?)
	local own = en.player == Players.LocalPlayer
	local camera = Workspace.CurrentCamera
	local dist = if camera then (camera.CFrame.Position - en.root.Position).Magnitude else 0
	local calm = Ui.calm()
	local scale = 1
	if stowed(en) or firstPerson(en) or dist > FAR then
		scale = 0
	else
		if calm or weak() then
			scale = 0.5
		end
		if dist > NEAR then
			scale *= 0.5
		end
	end
	-- the camera of the dive is far away, so your own rod turns off there too
	local full = scale > 0 and not calm and (own or dist <= NEAR)
	if not force and scale == en.scale and full == en.full then
		return
	end
	en.scale, en.full = scale, full
	for _, m in en.emitters do
		m.e.Rate = m.rate * scale
		m.e.Enabled = scale > 0 and (full or m.layer == "tip" or (m.layer == "far" and not calm))
	end
	if en.light then
		en.light.Enabled = scale > 0 and (own or dist <= NEAR)
	end
	for _, m in en.motion do
		m.Enabled = full
	end
	for _, p in en.orbs do
		p.Transparency = if full then 0 else 1
	end
end

-- No sound here: RodPanel plays "rod_equip" on the tap.
local function flourish(en: Entry)
	if not Ui.calm() then
		en.flourish, en.burst = os.clock(), true
	end
end

local function watch(player: Player)
	local character = player.Character
	local rod = character and character:FindFirstChild("FishingRod") :: Model?
	local en = entries[player]
	if en and en.rod == rod and en.character == character and en.root.Parent then
		if en.joints == nil or en.joints.shoulder.Parent == nil then
			en.joints = findJoints(en.character) -- limbs stream in late, and an avatar change replaces them
		end
		apply(en)
		return
	end
	clear(player)
	-- streaming can deliver the rod before its parts: try again on the next scan
	local handle = rod and rod.PrimaryPart
	local tip = handle and handle:FindFirstChild("Tip") :: Attachment?
	local grip = handle and handle:FindFirstChild("Grip") :: Attachment?
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (character and rod and handle and tip and grip and root and humanoid) then
		return
	end
	local level = rod:GetAttribute("Level") :: number
	local info = Economy.rods[level]
	local new: Entry = {
		player = player,
		character = character,
		humanoid = humanoid,
		root = root,
		rod = rod,
		fx = (info and Config.rods[info.id]) or {},
		tip = tip,
		weld = handle:FindFirstChild("RodWeld") :: Weld?,
		joints = findJoints(character),
		made = {},
		emitters = {},
		motion = {},
		beams = {},
		ends = {},
		axis = {},
		jolt = 0,
		orbs = {},
		side = 1,
		walked = 0,
		stepped = 0,
		last = root.Position,
		walk = 0,
		phase = 0,
		flourish = 0,
		burst = false,
		jumped = false,
		scale = 0,
		full = false,
	}
	entries[player] = new
	decorate(new, handle, grip)
	rod:GetAttributeChangedSignal("Stowed"):Connect(function()
		if entries[player] == new then
			apply(new)
		end
	end)
	apply(new, true)
	if levels[player] and levels[player] ~= level then
		flourish(new)
	end
	levels[player] = level
end

Players.PlayerRemoving:Connect(function(player)
	clear(player)
	levels[player] = nil
end)

task.spawn(function()
	while true do
		for _, player in Players:GetPlayers() do
			watch(player)
		end
		task.wait(SCAN)
	end
end)

-- One mark on whatever is under the foot; none in the air or in water.
local function footprint(en: Entry)
	local emitter, at = en.step, en.stepAt
	if emitter == nil or at == nil then
		return
	end
	en.side = -en.side
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { en.character }
	params.RespectCanCollide = true -- not on invisible walk-through zones
	local foot = en.root.CFrame * Vector3.new(en.side * 0.6, 0, 0)
	local hit = Workspace:Raycast(foot, Vector3.new(0, footY(en) - 1, 0), params)
	if hit and hit.Material ~= Enum.Material.Water then
		at.WorldPosition = hit.Position + Vector3.new(0, 0.1, 0)
		emitter:Emit(1)
	end
end

local function walkSpeed(en: Entry, dt: number)
	local pos = en.root.Position
	local moved = Vector3.new(pos.X - en.last.X, 0, pos.Z - en.last.Z).Magnitude
	en.jumped = (pos - en.last).Magnitude > 10 -- teleport
	if en.jumped then
		moved = 0
	end
	en.last = pos
	en.walk += (math.min(moved / math.max(dt, 1e-3) / 16, 1) - en.walk) * math.min(dt * 8, 1)
	en.phase += moved * 0.9
	en.walked += moved
	local now = os.clock()
	if en.full and en.walked >= STRIDE and now - en.stepped >= 1 / Config.STEP_RATE then
		en.walked, en.stepped = 0, now
		footprint(en)
	end
end

-- Beams turn, lightning jumps, pieces circle. RenderStepped: the character already stands where it is drawn.
local parts: { BasePart }, frames: { CFrame } = {}, {}
RunService.RenderStepped:Connect(function(dt)
	table.clear(parts)
	table.clear(frames)
	local t = os.clock()
	for _, en in entries do
		walkSpeed(en, dt)
		if not en.full then
			continue
		end
		local beam = en.fx.beam
		if beam and beam.kind == "helix" then
			en.ends[1].CFrame = en.axis[1] * CFrame.Angles(0, 0, t * 2.5)
			en.ends[2].CFrame = en.axis[2] * CFrame.Angles(0, 0, t * 2.5 + 1.6)
		elseif beam and t >= en.jolt then
			en.jolt = t + 0.08
			for i, a in en.ends do
				a.CFrame = en.axis[i] * CFrame.Angles(0, 0, rng:NextNumber(0, math.pi * 2))
			end
			for _, b in en.beams do
				b.CurveSize0 = rng:NextNumber(-beam.size, beam.size)
				b.CurveSize1 = rng:NextNumber(-beam.size, beam.size)
			end
		end
		local orbit = en.fx.orbit
		if orbit then
			local body = orbit.around == "body"
			local center = if body then en.root.Position else en.tip.WorldPosition
			for i, p in en.orbs do
				local a = t * orbit.speed + (i - 1) / orbit.count * math.pi * 2
				local lift = math.sin(t * 1.7 + i * 2) * (if body then 0.9 else 0.25)
				local at = center + Vector3.new(math.cos(a) * orbit.radius, lift, math.sin(a) * orbit.radius)
				table.insert(parts, p)
				table.insert(frames, CFrame.new(at) * CFrame.Angles(0.3, -a, t + i))
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	for _, en in entries do
		if en.jumped then -- or a streak runs across the whole map
			for _, m in en.motion do
				if m:IsA("Trail") then
					m:Clear()
				end
			end
		end
	end
end)

-- The arm. Stepped runs after the Animator, so this wins over the tool pose. Shoulder + elbow + wrist = 90 keeps
-- the hand as RodBuilder.holdC0 expects it; more than 90 leans the rod back.
local function pose(en: Entry, t: number, calm: boolean)
	local fishing = en.character:FindFirstChild("Fishing") ~= nil -- FishingFx swings the rod: hold still
	local idle = if calm or fishing then 0 else 1
	local walk = en.walk * idle
	local shoulder = 38 + idle * math.sin(t * 1.6) * 2 + walk * math.sin(en.phase) * 5
	local wrist = idle * math.sin(t * 1.6 + 0.8) * 3 + walk * (10 + math.sin(en.phase * 2) * 4)
	if en.flourish > 0 then
		local f = (t - en.flourish) / FLOURISH
		local done = f >= 1 or fishing
		if not done then -- raise it high, spin it on its own axis, bring it down
			local up = math.clamp(math.min(f, 1 - f) * 4, 0, 1)
			up = up * up * (3 - 2 * up)
			shoulder += up * 75
			wrist -= up * 45
		end
		if en.weld then
			local spin = if done then 0 else math.pi * 4 * f * f * (3 - 2 * f)
			en.weld.C0 = RodBuilder.holdC0(RodBuilder.HOLD_ANGLE) * CFrame.Angles(0, 0, spin)
		end
		if done then
			en.flourish = 0
		elseif en.burst and f > 0.4 and en.emitters[1] then
			en.burst = false
			en.emitters[1].e:Emit(BURST)
		end
	end
	local joints = en.joints
	if joints == nil then
		return
	end
	if joints.r6 then -- one straight arm; its joint turns on Z
		joints.shoulder.Transform = CFrame.Angles(0, 0, math.rad(52 + shoulder + wrist))
		return
	end
	joints.shoulder.Transform = CFrame.Angles(math.rad(shoulder), 0, 0)
	joints.elbow.Transform = CFrame.Angles(math.rad(52), 0, 0)
	joints.wrist.Transform = CFrame.Angles(math.rad(wrist), 0, 0)
end

RunService.Stepped:Connect(function()
	local camera = Workspace.CurrentCamera
	local t, calm = os.clock(), Ui.calm()
	for _, en in entries do
		if not stowed(en) and camera and (camera.CFrame.Position - en.root.Position).Magnitude < FAR then
			pose(en, t, calm)
		end
	end
end)

return {}
