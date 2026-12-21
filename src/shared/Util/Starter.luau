--!strict
-- Starter boost: until a player has caught a Mythic or Secret fish, after their first dive a good share of the
-- swimmers are Mythic+. Once they have caught one, odds go back to normal (nothing is forced).
-- priorCatches = stats.hatches, priorMythics = stats.mythicHatches (Mythic and Secret both count).

local Starter = {}

Starter.MIN_ORDER = 6 -- Rarities order of Mythic; Secret (7) is above it
Starter.CHANCE = 0.35 -- share of swimmers forced to Mythic+ while the player has none yet

-- The Mythic+ floor (an order) for one swimmer, or nil for a normal roll. roll is a random number in [0, 1).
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
