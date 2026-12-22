-- Run: lune run tools/lure_income.luau [seed] [rolls per rod]
-- Average quality income multiplier (tag x size x mutation x variant) per catch with the lure roll, against the plain
-- tables, for every rod; then what the paid lures add on the first and last rod.
local process = require("@lune/process")
local Economy = require("../src/shared/Config/Economy")
local Grades = require("../src/shared/Config/Grades")
local LureConfig = require("../src/shared/Config/Lures")
local Mutations = require("../src/shared/Config/Mutations")
local Shines = require("../src/shared/Config/Shines")
local Sizes = require("../src/shared/Config/Sizes")
local Genetics = require("../src/shared/Util/Genetics")
local Lures = require("../src/shared/Util/Lures")

math.randomseed(tonumber(process.args[1]) or 1)
local ROLLS = tonumber(process.args[2]) or 30000
local CAST = 1.5 -- GREAT on average, multiplies the variant chances

-- exact mean of the quality multiplier at one luck: no sampling noise from the rare x100 variants
local function mean(luck: number): number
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
		shine += Genetics.shineChance(Shines, s.id, CAST * luck) * s.incomeMult
	end
	return m * shine
end

local plain = mean(1)
local function measure(name: string, rodLures: { string }, extra: { string })
	local ids = table.clone(rodLures)
	table.move(extra, 1, #extra, #ids + 1, ids)
	local totals, income = {}, {}
	local clamped = 0
	for i = 1, ROLLS do
		totals[i] = Lures.product(Lures.roll(LureConfig.types, ids, math.random))
		local luck = Lures.quality(LureConfig.types, rodLures, totals[i], LureConfig.quality)
		clamped += if luck == LureConfig.quality.min or luck == LureConfig.quality.max then 1 else 0
		income[i] = mean(luck)
	end
	local sum, over100k, low, high = 0, 0, 0, 0
	local order = table.clone(totals)
	table.sort(order)
	local cut1, cut2 = order[ROLLS // 10], order[ROLLS - ROLLS // 10]
	local nLow, nHigh = 0, 0
	for i, v in income do
		sum += v
		over100k += if totals[i] >= 100000 then 1 else 0
		if totals[i] <= cut1 then
			low, nLow = low + v, nLow + 1
		end
		if totals[i] >= cut2 then
			high, nHigh = high + v, nHigh + 1
		end
	end
	print(
		string.format(
			"%-22s typ %.1f med %d top10%% %d best %.0f 100K+ %.1f%% inc %+.2f%% low x%.2f top x%.2f clamp %.2f%%",
			name,
			Lures.typical(LureConfig.types, ids),
			order[ROLLS // 2],
			cut2,
			Lures.best(LureConfig.types, ids),
			over100k / ROLLS * 100,
			(sum / ROLLS / plain - 1) * 100,
			low / nLow / plain,
			high / nHigh / plain,
			clamped / ROLLS * 100
		)
	)
end

print(string.format("plain quality multiplier x%.3f", plain))
for _, rod in Economy.rods do
	measure(rod.id, LureConfig.sets[rod.id], {})
end
local paid = LureConfig.paid
for _, id in { "Twig", "Void" } do
	for _, p in paid do
		measure(`{id} + {p}`, LureConfig.sets[id], { p })
	end
	measure(`{id} + all 3`, LureConfig.sets[id], paid)
end
