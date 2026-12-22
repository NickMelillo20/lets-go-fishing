local Genetics = require("../src/shared/Util/Genetics")
local Rarities = require("../src/shared/Config/Rarities")
local Mutations = require("../src/shared/Config/Mutations")
local Sizes = require("../src/shared/Config/Sizes")
local Grades = require("../src/shared/Config/Grades")
local Eggs = require("../src/shared/Config/Eggs")
local PrismaticOdds = require("../src/shared/Config/PrismaticOdds")
local Economy = require("../src/shared/Config/Economy")

local Species = require("../src/shared/Config/Species")
local Shines = require("../src/shared/Config/Shines")

local speciesRarity = {}
for _, sp in Species do
	speciesRarity[sp.id] = sp.rarity
end

local function input(rng: () -> number, pity: { [string]: number }?, luck: number?)
	return {
		speciesWeights = Eggs[1].species,
		speciesRarity = speciesRarity :: { [string]: string }?,
		rarityWeights = Eggs[1].rarityWeights,
		rarities = Rarities,
		mutations = Mutations,
		sizes = Sizes,
		luck = luck or 1,
		pityRules = Economy.pity,
		pity = pity or {},
		minOrder = nil :: number?,
		nextNumber = rng,
	}
end

local function zero()
	return 0
end

return function(test)
	test("pick boundaries", function()
		local e = { { id = "A", weight = 1 }, { id = "Z", weight = 0 }, { id = "B", weight = 3 } }
		assert(Genetics.pick(e, 0) == "A")
		assert(Genetics.pick(e, 0.2499) == "A")
		assert(Genetics.pick(e, 0.25) == "B")
		assert(Genetics.pick(e, 0.999999) == "B")
		assert(not pcall(Genetics.pick, e, 1), "roll 1 must error")
	end)

	test("validate rejects bad tables", function()
		assert(not Genetics.validate({}))
		assert(not Genetics.validate({ { id = "A", weight = 0 } }))
		assert(not Genetics.validate({ { id = "A", weight = -1 }, { id = "B", weight = 2 } }))
		assert(not Genetics.validate({ { id = "A", weight = 0 / 0 } }))
		assert(not Genetics.validate({ { id = "A", weight = 1 }, { id = "A", weight = 1 } }))
	end)

	test("chances normalize and give one-in-X", function()
		local c = Genetics.chances({ { id = "A", weight = 1 }, { id = "B", weight = 3 } })
		assert(math.abs(c[1].chance - 0.25) < 1e-12 and math.abs(c[1].oneIn - 4) < 1e-9)
		assert(math.abs(c[1].chance + c[2].chance - 1) < 1e-12)
	end)

	test("mapEntries is sorted by id", function()
		local e = Genetics.mapEntries({ b = 1, a = 2, c = 3 })
		assert(e[1].id == "a" and e[2].id == "b" and e[3].id == "c")
	end)

	test("luck lifts each tier by at most LUCK_STEP per tier above the region's most common one", function()
		local w, step = Eggs[1].rarityWeights, Genetics.LUCK_STEP
		local e = Genetics.rarityEntries(Rarities, w, 1.5, nil)
		assert(e[1].weight == w.Common and math.abs(e[2].weight - w.Uncommon * step) < 1e-9)
		assert(math.abs(e[3].weight - w.Rare * 1.5) < 1e-9, "low luck counts in full")
		local far = Genetics.rarityEntries(Rarities, w, 1000, nil)
		assert(math.abs(far[5].weight - w.Legendary * step ^ 4) < 1e-9)
		assert(Genetics.rarityEntries(Rarities, w, 0.5, nil)[5].weight == w.Legendary, "luck never hurts")
	end)

	test(
		"index boost: missing fish get more common the more of the region you have, found ones never vanish",
		function()
			local egg, per = Eggs[1], 0.5
			local entries = Genetics.rarityEntries(Rarities, egg.rarityWeights, 1, nil)
			local ids = {}
			for id in egg.species do
				if id ~= "SeaUnicorn" then
					table.insert(ids, id)
				end
			end
			local function chance(found: { [string]: boolean }, id: string): number
				local e, sp = Genetics.indexBoost(egg.species, speciesRarity, entries, found, per)
				local tier = 0
				for other, w in sp do
					tier += if speciesRarity[other] == speciesRarity[id] then w else 0
				end
				for _, c in Genetics.chances(e) do
					if c.id == speciesRarity[id] then
						return c.chance * sp[id] / tier
					end
				end
				return 0
			end
			local found, last = {}, 0
			local base = egg.species.SeaUnicorn / 100
			assert(math.abs(chance(found, "SeaUnicorn") - base) < 1e-9)
			for _, id in ids do
				found[id] = true
				local c = chance(found, "SeaUnicorn")
				assert(c > 0 and c < 1 and chance(found, id) > 0)
				last = c
			end
			assert(math.abs(last - base * 4.5 / (1 + base * 3.5)) < 1e-9, `last missing fish: {last}`)
			found.SeaUnicorn = true
			assert(math.abs(chance(found, "SeaUnicorn") - base) < 1e-9, "a full index is back to normal")
			-- the real roll uses it
			local i = input(math.random)
			found.SeaUnicorn = nil
			i.speciesWeights, i.rarityWeights, i.speciesRarity = egg.species, egg.rarityWeights, speciesRarity
			i.found, i.perFound, i.luck = found, per, 1
			local hits = 0
			for _ = 1, 20000 do
				hits += if Genetics.rollHatch(i).species == "SeaUnicorn" then 1 else 0
			end
			assert(math.abs(hits / 20000 - last) < 0.02, `rolled {hits / 20000}`)
		end
	)

	test("a rarer fish is always rarer, at any luck, and luck never makes the best one rarer", function()
		local income = {}
		for _, sp in Species do
			income[sp.id] = sp.baseIncome
		end
		for zone, egg in Eggs do
			local ids, last = {}, 0
			for id in egg.species do
				table.insert(ids, id)
			end
			table.sort(ids, function(a, b)
				return income[a] < income[b]
			end)
			for _, luck in { 1, 1.5, 3, 8, 30, 1000 } do
				local tier = {}
				for _, c in Genetics.chances(Genetics.rarityEntries(Rarities, egg.rarityWeights, luck, nil)) do
					tier[c.id] = c.chance
				end
				local prev, best = 1, 0
				for _, id in ids do
					local r = speciesRarity[id]
					best = tier[r] * egg.species[id] / egg.rarityWeights[r]
					assert(best < prev, `region {zone} x{luck}: {id} {best} is not rarer than {prev}`)
					prev = best
				end
				assert(best >= last - 1e-9, `region {zone} x{luck}: luck made the best fish rarer`)
				last = best
			end
			assert(last < 0.08, `region {zone}: the best fish at most luck is {last}, not a surprise anymore`)
		end
	end)

	test("a hatch never rolls an empty tier, even with pity and a floor above the region's tiers", function()
		local w = Eggs[12].rarityWeights
		for _ = 1, 2000 do
			local i = input(math.random, { epic = 59, legendary = 499 })
			i.speciesWeights, i.rarityWeights = Eggs[12].species, w
			i.minOrder = 6
			local r = Genetics.rollHatch(i)
			assert((w[r.rarity] or 0) > 0 and speciesRarity[r.species] == r.rarity, `{r.species} {r.rarity}`)
		end
	end)

	test("pity forces Epic+ on hatch 60 and resets", function()
		local r = Genetics.rollHatch(input(zero, { epic = 59, legendary = 59 }))
		assert(r.pityForced and r.rarity == "Epic", r.rarity)
		assert(r.pity.epic == 0 and r.pity.legendary == 60)
	end)

	test("no pity: counters increment; species from egg", function()
		local r = Genetics.rollHatch(input(zero, { epic = 10 }))
		assert(not r.pityForced and r.rarity == "Common")
		assert(r.pity.epic == 11 and r.pity.legendary == 1)
		assert(Eggs[1].species[r.species] ~= nil, r.species)
	end)

	test("pity above the egg's best tier waits instead of crashing", function()
		local i = input(zero, { epic = 0, legendary = 600 })
		i.rarityWeights = { Common = 60, Uncommon = 30, Rare = 10, Epic = 0, Legendary = 0, Mythic = 0, Secret = 0 }
		local r = Genetics.rollHatch(i)
		assert(r.rarity == "Common" and not r.pityForced, r.rarity)
		assert(r.pity.legendary == 601)
	end)

	test("minOrder override floors rarity without counting as pity", function()
		local i = input(zero)
		i.minOrder = 2
		local r = Genetics.rollHatch(i)
		assert(r.rarity == "Uncommon" and not r.pityForced, r.rarity)
	end)

	test("distribution matches displayed odds (200k rolls)", function()
		math.randomseed(12345)
		local counts, species = {}, {}
		local n = 200_000
		for _ = 1, n do
			local r = Genetics.rollHatch(input(math.random))
			counts[r.rarity] = (counts[r.rarity] or 0) + 1
			species[r.species] = (species[r.species] or 0) + 1
			assert(speciesRarity[r.species] == r.rarity, `{r.species} is not {r.rarity}`)
		end
		local common = (counts.Common or 0) / n
		local rare = (counts.Rare or 0) / n
		local unc = (counts.Uncommon or 0) / n
		assert(math.abs(common - 0.71) < 0.01, `Common {common}`)
		assert(math.abs(rare - 0.049) < 0.005, `Rare {rare}`)
		assert(math.abs((species.MooShark or 0) / n - 0.049) < 0.005, "the only Rare species")
		-- two Uncommons split their tier by species weight (10.8 : 7.3)
		assert(math.abs((species.Cluckfish or 0) / n - 0.108) < 0.01 and math.abs(unc - 0.181) < 0.01, `Uncommon {unc}`)
	end)
	test("rollQuality: egg variant odds are independent of species", function()
		math.randomseed(12345) -- seeded so the run is deterministic
		local rng = math.random
		local function rates(mult: number, n: number)
			local c = {}
			for _ = 1, n do
				local q = Genetics.rollQuality(Shines, Mutations, Sizes, Grades, mult, rng)
				assert(q.size and q.mutation and q.grade, "quality has size, mutation and tag")
				c[q.shine] = (c[q.shine] or 0) + 1
			end
			return (c.Shiny or 0) / n, (c.Prismatic or 0) / n
		end
		local shiny, prism = rates(1, 400_000)
		assert(math.abs(shiny - 0.0155) < 0.001, `Shiny {shiny}`) -- 1/64, minus the rarer tiers checked first
		assert(math.abs(prism - 0.001) < 0.0003, `Prismatic {prism}`)
		local shiny2 = rates(2, 400_000)
		assert(math.abs(shiny2 - 0.031) < 0.002, `PERFECT doubles Shiny {shiny2}`)
		local q = Genetics.rollQuality(Shines, Mutations, Sizes, Grades, 1, function()
			return 0.999
		end)
		assert(q.shine == "None", "a high roll is Normal")
	end)
	-- Prismatic Egg (Economy.prismaticEgg): the paid egg never gives a region's bulk tier and the odds printed here
	-- are the ones docs/MONETIZATION.md quotes.
	test("premiumEntries: top tiers only, never the most common tier, at least two tiers", function()
		local cfg = Economy.prismaticEgg
		assert(cfg.bonus == 5 and cfg.luck == 10)
		local order = {}
		for _, r in Rarities do
			order[r.id] = r.order
		end
		for i, egg in Eggs do
			local bulk, bulkWeight, tiers = "", -1, 0
			for id, w in PrismaticOdds[egg.id].rarityWeights do
				if w > 0 then
					tiers += 1
					if w > bulkWeight then
						bulk, bulkWeight = id, w
					end
				end
			end
			local chances = Genetics.chances(
				Genetics.premiumEntries(
					Rarities,
					PrismaticOdds[egg.id].rarityWeights,
					cfg.luck,
					cfg.topTiers,
					cfg.minTiers
				)
			)
			assert(
				#chances >= math.min(cfg.minTiers, tiers) and #chances <= cfg.topTiers,
				`region {i}: {#chances} tiers`
			)
			local sum = 0
			for _, c in chances do
				sum += c.chance
				assert(order[c.id] >= order[bulk], `region {i}: {c.id} is under the bulk tier`)
				assert(c.id ~= bulk or #chances == cfg.minTiers, `region {i}: bulk tier {bulk} kept without need`)
			end
			assert(math.abs(sum - 1) < 1e-9)
		end
		local function share(region: number, id: string): number
			local e = Eggs[region]
			for _, c in
				Genetics.chances(
					Genetics.premiumEntries(
						Rarities,
						PrismaticOdds[e.id].rarityWeights,
						cfg.luck,
						cfg.topTiers,
						cfg.minTiers
					)
				)
			do
				if c.id == id then
					return c.chance
				end
			end
			return 0
		end
		assert(share(1, "Common") == 0 and share(1, "Uncommon") == 0 and share(1, "Legendary") > 0.2)
		assert(share(8, "Epic") == 0 and share(8, "Secret") > 0.5)
		assert(share(16, "Secret") > 0.5 and share(16, "Mythic") > 0.3)
	end)

	test("oddsLine: the shop card's odds are the premium table, in percent, and add up", function()
		assert(Genetics.oddsLine({
			{ id = "Legendary", weight = 2 },
			{ id = "Mythic", weight = 1 },
			{ id = "Gone", weight = 0 },
			{ id = "Secret", weight = 7 },
		}) == "Legendary 20% · Mythic 10% · Secret 70%")
		assert(Genetics.oddsLine({ { id = "A", weight = 1 }, { id = "B", weight = 7 } }) == "A 12.5% · B 87.5%")
		-- a real chance never reads as 0%
		assert(
			Genetics.percent(0.0002) == "0.02" and Genetics.percent(0.0018) == "0.18" and Genetics.percent(1) == "100"
		)
		assert(Genetics.oddsLine({ { id = "A", weight = 9998 }, { id = "B", weight = 2 } }) == "A 100% · B 0.02%")
		local cfg = Economy.prismaticEgg
		for i, egg in Eggs do
			local line = Genetics.oddsLine(
				Genetics.premiumEntries(
					Rarities,
					PrismaticOdds[egg.id].rarityWeights,
					cfg.luck,
					cfg.topTiers,
					cfg.minTiers
				)
			)
			local sum = 0
			for pct in line:gmatch("([%d%.]+)%%") do
				sum += tonumber(pct) :: number
			end
			assert(math.abs(sum - 100) <= 0.2, `region {i}: "{line}" adds up to {sum}`)
		end
	end)

	test("premiumEntries: rollHatch uses them and picks a species of the rolled tier", function()
		local cfg = Economy.prismaticEgg
		local entries = Genetics.premiumEntries(
			Rarities,
			PrismaticOdds[Eggs[1].id].rarityWeights,
			cfg.luck,
			cfg.topTiers,
			cfg.minTiers
		)
		local seed = 0
		local i = input(function()
			seed = (seed * 1103515245 + 12345) % 2147483648
			return seed / 2147483648
		end, { rare = 0 }) :: any
		i.rarityEntries = entries
		for _ = 1, 300 do
			local r = Genetics.rollHatch(i)
			assert(r.rarity ~= "Common" and r.rarity ~= "Uncommon", r.rarity)
			assert(speciesRarity[r.species] == r.rarity)
		end
	end)

	test("luckyEntries: nothing under Normal / Good, better ones x luck", function()
		local sizes = Genetics.luckyEntries(Sizes, 10)
		local got = {}
		for _, c in Genetics.chances(sizes) do
			got[c.id] = c.chance
		end
		assert(got.Tiny == nil and got.Small == nil)
		assert(math.abs(got.Normal - 42 / 352) < 1e-9 and math.abs(got.Gigantic - 20 / 352) < 1e-9)
		local grades = {}
		for _, c in Genetics.chances(Genetics.luckyEntries(Grades, 10)) do
			grades[c.id] = c.chance
		end
		assert(grades.Good < 0.07 and grades.Godly > 0.007)
	end)

	test("odds: variant chances add up to 1", function()
		for _, mult in { 1, 2, 6 } do
			local sum = 0
			for _, s in Shines do
				sum += Genetics.shineChance(Shines, s.id, mult)
			end
			assert(math.abs(sum - 1) < 1e-9, `x{mult}: {sum}`)
		end
		assert(math.abs(Genetics.shineChance(Shines, "Cosmic", 2) - 2 / 25000) < 1e-12)
	end)

	test("odds: a lucky part counts this good or better, a tier table adds the species", function()
		local tables = {
			speciesWeights = Eggs[1].species,
			speciesRarity = speciesRarity,
			grades = Grades,
			mutations = Mutations,
			sizes = Sizes,
			shine = Genetics.shineOrRarer(Shines, "None"),
		} :: any
		local id = next(Eggs[1].species)
		local function climb(grade: string, shine: string, mutation: string, size: string): { number }
			tables.shine = Genetics.shineOrRarer(Shines, shine)
			return Genetics.oddsClimb(
				tables,
				{ species = id, grade = grade, shine = shine, mutation = mutation, size = size }
			)
		end
		for _, size in { "Normal", "Small", "Tiny" } do
			local plain = climb("Good", "None", "None", size)
			assert(plain[#plain] == 1, size)
		end
		assert(#climb("Good", "None", "None", "Normal") == 3, "species, Good, everything")
		local best = climb("Godly", "Shiny", "Neon", "Huge")
		assert(#best == 1 + 7 + 3 + 1 and best[1] == 1)
		for i = 2, #best do
			assert(best[i] >= best[i - 1], `falls at {i}`)
		end
		local expect = 1 / (0.005 * Genetics.shineOrRarer(Shines, "Shiny") * 0.008 * 0.12)
		assert(math.abs(best[#best] / expect - 1) < 0.01, `{best[#best]} is not {expect}`)
		assert(climb("Good", "None", "Golden", "Normal")[4] == 14, "Golden or better is 7.3%")

		for _, egg in Eggs do
			tables.tiers = Genetics.rarityEntries(Rarities, egg.rarityWeights, 3, nil)
			tables.speciesWeights = egg.species
			local sum = 0
			for species in egg.species do
				id = species
				sum += 1 / climb("Good", "None", "None", "Normal")[1]
			end
			assert(math.abs(sum - 1) < 0.1, `{egg.id}: species chances add up to {sum}`)
		end
	end)

	test("quality: what a luck total makes certain is the least it can be", function()
		local sure = { grade = "Insane", size = "Huge", mutation = "Diamond", shine = "Shiny" }
		for _, roll in { 0, 0.3, 0.7, 1 - 2 ^ -53 } do
			local q = Genetics.rollQuality(Shines, Mutations, Sizes, Grades, 1, function()
				return roll
			end, 1, 1, sure)
			assert(q.shine ~= "None" and q.size ~= "Big" and q.mutation ~= "Golden" and q.mutation ~= "None")
			assert((q.grade == "Insane" or q.grade == "Godly") and (q.size == "Huge" or q.size == "Gigantic"))
		end
		assert(#Genetics.atLeast(Sizes, nil) == #Sizes)
	end)
end
