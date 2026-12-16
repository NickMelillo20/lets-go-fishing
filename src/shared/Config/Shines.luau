--!strict
-- Variant (Normal / Shiny / Prismatic), rolled on every catch independently of rarity. chance = 1 in
-- `oneIn`, times the cast's timing multiplier (a PERFECT cast doubles it). Checked rarest first.
-- incomeMult multiplies the animal's income. discoverLuck: permanent luck for the first catch of each
-- species in this variant (its own index entry; AnimalStats.collectionLuck).

export type Shine = { id: string, oneIn: number, incomeMult: number, discoverLuck: number, color: string? }

local Shines: { Shine } = {
	{ id = "Prismatic", oneIn = 1000, incomeMult = 10, discoverLuck = 0.02, color = "#FF5CF0" },
	{ id = "Shiny", oneIn = 100, incomeMult = 3, discoverLuck = 0.0075, color = "#FFE45C" },
	{ id = "None", oneIn = 1, incomeMult = 1, discoverLuck = 0.0025 }, -- "Normal" in the UI
}

return Shines
