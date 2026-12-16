--!strict
-- Daily quests and the login streak. Quest progress is each stat's growth since the UTC day
-- started (quests.base), so no other service has to report progress.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local DataService = require(script.Parent.DataService)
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

local function give(player: Player, data: any, reward: any, title: string)
	local parts = {}
	if reward.coinSeconds or reward.minCoins then
		local coins = Progress.incomeCoins(data, reward.coinSeconds, reward.minCoins)
		data.coins += coins
		data.stats.coinsEarned += coins
		table.insert(parts, `{NumberFormat.short(coins)} coins`)
	end
	if reward.boost then
		Progress.grant(data, reward.boost, os.time())
		table.insert(parts, Progress.describeGrants(reward.boost))
	end
	DataService.markDirty(player)
	Net.fire(player, "Notify", { kind = "good", text = `{title}: {table.concat(parts, " + ")}!` })
end

local function onClaimQuest(player: Player, id: string)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	rollover(data, os.time())
	for _, q in Quests.daily do
		if q.id == id and Progress.questClaimable(data, q) then
			data.quests.claimed[id] = true
			give(player, data, q, "Quest complete")
		end
	end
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
	give(player, data, Progress.dailyReward(n), `Day {n} reward`)
end

local QuestService = {}

function QuestService.start()
	DataService.onLoaded(function(player, data)
		if rollover(data, os.time()) then
			DataService.markDirty(player)
		end
	end)
	Net.on("ClaimQuest", 4, function(id)
		return type(id) == "string"
	end, onClaimQuest)
	Net.on("ClaimDaily", 2, function()
		return true
	end, onClaimDaily)
	task.spawn(function()
		while true do
			task.wait(30)
			for _, player in Players:GetPlayers() do
				local data = DataService.get(player)
				if data and rollover(data, os.time()) then
					DataService.markDirty(player)
				end
			end
		end
	end)
end

return QuestService
