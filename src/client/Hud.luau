--!strict
-- Always-on HUD: coins (interpolated between syncs), income, eggs, objective, menu buttons.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local EggPanel = require(script.Parent.EggPanel)
local UpgradePanel = require(script.Parent.UpgradePanel)
local ZooPanel = require(script.Parent.ZooPanel)
local IndexPanel = require(script.Parent.IndexPanel)
local ShopPanel = require(script.Parent.ShopPanel)
local QuestPanel = require(script.Parent.QuestPanel)
local Objective = require(script.Parent.Objective)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local screen = Ui.screen("Hud", 1)

-- bottom-left: stacked stats, biggest (coins) at the bottom
local stats = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 16, 1, -14),
	Size = UDim2.fromOffset(300, 200),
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

-- left: 2-column grid of square menu tiles
local buttons = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 14, 0.4, 0),
	Size = UDim2.fromOffset(2 * 84 + 10, 3 * 84 + 2 * 10),
	BackgroundTransparency = 1,
	Parent = screen,
}, {
	Ui.make("UIGridLayout", {
		CellSize = UDim2.fromOffset(84, 84),
		CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
local shopTile = Ui.tile("🛒", "Shop", Ui.colors.accent, ShopPanel.open, { LayoutOrder = 1, Parent = buttons })
local questTile = Ui.tile("📜", "Quests", Ui.colors.orange, QuestPanel.open, { LayoutOrder = 2, Parent = buttons })
local upgradeTile = Ui.tile("⭐", "Upgrade", Ui.colors.good, UpgradePanel.open, { LayoutOrder = 3, Parent = buttons })
local tiles = {
	shopTile,
	questTile,
	upgradeTile,
	Ui.tile("🐠", "Aquarium", Ui.colors.blue, ZooPanel.open, { LayoutOrder = 4, Parent = buttons }),
	Ui.tile("📖", "Index", Ui.colors.purple, IndexPanel.open, { LayoutOrder = 5, Parent = buttons }),
	Ui.tile("🥚", "Eggs", Color3.fromHex("#FF6FB5"), EggPanel.open, { LayoutOrder = 6, Parent = buttons }),
}
-- every tile's icon bobs in a wave so the menu feels alive
local icons = {}
for _, tile in tiles do
	local icon = tile:FindFirstChildWhichIsA("TextLabel")
	if icon then
		table.insert(icons, { label = icon, base = icon.Position })
	end
end

-- Shop tile: spinning gold/white outline and a gentle pulse so it draws the eye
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
local shopScale = Ui.make("UIScale", { Parent = shopTile })
Ui.label("NEW", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(1, -6, 0, 6),
	Size = UDim2.fromOffset(46, 22),
	Rotation = 14,
	TextColor3 = Color3.fromHex("#FF4545"),
	ZIndex = 3,
	Parent = shopTile,
})
-- red "!" badges that jump while there is something to do (claimable quest, affordable upgrade)
local function badge(tile: Instance, color: Color3): Frame
	local b = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = color,
		Visible = false,
		ZIndex = 3,
		Parent = tile,
	}, { Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }), Ui.stroke(Ui.colors.ink, 3) })
	Ui.label("!", { Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = b })
	Ui.make("UIScale", { Parent = b })
	return b
end
local questBadge = badge(questTile, Ui.colors.bad)
local upgradeBadge = badge(upgradeTile, Ui.colors.bad)
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	shopSpin.Rotation = (t * 120) % 360
	shopScale.Scale = 1 + 0.05 * math.max(0, math.sin(t * 3))
	for i, b in { questBadge, upgradeBadge } do
		-- hop: a bouncing arc every 0.6 s with a squash on landing
		local phase = (t * 1.7 + i * 0.3) % 1
		local hop = math.sin(phase * math.pi)
		b.Position = UDim2.new(1, -6, 0, 6 - hop * 16)
		b.Rotation = math.sin(t * 9) * 14
		local scale = b:FindFirstChildOfClass("UIScale") :: UIScale
		scale.Scale = if phase < 0.12 then 1.25 - phase * 2 else 1 + hop * 0.12
	end
	for i, icon in icons do
		icon.label.Position = icon.base + UDim2.fromOffset(0, math.sin(t * 2.4 + i * 0.7) * 3)
		icon.label.Rotation = math.sin(t * 1.8 + i) * 6
	end
end)

-- under the tiles: progress to the next fish milestone
local milestone = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0, 0),
	Position = UDim2.new(0, 14, 0.4, 3 * 84 / 2 + 10 + 14),
	Size = UDim2.fromOffset(2 * 84 + 10, 46),
	BackgroundColor3 = Ui.colors.panel,
	Parent = screen,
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
	eggLabel.Text = `🐠 {AnimalStats.count(d.animals)} fish`
	luckLabel.Text = `🍀 +{math.floor((AnimalStats.collectionLuck(d) - 1) * 100 + 0.5)}% luck forever`
	local nextAt = AnimalStats.milestoneAt(d.milestones + 1)
	local prevAt = if d.milestones > 0 then AnimalStats.milestoneAt(d.milestones) else 0
	local frac = math.clamp((d.stats.hatches - prevAt) / (nextAt - prevAt), 0, 1)
	local text = `🏆 {d.stats.hatches}/{nextAt} fish`
	if text ~= milestoneLabel.Text then
		milestoneLabel.Text = text
		TweenService
			:Create(milestoneFill, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(frac, 1) })
			:Play()
		milestoneScale.Scale = 1.15
		TweenService:Create(milestoneScale, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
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
