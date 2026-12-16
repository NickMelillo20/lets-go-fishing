--!strict
-- Shine is rolled on every hatch, separately from rarity and mutation. chance = 1 in `oneIn`
-- before the cast's timing multiplier (a PERFECT cast doubles it). Checked rarest first.
-- Shine does not change income. The first Shiny / Prismatic of each species goes in the index and
-- adds luckBonus to every cast forever (AnimalStats.collectionLuck).

export type Shine = { id: string, oneIn: number, luckBonus: number, color: string? }

local Shines: { Shine } = {
	{ id = "Prismatic", oneIn = 1000, luckBonus = 0.15, color = "#FF5CF0" },
	{ id = "Shiny", oneIn = 40, luckBonus = 0.03, color = "#FFE45C" },
	{ id = "None", oneIn = 1, luckBonus = 0 },
}

return Shines
