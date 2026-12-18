--!strict
-- Variant (Normal / Shiny / Prismatic), rolled on every catch independently of rarity. chance = 1 in
-- `oneIn`, times the cast's timing multiplier (a PERFECT cast doubles it). Checked rarest first.
-- incomeMult multiplies the animal's income. Each species x variant is its own index entry; every 5
-- entries is a collection milestone (Economy.milestones, +1% luck each).

-- The egg CLIMBS this ladder in the reveal: one bounce per tier, ranking up while the roll beats it
-- (showing each tier's "1/N"), then a crack. indexAs = which Index variant the tier counts as.
export type Shine = {
	id: string,
	name: string,
	oneIn: number,
	incomeMult: number,
	color: string?,
	indexAs: string,
}

local Shines: { Shine } = { -- rarest first
	{ id = "Cosmic", name = "Cosmic", oneIn = 25000, incomeMult = 100, color = "#7B5CFF", indexAs = "Prismatic" },
	{ id = "Celestial", name = "Celestial", oneIn = 5000, incomeMult = 25, color = "#5CE1FF", indexAs = "Prismatic" },
	{ id = "Prismatic", name = "Prismatic", oneIn = 1000, incomeMult = 10, color = "#FF5CF0", indexAs = "Prismatic" },
	{ id = "Radiant", name = "Radiant", oneIn = 256, incomeMult = 5, color = "#FF9F1C", indexAs = "Shiny" },
	{ id = "Shiny", name = "Shiny", oneIn = 64, incomeMult = 3, color = "#FFE45C", indexAs = "Shiny" },
	{ id = "Great", name = "Great", oneIn = 24, incomeMult = 2, color = "#4DA6FF", indexAs = "None" },
	{ id = "Good", name = "Good", oneIn = 6, incomeMult = 1.5, color = "#5BE37A", indexAs = "None" },
	{ id = "None", name = "Normal", oneIn = 1, incomeMult = 1, indexAs = "None" },
}

return Shines
