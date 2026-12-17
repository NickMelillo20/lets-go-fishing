--!strict
-- Always-on HUD: coins (interpolated between syncs), income, eggs, objective, menu buttons.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local AquariumPanel = require(script.Parent.AquariumPanel)
local UpgradePanel = require(script.Parent.UpgradePanel)
local ZooPanel = require(script.Parent.ZooPanel)
local IndexPanel = require(script.Parent.IndexPanel)
local ShopPanel = require(script.Parent.ShopPanel)
local QuestPanel = require(script.Parent.QuestPanel)
local RewardsPanel = require(script.Parent.RewardsPanel)
local SettingsPanel = require(script.Parent.SettingsPanel)
local Sfx = require(script.Parent.Sfx)

local seenDiscoveries = -1 -- discoveries when the Index was last opened (badge = new since then)
local Objective = require(script.Parent.Objective)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local screen = Ui.screen("Hud", 1)

-- bottom-left: stacked stats, biggest (coins) at the bottom
local stats = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 16, 1, -14),
	Size = UDim2.fromOffset(300, 250),
	BackgroundTransparency = 1,
	Parent = screen,
}, {
	Ui.make("UIListLayout", {
		Padding = UDim.new(0, 2),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
	}),
})
local function stat(order: number, height: number, color: Color3): TextLabel
	return Ui.label("", {
		Size = UDim2.new(1, 0, 0, height),
		TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = order,
		Parent = stats,
	})
end
local luckLabel = stat(0, 26, Color3.fromHex("#7CFFB0"))
local eggLabel = stat(1, 30, Ui.colors.text)
local reachLabel = stat(2, 34, Color3.fromHex("#FF6B5B"))
local incomeLabel = stat(3, 30, Ui.colors.money)
local coinsLabel = stat(4, 52, Ui.colors.money)

-- top center: the current goal in big outlined text
local objectiveLabel = Ui.label("", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 10),
	Size = UDim2.new(0.6, 0, 0, 46),
	Parent = screen,
})
local objectiveStroke = objectiveLabel:FindFirstChildOfClass("UIStroke") :: UIStroke
objectiveStroke.Thickness = 3
local objectiveScale = Ui.make("UIScale", { Parent = objectiveLabel })

-- left: 2-column grid of square menu tiles (8), scaled down on small screens
local buttons = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 14, 0.4, 0),
	Size = UDim2.fromOffset(2 * 84 + 10, 4 * 84 + 3 * 10),
	BackgroundTransparency = 1,
	Parent = screen,
}, {
	Ui.make("UIGridLayout", {
		CellSize = UDim2.fromOffset(84, 84),
		CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
Ui.fit(buttons)
Ui.fit(stats)

-- Touch: the thumbstick owns the bottom-left and jump the bottom-right, so stats go top-right and the
-- menu hugs the top-left. Mouse/gamepad keep stats bottom-left and the menu mid-left.
local touchLayout: boolean? = nil
local function layout(input: string)
	local touch = input == "Touch"
	if touch == touchLayout then
		return
	end
	touchLayout = touch
	stats.AnchorPoint = if touch then Vector2.new(1, 0) else Vector2.new(0, 1)
	stats.Position = if touch then UDim2.new(1, -10, 0, 6) else UDim2.new(0, 16, 1, -14)
	local list = stats:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	list.VerticalAlignment = if touch then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Bottom
	list.HorizontalAlignment = if touch then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left
	for _, l in stats:GetChildren() do
		if l:IsA("TextLabel") then
			l.TextXAlignment = if touch then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
		end
	end
	buttons.AnchorPoint = if touch then Vector2.new(0, 0) else Vector2.new(0, 0.5)
	buttons.Position = if touch then UDim2.fromOffset(10, 8) else UDim2.new(0, 14, 0.4, 0)
	-- narrower goal text so it clears the menu (left) and stats (right) on phones
	objectiveLabel.Size = if touch then UDim2.new(0.4, 0, 0, 40) else UDim2.new(0.6, 0, 0, 46)
end

local shopTile = Ui.tile(
	"🛒",
	"Shop",
	Ui.colors.accent,
	Ui.toggle("ShopPanel", ShopPanel.open),
	{ LayoutOrder = 1, Parent = buttons }
)
local questTile = Ui.tile(
	"📜",
	"Quests",
	Ui.colors.orange,
	Ui.toggle("QuestPanel", QuestPanel.open),
	{ LayoutOrder = 2, Parent = buttons }
)
local indexTile = Ui.tile(
	"📖",
	"Index",
	Ui.colors.purple,
	Ui.toggle("IndexPanel", function()
		seenDiscoveries = State.data and AnimalStats.discoveries(State.data) or seenDiscoveries
		IndexPanel.open()
	end),
	{ LayoutOrder = 3, Parent = buttons }
)
local bagTile = Ui.tile(
	"🎒",
	"Inventory",
	Ui.colors.blue,
	Ui.toggle("ZooPanel", ZooPanel.open),
	{ LayoutOrder = 4, Parent = buttons }
)
local rewardTile = Ui.tile(
	"🏆",
	"Rewards",
	Color3.fromHex("#FF6FB5"),
	Ui.toggle("RewardsPanel", RewardsPanel.open),
	{ LayoutOrder = 5, Parent = buttons }
)
local upgradeTile = Ui.tile(
	"⭐",
	"Upgrade",
	Ui.colors.good,
	Ui.toggle("UpgradePanel", UpgradePanel.open),
	{ LayoutOrder = 6, Parent = buttons }
)
-- catch odds moved into the Aquarium panel (keeps the menu at 8 tiles)
Ui.tile(
	"🐠",
	"Aquarium",
	Color3.fromHex("#36C5C5"),
	Ui.toggle("AquariumPanel", AquariumPanel.open),
	{ LayoutOrder = 7, Parent = buttons }
)
Ui.tile(
	"⚙️",
	"Settings",
	Color3.fromHex("#7A8299"),
	Ui.toggle("SettingsPanel", SettingsPanel.open),
	{ LayoutOrder = 8, Parent = buttons }
)
local _ = bagTile

-- Shop tile: slow gold/pink outline sweep (the one always-on accent; everything else moves only when
-- something needs you)
local shopStroke = shopTile:FindFirstChildOfClass("UIStroke") :: UIStroke
shopStroke.Thickness = 4
shopStroke.Color = Color3.new(1, 1, 1)
local shopSpin = Ui.make("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#FFD23F")),
		ColorSequenceKeypoint.new(0.5, Color3.fromHex("#FF5CF0")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#FFD23F")),
	}),
	Parent = shopStroke,
})

-- red badges: "!" hops while there is something to claim; the Index badge shows how many new animals
local function badge(tile: Instance, color: Color3): (Frame, TextLabel)
	local b = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = color,
		Visible = false,
		ZIndex = 3,
		Parent = tile,
	}, { Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }), Ui.stroke(Ui.colors.ink, 3) })
	local text = Ui.label("!", { Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = b })
	Ui.make("UIScale", { Parent = b })
	return b, text
end
local questBadge = badge(questTile, Ui.colors.bad)
local rewardBadge = badge(rewardTile, Ui.colors.bad)
local upgradeBadge = badge(upgradeTile, Ui.colors.bad)
local indexBadge, indexCount = badge(indexTile, Ui.colors.bad)
local hoppers = { questBadge, rewardBadge }

-- a badge that just appeared pops in
for _, b in { questBadge, rewardBadge, upgradeBadge, indexBadge } do
	b:GetPropertyChangedSignal("Visible"):Connect(function()
		if b.Visible then
			local scale = b:FindFirstChildOfClass("UIScale") :: UIScale
			scale.Scale = 0.2
			TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			Sfx.play("tick", 1.4)
		end
	end)
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	shopSpin.Rotation = (t * 60) % 360
	local calm = State.data and State.data.settings.reducedMotion
	for i, b in hoppers do
		-- hop: a bouncing arc every 0.6 s with a squash on landing (only while visible)
		if b.Visible and not calm then
			local phase = (t * 1.7 + i * 0.3) % 1
			local hop = math.sin(phase * math.pi)
			b.Position = UDim2.new(1, -6, 0, 6 - hop * 16)
			b.Rotation = math.sin(t * 9) * 14
		elseif b.Visible then
			b.Position = UDim2.new(1, -6, 0, 6)
			b.Rotation = 0
		end
	end
end)

-- progress to the next collection milestone (unique discoveries)
local milestone = Ui.make("Frame", {
	Size = UDim2.fromOffset(2 * 84 + 10, 40),
	BackgroundColor3 = Ui.colors.panel,
	LayoutOrder = -1, -- top of the bottom-left stat stack
	Parent = stats,
}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 3) })
local milestoneFill = Ui.make("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = Ui.colors.accent,
	Parent = milestone,
}, { Ui.corner(12), Ui.shine() })
local milestoneLabel = Ui.label("", { Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = milestone })
local milestoneScale = Ui.make("UIScale", { Parent = milestone })
-- top right: active boost timers
local boostList = Ui.make("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 64),
	Size = UDim2.fromOffset(240, 90),
	BackgroundTransparency = 1,
	Parent = screen,
}, { Ui.make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Right }) })
local function boostChip(color: Color3): TextLabel
	local chip = Ui.make("Frame", {
		Size = UDim2.fromOffset(220, 38),
		BackgroundColor3 = color,
		Visible = false,
		Parent = boostList,
	}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 3), Ui.shine() })
	return Ui.label("", { Size = UDim2.fromScale(1, 1), Parent = chip })
end
local luckChip = boostChip(Ui.colors.good)
local coinChip = boostChip(Ui.colors.orange)
Ui.fit(boostList)
Ui.onInput(function(input)
	layout(input)
	-- touch: boost chips sit under the top-right stats
	boostList.Position = if input == "Touch"
		then UDim2.new(1, -10, 0, 6 + 230 * Ui.scaleFactor())
		else UDim2.new(1, -16, 0, 64)
end)
local luckFrame, coinFrame = luckChip.Parent :: Frame, coinChip.Parent :: Frame

local function clock(seconds: number): string
	local h, m, sec = seconds // 3600, seconds % 3600 // 60, seconds % 60
	return if h > 0 then string.format("%d:%02d:%02d", h, m, sec) else string.format("%d:%02d", m, sec)
end
local baseCoins, rate, syncedAt = 0, 0, os.clock()

local coinScale = Ui.make("UIScale", { Parent = coinsLabel })
local firstSync = true

-- Coins jumped (reward, sale) or dropped (purchase) between syncs: punch the counter and float the change.
local function coinPop(delta: number)
	coinScale.Scale = 1.35
	TweenService:Create(coinScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local float = Ui.label(`{if delta > 0 then "+" else "-"}{NumberFormat.short(math.abs(delta))}`, {
		AnchorPoint = Vector2.new(0, 1),
		Position = coinsLabel.Position + UDim2.fromOffset(60, -10),
		Size = UDim2.fromOffset(200, 40),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = if delta > 0 then Ui.colors.money else Ui.colors.bad,
		Parent = coinsLabel.Parent,
	})
	TweenService:Create(float, TweenInfo.new(1.1, Enum.EasingStyle.Quad), {
		Position = float.Position + UDim2.fromOffset(0, -70),
		TextTransparency = 1,
	}):Play()
	task.delay(1.15, function()
		float:Destroy()
	end)
end

local function onData(d: any)
	local predicted = baseCoins + rate * math.min(os.clock() - syncedAt, 1.5)
	local delta = d.coins - predicted
	if not firstSync and math.abs(delta) > math.max(1, rate * 3) then
		coinPop(delta)
	end
	firstSync = false
	baseCoins = d.coins
	rate = AnimalStats.playerRate(d) * Progress.boostMult(d, "coins", os.time())
	syncedAt = os.clock()
	incomeLabel.Text = `+{NumberFormat.short(rate)}/s`
	reachLabel.Text = `🎯 {NumberFormat.short(AnimalStats.maxDepth(d))}m reach`
	eggLabel.Text = `🐠 {#d.pens}/{AnimalStats.penCap(d)} in aquarium`
	luckLabel.Text =
		`🍀 +{string.format("%.2f", (AnimalStats.collectionLuck(d) - 1) * 100)}% collection +{string.format(
			"%g",
			(AnimalStats.plantLuck(d) - 1) * 100
		)}% plants`
	local found = AnimalStats.discoveries(d)
	local k = 1
	while AnimalStats.milestoneAt(k) <= found do
		k += 1
	end
	local nextAt = AnimalStats.milestoneAt(k)
	local prevAt = if k > 1 then AnimalStats.milestoneAt(k - 1) else 0
	local frac = math.clamp((found - prevAt) / (nextAt - prevAt), 0, 1)
	local text = `🏆 {found}/{nextAt} found`
	if text ~= milestoneLabel.Text then
		milestoneLabel.Text = text
		TweenService
			:Create(milestoneFill, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(frac, 1) })
			:Play()
		milestoneScale.Scale = 1.15
		TweenService:Create(milestoneScale, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	if seenDiscoveries < 0 then
		seenDiscoveries = found -- first sync: nothing is "new"
	end
	indexBadge.Visible = found > seenDiscoveries
	indexCount.Text = tostring(math.min(99, found - seenDiscoveries))
	rewardBadge.Visible = Progress.anyReward(d)
	Sfx.setVolumes(d.settings.music, d.settings.sfx)
	local cost = AnimalStats.upgradeCost("rod", d.upgrades.rod)
	upgradeBadge.Visible = cost ~= nil and d.coins >= cost
	local goal = Objective(d)
	if goal ~= objectiveLabel.Text then
		objectiveLabel.Text = goal
		objectiveScale.Scale = 1.25
		TweenService:Create(objectiveScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
end
State.Changed:Connect(onData)
if State.data then
	onData(State.data) -- first sync may have arrived before this module loaded
end

task.spawn(function()
	while true do
		-- smooth ticking between server syncs; capped so a missed sync never overshoots by much
		local shown = baseCoins + rate * math.min(os.clock() - syncedAt, 1.5)
		coinsLabel.Text = `💰 {NumberFormat.short(shown)}`
		local d = State.data
		if d then
			local now = os.time()
			local luck, coins = Progress.boostLeft(d, "luck", now), Progress.boostLeft(d, "coins", now)
			luckChip.Text = `🍀 2x Luck {clock(luck)}`
			coinChip.Text = `💰 2x Coins {clock(coins)}`
			luckFrame.Visible = luck > 0
			coinFrame.Visible = coins > 0
			questBadge.Visible = Progress.anyClaimable(d, now)
		end
		task.wait(0.1)
	end
end)

return {}
