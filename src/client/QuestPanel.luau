--!strict
-- Quests panel: Daily | Weekly tabs with a reset timer, a 7-day login streak strip, and one card per
-- quest (icon, name, bar, prize chip or a pulsing CLAIM). Claimed cards sink to the bottom and fade.
-- "Catch a fish" (achievement first1) is pinned on top until claimed. Opened from the Quests tile in the left menu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local claimQuest = remotes:WaitForChild("ClaimQuest") :: RemoteEvent
local claimDaily = remotes:WaitForChild("ClaimDaily") :: RemoteEvent
local claimAchievement = remotes:WaitForChild("ClaimAchievement") :: RemoteEvent
local FIRST = AnimalStats.achievement.first1

-- art of the shop's single Super Lucky Cast (Config/Shop `superCast1`), reused for that prize here
local SUPER_CAST_IMAGE: string? = nil
for _, item in Shop.robux do
	if item.id == "superCast1" then
		SUPER_CAST_IMAGE = item.image
	end
end

local screen = Ui.screen("QuestPanel", 5)
local openContent: Frame? = nil
local lastSig = ""
-- ticking numbers (progress, income-scaled prizes) are written into the live cards by these; the list is
-- rebuilt only when a card changes state (done, claimed, new day), so a scroll is not cut off
local updaters: { (data: any) -> () } = {}
local tab = "daily"
local resetLabel: TextLabel? = nil
local wasOpenQuest: { [string]: boolean } = {} -- quests drawn unclaimed last render (to fade on claim)
local openGen = 0

-- quest stat -> Icons name
local STAT_ICON = {
	casts = "rods",
	hatches = "aquarium",
	rareHatches = "odds",
	epicHatches = "odds",
	legendaryHatches = "odds",
	mythicHatches = "odds",
	discoveries = "index",
	shinyFinds = "index",
	secretFinds = "index",
	regionsCompleted = "index",
	coinsEarned = "coin",
	bestIncome = "coin",
	trainSeconds = "reach",
	bestDepth = "reach",
	reach = "reach",
	aquariumUpgrades = "upgrade",
	capacityUpgrades = "upgrade",
}

local function duration(secs: number): string
	return if secs >= 3600 then `{secs // 3600}h` else `{secs // 60} min`
end

-- Prize as (icon name, short amount): coins, permanent luck, flat Reach, or a 2x boost with its length.
-- "superCast" is not an Icons name: prizeIcon draws the shop's Super Lucky Cast art for it.
local function prize(data: any, r: any): (string, string)
	local coins = Progress.rewardCoins(data, r)
	if coins > 0 then
		return "coin", NumberFormat.short(coins)
	end
	if r.luck then
		return "luck", `+{r.luck * 100}%`
	end
	local reach = Progress.rewardReach(data, r)
	if reach > 0 then
		-- the pill has room for ~8 letters: "+7,500m", "+250K m", "+100M m"
		return "reach", if reach < 1e4 then `+{NumberFormat.meters(reach)}` else `+{NumberFormat.short(reach)} m`
	end
	local b = r.boost or {}
	if b.superCast and b.luck then -- several prizes at once: the day 7 jackpot
		return "gift", "JACKPOT!"
	end
	if b.reach3 then
		return "reach", `3x {duration(b.reach3)}`
	end
	if b.reach then
		return "reach", `2x {duration(b.reach)}`
	end
	if b.superCast and not b.luck and not b.coins then
		return "superCast", `x{b.superCast}`
	end
	if b.luck then
		return "luck", `2x {duration(b.luck)}`
	end
	return "coin", `2x {duration(b.coins or 0)}`
end

local function resetText(): string
	local now = os.time()
	local left = if tab == "daily" then Progress.secondsToNextDay(now) else Progress.secondsToNextWeek(now)
	local days = left // 86400
	local when = if days > 0 then `{days}d {left % 86400 // 3600}h` else `{left // 3600}h {left % 3600 // 60}m`
	return `resets in {when}`
end

-- Slow green breathe on a claim target (its UIScale belongs to the press pop, so tween color only).
local function pulse(obj: GuiObject)
	if Ui.calm() then
		return
	end
	TweenService:Create(
		obj,
		TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ BackgroundColor3 = Color3.fromHex("#8DFF7A") }
	):Play()
end

local function dot(parent: GuiObject)
	Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, 4, 0, -2),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = Ui.colors.bad,
		ZIndex = 3,
		Parent = parent,
	}, { Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }), Ui.stroke(Ui.colors.ink, 2) })
end

local function periodFor(data: any, which: string): (any, { any }?)
	local now = os.time()
	if which == "daily" then
		return data.quests, Progress.dailyQuests(Progress.day(now))
	end
	return data.weekly, if data.weekly.week == Progress.week(now) then Progress.weeklyQuests(data.weekly.week) else nil
end

local function anyClaimable(data: any, which: string): boolean
	local period, quests = periodFor(data, which)
	for _, q in quests or {} do
		if not period.claimed[q.id] and Progress.questProgress(data, q, period) >= Progress.questTarget(q, data) then
			return true
		end
	end
	return false
end

-- Ui.icon, but a Super Lucky Cast prize shows the same picture as the shop item.
local function prizeIcon(kind: string, size: number): GuiObject
	if kind == "superCast" and SUPER_CAST_IMAGE then
		return Ui.make("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(size, size),
			Image = SUPER_CAST_IMAGE,
			ScaleType = Enum.ScaleType.Fit,
		})
	end
	return Ui.icon(if kind == "superCast" then "gift" else kind, size)
end

local function streakStrip(data: any, list: Instance, now: number)
	local nextDay = Progress.dailyNext(data, now)
	local streak = if nextDay then nextDay - 1 else data.daily.streak
	Ui.label(
		`DAILY REWARDS  •  {streak} day streak  •  {if nextDay then "claim today's!" else "next one tomorrow"}`,
		{
			Size = UDim2.new(1, -10, 0, 24),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.colors.orange,
			LayoutOrder = 1,
			Parent = list,
		}
	)
	local strip = Ui.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -10, 0, 104),
		LayoutOrder = 2,
		Parent = list,
	}, {
		Ui.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local shownDay = if nextDay then nextDay else streak
	local first = math.max(0, shownDay - 1) // 7 * 7 + 1 -- this week of rewards
	for d = first, first + 6 do
		local claimed = d <= streak
		local isNext = d == nextDay
		local jackpot = d == first + 6
		local box = Ui.make(if isNext then "TextButton" else "Frame", {
			BackgroundColor3 = if isNext
				then Ui.colors.good
				elseif jackpot then Ui.colors.purple
				else Ui.colors.panelLight,
			Size = UDim2.new(1 / 7, -6, 1, 0),
			LayoutOrder = d,
			Parent = strip,
		}, { Ui.corner(12), Ui.stroke(if isNext or jackpot then Ui.colors.accent else Ui.colors.ink, 3), Ui.shine() })
		if isNext then
			box.Text = ""
			box.AutoButtonColor = false
			box.Selectable = true
			Ui.pressable(box, function()
				claimDaily:FireServer()
				Sfx.play("quest_done")
			end)
			pulse(box)
		end
		Ui.label(if isNext then "CLAIM" else `Day {d}`, {
			Size = UDim2.new(1, -6, 0, 20),
			Position = UDim2.fromOffset(3, 4),
			TextColor3 = if isNext or jackpot then Ui.colors.text else Ui.colors.muted,
			ZIndex = 2,
			Parent = box,
		})
		local kind, amount = prize(data, Progress.dailyReward(d))
		local icon = prizeIcon(kind, 44)
		icon.Position = UDim2.new(0.5, 0, 0, 51)
		icon.Parent = box
		local amountLabel = Ui.label(amount, {
			Size = UDim2.new(1, -6, 0, 22),
			Position = UDim2.new(0, 3, 1, -27),
			TextColor3 = Ui.colors.money,
			ZIndex = 2,
			Parent = box,
		})
		table.insert(updaters, function(fresh)
			local _, text = prize(fresh, Progress.dailyReward(d))
			amountLabel.Text = text
		end)
		if claimed then
			box.BackgroundTransparency = 0.5
			Ui.label("✓", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.55),
				Size = UDim2.fromOffset(40, 40),
				TextColor3 = Ui.colors.good,
				ZIndex = 4,
				Parent = box,
			})
		end
	end
end

-- play-time quests count seconds: show them as minutes
local function amount(q: any, n: number): string
	return if q.stat == "playSeconds"
		then `{n // 60} min`
		elseif q.stat == "bestDepth" then NumberFormat.meters(n)
		else NumberFormat.short(n)
end

-- progress and target of a card: the pinned achievement, or a quest of the open tab
local function numbers(data: any, q: any): (number, number)
	if q == FIRST then
		return AnimalStats.achievementProgress(data, q), q.goal
	end
	return Progress.questProgress(data, q, (periodFor(data, tab))), Progress.questTarget(q, data)
end

local function questCard(data: any, list: Instance, q: any, period: any, order: number)
	local pinned = q == FIRST -- the first-catch achievement, pinned on top until claimed
	local progress, target = numbers(data, q)
	local claimed = not pinned and period.claimed[q.id] == true
	local done = progress >= target
	-- pinned first, then claimable, then in progress, claimed last
	local rank = if claimed then 2 elseif done then 0 else 1
	local card = Ui.make(if claimed then "CanvasGroup" else "Frame", {
		BackgroundColor3 = if pinned then Color3.fromHex("#FFB938") else Ui.colors.panelLight,
		Size = UDim2.new(1, -10, 0, 64),
		LayoutOrder = if pinned then -1 else 10 + rank * 100 + order,
		Parent = list,
	}, { Ui.corner(14), Ui.stroke(if done and not claimed then Ui.colors.good else Ui.colors.ink, 3) })
	local icon = Ui.icon(STAT_ICON[q.stat] or "quests", 40)
	icon.Position = UDim2.fromOffset(30, 32)
	icon.Parent = card
	Ui.label(q.text, {
		Position = UDim2.fromOffset(58, 6),
		Size = UDim2.new(1, -176, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	local bar = Ui.make("Frame", {
		Position = UDim2.fromOffset(58, 34),
		Size = UDim2.new(1, -176, 0, 22),
		BackgroundColor3 = Ui.colors.ink,
		Parent = card,
	}, { Ui.corner(11) })
	local fill = Ui.make("Frame", {
		BackgroundColor3 = if done then Ui.colors.good else Color3.fromHex("#3FC5FF"), -- bright toy sky blue
		Parent = bar,
	}, { Ui.corner(11), Ui.shine() })
	local count = Ui.label("", {
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Parent = bar,
	})
	local prizeLabel: TextLabel? = nil
	local function update(fresh: any)
		local p, t = numbers(fresh, q)
		fill.Size = UDim2.fromScale(math.clamp(p / math.max(t, 1), 0.04, 1), 1)
		count.Text = `{amount(q, math.min(p, t))}/{amount(q, t)}`
		local label = prizeLabel
		if label then
			local _, text = prize(fresh, q)
			label.Text = text
		end
	end
	update(data)
	table.insert(updaters, update)
	-- right column (106 px): prize chip, CLAIM, or a check
	if claimed then
		Ui.label("✓", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -40, 0.5, 0),
			Size = UDim2.fromOffset(40, 40),
			TextColor3 = Ui.colors.good,
			Parent = card,
		})
		local fade = card :: CanvasGroup
		if wasOpenQuest[q.id] and not Ui.calm() then
			TweenService:Create(fade, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { GroupTransparency = 0.45 }):Play()
		else
			fade.GroupTransparency = 0.45
		end
	elseif done then
		local b = Ui.button("CLAIM", Ui.colors.good, function()
			Sfx.play("quest_done")
			if pinned then
				claimAchievement:FireServer(q.id)
			else
				claimQuest:FireServer(q.id)
			end
		end, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(100, 48),
			Parent = card,
		})
		pulse(b)
	else
		local chip = Ui.make("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(100, 40),
			BackgroundColor3 = Ui.colors.panel,
			Parent = card,
		}, { Ui.corner(20), Ui.stroke(Ui.colors.ink, 2) })
		local kind, prizeText = prize(data, q)
		local chipIcon = prizeIcon(kind, 28)
		chipIcon.Position = UDim2.fromOffset(20, 20)
		chipIcon.Parent = chip
		prizeLabel = Ui.label(prizeText, {
			Position = UDim2.fromOffset(36, 6),
			Size = UDim2.new(1, -42, 1, -12),
			TextColor3 = Ui.colors.money,
			Parent = chip,
		})
	end
	wasOpenQuest[q.id] = not claimed
end

local function render(force: boolean?)
	local content = openContent
	local data = State.data
	if content == nil or data == nil then
		return
	end
	local now = os.time()
	local period, quests = periodFor(data, tab)
	local pinFirst = FIRST ~= nil and not data.achievements[FIRST.id]
	-- only what decides the cards, their order and their buttons; ticking numbers are updated in place
	local parts = {
		tab,
		tostring(Progress.dailyNext(data, now)),
		tostring(data.daily.streak),
		tostring(AnimalStats.playerRate(data) > 0), -- income-scaled coins change the prize icons
	}
	if pinFirst then
		table.insert(parts, tostring(Progress.achievementClaimable(data, FIRST)))
	end
	for _, which in { "daily", "weekly" } do
		local p, qs = periodFor(data, which)
		for _, q in qs or {} do
			local done = Progress.questProgress(data, q, p) >= Progress.questTarget(q, data)
			table.insert(parts, `{q.id}{done}{p.claimed[q.id]}`)
		end
	end
	local sig = table.concat(parts, "|")
	if not force and sig == lastSig then
		for _, update in updaters do
			update(data)
		end
		return
	end
	if not force and Ui.scrolling(content, render) then
		return
	end
	lastSig = sig
	table.clear(updaters)
	content:ClearAllChildren()

	-- tabs + reset timer
	for i, which in { "daily", "weekly" } do
		local on = which == tab
		local b = Ui.button(
			if which == "daily" then "Daily" else "Weekly",
			if on then Ui.colors.orange else Color3.fromHex("#4FA8FF"),
			function()
				if tab ~= which then
					tab = which
					content:SetAttribute("ListScrollY", nil) -- the other tab starts at its top
					render(true)
				end
			end,
			{ Size = UDim2.fromOffset(112, 44), Position = UDim2.fromOffset((i - 1) * 120, 0), Parent = content }
		)
		if anyClaimable(data, which) then
			dot(b)
		end
	end
	resetLabel = Ui.label(resetText(), {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -4, 0, 8),
		Size = UDim2.new(1, -252, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = Ui.colors.muted,
		Parent = content,
	})

	local list = Ui.list(content, 8)
	list.Name = "List"
	list.Position = UDim2.fromOffset(0, 50)
	list.Size = UDim2.new(1, 0, 1, -50)
	streakStrip(data, list, now)
	if pinFirst then
		questCard(data, list, FIRST, nil, 0)
	end
	if quests then
		for i, q in quests do
			questCard(data, list, q, period, i)
		end
	else
		Ui.label("New weekly quests are on the way!", {
			Size = UDim2.new(1, -10, 0, 30),
			TextColor3 = Ui.colors.muted,
			LayoutOrder = 10,
			Parent = list,
		})
	end
end

local QuestPanel = {}

function QuestPanel.open()
	local _, content = Ui.panel(screen, "QUESTS", function()
		openContent = nil
		resetLabel = nil
	end, Ui.colors.orange)
	openContent = content
	local data = State.data
	-- land on the tab with something to claim
	if data and not anyClaimable(data, tab) then
		tab = if anyClaimable(data, "weekly") then "weekly" else "daily"
	end
	render(true)
	openGen += 1
	local gen = openGen
	task.spawn(function()
		while gen == openGen and openContent == content do
			task.wait(20)
			local l = resetLabel
			if l and openContent == content then
				l.Text = resetText()
			end
		end
	end)
end

State.Changed:Connect(function()
	render(false)
end)

return QuestPanel
