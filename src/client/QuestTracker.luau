--!strict
-- Top-center tracker: the unclaimed daily/weekly quest closest to done (claimable first), its bar and
-- prize. Glows and reads CLAIM when done; a tap claims it, otherwise opens the Quests panel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local QuestPanel = require(script.Parent.QuestPanel)

local claimQuest = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ClaimQuest") :: RemoteEvent

-- Best quest to show: { q, period, progress, target } or nil when every active quest is claimed.
local function pick(data: any, now: number): any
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
	local root = Ui.make("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Ui.colors.panel,
		AutoButtonColor = true,
		Text = "",
		Selectable = true,
		Parent = holder,
	}, { Ui.corner(18), Ui.shine() })
	local stroke = Ui.stroke(Ui.colors.ink, 3)
	stroke.Parent = root
	Ui.pressable(root, function()
		if current and current.progress >= current.target then
			claimQuest:FireServer(current.q.id)
		else
			Ui.toggle("QuestPanel", QuestPanel.open)()
		end
	end)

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
		local shown = pick(data, os.time())
		holder.Visible = shown ~= nil
		if shown == nil then
			current = nil
			setGlow(false)
			return
		end
		local same = current and current.q.id == shown.q.id
		local wasDone = current and current.progress >= current.target
		current = shown
		local done = shown.progress >= shown.target
		nameLabel.Text = shown.q.text
		countLabel.Text = `{NumberFormat.short(shown.progress)} / {NumberFormat.short(shown.target)}`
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
		local kind = if coins > 0 or (r.boost and r.boost.coins) then "coin" else "luck"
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
