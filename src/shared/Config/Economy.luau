--!strict
-- Every tunable economy constant. Formulas live in Util/Formulas.luau; docs/ECONOMY.md explains each.

return {
	startingCoins = 0,
	startingPens = 3, -- aquarium slots before any capacity upgrade

	-- cost(n) = base * growth^n, n = current level
	upgrades = {
		rod = { maxLevel = 6 }, -- level = index into `rods` - 1; prices live in `rods`
		reel = { base = 200, growth = 2.6, maxLevel = 10, perLevel = 0.9 }, -- hook travel time x0.9 per level
		-- Aquarium capacity (station in front of each tank): +1 slot per level, cost = round(base * growth^n)
		pens = { base = 1500, growth = 2.4, maxLevel = 25 },
		income = { base = 500, growth = 2.8, maxLevel = 50, perLevel = 0.1 }, -- +10% income per level
		-- aquarium upgrades (Config/Aquarium tiers): maxLevel = #tiers - 1
		water = { base = 40000, growth = 13, maxLevel = 7 },
		plants = { base = 150000, growth = 13, maxLevel = 6 },
	},

	-- Bought in order. luck multiplies Rare+ weights; train = reach (m) gained per training hit.
	rods = {
		{ id = "Twig", name = "Twig Rod", price = 0, luck = 1, train = 1 },
		{ id = "Bamboo", name = "Bamboo Rod", price = 1500, luck = 1.3, train = 1.5 },
		{ id = "Fiberglass", name = "Fiberglass Rod", price = 300000, luck = 1.7, train = 5 },
		{ id = "Carbon", name = "Carbon Rod", price = 50000000, luck = 2.2, train = 17 },
		{ id = "Storm", name = "Storm Rod", price = 5000000000, luck = 3, train = 70 },
		{ id = "Abyssal", name = "Abyssal Rod", price = 300000000000, luck = 4, train = 250 },
		{ id = "Leviathan", name = "Leviathan Rod", price = 20000000000000, luck = 5.5, train = 580 },
	},

	-- Reach = max cast depth (m). Raised AFK at the training pond: rod.train x perSecond each second.
	training = { startReach = 20, perSecond = 0.03, radius = 10 },

	boostMult = 2, -- every timed boost (luck, coins) doubles its stat

	sellSeconds = 60, -- an animal sells for this many seconds of its income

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
		dive = { aimSeconds = 5, targets = 8, boostSpeed = 2.2 },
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

	pity = {
		{ id = "epic", minOrder = 4, after = 60 }, -- Epic+ guaranteed on hatch 60 without one
		{ id = "legendary", minOrder = 5, after = 500 },
	},
}
