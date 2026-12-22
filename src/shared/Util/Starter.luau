--!strict
-- Starter boost: until a player has caught an Epic or better, after their first dive a good share of the
-- swimmers are Epic+. Once they have caught one, odds go back to normal (nothing is forced).
-- priorCatches = stats.hatches, priorMythics = stats.epicHatches (Epic and above count).
-- Epic, not Mythic, since the 2026-12-21 rarity mix: Coral Cove has no Mythic (top tier Legendary), and its
-- Epic is the fish the old Mythic boost gave (Golden Manta Ray). rollHatch caps the floor at the region's top tier.

local Starter = {}

Starter.MIN_ORDER = 4 -- Rarities order of Epic
Starter.CHANCE = 0.35 -- share of swimmers forced to Epic+ while the player has none yet

-- The Epic+ floor (an order) for one swimmer, or nil for a normal roll. roll is a random number in [0, 1).
function Starter.forcedOrder(priorCatches: number, priorMythics: number, roll: number): number?
	if priorMythics > 0 or priorCatches < 1 then
		return nil
	end
	if roll < Starter.CHANCE then
		return Starter.MIN_ORDER
	end
	return nil
end

return Starter
