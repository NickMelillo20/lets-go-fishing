--!strict
-- Leaderboards and visiting:
--   leaderstats "Coins/s" (current rate) and "Found" (discoveries), refreshed every 2 s;
--   a global board (OrderedDataStore: stats.bestIncome, stats.discoveries) written and read every
--   BOARD_PERIOD s, all pcall'd so Studio without API access just shows an empty board;
--   a lobby board model with a SurfaceGui listing the top 10 of each;
--   VisitPlot(userId): teleport the caller to just outside that player's tank entrance.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local DataService = require(script.Parent.DataService)
local WorldService = require(script.Parent.WorldService)
local Net = require(script.Parent.Parent.Net)

local BOARD_PERIOD = 90 -- s between global board writes/reads (ordered budget: 30 + 5/player per min)
local BOARD_POS = Vector3.new(-26, 0, 10)
local TOP = 10

local boards = {
	{ key = "bestIncome", title = "💰 Best Coins/s", store = nil :: OrderedDataStore?, labels = {} :: { TextLabel } },
	{ key = "discoveries", title = "📖 Discoveries", store = nil :: OrderedDataStore?, labels = {} :: { TextLabel } },
}
local written: { [Player]: { [string]: number } } = {} -- last value sent per board, skips no-op writes
local names: { [number]: string } = {}

local function stat(player: Player, name: string): IntValue?
	local ls = player:FindFirstChild("leaderstats")
	return ls and ls:FindFirstChild(name) :: IntValue?
end

local function addLeaderstats(player: Player)
	if player:FindFirstChild("leaderstats") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	for _, name in { "Coins/s", "Found" } do
		local v = Instance.new("IntValue")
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

local function nameOf(userId: number): string
	if names[userId] == nil then
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		names[userId] = if ok then name else `#{userId}`
	end
	return names[userId]
end

local function buildBoard()
	local board = Instance.new("Part")
	board.Name = "Leaderboard"
	board.Anchored = true
	board.Size = Vector3.new(16, 11, 1)
	board.Color = Color3.fromRGB(24, 44, 70)
	board.Material = Enum.Material.SmoothPlastic
	local center = BOARD_POS + Vector3.new(0, 7.5, 0)
	board.CFrame = CFrame.lookAt(center, Vector3.new(0, center.Y, 0)) -- front face toward the hub
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = board
	for col, b in boards do
		local frame = Instance.new("Frame")
		frame.BackgroundTransparency = 1
		frame.Position = UDim2.fromScale((col - 1) / 2, 0)
		frame.Size = UDim2.fromScale(0.5, 1)
		frame.Parent = gui
		local layout = Instance.new("UIListLayout")
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = frame
		for row = 0, TOP do
			local label = Instance.new("TextLabel")
			label.LayoutOrder = row
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(1, 1 / (TOP + 1))
			label.Font = Enum.Font.FredokaOne
			label.TextScaled = true
			label.TextColor3 = if row == 0 then Color3.fromRGB(255, 215, 90) else Color3.new(1, 1, 1)
			label.Text = if row == 0 then b.title else ""
			label.Parent = frame
			if row > 0 then
				b.labels[row] = label
			end
		end
	end
	board.Parent = workspace
end

local function boardTick()
	for _, b in boards do
		local store = b.store
		if store == nil then
			continue
		end
		for _, player in Players:GetPlayers() do
			local data = DataService.get(player)
			local last = written[player]
			if data == nil or last == nil then
				continue
			end
			local value = math.floor(data.stats[b.key] or 0)
			if value > 0 and value ~= last[b.key] then
				local ok, err = pcall(store.SetAsync, store, tostring(player.UserId), value)
				if ok then
					last[b.key] = value
				else
					warn(`[Leaderboard] write {b.key}: {err}`)
				end
			end
		end
		local ok, pages = pcall(store.GetSortedAsync, store, false, TOP)
		if not ok then
			warn(`[Leaderboard] read {b.key}: {pages}`)
			continue
		end
		local top = (pages :: DataStorePages):GetCurrentPage()
		for row, label in b.labels do
			local entry = top[row]
			local userId = entry and tonumber(entry.key)
			label.Text = if entry and userId then `{row}. {nameOf(userId)}  {NumberFormat.short(entry.value)}` else ""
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

local LeaderboardService = {}

function LeaderboardService.start()
	for _, b in boards do
		local ok, store = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, `Top_{b.key}_v1`)
		b.store = if ok then store else nil
	end
	buildBoard()

	Players.PlayerAdded:Connect(addLeaderstats)
	for _, player in Players:GetPlayers() do
		addLeaderstats(player)
	end
	DataService.onLoaded(function(player)
		written[player] = {}
	end)
	Players.PlayerRemoving:Connect(function(player)
		written[player] = nil
	end)

	Net.on("VisitPlot", 1, function(userId)
		return type(userId) == "number" and userId == math.floor(userId) and userId > 0 and userId < 2 ^ 53
	end, onVisit)

	task.spawn(function()
		while true do
			statsTick()
			task.wait(2)
		end
	end)
	task.spawn(function()
		while true do
			boardTick() -- first pass fills the board from the store right away
			task.wait(BOARD_PERIOD)
		end
	end)
end

return LeaderboardService
