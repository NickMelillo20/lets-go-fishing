--!strict
-- Daily and weekly quests, lifetime achievements, collection milestones, titles and the login streak.
-- Quest progress is each stat's growth since the period started (base), so no other service has to
-- report progress. Every claim is checked and marked in one step with no yield: no double claims.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local AnalyticsService = require(script.Parent.AnalyticsService)
local DataService = require(script.Parent.DataService)
local AquariumService = require(script.Parent.AquariumService)
local Net = require(script.Parent.Parent.Net)

-- New UTC day: snapshot stats as the quest baseline and clear claims. Returns true if it rolled.
local function rollover(data: any, now: number): boolean
	local today = Progress.day(now)
	if data.quests.day == today then
		return false
	end
	data.quests = { day = today, base = table.clone(data.stats), claimed = {} }
	return true
end

local function rolloverWeek(data: any, now: number): boolean
	local week = Progress.week(now)
	if data.weekly.week == week then
		return false
	end
	data.weekly = { week = week, base = table.clone(data.stats), claimed = {} }
	return true
end

local function cosmeticName(list: { any }, id: string): string
	for _, c in list do
		if c.id == id then
			return c.name or c.text
		end
	end
	return id
end

local function give(player: Player, data: any, reward: any, title: string)
	local parts = {}
	local coins = Progress.rewardCoins(data, reward)
	if coins > 0 then
		data.coins += coins
		data.stats.coinsEarned += coins
		AnalyticsService.source(player, "rewards", coins)
		table.insert(parts, `{NumberFormat.short(coins)} coins`)
	end
	local reach = Progress.rewardReach(data, reward)
	if reach > 0 then
		table.insert(parts, `+{NumberFormat.meters(reach)} Reach`)
		for _, egg in Progress.addReach(data, reach) do
			table.insert(parts, `{egg.name} unlocked`)
		end
	end
	if reward.boost then
		Progress.grant(data, reward.boost, os.time())
		table.insert(parts, Progress.describeGrants(reward.boost))
	end
	-- luck is not stored: AnimalStats.collectionLuck sums claimed milestones and achievements
	if reward.luck then
		table.insert(parts, `+{math.floor(reward.luck * 1000 + 0.5) / 10}% luck forever`)
	end
	if reward.title then
		data.titles[reward.title] = true
		table.insert(parts, `title "{cosmeticName(Cosmetics.titles, reward.title)}"`)
	end
	if reward.decoration then
		data.decorations[reward.decoration] = true
		table.insert(parts, `{cosmeticName(Cosmetics.decorations, reward.decoration)} for your aquarium`)
	end
	if reward.cosmetic then
		data.hooks[reward.cosmetic] = true
		table.insert(parts, cosmeticName(Cosmetics.hooks, reward.cosmetic))
	end
	DataService.markDirty(player)
	local big = reward.luck or reward.title or reward.decoration or reward.cosmetic
	Net.fire(
		player,
		"Notify",
		{ kind = if big then "milestone" else "good", text = `{title}: {table.concat(parts, " + ")}!` }
	)
end

local function onClaimQuest(player: Player, id: string)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	rollover(data, os.time())
	rolloverWeek(data, os.time())
	for _, q in Progress.dailyQuests(data.quests.day) do
		if q.id == id and Progress.questClaimable(data, q) then
			data.quests.claimed[id] = true
			AnalyticsService.count(player, "quest_claimed", { a_kind = "daily", b_id = id })
			give(player, data, q, "Quest complete")
		end
	end
	for _, q in Progress.weeklyQuests(data.weekly.week) do
		if q.id == id and Progress.questClaimable(data, q, data.weekly) then
			data.weekly.claimed[id] = true
			AnalyticsService.count(player, "quest_claimed", { a_kind = "weekly", b_id = id })
			give(player, data, q, "Weekly quest complete")
		end
	end
end

local function onClaimAchievement(player: Player, id: string)
	local data = DataService.get(player)
	local q = AnimalStats.achievement[id]
	if data == nil or q == nil or not Progress.achievementClaimable(data, q) then
		return
	end
	data.achievements[id] = true
	AnalyticsService.count(player, "quest_claimed", { a_kind = "achievement", b_id = id })
	give(player, data, q, "Achievement")
	if q.decoration then
		AquariumService.refresh(player)
	end
end

-- Claims every reached milestone (k = 0) or one (k).
local function onClaimMilestone(player: Player, k: number)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	for _, m in AnimalStats.claimableMilestones(data) do
		if k == 0 or m == k then
			data.milestones[tostring(m)] = true
			AnalyticsService.count(player, "milestone_claimed", { a_milestone = m })
			local reward = AnimalStats.milestoneReward(m)
			give(player, data, reward, `🏆 {AnimalStats.milestoneAt(m)} discoveries`)
			if reward.decoration then
				AquariumService.refresh(player)
			end
		end
	end
end

-- Title over your head (owned titles only) and lure skin.
local function applyTitle(player: Player, data: any)
	local id = data.equipped.title
	local t
	for _, c in Cosmetics.titles do
		if c.id == id and data.titles[id] then
			t = c
		end
	end
	player:SetAttribute("Title", if t then t.text else nil)
	player:SetAttribute("TitleColor", if t then t.color else nil)
end

local function onEquip(player: Player, kind: string, id: string)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	if kind == "title" and (id == "" or data.titles[id]) then
		data.equipped.title = if id == "" then nil else id
		applyTitle(player, data)
	elseif kind == "hook" and (id == "Default" or data.hooks[id]) then
		data.equipped.hook = id
	else
		return
	end
	AnalyticsService.count(player, "cosmetic_equipped", { a_kind = kind, b_id = if id == "" then "none" else id })
	DataService.markDirty(player)
end

local function onClaimDaily(player: Player)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	local now = os.time()
	local n = Progress.dailyNext(data, now)
	if n == nil then
		return
	end
	data.daily = { day = Progress.day(now), streak = n }
	AnalyticsService.count(player, "daily_claimed", { a_day = if n >= 7 then "7+" else n })
	give(player, data, Progress.dailyReward(n), `Day {n} reward`)
end

-- Playtime gift i: reached today and not claimed (playtimeClaimable also handles the day reset).
local function onClaimPlaytime(player: Player, i: number)
	local data = DataService.get(player)
	if data == nil or not table.find(Progress.playtimeClaimable(data, os.time()), i) then
		return
	end
	data.playtime.claimed[tostring(i)] = true
	AnalyticsService.count(player, "playtime_claimed", { a_gift = i })
	give(player, data, Economy.playtime[i], "🎁 Playtime gift")
end

local QuestService = {}

function QuestService.start()
	DataService.onLoaded(function(player, data)
		local a, b = rollover(data, os.time()), rolloverWeek(data, os.time())
		if a or b then
			DataService.markDirty(player)
		end
		applyTitle(player, data)
	end)
	Net.on("ClaimAchievement", 4, function(id)
		return type(id) == "string" and #id <= 64
	end, onClaimAchievement)
	Net.on("ClaimMilestone", 4, function(k)
		return type(k) == "number" and k == math.floor(k) and k >= 0 and k <= 10000
	end, onClaimMilestone)
	Net.on("Equip", 4, function(kind, id)
		return type(kind) == "string" and type(id) == "string" and #id <= 64
	end, onEquip)
	Net.on("ClaimQuest", 4, function(id)
		return type(id) == "string" and #id <= 64
	end, onClaimQuest)
	Net.on("ClaimPlaytime", 4, function(i)
		return type(i) == "number" and i == math.floor(i) and i >= 1 and i <= #Economy.playtime
	end, onClaimPlaytime)
	Net.on("ClaimDaily", 2, function()
		return true
	end, onClaimDaily)
	task.spawn(function()
		while true do
			task.wait(30)
			for _, player in Players:GetPlayers() do
				local data = DataService.get(player)
				if data then
					local a, b = rollover(data, os.time()), rolloverWeek(data, os.time())
					if a or b then
						DataService.markDirty(player)
					end
				end
			end
		end
	end)
end

return QuestService
