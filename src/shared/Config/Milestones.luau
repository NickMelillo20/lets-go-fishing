--!strict
-- Collection milestones by unique discoveries (each species x variant counts once). Milestone k needs
-- Formulas.milestoneAt(k, this) discoveries: every 5 up to 20, then every 10. Rewards are claimed by
-- hand (Rewards panel); past the table they alternate coins (growing) and luck (Formulas.milestoneReward).
-- luck = permanent luck added to AnimalStats.collectionLuck. title / decoration / cosmetic: Config/Cosmetics ids.

return {
	every = 5,
	upTo = 20,
	thenEvery = 10,
	rewards = {
		{ coins = 500 }, -- 5
		{ luck = 0.02 }, -- 10
		{ coins = 1500 }, -- 15
		{ luck = 0.05, title = "Collector" }, -- 20
		{ coins = 5000 }, -- 30
		{ luck = 0.05 }, -- 40
		{ decoration = "TreasureChest" }, -- 50
		{ coins = 15000 }, -- 60
		{ luck = 0.05 }, -- 70
		{ cosmetic = "GoldenHook" }, -- 80
		{ coins = 30000 }, -- 90
		{ luck = 0.1, title = "OceanLegend" }, -- 100
	},
	extra = { coins = 60000, growth = 1.8, luck = 0.03 }, -- 110, 120, ...
}
