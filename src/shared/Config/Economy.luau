--!strict
-- Every tunable economy constant. Formulas live in Util/Formulas.luau; docs/ECONOMY.md explains each.

return {
	startingCoins = 0,
	startingPens = 3,

	-- cost(n) = base * growth^n, n = current level
	upgrades = {
		rod = { maxLevel = 6 }, -- level = index into `rods` - 1; prices live in `rods`
		reel = { base = 200, growth = 2.6, maxLevel = 10, perLevel = 0.9 }, -- hook travel time x0.9 per level
		pens = { base = 150, growth = 2.8, maxLevel = 17 }, -- +1 fish slot per level (Expand Tank stand); 3 + 17 = the 20 spots a tank shows
		income = { base = 500, growth = 2.8, maxLevel = 50, perLevel = 0.1 }, -- +10% income per level
	},

	-- Bought in order. luck multiplies Rare+ weights; train = reach (m) gained per training hit.
	rods = {
		{ id = "Twig", name = "Twig Rod", price = 0, luck = 1, train = 1 },
		{ id = "Bamboo", name = "Bamboo Rod", price = 300, luck = 1.3, train = 2 },
		{ id = "Fiberglass", name = "Fiberglass Rod", price = 25000, luck = 1.7, train = 6 },
		{ id = "Carbon", name = "Carbon Rod", price = 2000000, luck = 2.2, train = 20 },
		{ id = "Storm", name = "Storm Rod", price = 250000000, luck = 3, train = 70 },
		{ id = "Abyssal", name = "Abyssal Rod", price = 40000000000, luck = 4, train = 250 },
		{ id = "Leviathan", name = "Leviathan Rod", price = 8000000000000, luck = 5.5, train = 900 },
	},

	-- Reach = max cast depth (m). Raised AFK at the training pond: rod.train x perSecond each second.
	training = { startReach = 20, perSecond = 0.5, radius = 10 },

	boostMult = 2, -- every timed boost (luck, coins) doubles its stat

	sellSeconds = 60, -- an animal sells for this many seconds of its income
	zoneBonus = 0.1, -- +10% income per egg zone whose species are all in the index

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
		-- Dive: after the cast the player steers the lure for (aimSeconds + sink s) and catches one of
		-- `targets` swimmers. Each swimmer has a tier (rarity id) whose mult multiplies the cast luck.
		-- No catch = mult 1.
		dive = {
			aimSeconds = 3,
			targets = 8,
			tiers = {
				{ id = "Common", mult = 1, weight = 46 },
				{ id = "Uncommon", mult = 1.3, weight = 26 },
				{ id = "Rare", mult = 1.7, weight = 15 },
				{ id = "Epic", mult = 2.3, weight = 8 },
				{ id = "Legendary", mult = 3.2, weight = 4 },
				{ id = "Mythic", mult = 4.5, weight = 1 },
			},
		},
		climbStep = 0.55, -- s per rarity tier in the hatch climb animation (server cooldown uses it too)
		depthLuck = 1, -- luck x(1 + depthLuck * zoneFrac): deep in a zone = up to 2x luck
		sinkBase = 1, -- hook travel seconds = min(sinkMax, sinkBase + depth * sinkPerMeter) * reel^level
		sinkPerMeter = 1 / 60,
		sinkMax = 5,
		hatchBatch = 10, -- max eggs per Hatch All (eggs left in saves from before instant hatching)
	},

	hatchSeconds = 2.5, -- egg shake before the reveal (skippable on the client)

	offline = { ratio = 0.5, capSeconds = 8 * 3600 },

	luck = { cap = 15 },

	-- Fish milestones (by fish caught = stats.hatches): every 5 up to 20, then every 10.
	-- Milestone k pays coins * growth^(k-1) and +luckEach permanent luck (total capped at luckCap).
	milestones = { every = 5, upTo = 20, thenEvery = 10, coins = 200, growth = 1.6, luckEach = 0.02, luckCap = 1 },

	pity = {
		{ id = "epic", minOrder = 4, after = 60 }, -- Epic+ guaranteed on hatch 60 without one
		{ id = "legendary", minOrder = 5, after = 500 },
	},
}
