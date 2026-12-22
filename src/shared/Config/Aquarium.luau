--!strict
-- Aquarium upgrades bought at the stand in front of your aquarium (alongside capacity), and the
-- permanent region-completion award. Pure data: AnimalStats reads it, WorldService/AquariumService draw it.
-- water[level + 1] / plants[level + 1]: level = data.upgrades.water / .plants (0 = starting tier).
-- Prices: Economy.upgrades.water / .plants (Formulas.expCost). design-rabbit tunes the numbers.

export type Water = { name: string, color: string, coins: number } -- coins: +fraction of income
export type Plants = { name: string, luck: number, kinds: { string } } -- luck: +fraction of cast luck

return {
	water = {
		{ name = "Tap Water", color = "#6CC4EC", coins = 0 },
		{ name = "Lagoon Blue", color = "#1FA2FF", coins = 0.1 },
		{ name = "Tropical Teal", color = "#00D4B0", coins = 0.25 },
		{ name = "Coral Pink", color = "#FF4F96", coins = 0.5 },
		{ name = "Deep Sapphire", color = "#2338FF", coins = 0.75 },
		{ name = "Twilight Violet", color = "#9A2EFF", coins = 1 },
		{ name = "Bioluminescent", color = "#18FF8C", coins = 1.5 },
		{ name = "Golden Abyss", color = "#FFB000", coins = 2.5 },
	},
	-- kinds: which plant models fill the tank at this tier (art-rabbit builds them). Each tier adds one
	-- new kind at the END; AquariumService plants the last kind first and most often.
	plants = {
		{ name = "Bare Sand", luck = 0, reach = 0, kinds = {} },
		{ name = "Seagrass", luck = 0.25, reach = 0.05, kinds = { "seagrass" } },
		{ name = "Kelp Patch", luck = 0.5, reach = 0.1, kinds = { "seagrass", "kelp" } },
		{ name = "Soft Coral", luck = 1, reach = 0.15, kinds = { "seagrass", "kelp", "coral" } },
		{ name = "Sea Anemones", luck = 1.5, reach = 0.2, kinds = { "kelp", "coral", "anemone" } },
		{ name = "Glow Coral Reef", luck = 2, reach = 0.3, kinds = { "kelp", "coral", "anemone", "glowcoral" } },
		{
			name = "Ancient Garden",
			luck = 3,
			reach = 0.4,
			kinds = { "kelp", "coral", "anemone", "glowcoral", "crystal" },
		},
	},
	-- Discover every normal non-Secret animal of a region = +complete coins forever; its Secret too = +secret more.
	-- completeReach / secretReach: flat Reach (m) granted once when that happens, at least `gap` of the way to the next region.
	regionBonus = { complete = 0.02, secret = 0.03, completeReach = 500, secretReach = 1000, gap = 0.02 },
}
