--!strict
-- Makes every aquarium feel alive, client-side only: fish swim loops around their home spot
-- (the spot where the player placed them), bob, wiggle and face where they swim; seaweed sways.
-- Prismatic animals cycle their colors through the rainbow (only near the camera, to save mobile).
-- Moving anchored parts locally is visual only; the server never reads these positions.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local STEP = 1 / 30 -- update rate (s)

type Swimmer = {
	model: Model,
	home: Vector3,
	radius: number,
	speed: number,
	phase: number,
	height: number,
	hues: { { part: BasePart, h: number, s: number, v: number } },
}
local swimmers: { [Model]: Swimmer } = {}
local weeds: { { part: BasePart, base: CFrame, phase: number, len: number } } = {}
local rng = Random.new()

local function addFish(model: Instance)
	if not model:IsA("Model") then
		return
	end
	-- wait a frame so the server's PivotTo has replicated
	task.defer(function()
		if model.Parent == nil then
			return
		end
		local hues = {}
		if model:GetAttribute("Shine") == "Prismatic" then
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") and part.Transparency < 1 then
					local h, sat, v = part.Color:ToHSV()
					table.insert(hues, { part = part, h = h, s = math.max(sat, 0.55), v = math.max(v, 0.85) })
				end
			end
		end
		swimmers[model] = {
			hues = hues,
			model = model,
			home = model:GetPivot().Position,
			radius = rng:NextNumber(1.5, 3.2),
			speed = rng:NextNumber(0.5, 0.9) * (if rng:NextNumber() < 0.5 then -1 else 1),
			phase = rng:NextNumber(0, math.pi * 2),
			height = rng:NextNumber(2.5, 7.5),
		}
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
	acc = 0
	local t = os.clock()
	local camPos = Workspace.CurrentCamera.CFrame.Position
	for model, s in swimmers do
		if model.Parent == nil then
			swimmers[model] = nil
			continue
		end
		local a = s.phase + t * s.speed
		local pos = s.home
			+ Vector3.new(math.cos(a) * s.radius, s.height + math.sin(t * 1.7 + s.phase) * 0.6, math.sin(a) * s.radius)
		-- tangent of the loop; models face -Z
		local dir = Vector3.new(-math.sin(a), 0, math.cos(a)) * math.sign(s.speed)
		local wiggle = math.sin(t * 9 + s.phase) * math.rad(7)
		model:PivotTo(CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, wiggle, 0))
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
end)

return {}
