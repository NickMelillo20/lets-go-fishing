--!strict
-- Latest server snapshot of this player's data. Read-only mirror: the server owns the truth.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

return State
