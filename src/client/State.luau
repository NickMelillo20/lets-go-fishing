--!strict
-- Latest server snapshot of this player's data. Read-only mirror: the server owns the truth.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)

local changed = Instance.new("BindableEvent")

local State = {
	data = nil :: any,
	Changed = changed.Event, -- fires (data)
}

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local dataSync = remotes:WaitForChild("DataSync") :: RemoteEvent
dataSync.OnClientEvent:Connect(function(data)
	State.data = data
	changed:Fire(data)
end)

-- Pond Reach multiplier right now (PondBoost = boosted seconds left, set by the server).
function State.pondMult(): number
	local left = Players.LocalPlayer:GetAttribute("PondBoost") or 0
	return if left > 0 then Economy.training.boost.mult else 1
end

return State
