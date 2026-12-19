local Rarities = require("../src/shared/Config/Rarities")
local Mutations = require("../src/shared/Config/Mutations")
local Sizes = require("../src/shared/Config/Sizes")
local Species = require("../src/shared/Config/Species")
local Eggs = require("../src/shared/Config/Eggs")
local Shines = require("../src/shared/Config/Shines")
local Quests = require("../src/shared/Config/Quests")
local Cosmetics = require("../src/shared/Config/Cosmetics")
local Economy = require("../src/shared/Config/Economy")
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

	test("every egg's rarity weights sum to 100 and name real rarities", function()
		local known = {}
		for _, r in Rarities do
			known[r.id] = true
		end
		for _, egg in Eggs do
			local t = 0
			for id, w in egg.rarityWeights do
				assert(known[id], `{egg.id}: unknown rarity {id}`)
				t += w
			end
			assert(near(t, 100), `{egg.id} sums to {t}`)
			assert(Genetics.validate(Genetics.rarityEntries(Rarities, egg.rarityWeights, 1, nil)), egg.id)
		end
	end)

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

	test("regions: 8 regions, each 2 Common + Uncommon..Secret", function()
		assert(#Eggs == 8, "8 regions")
		local rarityOf = {}
		for _, s in Species do
			rarityOf[s.id] = s.rarity
		end
		for _, egg in Eggs do
			local n = {}
			for id in egg.species do
				n[rarityOf[id]] = (n[rarityOf[id]] or 0) + 1
			end
			assert(n.Common == 2, `{egg.id}: 2 Common`)
			for _, r in { "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret" } do
				assert(n[r] == 1, `{egg.id}: one {r}`)
			end
		end
	end)

	test("Coral Cove matches the spec: chances and incomes", function()
		local spec = {
			Clownfish = { 40, 5 },
			BlueTang = { 28, 10 },
			Pufferfish = { 17, 15 },
			Seahorse = { 9, 25 },
			Lionfish = { 4, 40 },
			ReefShark = { 1.7, 60 },
			GoldenMantaRay = { 0.29, 100 },
			CelestialLeviathan = { 0.01, 200 },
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
			assert(math.abs(chance - v[1]) < 1e-6, `{id} chance {chance}`)
		end
	end)

	test("every species income = Economy.income rarity x region (2nd Common: commonSecond), whole numbers", function()
		local regionOf = {}
		for i, egg in Eggs do
			for id in egg.species do
				regionOf[id] = i
			end
		end
		local commons = {} -- region -> Commons seen so far, in Species order
		for _, s in Species do
			local i = regionOf[s.id]
			local rate = Economy.income.rarity[s.rarity]
			if s.rarity == "Common" then
				commons[i] = (commons[i] or 0) + 1
				rate = if commons[i] == 2 then Economy.income.commonSecond else rate
			end
			local want = rate * Economy.income.region[i]
			assert(s.baseIncome == want, `{s.id} income {s.baseIncome}, formula {want}`)
			assert(want == math.floor(want), `{s.id} income not whole`)
		end
		local cove = Economy.income.rarity
		for r, rate in cove do
			assert(rate % 5 == 0, `{r} income is a multiple of 5`)
		end
		assert(cove.Legendary >= 20 and cove.Mythic * 10 == 1000, "region 1: Legendary 20+, Prismatic Mythic 1,000/s")
		for _, sh in Shines do
			-- halves allowed (Good x1.5): AnimalStats.income floors the final number
			assert(sh.incomeMult * 2 == math.floor(sh.incomeMult * 2), `{sh.id} incomeMult not a half step`)
		end
	end)

	test("a region's Secret is out-earned by an Epic 3 regions and a Common 4 regions deeper", function()
		local function base(region: number, rarity: string): number
			local best = 0
			for id in Eggs[region].species do
				for _, s in Species do
					if s.id == id and s.rarity == rarity then
						best = math.max(best, s.baseIncome)
					end
				end
			end
			return best
		end
		for r = 1, #Eggs - 3 do
			assert(base(r + 3, "Epic") > base(r, "Secret"), `region {r} Secret vs region {r + 3} Epic`)
			if Eggs[r + 4] then
				assert(base(r + 4, "Common") > base(r, "Secret"), `region {r} Secret vs region {r + 4} Common`)
			end
		end
	end)

	test("quest pools and aquarium tiers", function()
		assert(#Quests.daily >= 14 and Quests.dailyCount == 4, "daily pool")
		assert(#Quests.weekly >= 10 and Quests.weeklyCount == 4, "weekly pool")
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
		-- water / plants / slots: one rising price per tier, the first an early buy (5-8 minutes)
		for _, id in { "water", "plants", "pens" } do
			local u = Economy.upgrades[id]
			assert(#u.prices == u.maxLevel and u.prices[1] <= 25000, `{id}: prices`)
			for i, price in u.prices do
				assert(price % 5 == 0 and (i == 1 or price > u.prices[i - 1]), `{id}: price {i}`)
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

	test("ocean: region depths are the user's list, and the cast-down goals match the region depths", function()
		for i, depth in { 0, 250, 500, 1000, 2500, 10000, 25000, 50000 } do -- user call 2026-12-19
			assert(Eggs[i].minDepth == depth, `{Eggs[i].id} depth`)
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

	test("prices: cheap first hour, rods in order, nice numbers", function()
		local cheap = 0
		for i, rod in Economy.rods do
			assert(i == 1 or rod.price > Economy.rods[i - 1].price, `{rod.id} price increases`)
			assert(rod.price % 5 == 0, `{rod.id} price ends in 0 or 5`)
			cheap += if rod.price < 300000 then 1 else 0
		end
		assert(cheap >= 5, "5 rods under 300K")
		assert(Economy.upgrades.rod.maxLevel == #Economy.rods - 1, "rod maxLevel")
		assert(Economy.startingPens + Economy.upgrades.pens.maxLevel == 14, "at most 14 slots")
		assert(#Economy.rods == 17 and Economy.rods[17].price == 6.5e9, "17 rods, the last costs 6.5B")
		for i = 2, #Economy.rods do
			local ratio = Economy.rods[i].price / math.max(Economy.rods[i - 1].price, 1)
			assert(i == 2 or (ratio >= 1.3 and ratio <= 10), `{Economy.rods[i].id} price step {ratio}`)
			assert(Economy.rods[i].luck > Economy.rods[i - 1].luck, `{Economy.rods[i].id} luck rises`)
			assert(
				Economy.rods[i].train % 5 == 0 and Economy.rods[i].train > Economy.rods[i - 1].train,
				`{Economy.rods[i].id}: a multiple of 5, rising`
			)
		end
		assert(Economy.training.perSecond * Economy.rods[1].train == 1, "new player trains 1 m/s")
		-- shown amounts are clean: second digit 0 or 5 (15K, 20K, 250K)
		local shown = {}
		for _, rod in Economy.rods do
			table.insert(shown, rod.price)
		end
		for _, id in { "pens", "water", "plants", "train" } do
			for _, price in Economy.upgrades[id].prices do
				table.insert(shown, price)
			end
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
end
