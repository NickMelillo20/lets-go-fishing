--!strict
-- Leaderboards and visiting:
--   leaderstats "Coins/s" (current rate) and "Found" (discoveries), refreshed every 2 s;
--   VisitPlot(userId): teleport the caller to just outside that player's tank entrance.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local DataService = require(script.Parent.DataService)
local WorldService = require(script.Parent.WorldService)
local Net = require(script.Parent.Parent.Net)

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
