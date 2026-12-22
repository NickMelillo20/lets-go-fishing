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
		assert(last > 20 and last < 100, "Void Rod typical total")
		assert(Lures.median(TYPES, LureConfig.sets.Twig) == 1, "a new player starts at x1 luck")
		assert(Lures.median(TYPES, LureConfig.sets.Void) >= 20)
	end)

	test("lures: roll follows the face chances, product and best", function()
		local ids = { "Squid", "Jig" }
		local low = Lures.roll(TYPES, ids, function()
			return 0
		end)
		assert(low[1].id == "Squid" and low[1].mult == 1 and low[2].mult == 1 and Lures.product(low) == 1)
		local high = Lures.roll(TYPES, ids, function()
			return 1 - 2 ^ -53
		end)
		assert(Lures.product(high) == Lures.best(TYPES, ids) and Lures.best(TYPES, ids) == 1000 * 1000)
		local at = Lures.roll(TYPES, { "Jig" }, function()
			return 0.85
		end)
		assert(at[1].mult == 2, "84% x1, then x2")
		assert(Lures.product({}) == 1 and not pcall(Lures.chances, TYPES, "Nope"))
	end)

	test("lures: more luck is always worth more, the same on every rod, and big totals make things certain", function()
		local ids = { grade = {}, size = {}, mutation = {}, shine = {} } :: any
		for key, list in { grade = Grades, size = Sizes, mutation = Mutations, shine = Shines } :: any do
			for i, e in list do
				ids[key][e.id] = if key == "shine" then #list - i else i
			end
		end
		local last, before = 0, {} :: any
		for _, rule in LureConfig.sure do
			assert(rule.from > last and #rule.text <= 28, rule.text)
			last = rule.from
			for key, rank in ids do
				if rule[key] then
					assert(rank[rule[key]] and rank[rule[key]] > (before[key] or 0), `x{rule.from}: {key}`)
					before[key] = rank[rule[key]]
				end
			end
		end
		assert(Lures.sure(LureConfig.sure, 9) == nil)
		local big = Lures.sure(LureConfig.sure, 1000) :: any
		assert(
			big.mutation == "Diamond" and big.size == "Big" and big.shine == nil and big.text == LureConfig.sure[4].text
		)
		assert(LureConfig.sure[1].mutation == nil and LureConfig.sure[1].grade == "Super", "the rules stay as they are")
		local worth = 0
		for _, total in { 1, 3, 10, 100, 1000, 100000 } do
			local now = quality(Lures.quality(total, Q))
			assert(now > worth, `x{total}`)
			worth = now
		end
	end)

	test("lures: any rod can roll 1,000 or more, early ones rarely; the Prismatic Egg's shown odds add up", function()
		for _, rod in Economy.rods do
			local huge, sum = 0, 0
			for total, p in Lures.totals(TYPES, LureConfig.sets[rod.id]) do
				huge += if total >= 1000 then p else 0
				sum += p
			end
			assert(math.abs(sum - 1) < 1e-6 and huge >= 0.0019, `{rod.id}: {huge}`)
			assert(rod.id ~= "Twig" or huge < 0.01, "a jackpot stays rare on the first rod")
		end
	end)

	test("lures: a better roll and each paid lure mean better quality", function()
		assert(Lures.quality(4, Q) > 1.5 * Lures.quality(1, Q))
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
