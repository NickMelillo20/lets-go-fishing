--!strict
-- Daily and weekly quests with progress bars and a 7-day login streak strip. Rewards are claimed here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local claimQuest = remotes:WaitForChild("ClaimQuest") :: RemoteEvent
local claimDaily = remotes:WaitForChild("ClaimDaily") :: RemoteEvent

local screen = Ui.screen("QuestPanel", 5)
local openContent: Frame? = nil
local lastSig = ""

local function rewardText(data: any, r: any): string
	local parts = {}
	local coins = Progress.rewardCoins(data, r)
	if coins > 0 then
		table.insert(parts, `💰 {NumberFormat.short(coins)}`)
	end
	if r.boost then
		table.insert(parts, Progress.describeGrants(r.boost))
	end
	if r.luck then
		table.insert(parts, `🍀 +{r.luck * 100}% luck forever`)
	end
	return table.concat(parts, " + ")
end

local function render(force: boolean?)
	local content = openContent
	local data = State.data
	if content == nil or data == nil then
		return
	end
	local now = os.time()
	-- today's / this week's picks from the rotating pools
	local daily, weekly = Progress.dailyQuests(Progress.day(now)), Progress.weeklyQuests(Progress.week(now))
	local parts = { tostring(Progress.dailyNext(data, now)), tostring(data.quests.day) }
	for _, q in daily do
		table.insert(parts, `{Progress.questProgress(data, q)}{data.quests.claimed[q.id]}`)
	end
	for _, q in weekly do
		table.insert(parts, `{Progress.questProgress(data, q, data.weekly)}{data.weekly.claimed[q.id]}`)
	end
	local sig = table.concat(parts, "|")
	if not force and sig == lastSig then
		return
	end
	lastSig = sig
	content:ClearAllChildren()
	local list = Ui.list(content, 10)
	-- back to Rewards (lazy require: RewardsPanel requires this module)
	Ui.button("<  Rewards", Color3.fromHex("#FF6FB5"), function()
		require(script.Parent.RewardsPanel :: any).open()
	end, { Size = UDim2.new(0.4, 0, 0, 48), LayoutOrder = 0, Parent = list })

	-- login streak: 7 day boxes, next claimable one glows
	local nextDay = Progress.dailyNext(data, now)
	local streak = if nextDay then nextDay - 1 else data.daily.streak
	Ui.label(`🔥 Daily streak: {streak} day{if streak == 1 then "" else "s"} (miss a day = back to Day 1!)`, {
		Size = UDim2.new(1, -10, 0, 32),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.colors.orange,
		LayoutOrder = 1,
		Parent = list,
	})
	local strip = Ui.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -10, 0, 96),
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
	local first = math.max(1, shownDay - 3)
	for d = first, first + 6 do
		local reward = Progress.dailyReward(d)
		local claimed = d <= streak
		local isNext = d == nextDay
		local box = Ui.make("Frame", {
			BackgroundColor3 = if isNext
				then Ui.colors.accent
				elseif claimed then Ui.colors.good
				else Ui.colors.panelLight,
			Size = UDim2.new(1 / 7, -6, 1, 0),
			LayoutOrder = d,
			Parent = strip,
		}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 3), Ui.shine() })
		Ui.label(`Day {d}`, { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 4), Parent = box })
		Ui.label(if claimed then "✅" elseif reward.boost then "🍀" else "💰", {
			Size = UDim2.new(1, 0, 0, 34),
			Position = UDim2.fromOffset(0, 28),
			Parent = box,
		})
		Ui.label(if reward.boost then "Boost" else "Coins", {
			Size = UDim2.new(1, -4, 0, 20),
			Position = UDim2.new(0, 2, 0, 66),
			Parent = box,
		})
	end
	if nextDay then
		Ui.button(
			`🎁 CLAIM DAY {nextDay}: {rewardText(data, Progress.dailyReward(nextDay))}`,
			Ui.colors.accent,
			function()
				claimDaily:FireServer()
			end,
			{ Size = UDim2.new(1, -10, 0, 52), LayoutOrder = 3, Parent = list }
		)
	end

	local order = 4
	local function section(title: string, quests: { any }, period: any, resetIn: number)
		order += 1
		local days = resetIn // 86400
		local when = if days > 0
			then `{days}d {resetIn % 86400 // 3600}h`
			else `{resetIn // 3600}h {resetIn % 3600 // 60}m`
		Ui.label(`{title} (new in {when})`, {
			Size = UDim2.new(1, -10, 0, 32),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.colors.accent,
			LayoutOrder = order,
			Parent = list,
		})
		for _, q in quests do
			order += 1
			local progress = Progress.questProgress(data, q, period)
			local claimed = period.claimed[q.id] == true
			local target = Progress.questTarget(q, data)
			local done = progress >= target
			local row = Ui.make("Frame", {
				BackgroundColor3 = Ui.colors.panelLight,
				Size = UDim2.new(1, -10, 0, 84),
				LayoutOrder = order,
				Parent = list,
			}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 3) })
			Ui.label(q.text, {
				Position = UDim2.fromOffset(12, 6),
				Size = UDim2.new(0.64, 0, 0, 28),
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = row,
			})
			local bar = Ui.make("Frame", {
				Position = UDim2.fromOffset(12, 40),
				Size = UDim2.new(0.64, 0, 0, 22),
				BackgroundColor3 = Ui.colors.ink,
				Parent = row,
			}, { Ui.corner(11) })
			Ui.make("Frame", {
				Size = UDim2.fromScale(math.max(0.04, progress / target), 1),
				BackgroundColor3 = if done then Ui.colors.good else Ui.colors.blue,
				Parent = bar,
			}, { Ui.corner(11), Ui.shine() })
			Ui.label(`{NumberFormat.short(progress)}/{NumberFormat.short(target)}`, {
				Size = UDim2.fromScale(1, 1),
				ZIndex = 2,
				Parent = bar,
			})
			Ui.label(rewardText(data, q), {
				Position = UDim2.fromOffset(12, 64),
				Size = UDim2.new(0.64, 0, 0, 18),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = Ui.colors.money,
				Parent = row,
			})
			Ui.button(
				if claimed then "DONE" elseif done then "CLAIM" else "...",
				if done and not claimed then Ui.colors.accent else Ui.colors.panel,
				function()
					if done and not claimed then
						claimQuest:FireServer(q.id)
					end
				end,
				{
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -12, 0.5, 0),
					Size = UDim2.new(0.3, 0, 0, 50),
					Parent = row,
				}
			)
		end
	end
	section(`📜 Daily quests ({#daily})`, daily, data.quests, Progress.secondsToNextDay(now))
	if data.weekly.week == Progress.week(now) then
		section(`📅 Weekly quests ({#weekly})`, weekly, data.weekly, Progress.secondsToNextWeek(now))
	end
end

local QuestPanel = {}

function QuestPanel.open()
	local _, content = Ui.panel(screen, "📜 QUESTS", function()
		openContent = nil
	end, Ui.colors.orange)
	openContent = content
	render(true)
end

State.Changed:Connect(function()
	render(false)
end)

return QuestPanel
