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
function Genetics.rarityEntries(
	rarities: { any },
	weights: { [string]: number },
	luck: number,
	minOrder: number?
): { Entry }
	local out: { Entry } = {}
	for _, r in rarities do
		if minOrder == nil or r.order >= minOrder then
			local w = weights[r.id] or 0
			if r.luckAffected then
				w *= luck
			end
			table.insert(out, { id = r.id, weight = w })
		end
	end
	return out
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
	local rarity = Genetics.pick(Genetics.rarityEntries(input.rarities, input.rarityWeights, luck, minOrder), rng())
	-- Species of the rolled tier; an egg with none at that tier falls back to all its species.
	local pool = input.speciesWeights
	if input.speciesRarity then
		local tier = {}
		for id, w in input.speciesWeights do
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
-- size, mutation and tag (Config/Grades).
function Genetics.rollQuality(
	shines: { any },
	mutations: { Entry },
	sizes: { Entry },
	grades: { Entry },
	shineMult: number,
	rng: () -> number
): { shine: string, size: string, mutation: string, grade: string }
	local shine = "None"
	for _, s in shines do
		if s.oneIn <= 1 or rng() < shineMult / s.oneIn then
			shine = s.id
			break
		end
	end
	return {
		shine = shine,
		size = Genetics.pick(sizes, rng()),
		mutation = Genetics.pick(mutations, rng()),
		grade = Genetics.pick(grades, rng()),
	}
end

return Genetics
