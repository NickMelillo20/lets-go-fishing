--!strict
-- Every player always holds their equipped rod (AnimalStats.rodIndex) in the right hand,
-- so others see it too. Rebuilt on spawn and when the equipped rod changes (bought or EquipRod).
-- The client's fishing (FishingFx) swings this same rod instead of making its own, and RodFx adds the effects.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local DataService = require(script.Parent.DataService)
local RodBuilder = require(ReplicatedStorage.Shared.Visual.RodBuilder)

local HeldRodService = {}

local function hand(character: Model): BasePart?
	return (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")) :: BasePart?
end

local function refresh(player: Player)
	local data = DataService.get(player)
	local character = player.Character
	local grip = character and hand(character)
	if data == nil or character == nil or grip == nil then
		return
	end
	local level = AnimalStats.rodIndex(data)
	local current = character:FindFirstChild("FishingRod")
	if current and current:GetAttribute("Level") == level then
		return
	end
	if current then
		current:Destroy()
	end
	RodBuilder.attach(RodBuilder.build(level, true), grip)
end

function HeldRodService.start()
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			character:WaitForChild("RightHand", 5)
			refresh(player)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	-- shortcut: polls four times a second instead of a rod-changed signal; fine for a few dozen players.
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(refresh, player)
				if not ok then
					warn("HeldRodService refresh failed:", err)
				end
			end
			task.wait(0.25) -- the equip flourish should follow the tap
		end
	end)
end

return HeldRodService
