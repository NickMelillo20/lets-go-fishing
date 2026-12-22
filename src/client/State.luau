--!strict
-- Latest server snapshot of this player's data. Read-only mirror: the server owns the truth.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)

local changed = Instance.new("BindableEvent")

local State = {
	data = nil :: any,
	Changed = changed.Event, -- fires (data)
}

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local dataSync = remotes:WaitForChild("DataSync") :: RemoteEvent
dataSync.OnClientEvent:Connect(function(data)
	if data.partial then
		-- light sync (DataService.markLight): only these top-level keys changed; the rest of the last snapshot stays
		local last = State.data
		if last == nil then
			return -- no snapshot yet: the first full one carries these values
		end
		local merged = table.clone(last) -- a new table per sync, as with a full snapshot
		for key, value in data do
			merged[key] = value
		end
		merged.partial = nil
		data = merged
	end
	State.data = data
	changed:Fire(data)
end)

-- Pond Reach multiplier right now: the pond pop-up (PondBoost = boosted seconds left, set by the server)
-- times the 2x Reach boost from quests and gifts.
function State.pondMult(): number
	local left = Players.LocalPlayer:GetAttribute("PondBoost") or 0
	local boost = if State.data then Progress.boostMult(State.data, "reach", os.time()) else 1
	return boost * (if left > 0 then Economy.training.boost.mult else 1)
end

return State
