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
	end
end

-- Global top 10 by lifetime gold (data.stats.coinsEarned). Gold lives in an OrderedDataStore, the
-- name and best tank animal in a plain DataStore. Clients only see the JSON in ReplicatedStorage.LeaderboardTop.
local TOP_N = 10
local REFRESH = 60
local KEY = "Player_"
local topValue = Instance.new("StringValue")
topValue.Name = "LeaderboardTop"
topValue.Value = "[]"
topValue.Parent = ReplicatedStorage

local goldStore: OrderedDataStore?
local infoStore: DataStore?
do
	local ok, g = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, "TopGold_v1")
	local ok2, i = pcall(DataStoreService.GetDataStore, DataStoreService, "TopGoldInfo_v1")
	goldStore = if ok then g else nil
	infoStore = if ok2 then i else nil
end

local published: { [number]: string } = {} -- userId -> last written "gold|species|variant"
local infoCache: { [number]: any } = {}

-- Gold and best tank animal (highest income among tank animals) of a loaded save.
local function snapshot(player: Player, data: any): Board.Row
	local row: Board.Row = {
		userId = player.UserId,
		name = player.DisplayName,
		gold = math.clamp(math.floor(data.stats.coinsEarned), 0, 9e18),
	} -- OrderedDataStore holds int64
	for _, uid in data.pens do
		local a = data.animals[uid]
		if a then
			local inc = AnimalStats.income(a)
			if row.income == nil or inc > row.income then
				row.income, row.species = inc, a.species
				row.variant = AnimalStats.shine[a.shine or "None"].indexAs
			end
		end
	end
	if row.variant == "None" then
		row.variant = "Normal"
	end
	return row
end

local function publish(row: Board.Row)
	local sig = `{row.gold}|{row.species}|{row.variant}|{row.income}`
	if published[row.userId] == sig then
		return
	end
	published[row.userId] = sig
	infoCache[row.userId] = row
	local key = KEY .. row.userId
	if goldStore then
		local store = goldStore
		pcall(function()
			store:SetAsync(key, math.min(row.gold, 9e18))
		end)
	end
	if infoStore then
		local store = infoStore
		pcall(function()
			store:SetAsync(key, { name = row.name, species = row.species, variant = row.variant, income = row.income })
		end)
	end
end

local function info(userId: number): any?
	if infoCache[userId] == nil and infoStore then
		local store = infoStore
		local ok, v = pcall(function()
			return store:GetAsync(KEY .. userId)
		end)
		if ok and type(v) == "table" then
			infoCache[userId] = v
		end
	end
	return infoCache[userId]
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

	local rows: { [number]: Board.Row } = table.clone(live)
	if goldStore then
		local store = goldStore
		local ok, page = pcall(function()
			return store:GetSortedAsync(false, TOP_N):GetCurrentPage()
		end)
		if ok then
			for _, e in page do
				local userId = tonumber(string.sub(tostring(e.key), #KEY + 1))
				if userId and not live[userId] and type(e.value) == "number" then
					local i = info(userId) or {}
					rows[userId] = {
						userId = userId,
						name = if type(i.name) == "string" then i.name else "Player",
						gold = e.value,
						species = i.species,
						variant = i.variant,
						income = i.income,
					}
				end
			end
		end
	end

	local list = {}
	for _, row in rows do
		table.insert(list, row)
	end
	local ok, json = pcall(HttpService.JSONEncode, HttpService, Board.top(list, TOP_N))
	if ok then
		topValue.Value = json
	end
end

local LeaderboardService = {}

function LeaderboardService.start()
	DataService.onRelease(function(player, data)
		task.spawn(function()
			publish(snapshot(player, data))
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
			statsTick()
			task.wait(2)
		end
	end)
end

return LeaderboardService
