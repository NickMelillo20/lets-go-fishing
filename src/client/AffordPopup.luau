--!strict
-- "NEW ROD UNLOCKED!" / "CAN BUY!" card: the first time each next step (rod, Fishing Hook / Pond Training / Aquarium
-- Ads level, tank slot) becomes affordable, a big bouncy card says so and points at the stall that sells it.
-- Never during a cast, dive or reveal or over an open panel: it waits. Steps that become affordable close together
-- merge into one card ("3 UPGRADES READY!"), at most one card every GAP s (the first minute has ~25 cheap buys).
-- Prices are the same AnimalStats.upgradeCost the panels and the server use; the client only shows them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)
local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyUpgrade") :: RemoteEvent
local Ui = require(script.Parent.Ui)

local GAP = 30 -- s between cards (user 2026-12-20: less invasive)
local HOLD = 2.5 -- s a card stays up

type Item = { id: string, title: string, name: string, icon: string, place: string, stall: string?, cost: number }

-- what to watch: upgrade id, card wording, icon, where it is sold (map stall name; nil = your plot's Expand stand)
local WATCH = {
	{ id = "rod", icon = "rods", place = "ROD SHOP", stall = "RodShop" },
	{ id = "reel", name = "Fishing Hook", icon = "upgrade", place = "UPGRADES", stall = "Upgrades" },
	{ id = "train", name = "Pond Training", icon = "upgrade", place = "UPGRADES", stall = "Upgrades" },
	{ id = "income", name = "Aquarium Ads", icon = "upgrade", place = "UPGRADES", stall = "Upgrades" },
	{ id = "pens", name = "Tank Slot", icon = "aquarium", place = "EXPAND stand", stall = nil },
}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local screen = Ui.screen("AffordPopup", 6) -- over the HUD; never shown while a panel (5) is open
local announced: { [string]: number } = {} -- id -> level already announced
local pending: { [string]: Item } = {}
local lastCard = -math.huge
local showing = false

local function itemFor(w: any, level: number, cost: number): Item
	if w.id == "rod" then
		local rod = Economy.rods[level + 2]
		return {
			id = w.id,
			title = "NEW ROD UNLOCKED!",
			name = rod.name,
			icon = w.icon,
			place = w.place,
			stall = w.stall,
			cost = cost,
		}
	end
	return {
		id = w.id,
		title = "CAN BUY!",
		name = if w.id == "pens" then w.name else `{w.name} Lv {level + 1}`,
		icon = w.icon,
		place = w.place,
		stall = w.stall,
		cost = cost,
	}
end

-- the step is still the next one and still affordable (not bought or spent away while the card waited)
local function stillAffordable(d: any, item: Item, level: number): boolean
	local cost = AnimalStats.upgradeCost(item.id, level)
	return cost ~= nil and d.coins >= cost
end

local function scan(d: any)
	for _, w in WATCH do
		local level = d.upgrades[w.id]
		local cost = if level then AnimalStats.upgradeCost(w.id, level) else nil
		if cost and d.coins >= cost and announced[w.id] ~= level then
			announced[w.id] = level
			pending[w.id] = itemFor(w, level, cost)
		end
	end
end

local function blocked(): boolean
	return player:GetAttribute("Casting") == true
		or playerGui:FindFirstChild("Dive") ~= nil
		or playerGui:FindFirstChild("Reveal") ~= nil
		or Ui.openScreen() ~= nil
end

-- the stall's world point: a map stall, or the Expand stand on your own plot
local function stallPoint(item: Item): Vector3?
	if item.stall then
		local map = Workspace:FindFirstChild("Map")
		local model = map and map:FindFirstChild(item.stall)
		local part = model
			and (model:FindFirstChild("SignAnchor", true) or model:FindFirstChildWhichIsA("BasePart", true))
		return if part and part:IsA("BasePart") then part.Position else nil
	end
	local plots = Workspace:FindFirstChild("Plots")
	for _, plot in if plots then plots:GetChildren() else {} do
		if plot:GetAttribute("OwnerUserId") == player.UserId then
			local stand = plot:FindFirstChild("ExpandStand", true)
			return if stand and stand:IsA("BasePart") then stand.Position else nil
		end
	end
	return nil
end

local function show(items: { Item })
	showing = true
	lastCard = os.clock()
	local first = items[1]
	local many = #items > 1
	local rods = 0
	for _, it in items do
		rods += if it.id == "rod" then 1 else 0
	end
	local title = if not many
		then first.title
		elseif rods == #items then "NEW RODS UNLOCKED!"
		else `{#items} UPGRADES READY!`
	local names = {}
	for i, it in items do
		if i > 3 then
			table.insert(names, `+{#items - 3} more`)
			break
		end
		table.insert(names, it.name)
	end

	local calm = Ui.calm()
	-- a small card at the right edge, under the top-right chips, not in the middle of the screen
	local holder = Ui.make("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 140),
		Size = UDim2.fromOffset(460, 150),
		BackgroundTransparency = 1,
		Parent = screen,
	})
	Ui.fit(holder)
	local card = Ui.make("TextButton", { -- tap it to dismiss
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Ui.colors.panel,
		AutoButtonColor = false,
		Text = "",
		Parent = holder,
	}, { Ui.corner(22), Ui.stroke(Ui.colors.accent, 4), Ui.shine(), Ui.make("UIScale", { Scale = 0.65 }) })
	local inner = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = card })
	local pop = Ui.make("UIScale", { Scale = if calm then 1 else 0.4, Parent = inner })
	local art = Ui.icon(first.icon, 96)
	art.Position = UDim2.fromOffset(70, 75)
	art.Parent = inner
	Ui.label(title, {
		Position = UDim2.fromOffset(130, 10),
		Size = UDim2.new(1, -140, 0, 52),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.colors.accent,
		Parent = inner,
	})
	Ui.label(if many then table.concat(names, ", ") else `{first.name}  💰 {NumberFormat.short(first.cost)}`, {
		Position = UDim2.fromOffset(130, 62),
		Size = UDim2.new(1, -140, 0, 36),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = inner,
	})
	-- "at the ROD SHOP ➜" with the arrow turned toward the stall on screen
	Ui.label(`at the {first.place}`, {
		Position = UDim2.fromOffset(130, 100),
		Size = UDim2.new(1, -200, 0, 38),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.colors.money,
		Parent = inner,
	})
	local arrow = Ui.label("➜", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -40, 0, 118),
		Size = UDim2.fromOffset(52, 44),
		TextColor3 = Ui.colors.money,
		Parent = inner,
	})
	local point = stallPoint(first)
	arrow.Visible = point ~= nil
	local follow = RunService.RenderStepped:Connect(function()
		if point == nil then
			return
		end
		local cam = Workspace.CurrentCamera
		local view = cam.ViewportSize
		local p, onScreen = cam:WorldToViewportPoint(point)
		local dir = Vector2.new(p.X, p.Y) - view / 2
		if not onScreen and p.Z < 0 then
			dir = -dir -- behind the camera: flip so the arrow still points the way to turn
		end
		arrow.Rotation = math.deg(math.atan2(dir.Y, dir.X))
	end)

	Sfx.play("tick", 1.6) -- one soft tick, no pop
	if not calm then
		TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end

	local done = false
	local function close()
		if done then
			return
		end
		done = true
		follow:Disconnect()
		local t = TweenService:Create(
			pop,
			TweenInfo.new(if calm then 0.1 else 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Scale = 0 }
		)
		t:Play()
		t.Completed:Wait()
		holder:Destroy()
		showing = false
	end
	Ui.label("TAP TO BUY", {
		Position = UDim2.fromOffset(10, 124),
		Size = UDim2.fromOffset(120, 20),
		TextColor3 = Ui.colors.money,
		Parent = inner,
	})
	card.Activated:Connect(function()
		-- tap the card = buy it now (the server checks coins and order; the client only asks)
		for _, it in items do
			buyRemote:FireServer(it.id)
		end
		Sfx.play("pop", 1.25)
		task.spawn(close)
	end)
	task.delay(HOLD, close)
end

State.Changed:Connect(scan)
if State.data then
	scan(State.data)
end

task.spawn(function()
	while true do
		task.wait(0.5)
		local d = State.data
		if d and next(pending) and not showing and os.clock() - lastCard >= GAP and not blocked() then
			local items = {}
			for id, item in pending do
				-- drop steps bought or no longer affordable while waiting
				if stillAffordable(d, item, d.upgrades[id]) and announced[id] == d.upgrades[id] then
					table.insert(items, item)
				end
			end
			table.clear(pending)
			table.sort(items, function(a, b) -- rods first: they are the big news
				return (if a.id == "rod" then 0 else 1) < (if b.id == "rod" then 0 else 1)
			end)
			if #items > 0 then
				show(items)
			end
		end
	end
end)

return {}
