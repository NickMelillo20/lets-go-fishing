--!strict
-- Rewards: collection milestones (by unique discoveries), lifetime achievements, titles and hooks to
-- equip, and personal bests. Every claim goes to the server, which checks and marks it once.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local claimMilestone = remotes:WaitForChild("ClaimMilestone") :: RemoteEvent
local claimAchievement = remotes:WaitForChild("ClaimAchievement") :: RemoteEvent
local equip = remotes:WaitForChild("Equip") :: RemoteEvent

local screen = Ui.screen("RewardsPanel", 5)
local openContent: Frame? = nil
local lastSig = ""
-- numbers that tick (progress, income-scaled rewards, bests) are written into the live rows by these;
-- the list is rebuilt only when its rows or their claim state change, so a scroll is not cut off
local updaters: { (data: any) -> () } = {}

local function nameOf(list: { any }, id: string): string
	for _, c in list do
		if c.id == id then
			return c.name or c.text
		end
	end
	return id
end

local function rewardText(data: any, r: any): string
	local parts = {}
	local coins = Progress.rewardCoins(data, r)
	if coins > 0 then
		table.insert(parts, NumberFormat.short(coins)) -- first, so row() can put the money bag before it
	end
	if r.luck then
		table.insert(parts, `🍀 +{r.luck * 100}% luck`)
	end
	local reach = Progress.rewardReach(data, r)
	if reach > 0 then
		table.insert(parts, `🎯 +{NumberFormat.meters(reach)} Reach`)
	end
	if r.boost then
		table.insert(parts, Progress.describeGrants(r.boost))
	end
	if r.title then
		table.insert(parts, `🏷️ "{nameOf(Cosmetics.titles, r.title)}"`)
	end
	if r.decoration then
		table.insert(parts, `🪸 {nameOf(Cosmetics.decorations, r.decoration)}`)
	end
	if r.cosmetic then
		table.insert(parts, `🪝 {nameOf(Cosmetics.hooks, r.cosmetic)}`)
	end
	return table.concat(parts, " + ")
end

local function heading(list: Instance, text: string, order: number)
	Ui.label(text, {
		Size = UDim2.new(1, -10, 0, 32),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.colors.accent,
		LayoutOrder = order,
		Parent = list,
	})
end

-- One row: text, progress bar, reward line and a button. `get` gives the numbers that tick.
local function row(
	list: Instance,
	order: number,
	text: string,
	bag: boolean, -- the reward starts with coins: money bag icon before the line
	state: string,
	onClaim: () -> (),
	get: (data: any) -> (number, number, string) -- progress, goal, reward text
)
	local done = state == "claim"
	local frame = Ui.make("Frame", {
		BackgroundColor3 = if done then Color3.fromHex("#4A4220") else Ui.colors.panelLight,
		Size = UDim2.new(1, -10, 0, 84),
		LayoutOrder = order,
		Parent = list,
	}, { Ui.corner(12), Ui.stroke(if done then Ui.colors.accent else Ui.colors.ink, 3) })
	Ui.label(text, {
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(0.64, 0, 0, 28),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = frame,
	})
	local bar = Ui.make("Frame", {
		Position = UDim2.fromOffset(12, 40),
		Size = UDim2.new(0.64, 0, 0, 22),
		BackgroundColor3 = Ui.colors.ink,
		Parent = frame,
	}, { Ui.corner(11) })
	local fill = Ui.make("Frame", { Parent = bar }, { Ui.corner(11), Ui.shine() })
	local count = Ui.label("", {
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Parent = bar,
	})
	local rewardLine = Ui.label("", {
		Position = UDim2.fromOffset(12, 64),
		Size = UDim2.new(0.64, 0, 0, 18),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.colors.money,
		Parent = frame,
	})
	if bag then
		Ui.leadIcon(rewardLine, "moneybag")
	end
	local function update(data: any)
		local progress, goal, reward = get(data)
		fill.Size = UDim2.fromScale(math.clamp(progress / goal, 0.04, 1), 1)
		fill.BackgroundColor3 = if progress >= goal then Ui.colors.good else Ui.colors.blue
		count.Text = `{NumberFormat.short(math.min(progress, goal))}/{NumberFormat.short(goal)}`
		rewardLine.Text = reward
	end
	update(State.data)
	table.insert(updaters, update)
	Ui.button(
		if state == "done" then "✅" elseif done then "CLAIM!" else "...",
		if done then Ui.colors.accent else Ui.colors.panel,
		function()
			if done then
				onClaim()
			end
		end,
		{
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.new(0.3, 0, 0, 50),
			Parent = frame,
		}
	)
end

local function render(force: boolean?)
	local content = openContent
	local data = State.data
	if content == nil or data == nil then
		return
	end
	-- only what decides the rows, their order and their buttons; every ticking number is updated in place
	local parts = {
		tostring(AnimalStats.discoveries(data)),
		tostring(data.equipped.title),
		tostring(data.equipped.hook),
		tostring(AnimalStats.playerRate(data) > 0), -- income-scaled coins appear in the reward lines
	}
	for name, set in { m = data.milestones, a = data.achievements, t = data.titles, h = data.hooks } do
		for id in set do
			table.insert(parts, name .. tostring(id))
		end
	end
	for _, q in Quests.achievements do
		if Progress.achievementClaimable(data, q) then
			table.insert(parts, "c" .. q.id)
		end
	end
	table.sort(parts) -- dictionary order is not fixed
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
	local list = Ui.list(content, 10)
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	local luck = Ui.label("", {
		Size = UDim2.new(1, -10, 0, 28),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromHex("#7CFFB0"),
		LayoutOrder = nextOrder(),
		Parent = list,
	})
	local function luckText(d: any)
		luck.Text =
			`🍀 Luck: +{string.format("%.2f", (AnimalStats.collectionLuck(d) - 1) * 100)}% collection  •  +{string.format(
				"%g",
				(AnimalStats.plantLuck(d) - 1) * 100
			)}% plants`
	end
	luckText(data)
	table.insert(updaters, luckText)

	-- collection milestones: every claimable one, then the next two
	local found = AnimalStats.discoveries(data)
	local claimable = AnimalStats.claimableMilestones(data)
	heading(list, `🏆 Collection milestones ({found}/{AnimalStats.indexTotal()} found)`, nextOrder())
	if #claimable > 1 then
		Ui.button(`🎁 CLAIM ALL ({#claimable})`, Ui.colors.accent, function()
			claimMilestone:FireServer(0)
			Sfx.play("quest_done")
		end, { Size = UDim2.new(1, -10, 0, 52), LayoutOrder = nextOrder(), Parent = list })
	end
	local k, shownAhead = 1, 0
	while shownAhead < 2 and AnimalStats.milestoneAt(k) <= AnimalStats.indexTotal() do
		local at = AnimalStats.milestoneAt(k)
		local claimed = data.milestones[tostring(k)] == true
		if not claimed then
			if at > found then
				shownAhead += 1
			end
			local kk = k
			row(
				list,
				nextOrder(),
				`Discover {at} animals`,
				Progress.rewardCoins(data, AnimalStats.milestoneReward(k)) > 0,
				if at <= found then "claim" else "todo",
				function()
					claimMilestone:FireServer(kk)
					Sfx.play("quest_done")
				end,
				function(d)
					return AnimalStats.discoveries(d), at, rewardText(d, AnimalStats.milestoneReward(kk))
				end
			)
		end
		k += 1
	end

	-- achievements: claimable first, then in progress, then done
	heading(list, "🎖️ Achievements", nextOrder())
	local sorted = table.clone(Quests.achievements)
	local function rank(q: any): number
		if data.achievements[q.id] then
			return 3
		end
		return if Progress.achievementClaimable(data, q) then 1 else 2
	end
	table.sort(sorted, function(a, b)
		local ra, rb = rank(a), rank(b)
		if ra ~= rb then
			return ra < rb
		end
		return a.goal < b.goal
	end)
	for _, q in sorted do
		local state = if data.achievements[q.id]
			then "done"
			elseif Progress.achievementClaimable(data, q) then "claim"
			else "todo"
		row(list, nextOrder(), q.text, Progress.rewardCoins(data, q) > 0, state, function()
			claimAchievement:FireServer(q.id)
			Sfx.play("quest_done")
		end, function(d)
			return AnimalStats.achievementProgress(d, q), q.goal, rewardText(d, q)
		end)
	end

	-- titles and hooks
	heading(list, "🏷️ Titles (shown over your head)", nextOrder())
	local strip = Ui.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -10, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = nextOrder(),
		Parent = list,
	}, {
		Ui.make("UIGridLayout", { CellSize = UDim2.fromOffset(190, 48), CellPadding = UDim2.fromOffset(8, 8) }),
	})
	for _, t in Cosmetics.titles do
		local owned = data.titles[t.id] == true
		local on = data.equipped.title == t.id
		Ui.button(
			if owned then t.text else "🔒 " .. t.text,
			if on then Ui.colors.good else Ui.colors.panelLight,
			function()
				if owned then
					equip:FireServer("title", if on then "" else t.id)
				end
			end,
			{ TextColor3 = Color3.fromHex(t.color), Parent = strip }
		)
	end
	heading(list, "🪝 Hooks (your lure underwater)", nextOrder())
	local hooks = Ui.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -10, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = nextOrder(),
		Parent = list,
	}, {
		Ui.make("UIGridLayout", { CellSize = UDim2.fromOffset(190, 48), CellPadding = UDim2.fromOffset(8, 8) }),
	})
	for _, h in Cosmetics.hooks do
		local owned = h.id == "Default" or data.hooks[h.id] == true
		local on = (data.equipped.hook or "Default") == h.id
		Ui.button(
			if owned then h.name else "🔒 " .. h.name,
			if on then Ui.colors.good else Ui.colors.panelLight,
			function()
				if owned then
					equip:FireServer("hook", h.id)
				end
			end,
			{ TextColor3 = Color3.fromHex(h.color), Parent = hooks }
		)
	end

	-- personal bests
	heading(list, "📈 Personal bests", nextOrder())
	local function bests(d: any): { { any } }
		local s = d.stats
		return { -- { text, money bag icon before it }
			{ `🐟 Animals caught: {NumberFormat.short(s.hatches)}` },
			{ `✨ Shiny / Prismatic caught: {s.shinyFinds}` },
			{ `🌌 Secrets caught: {s.secretFinds}` },
			{ `Best income: {NumberFormat.short(s.bestIncome)}/s`, true },
			{ `🎯 Deepest cast: {NumberFormat.meters(s.bestDepth)}` },
			{ `Coins earned: {NumberFormat.short(s.coinsEarned)}`, true },
		}
	end
	for i, line in bests(data) do
		local label = Ui.label(line[1], {
			Size = UDim2.new(1, -10, 0, 28),
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = nextOrder(),
			Parent = list,
		})
		if line[2] then
			Ui.leadIcon(label, "moneybag")
		end
		table.insert(updaters, function(d)
			label.Text = bests(d)[i][1]
		end)
	end
end

local RewardsPanel = {}

function RewardsPanel.open()
	local _, content = Ui.panel(screen, "🏆 REWARDS", function()
		openContent = nil
	end, Color3.fromHex("#FF6FB5"))
	openContent = content
	render(true)
end

State.Changed:Connect(function()
	render(false)
end)

return RewardsPanel
