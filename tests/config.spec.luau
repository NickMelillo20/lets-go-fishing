local Rarities = require("../src/shared/Config/Rarities")
local Mutations = require("../src/shared/Config/Mutations")
local Sizes = require("../src/shared/Config/Sizes")
local Species = require("../src/shared/Config/Species")
local Eggs = require("../src/shared/Config/Eggs")
local SpeciesParts = require("../src/shared/Config/SpeciesParts")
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

	test("species: unique ids, parts exist, every species drops from some egg", function()
		local seen, drops = {}, {}
		for _, egg in Eggs do
			for id in egg.species do
				drops[id] = true
			end
		end
		for _, s in Species do
			assert(not seen[s.id], `duplicate species {s.id}`)
			seen[s.id] = true
			for _, part in { s.head, s.body, s.legs } do
				assert(SpeciesParts.species[part], `{s.id}: no SpeciesParts model {part}`)
			end
			assert(drops[s.id], `{s.id} is in no egg`)
		end
	end)
end
