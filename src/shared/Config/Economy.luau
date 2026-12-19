--!strict
-- Every tunable economy constant. Formulas live in Util/Formulas.luau; docs/ECONOMY.md explains each.

return {
	startingCoins = 0,
	startingPens = 3, -- aquarium slots before any capacity upgrade

	-- Species.baseIncome = rarity[r] x region[i] coins/s, whole numbers (tests/config.spec.luau checks every
	-- species). Each region's 2nd Common (in Species order) earns commonSecond instead of rarity.Common.
	-- Region 1: 5, 10, 15, 25, 40, 60, 100, Secret 200, all in 5s (user call 2026-12-19); variant x Shines.incomeMult (1 / 3 / 10), so a
	-- Prismatic Mythic earns 1,000/s. A region's Secret is out-earned by an Epic 3 regions deeper and a
	-- Common 4 regions deeper.
	income = {
		rarity = { Common = 5, Uncommon = 15, Rare = 25, Epic = 40, Legendary = 60, Mythic = 100, Secret = 200 },
		commonSecond = 10,
		region = { 1, 2, 5, 15, 50, 150, 500, 2000 },
	},

	-- cost(n) = Formulas.niceRound(base * growth^n), n = current level; `prices` lists every price instead. Cheap early,
	-- steep from region 3.
	upgrades = {
		rod = { maxLevel = 16 }, -- level = index into `rods` - 1; prices live in `rods`
		reel = { base = 50, growth = 3.6, maxLevel = 10, perLevel = 0.9 }, -- hook travel time x0.9 per level
		-- Aquarium capacity (station in front of each tank): +1 slot per level, capped at 14 slots (user call
		-- 2026-12-18): the 4th before region 2, the 5th before region 3, then about one every 13 minutes
		pens = {
			maxLevel = 11,
			prices = {
				20000,
				350000,
				1500000,
				10000000,
				100000000,
				150000000,
				200000000,
				250000000,
				750000000,
				3500000000,
				7500000000,
			},
		},
		-- +20% pond Reach per second per level: on rods in 5s the result is always a whole number
		train = { maxLevel = 5, perLevel = 0.2, prices = { 100000, 600000, 5000000, 20000000, 150000000 } },
		income = { base = 2500, growth = 2.3, maxLevel = 50, perLevel = 0.1 }, -- +10% income per level
		-- aquarium upgrades (Config/Aquarium tiers): maxLevel = #tiers - 1
		-- prices alternate so a new look comes about every 10 minutes, the first at 5-8 (user call 2026-12-18)
		water = { maxLevel = 7, prices = { 25000, 650000, 10000000, 100000000, 200000000, 300000000, 350000000 } },
		plants = { maxLevel = 6, prices = { 8000, 300000, 4000000, 25000000, 150000000, 250000000 } },
	},

	-- Bought in order. luck multiplies Rare+ weights; train = reach (m) gained per second of pond training
	-- (x training.perSecond). 1, then multiples of 5 (user call 2026-12-19), each a clear jump: 4 new ones in the
	-- first 10 minutes, the last around region 8.
	-- Saves store the rod level (index - 1): adding or removing a rod needs a migration.
	rods = {
		{ id = "Twig", name = "Twig Rod", price = 0, luck = 1, train = 1 },
		{ id = "Bamboo", name = "Bamboo Rod", price = 100, luck = 1.1, train = 5 },
		{ id = "Driftwood", name = "Driftwood Rod", price = 1000, luck = 1.2, train = 10 },
		{ id = "Fiberglass", name = "Fiberglass Rod", price = 8500, luck = 1.3, train = 15 },
		{ id = "Seaglass", name = "Seaglass Rod", price = 40000, luck = 1.4, train = 20 },
		{ id = "Carbon", name = "Carbon Rod", price = 350000, luck = 1.5, train = 25 },
		{ id = "Coral", name = "Coral Rod", price = 1500000, luck = 1.75, train = 30 },
		{ id = "Tidecaller", name = "Tidecaller Rod", price = 7500000, luck = 2, train = 35 },
		{ id = "Pearl", name = "Pearl Rod", price = 25000000, luck = 2.25, train = 40 },
		{ id = "Riptide", name = "Riptide Rod", price = 100000000, luck = 2.5, train = 50 },
		{ id = "Storm", name = "Storm Rod", price = 150000000, luck = 2.75, train = 60 },
		{ id = "Nautilus", name = "Nautilus Rod", price = 200000000, luck = 3, train = 75 },
		{ id = "Abyssal", name = "Abyssal Rod", price = 300000000, luck = 3.25, train = 100 },
		{ id = "Kraken", name = "Kraken Rod", price = 400000000, luck = 3.5, train = 125 },
		{ id = "Maelstrom", name = "Maelstrom Rod", price = 900000000, luck = 4, train = 150 },
		{ id = "Leviathan", name = "Leviathan Rod", price = 3500000000, luck = 4.5, train = 200 },
		{ id = "Trident", name = "Trident Rod", price = 6500000000, luck = 5, train = 250 },
	},

	-- Reach = max cast depth (m). Raised AFK at the training pond: rod.train x perSecond each second
	-- x (1 + train upgrade) (a new player gains 1 m/s).
	training = {
		startReach = 0,
		perSecond = 1,
		radius = 10,
		-- pop-up at the pond: claim it for mult x Reach. minGap..maxGap = random s between pop-ups, window = s it stays
		boost = { mult = 2, seconds = 5, minGap = 8, maxGap = 18, window = 4 },
	},

	-- Collection milestones: one every `every` unique discoveries (species x variant), forever. Each gives
	-- +luckEach permanent luck, plus rewards[k] if listed (coins end in 0 or 5; title / decoration /
	-- cosmetic: Config/Cosmetics ids). Claimed by hand in Rewards.
	milestones = {
		every = 5,
		luckEach = 0.01,
		rewards = {
			{ coins = 250 }, -- 5
			{ coins = 1000 }, -- 10
			{ coins = 5000 }, -- 15
			{ title = "Collector", reach = 500 }, -- 20
			{ coins = 25000 }, -- 25
			{ decoration = "TreasureChest", reach = 1000 }, -- 30
			{ coins = 100000 }, -- 35
			{ cosmetic = "GoldenHook", reach = 1500 }, -- 40
			{ coins = 500000 }, -- 45
			{ coins = 2500000 }, -- 50
			{ reach = 2500 }, -- 55
			{ reach = 2500 }, -- 60
			{ reach = 2500 }, -- 65
			{ reach = 2500 }, -- 70
			{ reach = 2500 }, -- 75
			{ reach = 2500 }, -- 80
			{ reach = 5000 }, -- 85
			{ reach = 5000 }, -- 90
			{ reach = 5000 }, -- 95
			{ title = "OceanLegend" }, -- 100
		},
	},

	boostMult = 2, -- every timed boost (luck, coins, reach) doubles its stat

	sellSeconds = 60, -- an animal sells for this many seconds of its income

	-- Super Lucky Cast token (daily quests, streak day 7, Robux): one cast at x luck, x shine chance.
	superCast = { luck = 5, shine = 3 },
	-- New players: no Shiny yet -> shine chance x boost for the first catches, a sure Shiny by catch `sure`
	-- (or on their first Super Lucky Cast).
	firstShiny = { boost = 15, sure = 6 },
	fishing = {
		minPower = 0.7, -- weakest cast still reaches 70% of reach; the timing meter sets the rest
		-- Timing meter: ping-pong 0..1 over `period` s. Highest grade whose `at` <= value wins;
		-- mult multiplies luck and shine chance.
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
		-- Dive: the hook sinks for (aimSeconds + sink s); hold S / Down to sink faster (boostSpeed x).
		-- `targets` swimmers, each a full server roll at the cast's luck: the one you hook is the one you get.
		-- spawnSpacing: swimmer i appears after i * spacing of base-speed travel (the server checks the
		-- earliest possible catch time from it).
		dive = { aimSeconds = 5, targets = 8, boostSpeed = 2.2, pace = 1.6 }, -- pace: on-screen dive is this much slower
		depthLuck = 1, -- luck x(1 + depthLuck * zoneFrac): deep in a zone = up to 2x luck
		sinkBase = 1, -- hook travel seconds = min(sinkMax, sinkBase + depth * sinkPerMeter) * reel^level
		sinkPerMeter = 1 / 60,
		sinkMax = 5,
		hatchBatch = 10, -- max eggs per Hatch All (eggs left in saves from before instant hatching)
	},

	-- hatch of a catch (client HatchStage), seconds per part; the server waits Progress.revealSeconds
	reveal = {
		slam = 0.35, -- egg falls in
		bounce = 0.45, -- per bounce
		bounces = 3,
		flips = { 0.07, 0.07, 0.08, 0.09, 0.1, 0.12, 0.15, 0.19, 0.25, 0.33 }, -- silhouettes, slowing down
		color = 0.6, -- the real one spins and gains its color
		special = 0.7, -- "HUGE!", only when the size or mutation is not normal
		climb = 0.95, -- per quality tier the egg ranks up before it hatches ("GOOD!", "GREAT!", ...): rarer = longer
		name = 0.55, -- letters fill in
		hold = 1.8, -- result stays up, then you go home (a tap goes sooner)
	},
	hatchSeconds = 2.5, -- egg shake before the reveal (skippable on the client)

	offline = { ratio = 0.25, capSeconds = 8 * 3600 }, -- at most 2 h of income per return

	luck = { cap = 15 },

	-- server-wide timed events from os.time, same on every server (Formulas.eventWindow)
	events = {
		lucky = { period = 600, duration = 120, luck = 2 }, -- Lucky Waters: 2 min of x2 cast luck every 10 min
	},

	-- Playtime gifts: claimable once play time today (UTC day, counted while in game) reaches `at` seconds.
	-- boost = seconds of each boost granted (stacks like every other boost). reach3 = 3x Reach, the rest are 2x.
	playtime = {
		{ at = 120, boost = { luck = 300 } },
		{ at = 300, boost = { reach = 300 } },
		{ at = 600, boost = { coins = 300 } },
		{ at = 1200, boost = { reach3 = 300 } },
		{ at = 1800, boost = { luck = 300, coins = 300 } },
		{ at = 3600, boost = { luck = 300, reach = 300, coins = 300 } },
	},

	pity = {
		{ id = "epic", minOrder = 4, after = 60 }, -- Epic+ guaranteed on hatch 60 without one
		{ id = "legendary", minOrder = 5, after = 500 },
	},
}
