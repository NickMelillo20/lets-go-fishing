--!strict
-- Leaderboards and visiting:
--   leaderstats "Coins/s" (current rate) and "Found" (discoveries), refreshed every 2 s;
--   VisitPlot(userId): teleport the caller to just outside that player's tank entrance.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local Board = require(ReplicatedStorage.Shared.Util.Board)
local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local AnalyticsService = require(script.Parent.AnalyticsService)
local DataService = require(script.Parent.DataService)
local WorldService = require(script.Parent.WorldService)
local Net = require(script.Parent.Parent.Net)

local function stat(player: Player, name: string): NumberValue?
	local ls = player:FindFirstChild("leaderstats")
	return ls and ls:FindFirstChild(name) :: NumberValue?
end

local function addLeaderstats(player: Player)
	if player:FindFirstChild("leaderstats") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	for _, name in { "Coins/s", "Found" } do
		local v = Instance.new("NumberValue")
		v.Name = name
		v.Parent = folder
	end
	folder.Parent = player
end

local function statsTick()
	for _, player in Players:GetPlayers() do
		local data = DataService.get(player)
		local rate, found = stat(player, "Coins/s"), stat(player, "Found")
		if data and rate and found then
			rate.Value = math.floor(AnimalStats.playerRate(data))
			found.Value = AnimalStats.discoveries(data)
		end
	end
end

local function onVisit(player: Player, userId: number)
	local target = Players:GetPlayerByUserId(userId)
	local plot = target and target ~= player and WorldService.plotOf(target)
	local entrance = plot and plot.model:FindFirstChild("Entrance") :: BasePart?
	local character = player.Character
	if entrance and character and character:FindFirstChild("HumanoidRootPart") then
		character:PivotTo(entrance.CFrame + Vector3.new(0, 2, 0)) -- outside the glass, facing the doorway
		AnalyticsService.count(player, "plot_visit")
	end
end

-- Two global top-10 boards (MOST ANIMALS removed, user 2026-12-21). Each value lives in its own
-- OrderedDataStore; the name and rarest catch's species in a plain DataStore. Clients only see the JSON in the ReplicatedStorage StringValues:
--   LeaderboardTop      TOP MONEY       gold   = stats.coinsEarned (lifetime coins)
--   LeaderboardLuckiest LUCKIEST ANIMAL odds   = stats.bestOdds ("1 in X"), oddsSpecies = its species id
-- Rows: Board.Row + rank, best first, only values > 0.
local TOP_N = 10
local REFRESH = 60 -- s: top-10 reads, and at most one write per store per player (only when the value changed)
local KEY = "Player_"
local MAX = 9e18 -- OrderedDataStore holds int64

type Spec = { field: string, store: string, value: string, sv: StringValue?, ds: OrderedDataStore? }
local boards: { Spec } = {
	{ field = "gold", store = "BalanceTest_TopGold_v2", value = "LeaderboardTop" },
	{ field = "odds", store = "BalanceTest_TopOdds_v2", value = "LeaderboardLuckiest" },
}
for _, b in boards do
	local sv = Instance.new("StringValue")
	sv.Name = b.value
	sv.Value = "[]"
	sv.Parent = ReplicatedStorage
	b.sv = sv
	local ok, ds = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, b.store)
	b.ds = if ok then ds else nil
end

local infoStore: DataStore?
do
	local ok, i = pcall(DataStoreService.GetDataStore, DataStoreService, "BalanceTest_TopGoldInfo_v2")
	infoStore = if ok then i else nil
end

local published: { [string]: any } = {} -- "<store>|<userId>" -> last value written
local infoCache: { [number]: any } = {}

-- Up to 3 tries with backoff; skips (false) when the server is out of request budget, so the next tick retries.
local function try(kind: Enum.DataStoreRequestType, fn: () -> any): (boolean, any)
	for attempt = 1, 3 do
		if DataStoreService:GetRequestBudgetForRequestType(kind) < 1 then
			return false, nil
		end
		local ok, v = pcall(fn)
		if ok then
			return true, v
		end
		if attempt < 3 then
			task.wait(attempt * 2)
		end
	end
	return false, nil
end

local function int(n: any): number
	return if type(n) == "number" and n == n then math.clamp(math.floor(n), 0, MAX) else 0
end

-- Board values of a loaded save.
local function snapshot(player: Player, data: any): Board.Row
	local row: Board.Row = {
		userId = player.UserId,
		name = player.DisplayName,
		gold = int(data.stats.coinsEarned),
		odds = int(data.stats.bestOdds),
		oddsSpecies = if data.stats.bestOddsSpecies ~= "" then data.stats.bestOddsSpecies else nil,
	}
	return row
end

local function publish(row: Board.Row)
	infoCache[row.userId] = row
	local key = KEY .. row.userId
	for _, b in boards do
		local v, ds, pk = (row :: any)[b.field] or 0, b.ds, `{b.store}|{row.userId}`
		if ds and v > 0 and published[pk] ~= v then
			local store = ds
			if try(Enum.DataStoreRequestType.SetIncrementSortedAsync, function()
				store:SetAsync(key, v)
			end) then
				published[pk] = v
			end
		end
	end
	local info = {
		name = row.name,
		oddsSpecies = row.oddsSpecies,
	}
	local sig = HttpService:JSONEncode(info)
	if infoStore and published["info|" .. row.userId] ~= sig then
		local store = infoStore
		if try(Enum.DataStoreRequestType.SetIncrementAsync, function()
			store:SetAsync(key, info)
		end) then
			published["info|" .. row.userId] = sig
		end
	end
end

local function info(userId: number): any?
	if infoCache[userId] == nil and infoStore then
		local store = infoStore
		local ok, v = try(Enum.DataStoreRequestType.GetAsync, function()
			return store:GetAsync(KEY .. userId)
		end)
		if ok and type(v) == "table" then
			infoCache[userId] = v
		end
	end
	return infoCache[userId]
end

local function refreshBoard(b: Spec, live: { [number]: Board.Row })
	local rows: { [number]: Board.Row } = table.clone(live)
	local ds = b.ds
	if ds then
		local ok, page = try(Enum.DataStoreRequestType.GetSortedAsync, function()
			return ds:GetSortedAsync(false, TOP_N):GetCurrentPage()
		end)
		if ok then
			for _, e in page do
				local userId = tonumber(string.sub(tostring(e.key), #KEY + 1))
				if userId and not live[userId] and type(e.value) == "number" then
					local i = info(userId) or {}
					local row: any = {
						userId = userId,
						name = if type(i.name) == "string" then i.name else "Player",
						gold = 0,
						oddsSpecies = i.oddsSpecies,
					}
					row[b.field] = e.value
					rows[userId] = row
				end
			end
		end
	end

	local list = {}
	for _, row in rows do
		if ((row :: any)[b.field] or 0) > 0 then
			table.insert(list, row)
		end
	end
	local ok, json = pcall(HttpService.JSONEncode, HttpService, Board.top(list, TOP_N, b.field))
	if ok and b.sv then
		b.sv.Value = json
	end
end

local function refresh()
	local live: { [number]: Board.Row } = {}
	for _, player in Players:GetPlayers() do
		local data = DataService.get(player)
		if data then
			local row = snapshot(player, data)
			live[player.UserId] = row
			publish(row)
		end
	end
	for _, b in boards do
		refreshBoard(b, live)
	end
end

local LeaderboardService = {}

function LeaderboardService.start()
	DataService.onRelease(function(player, data)
		task.spawn(function()
			publish(snapshot(player, data))
			-- gone for good on this server: drop their cache entries, or both tables grow with every visitor
			for _, b in boards do
				published[`{b.store}|{player.UserId}`] = nil
			end
			published["info|" .. player.UserId] = nil
			infoCache[player.UserId] = nil
			refresh()
		end)
	end)
	task.spawn(function()
		while true do
			task.wait(REFRESH)
			refresh()
		end
	end)
	task.delay(5, refresh) -- first board once saves have loaded

	Players.PlayerAdded:Connect(addLeaderstats)
	for _, player in Players:GetPlayers() do
		addLeaderstats(player)
	end

	Net.on("VisitPlot", 1, function(userId)
		return type(userId) == "number" and userId == math.floor(userId) and userId > 0 and userId < 2 ^ 53
	end, onVisit)

	task.spawn(function()
		while true do
			pcall(statsTick) -- an error must not stop the loop
			task.wait(2)
		end
	end)
end

return LeaderboardService
