--!strict
-- Per-player world hints:
--   * "+N m/s" over the training pond (depends on your pond level) and "+N m" pops while you train
--   * a light runs along the ground guide chevrons
--   * a big bouncing arrow over the current objective (Objective.luau target)
--   * a small bouncing yellow ball over every stand where you can afford an upgrade

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Objective = require(script.Parent.Objective)

local map = Workspace:WaitForChild("Map")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

-- training pond rate label + "+N m" pops when Reach grows
task.spawn(function()
	local circle = map:WaitForChild("TrainingPond")
	local floor = circle:WaitForChild("SignAnchor") :: BasePart
	local gui = Ui.make("BillboardGui", {
		Name = "TrainHint",
		Adornee = floor,
		Size = UDim2.fromScale(8, 1.8),
		-- above the Upgrade Pond sign behind the pond and the AFK title, not across them (BUGS B6)
		StudsOffsetWorldSpace = Vector3.new(0, 14.2, 0), -- over the AFK title (y 11.5), above the leaderboards
		MaxDistance = 120,
		ResetOnSpawn = false,
		Parent = playerGui,
	})
	local rateLabel = Ui.label("", { Size = UDim2.fromScale(1, 1), TextColor3 = Ui.colors.money, Parent = gui })
	local lastReach: number? = nil
	local function onData(d: any)
		local perSecond = AnimalStats.trainRate(d, Players.LocalPlayer:GetAttribute("Reach2x") == true)
			* State.pondMult()
		rateLabel.Text = `+{NumberFormat.short(perSecond)}m / sec`
		local character = Players.LocalPlayer.Character
		local head = character and character:FindFirstChild("Head") :: BasePart?
		if lastReach and d.reach > lastReach and head then
			local pop = Ui.make("BillboardGui", {
				Adornee = head,
				Size = UDim2.fromScale(4, 1.2),
				StudsOffsetWorldSpace = Vector3.new(math.random(-10, 10) / 10, 2.5, 0),
				AlwaysOnTop = true,
				Parent = playerGui,
			})
			local l = Ui.label(
				`+{if d.reach - lastReach < 10
					then string.format("%.1fm", d.reach - lastReach)
					else NumberFormat.meters(d.reach - lastReach)} 🎯`,
				{
					Size = UDim2.fromScale(1, 1),
					TextColor3 = Color3.fromHex("#FF8A7A"),
					Parent = pop,
				}
			)
			TweenService:Create(pop, TweenInfo.new(0.9), { StudsOffsetWorldSpace = Vector3.new(0, 5, 0) }):Play()
			TweenService:Create(l, TweenInfo.new(0.9), { TextTransparency = 1 }):Play()
			task.delay(0.9, function()
				pop:Destroy()
			end)
		end
		lastReach = d.reach
	end
	State.Changed:Connect(onData)
	if State.data then
		onData(State.data)
	end
	Players.LocalPlayer:GetAttributeChangedSignal("PondBoost"):Connect(function()
		if State.data then
			onData(State.data)
		end
	end)
	-- while you fish (PondFishing, set locally by PondFishing.luau) the camera sits in the pond and these labels
	-- cover the leaderboards behind it; the HUD shows the rate then. The title is the server's billboard.
	local title = floor:FindFirstChildOfClass("BillboardGui")
	local function syncFishing()
		local fishing = Players.LocalPlayer:GetAttribute("PondFishing") == true
		gui.Enabled = not fishing
		if title then
			title.Enabled = not fishing
		end
	end
	Players.LocalPlayer:GetAttributeChangedSignal("PondFishing"):Connect(syncFishing)
	syncFishing()
end)

-- a light running along each route's chevrons
task.spawn(function()
	local guides = map:WaitForChild("Guides")
	task.wait(1) -- let the chevrons replicate
	local routes: { [string]: { [number]: { BasePart } } } = {}
	for _, p in guides:GetChildren() do
		local route, n = string.match(p.Name, "^Guide_(%w+)_(%d+)$")
		if route and n and p:IsA("BasePart") then
			routes[route] = routes[route] or {}
			local list = routes[route]
			local i = tonumber(n) :: number
			list[i] = list[i] or {}
			table.insert(list[i], p)
		end
	end
	while true do
		local t = os.clock()
		for _, chevrons in routes do
			local count = #chevrons
			for i, parts in chevrons do
				-- bright band moving toward the destination
				local phase = (t * 1.6 - i / count * 3) % 1
				local transparency = 0.1 + 0.7 * math.min(phase, 1 - phase) * 2
				for _, p in parts do
					p.Transparency = transparency
				end
			end
		end
		task.wait(0.05)
	end
end)

-- big bouncing arrow over the objective target
task.spawn(function()
	local arrow = Instance.new("Model")
	arrow.Name = "GuideArrow"
	local function piece(className: string, size: Vector3, cf: CFrame): BasePart
		local p = Instance.new(className) :: BasePart
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromHex("#FFD23F")
		p.Size = size
		p.CFrame = cf
		p.Parent = arrow
		return p
	end
	-- shaft over a downward-pointing head (two wedges back to back)
	local shaft = piece("Part", Vector3.new(1.6, 4, 1.6), CFrame.new(0, 4, 0))
	-- each wedge is half the head: its vertical edge sits on the center line, the tip points down
	piece("WedgePart", Vector3.new(1.6, 3, 2.4), CFrame.new(0, 0.5, 1.2) * CFrame.Angles(math.rad(180), 0, 0))
	piece(
		"WedgePart",
		Vector3.new(1.6, 3, 2.4),
		CFrame.new(0, 0.5, -1.2) * CFrame.Angles(math.rad(180), math.rad(180), 0)
	)
	arrow.PrimaryPart = shaft
	local hl = Instance.new("Highlight")
	hl.FillTransparency = 1
	hl.OutlineColor = Color3.new(1, 1, 1)
	hl.Parent = arrow
	arrow.Parent = Workspace

	-- resolved lazily: the map's parts may replicate after the first data sync
	local targetName: string? = nil
	local target: BasePart? = nil
	local function resolve()
		local inst = if targetName then map:FindFirstChild(targetName) else nil
		if inst and inst:IsA("Model") then
			inst = inst:FindFirstChild("SignAnchor") or inst:FindFirstChildWhichIsA("BasePart")
		end
		target = if inst and inst:IsA("BasePart") then inst else nil
	end
	local function onData(d: any)
		local _, name = Objective(d)
		targetName = name
		resolve()
	end
	State.Changed:Connect(onData)
	if State.data then
		onData(State.data)
	end
	RunService.RenderStepped:Connect(function()
		if target == nil and targetName then
			resolve()
		end
		local t = target
		local character = Players.LocalPlayer.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		-- hide once the player is there
		local scene = Workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable -- dive or hatch: it would block the view
		if t == nil or scene or (hrp and (hrp.Position - t.Position).Magnitude < 16) then
			arrow:PivotTo(CFrame.new(0, -500, 0))
			return
		end
		local now = os.clock()
		local top = t.Position + Vector3.new(0, t.Size.Y / 2 + 8 + math.sin(now * 3) * 1.2, 0)
		arrow:PivotTo(CFrame.new(top) * CFrame.Angles(0, now * 2, 0))
	end)
end)

-- bouncing yellow ball over a stand while something it sells is affordable (playtest 2026-12-22)
local player = Players.LocalPlayer
local BALLS: { { ids: { string }, lift: number, part: () -> Instance? } } = {
	{
		ids = { "rod" },
		lift = 14.5, -- above the stall's sign
		part = function()
			local stall = map:FindFirstChild("RodShop")
			return stall and stall:FindFirstChild("Counter")
		end,
	},
	{
		ids = { "reel", "income", "polish" },
		lift = 12,
		part = function()
			local stall = map:FindFirstChild("Upgrades")
			return stall and stall:FindFirstChild("Counter")
		end,
	},
	{
		ids = { "train" },
		lift = 5,
		part = function()
			local sign = map:FindFirstChild("PondUpgradeSign")
			return sign and sign:FindFirstChild("Board")
		end,
	},
	{
		ids = { "pens", "water", "plants" },
		lift = 7,
		part = function()
			local plots = Workspace:FindFirstChild("Plots")
			for _, plot in if plots then plots:GetChildren() else {} do
				if plot:GetAttribute("OwnerUserId") == player.UserId then
					return plot:FindFirstChild("ExpandStand", true)
				end
			end
			return nil
		end,
	},
}

for i, spec in BALLS do
	local ball = Instance.new("Part")
	ball.Name = "UpgradeBall"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * 2.2
	ball.Color = Color3.fromHex("#FFD23F")
	ball.Material = Enum.Material.Neon
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.CastShadow = false

	-- the part can stream in late or belong to a plot you do not have yet: look again every half second
	local over: BasePart? = nil
	task.spawn(function()
		while true do
			local d = State.data
			local can = false
			for _, id in if d then spec.ids else {} do
				local cost = AnimalStats.upgradeCost(id, d.upgrades[id] or 0)
				can = can or (cost ~= nil and d.coins >= cost)
			end
			local part = if can then spec.part() else nil
			over = if part and part:IsA("BasePart") then part else nil
			task.wait(0.5)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local part = over
		-- out of the way in the dive and the hatch
		if part == nil or Workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable then
			ball.Parent = nil
			return
		end
		local bounce = if Ui.calm() then 0 else math.abs(math.sin(os.clock() * 3 + i)) * 1.8
		ball.Position = part.Position + Vector3.new(0, spec.lift + bounce, 0)
		ball.Parent = Workspace
	end)
end

return {}
