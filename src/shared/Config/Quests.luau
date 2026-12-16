--!strict
-- Quests: progress = growth of a data.stats field since the period started (UTC day / UTC week).
-- Achievements: lifetime; progress = the stat itself (or, kind "region", normal discoveries in a region;
-- kind "collection", all normal discoveries). Rewards: coins (seconds of current income, at least
-- minCoins), boost seconds, permanent luck, a title or a decoration (Config/Cosmetics).
-- Login streak: day n gets streak[min(n, #streak)]; missing a day resets to day 1.

local daily = {
	{ id = "cast", text = "Cast 25 times", stat = "casts", goal = 25, coinSeconds = 300, minCoins = 300 },
	{ id = "catch", text = "Catch 10 animals", stat = "hatches", goal = 10, coinSeconds = 300, minCoins = 300 },
	{ id = "discover", text = "Discover 3 new animals", stat = "discoveries", goal = 3, boost = { luck = 900 } },
	{
		id = "rare",
		text = "Catch a Rare or better animal",
		stat = "rareHatches",
		goal = 1,
		coinSeconds = 600,
		minCoins = 500,
	},
	{ id = "earn", text = "Earn 5,000 coins", stat = "coinsEarned", goal = 5000, boost = { coins = 900 } },
}

local weekly = {
	{ id = "wcatch", text = "Catch 150 animals", stat = "hatches", goal = 150, coinSeconds = 3600, minCoins = 5000 },
	{ id = "wdiscover", text = "Discover 15 new animals", stat = "discoveries", goal = 15, boost = { luck = 7200 } },
	{ id = "wshiny", text = "Discover a Shiny animal", stat = "shinyFinds", goal = 1, boost = { luck = 3600 } },
	{
		id = "wupgrade",
		text = "Upgrade your aquarium",
		stat = "capacityUpgrades",
		goal = 1,
		coinSeconds = 1800,
		minCoins = 2000,
	},
	{
		id = "wtrain",
		text = "Fish at the pond for 15 minutes",
		stat = "trainSeconds",
		goal = 900,
		boost = { coins = 3600 },
	},
}

local achievements = {
	{ id = "catch10", text = "Catch 10 animals", stat = "hatches", goal = 10, minCoins = 250 },
	{ id = "catch100", text = "Catch 100 animals", stat = "hatches", goal = 100, coinSeconds = 1800, minCoins = 2500 },
	{ id = "catch1000", text = "Catch 1,000 animals", stat = "hatches", goal = 1000, luck = 0.05 },
	{ id = "shiny1", text = "Catch a Shiny or Prismatic", stat = "shinyFinds", goal = 1, title = "ShinyHunter" },
	{ id = "shiny10", text = "Catch 10 Shiny or Prismatic", stat = "shinyFinds", goal = 10, luck = 0.05 },
	{
		id = "secret1",
		text = "Catch a Secret animal",
		stat = "secretFinds",
		goal = 1,
		title = "SecretKeeper",
		luck = 0.05,
	},
	{ id = "income100", text = "Reach 100 coins/s income", stat = "bestIncome", goal = 100, coinSeconds = 600 },
	{ id = "income10k", text = "Reach 10K coins/s income", stat = "bestIncome", goal = 10000, coinSeconds = 600 },
	{ id = "income1m", text = "Reach 1M coins/s income", stat = "bestIncome", goal = 1000000, title = "Tycoon" },
	{ id = "slots5", text = "Upgrade your aquarium 5 times", stat = "capacityUpgrades", goal = 5, coinSeconds = 900 },
	{
		id = "all",
		text = "Discover every animal (Normal)",
		kind = "collection",
		goal = 64,
		title = "Completionist",
		luck = 0.1,
	},
}
-- one "complete the region" achievement per region: coins + luck + that region's decoration
for _, r in
	{
		{ "CoralCove", "Coral Cove", "CoralArch" },
		{ "KelpwoodForest", "Kelpwood Forest", "KelpTower" },
		{ "SapphireReef", "Sapphire Reef", "SapphireCrystal" },
		{ "SunkenShipwreck", "Sunken Shipwreck", "ShipAnchor" },
		{ "TwilightWaters", "Twilight Waters", "TwilightLamp" },
		{ "MidnightTrench", "Midnight Trench", "TrenchVent" },
		{ "AbyssalKingdom", "Abyssal Kingdom", "KingdomThrone" },
		{ "ForgottenDeep", "The Forgotten Deep", "AncientRuins" },
	}
do
	table.insert(achievements, {
		id = `region_{r[1]}`,
		text = `Discover every normal animal in {r[2]}`,
		kind = "region",
		region = r[1],
		goal = 8,
		coinSeconds = 1200,
		minCoins = 1000,
		luck = 0.03,
		decoration = r[3],
	})
end

return {
	daily = daily,
	weekly = weekly,
	achievements = achievements,
	streak = {
		{ coinSeconds = 120, minCoins = 150 },
		{ coinSeconds = 240, minCoins = 300 },
		{ boost = { luck = 900 } },
		{ coinSeconds = 480, minCoins = 600 },
		{ boost = { coins = 900 } },
		{ coinSeconds = 900, minCoins = 1000 },
		{ boost = { luck = 1800, coins = 1800 } },
	},
}
