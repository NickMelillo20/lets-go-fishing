local Economy = require("../src/shared/Config/Economy")
local Eggs = require("../src/shared/Config/Eggs")
local Grades = require("../src/shared/Config/Grades")
local LureConfig = require("../src/shared/Config/Lures")
local Mutations = require("../src/shared/Config/Mutations")
local Shines = require("../src/shared/Config/Shines")
local Shop = require("../src/shared/Config/Shop")
local Sizes = require("../src/shared/Config/Sizes")
local Formulas = require("../src/shared/Util/Formulas")
local Genetics = require("../src/shared/Util/Genetics")
local Lures = require("../src/shared/Util/Lures")

local TYPES, Q = LureConfig.types, LureConfig.quality

-- exact average income multiplier of tag x size x mutation x variant at one quality luck
local function quality(luck: number): number
	local m = 1
	for _, list in { Grades, Sizes, Mutations } do
		local sum = 0
		for i, c in Genetics.chances(Genetics.qualityEntries(list, luck)) do
			sum += c.chance * (list[i] :: any).incomeMult
		end
		m *= sum
	end
	local shine = 0
	for _, s in Shines do
		shine += Genetics.shineChance(Shines, s.id, luck) * s.incomeMult
	end
	return m * shine
end

return function(test)
	test("lures: valid faces that add up to 100, each rod lure and each paid lure better than the last", function()
		local last = 0
		for i, t in TYPES do
			local sum = 0
			for j, f in t.faces do
				assert(f.mult >= 1 and f.mult % 1 == 0 and f.weight > 0, t.id)
				assert(j == 1 or f.mult > t.faces[j - 1].mult, `{t.id} faces rise`)
				sum += f.weight
			end
			assert(math.abs(sum - 100) < 1e-9, `{t.id} weights {sum}`)
			local typical = Lures.typical(TYPES, { t.id })
			-- the paid ones are extra slots, ranked among themselves
			assert(i == 7 or typical > last, `{t.id} is not better than the one before`)
			last = typical
			assert(i <= 6 or LureConfig.paid[i - 6] == t.id, "paid lures last, in order")
		end
	end)

	test("lures: every rod has 1 to 8 rod lures, best first, and beats the rod before", function()
		local rank = {}
		for i, t in TYPES do
			rank[t.id] = i
		end
		local n = 0
		for _ in LureConfig.sets do
			n += 1
		end
		assert(n == #Economy.rods, "one set per rod")
		local last = 1
		for _, rod in Economy.rods do
			local set = LureConfig.sets[rod.id]
			assert(#set >= 1 and #set <= 8, rod.id)
			for i, id in set do
				assert(rank[id] <= 6 and (i == 1 or rank[id] <= rank[set[i - 1]]), `{rod.id}: order`)
			end
			local typical = Lures.typical(TYPES, set)
			assert(typical > last, `{rod.id} is not better than the rod before`)
			last = typical
		end
		assert(last > 10000 and last < 1000000, "Void Rod typical total")
	end)

	test("lures: roll follows the face chances, product and best", function()
		local ids = { "Squid", "Jig" }
		local low = Lures.roll(TYPES, ids, function()
			return 0
		end)
		assert(low[1].id == "Squid" and low[1].mult == 2 and low[2].mult == 1 and Lures.product(low) == 2)
		local high = Lures.roll(TYPES, ids, function()
			return 1 - 2 ^ -53
		end)
		assert(Lures.product(high) == Lures.best(TYPES, ids) and Lures.best(TYPES, ids) == 1000 * 1000)
		local at = Lures.roll(TYPES, { "Jig" }, function()
			return 0.39
		end)
		assert(at[1].mult == 2, "38% x1, then x2")
		assert(Lures.product({}) == 1 and not pcall(Lures.chances, TYPES, "Nope"))
	end)

	test("lures: average income stays within 5% of the plain tables and rises with every rod", function()
		local plain, last = quality(1), 0
		for _, rod in Economy.rods do
			local set, mean = LureConfig.sets[rod.id], 0
			for total, p in Lures.totals(TYPES, set) do
				mean += p * quality(Lures.quality(TYPES, set, total, Q))
			end
			mean /= plain
			assert(mean > 0.95 and mean < 1.05, `{rod.id}: income x{mean}`)
			assert(mean > last, `{rod.id}: income x{mean}, the rod before x{last}`)
			last = mean
		end
	end)

	test("lures: any rod can roll 1,000 or more, early ones rarely; the Prismatic Egg's shown odds add up", function()
		for _, rod in Economy.rods do
			local huge, sum = 0, 0
			for total, p in Lures.totals(TYPES, LureConfig.sets[rod.id]) do
				huge += if total >= 1000 then p else 0
				sum += p
			end
			assert(math.abs(sum - 1) < 1e-6 and huge >= 0.0049, `{rod.id}: {huge}`)
			assert(rod.id ~= "Twig" or huge < 0.01, "a jackpot stays rare on the first rod")
		end
	end)

	test("lures: a better roll and each paid lure mean better quality", function()
		local set = LureConfig.sets.Twig
		assert(Lures.quality(TYPES, set, 4, Q) > 1.5 * Lures.quality(TYPES, set, 1, Q))
		assert(quality(2) > quality(1) and quality(1) > quality(0.5))
		local last = 0
		for _, id in LureConfig.paid do
			local gain = Lures.typical(TYPES, { id })
			assert(gain > last)
			last = gain
		end
		-- the plain tables come out unchanged at luck 1
		for i, e in Genetics.qualityEntries(Sizes, 1) do
			assert(e.weight == Sizes[i].weight)
		end
	end)

	test("shop: lure upgrades are paid random perks of the paid lures, price rises", function()
		local found, last = 0, 0
		for _, item in Shop.robux do
			if item.perk and table.find(LureConfig.paid, item.perk) then
				found += 1
				assert(item.perk == LureConfig.paid[found] and item.paidRandom and not item.limited, item.id)
				assert((item.robux :: number) > last)
				last = item.robux :: number
			end
		end
		assert(found == 3)
	end)

	test("shop: a Reach pack never shrinks as Reach grows and never opens more than one region", function()
		local packs = 0
		for _, item in Shop.robux do
			local r = item.reach
			if r then
				packs += 1
				local reach, last = 0, 0
				while reach < 2e8 do
					local gain = math.max(r.floor, Formulas.niceRound(reach * r.share)) -- Progress.reachPack
					assert(gain >= last, `{item.id} shrinks at {reach}`)
					last = gain
					assert(#Formulas.unlockedBy(Eggs, reach, reach + gain) <= 1, `{item.id} skips a region at {reach}`)
					reach = math.floor(math.max(reach + 1, reach * 1.0007))
				end
				for i = 2, #Eggs do -- the worst spot: just short of the next region
					local just = Eggs[i].minDepth - 0.01
					local gain = math.max(r.floor, Formulas.niceRound(just * r.share))
					assert(#Formulas.unlockedBy(Eggs, just, just + gain) <= 1, `{item.id} skips a region at {just}`)
				end
			end
		end
		assert(packs == 3)
	end)
end
