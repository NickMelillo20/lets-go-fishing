--!strict
-- The player's current goal, derived from saved stats (no separate tutorial state to drift).
-- target = name of the Workspace.Map child the guide arrow points at, or nil.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Ui = require(script.Parent.Ui)

return function(d: any): (string, string?)
	local reach = AnimalStats.maxDepth(d)
	if d.stats.casts == 0 then
		return `Follow the YELLOW ARROWS to the dock and {Ui.prompt("press E", "press X", "tap CAST")}!`, "Dock"
	elseif d.stats.hatches == 0 then
		return "Tap a fish to catch it!", "Dock"
	elseif #d.pens == 0 then
		return "Place your fish in your aquarium to earn coins!", nil
	elseif not d.achievements.first1 then
		return "Open QUESTS and claim your 100 coins!", nil
	elseif d.upgrades.rod == 0 and d.coins >= AnimalStats.upgradeCost("rod", 0) then
		return "Buy your first rod at the ROD SHOP!", nil -- the yellow ball (WorldHints) marks the stall
	elseif reach < 50 then -- the first Reach milestone (Quests "reach50")
		return `AFK at the FISHING POND: {NumberFormat.meters(reach)} / 50m of Reach`, "TrainingPond"
	elseif #d.pens < AnimalStats.penCap(d) then
		return `Fill your aquarium: {#d.pens}/{AnimalStats.penCap(d)}`, "Dock"
	elseif #AnimalStats.claimableMilestones(d) > 0 then
		return "🏆 Milestone reached! Claim it in Rewards", nil
	end
	local cost = AnimalStats.upgradeCost("pens", d.upgrades.pens)
	if cost and d.coins >= cost then
		return "Aquarium full: upgrade capacity at the yellow stand!", nil
	end
	for _, egg in AnimalStats.eggs do
		if reach < egg.minDepth then
			return `AFK at the FISHING POND: Reach {NumberFormat.meters(reach)} / {NumberFormat.meters(egg.minDepth)} for {egg.name}`,
				"TrainingPond"
		end
	end
	return `Collect them all! Index {AnimalStats.discoveries(d)}/{AnimalStats.indexTotal()}`, nil
end
