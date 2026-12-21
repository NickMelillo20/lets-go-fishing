--!strict
-- Which region your next cast opens: the last one you looked at, "" = the deepest. The server owns the rule and the
-- saved choice (SetSetting "region", FishZone); this only reads it and sends the intent. Regions are changed under
-- water by dragging (DiveScene) or from the Regions panel (EggPanel).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local State = require(script.Parent.State)

local setSetting = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SetSetting") :: RemoteEvent

local RegionPicker = {}

-- "🔒" when locked, else "found/total" plus ✓ (complete) or ★ (secret found).
function RegionPicker.badge(data: any, egg: any): string
	if AnimalStats.regionRange(data, egg.id) == nil then
		return "🔒"
	end
	local status = AnimalStats.regionStatus(data, egg.id)
	local mark = if status == "secret" then " ★" elseif status == "complete" then " ✓" else ""
	return `{AnimalStats.normalFound(data, egg)}/{AnimalStats.count(egg.species)}{mark}`
end

-- The local mirror updates at once so nothing waits on the round trip; the next DataSync replaces it.
function RegionPicker.set(id: string)
	setSetting:FireServer("region", id)
	if State.data then
		State.data.settings.region = id
	end
end

return RegionPicker
