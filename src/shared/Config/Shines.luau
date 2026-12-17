--!strict
-- Variant (Normal / Shiny / Prismatic), rolled on every catch independently of rarity. chance = 1 in
-- `oneIn`, times the cast's timing multiplier (a PERFECT cast doubles it). Checked rarest first.
-- incomeMult multiplies the animal's income. Each species x variant is its own index entry; every 5
-- entries is a collection milestone (Economy.milestones, +1% luck each).

export type Shine = { id: string, oneIn: number, incomeMult: number, color: string? }

local Shines: { Shine } = {
	{ id = "Prismatic", oneIn = 1000, incomeMult = 10, color = "#FF5CF0" },
	{ id = "Shiny", oneIn = 100, incomeMult = 3, color = "#FFE45C" },
	{ id = "None", oneIn = 1, incomeMult = 1 }, -- "Normal" in the UI
}

return Shines
