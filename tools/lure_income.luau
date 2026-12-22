-- Run: lune run tools/lure_income.luau [other luck, default 2]
-- What luck does, exact (no dice): for every rod the usual total, how often a catch reaches each Config/Lures.sure rule, and
-- the average quality income (tag x size x mutation x variant) against a plain catch at x1. Then the paid lures.
-- other luck = cast grade x depth x boosts, multiplied with the lures.
local process = require("@lune/process")
local Economy = require("../src/shared/Config/Economy")
local Grades = require("../src/shared/Config/Grades")
local LureConfig = require("../src/shared/Config/Lures")
local Mutations = require("../src/shared/Config/Mutations")
local Shines = require("../src/shared/Config/Shines")
local Sizes = require("../src/shared/Config/Sizes")
local Genetics = require("../src/shared/Util/Genetics")
local Lures = require("../src/shared/Util/Lures")

local OTHER = tonumber(process.args[1]) or 2

local function mean(total: number): number
	local luck, sure = Lures.quality(total, LureConfig.quality), Lures.sure(LureConfig.sure, total) or {} :: any
	local m = 1
	for list, id in { [Grades] = sure.grade or "", [Sizes] = sure.size or "", [Mutations] = sure.mutation or "" } :: any do
		local income = {}
		for _, e in list do
			income[e.id] = e.incomeMult
		end
		local sum = 0
		for _, c in Genetics.chances(Genetics.atLeast(Genetics.qualityEntries(list, luck), id)) do
			sum += c.chance * income[c.id]
		end
		m *= sum
	end
	local shine, left = 0, 1
	for _, s in Shines do
		local p = if s.oneIn <= 1 or s.id == sure.shine then 1 else math.min(1, luck / s.oneIn)
		shine += left * p * s.incomeMult
		left *= 1 - p
	end
	return m * shine
end

local plain = mean(1)
local base = 1
local function measure(name: string, ids: { string }, compare: boolean?)
	local income, reach = 0, {}
	for total, p in Lures.totals(LureConfig.types, ids) do
		income += p * mean(total * OTHER)
		for i, rule in LureConfig.sure do
			reach[i] = (reach[i] or 0) + (if total * OTHER >= rule.from then p * 100 else 0)
		end
	end
	local cols = {}
	for i, rule in LureConfig.sure do
		table.insert(cols, string.format("x%d+ %.2f%%", rule.from, reach[i]))
	end
	if not compare then
		base = income
	end
	print(
		string.format(
			"%-20s usual x%d  income x%.2f%s  %s",
			name,
			Lures.median(LureConfig.types, ids),
			income / plain,
			if compare then string.format(" (%+.0f%%)", (income / base - 1) * 100) else "",
			table.concat(cols, "  ")
		)
	)
end

local steps = {}
for _, rule in LureConfig.sure do
	table.insert(steps, string.format("x%d: x%.1f", rule.from, mean(rule.from) / plain))
end
print("income of a catch at a total: " .. table.concat(steps, ", "))
for _, rod in Economy.rods do
	measure(rod.id, LureConfig.sets[rod.id])
end
local paid = LureConfig.paid
for _, id in { "Twig", "Tidecaller", "Void" } do
	measure(id, LureConfig.sets[id])
	for _, extra in { { paid[1] }, { paid[2] }, { paid[3] }, paid } do
		local ids = table.clone(LureConfig.sets[id])
		table.move(extra, 1, #extra, #ids + 1, ids)
		measure(`{id} + {if #extra == 1 then extra[1] else "all 3"}`, ids, true)
	end
end
