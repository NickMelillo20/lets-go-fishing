--!strict
-- "NEW ROD UNLOCKED!" / "CAN BUY!" card: the first time each next step (rod, Fishing Hook / Pond Training / Aquarium
-- Ads level, tank slot) becomes affordable, a big bouncy card says so and points at the stall that sells it.
-- Never during a cast, dive or reveal or over an open panel: it waits. Steps that become affordable close together
-- merge into one card ("3 UPGRADES READY!"), at most one card every GAP s (the first minute has ~25 cheap buys).
-- The next rod is bigger news (user call 2026-12-21): its own banner at the top center, under the region bar, for
-- ROD_HOLD s, once per rod, not held back by GAP. Tapping it opens the Rod Shop; the other cards buy on tap.
-- Prices are the same AnimalStats.upgradeCost the panels and the server use; the client only shows them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local HoldFish = require(script.Parent.HoldFish)
local RodPanel = require(script.Parent.RodPanel)
local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)
local Toasts = require(script.Parent.Toasts)
local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyUpgrade") :: RemoteEvent
local Ui = require(script.Parent.Ui)

local GAP = 30 -- s between cards (user 2026-12-20: less invasive)
local HOLD = 2.5 -- s a card stays up
local ROD_HOLD = 10 -- s the rod banner stays up
local CARD_SCALE = 0.65 -- the card's own scale inside its holder (on top of Ui.fit)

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
		or Workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable -- dive, hatch
		or Ui.openScreen() ~= nil
		-- short screens: the dock buttons (CAST, SUPER, HATCH EGG) and the PLACE bar fill the center, and a card over
		-- them would take their taps. It waits in `pending` until the player leaves the dock / puts the fish down.
		or (Ui.small() and (player:GetAttribute("OnDock") == true or HoldFish.uid() ~= nil))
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
	local banner = first.id == "rod" -- always alone (see the loop below)
	local title = if many then `{#items} UPGRADES READY!` else first.title
	local names = {}
	local small = Ui.small()
	local shownNames = if small then 1 else 3 -- a phone card has ~125 px for a text line
	for i, it in items do
		if i > shownNames then
			table.insert(names, `+{#items - shownNames} more`)
			break
		end
		table.insert(names, it.name)
	end

	local calm = Ui.calm()
	-- a small card at the right edge, under the top-right chips, not in the middle of the screen; the rod banner
	-- at the top center, under the region bar, sliding down from the top edge
	-- the card clears the Hud's Super Lucky Cast card (bottom at 6 + 146 * scale). Short screens: right under it and
	-- left of the My Fish tile (84 * scale wide, right edge, mid height), which keeps it above the pond's LEAVE button
	local s = Ui.scaleFactor()
	local home = if banner
		then UDim2.new(0.5, 0, 0, 82)
		elseif small then UDim2.new(1, -20 - 84 * s, 0, 9 + 146 * s)
		else UDim2.new(1, -12, 0, math.max(140, 14 + 146 * s))
	local holder = Ui.make("Frame", {
		AnchorPoint = Vector2.new(if banner then 0.5 else 1, 0),
		Position = if banner and not calm then UDim2.new(0.5, 0, 0, -160) else home,
		Size = UDim2.fromOffset(460, 150),
		BackgroundTransparency = 1,
		Parent = screen,
	})
	Ui.fit(holder)
	if banner then
		Toasts.below(home.Y.Offset + holder.Size.Y.Offset * s * CARD_SCALE + 6) -- toasts never draw over it
	end
	local card = Ui.make("TextButton", { -- tap it to dismiss
		AnchorPoint = Vector2.new(if banner then 0.5 else 1, 0), -- its UIScale shrinks it toward this point
		Position = UDim2.fromScale(if banner then 0.5 else 1, 0),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Ui.colors.panel,
		AutoButtonColor = false,
		Text = "",
		Parent = holder,
	}, { Ui.corner(22), Ui.stroke(Ui.colors.accent, 4), Ui.shine(), Ui.make("UIScale", { Scale = CARD_SCALE }) })
	local inner = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = card })
	local pop = Ui.make("UIScale", { Scale = if calm or banner then 1 else 0.4, Parent = inner })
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
	-- Line 2: the name and its price. Line 3: "at the ROD SHOP ➜" with the arrow turned toward the stall on screen.
	-- Short screens (the card is ~58 px tall, a text line ~125 px wide): line 2 is the name alone and line 3 says
	-- what a tap does, with the price; the 20 px tap line under the icon would be ~8 px there, so it is left out.
	local tap = if banner then "TAP TO OPEN" else "TAP TO BUY"
	local price = NumberFormat.short(first.cost)
	local nameLine =
		Ui.label(if many then table.concat(names, ", ") elseif small then first.name else `{first.name}  {price}`, {
			Position = UDim2.fromOffset(130, 62),
			Size = UDim2.new(1, -140, 0, 36),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = inner,
		})
	local placeLine = Ui.label(if not small then `at the {first.place}` elseif many then tap else `{tap}  {price}`, {
		Position = UDim2.fromOffset(130, 100),
		Size = UDim2.new(1, if small then -140 else -200, 0, 38),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.colors.money,
		Parent = inner,
	})
	if not many then
		Ui.leadIcon(if small then placeLine else nameLine, "moneybag", true) -- after the price
	end
	local arrow = Ui.label("➜", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -40, 0, 118),
		Size = UDim2.fromOffset(52, 44),
		TextColor3 = Ui.colors.money,
		Parent = inner,
	})
	local point = if small then nil else stallPoint(first)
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
	if banner and not calm then
		TweenService:Create(holder, TweenInfo.new(0.25, Enum.EasingStyle.Quint), { Position = home }):Play()
	elseif not calm then
		TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end

	local done = false
	local function close()
		if done then
			return
		end
		done = true
		follow:Disconnect()
		if banner then
			Toasts.below(nil)
		end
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
	if not small then
		Ui.label(tap, {
			Position = UDim2.fromOffset(10, 124),
			Size = UDim2.fromOffset(120, 20),
			TextColor3 = Ui.colors.money,
			Parent = inner,
		})
	end
	card.Activated:Connect(function()
		if banner then
			task.spawn(close)
			RodPanel.open() -- the player buys there
			return
		end
		-- tap the card = buy it now (the server checks coins and order; the client only asks)
		for _, it in items do
			buyRemote:FireServer(it.id)
		end
		Sfx.play("pop", 1.25)
		task.spawn(close)
	end)
	task.spawn(function()
		-- the banner also leaves when a cast, dive or panel takes the screen
		local hold = if banner then ROD_HOLD else HOLD
		while not done and os.clock() - lastCard < hold and not (banner and blocked()) do
			task.wait(0.25)
		end
		close()
	end)
end

State.Changed:Connect(scan)
if State.data then
	scan(State.data)
end

task.spawn(function()
	while true do
		task.wait(0.5)
		local d = State.data
		local rod = pending.rod
		if d and rod and not showing and not blocked() then
			pending.rod = nil
			if stillAffordable(d, rod, d.upgrades.rod) and announced.rod == d.upgrades.rod then
				show({ rod })
			end
		elseif d and next(pending) and not showing and os.clock() - lastCard >= GAP and not blocked() then
			local items = {}
			for id, item in pending do
				-- drop steps bought or no longer affordable while waiting
				if stillAffordable(d, item, d.upgrades[id]) and announced[id] == d.upgrades[id] then
					table.insert(items, item)
				end
			end
			table.clear(pending)
			if #items > 0 then
				show(items)
			end
		end
	end
end)

return {}
