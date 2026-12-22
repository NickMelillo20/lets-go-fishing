--!strict
-- Weighted RNG, odds display and egg hatch rolling.
-- Pure: no Roblox APIs and no requires, so Lune tests, the economy sim and the server all share it.
-- Only the server calls rollHatch for real; the client uses chances()/rarityEntries() to show odds,
-- which guarantees displayed odds match the roll.

export type Entry = { id: string, weight: number }
export type Chance = { id: string, chance: number, oneIn: number }
export type PityRule = { id: string, minOrder: number, after: number }

export type HatchInput = {
	speciesWeights: { [string]: number }, -- Config/Eggs species
	speciesRarity: { [string]: string }?, -- species id -> Config/Species rarity; given = species matches the rolled tier
	rarityWeights: { [string]: number },
	rarities: { any }, -- Config/Rarities
	mutations: { any }, -- Config/Mutations
	sizes: { any }, -- Config/Sizes
	luck: number, -- already clamped (Formulas.castLuck)
	pityRules: { PityRule },
	pity: { [string]: number },
	minOrder: number?, -- extra floor on top of pity (e.g. first hatch guaranteed Uncommon+)
	luckyWeights: { [string]: number }?, -- the odds at top luck; nil = luck does nothing
	paidLuck: number?, -- permanent luck charms, see rarityEntries
	rarityEntries: { Entry }?, -- ready-made tier odds (premiumEntries); given = luck, pity and minOrder are not applied
	found: { [string]: any }?, -- species already in the index: the others get more common (indexBoost)
	perFound: number?, -- Economy.fishing.indexBoost
	nextNumber: () -> number, -- uniform in [0, 1)
}

export type HatchResult = {
	species: string,
	rarity: string,
	mutation: string,
	size: string,
	luck: number,
	pityForced: boolean,
	pity: { [string]: number },
}

local Genetics = {}

local function total(entries: { Entry }): number
	local t = 0
	for _, e in entries do
		t += e.weight
	end
	return t
end

function Genetics.validate(entries: { Entry }): (boolean, string?)
	if #entries == 0 then
		return false, "no entries"
	end
	local seen: { [string]: boolean } = {}
	for _, e in entries do
		if seen[e.id] then
			return false, "duplicate id " .. e.id
		end
		seen[e.id] = true
		local w = e.weight
		if type(w) ~= "number" or w ~= w or w < 0 or w == math.huge then
			return false, "bad weight for " .. e.id
		end
	end
	if total(entries) <= 0 then
		return false, "total weight is 0"
	end
	return true, nil
end

-- Normalized chances (0..1) plus one-in-X, in entry order.
function Genetics.chances(entries: { Entry }): { Chance }
	local t = total(entries)
	local out: { Chance } = table.create(#entries)
	for i, e in entries do
		local c = if t > 0 then e.weight / t else 0
		out[i] = { id = e.id, chance = c, oneIn = if c > 0 then 1 / c else math.huge }
	end
	return out
end

-- A chance (0..1) as shown odds, without the % sign: "20", "12.5", and two digits under 1% ("0.02"), so a real
-- chance never reads as 0.
function Genetics.percent(chance: number): string
	local p = chance * 100
	if p > 0 and p < 1 then
		return string.format("%.2g", p)
	end
	return (string.format("%.1f", p):gsub("%.0$", ""))
end

-- The odds of a table as one line: "Legendary 20% · Mythic 10% · Secret 70%" (zero-weight entries are left out).
function Genetics.oddsLine(entries: { Entry }): string
	local parts = {}
	for _, c in Genetics.chances(entries) do
		if c.chance > 0 then
			table.insert(parts, `{c.id} {Genetics.percent(c.chance)}%`)
		end
	end
	return table.concat(parts, " · ")
end

-- roll must be uniform in [0, 1). Zero-weight entries are never picked.
function Genetics.pick(entries: { Entry }, roll: number): string
	assert(roll >= 0 and roll < 1, "roll must be in [0, 1)")
	local target = roll * total(entries)
	local acc = 0
	for _, e in entries do
		acc += e.weight
		if target < acc then
			return e.id
		end
	end
	-- float rounding at the top edge: last entry with weight
	for i = #entries, 1, -1 do
		if entries[i].weight > 0 then
			return entries[i].id
		end
	end
	error("no positive weights")
end

-- { id = weight } map -> entries sorted by id, so the same roll always maps to the same result.
function Genetics.mapEntries(map: { [string]: number }): { Entry }
	local out: { Entry } = {}
	for id, w in map do
		table.insert(out, { id = id, weight = w })
	end
	table.sort(out, function(a, b)
		return a.id < b.id
	end)
	return out
end

-- Rarity entries for an egg after luck. minOrder (from pity) drops lower tiers.
-- `weights` are the odds at luck x1, `lucky` those at the top of the scale (Config/Eggs luckyWeights). Luck moves the
-- odds from one to the other without ever reaching the end, so at every luck x2 luck brings the best tier clearly more
-- often, and a rare fish stays rarer than a common one. No limit on luck: LUCK_DOUBLINGS = 12 is x4096, more than
-- everything in the game stacked together.
-- `paid` = the permanent luck charms (x1.5, x2 or x3): on top of their share of `luck`, the best tier is that many times
-- more common (user 2026-12-22: 25% a cast should become 50%), always under `lucky`.
Genetics.LUCK_DOUBLINGS = 12
Genetics.LUCK_CURVE = 0.75 -- under 1: the first doublings do the most

function Genetics.rarityEntries(
	rarities: { any },
	weights: { [string]: number },
	luck: number,
	minOrder: number?,
	lucky: { [string]: number }?,
	paid: number?
): { Entry }
	local x = math.log(math.max(luck, 1e-6), 2) / Genetics.LUCK_DOUBLINGS
	local u = if lucky then math.min(math.sign(x) * math.abs(x) ^ Genetics.LUCK_CURVE, 1) else 0
	local out: { Entry } = {}
	for _, r in rarities do
		if minOrder == nil or r.order >= minOrder then
			local w = weights[r.id] or 0
			if w > 0 and u ~= 0 then
				w = w ^ (1 - u) * (lucky :: any)[r.id] ^ u
			end
			table.insert(out, { id = r.id, weight = w })
		end
	end
	if lucky and paid and paid > 1 then
		-- how far each tier is on its way to the top-luck odds, against the region's most common tier: 0 to 1
		local common: Entry?, best: Entry?
		for _, e in out do -- `rarities` is common first
			if e.weight > 0 then
				common, best = common or e, e
			end
		end
		if common and best then
			local base = common.weight / lucky[common.id]
			local at = best.weight / (lucky[best.id] * base)
			-- x paid; near the top a share of what is left instead, so every charm still adds something
			local to = math.min(at * paid, 1 - (1 - at) / paid)
			for _, e in out do -- the tiers below rise along, so the order holds
				if e.weight > 0 then
					e.weight = math.max(e.weight, to * lucky[e.id] * base)
				end
			end
		end
	end
	return out
end

-- Tier odds of a premium egg (Prismatic Egg): starts at the top-luck odds (`lucky`) and goes on from there, each
-- tier x luck^PREMIUM more than the one below it. Cut to the region's top `topTiers` tiers and
-- without its most common tier and everything under it. At least `minTiers` tiers stay (fewer only if the region
-- has fewer): where the bulk tier is next to the top (the last region) it stays in.
Genetics.PREMIUM = 0.8

function Genetics.premiumEntries(
	rarities: { any },
	weights: { [string]: number },
	lucky: { [string]: number },
	luck: number,
	topTiers: number,
	minTiers: number
): { Entry }
	local orders: { number } = {} -- the region's tiers, low -> high
	local bulk, bulkWeight = 0, -1
	for _, r in rarities do
		local w = weights[r.id] or 0
		if w > 0 then
			table.insert(orders, r.order)
			if w > bulkWeight then
				bulk, bulkWeight = r.order, w
			end
		end
	end
	table.sort(orders)
	local floor = orders[math.max(1, #orders - topTiers + 1)] or 0
	floor = math.max(floor, bulk + 1)
	floor = math.min(floor, orders[math.max(1, #orders - minTiers + 1)] or 0)
	local out: { Entry } = {}
	for place, order in orders do
		if order >= floor then
			for _, r in rarities do
				if r.order == order then
					table.insert(
						out,
						{ id = r.id, weight = lucky[r.id] * math.max(luck, 1) ^ (Genetics.PREMIUM * place) }
					)
				end
			end
		end
	end
	return out
end

-- Size / tag odds of a premium egg: nothing under x1 income (no Tiny, no Small), everything above x1 gets `luck`.
function Genetics.luckyEntries(entries: { any }, luck: number): { Entry }
	local out: { Entry } = {}
	for _, e in entries do
		if e.incomeMult >= 1 then
			table.insert(out, { id = e.id, weight = e.weight * (if e.incomeMult > 1 then luck else 1) })
		end
	end
	return out
end

-- Size / mutation / tag odds at a quality luck (the lure roll): everything above x1 income gets x luck, the rest stays.
function Genetics.qualityEntries(entries: { any }, luck: number): { Entry }
	local out: { Entry } = {}
	for i, e in entries do
		out[i] = { id = e.id, weight = e.weight * (if e.incomeMult > 1 then luck else 1) }
	end
	return out
end

-- The entries from this id on (every quality table is lowest first); all of them without an id.
function Genetics.atLeast(entries: { any }, id: string?): { any }
	for i, e in entries do
		if e.id == id then
			return table.move(entries, i, #entries, 1, {})
		end
	end
	return entries
end

-- Highest minOrder whose counter hits its threshold on this hatch, or nil.
function Genetics.forcedMinOrder(rules: { PityRule }, counters: { [string]: number }): number?
	local forced: number? = nil
	for _, rule in rules do
		if (counters[rule.id] or 0) + 1 >= rule.after then
			if forced == nil or rule.minOrder > forced then
				forced = rule.minOrder
			end
		end
	end
	return forced
end

function Genetics.nextPity(
	rules: { PityRule },
	counters: { [string]: number },
	resultOrder: number
): { [string]: number }
	local out: { [string]: number } = {}
	for _, rule in rules do
		out[rule.id] = if resultOrder >= rule.minOrder then 0 else (counters[rule.id] or 0) + 1
	end
	return out
end

local function orderOf(rarities: { any }, id: string): number
	for _, r in rarities do
		if r.id == id then
			return r.order
		end
	end
	error("unknown rarity " .. id)
end

-- The fuller a region's index, the more common the fish still missing there: each missing species weighs
-- x(1 + perFound x species found). Works on the tier odds after luck, so luck and the boost multiply.
-- Returns new tier entries and species weights; no change with nothing or everything found.
function Genetics.indexBoost(
	speciesWeights: { [string]: number },
	speciesRarity: { [string]: string },
	entries: { Entry },
	found: { [string]: any },
	perFound: number
): ({ Entry }, { [string]: number })
	local n = 0
	for id in speciesWeights do
		n += if found[id] then 1 else 0
	end
	local boosted, before, after = {}, {}, {}
	for id, w in speciesWeights do
		local tier = speciesRarity[id]
		boosted[id] = if found[id] then w else w * (1 + perFound * n)
		before[tier] = (before[tier] or 0) + w
		after[tier] = (after[tier] or 0) + boosted[id]
	end
	local out = {}
	for _, e in entries do
		local scale = if (before[e.id] or 0) > 0 then after[e.id] / before[e.id] else 1
		table.insert(out, { id = e.id, weight = e.weight * scale })
	end
	return out, boosted
end

function Genetics.rollHatch(input: HatchInput): HatchResult
	local rng = input.nextNumber
	local luck = input.luck
	-- Floors above this egg's best tier are skipped: pity waits (counter keeps growing) for an egg that can pay it.
	local top = 0
	for _, r in input.rarities do
		if (input.rarityWeights[r.id] or 0) > 0 then
			top = math.max(top, r.order)
		end
	end
	local rules = {}
	for _, rule in input.pityRules do
		if rule.minOrder <= top then
			table.insert(rules, rule)
		end
	end
	local pityMin = Genetics.forcedMinOrder(rules, input.pity)
	local minOrder = pityMin
	if input.minOrder and (minOrder == nil or input.minOrder > minOrder) then
		minOrder = math.min(input.minOrder, top)
	end
	local entries = input.rarityEntries
		or Genetics.rarityEntries(
			input.rarities,
			input.rarityWeights,
			luck,
			minOrder,
			input.luckyWeights,
			input.paidLuck
		)
	local pool = input.speciesWeights
	if input.found and input.speciesRarity then
		entries, pool = Genetics.indexBoost(pool, input.speciesRarity, entries, input.found, input.perFound or 0)
	end
	local rarity = Genetics.pick(entries, rng())
	-- Species of the rolled tier; an egg with none at that tier falls back to all its species.
	if input.speciesRarity then
		local tier = {}
		for id, w in pool do
			if input.speciesRarity[id] == rarity then
				tier[id] = w
			end
		end
		if next(tier) ~= nil then
			pool = tier
		end
	end
	local species = Genetics.pick(Genetics.mapEntries(pool), rng())
	local mutation = Genetics.pick(input.mutations, rng())
	local size = Genetics.pick(input.sizes, rng())

	return {
		species = species,
		rarity = rarity,
		mutation = mutation,
		size = size,
		luck = luck,
		pityForced = pityMin ~= nil,
		pity = Genetics.nextPity(input.pityRules, input.pity, orderOf(input.rarities, rarity)),
	}
end

-- The egg's quality roll, independent of the hooked species: variant (rarest first, 1 in oneIn/shineMult),
-- size, mutation and tag (Config/Grades). luck: the luck total (Util/Lures.quality), nil = the plain tables.
-- sure: the lowest tag, size, mutation and variant it can be (Util/Lures.sure).
-- prismaticMult: extra chance for the Prismatic kinds (Christmas Tree).
function Genetics.rollQuality(
	shines: { any },
	mutations: { any },
	sizes: { any },
	grades: { any },
	shineMult: number,
	rng: () -> number,
	luck: number?,
	prismaticMult: number?,
	sure: { [string]: any }?
): { shine: string, size: string, mutation: string, grade: string }
	if luck then
		shineMult *= luck
		mutations = Genetics.qualityEntries(mutations, luck)
		sizes = Genetics.qualityEntries(sizes, luck)
		grades = Genetics.qualityEntries(grades, luck)
	end
	local shine = "None"
	for _, s in shines do
		local mult = shineMult * (if s.indexAs == "Prismatic" then prismaticMult or 1 else 1)
		-- sure.shine: every rarer one missed, so it is this one
		if s.oneIn <= 1 or rng() < mult / s.oneIn or (sure and sure.shine == s.id) then
			shine = s.id
			break
		end
	end
	if sure then
		mutations = Genetics.atLeast(mutations, sure.mutation)
		sizes = Genetics.atLeast(sizes, sure.size)
		grades = Genetics.atLeast(grades, sure.grade)
	end
	return {
		shine = shine,
		size = Genetics.pick(sizes, rng()),
		mutation = Genetics.pick(mutations, rng()),
		grade = Genetics.pick(grades, rng()),
	}
end

-- Chance of this variant or a rarer one (1 for None).
function Genetics.shineOrRarer(shines: { any }, id: string): number
	local missed = 1
	for _, s in shines do
		missed *= if s.oneIn <= 1 then 0 else 1 - 1 / s.oneIn
		if s.id == id then
			break
		end
	end
	return 1 - missed
end

-- Chance of a variant when rollQuality rolls it: rarest first, each one 1 in oneIn / shineMult.
function Genetics.shineChance(shines: { any }, id: string, shineMult: number): number
	local missed = 1
	for _, s in shines do
		local p = if s.oneIn <= 1 then 1 else math.min(1, shineMult / s.oneIn)
		if s.id == id then
			return missed * p
		end
		missed *= 1 - p
	end
	return 1
end

export type OddsTables = {
	tiers: { Entry }?, -- rarity table the species came from; nil = its species does not count
	speciesWeights: { [string]: number },
	speciesRarity: { [string]: string },
	grades: { Entry }, -- lowest first
	mutations: { Entry },
	sizes: { Entry },
	shine: number, -- chance of its variant (shineChance; 1 when it is certain)
}

-- "1 in X" of a fish on the tables given (HatchService passes the ones at x1 luck): how many catches it takes to get
-- this tag or better x this variant or rarer x this mutation or better x this size or larger. What is ordinary (None,
-- Normal size or smaller, the lowest tag) counts as nothing, so a plain common fish stays at about 1 in 3 and a big number means luck.
-- The species counts by its exact chance: every catch has a number to count up to (user 2026-12-22). The numbers the hatch counts through, never falling:
-- { its species, then with each tag up to its own, then with its variant, mutation and size where those are special,
-- and last everything }.
function Genetics.oddsClimb(t: OddsTables, a: any): { number }
	-- this id or better; 1 at or below `plain`
	local function chanceOf(entries: { Entry }, id: string, plain: string): number
		local sum, seen, special = 0, false, false
		for _, c in Genetics.chances(entries) do
			seen = seen or c.id == id
			if c.id == plain and seen then
				return 1
			end
			special = special or c.id == id
			sum += if special then c.chance else 0
		end
		return if special then sum else 1
	end
	local p = 1
	if t.tiers then
		local tier = t.speciesRarity[a.species]
		local tierWeight = 0
		for id, w in t.speciesWeights do
			tierWeight += if t.speciesRarity[id] == tier then w else 0
		end
		for _, c in Genetics.chances(t.tiers) do
			p *= if c.id == tier then c.chance * t.speciesWeights[a.species] / tierWeight else 1
		end
	end
	local out = {}
	local function push(chance: number)
		table.insert(out, math.max(1, math.floor(1 / chance + 0.5)))
	end
	push(p)
	local lowest = (t.grades[1] :: any).id
	for _, g in t.grades do
		push(p * chanceOf(t.grades, g.id, lowest))
		if g.id == a.grade then
			break
		end
	end
	p *= chanceOf(t.grades, a.grade, lowest)
	for _, part in
		{
			{ chance = t.shine, special = a.shine ~= "None" },
			{ chance = chanceOf(t.mutations, a.mutation, "None"), special = a.mutation ~= "None" },
			{ chance = chanceOf(t.sizes, a.size, "Normal"), special = a.size ~= "Normal" },
		}
	do
		if part.special then
			p *= part.chance
			push(p)
		end
	end
	push(p)
	return out
end

return Genetics
