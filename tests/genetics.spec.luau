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

	test("luck scales only luck-affected tiers", function()
		local e = Genetics.rarityEntries(Rarities, Eggs[1].rarityWeights, 2, nil)
		assert(e[1].weight == 66.9 and e[3].weight == 18, `{e[1].weight} {e[3].weight}`)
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
		assert(math.abs(common - 0.68) < 0.01, `Common {common}`)
		assert(math.abs(rare - 0.09) < 0.01, `Rare {rare}`)
		assert(math.abs((species.Cluckfish or 0) / n - 0.09) < 0.01, "the only Rare species")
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
end
