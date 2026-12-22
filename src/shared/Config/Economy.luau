--!strict
-- Every tunable economy constant. Formulas live in Util/Formulas.luau; docs/ECONOMY.md explains each.

-- Shiny Polish prices, 50 levels: three per x10 while there are regions to open (500M to 5Qi), then big ones for the end of
-- the game (10Qi to 1Sx, about 6Sx in total).
local polishPrices = { 5e8 }
for power = 9, 18 do
	for _, n in { 1, 2.5, 5 } do
		table.insert(polishPrices, n * 10 ^ power)
	end
end
for power = 19, 20 do
	for n = 1, 9 do
		table.insert(polishPrices, n * 10 ^ power)
	end
end
table.insert(polishPrices, 1e21)

return {
	startingPens = 3, -- aquarium slots before any capacity upgrade

	-- `prices` lists every price (or cost(n) = Formulas.niceRound(base * growth^n) when `base`/`growth` are given).
	-- Pacing v5 (2026-12-20, tools/simulate_economy.luau, fast player): something affordable every 30-90 s until about
	-- minute 25, waits grow from minute 25-30 (2-4 min by region 8), region 8 at about 1.1-1.2 h, region 16 at about 8 h.
	-- Early prices are cheap on purpose; the deep pond levels and last rods are the grind.
	upgrades = {
		rod = { maxLevel = 28 }, -- level = index into `rods` - 1; prices live in `rods`
		-- the Hook upgrade: time between fish x0.95 per level, and each level has its own hook color (from level 0).
		-- 20 levels: the first four in the first minute (25 to 2.5K), then about one every 5-10 minutes
		reel = {
			maxLevel = 20,
			reach = 0.04, -- + this much Reach per level, at the pond and per catch (AnimalStats.reachMult)
			prices = {
				500,
				20000,
				75000,
				300000,
				5000000,
				60000000,
				750000000,
				10000000000,
				150000000000,
				1000000000000,
				5000000000000,
				40000000000000,
				300000000000000,
				2.5e+15,
				4e+16,
				1.5e+17,
				6e+17,
				6e+18,
				5e+19,
				1.5e+20,
			},
			perLevel = 0.95,
			colors = {
				"#AEB8C8",
				"#C9A27A",
				"#E8854A",
				"#F2B33D",
				"#3ED34A",
				"#2BB673",
				"#2FD6FF",
				"#1FA4C9",
				"#4F7BFF",
				"#7A5CFF",
				"#B05CFF",
				"#D94DFF",
				"#FF5CB8",
				"#FF7A7A",
				"#FF4D4D",
				"#FF8C1A",
				"#C6FF3D",
				"#7DFFB0",
				"#FFD23F",
				"#FFF3A0",
				"#FFFFFF",
			},
		},
		-- Aquarium capacity (station in front of each tank): +1 slot per level, capped at 14 slots (user call
		-- 2026-12-18): the 4th and 5th in the first minute (1K, 25K), then about one every 10 minutes, the last near 2 h
		pens = {
			maxLevel = 17,
			prices = {
				1000,
				30000,
				100000,
				500000,
				7500000,
				100000000,
				1000000000,
				15000000000,
				250000000000,
				2000000000000,
				7500000000000,
				60000000000000,
				400000000000000,
				4e+15,
				6e+16,
				2e+17,
				1e+18,
			},
		},
		-- The pond: one level per region (level 0 = region 1's pond ... 19 = region 20). Price and Reach per second per
		-- level live in `pond`; the id stays "train" (remote BuyUpgrade, data.upgrades.train).
		train = { maxLevel = 19 },
		income = {
			prices = {
				250,
				2000,
				3000,
				15000,
				40000,
				45000,
				60000,
				150000,
				200000,
				250000,
				600000,
				750000,
				4000000,
				7500000,
				10000000,
				50000000,
				100000000,
				150000000,
				600000000,
				1000000000,
				1500000000,
				7500000000,
				15000000000,
				20000000000,
				150000000000,
				300000000000,
				350000000000,
				1000000000000,
				2000000000000,
				2500000000000,
				4000000000000,
				7500000000000,
				10000000000000,
				30000000000000,
				75000000000000,
				80000000000000,
				250000000000000,
				500000000000000,
				600000000000000,
				2e+15,
				4e+15,
				6e+15,
				3e+16,
				6e+16,
				7.5e+16,
				1e+17,
				2.5e+17,
				3e+17,
				6e+17,
				1e+18,
				1.5e+18,
				5e+18,
				1e+19,
				1.5e+19,
				4e+19,
				7.5e+19,
				1e+20,
				1.5e+20,
				2.5e+20,
				4e+20,
			},
			maxLevel = 60,
			-- total income bonus after each level (user price sheet 2026-12-21: fewer, bigger steps to the same +500%)
			totals = {
				0.05,
				0.1,
				0.15,
				0.2,
				0.3,
				0.35,
				0.4,
				0.5,
				0.55,
				0.65,
				0.7,
				0.8,
				0.9,
				1,
				1.1,
				1.2,
				1.3,
				1.4,
				1.55,
				1.65,
				1.8,
				1.95,
				2.05,
				2.25,
				2.4,
				2.55,
				2.75,
				2.9,
				3.1,
				3.3,
				3.55,
				3.75,
				4,
				4.25,
				4.5,
				4.8,
				5.1,
				5.4,
				5.7,
				6.05,
				6.4,
				6.75,
				7.15,
				7.55,
				8,
				8.45,
				8.9,
				9.4,
				9.9,
				10.45,
				11.05,
				11.65,
				12.25,
				12.95,
				13.65,
				14.35,
				15.15,
				15.95,
				16.8,
				17.7,
			},
		},
		-- Shiny Polish: more Shiny and Prismatic fish on every catch (not the paid eggs). The late game gold sink (user
		-- 2026-12-22), from about region 8 until long after the last rod. Goal at the last level with usual luck: Shiny 1 in 5
		-- to 8 fish, Prismatic 1 in 10 to 12; rebirths will pay gems for them. Per level: both kinds + perLevel, the Prismatic
		-- kinds another + prismatic on top (AnimalStats.shinyPolish / prismaticPolish): x1.5 and x12 at level 50. Mostly
		-- Prismatic: the usual luck of region 20 (about x20 before the lures) already makes 1 in 6 fish Shiny.
		polish = { maxLevel = 50, perLevel = 0.01, prismatic = 0.14, prices = polishPrices },
		-- aquarium upgrades (Config/Aquarium tiers): maxLevel = #tiers - 1
		-- prices alternate so a new look comes about every 10 minutes, the first at 5-10 (user call 2026-12-18)
		water = { maxLevel = 7, prices = { 2500, 150000, 7500000, 20000000000, 10000000000000, 5e+15, 3e+20 } },
		plants = { maxLevel = 6, prices = { 40000, 600000, 1500000000, 2500000000000, 500000000000000, 1.5e+18 } },
	},

	-- Bought in order (user prices 2026-12-20). The rod's lures (Config/Lures.sets) roll the
	-- quality, and their totals are the numbers shown on the rod (Progress.lureLuck). Bamboo is paid by the first quest.
	-- Saves store the rod level (index - 1): adding or removing a rod needs a migration (none before launch).
	-- region: the ocean region a rod is made for (rises along the list). With an older rod than the newest one made for
	-- the region you fish (or, at the pond, your deepest region), Reach and luck are x rodStep per rod you are behind,
	-- never under rodFloor: slower, never locked (AnimalStats.rodFit).
	rodStep = 0.75,
	rodFloor = 0.2,
	rods = {
		{ id = "Twig", name = "Twig Rod", price = 0, region = 1 },
		{ id = "Bamboo", name = "Bamboo Rod", price = 100, region = 2 },
		{ id = "Willow", name = "Willow Rod", price = 6000, region = 3 },
		{ id = "Reed", name = "Reed Rod", price = 60000, region = 4 },
		{ id = "Cork", name = "Cork Rod", price = 200000, region = 5 },
		{ id = "Brass", name = "Brass Rod", price = 1000000, region = 5 },
		{ id = "Driftwood", name = "Driftwood Rod", price = 15000000, region = 6 },
		{ id = "Fiberglass", name = "Fiberglass Rod", price = 150000000, region = 7 },
		{ id = "Seaglass", name = "Seaglass Rod", price = 2000000000, region = 8 },
		{ id = "Carbon", name = "Carbon Rod", price = 30000000000, region = 9 },
		{ id = "Coral", name = "Coral Rod", price = 400000000000, region = 10 },
		{ id = "Tidecaller", name = "Tidecaller Rod", price = 4000000000000, region = 11 },
		{ id = "Pearl", name = "Pearl Rod", price = 15000000000000, region = 12 },
		{ id = "Riptide", name = "Riptide Rod", price = 100000000000000, region = 13 },
		{ id = "Storm", name = "Storm Rod", price = 750000000000000, region = 14 },
		{ id = "Nautilus", name = "Nautilus Rod", price = 5e+15, region = 15 },
		{ id = "Abyssal", name = "Abyssal Rod", price = 1e+16, region = 16 },
		{ id = "Kraken", name = "Kraken Rod", price = 7.5e+16, region = 16 },
		{ id = "Maelstrom", name = "Maelstrom Rod", price = 1e+17, region = 17 },
		{ id = "Leviathan", name = "Leviathan Rod", price = 2.5e+17, region = 17 },
		{ id = "Trident", name = "Trident Rod", price = 4e+17, region = 18 },
		{ id = "Ember", name = "Ember Rod", price = 1e+18, region = 18 },
		{ id = "Glacier", name = "Glacier Rod", price = 2.5e+18, region = 19 },
		{ id = "Atlantean", name = "Atlantean Rod", price = 1e+19, region = 19 },
		{ id = "Bone", name = "Bone Rod", price = 1.5e+19, region = 19 },
		{ id = "Dragonscale", name = "Dragonscale Rod", price = 7.5e+19, region = 20 },
		{ id = "Stormforged", name = "Stormforged Rod", price = 1e+20, region = 20 },
		{ id = "Starlight", name = "Starlight Rod", price = 3e+20, region = 20 },
		{ id = "Void", name = "Void Rod", price = 1e+21, region = 20 },
	},
	-- toast "fish at the pond": after this many seconds of play, if they stood in the pond for less than `trained` s
	pondHint = { after = 150, trained = 10 },

	-- Pond levels (data.upgrades.train): level n is the pond of region n + 1, bought in order. reach = m gained per
	-- second standing at the pond, x how well the rod suits the region (rodStep) and x plants. Level 0 is free.
	pond = {
		{ price = 0, reach = 1 },
		{ price = 1000, reach = 5 },
		{ price = 25000, reach = 10 },
		{ price = 75000, reach = 20 },
		{ price = 400000, reach = 30 },
		{ price = 5000000, reach = 35 },
		{ price = 75000000, reach = 60 },
		{ price = 750000000, reach = 200 },
		{ price = 10000000000, reach = 350 },
		{ price = 200000000000, reach = 500 },
		{ price = 1500000000000, reach = 1000 },
		{ price = 5000000000000, reach = 3000 },
		{ price = 50000000000000, reach = 3500 },
		{ price = 300000000000000, reach = 4000 },
		{ price = 3e+15, reach = 15000 },
		{ price = 4e+16, reach = 20000 },
		{ price = 1.5e+17, reach = 50000 },
		{ price = 7.5e+17, reach = 150000 },
		{ price = 7.5e+18, reach = 200000 },
		{ price = 5e+19, reach = 400000 },
	},

	-- Reach = max cast depth (m). Raised AFK at the training pond: `pond[level].reach` each second
	-- (a new player gains 1 m/s).
	training = {
		startReach = 0,
		radius = 10,
		-- pop-up at the pond: claim it for mult x Reach. minGap..maxGap = random s between pop-ups, window = s it stays
		boost = { mult = 2, seconds = 5, minGap = 15, maxGap = 21, window = 4 },
	},

	-- Free item on the floor of the fishing lake (back left corner seen from the dock), per player, back every
	-- `seconds`. Walk over it (within `radius` studs) to claim it.
	-- One of `rewards` by weight: a random 2x boost, flat Reach (s of pond training), flat coins (s of income),
	-- or an egg from your deepest region that is at least Shiny.
	pickup = {
		seconds = 3600,
		position = { x = -34, y = -22, z = -118 }, -- lake floor: WorldService LAKE_*
		radius = 7,
		rewards = {
			{ id = "boost", weight = 35, boosts = { "luck", "coins", "reach" }, seconds = 600 },
			{ id = "reach", weight = 30, trainSeconds = 180 },
			{ id = "coins", weight = 25, coinSeconds = 600, minCoins = 500 },
			{ id = "egg", weight = 10 },
		},
	},

	-- Collection milestones: one every `every` unique discoveries (species x variant), forever. Each gives
	-- +luckEach permanent luck, plus rewards[k] if listed (coins end in 0 or 5; title / decoration /
	-- cosmetic: Config/Cosmetics ids). Claimed by hand in Rewards.
	milestones = {
		every = 5,
		luckEach = 0.01,
		rewards = {
			{ reach = 25, gap = 0.01 }, -- 5
			{ reach = 50, gap = 0.01 }, -- 10
			{ reach = 100, gap = 0.01 }, -- 15
			{ title = "Collector", reach = 250, gap = 0.01 }, -- 20
			{ reach = 250, gap = 0.01 }, -- 25
			{ decoration = "TreasureChest", reach = 250, gap = 0.01 }, -- 30
			{ reach = 500, gap = 0.01 }, -- 35
			{ cosmetic = "GoldenHook", reach = 500, gap = 0.01 }, -- 40
			{ reach = 1000, gap = 0.01 }, -- 45
			{ reach = 1000, gap = 0.01 }, -- 50
			{ reach = 2500, gap = 0.01 }, -- 55
			{ reach = 2500, gap = 0.01 }, -- 60
			{ reach = 2500, gap = 0.01 }, -- 65
			{ reach = 2500, gap = 0.01 }, -- 70
			{ reach = 2500, gap = 0.01 }, -- 75
			{ reach = 2500, gap = 0.01 }, -- 80
			{ reach = 5000, gap = 0.01 }, -- 85
			{ reach = 5000, gap = 0.01 }, -- 90
			{ reach = 5000, gap = 0.01 }, -- 95
			{ title = "OceanLegend", reach = 5000, gap = 0.01 }, -- 100
			-- regions 9-16 (roster v5): Reach sized for million-metre zones; after 200 only the +1% luck
			{ reach = 10000, gap = 0.01 }, -- 105
			{ reach = 10000, gap = 0.01 }, -- 110
			{ reach = 10000, gap = 0.01 }, -- 115
			{ reach = 10000, gap = 0.01 }, -- 120
			{ reach = 25000, gap = 0.01 }, -- 125
			{ reach = 25000, gap = 0.01 }, -- 130
			{ reach = 25000, gap = 0.01 }, -- 135
			{ reach = 25000, gap = 0.01 }, -- 140
			{ reach = 50000, gap = 0.01 }, -- 145
			{ reach = 50000, gap = 0.01 }, -- 150
			{ reach = 50000, gap = 0.01 }, -- 155
			{ reach = 50000, gap = 0.01 }, -- 160
			{ reach = 100000, gap = 0.01 }, -- 165
			{ reach = 100000, gap = 0.01 }, -- 170
			{ reach = 100000, gap = 0.01 }, -- 175
			{ reach = 100000, gap = 0.01 }, -- 180
			{ reach = 250000, gap = 0.01 }, -- 185
			{ reach = 250000, gap = 0.01 }, -- 190
			{ reach = 250000, gap = 0.01 }, -- 195
			{ title = "MythMaster", reach = 500000, gap = 0.01 }, -- 200
		},
	},

	boostMult = 2, -- every timed boost (luck, coins, reach) doubles its stat

	-- Super Lucky Cast token (daily quests, streak day 7, Robux): one cast at x luck, x shine chance.
	superCast = { luck = 5, shine = 3 },
	-- Prismatic Egg (Robux): hatched on demand, a Prismatic animal of your deepest region, income x bonus on top.
	-- A real server roll (Genetics.premiumEntries / luckyEntries): your luck x `luck`, only among the region's top
	-- `topTiers` tiers and never its most common tier (unless fewer than `minTiers` would be left); size and tag:
	-- nothing under Normal / Good, everything above them x `luck` x the lure roll (Progress.prismaticQuality). gap: s between two hatches (server).
	prismaticEgg = { bonus = 5, luck = 10, topTiers = 3, minTiers = 2, gap = 1 },
	-- New players: a sure Shiny by catch `sure` (or on their first Super Lucky Cast).
	firstShiny = { sure = 6 },
	-- Fishing: a still underwater view per region. Fish swim in from one side and out of the other until you tap
	-- one; no timer. Every fish is a full server roll at your luck: the one you tap is the one you get.
	fishing = {
		-- each fish of a region in your index makes the ones still missing there +50% more common (the last one: x4.5)
		indexBoost = 0.5,
		-- Timing meter on the dock: ping-pong 0..1 over `period` s. Highest grade whose `at` <= value wins;
		-- mult multiplies luck and shine chance of every fish of that cast.
		meter = {
			period = 1.2,
			timeout = 6, -- s before the meter casts by itself
			grades = {
				{ id = "PERFECT", at = 0.92, mult = 2, color = "#FFD23F" },
				{ id = "GREAT", at = 0.7, mult = 1.5, color = "#3ED34A" },
				{ id = "GOOD", at = 0.4, mult = 1.2, color = "#2F9BFF" },
				{ id = "OK", at = 0, mult = 1, color = "#AEB6CE" },
			},
		},
		swim = {
			gap = 2.2, -- s between fish (x upgrades.reel.perLevel per Reel level: more fish swim by)
			cross = 8, -- s a fish takes from one side to the other
			burst = 4, -- entering a region fills the view: this many fish, burstGap s apart,
			burstGap = 0.35,
			burstEvery = 6, -- but at most once per this many s, so hopping regions is no free re-roll
		},
		superFish = 1, -- a Super Lucky Cast buffs every fish of the one cast it is spent on (flag, not a count)
		depthLuck = 1, -- luck x(1 + depthLuck * zoneFrac): deep in a zone = up to 2x luck
	},

	-- hatch of a catch (client HatchStage), seconds per part; the server waits Progress.revealSeconds
	reveal = {
		-- the luck roll before the egg (client LuckRoll, Progress.luckSeconds): intro + the first lure + each next lure +
		-- each luck source + outro. common = a fish whose tier is over `share` of its region's catches; its roll is
		-- squeezed into cap.base + cap.lure per lure
		luck = {
			common = { intro = 0.3, first = 0.4, lure = 0.2, piece = 0.1, outro = 0.9 },
			rare = { intro = 0.35, first = 0.5, lure = 0.25, piece = 0.15, outro = 1.15 },
			cap = { base = 1.7, lure = 0.22 },
			share = 0.25,
		},
		slam = 0.6, -- the egg bursts out of the ground
		bounce = 0.4, -- per wobble
		bounces = 3, -- one after it lands, the rest crack it open after the last rank-up
		tremble = 0.4, -- held breath before the burst: the number runs up to the full odds
		multiply = 0.9, -- the luck total flies into the number and multiplies it (only with odds and luck: Progress.luckScore)
		leap = 0.6, -- the fish jumps out of the shell
		charge = 0.5, -- per tag the egg passes on the way to the real one
		suspense = 1.1, -- Legendary and up: the lights go down just before it bursts
		climb = 1.2, -- per long stage: the real tag, then Shiny or better, a mutation and a size that is not Normal
		name = 0.55, -- letters fill in
		hold = 1.8, -- result stays up, then you go home (a tap goes sooner)
	},

	-- Selling a fish that is not in the tank (hatch SELL, My Fish, the sell stand): Formulas.sellPrice =
	-- niceRound(the fish's own income x seconds), at least min. One minute of its income (user call 2026-12-22,
	-- was 1.5 s: selling felt worthless). Still under 1% of all coins in the sim, so it does not change the pacing.
	sell = { seconds = 60, min = 100 },

	-- Bag (fish not in the tank) holds at most `max` fish, so saves stay far under the 4 MB DataStore limit and
	-- DataSync stays small (an AFK player who never sells reached ~24K fish). Past the limit the server auto-sells
	-- the new catch at Economy.sell price, unless it is a new Index entry or earns more than the bag's worst fish (equal income: rarer): then
	-- the bag's worst fish (Formulas.sellAll order, never a tank fish) is auto-sold to make room.
	bag = { max = 500 },

	-- Feedback spot (FeedbackService): the first message pays superCasts; seconds between messages; letters; the
	-- owner's panel shows pageDays days at a time.
	feedback = { superCasts = 1, cooldown = 300, minLength = 10, maxLength = 300, pageDays = 7 },

	offline = { ratio = 0.25, capSeconds = 8 * 3600 }, -- at most 2 h of income per return (user kept 25%, 2026-12-21)

	-- every catch also pays Reach: share of the distance to the next region, x1 for the region's most common tier rising
	-- to x best for its best tier (AnimalStats.catchReach)
	catchReach = { share = 0.0002, best = 5 },

	-- a Roblox friend in the same server (FriendService): income x coins, once, however many friends (user call 2026-12-22)
	friends = { coins = 1.25 },

	-- server-wide timed events from os.time, same on every server (Formulas.eventWindow)
	events = {
		lucky = { period = 1200, duration = 300, luck = 2 }, -- Lucky Waters: 5 min of x2 cast luck every 20 min (user 2026-12-22)
	},

	-- Playtime gifts: claimable once play time today (UTC day, counted while in game) reaches `at` seconds.
	-- boost = seconds of each boost granted (stacks like every other boost). reach3 = 3x Reach, the rest are 2x.
	-- reach = flat Reach (m), sized for where a first-day player is at that minute.
	playtime = {
		{ at = 30, boost = { coins = 180 } }, -- free gift at second 30: 3 min of x2 coins (user call 2026-12-20)
		{ at = 120, boost = { luck = 300 } },
		{ at = 300, boost = { reach = 300 } },
		{ at = 600, boost = { coins = 300 }, reach = 100, gap = 0.01 },
		{ at = 1200, boost = { reach3 = 300 } },
		{ at = 1800, boost = { luck = 300, coins = 300 }, reach = 500, gap = 0.01 },
		{ at = 3600, boost = { luck = 300, reach = 300, coins = 300 }, reach = 1000, gap = 0.01 },
	},

	pity = {
		{ id = "epic", minOrder = 4, after = 60 }, -- Epic+ guaranteed on hatch 60 without one
		{ id = "legendary", minOrder = 5, after = 500 },
	},
}
