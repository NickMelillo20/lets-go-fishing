local Rarities = require("../src/shared/Config/Rarities")
local Mutations = require("../src/shared/Config/Mutations")
local Sizes = require("../src/shared/Config/Sizes")
local Grades = require("../src/shared/Config/Grades")
local Species = require("../src/shared/Config/Species")
local Eggs = require("../src/shared/Config/Eggs")
local Shines = require("../src/shared/Config/Shines")
local LureConfig = require("../src/shared/Config/Lures")
local Lures = require("../src/shared/Util/Lures")
local Quests = require("../src/shared/Config/Quests")
local Cosmetics = require("../src/shared/Config/Cosmetics")
local Economy = require("../src/shared/Config/Economy")
local RodLooks = require("../src/shared/Config/RodLooks")
local Aquarium = require("../src/shared/Config/Aquarium")
local Formulas = require("../src/shared/Util/Formulas")
local Genetics = require("../src/shared/Util/Genetics")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

local function sum(list: { any }): number
	local t = 0
	for _, e in list do
		t += e.weight
	end
	return t
end

return function(test)
	test("rarity order strictly increasing", function()
		for i = 2, #Rarities do
			assert(Rarities[i].order > Rarities[i - 1].order, Rarities[i].id)
		end
	end)

	test(
		"every egg's rarity weights (luck x1 and top luck) sum to 100, name real rarities and have the same tiers",
		function()
			local known = {}
			for _, r in Rarities do
				known[r.id] = true
			end
			for _, egg in Eggs do
				for name, weights in { rarityWeights = egg.rarityWeights, luckyWeights = egg.luckyWeights } do
					local t = 0
					for id, w in weights do
						assert(known[id], `{egg.id}: unknown rarity {id}`)
						t += w
					end
					assert(near(t, 100), `{egg.id} {name} sums to {t}`)
				end
				for id in known do
					local base, lucky = egg.rarityWeights[id] or 0, egg.luckyWeights[id] or 0
					assert((base > 0) == (lucky > 0), `{egg.id}: {id} is {base} at x1 and {lucky} at top luck`)
				end
				assert(Genetics.validate(Genetics.rarityEntries(Rarities, egg.rarityWeights, 1, nil)), egg.id)
			end
		end
	)

	test("eggs: species exist, depths increase", function()
		local known = {}
		for _, s in Species do
			known[s.id] = s.rarity
		end
		for i, egg in Eggs do
			local tiers = {}
			for id in egg.species do
				assert(known[id], `{egg.id}: unknown species {id}`)
				tiers[known[id]] = true
			end
			for tier, w in egg.rarityWeights do
				assert(w == 0 or tiers[tier], `{egg.id}: {tier} has weight but no species`)
			end
			assert(Genetics.validate(Genetics.mapEntries(egg.species)), egg.id)
			if i > 1 then
				assert(egg.minDepth > Eggs[i - 1].minDepth, `{egg.id} minDepth must increase`)
			end
		end
		assert(Eggs[1].minDepth == 0, "first egg must be catchable at any depth")
	end)

	test("mutations and sizes sum to 100", function()
		assert(near(sum(Mutations), 100), `mutations {sum(Mutations)}`)
		assert(near(sum(Sizes), 100), `sizes {sum(Sizes)}`)
		assert(Genetics.validate(Mutations))
		assert(Genetics.validate(Sizes))
		assert(near(sum(Grades), 100) and Genetics.validate(Grades), `tags {sum(Grades)}`)
		for i = 2, #Grades do
			local low, high = Grades[i - 1], Grades[i]
			assert(
				high.weight < low.weight and high.incomeMult > low.incomeMult,
				`{high.id} rarer and richer than {low.id}`
			)
		end
		assert(Grades[1].incomeMult == 1 and Grades[#Grades].incomeMult <= 2, "tags change the income only a little")
	end)

	test("species: unique ids, a known body plan, every species drops from exactly one region", function()
		local plans = {}
		for _, p in
			{
				"fish",
				"tang",
				"lionfish",
				"puffer",
				"seahorse",
				"shark",
				"ray",
				"eel",
				"jelly",
				"octopus",
				"turtle",
				"whale",
				"squid",
				"angler",
				"serpent",
				-- creature kit plans (tools/blender/creature_kit.py)
				"quadruped",
				"bird",
				"dragon",
				"skeleton",
				"humanoid",
				"tentacled",
			}
		do
			plans[p] = true
		end
		local seen, drops = {}, {}
		for _, egg in Eggs do
			for id in egg.species do
				assert(not drops[id], `{id} is in two regions`)
				drops[id] = egg.id
			end
		end
		for _, s in Species do
			assert(not seen[s.id], `duplicate species {s.id}`)
			seen[s.id] = true
			assert(plans[s.look.plan], `{s.id}: unknown plan {s.look.plan}`)
			assert(s.baseIncome > 0, `{s.id}: no income`)
			assert(drops[s.id], `{s.id} is in no region`)
		end
	end)

	test("regions: the user's rarity mix, rarer = higher income, every species in exactly one region", function()
		-- counts of Common, Uncommon, Rare, Epic, Legendary, Mythic, Secret, Divine per region
		-- the user's chart (2026-12-21): no Mythic before region 5, no Secret before region 8, no Legendary in 16; 2026-12-22: Divine from region 17, no Mythic in 20
		local mix = {
			{ 3, 2, 1, 1, 1, 0, 0, 0 },
			{ 2, 2, 2, 1, 1, 0, 0, 0 },
			{ 1, 2, 2, 2, 1, 0, 0, 0 },
			{ 0, 1, 2, 3, 2, 0, 0, 0 },
			{ 0, 1, 1, 3, 2, 1, 0, 0 },
			{ 0, 0, 1, 3, 3, 1, 0, 0 },
			{ 0, 0, 1, 2, 4, 1, 0, 0 },
			{ 0, 0, 0, 2, 4, 1, 1, 0 },
			{ 0, 0, 0, 1, 4, 2, 1, 0 },
			{ 0, 0, 0, 1, 3, 3, 1, 0 },
			{ 0, 0, 0, 1, 2, 3, 2, 0 },
			{ 0, 0, 0, 0, 2, 4, 2, 0 },
			{ 0, 0, 0, 0, 2, 4, 2, 0 },
			{ 0, 0, 0, 0, 1, 4, 3, 0 },
			{ 0, 0, 0, 0, 1, 4, 3, 0 },
			{ 0, 0, 0, 0, 0, 4, 4, 0 },
			{ 0, 0, 0, 0, 0, 3, 4, 1 },
			{ 0, 0, 0, 0, 0, 2, 4, 2 },
			{ 0, 0, 0, 0, 0, 1, 5, 2 },
			{ 0, 0, 0, 0, 0, 0, 5, 3 },
		}
		assert(#mix == #Eggs, "one mix row per region")
		local byId, order, home = {}, {}, {}
		for _, s in Species do
			byId[s.id] = s
		end
		for _, r in Rarities do
			order[r.id] = r.order
		end
		for i, egg in Eggs do
			assert(i == 1 or egg.minDepth > Eggs[i - 1].minDepth, `{egg.id}: deeper than the region before`)
			local n, list = {}, {}
			for id in egg.species do
				local s = byId[id]
				assert(s, `{egg.id}: {id} is not in Config/Species`)
				assert(home[id] == nil, `{id} in {home[id]} and {egg.id}`)
				home[id] = egg.id
				n[s.rarity] = (n[s.rarity] or 0) + 1
				table.insert(list, s)
			end
			for k, r in Rarities do
				assert((n[r.id] or 0) == mix[i][k], `{egg.id}: {mix[i][k]} {r.id}, has {n[r.id] or 0}`)
				-- a tier is rolled only if the region has a species of it
				assert(((egg.rarityWeights[r.id] or 0) > 0) == (mix[i][k] > 0), `{egg.id}: {r.id} weight`)
			end
			-- species weight = its catch chance in %: a tier's weight is the sum of its species, and every tier can be seen
			-- (per fish, rarer is never more common: tests/genetics.spec.luau)
			local perTier: { [string]: number } = {}
			for _, s in list do
				perTier[s.rarity] = (perTier[s.rarity] or 0) + egg.species[s.id]
			end
			for id, w in perTier do
				assert(math.abs(w - egg.rarityWeights[id]) < 0.06, `{egg.id}: {id} species sum to {w}`)
				assert(egg.rarityWeights[id] >= 1, `{egg.id}: {id} too rare to be seen`)
			end
			table.sort(list, function(a, b)
				return a.baseIncome < b.baseIncome
			end)
			for k = 2, #list do
				assert(order[list[k].rarity] >= order[list[k - 1].rarity], `{list[k].id}: rarer = more income`)
			end
			-- one curve everywhere: a tail nobody is stuck on, and a best fish that is a real event
			local best = egg.species[list[#list].id]
			assert(best >= 0.4 and best <= 2.5, `{egg.id}: best fish {best}%`)
			assert(egg.species[list[1].id] <= 55, `{egg.id}: too much of one fish`)
		end
		for _, s in Species do
			assert(home[s.id], `{s.id} is in no region`)
		end
	end)

	test("the Hook upgrade has a color for every level", function()
		assert(#Economy.upgrades.reel.colors == Economy.upgrades.reel.maxLevel + 1)
	end)

	test("free item: rewards have weights and every kind the server knows", function()
		local known = { boost = true, reach = true, coins = true, egg = true }
		assert(Genetics.validate(Economy.pickup.rewards))
		for _, r in Economy.pickup.rewards do
			assert(known[r.id], r.id)
		end
	end)

	test("Coral Cove matches the spec: chances and incomes", function()
		local spec = {
			Clownfish = { 22.9, 2 },
			Piggyfin = { 22.9, 3 },
			Pufferfish = { 22.9, 5 },
			Cluckfish = { 10.1, 15 },
			Lionfish = { 10.1, 20 },
			MooShark = { 5.1, 30 },
			GoldenMantaRay = { 4, 45 },
			SeaUnicorn = { 2, 100 },
		}
		local byId = {}
		for _, s in Species do
			byId[s.id] = s
		end
		local cove = Eggs[1]
		assert(cove.id == "CoralCove", "first region is Coral Cove")
		local total = 0
		for _, w in cove.rarityWeights do
			total += w
		end
		for id, v in spec do
			local s = byId[id]
			assert(s and cove.species[id], `{id} in Coral Cove`)
			assert(s.baseIncome == v[2], `{id} income {s.baseIncome}`)
			-- species chance = rarity share x species share within the rarity
			local same = 0
			for other in cove.species do
				if byId[other].rarity == s.rarity then
					same += cove.species[other]
				end
			end
			local chance = cove.rarityWeights[s.rarity] / total * cove.species[id] / same * 100
			assert(math.abs(chance - v[1]) < 1e-9, `{id} chance {chance}`)
		end
	end)

	test("income climbs with rarity inside a region, and every animal earns more one region deeper", function()
		local byRegion = {}
		for i, egg in Eggs do
			byRegion[i] = {}
			for _, s in Species do -- Species order: 2 Commons, then Uncommon to Secret
				if egg.species[s.id] then
					assert(s.baseIncome == math.floor(s.baseIncome), `{s.id} income not whole`)
					table.insert(byRegion[i], s)
				end
			end
			for n, s in byRegion[i] do
				assert(
					n == 1 or s.baseIncome > byRegion[i][n - 1].baseIncome,
					`{s.id} earns no more than the one before`
				)
				assert(
					i == 1 or s.baseIncome > byRegion[i - 1][n].baseIncome,
					`{s.id} earns no more than region {i - 1}`
				)
			end
		end
		for _, sh in Shines do
			-- halves allowed (Good x1.5): AnimalStats.income floors the final number
			assert(sh.incomeMult * 2 == math.floor(sh.incomeMult * 2), `{sh.id} incomeMult not a half step`)
		end
	end)

	test("a region's top animal is out-earned by the 5th best 3 regions and the cheapest 4 regions deeper", function()
		local function ranked(region: number): { number }
			local out = {}
			for id in Eggs[region].species do
				for _, s in Species do
					if s.id == id then
						table.insert(out, s.baseIncome)
					end
				end
			end
			table.sort(out)
			return out
		end
		for r = 1, #Eggs - 3 do
			local top = ranked(r)[8]
			assert(ranked(r + 3)[5] > top, `region {r} top vs region {r + 3} 5th`)
			if Eggs[r + 4] then
				assert(ranked(r + 4)[1] > top, `region {r} top vs region {r + 4} cheapest`)
			end
		end
	end)

	test("quest pools and aquarium tiers", function()
		assert(#Quests.daily >= 14 and Quests.dailyCount == 5, "daily pool")
		assert(#Quests.weekly >= 10 and Quests.weeklyCount == 5, "weekly pool")
		assert(Economy.upgrades.water.maxLevel == #Aquarium.water - 1, "water maxLevel")
		assert(Economy.upgrades.plants.maxLevel == #Aquarium.plants - 1, "plants maxLevel")
		assert(Economy.startingPens == 3, "aquarium starts at 3 slots")
		local scaled = 0
		for _, list in { Quests.daily, Quests.weekly } do
			for _, q in list do
				if q.goalSeconds then
					assert(q.goalSeconds > 0 and q.goal > 0 and q.stat == "coinsEarned", `{q.id}: goalSeconds`)
					scaled += 1
				end
			end
		end
		assert(scaled >= 3, "coin quests scale with income")
		-- water / plants / slots: one rising price per tier, the first an early buy (about 5-10 minutes in the sim)
		for _, id in { "water", "plants", "pens" } do
			local u = Economy.upgrades[id]
			assert(#u.prices == u.maxLevel and u.prices[1] <= 500000, `{id}: prices`)
			for i, price in u.prices do
				assert(price % 5 == 0 and (i == 1 or price > u.prices[i - 1]), `{id}: price {i}`)
			end
		end
		-- big numbers are fine (Qa, Qi ... like Snipe for Animals): every price is finite, rising and clean
		for id, u in Economy.upgrades do
			local prices = {}
			if id == "rod" then
				for i = 2, #Economy.rods do
					table.insert(prices, Economy.rods[i].price)
				end
			elseif id == "train" then
				for i = 2, #Economy.pond do
					table.insert(prices, Economy.pond[i].price)
				end
			else
				for level = 0, u.maxLevel - 1 do
					table.insert(prices, u.prices and u.prices[level + 1] or Formulas.expCost(u.base, u.growth, level))
				end
			end
			for i, price in prices do
				assert(price > 0 and price < 1e300, `{id}: price {i} is not finite`)
				assert(Formulas.niceRound(price) == price, `{id}: price {i} is not clean`)
				assert(i == 1 or price > prices[i - 1], `{id}: price {i} must rise`)
			end
		end
	end)

	test("reward gold stays in its band (seconds of income; 2x coin boost s = s of income)", function()
		-- kind -> max coinSeconds, max 2x-coin-boost seconds, max minCoins floor
		local caps = {
			achievements = { 600, 0, 500 },
			streak = { 600, 600, 1000 },
		}
		for kind, cap in caps do
			for i, r in Quests[kind] do
				local id = r.id or `day {i}`
				assert((r.coinSeconds or 0) <= cap[1], `{kind} {id}: coinSeconds {r.coinSeconds} > {cap[1]}`)
				assert(((r.boost and r.boost.coins) or 0) <= cap[2], `{kind} {id}: coin boost > {cap[2]}`)
				assert((r.minCoins or 0) <= cap[3], `{kind} {id}: minCoins {r.minCoins} > {cap[3]}`)
				assert((r.minCoins or 0) % 5 == 0 and r.coins == nil, `{kind} {id}: nice floor, no flat coins`)
			end
		end
		-- daily / weekly: 2x boosts or flat Reach, never gold; dailies weaker than weeklies
		for kind, maxBoost in { daily = 900, weekly = 3600 } do
			local maxReach = if kind == "daily" then 100 else 1000
			for _, q in Quests[kind] do
				assert(q.coinSeconds == nil and q.minCoins == nil and q.coins == nil, `{kind} {q.id}: no gold`)
				assert((q.boost and next(q.boost)) or q.reach, `{kind} {q.id}: pays a boost or Reach`)
				assert((q.reach or 0) <= maxReach, `{kind} {q.id}: Reach > {maxReach}`)
				for id, n in q.boost or {} do
					assert(id == "superCast" or n <= maxBoost, `{kind} {q.id}: {id} boost > {maxBoost}`)
				end
			end
		end
		assert(#Quests.streak == 7, "daily rewards: one week")
		assert(Economy.offline.ratio * Economy.offline.capSeconds <= 2 * 3600, "offline pays at most 2 h of income")
	end)

	test("achievement goals follow the region and animal counts", function()
		local perRegion, topRegions = {}, 0
		for _, egg in Eggs do
			local n = 0
			for _ in egg.species do
				n += 1
			end
			perRegion[egg.id] = n
		end
		for _, q in Quests.achievements do
			if q.kind == "region" then
				assert(perRegion[q.region], `{q.id}: unknown region {q.region}`)
				local all = perRegion[q.region]
				assert(q.goal == all or table.find({ 2, 4, 6 }, q.goal), `{q.id}: goal {q.goal}, region has {all}`)
				if q.goal ~= all then -- a "find some" step pays 1% to 8% of the way to the next region
					local i = 1
					while Eggs[i].id ~= q.region do
						i += 1
					end
					local share = q.reach / Formulas.regionGap(Eggs, i)
					assert(share >= 0.01 and share <= 0.08, `{q.id}: Reach is {share * 100}% of the region`)
				end
			elseif q.kind == "collection" then
				assert(q.goal == #Species, `{q.id}: goal {q.goal}, game has {#Species} animals`)
			elseif q.stat == "regionsCompleted" then
				assert(q.goal <= #Eggs, `{q.id}: goal {q.goal} > {#Eggs} regions`)
				topRegions = math.max(topRegions, q.goal)
			end
		end
		assert(topRegions == #Eggs, `the last "complete regions" goal is {topRegions}, not all {#Eggs}`)
		for _, egg in Eggs do
			local found = false
			for _, q in Quests.achievements do
				found = found or (q.kind == "region" and q.region == egg.id and q.goal == perRegion[egg.id])
			end
			assert(found, `{egg.id} has no "complete the region" achievement`)
		end
	end)

	test("ocean: region depths are the user's list, and the cast-down goals match the region depths", function()
		for i, depth in { 0, 250, 1000, 2500, 10000, 25000, 50000, 100000 } do -- user call 2026-12-19
			assert(Eggs[i].minDepth == depth, `{Eggs[i].id} depth`)
		end
		-- deeper regions (roster v5): clean numbers, x2 to x2.5 per region
		for i = 9, #Eggs do
			local ratio = Eggs[i].minDepth / Eggs[i - 1].minDepth
			assert(Formulas.niceRound(Eggs[i].minDepth) == Eggs[i].minDepth, `{Eggs[i].id} depth is not clean`)
			assert(ratio >= 2 and ratio <= 2.5, `{Eggs[i].id} depth step {ratio}`)
		end
		local goals = {}
		for _, q in Quests.achievements do
			if q.stat == "bestDepth" then
				table.insert(goals, q.goal)
			end
		end
		for i = 2, #Eggs do
			assert(goals[i - 1] == Eggs[i].minDepth, `{Eggs[i].id}: goal {goals[i - 1]}`)
		end
	end)

	test("Shiny Polish: 50 levels, at the last one Shiny is 1 in 5-8 fish and Prismatic 1 in 10-12", function()
		local u = Economy.upgrades.polish
		assert(u.maxLevel == 50 and #u.prices == 50 and u.prices[1] == 5e8 and u.prices[50] == 1e21, "500M to 1Sx")
		local shiny, prismatic = 1 + u.perLevel * 50, 1 + u.prismatic * 50
		-- region 20, its rod, usual luck (x20: the middle cast of the pacing sim), over every lure roll
		local seen = { Shiny = 0, Prismatic = 0 }
		for total, p in Lures.totals(LureConfig.types, LureConfig.sets.Void) do
			local missed, luck = 1, total * 20
			local quality, sure = Lures.quality(luck, LureConfig.quality), Lures.sure(LureConfig.sure, luck)
			for _, s in Shines do -- as Genetics.rollQuality: rarest first
				if s.oneIn > 1 then
					local mult = quality * shiny * (if s.indexAs == "Prismatic" then prismatic else 1)
					local chance = if sure and sure.shine == s.id then 1 else math.min(1, mult / s.oneIn)
					seen[s.indexAs] += p * missed * chance
					missed *= 1 - chance
				end
			end
		end
		assert(seen.Shiny >= 1 / 8 and seen.Shiny <= 1 / 5, `Shiny 1 in {1 / seen.Shiny}`)
		assert(seen.Prismatic >= 1 / 12 and seen.Prismatic <= 1 / 10, `Prismatic 1 in {1 / seen.Prismatic}`)
	end)

	test("prices: rods in order, nice numbers", function()
		for i, rod in Economy.rods do
			assert(i == 1 or rod.price > Economy.rods[i - 1].price, `{rod.id} price increases`)
			assert(rod.price % 5 == 0, `{rod.id} price ends in 0 or 5`)
		end
		-- the first quest ("Catch a fish", minCoins) pays for the second rod
		assert(Economy.rods[2].price <= Quests.achievements[1].minCoins, "first quest pays for the Bamboo Rod")
		assert(Economy.upgrades.rod.maxLevel == #Economy.rods - 1, "rod maxLevel")
		local ads = Economy.upgrades.income
		assert(#ads.totals == ads.maxLevel and #ads.prices == ads.maxLevel, "one price and one total per income level")
		assert(Economy.startingPens + Economy.upgrades.pens.maxLevel == 20, "at most 20 slots")
		assert(#Economy.rods == 29, "29 rods")
		assert(#RodLooks == #Economy.rods, "one look per rod")
		assert(Economy.rods[2].price == 100, "user's rod list")
		for i = 2, #Economy.rods do
			local ratio = Economy.rods[i].price / math.max(Economy.rods[i - 1].price, 1)
			assert(i <= 3 or (ratio >= 1.2 and ratio <= 20), `{Economy.rods[i].id} price step {ratio}`)
			assert(Economy.rods[i].region >= Economy.rods[i - 1].region, `{Economy.rods[i].id} region falls`)
			assert(Economy.rods[i].train == nil, "rods give no Reach")
		end
		assert(Economy.rods[1].region == 1, "the first rod is for region 1")
		for i, egg in Eggs do
			local made = false
			for _, rod in Economy.rods do
				made = made or rod.region == i
				assert(Eggs[rod.region], `{rod.id}: unknown region {rod.region}`)
			end
			assert(made, `no rod is made for {egg.id}`)
		end
		-- the pond: one level per region, a new player trains 1 m/s
		assert(#Economy.pond == #Eggs and Economy.upgrades.train.maxLevel == #Eggs - 1, "one pond per region")
		assert(Economy.pond[1].reach == 1 and Economy.pond[1].price == 0, "new player trains 1 m/s")
		for i = 2, #Economy.pond do
			assert(Economy.pond[i].reach > Economy.pond[i - 1].reach, `pond {i} reach rises`)
			assert(Formulas.niceRound(Economy.pond[i].reach) == Economy.pond[i].reach, `pond {i} reach is clean`)
		end
		-- shown amounts are clean: second digit 0 or 5 (15K, 20K, 250K)
		local shown = {}
		for _, rod in Economy.rods do
			table.insert(shown, rod.price)
		end
		for _, id in { "pens", "water", "plants" } do
			for _, price in Economy.upgrades[id].prices do
				table.insert(shown, price)
			end
		end
		for _, level in Economy.pond do
			table.insert(shown, level.price)
		end
		for _, egg in Eggs do
			table.insert(shown, egg.minDepth)
		end
		for _, n in shown do
			assert(n == 0 or Formulas.niceRound(n) == n, `{n} is not a clean number`)
		end
		assert(Economy.milestones.every == 5 and Economy.milestones.luckEach == 0.01, "milestones")
	end)

	test("quality ladder: rarer tiers pay more, Shiny 1/64 x3, Prismatic 1/1000 x10", function()
		local by = {}
		for _, s in Shines do
			by[s.id] = s
		end
		assert(by.Shiny.oneIn == 64 and by.Shiny.incomeMult == 3)
		for i = 2, #Shines do
			local a, b = Shines[i - 1], Shines[i]
			assert(a.oneIn > b.oneIn and a.incomeMult > b.incomeMult, `{a.id} rarer and richer than {b.id}`)
			assert(({ None = true, Shiny = true, Prismatic = true })[b.indexAs], `{b.id} indexAs`)
		end
		assert(by.Prismatic.oneIn == 1000 and by.Prismatic.incomeMult == 10)
		assert(by.None.incomeMult == 1)
	end)

	test("rewards reference real cosmetics and achievements have unique ids", function()
		local ids = { titles = {}, decorations = {}, hooks = {} }
		for kind, list in Cosmetics do
			for _, c in list do
				ids[kind][c.id] = true
			end
		end
		local function check(r: any, where: string)
			assert(r.title == nil or ids.titles[r.title], `{where}: title {r.title}`)
			assert(r.decoration == nil or ids.decorations[r.decoration], `{where}: decoration {r.decoration}`)
			assert(r.cosmetic == nil or ids.hooks[r.cosmetic], `{where}: hook {r.cosmetic}`)
		end
		for i, r in Economy.milestones.rewards do
			check(r, `milestone {i}`)
			assert(r.coins == nil or r.coins % 5 == 0, `milestone {i}: coins end in 0 or 5`)
		end
		local seen = {}
		for _, list in { Quests.daily, Quests.weekly, Quests.achievements } do
			for _, q in list do
				assert(not seen[q.id], `duplicate quest {q.id}`)
				seen[q.id] = true
				check(q, q.id)
			end
		end
	end)

	test("flat Reach rewards are clean numbers; selling pays a little, keeping pays more", function()
		local lists = { Quests.daily, Quests.weekly, Quests.achievements, Quests.streak, Economy.playtime }
		table.insert(lists, Economy.milestones.rewards)
		local n = 0
		for _, list in lists do
			for _, r in list do
				if r.reach then
					assert(r.reach > 0 and Formulas.niceRound(r.reach) == r.reach, `Reach {r.reach} not clean`)
					n += 1
				end
			end
		end
		assert(n >= 30, "playing pays Reach at every stage")
		local rb = Aquarium.regionBonus :: any
		assert(Formulas.niceRound(rb.completeReach) == rb.completeReach, "region Reach")
		assert(Formulas.niceRound(rb.secretReach) == rb.secretReach, "Secret Reach")
		-- a kept fish earns its sale price back in Economy.sell.seconds: about a minute, never many
		assert(Economy.sell.seconds > 1 and Economy.sell.seconds <= 90 and Economy.sell.min % 5 == 0, "sell")
	end)
end
