--!strict
-- The player's current goal, derived from saved stats (no separate tutorial state to drift).
-- target = name of the Workspace.Map child the guide arrow points at, or nil.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)

return function(d: any): (string, string?)
	local reach = AnimalStats.maxDepth(d)
	if d.stats.casts == 0 then
		return "Follow the YELLOW ARROWS to the dock and press E!", "Dock"
	elseif #d.pens < AnimalStats.penCap(d) then
		return `Fill your aquarium: {#d.pens}/{AnimalStats.penCap(d)}`, "Dock"
	end
	for _, egg in AnimalStats.eggs do
		if reach < egg.minDepth then
			return `AFK at the FISHING POND: Reach {NumberFormat.short(reach)}/{NumberFormat.short(egg.minDepth)}m for {egg.name}s`,
				"TrainingPond"
		end
	end
	return `Collect them all! Index {AnimalStats.count(d.index)}/{AnimalStats.indexTotal()}`, nil
end
