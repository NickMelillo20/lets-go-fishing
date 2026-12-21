--!strict
-- Variant (Normal / Shiny / Prismatic), rolled on every catch independently of rarity. chance = 1 in
-- `oneIn`, times the cast's multiplier (a Super Lucky Cast triples it). Checked rarest first.
-- incomeMult multiplies the animal's income. Each species x variant is its own index entry; every 5
-- entries is a collection milestone (Economy.milestones, +1% luck each).

-- indexAs = which Index variant it counts as. The tags (Good, Great, Super, ...) are Config/Grades, a separate roll.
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
	{ id = "None", name = "Normal", oneIn = 1, incomeMult = 1, indexAs = "None" },
}

return Shines
