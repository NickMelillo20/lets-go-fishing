--!strict
-- Quests: progress = growth of a data.stats field since the period started (UTC day / UTC week).
-- Daily/weekly are pools: Game/Progress picks dailyCount / weeklyCount per period.
-- Achievements: lifetime; progress = the stat itself (or, kind "region", normal discoveries in a region;
-- kind "collection", all normal discoveries). Rewards: coins (seconds of current income, at least
-- minCoins), boost seconds, permanent luck, a title or a decoration (Config/Cosmetics).
-- goalSeconds (optional): the goal is that many seconds of the player's current income, at least `goal`
-- (Game/Progress.questTarget), so coin quests stay a real goal late game.
-- Daily rewards: day n gets streak[(n - 1) % #streak + 1]; missing a day resets to day 1.
-- Coin reward bands, in minutes of current income (a 2x coin boost of s seconds = s seconds of income):
-- daily 1-3, weekly 10-20, achievements 2-10, daily rewards at most 10 (tests/config.spec.luau caps them).

-- Daily pool: dailyCount of these are picked per UTC day (Game/Progress). Each takes about 5-10 minutes.
local daily = {
	{ id = "cast", text = "Cast 15 times", stat = "casts", goal = 15, coinSeconds = 120, minCoins = 50 },
	{ id = "cast60", text = "Cast 20 times", stat = "casts", goal = 20, coinSeconds = 180, minCoins = 100 },
	{ id = "catch", text = "Catch 10 animals", stat = "hatches", goal = 10, coinSeconds = 120, minCoins = 50 },
	{ id = "catch25", text = "Catch 15 animals", stat = "hatches", goal = 15, boost = { coins = 180 } },
	{ id = "discover", text = "Discover 2 new animals", stat = "discoveries", goal = 2, boost = { luck = 900 } },
	{
		id = "discover1",
		text = "Discover a new animal",
		stat = "discoveries",
		goal = 1,
		coinSeconds = 120,
		minCoins = 50,
	},
	{
		id = "rare",
		text = "Catch a Rare or better animal",
		stat = "rareHatches",
		goal = 1,
		coinSeconds = 120,
		minCoins = 50,
	},
	{ id = "rare5", text = "Catch 5 Rare or better animals", stat = "rareHatches", goal = 5, boost = { luck = 900 } },
	{
		id = "epic",
		text = "Catch an Epic or better animal",
		stat = "epicHatches",
		goal = 1,
		coinSeconds = 180,
		minCoins = 100,
	},
	{
		id = "earn",
		text = "Earn 10 minutes of income",
		stat = "coinsEarned",
		goal = 5000,
		goalSeconds = 600,
		boost = { coins = 180 },
	},
	{
		id = "earn50k",
		text = "Earn 15 minutes of income",
		stat = "coinsEarned",
		goal = 50000,
		goalSeconds = 900,
		coinSeconds = 180,
		minCoins = 100,
	},
	{
		id = "train",
		text = "Fish at the pond for 2 minutes",
		stat = "trainSeconds",
		goal = 120,
		boost = { luck = 600 },
	},
	{
		id = "train10",
		text = "Fish at the pond for 3 minutes",
		stat = "trainSeconds",
		goal = 180,
		coinSeconds = 180,
		minCoins = 100,
	},
	{
		id = "play15",
		text = "Play for 15 minutes",
		stat = "playSeconds",
		goal = 900,
		coinSeconds = 120,
		minCoins = 50,
	},
	{
		id = "play30",
		text = "Play for 10 minutes",
		stat = "playSeconds",
		goal = 600,
		boost = { luck = 900, coins = 180 },
	},
	{ id = "catch40", text = "Catch 20 animals", stat = "hatches", goal = 20, coinSeconds = 180, minCoins = 100 },
	-- more to do every day (user 2026-12-22); prizes come from dailyRewards below
	{ id = "catch60", text = "Catch 30 animals", stat = "hatches", goal = 30 },
	{ id = "epic5", text = "Catch 5 Epic or better animals", stat = "epicHatches", goal = 5 },
	{ id = "legend", text = "Catch a Legendary or better animal", stat = "legendaryHatches", goal = 1 },
	{ id = "shiny", text = "Catch a Shiny or better animal", stat = "shinyFinds", goal = 1 },
	{ id = "shiny3", text = "Catch 2 Shiny or better animals", stat = "shinyFinds", goal = 2 },
	{ id = "train20", text = "Fish at the pond for 5 minutes", stat = "trainSeconds", goal = 300 },
	{ id = "play45", text = "Play for 30 minutes", stat = "playSeconds", goal = 1800 },
	{ id = "dcast100", text = "Cast 40 times", stat = "casts", goal = 40 },
}

-- Weekly pool: weeklyCount of these are picked per UTC week. One long goal each.
local weekly = {
	{ id = "wcatch", text = "Catch 150 animals", stat = "hatches", goal = 150, coinSeconds = 900, minCoins = 250 },
	{
		id = "wcatch400",
		text = "Catch 125 animals",
		stat = "hatches",
		goal = 125,
		boost = { luck = 7200, coins = 1200 },
	},
	{ id = "wdiscover", text = "Discover 15 new animals", stat = "discoveries", goal = 15, boost = { luck = 7200 } },
	{
		id = "wshiny",
		text = "Catch 10 Shiny or better animals",
		stat = "shinyFinds",
		goal = 10,
		boost = { luck = 3600 },
	},
	{
		id = "wupgrade",
		text = "Catch 25 Shiny or better animals", -- was a slot upgrade: 14 slots run out on day 1
		stat = "shinyFinds",
		goal = 25,
		boost = { luck = 1800 },
	},
	{
		id = "wtrain",
		text = "Fish at the pond for 1 hour",
		stat = "trainSeconds",
		goal = 3600,
		boost = { coins = 600 },
	},
	{ id = "wcast", text = "Cast 100 times", stat = "casts", goal = 100, coinSeconds = 600, minCoins = 250 },
	{
		id = "wepic",
		text = "Catch 250 Epic or better animals",
		stat = "epicHatches",
		goal = 250,
		boost = { luck = 5400 },
	},
	{
		id = "wlegend",
		text = "Catch 150 Legendary or better animals",
		stat = "legendaryHatches",
		goal = 150,
		coinSeconds = 600,
		minCoins = 250,
	},
	{
		id = "wmythic",
		text = "Catch 40 Mythic or better animals",
		stat = "mythicHatches",
		goal = 40,
		boost = { luck = 10800 },
	},
	{
		id = "wdecor",
		text = "Catch 60 Rare or better animals", -- was a water / plants buy: 13 looks run out on day 1
		stat = "rareHatches",
		goal = 60,
		boost = { luck = 3600 },
	},
	{
		id = "wearn",
		text = "Earn 1 hour of income",
		stat = "coinsEarned",
		goal = 1000000,
		goalSeconds = 3600,
		boost = { coins = 1200 },
	},
	{
		id = "wplay",
		text = "Play for 3 hours",
		stat = "playSeconds",
		goal = 10800,
		coinSeconds = 1200,
		minCoins = 500,
	},
	{ id = "wcatch200", text = "Catch 200 animals", stat = "hatches", goal = 200 },
	{ id = "wshiny50", text = "Catch 50 Shiny or better animals", stat = "shinyFinds", goal = 50 },
	{ id = "wtrain2", text = "Fish at the pond for 2 hours", stat = "trainSeconds", goal = 7200 },
	{ id = "wplay5", text = "Play for 90 minutes", stat = "playSeconds", goal = 5400 },
}

local achievements = {
	-- the very first quest every player sees (the tracker pins it until claimed): pays for the 100-coin rod
	{ id = "first1", text = "Catch a fish", stat = "hatches", goal = 1, reach = 10, minCoins = 100 },
	{ id = "reach50", text = "Get 50 m of Reach at the pond", stat = "reach", goal = 50, reach = 50 },
	{
		id = "catch10",
		text = "Catch 10 animals",
		stat = "hatches",
		goal = 10,
		reach = 25,
	},
	{
		id = "catch100",
		text = "Catch 100 animals",
		stat = "hatches",
		goal = 100,
		reach = 250,
		coinSeconds = 300,
		minCoins = 250,
	},
	{ id = "catch1000", text = "Catch 1,000 animals", stat = "hatches", goal = 1000, luck = 0.05 },
	{
		id = "shiny1",
		text = "Catch a Shiny or Prismatic",
		stat = "shinyFinds",
		goal = 1,
		reach = 50,
		title = "ShinyHunter",
	},
	{ id = "shiny10", text = "Catch 10 Shiny or Prismatic", stat = "shinyFinds", goal = 10, luck = 0.05 },
	{
		id = "secret1",
		text = "Catch a Secret or better",
		stat = "secretFinds",
		goal = 1,
		reach = 500,
		title = "SecretKeeper",
		luck = 0.05,
	},
	{
		id = "income100",
		text = "Reach 100 coins/s income",
		stat = "bestIncome",
		goal = 100,
		reach = 10,
		coinSeconds = 180,
		maxCoins = 65000, -- Pacing v7: a late claim must not fund a burst of buys
	},
	{
		id = "income10k",
		text = "Reach 10K coins/s income",
		stat = "bestIncome",
		goal = 10000,
		reach = 250,
	},
	{
		id = "income1m",
		text = "Reach 1M coins/s income",
		stat = "bestIncome",
		goal = 1000000,
		reach = 1000,
		title = "Tycoon",
	},
	{
		id = "slots5",
		text = "Upgrade your aquarium 5 times",
		stat = "capacityUpgrades",
		goal = 5,
		reach = 250,
	},
	{ id = "catch5000", text = "Catch 5,000 animals", stat = "hatches", goal = 5000, luck = 0.05 },
	{
		id = "catch25k",
		text = "Catch 25,000 animals",
		stat = "hatches",
		goal = 25000,
		luck = 0.05,
		title = "MasterAngler",
	},
	{
		id = "cast100",
		text = "Cast 100 times",
		stat = "casts",
		goal = 100,
		reach = 250,
		coinSeconds = 180,
		minCoins = 100,
	},
	{ id = "cast2500", text = "Cast 2,500 times", stat = "casts", goal = 2500, luck = 0.05 },
	{ id = "cast20k", text = "Cast 20,000 times", stat = "casts", goal = 20000, luck = 0.05 },
	{
		id = "rare10",
		text = "Catch 10 Rare or better",
		stat = "rareHatches",
		goal = 10,
		reach = 50,
	},
	{ id = "rare250", text = "Catch 250 Rare or better", stat = "rareHatches", goal = 250, luck = 0.05 },
	{
		id = "epic1",
		text = "Catch an Epic or better",
		stat = "epicHatches",
		goal = 1,
		reach = 25,
		coinSeconds = 120,
		minCoins = 100,
	},
	{ id = "epic50", text = "Catch 50 Epic or better", stat = "epicHatches", goal = 50, luck = 0.05 },
	{ id = "epic500", text = "Catch 500 Epic or better", stat = "epicHatches", goal = 500, luck = 0.05 },
	{
		id = "legend1",
		text = "Catch a Legendary or better",
		stat = "legendaryHatches",
		goal = 1,
		reach = 50,
		coinSeconds = 300,
		minCoins = 250,
		maxCoins = 40000, -- Pacing v7: a late claim must not fund a burst of buys
	},
	{ id = "legend25", text = "Catch 25 Legendary or better", stat = "legendaryHatches", goal = 25, luck = 0.05 },
	{
		id = "legend200",
		text = "Catch 200 Legendary or better",
		stat = "legendaryHatches",
		goal = 200,
		luck = 0.05,
		title = "LegendHunter",
	},
	{
		id = "mythic1",
		text = "Catch a Mythic or better",
		stat = "mythicHatches",
		goal = 1,
		reach = 100,
		coinSeconds = 600,
		minCoins = 500,
		maxCoins = 100000, -- Pacing v7: a late claim must not fund a burst of buys
	},
	{ id = "mythic10", text = "Catch 10 Mythic or better", stat = "mythicHatches", goal = 10, luck = 0.05 },
	{
		id = "mythic50",
		text = "Catch 50 Mythic or better",
		stat = "mythicHatches",
		goal = 50,
		luck = 0.05,
		title = "MythSeeker",
	},
	{ id = "secret3", text = "Catch 3 Secret or better", stat = "secretFinds", goal = 3, luck = 0.05 },
	{
		id = "shiny50",
		text = "Catch 50 Shiny or Prismatic",
		stat = "shinyFinds",
		goal = 50,
		luck = 0.05,
		title = "ShinyMaster",
	},
	{
		id = "disc10",
		text = "Discover 10 animals",
		stat = "discoveries",
		goal = 10,
		reach = 100,
	},
	{ id = "disc40", text = "Discover 40 animals", stat = "discoveries", goal = 40, reach = 500, luck = 0.05 },
	{ id = "disc80", text = "Discover 80 animals (any variant)", stat = "discoveries", goal = 80, luck = 0.05 },
	{ id = "disc120", text = "Discover 120 animals (any variant)", stat = "discoveries", goal = 120, luck = 0.05 },
	{
		id = "income1k",
		text = "Reach 1K coins/s income",
		stat = "bestIncome",
		goal = 1000,
		reach = 100,
	},
	{
		id = "income100k",
		text = "Reach 100K coins/s income",
		stat = "bestIncome",
		goal = 100000,
		reach = 500,
		coinSeconds = 180,
	},
	{ id = "income100m", text = "Reach 100M coins/s income", stat = "bestIncome", goal = 100000000, luck = 0.05 },
	{ id = "income1b", text = "Reach 1B coins/s income", stat = "bestIncome", goal = 1000000000, luck = 0.05 },
	{
		id = "earn1m",
		text = "Earn 1M coins in total",
		stat = "coinsEarned",
		goal = 1000000,
		reach = 250,
	},
	{
		id = "earn1b",
		text = "Earn 1B coins in total",
		stat = "coinsEarned",
		goal = 1000000000,
		reach = 1000,
		luck = 0.05,
	},
	{ id = "earn1t", text = "Earn 1T coins in total", stat = "coinsEarned", goal = 1000000000000, luck = 0.05 },
	{
		id = "slots10",
		text = "Upgrade your aquarium 10 times",
		stat = "capacityUpgrades",
		goal = 10,
		reach = 1000,
		coinSeconds = 600,
	},
	{ id = "slots25", text = "Upgrade your aquarium 15 times", stat = "capacityUpgrades", goal = 15, luck = 0.05 },
	{
		id = "aqua1",
		text = "Buy new water or plants",
		stat = "aquariumUpgrades",
		goal = 1,
		reach = 50,
		coinSeconds = 180,
	},
	{
		id = "aqua6",
		text = "Upgrade water or plants 6 times",
		stat = "aquariumUpgrades",
		goal = 6,
		reach = 500,
		luck = 0.05,
	},
	{
		id = "aqua13",
		text = "Max out water and plants",
		stat = "aquariumUpgrades",
		goal = 13,
		luck = 0.05,
		title = "Aquascaper",
	},
	{
		id = "regions1",
		text = "Complete a region",
		stat = "regionsCompleted",
		goal = 1,
		reach = 250,
		boost = { luck = 1800 },
	},
	{ id = "regions4", text = "Complete 4 regions", stat = "regionsCompleted", goal = 4, reach = 1000, luck = 0.05 },
	{
		id = "regions8",
		text = "Complete 8 regions",
		stat = "regionsCompleted",
		goal = 8,
		luck = 0.05,
		title = "OceanExplorer",
	},
	{ id = "regions12", text = "Complete 12 regions", stat = "regionsCompleted", goal = 12, luck = 0.05 },
	{
		id = "regions16",
		text = "Complete 16 regions",
		stat = "regionsCompleted",
		goal = 16,
		luck = 0.1,
		title = "DeepExplorer",
	},
	{ id = "regions20", text = "Complete all 20 regions", stat = "regionsCompleted", goal = 20, luck = 0.1 },
	-- mid-game goals with flat Reach, so active play keeps paying Reach between regions 4 and 8
	{ id = "disc25", text = "Discover 25 animals", stat = "discoveries", goal = 25, reach = 250, coinSeconds = 180 },
	{ id = "train15m", text = "Fish at the pond for 15 minutes", stat = "trainSeconds", goal = 900, reach = 250 },
	{ id = "train30m", text = "Fish at the pond for 30 minutes", stat = "trainSeconds", goal = 1800, reach = 500 },
	{ id = "earn100m", text = "Earn 100M coins in total", stat = "coinsEarned", goal = 100000000, reach = 500 },
	{ id = "income10m", text = "Reach 10M coins/s income", stat = "bestIncome", goal = 10000000, reach = 1000 },
	{ id = "train1h", text = "Fish at the pond for 1 hour", stat = "trainSeconds", goal = 3600, reach = 2500 },
	{ id = "train10h", text = "Fish at the pond for 10 hours", stat = "trainSeconds", goal = 36000, luck = 0.05 },
	{ id = "play10h", text = "Play for 10 hours", stat = "playSeconds", goal = 36000, luck = 0.05 },
}
-- one "reach the region" achievement per region depth (bestDepth = deepest cast, m)
for _, d in
	{
		-- region, its Config/Eggs minDepth, flat Reach, title
		{ "Kelpwood Forest", 250, 25 },
		{ "Sapphire Reef", 1000, 100 },
		{ "Sunken Shipwreck", 2500, 250 },
		{ "Twilight Waters", 10000, 1000 },
		{ "Midnight Trench", 25000, 2500 },
		{ "Abyssal Kingdom", 50000, 5000 },
		{ "The Forgotten Deep", 100000, 10000, "DeepDiver" },
		{ "Magma Rift", 250000, 25000 },
		{ "Glacier Depths", 500000, 50000 },
		{ "Lost Atlantis", 1000000, 100000 },
		{ "Boneyard Abyss", 2500000, 250000 },
		{ "Dragon Trench", 5000000, 500000 },
		{ "Thunder Fjord", 10000000, 1000000 },
		{ "Starfall Rift", 25000000, 2500000 },
		{ "The Dreaming Void", 50000000, 5000000, "VoidDiver" },
		{ "Crystal Nebula", 100000000, 10000000 },
		{ "Clockwork Abyss", 250000000, 25000000 },
		{ "Sunken Heaven", 500000000, 50000000 },
		{ "Edge of the World", 1000000000, nil },
	}
do
	table.insert(achievements, {
		id = `depth{d[2]}`,
		text = `Cast down to {d[1]}`,
		stat = "bestDepth",
		goal = d[2],
		reach = d[3],
		-- Pacing v7: regions 3-5 are reached in minutes 2-10, where coin lumps caused buying bursts; Reach only
		coinSeconds = if d[2] >= 1000 and d[2] <= 10000 then nil else 300,
		minCoins = if d[2] >= 1000 and d[2] <= 10000 then nil else 100,
		maxCoins = if d[2] == 250 then 100000 else nil, -- Pacing v7: a late claim must not fund a burst of buys
		title = d[4],
	})
end
table.insert(achievements, {
	id = "all",
	text = "Discover every animal (Normal)",
	kind = "collection",
	goal = 160,
	title = "Completionist",
	luck = 0.1,
})
-- Regions 9-20: three finds that pay Reach, about 2%, 3% and 5% of the way to the next region, so each is worth it where
-- it is earned. Flat numbers (not `gap`): saving claims for a deeper region gains nothing.
for _, r in
	{
		{ "MagmaRift", "Magma Rift", 5000, 7500, 10000 },
		{ "GlacierDepths", "Glacier Depths", 10000, 15000, 25000 },
		{ "LostAtlantis", "Lost Atlantis", 30000, 45000, 75000 },
		{ "BoneyardAbyss", "Boneyard Abyss", 50000, 75000, 100000 },
		{ "DragonTrench", "Dragon Trench", 100000, 150000, 250000 },
		{ "ThunderFjord", "Thunder Fjord", 300000, 450000, 750000 },
		{ "StarfallRift", "Starfall Rift", 500000, 750000, 1000000 },
		{ "DreamingVoid", "The Dreaming Void", 1000000, 1500000, 2500000 },
		{ "CrystalNebula", "Crystal Nebula", 3000000, 4500000, 7500000 },
		{ "ClockworkAbyss", "Clockwork Abyss", 5000000, 7500000, 10000000 },
		{ "SunkenHeaven", "Sunken Heaven", 10000000, 15000000, 25000000 },
		{ "WorldsEnd", "Edge of the World", 20000000, 30000000, 50000000 },
	}
do
	for i, goal in { 2, 4, 6 } do
		table.insert(achievements, {
			id = `find{goal}_{r[1]}`,
			text = `Discover {goal} normal animals in {r[2]}`,
			kind = "region",
			region = r[1],
			goal = goal,
			reach = r[2 + i],
		})
	end
end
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
		-- regions 9-16: no decoration until art-rabbit builds one (Config/Cosmetics decorations)
		{ "MagmaRift", "Magma Rift" },
		{ "GlacierDepths", "Glacier Depths" },
		{ "LostAtlantis", "Lost Atlantis" },
		{ "BoneyardAbyss", "Boneyard Abyss" },
		{ "DragonTrench", "Dragon Trench" },
		{ "ThunderFjord", "Thunder Fjord" },
		{ "StarfallRift", "Starfall Rift" },
		{ "DreamingVoid", "The Dreaming Void" },
		{ "CrystalNebula", "Crystal Nebula" },
		{ "ClockworkAbyss", "Clockwork Abyss" },
		{ "SunkenHeaven", "Sunken Heaven" },
		{ "WorldsEnd", "Edge of the World" },
	}
do
	table.insert(achievements, {
		id = `region_{r[1]}`,
		text = `Discover every normal animal in {r[2]}`,
		kind = "region",
		region = r[1],
		goal = 8,
		coinSeconds = 600,
		minCoins = 250,
		luck = 0.05,
		decoration = r[3],
	})
end

-- Daily and weekly quests pay 2x boosts or flat Reach (metres), never gold: useful at every stage of the game.
-- Dailies are small (some give a Super Lucky Cast instead); weeklies are big.
-- gap: Reach as a share of the distance from your deepest region to the next one (Progress.rewardReach), at least `reach`
local dailyRewards = {
	{ reach = 100, gap = 0.04 },
	{ boost = { luck = 600 } },
	{ boost = { coins = 300 } },
	{ boost = { superCast = 1 } },
	{ reach = 100, gap = 0.03 },
	{ boost = { luck = 900 } },
	{ boost = { coins = 300 } },
	{ boost = { superCast = 1 } },
	{ boost = { reach = 600 } },
}
local weeklyRewards = {
	{ boost = { luck = 3600 } },
	{ reach = 500, gap = 0.1 },
	{ boost = { coins = 3600 } },
	{ boost = { reach = 3600 } },
	{ boost = { luck = 2700, coins = 2700 } },
}
for _, pool in { { daily, dailyRewards }, { weekly, weeklyRewards } } do
	for i, q in pool[1] do
		q.coinSeconds, q.minCoins, q.coins = nil, nil, nil
		local reward = pool[2][(i - 1) % #pool[2] + 1]
		q.boost, q.reach, q.gap = reward.boost, reward.reach, reward.gap
	end
end

-- Balance test: achievements pay at most 20 s of income (only the first pays a fixed amount, for the Bamboo Rod), so
-- upgrades are bought with what the fish earn
for _, q: any in achievements do
	if q.reach and q.stat ~= "reach" then
		q.gap = 0.01
	end
	if q.coinSeconds then
		q.coinSeconds, q.minCoins, q.maxCoins = 20, nil, nil
	end
end

return {
	daily = daily,
	dailyCount = 5, -- picked from `daily` each UTC day
	weeklyCount = 5, -- picked from `weekly` each UTC week
	weekly = weekly,
	achievements = achievements,
	-- Daily rewards: a 7-day week that starts over, every day a different prize, day 7 the big one.
	streak = {
		{ boost = { luck = 600 } },
		{ coinSeconds = 300, minCoins = 500 },
		{ boost = { reach = 900 } },
		{ boost = { superCast = 1 } },
		{ coinSeconds = 600, minCoins = 1000 },
		{ boost = { reach3 = 600 } },
		{ boost = { luck = 1800, reach = 1800, coins = 600, superCast = 3 } },
	},
}
