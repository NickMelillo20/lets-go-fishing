local Genetics = require("../src/shared/Util/Genetics")
local Rarities = require("../src/shared/Config/Rarities")
local Mutations = require("../src/shared/Config/Mutations")
local Sizes = require("../src/shared/Config/Sizes")
local Grades = require("../src/shared/Config/Grades")
local Eggs = require("../src/shared/Config/Eggs")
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

	test("luck scales only the region's rare tiers (share <= 15%)", function()
		local e = Genetics.rarityEntries(Rarities, Eggs[1].rarityWeights, 2, nil)
		assert(e[1].weight == 68 and e[2].weight == 20 and e[3].weight == 10, `{e[1].weight} {e[2].weight}`)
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
			assert(math.abs(chance(found, "SeaUnicorn") - 0.03) < 1e-9)
			for _, id in ids do
				found[id] = true
				local c = chance(found, "SeaUnicorn")
				assert(c > 0 and c < 1 and chance(found, id) > 0)
				last = c
			end
			assert(math.abs(last - 13.5 / 110.5) < 1e-9, `last missing fish: {last}`)
			found.SeaUnicorn = true
			assert(math.abs(chance(found, "SeaUnicorn") - 0.03) < 1e-9, "a full index is back to normal")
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

	test("luck never lifts a rare tier over the one below it, and never lowers Lost Atlantis' Secrets", function()
		for zone, egg in Eggs do
			for _, luck in { 1, 3, 8, 15, 30, 200 } do
				local below = math.huge
				for _, e in Genetics.rarityEntries(Rarities, egg.rarityWeights, luck, nil) do
					local base = egg.rarityWeights[e.id] or 0
					if base > 0 then
						local top = e.id == "Secret" or e.id == "Mythic" -- a common top tier has its own x2 rule
						assert(e.weight >= base and (top or e.weight <= math.max(base, below)), `{zone} {e.id} x{luck}`)
						below = e.weight
					end
				end
			end
		end
		local last = 0
		for _, luck in { 1, 2, 8, 15, 30 } do
			local sum, secret = 0, 0
			for _, e in Genetics.rarityEntries(Rarities, Eggs[11].rarityWeights, luck, nil) do
				sum += e.weight
				secret += if e.id == "Secret" then e.weight else 0
			end
			assert(secret / sum >= last - 1e-9, `x{luck}: {secret / sum} under {last}`)
			last = secret / sum
		end
	end)

	test("a region without Common still feels luck on its rare tiers", function()
		local w = Eggs[11].rarityWeights -- Lost Atlantis: Epic, Legendary, Mythic, Secret
		assert((w.Common or 0) == 0 and w.Mythic == 14 and w.Secret == 24, "region 11 mix")
		local e = Genetics.rarityEntries(Rarities, w, 3, nil)
		local by = {}
		for _, x in e do
			by[x.id] = x.weight
		end
		assert(by.Common == 0 and by.Epic == 34 and by.Mythic == 28, `{by.Epic} {by.Mythic}`)
		assert(by.Secret == 48, `common top tier: luck capped at x2, got {by.Secret}`)
		-- region 16 is all Mythic and Secret: luck still reaches its Secrets, capped at x2
		local deep = Genetics.rarityEntries(Rarities, Eggs[16].rarityWeights, 3, nil)
		for _, x in deep do
			if x.id == "Secret" then
				assert(x.weight == 96, `Secret {x.weight}`)
			end
		end
		w = Eggs[12].rarityWeights
		-- a hatch there never rolls an empty tier, even with pity and a floor above the region's tiers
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
		assert(math.abs(common - 0.68) < 0.01, `Common {common}`)
		assert(math.abs(rare - 0.05) < 0.005, `Rare {rare}`)
		assert(math.abs((species.MooShark or 0) / n - 0.05) < 0.005, "the only Rare species")
		-- two Uncommons split their tier by species weight (9 : 4)
		assert(math.abs((species.Cluckfish or 0) / n - 0.138) < 0.01 and math.abs(unc - 0.2) < 0.01, `Uncommon {unc}`)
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
			for id, w in egg.rarityWeights do
				if w > 0 then
					tiers += 1
					if w > bulkWeight then
						bulk, bulkWeight = id, w
					end
				end
			end
			local chances = Genetics.chances(
				Genetics.premiumEntries(Rarities, egg.rarityWeights, cfg.luck, cfg.topTiers, cfg.minTiers)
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
					Genetics.premiumEntries(Rarities, e.rarityWeights, cfg.luck, cfg.topTiers, cfg.minTiers)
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
				Genetics.premiumEntries(Rarities, egg.rarityWeights, cfg.luck, cfg.topTiers, cfg.minTiers)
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
		local entries = Genetics.premiumEntries(Rarities, Eggs[1].rarityWeights, cfg.luck, cfg.topTiers, cfg.minTiers)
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

	test("odds: the climb is every roll of that fish, never falls, and ends on the joint odds", function()
		for _, egg in Eggs do
			local tables = {
				tiers = Genetics.rarityEntries(Rarities, egg.rarityWeights, 3, nil),
				speciesWeights = egg.species,
				speciesRarity = speciesRarity,
				grades = Grades,
				mutations = Mutations,
				sizes = Sizes,
				shine = 1,
			}
			local everySpecies = 0
			for id in egg.species do
				tables.shine = Genetics.shineChance(Shines, "None", 1)
				local plain = Genetics.oddsClimb(
					tables,
					{ species = id, grade = "Good", shine = "None", mutation = "None", size = "Normal" }
				)
				assert(#plain == 3, "species, Good, everything")
				everySpecies += 1 / (plain[3] * 0.4 * tables.shine * 0.927 * 0.42)
				tables.shine = Genetics.shineChance(Shines, "Shiny", 1)
				local best = Genetics.oddsClimb(
					tables,
					{ species = id, grade = "Godly", shine = "Shiny", mutation = "Neon", size = "Tiny" }
				)
				assert(#best == 1 + 7 + 3 + 1 and best[#best] == best[#best - 1], "nothing plain is left at the end")
				for i = 2, #best do
					assert(best[i] >= best[i - 1], `{id}: falls at {i}`)
				end
				local expect = plain[3] * 0.4 / 0.005 * Genetics.shineChance(Shines, "None", 1) / tables.shine
				expect *= 0.927 / 0.006 * 0.42 / 0.1
				assert(math.abs(best[#best] / expect - 1) < 0.1, `{id}: {best[#best]} is not {expect}`)
			end
			assert(math.abs(everySpecies - 1) < 0.06, `{egg.id}: species chances add up to {everySpecies}`)
		end
	end)
end
