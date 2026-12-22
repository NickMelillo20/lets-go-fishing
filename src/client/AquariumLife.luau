--!strict
-- Makes every aquarium feel alive, client-side only: fish roam the whole tank (starting from the spot
-- where the player placed them), gliding between random points with eased turns, bobbing, bending their
-- bodies (Visual/Swim), leaning into turns and facing where they swim, with a short rest now and then; seaweed
-- and upgrade plants sway. Outside the tanks: the dock lanterns swing and fish shadows circle in the AFK pond.
-- Size tags show in the tank (Config/Sizes tank / swim / breach): Gigantic fish tower out over the rim and
-- glide slowly, Tiny ones dart about.
-- Prismatic animals cycle their colors through the rainbow (only near the camera, to save mobile).
-- Moving anchored parts locally is visual only; the server never reads these positions.
-- A tank fish is up to 70 boxes: its welds are cut on this client and all fish move in one BulkMoveTo per step.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local AnimalBuilder = require(ReplicatedStorage.Shared.Visual.AnimalBuilder)
local Swim = require(ReplicatedStorage.Shared.Visual.Swim)
local Sizes = require(ReplicatedStorage.Shared.Config.Sizes)

local STEP = 1 / 30 -- update rate (s)
local TANK_TOP = 12 -- fallback swim ceiling above the sand if the tank's Water part is missing
local MARGIN = 2.5 -- keep fish this far from the glass
local FAR = 150 -- beyond this from the camera, keep simulating but skip moving / swaying them
local PLATE_HIDE = 10 -- a fish's nameplate hides when the camera is this close (inside the tank it filled a phone)
-- bodies bend and Prismatic colors cycle only this close to the camera
local NEAR = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then 40 else 80
local REST = 0.35 -- chance to hover for a moment on reaching a point
local BANK, MAX_BANK = 0.3, math.rad(24) -- lean per radian/s of turning
local MIN_LEN, MAX_LEN = 2, 25 -- longest side in the tank (studs): Tiny stays visible, Gigantic still turns
local sizeByScale: { [number]: Sizes.Size } = {} -- AnimalBuilder tags each model with its size's `scale`
local normalSize = Sizes[1]
for _, size in Sizes do
	sizeByScale[size.scale] = size
	if size.id == "Normal" then
		normalSize = size
	end
end

type Swimmer = {
	model: Model,
	lo: Vector3, -- swim box for the model pivot (world space; tanks are axis-aligned)
	hi: Vector3,
	pos: Vector3,
	dir: Vector3, -- unit heading, eased toward the target
	face: Vector3, -- last flat heading, so a steep climb never flips the model
	speed: number,
	cruise: number,
	target: Vector3,
	phase: number,
	rig: Swim.Rig?, -- nil = nothing on this model bends
	body: Swim.Body,
	radius: number, -- from the pivot, around the animal and its nameplate
	hidden: boolean, -- off screen (or new): its parts are not where `pos` is
	beat: number, -- where the swim cycle is (radians)
	tempo: number, -- Config/Sizes swim: speed, steering and tail beat
	dart: number, -- above 0: quick bursts of speed (small fish)
	bob: number, -- bob height (studs)
	rest: number, -- hovers until this os.clock()
	roll: number, -- lean into the turn (radians)
	plate: BillboardGui?, -- AquariumService's nameplate
	hues: { { part: BasePart, h: number, s: number, v: number } },
	band: { from: number, span: number }?, -- the colors the rainbow tiers cycle
}
local swimmers: { [Model]: Swimmer } = {}
-- What addFish did to a model, so release can hand it back as the server sent it
type Taken = { root: BasePart, home: CFrame, grow: number, body: Swim.Body?, links: { RBXScriptConnection } }
local taken: { [Model]: Taken } = {}
local moved: { BasePart }, frames: { CFrame } = {}, {} -- this step's BulkMoveTo
local weeds: { [BasePart]: { base: CFrame, phase: number, len: number } } = {}
local plants: { [Model]: { base: CFrame, phase: number, amp: number } } = {}
local rng = Random.new()

local function randomPoint(s: Swimmer): Vector3
	return Vector3.new(rng:NextNumber(s.lo.X, s.hi.X), rng:NextNumber(s.lo.Y, s.hi.Y), rng:NextNumber(s.lo.Z, s.hi.Z))
end

local function pickTarget(s: Swimmer): Vector3
	for _ = 1, 6 do -- prefer a point well across the tank so fish cover all of it
		local p = randomPoint(s)
		if Vector3.new(p.X - s.pos.X, 0, p.Z - s.pos.Z).Magnitude > 8 then
			return p
		end
	end
	return randomPoint(s)
end

-- Forgets a model and undoes addFish: streaming can bring the same instance back, and it would grow twice.
-- resized: the server just sent new sizes and places, keep those.
local function release(model: Model, resized: boolean?)
	local k = taken[model]
	if k == nil then
		return
	end
	taken[model], swimmers[model] = nil, nil
	for _, link in k.links do
		link:Disconnect()
	end
	if k.root.Parent ~= model then
		return -- destroyed
	end
	if resized then
		k.root.CFrame = k.home -- the server's root never moved, so its place was not sent again
		return
	end
	if k.body then
		for _, e in k.body do
			e.part.CFrame = k.home * e.rest
		end
	else
		model:PivotTo(k.home)
	end
	model:ScaleTo(model:GetScale() / k.grow)
end

local function takeFish(model: Instance, old: Swimmer?)
	if not model:IsA("Model") then
		return
	end
	-- wait a frame so the server's PivotTo has replicated
	task.defer(function()
		local root = model.PrimaryPart
		if model.Parent == nil or root == nil or taken[model] then
			return -- a second call would scale it twice
		end
		local plot = model.Parent.Parent
		local base = plot and plot:FindFirstChild("Base")
		if not (base and base:IsA("BasePart")) then
			return
		end
		local hues = {}
		local shine = model:GetAttribute("Shine")
		local band = AnimalBuilder.HUES[shine]
		if band then
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") and part.Transparency < 1 and part.Name ~= "Eye" then
					local h, sat, v = part.Color:ToHSV()
					table.insert(hues, { part = part, h = h, s = math.max(sat, 0.55), v = math.max(v, 0.85) })
				end
			end
		end
		-- the size tag in the tank: grow from the server's hatch-sized model to the tank size
		local size = sizeByScale[model:GetAttribute("SizeScale") :: number] or normalSize
		local ext0 = model:GetExtentsSize()
		local longest = math.max(ext0.X, ext0.Y, ext0.Z) * size.tank / size.scale
		local grow = math.clamp(longest, MIN_LEN, MAX_LEN) / math.max(ext0.X, ext0.Y, ext0.Z, 1e-3)
		local k: Taken = { root = root, home = root.CFrame, grow = 1, links = {} }
		taken[model] = k
		if math.abs(grow - 1) > 1e-3 then
			k.grow = grow
			model:ScaleTo(model:GetScale() * grow) -- bones too (never Size)
			local gui = model:FindFirstChildOfClass("BillboardGui")
			if gui then -- same rule as AquariumService: 1.8 studs over the top
				gui.StudsOffsetWorldSpace = Vector3.new(0, model:GetExtentsSize().Y + 1.8, 0)
			end
		end
		if model:GetAttribute("Plan") == "tree" then -- the Christmas Tree stands on the sand where it was placed
			local at = model:GetPivot().Position
			model:PivotTo(CFrame.new(at.X, base.Position.Y + base.Size.Y / 2, at.Z))
			return
		end
		for _, d in model:GetDescendants() do -- anchor all of it before the first weld goes
			if d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		for _, d in model:GetDescendants() do
			if d:IsA("WeldConstraint") then
				d:Destroy()
			end
		end
		-- swim box: the floor minus a margin (wider for big fish), from the sand to just under the surface.
		-- The pivot sits at the belly, so measure how far the model reaches below and above it.
		local box, ext = model:GetBoundingBox()
		local pivotY = model:GetPivot().Position.Y
		local below = pivotY - (box.Position.Y - ext.Y / 2)
		local above = box.Position.Y + ext.Y / 2 - pivotY
		local m = MARGIN + math.max(ext.X, ext.Z) / 2
		local half, top = base.Size / 2, base.Position.Y + base.Size.Y / 2
		local water = (base.Parent :: Instance):FindFirstChild("Water")
		local surface = if water and water:IsA("BasePart") then water.Position.Y + water.Size.Y / 2 else top + TANK_TOP
		local hx, hz = math.max(half.X - m, 1), math.max(half.Z - m, 1)
		local yLo = top + 0.8 + below
		local lo = Vector3.new(base.Position.X - hx, yLo, base.Position.Z - hz)
		-- 1 stud headroom covers the bob and the climb tilt; Huge and Gigantic may rise out over the rim
		local ceiling = surface - 1 - above + size.breach * ext.Y
		local hi = Vector3.new(base.Position.X + hx, math.max(ceiling, yLo), base.Position.Z + hz)
		local start = model:GetPivot() -- the server-placed spot is just the start point
		local look = start.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		local rig = Swim.attach(model, tostring(model:GetAttribute("Plan")))
		local body = Swim.body(model, root, rig)
		k.body = body
		local size0 = root.Size.X
		local s: Swimmer = {
			hues = hues,
			band = band,
			model = model,
			lo = lo,
			hi = hi,
			pos = start.Position:Max(lo):Min(hi),
			dir = look,
			face = if flat.Magnitude > 0.1 then flat.Unit else -Vector3.zAxis,
			speed = 0,
			cruise = rng:NextNumber(2.5, 4.5) * size.swim,
			target = Vector3.zero,
			phase = rng:NextNumber(0, math.pi * 2),
			rig = rig,
			body = body,
			-- 1.2: the tail beats out of the resting box; 6.2: the nameplate over it
			radius = math.max(((box.Position - start.Position).Magnitude + ext.Magnitude / 2) * 1.2, ext.Y + 6.2),
			hidden = true,
			beat = rng:NextNumber(0, math.pi * 2),
			tempo = size.swim,
			dart = math.max(size.swim - 1, 0),
			bob = 0.3 * math.sqrt(size.tank),
			rest = 0,
			roll = 0,
			plate = model:FindFirstChildOfClass("BillboardGui"),
		}
		if old then -- taken again after a server change: swim on from the same spot
			s.pos, s.dir, s.face, s.speed = old.pos:Max(lo):Min(hi), old.dir, old.face, old.speed
		end
		s.target = pickTarget(s)
		swimmers[model] = s
		-- anything the server changes later (a part that arrives late, a new size or look): start over with it
		local function again(resized: boolean?)
			if swimmers[model] == s then
				release(model, resized)
				takeFish(model, s)
			end
		end
		k.links = {
			model.DescendantAdded:Connect(function(d)
				if d:IsA("BasePart") or d:IsA("WeldConstraint") then
					again()
				end
			end),
			root:GetPropertyChangedSignal("Size"):Connect(function()
				if math.abs(root.Size.X - size0) > 1e-3 then -- not our own ScaleTo, whose event may come late
					again(true)
				end
			end),
			model:GetAttributeChangedSignal("Shine"):Connect(function()
				again()
			end),
		}
	end)
end

local function addFish(model: Instance)
	takeFish(model)
end

local function watchPlot(plot: Instance)
	local animals = plot:WaitForChild("Animals", 10)
	if animals then
		animals.ChildAdded:Connect(addFish)
		animals.ChildRemoved:Connect(function(child)
			release(child :: Model)
		end)
		for _, child in animals:GetChildren() do
			addFish(child)
		end
	end
	local function addWeed(child: Instance)
		if child:IsA("BasePart") and child.Name == "Seaweed" then
			weeds[child] = { base = child.CFrame, phase = rng:NextNumber(0, 6), len = child.Size.X }
		end
	end
	plot.ChildAdded:Connect(addWeed)
	plot.ChildRemoved:Connect(function(child) -- streamed out: upright again, or it comes back with a crooked base
		local w = weeds[child :: BasePart]
		if w then
			weeds[child :: BasePart] = nil;
			(child :: BasePart).CFrame = w.base
		end
	end)
	for _, child in plot:GetChildren() do
		addWeed(child)
	end
	-- upgrade plants (AquariumService rebuilds the folder): a "Sway" attribute = sway amplitude in degrees
	local plantFolder = plot:WaitForChild("Plants", 10)
	if plantFolder then
		local function addPlant(child: Instance)
			local amp = child:GetAttribute("Sway")
			if child:IsA("Model") and type(amp) == "number" then
				plants[child] = { base = child:GetPivot(), phase = rng:NextNumber(0, 6), amp = math.rad(amp) }
			end
		end
		plantFolder.ChildAdded:Connect(addPlant)
		plantFolder.ChildRemoved:Connect(function(child)
			plants[child :: Model] = nil
		end)
		for _, child in plantFolder:GetChildren() do
			addPlant(child)
		end
	end
end

task.spawn(function()
	local plots = Workspace:WaitForChild("Plots")
	plots.ChildAdded:Connect(watchPlot)
	for _, plot in plots:GetChildren() do
		task.spawn(watchPlot, plot)
	end
end)

-- dock lanterns (WorldService): the pivot is the hook, so they swing like the plants sway
local function addLantern(model: Instance)
	local amp = model:GetAttribute("Sway")
	if model:IsA("Model") and type(amp) == "number" then
		plants[model] = { base = model:GetPivot(), phase = rng:NextNumber(0, 6), amp = math.rad(amp) }
	end
end
CollectionService:GetInstanceAddedSignal("Lantern"):Connect(addLantern)
CollectionService:GetInstanceRemovedSignal("Lantern"):Connect(function(model)
	plants[model :: Model] = nil
end)
for _, model in CollectionService:GetTagged("Lantern") do
	addLantern(model)
end

-- AFK pond: dark fish shapes circle just on the surface, and one of them leaves a ring every second or so
type Shadow = { body: BasePart, tail: BasePart, radius: number, speed: number, phase: number }
local shadows: { Shadow } = {}
local pondCenter = Vector3.zero
local ripple: ParticleEmitter? = nil
local rippleAt, nextRipple = Instance.new("Attachment"), 0
task.spawn(function()
	local anchor = Workspace:WaitForChild("Map"):WaitForChild("TrainingPond"):WaitForChild("SignAnchor") :: BasePart
	pondCenter = anchor.Position + Vector3.new(0, 0.58, 0) -- the water's top is 0.45 above the ground
	local folder = Instance.new("Folder")
	folder.Name = "PondShadows"
	folder.Parent = Workspace
	local function dark(size: Vector3): BasePart
		local p = Instance.new("Part")
		p.Size = size
		p.Color = Color3.fromHex("#0B2A4A")
		p.Material = Enum.Material.SmoothPlastic
		p.Transparency = 0.5
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		p.Parent = folder
		return p
	end
	for i = 1, 3 do
		local size = 0.8 + i * 0.25
		shadows[i] = {
			body = dark(Vector3.new(0.8 * size, 0.06, 1.8 * size)),
			tail = dark(Vector3.new(0.9 * size, 0.06, 0.5 * size)),
			radius = 1.3 + i * 0.95,
			speed = (if i % 2 == 0 then -1 else 1) * (0.75 - i * 0.12),
			phase = i * 2.1,
		}
	end
	rippleAt.Parent = Workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/explosion01_shockwave_main.dds"
	e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	e.EmissionDirection = Enum.NormalId.Top
	e.Speed = NumberRange.new(0.02) -- only gives the ring its facing
	e.SpreadAngle = Vector2.zero
	e.Lifetime = NumberRange.new(1.6)
	e.Size = NumberSequence.new(0.6, 4)
	e.Transparency = NumberSequence.new(0.35, 1)
	e.LightEmission = 0.4
	e.Enabled = false
	e.Parent = rippleAt
	ripple = e
end)

local function swimPond(t: number)
	for i, s in shadows do
		local a = t * s.speed + s.phase
		local r = s.radius + math.sin(t * 0.6 + s.phase) * 0.5
		local at = pondCenter + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local ahead = Vector3.new(-math.sin(a), 0, math.cos(a)) * math.sign(s.speed)
		local cf = CFrame.lookAt(at, at + ahead) * CFrame.Angles(0, math.sin(t * 5 + i) * 0.12, 0)
		s.body.CFrame = cf
		s.tail.CFrame = cf
			* CFrame.new(0, 0, s.body.Size.Z * 0.45)
			* CFrame.Angles(0, math.sin(t * 5 + i - 1) * 0.5, 0)
			* CFrame.new(0, 0, s.tail.Size.Z * 0.4)
	end
	if ripple and t >= nextRipple then
		nextRipple = t + rng:NextNumber(0.8, 1.8)
		rippleAt.WorldPosition = shadows[rng:NextInteger(1, #shadows)].body.Position + Vector3.new(0, 0.05, 0)
		ripple:Emit(1)
	end
end

-- Queues all parts of a fish at the spot where it swims now. Models face -Z; tilt gently with climbs and dives.
local function placeFish(s: Swimmer, pos: Vector3, t: number)
	local look = s.face + Vector3.new(0, math.clamp(s.dir.Y, -0.4, 0.4), 0)
	local wiggle = if s.rig then 0 else math.sin(t * 9 + s.phase) * math.rad(7)
	Swim.place(s.body, CFrame.lookAt(pos, pos + look) * CFrame.Angles(0, wiggle, s.roll), moved, frames)
end

local function moveAll()
	if #moved > 0 then
		Workspace:BulkMoveTo(moved, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moved)
		table.clear(frames)
	end
end

local function bobbed(s: Swimmer, t: number): Vector3
	return s.pos + Vector3.new(0, math.sin(t * 1.7 + s.phase) * s.bob, 0)
end

-- Camera and the tangents of its half angles, for Swim.inView
local function view(): (CFrame, number, number)
	local camera = Workspace.CurrentCamera
	local high = math.tan(math.rad(camera.FieldOfView) / 2)
	return camera.CFrame, high * camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1), high
end

-- The camera turns between two steps: put a fish in its place in the very frame it comes into view
RunService:BindToRenderStep("TankFishInView", Enum.RenderPriority.Last.Value, function()
	local t = os.clock()
	local cam, wide, high = view()
	for _, s in swimmers do
		if s.hidden then
			local pos = bobbed(s, t)
			if Swim.inView(cam:PointToObjectSpace(pos), s.radius, wide, high) then
				s.hidden = false
				placeFish(s, pos, t)
			end
		end
	end
	moveAll()
end)

local acc = 0
local frame = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < STEP then
		return
	end
	local step = math.min(acc, 0.1) -- a hitch never teleports a fish
	acc = 0
	frame += 1
	local t = os.clock()
	local cam, wide, high = view()
	local camPos = cam.Position
	for model, s in swimmers do
		if model.Parent == nil then
			release(model)
			continue
		end
		local to = s.target - s.pos
		local dist = to.Magnitude
		if dist < 1.5 then
			s.target = pickTarget(s)
			if rng:NextNumber() < REST then
				s.rest = t + rng:NextNumber(1, 2.5)
			end
			to = s.target - s.pos
			dist = to.Magnitude
		end
		local resting = t < s.rest -- hangs in place and slowly looks toward the next point
		local turn = 1 - math.exp(-(if resting then 0.5 else 1.6) * s.tempo * step) -- eased steering: big fish turn slowly
		local ease = 1 - math.exp(-1.2 * s.tempo * step) -- eased speed changes
		local want = to / math.max(dist, 1e-3)
		local dir = s.dir:Lerp(want, turn)
		s.dir = if dir.Magnitude > 1e-3 then dir.Unit else s.face
		-- slow down while arriving and while turning hard, cruise otherwise
		local speed = s.cruise * math.clamp(dist / 5, 0.35, 1) * (0.55 + 0.45 * math.max(s.dir:Dot(want), 0))
		s.speed += ((if resting then speed * 0.12 else speed) - s.speed) * ease
		local burst = if resting then 1 else 1 + s.dart * 3 * math.max(math.sin(t * 2.3 + s.phase), 0) ^ 6 -- small fish dart
		s.pos = (s.pos + s.dir * s.speed * burst * step):Max(s.lo):Min(s.hi)
		local flat = Vector3.new(s.dir.X, 0, s.dir.Z)
		local lean = 0
		if flat.Magnitude > 0.2 then
			local face = flat.Unit
			local yaw = math.asin(math.clamp(s.face:Cross(face).Y, -1, 1)) / step -- left turn = positive
			lean = math.clamp(yaw * BANK, -MAX_BANK, MAX_BANK)
			s.face = face
		end
		s.roll += (lean - s.roll) * (1 - math.exp(-4 * step))
		local pos = bobbed(s, t)
		local camDist = (pos - camPos).Magnitude
		local plate = s.plate
		if plate and plate.Enabled ~= (camDist > PLATE_HIDE) then -- write only on change
			plate.Enabled = camDist > PLATE_HIDE
		end
		-- block animals are 20-70 parts each: far ones move every third step only and keep their last bend
		local third = (frame + math.floor(s.phase * 100)) % 3 == 0
		if camDist > FAR then
			continue
		end
		local back = s.hidden
		s.hidden = not Swim.inView(cam:PointToObjectSpace(pos), s.radius, wide, high)
		if s.hidden or camDist > NEAR and not third and not back then
			continue
		end
		if camDist <= NEAR and s.rig then -- faster fish beat faster and bend a little more
			local effort = s.speed / s.cruise
			s.beat += step * s.rig.rate * s.tempo * (0.5 + 0.5 * effort)
			if #s.rig.joints > 0 then
				Swim.pose(s.rig, s.beat, 0.7 + 0.4 * effort)
			else
				Swim.flex(s.body, s.rig, s.beat, 0.7 + 0.4 * effort)
			end
		end
		placeFish(s, pos, t)
		if camDist > NEAR then
			continue
		end
		local band = s.band
		if band and third then -- 10 color changes a second look the same as 30
			for _, p in s.hues do
				local hue = (p.h + t * 0.25) % 1
				if band.span < 1 then -- Celestial / Cosmic: swing inside their own colors
					hue = band.from + band.span * (0.5 + 0.5 * math.sin(t * 1.5 + p.h * 40))
				end
				p.part.Color = Color3.fromHSV(hue, p.s, p.v)
			end
		end
	end
	moveAll()
	if (pondCenter - camPos).Magnitude < FAR then
		swimPond(t)
	end
	for part, w in weeds do
		if (w.base.Position - camPos).Magnitude > FAR then
			continue
		end
		local tilt = math.sin(t * 1.3 + w.phase) * math.rad(10)
		-- rotate around the stalk's base (cylinder runs along its X axis, base at -X)
		local pivot = w.base * CFrame.new(-w.len / 2, 0, 0)
		part.CFrame = pivot * CFrame.Angles(0, 0, tilt) * CFrame.new(w.len / 2, 0, 0)
	end
	for model, p in plants do
		if (p.base.Position - camPos).Magnitude < FAR then
			local a = t * 1.1 + p.phase
			model:PivotTo(p.base * CFrame.Angles(math.sin(a * 0.7) * p.amp * 0.5, 0, math.sin(a) * p.amp))
		end
	end
end)

return {}
