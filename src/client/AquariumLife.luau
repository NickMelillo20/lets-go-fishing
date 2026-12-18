--!strict
-- Makes every aquarium feel alive, client-side only: fish roam the whole tank (starting from the spot
-- where the player placed them), gliding between random points with eased turns, bobbing, wiggling and
-- facing where they swim; seaweed and upgrade plants sway.
-- Prismatic animals cycle their colors through the rainbow (only near the camera, to save mobile).
-- Moving anchored parts locally is visual only; the server never reads these positions.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local STEP = 1 / 30 -- update rate (s)
local TANK_TOP = 12 -- fallback swim ceiling above the sand if the tank's Water part is missing
local MARGIN = 2.5 -- keep fish this far from the glass
local FAR = 150 -- beyond this from the camera, keep simulating but skip PivotTo / sway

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
	hues: { { part: BasePart, h: number, s: number, v: number } },
}
local swimmers: { [Model]: Swimmer } = {}
local weeds: { { part: BasePart, base: CFrame, phase: number, len: number } } = {}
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

local function addFish(model: Instance)
	if not model:IsA("Model") then
		return
	end
	-- wait a frame so the server's PivotTo has replicated
	task.defer(function()
		if model.Parent == nil then
			return
		end
		local plot = model.Parent.Parent
		local base = plot and plot:FindFirstChild("Base")
		if not (base and base:IsA("BasePart")) then
			return
		end
		local hues = {}
		local shine = model:GetAttribute("Shine")
		if shine == "Prismatic" or shine == "Celestial" or shine == "Cosmic" then
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") and part.Transparency < 1 then
					local h, sat, v = part.Color:ToHSV()
					table.insert(hues, { part = part, h = h, s = math.max(sat, 0.55), v = math.max(v, 0.85) })
				end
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
		-- 1 stud headroom covers the 0.3 bob and the climb tilt
		local hi = Vector3.new(base.Position.X + hx, math.max(surface - 1 - above, yLo), base.Position.Z + hz)
		local start = model:GetPivot() -- the server-placed spot is just the start point
		local look = start.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		local s: Swimmer = {
			hues = hues,
			model = model,
			lo = lo,
			hi = hi,
			pos = start.Position:Max(lo):Min(hi),
			dir = look,
			face = if flat.Magnitude > 0.1 then flat.Unit else -Vector3.zAxis,
			speed = 0,
			cruise = rng:NextNumber(2.5, 4.5),
			target = Vector3.zero,
			phase = rng:NextNumber(0, math.pi * 2),
		}
		s.target = pickTarget(s)
		swimmers[model] = s
	end)
end

local function watchPlot(plot: Instance)
	local animals = plot:WaitForChild("Animals", 10)
	if animals then
		animals.ChildAdded:Connect(addFish)
		animals.ChildRemoved:Connect(function(child)
			swimmers[child :: Model] = nil
		end)
		for _, child in animals:GetChildren() do
			addFish(child)
		end
	end
	local function addWeed(child: Instance)
		if child:IsA("BasePart") and child.Name == "Seaweed" then
			table.insert(weeds, { part = child, base = child.CFrame, phase = rng:NextNumber(0, 6), len = child.Size.X })
		end
	end
	plot.ChildAdded:Connect(addWeed)
	for _, child in plot:GetChildren() do
		addWeed(child)
	end
	-- upgrade plants (ZooService rebuilds the folder): a "Sway" attribute = sway amplitude in degrees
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

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < STEP then
		return
	end
	local step = math.min(acc, 0.1) -- a hitch never teleports a fish
	acc = 0
	local t = os.clock()
	local camPos = Workspace.CurrentCamera.CFrame.Position
	local turn = 1 - math.exp(-1.6 * step) -- eased steering
	local ease = 1 - math.exp(-1.2 * step) -- eased speed changes
	for model, s in swimmers do
		if model.Parent == nil then
			swimmers[model] = nil
			continue
		end
		local to = s.target - s.pos
		local dist = to.Magnitude
		if dist < 1.5 then
			s.target = pickTarget(s)
			to = s.target - s.pos
			dist = to.Magnitude
		end
		local want = to / math.max(dist, 1e-3)
		local dir = s.dir:Lerp(want, turn)
		s.dir = if dir.Magnitude > 1e-3 then dir.Unit else s.face
		-- slow down while arriving and while turning hard, cruise otherwise
		local speed = s.cruise * math.clamp(dist / 5, 0.35, 1) * (0.55 + 0.45 * math.max(s.dir:Dot(want), 0))
		s.speed += (speed - s.speed) * ease
		s.pos = (s.pos + s.dir * s.speed * step):Max(s.lo):Min(s.hi)
		local flat = Vector3.new(s.dir.X, 0, s.dir.Z)
		if flat.Magnitude > 0.2 then
			s.face = flat.Unit
		end
		local pos = s.pos + Vector3.new(0, math.sin(t * 1.7 + s.phase) * 0.3, 0)
		if (pos - camPos).Magnitude > FAR then
			continue
		end
		-- models face -Z; tilt gently with climbs and dives, wiggle the tail
		local look = s.face + Vector3.new(0, math.clamp(s.dir.Y, -0.4, 0.4), 0)
		local wiggle = math.sin(t * 9 + s.phase) * math.rad(7)
		model:PivotTo(CFrame.lookAt(pos, pos + look) * CFrame.Angles(0, wiggle, 0))
		if #s.hues > 0 and (pos - camPos).Magnitude < 80 then
			for _, p in s.hues do
				p.part.Color = Color3.fromHSV((p.h + t * 0.25) % 1, p.s, p.v)
			end
		end
	end
	for _, w in weeds do
		local tilt = math.sin(t * 1.3 + w.phase) * math.rad(10)
		-- rotate around the stalk's base (cylinder runs along its X axis, base at -X)
		local pivot = w.base * CFrame.new(-w.len / 2, 0, 0)
		w.part.CFrame = pivot * CFrame.Angles(0, 0, tilt) * CFrame.new(w.len / 2, 0, 0)
	end
	for model, p in plants do
		if (p.base.Position - camPos).Magnitude < FAR then
			local a = t * 1.1 + p.phase
			model:PivotTo(p.base * CFrame.Angles(math.sin(a * 0.7) * p.amp * 0.5, 0, math.sin(a) * p.amp))
		end
	end
end)

return {}
