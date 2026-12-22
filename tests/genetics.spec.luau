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
		luckyWeights = Eggs[1].luckyWeights,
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

-- A region's tier chances at this luck, only the tiers it has, low -> high.
local function tierChances(egg: any, luck: number, paid: number?): { any }
	local out = {}
	for _, c in Genetics.chances(Genetics.rarityEntries(Rarities, egg.rarityWeights, luck, nil, egg.luckyWeights, paid)) do
		if c.chance > 0 then
			table.insert(out, c)
		end
	end
	return out
end

local function premium(egg: any, luck: number): { any }
	local cfg = Economy.prismaticEgg
	return Genetics.premiumEntries(Rarities, egg.rarityWeights, egg.luckyWeights, luck, cfg.topTiers, cfg.minTiers)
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

	test("luck: x1 rolls rarityWeights, top luck rolls luckyWeights, nothing past it", function()
		for _, egg in Eggs do
			for luck, want in { [1] = egg.rarityWeights, [4096] = egg.luckyWeights, [1e9] = egg.luckyWeights } do
				for _, e in Genetics.rarityEntries(Rarities, egg.rarityWeights, luck, nil, egg.luckyWeights) do
					assert(math.abs(e.weight - (want[e.id] or 0)) < 1e-6, `{egg.id} {e.id} x{luck}: {e.weight}`)
				end
			end
		end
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
			local base = egg.rarityWeights.Legendary / 100 -- its only Legendary
			assert(math.abs(chance(found, "SeaUnicorn") - base) < 1e-9)
			for _, id in ids do
				found[id] = true
				local c = chance(found, "SeaUnicorn")
				assert(c > last and c < 1 and chance(found, id) > 0)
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

	test(
		"paid luck: x2 doubles the best fish per cast in region 8, and every charm adds something everywhere",
		function()
			local function best(egg, luck: number, paid: number): number
				local top = 0
				for _, c in tierChances(egg, luck, paid) do
					top = if c.chance > 0 then c.chance else top
				end
				return top
			end
			for _, egg in Eggs do
				for _, luck in { 1, 3, 13, 48, 300 } do
					local last = best(egg, luck, 1)
					for _, paid in { 1.5, 2, 3 } do
						local chance = best(egg, luck * paid, paid)
						assert(chance > last, `{egg.id} x{luck}: charm x{paid} adds nothing`)
						last = chance
					end
				end
			end
			-- the user's case: region 8, a normal player's luck there, 8 fish: 25% -> 50%
			local function cast(luck: number, paid: number): number
				return 1 - (1 - best(Eggs[8], luck, paid)) ^ 8
			end
			assert(math.abs(cast(13, 1) - 0.25) < 0.02, `none {cast(13, 1)}`)
			assert(math.abs(cast(26, 2) - 0.5) < 0.03, `x2 {cast(26, 2)}`)
		end
	)

	test("luck: a fish of a rarer tier is never more common than one of a lower tier, at any luck", function()
		for _, egg in Eggs do
			local sum: { [string]: number } = {}
			for id, w in egg.species do
				sum[speciesRarity[id]] = (sum[speciesRarity[id]] or 0) + w
			end
			for step = 0, 163 do -- 41 luck totals x every set of paid charms
				local luck = 0.05 * (4096 / 0.05) ^ (step // 4 / 40)
				local paid = ({ 1, 1.5, 2, 3 })[step % 4 + 1]
				local rarest, below = math.huge, "" -- the least common fish of the tiers so far
				for _, c in tierChances(egg, luck, paid) do
					local low, high = math.huge, 0
					for id, w in egg.species do
						if speciesRarity[id] == c.id then
							local chance = c.chance * w / sum[c.id]
							low, high = math.min(low, chance), math.max(high, chance)
						end
					end
					assert(
						high <= rarest + 1e-9,
						`{egg.id} x{luck} charm x{paid}: {c.id} fish {high} > {below} fish {rarest}`
					)
					rarest, below = low, c.id
				end
			end
		end
	end)

	test("luck: every x2 clearly raises the best tier, in every region", function()
		local function best(egg: any, luck: number): number
			local list = tierChances(egg, luck)
			return list[#list].chance
		end
		for _, egg in Eggs do
			for step = 0, 48 do -- x0.25 to x1024, doubled: up to x2048
				local luck = 2 ^ (step / 4 - 2)
				local gain = best(egg, luck * 2) / best(egg, luck)
				local want = if luck >= 1 and luck <= 16 then 1.13 else 1.08
				assert(gain >= want, `{egg.id} x{luck} -> x{luck * 2}: best tier x{gain}`)
			end
		end
	end)

	test("luck: a tier the region does not have stays at 0, even with pity and a floor above its tiers", function()
		for _, egg in { Eggs[11], Eggs[12], Eggs[16] } do
			local w = egg.rarityWeights
			for _, luck in { 0.2, 3, 5000 } do
				for _, e in Genetics.rarityEntries(Rarities, w, luck, nil, egg.luckyWeights) do
					assert((e.weight > 0) == ((w[e.id] or 0) > 0), `{egg.id} {e.id} x{luck}: {e.weight}`)
				end
				for _ = 1, 700 do
					local i = input(math.random, { epic = 59, legendary = 499 }, luck)
					i.speciesWeights, i.rarityWeights, i.luckyWeights = egg.species, w, egg.luckyWeights
					i.minOrder = 6
					local r = Genetics.rollHatch(i)
					assert(w[r.rarity] > 0 and speciesRarity[r.species] == r.rarity, `{r.species} {r.rarity}`)
				end
			end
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

	test("distribution matches displayed odds, at luck x1 and x30 (200k rolls each)", function()
		math.randomseed(12345)
		local n = 200_000
		for _, luck in { 1, 30 } do
			local counts, species = {}, {}
			for _ = 1, n do
				local r = Genetics.rollHatch(input(math.random, nil, luck))
				counts[r.rarity] = (counts[r.rarity] or 0) + 1
				species[r.species] = (species[r.species] or 0) + 1
				assert(speciesRarity[r.species] == r.rarity, `{r.species} is not {r.rarity}`)
			end
			local shown = {}
			for _, c in tierChances(Eggs[1], luck) do
				shown[c.id] = c.chance
				assert(math.abs((counts[c.id] or 0) / n - c.chance) < 0.005, `x{luck} {c.id}: {counts[c.id]}`)
			end
			assert(species.MooShark == counts.Rare, "the only Rare species")
			-- two Uncommons split their tier by species weight
			local w = Eggs[1].species
			local share = shown.Uncommon * w.Cluckfish / (w.Cluckfish + w.Lionfish)
			assert(math.abs(species.Cluckfish / n - share) < 0.005, `x{luck} Cluckfish {species.Cluckfish / n}`)
		end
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
			local chances = Genetics.chances(premium(egg, cfg.luck))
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
			for _, c in Genetics.chances(premium(e, cfg.luck)) do
				if c.id == id then
					return c.chance
				end
			end
			return 0
		end
		assert(share(1, "Common") == 0 and share(1, "Uncommon") == 0 and share(1, "Legendary") > 0.2)
		assert(share(8, "Epic") == 0 and share(8, "Secret") > 0.5)
		assert(share(16, "Secret") > 0.5 and share(16, "Mythic") > 0.05)
	end)

	test("premiumEntries: more luck never lowers the top tier", function()
		for _, egg in Eggs do
			local last = 0
			for step = 0, 24 do
				local chances = Genetics.chances(premium(egg, 2 ^ (step / 2 - 1)))
				local top = chances[#chances].chance
				assert(top >= last - 1e-12, `{egg.id} step {step}: {top} under {last}`)
				last = top
			end
		end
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
			local line = Genetics.oddsLine(premium(egg, cfg.luck))
			local sum = 0
			for pct in line:gmatch("([%d%.]+)%%") do
				sum += tonumber(pct) :: number
			end
			assert(math.abs(sum - 100) <= 0.2, `region {i}: "{line}" adds up to {sum}`)
		end
	end)

	test("premiumEntries: rollHatch uses them and picks a species of the rolled tier", function()
		local cfg = Economy.prismaticEgg
		local entries = premium(Eggs[1], cfg.luck)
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
			assert(math.abs(sum - 1) < 0.13, `{egg.id}: species chances add up to {sum}`)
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
