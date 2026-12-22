--!strict
-- Lure rolls (Config/Lures): each lure lands on one face, the total is the product.
-- Pure: no Roblox APIs and no requires. `types` = Config/Lures.types, `ids` = the lures in shown order.

export type Face = { mult: number, weight: number }
export type Lure = { id: string, faces: { Face } }
export type Rolled = { id: string, mult: number }

local Lures = {}

function Lures.get(types: { any }, id: string): any
	for _, t in types do
		if t.id == id then
			return t
		end
	end
	error("unknown lure " .. id)
end

-- Every face with its chance (0..1), in config order: the ODDS table, and what roll() uses.
function Lures.chances(types: { any }, id: string): { { mult: number, chance: number } }
	local faces, sum = Lures.get(types, id).faces, 0
	for _, f in faces do
		sum += f.weight
	end
	local out = {}
	for i, f in faces do
		out[i] = { mult = f.mult, chance = f.weight / sum }
	end
	return out
end

-- rng: uniform in [0, 1)
function Lures.roll(types: { any }, ids: { string }, rng: () -> number): { Rolled }
	local out = {}
	for i, id in ids do
		local chances = Lures.chances(types, id)
		local left, mult = rng(), chances[#chances].mult
		for _, c in chances do
			left -= c.chance
			if left < 0 then
				mult = c.mult
				break
			end
		end
		out[i] = { id = id, mult = mult }
	end
	return out
end

function Lures.product(rolled: { Rolled }): number
	local total = 1
	for _, r in rolled do
		total *= r.mult
	end
	return total
end

-- Every total these lures can roll -> its chance.
function Lures.totals(types: { any }, ids: { string }): { [number]: number }
	local all: { [number]: number } = { [1] = 1 }
	for _, id in ids do
		local chances, next = Lures.chances(types, id), {} :: { [number]: number }
		for total, p in all do
			for _, c in chances do
				next[total * c.mult] = (next[total * c.mult] or 0) + p * c.chance
			end
		end
		all = next
	end
	return all
end

-- Highest total these lures can roll.
function Lures.best(types: { any }, ids: { string }): number
	local total = 1
	for _, id in ids do
		local top = 0
		for _, f in Lures.get(types, id).faces do
			top = math.max(top, f.mult)
		end
		total *= top
	end
	return total
end

-- Middle of the road total (geometric mean): about half of all rolls land above it.
function Lures.typical(types: { any }, ids: { string }): number
	local log = 0
	for _, id in ids do
		for _, c in Lures.chances(types, id) do
			log += c.chance * math.log(c.mult)
		end
	end
	return math.exp(log)
end

-- A total as luck for the quality roll (Genetics.rollQuality). rodIds = the ROD's lures only, without the paid ones.
-- q = Config/Lures.quality.
function Lures.quality(types: { any }, rodIds: { string }, total: number, q: any): number
	return Lures.qualityOf(types, rodIds, q)(total)
end

-- The same for many totals on one rod.
function Lures.qualityOf(types: { any }, rodIds: { string }, q: any): (total: number) -> number
	local average = 1 -- of total ^ exponent over this rod's rolls
	for _, id in rodIds do
		local sum = 0
		for _, c in Lures.chances(types, id) do
			sum += c.chance * c.mult ^ q.exponent
		end
		average *= sum
	end
	local base = q.center * Lures.typical(types, rodIds) ^ q.drift
	return function(total)
		return math.clamp(base * total ^ q.exponent / average, q.min, q.max)
	end
end

return Lures
