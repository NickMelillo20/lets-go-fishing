--!strict
-- Top-center tracker: the unclaimed daily/weekly quest closest to done (claimable first), its bar and
-- prize. Glows and reads CLAIM when done; a tap claims it, otherwise opens the Quests panel. This is the
-- only way into Quests: an "all quests" tab hangs under it, and a red dot shows while anything (quest or
-- login day) can be claimed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local QuestPanel = require(script.Parent.QuestPanel)

local claimQuest = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ClaimQuest") :: RemoteEvent
local claimAchievement = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ClaimAchievement") :: RemoteEvent
local FIRST = AnimalStats.achievement.first1 -- pinned until claimed

-- play-time quests count seconds: show them as minutes
local function amount(q: any, n: number): string
	return if q.stat == "playSeconds" then `{n // 60}m` else NumberFormat.short(n)
end

-- Best quest to show: { q, period, progress, target } or nil when every active quest is claimed.
local function pick(data: any, now: number): any
	if FIRST and not data.achievements[FIRST.id] then
		local progress = math.min(AnimalStats.achievementProgress(data, FIRST), FIRST.goal)
		return { q = FIRST, achievement = true, progress = progress, target = FIRST.goal }
	end
	local best, bestKey = nil, -1
	local function consider(quests: { any }, period: any)
		for _, q in quests do
			if not period.claimed[q.id] then
				local target = Progress.questTarget(q, data)
				local progress = Progress.questProgress(data, q, period)
				local ratio = progress / math.max(target, 1)
				local key = if ratio >= 1 then 2 else ratio -- claimable beats any partial
				if key > bestKey then
					best, bestKey = { q = q, period = period, progress = progress, target = target }, key
				end
			end
		end
	end
	if data.quests.day == Progress.day(now) then
		consider(Progress.dailyQuests(data.quests.day), data.quests)
	end
	if data.weekly.week == Progress.week(now) then
		consider(Progress.weeklyQuests(data.weekly.week), data.weekly)
	end
	return best
end

return function(screen: ScreenGui): GuiObject
	local current: any = nil
	-- holder carries the screen-fit UIScale; the button inside gets its own from Ui.pressable
	local holder = Ui.make("Frame", {
		Name = "QuestTracker",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 60),
		Size = UDim2.fromOffset(340, 68),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = screen,
	})
	Ui.fit(holder)
	local openPanel = Ui.toggle("QuestPanel", QuestPanel.open)
	-- "all quests" tab under the card: always opens the panel, even while the card would claim
	local allTab = Ui.make("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, -4),
		Size = UDim2.fromOffset(150, 30),
		BackgroundColor3 = Ui.colors.orange,
		AutoButtonColor = true,
		Text = "",
		Selectable = true,
		Parent = holder,
	}, { Ui.corner(10), Ui.stroke(Ui.colors.ink, 3) })
	Ui.label("ALL QUESTS ▸", { Size = UDim2.new(1, -12, 1, -6), Position = UDim2.fromOffset(6, 3), Parent = allTab })
	Ui.pressable(allTab, openPanel)
	local root = Ui.make("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Ui.colors.panel,
		AutoButtonColor = true,
		Text = "",
		Selectable = true,
		ZIndex = 2,
		Parent = holder,
	}, { Ui.corner(18), Ui.shine() })
	local stroke = Ui.stroke(Ui.colors.ink, 3)
	stroke.Parent = root
	Ui.pressable(root, function()
		if current and current.progress >= current.target then
			if current.achievement then
				claimAchievement:FireServer(current.q.id)
			else
				claimQuest:FireServer(current.q.id)
			end
		else
			openPanel()
		end
	end)
	root.NextSelectionDown = allTab
	allTab.NextSelectionUp = root

	-- red dot: something to claim (any quest or the login day). Pops in, then sits still.
	local dot = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.fromOffset(26, 26),
		BackgroundColor3 = Ui.colors.bad,
		Visible = false,
		ZIndex = 5,
		Parent = holder,
	}, { Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }), Ui.stroke(Ui.colors.ink, 3) })
	Ui.label("!", { Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = dot })
	local dotScale = Ui.make("UIScale", { Parent = dot })
	local function setDot(on: boolean)
		if on and not dot.Visible then
			dotScale.Scale = 0.2
			TweenService:Create(dotScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			Sfx.play("tick", 1.4)
		end
		dot.Visible = on
	end

	local icon = Ui.icon("quests", 46)
	icon.Position = UDim2.fromOffset(34, 34)
	icon.Parent = root
	local nameLabel = Ui.label("", {
		Position = UDim2.fromOffset(62, 5),
		Size = UDim2.fromOffset(190, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = root,
	})
	local bar = Ui.make("Frame", {
		Position = UDim2.fromOffset(62, 36),
		Size = UDim2.fromOffset(190, 24),
		BackgroundColor3 = Ui.colors.ink,
		Parent = root,
	}, { Ui.corner(12) })
	local fill = Ui.make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Ui.colors.blue,
		Parent = bar,
	}, { Ui.corner(12), Ui.shine() })
	local countLabel = Ui.label("", { Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = bar })
	-- prize column: icon over amount, or a big CLAIM when done
	local prizeIcon = Ui.icon("coin", 30)
	prizeIcon.Name = "coin"
	prizeIcon.Position = UDim2.fromOffset(296, 20)
	prizeIcon.Parent = root
	local prizeLabel = Ui.label("", {
		Position = UDim2.fromOffset(258, 36),
		Size = UDim2.fromOffset(76, 26),
		TextColor3 = Ui.colors.money,
		Parent = root,
	})
	local claimLabel = Ui.label("CLAIM", {
		Position = UDim2.fromOffset(256, 10),
		Size = UDim2.fromOffset(80, 48),
		TextColor3 = Ui.colors.accent,
		Visible = false,
		Parent = root,
	})

	local glow: Tween? = nil
	local function setGlow(on: boolean)
		if glow then
			glow:Cancel()
			glow = nil
		end
		stroke.Color = if on then Ui.colors.accent else Ui.colors.ink
		stroke.Thickness = if on then 4 else 3
		if on and not Ui.calm() then
			stroke.Color = Ui.colors.ink
			glow = TweenService:Create(
				stroke,
				TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Color = Ui.colors.accent }
			);
			(glow :: Tween):Play()
		end
	end

	local function onData(data: any)
		local now = os.time()
		local shown = pick(data, now)
		holder.Visible = true
		setDot(Progress.anyClaimable(data, now))
		bar.Visible = shown ~= nil
		if shown == nil then
			-- every active quest claimed: stay up as the way into Quests (login streak lives there)
			current = nil
			setGlow(false)
			nameLabel.Text = "All quests done!"
			claimLabel.Visible = false
			prizeIcon.Visible = false
			prizeLabel.Visible = false
			return
		end
		local same = current and current.q.id == shown.q.id
		local wasDone = current and current.progress >= current.target
		current = shown
		local done = shown.progress >= shown.target
		nameLabel.Text = shown.q.text
		countLabel.Text = `{amount(shown.q, shown.progress)} / {amount(shown.q, shown.target)}`
		local goal = UDim2.fromScale(math.clamp(shown.progress / math.max(shown.target, 1), 0, 1), 1)
		if same and not Ui.calm() then
			TweenService:Create(fill, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { Size = goal }):Play()
		else
			fill.Size = goal
		end
		fill.BackgroundColor3 = if done then Ui.colors.good else Ui.colors.blue
		claimLabel.Visible = done
		prizeIcon.Visible = not done
		prizeLabel.Visible = not done
		local r = shown.q
		local coins = Progress.rewardCoins(data, r)
		if coins > 0 then
			prizeLabel.Text = NumberFormat.short(coins)
		else
			prizeLabel.Text = if r.luck then `+{r.luck * 100}%` else "2x"
		end
		local b = r.boost or {}
		local superOnly = b.superCast and not b.luck and not b.coins
		if superOnly then
			prizeLabel.Text = `🌟x{b.superCast}`
		end
		local kind = if superOnly then "gift" elseif coins > 0 or b.coins then "coin" else "luck"
		if prizeIcon.Name ~= kind then
			local nextIcon = Ui.icon(kind, 30)
			nextIcon.Name = kind
			nextIcon.Position = prizeIcon.Position
			nextIcon.Visible = prizeIcon.Visible
			nextIcon.Parent = root
			prizeIcon:Destroy()
			prizeIcon = nextIcon
		end
		if done ~= (wasDone == true) or not same then
			setGlow(done)
		end
	end
	State.Changed:Connect(onData)
	if State.data then
		onData(State.data)
	end
	return holder
end
