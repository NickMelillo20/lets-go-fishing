--!strict
-- Every player's held rod, on this client: its effects (Config/RodFx), the arm that holds it, the idle and walk
-- sway, and the flourish when a rod is equipped or bought. The server only welds the bare rod (HeldRodService).
-- A scan four times a second finds rods, so spawns, rod changes, streaming and leaving all take the same path.
-- Quality: your own rod keeps every layer; another player's drops to half its particles past NEAR and turns off
-- past FAR. Weak devices halve all rates and pieces and drop the small streaks and the ground ring. Reduced motion keeps only the glow, the light and a faint tip.
-- HoldFish sets the attribute "Stowed" on your rod while you carry a fish: effects off, arm free.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.RodFx)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local RodBuilder = require(ReplicatedStorage.Shared.Visual.RodBuilder)
local RodMotion = require(ReplicatedStorage.Shared.Util.RodMotion)
local Ui = require(script.Parent.Ui)

local NEAR, FAR = 45, 110 -- studs from the camera
local SCAN = 0.25 -- seconds
local STRIDE = 3.5 -- studs walked per footprint
local FLOURISH = { 0.9, 1.1, 1.4 } -- seconds, by Config/RodFx `flourish`
local BURST = 12 -- particles at the top of the flourish, times `flourish`
local BOLT, BOLT_TIME = 4, 0.14 -- pieces in a lightning strike, seconds it shows

type Layer = "tip" | "far" | "own" | "ground" -- tip: always; far: also on distant rods; own: near rods only;
-- ground: near rods on good devices only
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
	shine: Beam?,
	handle: BasePart,
	shaft: CFrame, -- in the handle: above the hand, looking at the tip
	beams: { Beam },
	ends: { Attachment }, -- the two beam ends, turned round the shaft
	axis: { CFrame },
	jolt: number, -- next lightning shape
	orbs: { BasePart },
	tails: { Trail }, -- one per orb, when they have streaks
	links: { Beam }, -- links[i] joins orb i to the next
	shown: number, -- orbs drawn now
	bolt: { ends: { Attachment }, beams: { Beam } }?,
	nextBolt: number,
	boltOff: number, -- when the strike on screen ends, 0 = none
	ring: ParticleEmitter?, -- the flourish's ring on the ground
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
			table.insert(en.emitters, { e = made(RodBuilder.puff(p, parent)), rate = p.rate, layer = layer })
		end
	end
	add(fx.tip, tip, "tip")
	add(fx.shaft, handle, "far")
	add(fx.body, en.root, "own")
	for i, part in RodBuilder.glow(fx.glow, tip, grip) do
		made(part)
		if i == 1 then
			en.shine = part :: Beam
		end
	end
	if fx.light then
		local light = made(RodBuilder.light(fx, tip))
		light.Enabled = false
		en.light = light
	end
	local function trail(a0: Attachment, a1: Attachment, life: number, colors: ColorSequence, parent: Instance): Trail
		local t = made(Instance.new("Trail"))
		t.Attachment0, t.Attachment1 = a0, a1
		t.Color = colors
		t.LightEmission = 0.3
		t.Lifetime = life
		t.Transparency = NumberSequence.new(0.25, 1)
		t.WidthScale = NumberSequence.new(1, 0.1)
		t.FaceCamera = true
		t.Enabled = false
		t.Parent = parent
		return t
	end
	local function line(a0: Attachment, a1: Attachment, colors: ColorSequence, width: number, parent: Instance): Beam
		local b = made(Instance.new("Beam"))
		b.Attachment0, b.Attachment1 = a0, a1
		b.Color = colors
		b.LightEmission = 0.3
		b.Transparency = NumberSequence.new(0.2)
		b.FaceCamera = true
		b.Segments = 1
		b.Width0, b.Width1 = width, width
		b.Enabled = false
		b.Parent = parent
		return b
	end
	if fx.trail then
		local a0 = attach(handle, tip.CFrame * CFrame.new(0, 0.3, 0))
		local a1 = attach(handle, tip.CFrame * CFrame.new(0, -0.3, 0))
		table.insert(en.motion, trail(a0, a1, fx.trail.life, color(fx.trail.color, fx.trail.to), handle))
	end
	if fx.beam then
		-- from above the hand to the tip; the ends turn round the shaft, so the two curves wind about it
		en.axis = { RodBuilder.beamAxis(tip, grip) }
		en.ends = { attach(handle, en.axis[1]), attach(handle, en.axis[2]) }
		en.beams = RodBuilder.beams(fx.beam, en.ends[1], en.ends[2], handle)
		for _, b in en.beams do
			table.insert(en.motion, made(b))
		end
	end
	local orbit = fx.orbit
	if orbit then
		local folder = made(Instance.new("Folder"))
		folder.Name = "RodOrbit"
		folder.Parent = Workspace
		for _ = 1, orbit.count do
			local p: BasePart = Instance.new(if orbit.shape == "Wedge" then "WedgePart" else "Part") :: any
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
				table.insert(en.tails, trail(a0, a1, 0.35, color(orbit.tail), p))
			end
			table.insert(en.orbs, p)
		end
		if orbit.link then
			local ends = {}
			for i, p in en.orbs do
				ends[i] = attach(p, CFrame.new())
			end
			for i = 1, #ends do
				en.links[i] = line(ends[i], ends[i % #ends + 1], color(orbit.link), 0.09, folder)
			end
		end
	end
	if fx.strike then
		local ends, beams = {}, {}
		for i = 1, BOLT + 1 do
			ends[i] = attach(Workspace.Terrain, CFrame.new(en.root.Position))
		end
		for i = 1, BOLT do
			beams[i] = line(ends[i], ends[i + 1], color(fx.strike.color, fx.strike.to), fx.strike.width, handle)
		end
		en.bolt = { ends = ends, beams = beams }
	end
	if (fx.flourish or 1) > 1 then
		local hex = if fx.trail then fx.trail.color else "#FFFFFF"
		local e = flat("explosion01_shockwave_main", hex, 0.7, 2, if fx.flourish == 3 then 16 else 9, 0.9)
		e.Parent = attach(en.root, CFrame.new(0, footY(en) + 0.15, 0))
		en.ring = e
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
		table.insert(en.emitters, { e = e, rate = Config.GROUND_RATE, layer = "ground" })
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
	local lite = weak()
	local scale = 1
	if stowed(en) or firstPerson(en) or dist > FAR then
		scale = 0
	else
		if calm or lite then
			scale = 0.5
		end
		if dist > NEAR then
			scale *= 0.5
		end
	end
	-- the camera of the dive is far away, so your own rod turns off there too
	local full = scale > 0 and not calm and (own or dist <= NEAR)
	local shown = 0
	if full and en.fx.orbit then -- weak devices: about half, always even so wings keep both sides
		shown = if lite then math.min(math.ceil(#en.orbs / 4) * 2, #en.orbs) else #en.orbs
	end
	if not force and scale == en.scale and full == en.full and shown == en.shown then
		return
	end
	en.scale, en.full, en.shown = scale, full, shown
	for _, m in en.emitters do
		m.e.Rate = m.rate * scale
		m.e.Enabled = scale > 0
			and (
				if m.layer == "ground"
					then full and not lite
					else full or m.layer == "tip" or (m.layer == "far" and not calm)
			)
	end
	if en.shine then
		en.shine.Enabled = scale > 0
	end
	if en.light then
		en.light.Enabled = scale > 0 and (own or dist <= NEAR)
	end
	for _, m in en.motion do
		m.Enabled = full
	end
	for i, p in en.orbs do
		p.Transparency = if i <= shown then 0 else 1
	end
	for i, tail in en.tails do
		tail.Enabled = i <= shown and not lite
	end
	for i, link in en.links do -- the last one closes a halo; a constellation stays open
		link.Enabled = if i == #en.links
			then shown == #en.orbs and en.fx.orbit ~= nil and en.fx.orbit.motion == "halo"
			else i < shown
	end
	if en.bolt and not full then
		for _, b in en.bolt.beams do
			b.Enabled = false
		end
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
		fx = Config.rods[info.id],
		handle = handle,
		shaft = RodBuilder.beamAxis(tip, grip),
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
		tails = {},
		links = {},
		shown = 0,
		bolt = nil,
		nextBolt = 0,
		boltOff = 0,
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

-- The ground under a point beside the player; nil in the air or over water.
local function groundUnder(en: Entry, from: Vector3): Vector3?
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { en.character }
	params.RespectCanCollide = true -- not on invisible walk-through zones
	local hit = Workspace:Raycast(from, Vector3.new(0, footY(en) - 1, 0), params)
	return if hit and hit.Material ~= Enum.Material.Water then hit.Position + Vector3.new(0, 0.1, 0) else nil
end

local function mark(en: Entry, at: Vector3)
	if en.step and en.stepAt then
		en.stepAt.WorldPosition = at
		en.step:Emit(1)
	end
end

local function footprint(en: Entry)
	if en.step then
		en.side = -en.side
		local at = groundUnder(en, en.root.CFrame * Vector3.new(en.side * 0.6, 0, 0))
		if at then
			mark(en, at)
		end
	end
end

-- Lightning from the rod tip to the ground next to the player, now and then.
local function strike(en: Entry, t: number)
	local bolt, info = en.bolt, en.fx.strike
	if bolt == nil or info == nil then
		return
	end
	if en.boltOff > 0 and t >= en.boltOff then
		en.boltOff = 0
		for _, b in bolt.beams do
			b.Enabled = false
		end
	end
	if t < en.nextBolt then
		return
	end
	en.nextBolt = t + info.every * rng:NextNumber(0.7, 1.3)
	local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(2.5, 4.5)
	local to = groundUnder(en, en.root.Position + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
	if to == nil then
		return
	end
	local from = en.tip.WorldPosition
	for i, at in bolt.ends do
		local jag = if i == 1 or i == #bolt.ends then Vector3.zero else rng:NextUnitVector() * 0.9
		at.WorldPosition = from:Lerp(to, (i - 1) / BOLT) + jag
	end
	for _, b in bolt.beams do
		b.Enabled = true
	end
	en.boltOff = t + BOLT_TIME
	mark(en, to)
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
		if not en.full or en.rod.Parent == nil then -- a swapped rod waits for the next scan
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
			local motion = RodMotion[orbit.motion]
			local center = if orbit.around == "shaft"
				then en.handle.CFrame * en.shaft
				else CFrame.new(if orbit.around == "tip" then en.tip.WorldPosition else en.root.Position)
			if motion.facing then
				center *= en.root.CFrame.Rotation
			end
			for i = 1, en.shown do
				local x, y, z, rx, ry, rz, fade = motion.place(i, en.shown, t, orbit.radius, orbit.speed, en.walk)
				local p = en.orbs[i]
				p.Transparency = fade
				if motion.loops then -- back at the start: no streak across the gap
					if fade >= 0.8 and en.tails[i] then
						en.tails[i]:Clear()
					end
				end
				table.insert(parts, p)
				table.insert(frames, center * CFrame.new(x, y, z) * CFrame.Angles(rx, ry, rz))
			end
		end
		strike(en, t)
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
			for _, tail in en.tails do
				tail:Clear()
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
		local power = en.fx.flourish or 1
		local f = (t - en.flourish) / FLOURISH[power]
		local done = f >= 1 or fishing
		if not done then -- raise it high, spin it on its own axis, bring it down
			local up = math.clamp(math.min(f, 1 - f) * 4, 0, 1)
			up = up * up * (3 - 2 * up)
			shoulder += up * 75
			wrist -= up * 45
		end
		if en.weld then
			local spin = if done then 0 else math.pi * 2 * (1 + power) * f * f * (3 - 2 * f)
			en.weld.C0 = RodBuilder.holdC0(RodBuilder.HOLD_ANGLE) * CFrame.Angles(0, 0, spin)
		end
		if done then
			en.flourish = 0
		elseif en.burst and f > 0.4 then
			en.burst = false
			if en.emitters[1] then
				en.emitters[1].e:Emit(math.ceil(BURST * power * en.scale))
			end
			if en.ring and en.full then
				en.ring:Emit(1)
			end
			en.nextBolt = 0 -- a storm rod strikes at the top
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
