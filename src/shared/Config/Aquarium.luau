--!strict
-- Aquarium upgrades bought at the stand in front of your aquarium (alongside capacity), and the
-- permanent region-completion award. Pure data: AnimalStats reads it, WorldService/ZooService draw it.
-- water[level + 1] / plants[level + 1]: level = data.upgrades.water / .plants (0 = starting tier).
-- Prices: Economy.upgrades.water / .plants (Formulas.expCost). design-rabbit tunes the numbers.

export type Water = { name: string, color: string, coins: number } -- coins: +fraction of income
export type Plants = { name: string, luck: number, kinds: { string } } -- luck: +fraction of cast luck

return {
	water = {
		{ name = "Tap Water", color = "#9FD8FF", coins = 0 },
		{ name = "Lagoon Blue", color = "#4FC3F7", coins = 0.1 },
		{ name = "Tropical Teal", color = "#26C6B0", coins = 0.25 },
		{ name = "Coral Pink", color = "#FF8FB1", coins = 0.45 },
		{ name = "Deep Sapphire", color = "#2F5BFF", coins = 0.75 },
		{ name = "Twilight Violet", color = "#8A4FFF", coins = 1.1 },
		{ name = "Bioluminescent", color = "#3DFFB8", coins = 1.6 },
		{ name = "Golden Abyss", color = "#FFC93D", coins = 2.5 },
	},
	-- kinds: which plant models fill the tank at this tier (art-rabbit builds them)
	plants = {
		{ name = "Bare Sand", luck = 0, kinds = {} },
		{ name = "Seagrass", luck = 0.05, kinds = { "seagrass" } },
		{ name = "Kelp Patch", luck = 0.12, kinds = { "seagrass", "kelp" } },
		{ name = "Soft Coral", luck = 0.2, kinds = { "seagrass", "kelp", "coral" } },
		{ name = "Sea Anemones", luck = 0.3, kinds = { "kelp", "coral", "anemone" } },
		{ name = "Glow Coral Reef", luck = 0.45, kinds = { "coral", "anemone", "glowcoral" } },
		{ name = "Ancient Garden", luck = 0.65, kinds = { "kelp", "glowcoral", "crystal" } },
	},
	-- Discover every normal non-Secret animal of a region = +complete coins forever; its Secret too = +secret more.
	regionBonus = { complete = 0.02, secret = 0.03 },
}
