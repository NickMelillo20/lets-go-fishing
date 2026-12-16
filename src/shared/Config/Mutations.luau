--!strict
-- One mutation per animal, rolled independently of rarity. Weights are percentages.

export type Mutation = { id: string, weight: number, incomeMult: number, color: string? }

local Mutations: { Mutation } = {
	{ id = "None", weight = 92.7, incomeMult = 1 },
	{ id = "Golden", weight = 5, incomeMult = 2, color = "#FFD23F" },
	{ id = "Diamond", weight = 1.5, incomeMult = 3, color = "#9FF3FF" },
	{ id = "Neon", weight = 0.6, incomeMult = 5, color = "#39FF88" },
	{ id = "Rainbow", weight = 0.18, incomeMult = 10, color = "#FF5CF0" },
	{ id = "Glitched", weight = 0.02, incomeMult = 25, color = "#00FFEE" },
}

return Mutations
