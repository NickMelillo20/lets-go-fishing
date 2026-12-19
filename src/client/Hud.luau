--!strict
-- Always-on HUD. Bottom left: Reach over coins as big outlined numbers (coins interpolated between syncs,
-- "+" opens the Shop). Top: the goal text, a settings gear, the Lucky Waters chip and boost timers. Left: a
-- 5-tile menu (Shop, Quests, Index, Rewards, Inventory). Coins fly to the counter on every gain and from it
-- on every spend.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local Objective = require(script.Parent.Objective)
local ZooPanel = require(script.Parent.ZooPanel)
local IndexPanel = require(script.Parent.IndexPanel)
local ShopPanel = require(script.Parent.ShopPanel)
local RewardsPanel = require(script.Parent.RewardsPanel)
local QuestPanel = require(script.Parent.QuestPanel)
local SettingsPanel = require(script.Parent.SettingsPanel)
local PlaytimePanel = require(script.Parent.PlaytimePanel)
-- Upgrades, Rods and Aquarium open from their world stalls; odds from the Index.

local screen = Ui.screen("Hud", 1)

-- top right: gear, then the Lucky Waters chip and boost timers under it
local topRight = Ui.make("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 6),
	Size = UDim2.fromOffset(264, 84 + 40),
	BackgroundTransparency = 1,
	Parent = screen,
})
Ui.fit(topRight)
local gear = Ui.button("", Color3.fromHex("#7A8299"), Ui.toggle("SettingsPanel", SettingsPanel.open), {
	Name = "Settings",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 0),
	Size = UDim2.fromOffset(76, 76),
	Parent = topRight,
})
local gearIcon = Ui.icon("settings", 50)
gearIcon.Position = UDim2.fromScale(0.5, 0.5)
gearIcon.Parent = gear

-- bottom left: luck, Reach, coins, no boxes, just a big icon and outlined numbers
local ROW = 50 -- row height; taller on touch, where the small text sits under the number
local stats = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 14, 1, -10),
	Size = UDim2.fromOffset(440, 3 * ROW),
	BackgroundTransparency = 1,
	Parent = screen,
})
Ui.fit(stats)
-- one row: icon, big number, small rate right after it
local function statRow(
	icon: string,
	place: number,
	color: Color3,
	rateColor: Color3
): (Frame, GuiObject, TextLabel, TextLabel)
	local row = Ui.make("Frame", {
		Position = UDim2.fromScale(0, (place - 1) / 3),
		Size = UDim2.fromScale(1, 1 / 3),
		BackgroundTransparency = 1,
		Parent = stats,
	})
	local art = Ui.icon(icon, 46)
	art.Position = UDim2.new(0, 26, 0.5, 0)
	art.Parent = row
	local texts = Ui.make("Frame", {
		Position = UDim2.fromOffset(60, 0),
		Size = UDim2.new(1, -60, 1, 0),
		BackgroundTransparency = 1,
		Parent = row,
	}, {
		Ui.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 10),
		}),
	})
	local function text(size: number, textColor: Color3, order: number): TextLabel
		local l = Ui.label("0", {
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, size + 8),
			TextScaled = false,
			TextSize = size,
			TextColor3 = textColor,
			LayoutOrder = order,
			Parent = texts,
		});
		(l:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = if size > 30 then 4 else 3
		return l
	end
	return row, art, text(40, color, 1), text(26, rateColor, 2)
end
local _, _, luckStat, luckStatNote = statRow("luck", 1, Color3.fromHex("#7CF08A"), Ui.colors.text)
local reachRow, _, reachLabel, reachRateLabel = statRow("reach", 2, Color3.fromHex("#5CC8FF"), Ui.colors.accent)
local pill, coinIcon, coinsLabel, rateLabel = statRow("coin", 3, Ui.colors.money, Ui.colors.accent)
local pillScale = Ui.make("UIScale", { Parent = pill })
local reachScale = Ui.make("UIScale", { Parent = reachRow })
-- small "+" on the coin. Hidden on touch, where the thumbstick owns this corner (the Shop tile does the same).
local plus = Ui.button("+", Ui.colors.good, Ui.toggle("ShopPanel", ShopPanel.open), {
	Name = "ShopPlus",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, 46, 1, -8),
	Size = UDim2.fromOffset(28, 28),
	ZIndex = 3,
	Parent = pill,
})

-- Lucky Waters chip under the gear: glowing green countdown while the server event runs,
-- dim "in m:ss" otherwise. Times come from workspace attributes LuckyUntil / LuckyNext.
local luckyChip = Ui.make("Frame", {
	Position = UDim2.fromOffset(24, 84),
	Size = UDim2.fromOffset(240, 40),
	BackgroundColor3 = Ui.colors.panel,
	Visible = false,
	Parent = topRight,
}, { Ui.corner(20), Ui.shine() })
local luckyStroke = Ui.stroke(Ui.colors.ink, 3)
luckyStroke.Parent = luckyChip
local luckyScale = Ui.make("UIScale", { Parent = luckyChip })
local luckyLabel = Ui.label("", {
	Position = UDim2.fromOffset(10, 4),
	Size = UDim2.new(1, -20, 1, -8),
	Parent = luckyChip,
})
local luckyActive = false

-- top center: the current goal in big outlined text
local objectiveLabel = Ui.label("", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 10),
	Size = UDim2.new(0.46, 0, 0, 46),
	Parent = screen,
})
local objectiveStroke = objectiveLabel:FindFirstChildOfClass("UIStroke") :: UIStroke
objectiveStroke.Thickness = 3

-- under it while training at the pond: Reach so far out of what the next zone needs
local zoneBar = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	BackgroundColor3 = Ui.colors.ink,
	ClipsDescendants = true,
	Visible = false,
	Parent = screen,
}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 3) })
local zoneFill = Ui.make("Frame", {
	BackgroundColor3 = Ui.colors.blue,
	Size = UDim2.fromScale(0, 1),
	Parent = zoneBar,
}, { Ui.corner(12), Ui.shine() })
local zoneText = Ui.label("", {
	Position = UDim2.fromScale(0.03, 0.12),
	Size = UDim2.fromScale(0.94, 0.76),
	ZIndex = 2,
	Parent = zoneBar,
})
local function showZone(reach: number)
	for _, egg in AnimalStats.eggs do
		if reach < egg.minDepth then
			zoneFill.Size = UDim2.fromScale(math.max(0.04, reach / egg.minDepth), 1)
			zoneText.Text = `{NumberFormat.meters(reach)} / {NumberFormat.meters(egg.minDepth)}  •  {egg.name}`
			return
		end
	end
	zoneFill.Size = UDim2.fromScale(1, 1)
	zoneText.Text = "Every zone unlocked!"
end
local objectiveScale = Ui.make("UIScale", { Parent = objectiveLabel })

-- left: one column of 5 square tiles
local menu = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 14, 0.45, 0),
	Size = UDim2.fromOffset(84, 5 * 84 + 4 * 10),
	BackgroundTransparency = 1,
	Parent = screen,
}, {
	Ui.make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
})
Ui.fit(menu)

local shopTile = Ui.tile(
	"shop",
	"Shop",
	Ui.colors.accent,
	Ui.toggle("ShopPanel", ShopPanel.open),
	{ LayoutOrder = 1, Parent = menu }
)
local questTile = Ui.tile(
	"quests",
	"Quests",
	Ui.colors.orange,
	Ui.toggle("QuestPanel", QuestPanel.open),
	{ LayoutOrder = 2, Parent = menu }
)
Ui.tile(
	"index",
	"Index",
	Ui.colors.purple,
	Ui.toggle("IndexPanel", IndexPanel.open),
	{ LayoutOrder = 3, Parent = menu }
)
local rewardTile = Ui.tile(
	"rewards",
	"Rewards",
	Color3.fromHex("#FF6FB5"),
	Ui.toggle("RewardsPanel", RewardsPanel.open),
	{ LayoutOrder = 4, Parent = menu }
)
Ui.tile(
	"inventory",
	"Inventory",
	Ui.colors.blue,
	Ui.toggle("ZooPanel", ZooPanel.open),
	{ LayoutOrder = 5, Parent = menu }
)

-- Shop tile: slow gold/pink outline sweep (the one always-on accent)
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
RunService.RenderStepped:Connect(function()
	if not Ui.calm() then
		shopSpin.Rotation = (os.clock() * 60) % 360
	end
	-- gentle 2 s pulse on the Lucky chip while the event is live
	luckyScale.Scale = if luckyActive and not Ui.calm() then 1 + 0.04 * math.sin(os.clock() * math.pi) else 1
end)

-- red dot per tile, only while that menu has something to claim. Pops in, then sits still.
local function badge(tile: GuiObject): Frame
	local dot = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = Ui.colors.bad,
		Visible = false,
		ZIndex = 3,
		Parent = tile,
	}, { Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }), Ui.stroke(Ui.colors.ink, 3) })
	Ui.label("!", { Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = dot })
	local scale = Ui.make("UIScale", { Parent = dot })
	dot:GetPropertyChangedSignal("Visible"):Connect(function()
		if dot.Visible then
			scale.Scale = 0.2
			TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			Sfx.play("tick", 1.4)
		end
	end)
	return dot
end
local rewardBadge = badge(rewardTile) -- milestones, achievements
local questBadge = badge(questTile) -- daily/weekly quests, daily reward, pinned first catch
local FIRST = AnimalStats.achievement.first1

-- Playtime gift: a second column beside the Shop tile (same anchor and scale as the menu, so it follows it
-- on touch). Caption counts down to the next gift, or reads CLAIM! with a pulse and gold glow.
local giftColumn = Ui.make("Frame", {
	AnchorPoint = menu.AnchorPoint,
	Position = menu.Position,
	Size = UDim2.fromOffset(84 + 10 + 84, menu.Size.Y.Offset),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = screen,
})
Ui.fit(giftColumn)
local giftHolder = Ui.make("Frame", { -- holds the pulse UIScale (the tile's own belongs to pop())
	Position = UDim2.fromOffset(94, 0),
	Size = UDim2.fromOffset(84, 84),
	BackgroundTransparency = 1,
	Parent = giftColumn,
})
local giftPulse = Ui.make("UIScale", { Parent = giftHolder })
local giftTile = Ui.tile(
	"gift",
	"",
	Color3.fromHex("#FF6FB5"),
	Ui.toggle("PlaytimePanel", PlaytimePanel.open),
	{ Name = "PlaytimeGift", Parent = giftHolder }
)
local giftCaption = giftTile:FindFirstChildOfClass("TextLabel") :: TextLabel
local giftStroke = giftTile:FindFirstChildOfClass("UIStroke") :: UIStroke
local giftReady = false
RunService.RenderStepped:Connect(function()
	local wave = math.sin(os.clock() * math.pi * 2) -- 1 s period
	giftPulse.Scale = if giftReady and not Ui.calm() then 1 + 0.05 * wave else 1
	giftStroke.Color = if giftReady then Ui.colors.accent:Lerp(Color3.new(1, 1, 1), 0.5 + 0.5 * wave) else Ui.colors.ink
	giftStroke.Thickness = if giftReady then 4 else 3
end)

-- under the Lucky Waters chip (same parent, so it scales and moves with it): active boost timers
local boostList = Ui.make("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 84 + 40 + 8),
	Size = UDim2.fromOffset(240, 134),
	BackgroundTransparency = 1,
	Parent = topRight,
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
local reachBoostChip = boostChip(Ui.colors.blue)
local luckFrame, coinFrame = luckChip.Parent :: Frame, coinChip.Parent :: Frame
local reachBoostFrame = reachBoostChip.Parent :: Frame

-- Touch: the thumbstick owns the bottom-left, so the menu hugs the top-left and the goal text narrows
-- to fit between the menu and the counter. Mouse/gamepad: menu mid-left.
Ui.onInput(function(input)
	local touch = input == "Touch"
	menu.AnchorPoint = if touch then Vector2.new(0, 0) else Vector2.new(0, 0.5)
	menu.Position = if touch then UDim2.fromOffset(10, 8) else UDim2.new(0, 14, 0.45, 0)
	giftColumn.AnchorPoint, giftColumn.Position = menu.AnchorPoint, menu.Position
	plus.Visible = not touch
	-- phone: beside the menu tiles, rate under the number, so the row ends before the centered CAST button
	stats.Position = if touch then UDim2.new(0, 10 + 96 * Ui.scaleFactor(), 1, -10) else UDim2.new(0, 14, 1, -10)
	stats.Size = UDim2.fromOffset(440, 3 * (if touch then 64 else ROW))
	for number, small in { [luckStat] = luckStatNote, [reachLabel] = reachRateLabel, [coinsLabel] = rateLabel } do
		local row = (number.Parent :: Instance):FindFirstChildOfClass("UIListLayout") :: UIListLayout
		row.FillDirection = if touch then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal
		row.Padding = UDim.new(0, if touch then 0 else 10)
		number.TextSize, small.TextSize = if touch then 36 else 40, if touch then 22 else 26
		number.Size = UDim2.fromOffset(0, if touch then 38 else 48)
		small.Size = UDim2.fromOffset(0, if touch then 26 else 34)
	end
	objectiveLabel.Position = if touch then UDim2.new(0.45, 0, 0, 10) else UDim2.new(0.5, 0, 0, 10)
	objectiveLabel.Size = if touch then UDim2.new(0.36, 0, 0, 40) else UDim2.new(0.46, 0, 0, 46)
	zoneBar.Position = objectiveLabel.Position + UDim2.fromOffset(0, 54)
	zoneBar.Size = UDim2.new(if touch then 0.36 else 0.32, 0, 0, if touch then 26 else 36)
end)

local function clock(seconds: number): string
	local h, m, sec = seconds // 3600, seconds % 3600 // 60, seconds % 60
	return if h > 0 then string.format("%d:%02d:%02d", h, m, sec) else string.format("%d:%02d", m, sec)
end

local baseCoins, rate, syncedAt = 0, 0, os.clock()
local pending = 0 -- gained coins still in flight: the counter counts up as they land
local firstSync = true
local lastReach: number? = nil
local trainingUntil = 0
local reachRate = "0"

local function bump(to: number, time: number)
	pillScale.Scale = to
	TweenService:Create(pillScale, TweenInfo.new(time, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- an absolute point in this screen's space (all HUD/panel screens share the same safe insets);
-- nil = screen center
local function toLocal(abs: Vector2?): Vector2
	return if abs then abs - screen.AbsolutePosition else screen.AbsoluteSize / 2
end

-- n coins arc from a to b (0.45-0.6 s, 0.03 s stagger); onLand runs as each arrives.
local function flyCoins(a: Vector2, b: Vector2, n: number, onLand: () -> ())
	local size = 40 * Ui.scaleFactor()
	for i = 1, n do
		task.delay((i - 1) * 0.03, function()
			local coin = Ui.icon("coin", size)
			coin.ZIndex = 20
			coin.Parent = screen
			local from = a + Vector2.new(math.random(-30, 30), math.random(-30, 30))
			local control = (from + b) / 2 + Vector2.new(math.random(-60, 60), -120)
			local duration = 0.45 + math.random() * 0.15
			local t0 = os.clock()
			while true do
				local t = math.min((os.clock() - t0) / duration, 1)
				local e = t * t -- ease in: coins speed up into the target
				local p = from:Lerp(control, e):Lerp(control:Lerp(b, e), e)
				coin.Position = UDim2.fromOffset(p.X, p.Y)
				if t >= 1 then
					break
				end
				RunService.Heartbeat:Wait()
			end
			coin:Destroy()
			onLand()
		end)
	end
end

-- Coins jumped (reward, sale, claim) or dropped (purchase) between syncs: fly coins, punch the counter,
-- float the change. Reduced motion: no flight, just the float.
local function coinPop(delta: number)
	local source = Ui.pressedAt()
	local float = Ui.label(`{if delta > 0 then "+" else "-"}{NumberFormat.short(math.floor(math.abs(delta)))}`, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromOffset(78, 6),
		Size = UDim2.fromOffset(160, 34),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = if delta > 0 then Ui.colors.money else Ui.colors.bad,
		ZIndex = 5,
		Parent = pill,
	})
	TweenService:Create(float, TweenInfo.new(0.8, Enum.EasingStyle.Quad), {
		Position = float.Position - UDim2.fromOffset(0, 40),
		TextTransparency = 1,
	}):Play()
	task.delay(0.85, function()
		float:Destroy()
	end)
	if Ui.calm() then
		bump(1.1, 0.12)
		return
	end
	local n = math.clamp(math.floor(math.log10(math.abs(delta) + 1) * 2.5), 5, 12)
	local target = toLocal(coinIcon.AbsolutePosition + coinIcon.AbsoluteSize / 2)
	if delta > 0 then
		pending += delta
		local share = delta / n
		flyCoins(toLocal(source), target, n, function()
			pending = math.max(0, pending - share)
			bump(1.15, 0.12)
			Sfx.play("tick", 1.5 + math.random() * 0.3)
		end)
	else
		bump(0.88, 0.15)
		Sfx.play("pop", 1.3)
		if source then
			flyCoins(target, toLocal(source), n, function() end)
		end
	end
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
	rateLabel.Text = `+{NumberFormat.short(rate)}/s`
	Sfx.setVolumes(d.settings.music, d.settings.sfx)
	-- reach chip: growth since the last sync means the player is training at the pond
	if lastReach and d.reach > lastReach then
		trainingUntil = os.clock() + 2.5
		if not Ui.calm() then
			reachScale.Scale = 1.12
			TweenService:Create(reachScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end
	lastReach = d.reach
	local perSecond = AnimalStats.trainRate(d) * State.pondMult()
	reachRate = NumberFormat.short(perSecond)
	showZone(d.reach)
	reachLabel.Text = NumberFormat.meters(d.reach)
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
		local shown = baseCoins + rate * math.min(os.clock() - syncedAt, 1.5) - pending
		coinsLabel.Text = NumberFormat.short(math.max(0, math.floor(shown)))
		local d = State.data
		if d then
			local now = os.time()
			local luck, coins = Progress.boostLeft(d, "luck", now), Progress.boostLeft(d, "coins", now)
			luckChip.Text = `🍀 2x Luck {clock(luck)}`
			coinChip.Text = `💰 2x Coins {clock(coins)}`
			luckFrame.Visible = luck > 0
			coinFrame.Visible = coins > 0
			local reachId = if Progress.boostLeft(d, "reach3", now) > 0 then "reach3" else "reach"
			local reach = Progress.boostLeft(d, reachId, now)
			reachBoostChip.Text = `🎯 {Progress.boostName(reachId)} {clock(reach)}`
			reachBoostFrame.Visible = reach > 0
			rewardBadge.Visible = Progress.anyReward(d)
			questBadge.Visible = Progress.anyClaimable(d, now)
				or (
					FIRST ~= nil
					and not d.achievements[FIRST.id]
					and AnimalStats.achievementProgress(d, FIRST) >= FIRST.goal
				)
			local ready, nextIn, allDone = PlaytimePanel.status()
			giftReady = ready
			giftColumn.Visible = not allDone
			giftCaption.Text = if ready then "CLAIM!" elseif nextIn then clock(math.max(0, math.ceil(nextIn))) else ""
			giftCaption.TextColor3 = if ready then Ui.colors.accent else Ui.colors.text
			local training = os.clock() < trainingUntil
			zoneBar.Visible = training
			local event = if luckyActive then Economy.events.lucky.luck else 1
			local passLuck = Players.LocalPlayer:GetAttribute("PassLuck") or 1
			local total = AnimalStats.rod(d).luck * Progress.luckBonus(d, now, passLuck, event)
			luckStat.Text = `x{(string.format("%.2f", total):gsub("%.?0+$", ""))}`
			luckStatNote.Text = "luck"
			reachRateLabel.Text = if training then `+{reachRate}m/s` else "reach"
			reachRateLabel.TextColor3 = if training then Ui.colors.accent else Ui.colors.text
		end
		local serverNow = workspace:GetServerTimeNow()
		local untilT, nextT = workspace:GetAttribute("LuckyUntil") or 0, workspace:GetAttribute("LuckyNext") or 0
		luckyActive = untilT > serverNow
		luckyChip.Visible = luckyActive or nextT > serverNow
		luckyLabel.Text = if luckyActive
			then `🍀 x2 LUCK {clock(math.ceil(untilT - serverNow))}`
			else `🍀 Lucky Waters in {clock(math.max(0, math.ceil(nextT - serverNow)))}`
		luckyChip.BackgroundColor3 = if luckyActive then Ui.colors.good else Ui.colors.panel
		luckyChip.BackgroundTransparency = if luckyActive then 0 else 0.35
		luckyStroke.Color = if luckyActive then Color3.fromHex("#B8FFC8") else Ui.colors.ink
		luckyLabel.TextColor3 = if luckyActive then Ui.colors.text else Ui.colors.muted
		task.wait(0.1)
	end
end)

return {}
