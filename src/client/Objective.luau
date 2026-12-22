--!strict
-- The player's current goal, derived from saved stats (no separate tutorial state to drift).
-- target = name of the Workspace.Map child the guide arrow points at, or nil.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Ui = require(script.Parent.Ui)

return function(d: any): (string, string?)
	local reach = AnimalStats.maxDepth(d)
	local rodCost = AnimalStats.upgradeCost("rod", d.upgrades.rod)
	if d.stats.casts == 0 then
		return `Follow the YELLOW ARROWS to the dock and {Ui.prompt("press E", "press X", "tap CAST")}!`, "Dock"
	elseif d.stats.hatches == 0 then
		return "Tap a fish to catch it!", "Dock"
	elseif #d.pens == 0 then
		return "Place your fish in your aquarium to earn coins!", nil
	elseif rodCost and d.coins >= rodCost and (d.upgrades.rod == 0 or AnimalStats.rodFit(d) < 1) then
		-- no guide arrow: the yellow ball (WorldHints) and the banner (AffordPopup) mark the stall
		return "Buy a better rod at the ROD SHOP!", nil
	elseif reach < 50 then -- the first Reach milestone (Quests "reach50")
		return `AFK at the FISHING POND: {NumberFormat.meters(reach)} / 50m of Reach`, "TrainingPond"
	elseif #d.pens < AnimalStats.penCap(d) then
		return `Fill your aquarium: {#d.pens}/{AnimalStats.penCap(d)}`, "Dock"
	end
	local cost = AnimalStats.upgradeCost("pens", d.upgrades.pens)
	if cost and d.coins >= cost then
		return "Aquarium full: upgrade capacity at the yellow stand!", nil
	end
	local deepest = AnimalStats.eggAt(reach)
	if AnimalStats.normalFound(d, deepest) == 0 then -- a region just opened: go and fish there
		return `New region: catch your first fish in {deepest.name}!`, "Dock"
	end
	for _, egg in AnimalStats.eggs do
		if reach < egg.minDepth then
			return `AFK at the FISHING POND: Reach {NumberFormat.meters(reach)} / {NumberFormat.meters(egg.minDepth)} for {egg.name}`,
				"TrainingPond"
		end
	end
	return `Collect them all! Index {AnimalStats.discoveries(d)}/{AnimalStats.indexTotal()}`, nil
end
