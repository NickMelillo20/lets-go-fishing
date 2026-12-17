--!strict
-- Every economy formula. Constants come from Config/Economy.luau and are passed in,
-- so this module stays pure (Lune tests + economy sim). docs/ECONOMY.md documents each.

local Formulas = {}

-- cost(n) = base * growth^n
function Formulas.expCost(base: number, growth: number, level: number): number
	return Formulas.niceRound(base * growth ^ level) -- nice price: 2 sig. figures, last digit 0 or 5
end

-- Price of tank slot level+1 (level 0 = first extra slot = base). Step growth g(n) = earlyGrowth for
-- n <= early, then min(maxGrowth, earlyGrowth + ramp * (n - early)): cheap first slots, then steep.
function Formulas.slotCost(
	level: number,
	p: { base: number, early: number, earlyGrowth: number, ramp: number, maxGrowth: number }
): number
	local cost = p.base
	for n = 1, level do
		cost *= if n <= p.early then p.earlyGrowth else math.min(p.maxGrowth, p.earlyGrowth + p.ramp * (n - p.early))
	end
	return Formulas.niceRound(cost)
end

-- Coins/s of one animal before player-wide multipliers.
-- partBases = speciesBase of the biome each of the 3 parts comes from.
function Formulas.animalIncome(
	partBases: { number },
	rarityMult: number,
	mutationMult: number,
	sizeMult: number
): number
	local sum = 0
	for _, b in partBases do
		sum += b
	end
	-- whole coins/s, at least 1 (a Tiny Common 0.75 still shows and earns 1); callers multiply by the
	-- integer variant mult (Shines.incomeMult), so the final income stays whole
	return math.max(1, math.floor((sum / #partBases) * rarityMult * mutationMult * sizeMult + 0.5))
end

function Formulas.incomeMultiplier(incomeLevel: number, perLevel: number): number
	return 1 + perLevel * incomeLevel
end

-- Coins earned between two timestamps. Clock going backwards earns nothing.
function Formulas.accrued(ratePerSecond: number, fromTime: number, toTime: number): number
	return ratePerSecond * math.max(0, toTime - fromTime)
end

function Formulas.offlineEarnings(
	ratePerSecond: number,
	lastLogout: number,
	now: number,
	offline: { ratio: number, capSeconds: number }
): number
	local elapsed = math.clamp(now - lastLogout, 0, offline.capSeconds)
	return ratePerSecond * offline.ratio * elapsed
end

-- Depth reached by a cast. power 0..1 from the cast meter; weakest cast still reaches minPower of max.
function Formulas.castDepth(maxDepth: number, power: number, minPower: number): number
	return maxDepth * (minPower + (1 - minPower) * math.clamp(power, 0, 1))
end

-- Depth range [lo, hi] inside region `id` of `regions` (shallow -> deep, each { id, minDepth }), or
-- nil when the id is unknown or minDepth > reach. hi stops 0.1 m short of the next region so a cast
-- at hi still lands in this region.
function Formulas.regionRange(regions: { any }, id: string, reach: number): (number?, number?)
	for i, r in regions do
		if r.id == id then
			if r.minDepth > reach then
				return nil, nil
			end
			local nextR = regions[i + 1]
			local hi = if nextR then math.min(nextR.minDepth - 0.1, reach) else reach
			return r.minDepth, math.max(r.minDepth, hi)
		end
	end
	return nil, nil
end

-- Luck for an egg: zoneFrac (0..1) = how far past the zone's start the hook went,
-- times the rod's luck, clamped to [1, cap].
function Formulas.castLuck(zoneFrac: number, depthLuck: number, rodLuck: number, cap: number): number
	return math.clamp((1 + depthLuck * math.clamp(zoneFrac, 0, 1)) * rodLuck, 1, cap)
end

-- Seconds the hook takes to reach `depth` (shown to the player, enforced as cast cooldown).
function Formulas.sinkSeconds(
	depth: number,
	fishing: { sinkBase: number, sinkPerMeter: number, sinkMax: number },
	reelLevel: number,
	reelPerLevel: number
): number
	return math.min(fishing.sinkMax, fishing.sinkBase + depth * fishing.sinkPerMeter) * reelPerLevel ^ reelLevel
end

-- Reward amounts look better ending in 0 or 5: 2 significant figures, last digit 0 or 5.
-- Under 10: whole number; under 100: nearest 5. Rewards only, never prices or balances.
function Formulas.niceRound(n: number): number
	if n < 10 then
		return math.floor(n + 0.5)
	end
	-- nearest 5 under 100; else 2 significant figures (1234 -> 1200), which always ends in 0
	local step = if n < 100 then 5 else 10 ^ (math.floor(math.log10(n)) - 1)
	return math.floor(n / step + 0.5) * step
end

-- Reward of milestone k (k * m.every discoveries): always +m.luckEach luck, plus m.rewards[k] if any.
function Formulas.milestoneReward(k: number, m: any): any
	local out = table.clone(m.rewards[k] or {})
	out.luck = (out.luck or 0) + m.luckEach
	if out.coins then
		out.coins = Formulas.niceRound(out.coins)
	end
	return out
end

-- Discoveries needed for milestone k: every m.every, forever.
function Formulas.milestoneAt(k: number, m: { every: number }): number
	return k * m.every
end

-- `count` items of `pool` (all when nil), a seeded shuffle: the same seed gives the same picks everywhere.
function Formulas.seededPick<T>(pool: { T }, count: number?, seed: number): { T }
	-- Park-Miller LCG (exact in doubles): Lune has no Random, and the client must get the same picks
	local state = math.floor(seed) % 2147483646 + 1
	local function nextInt(n: number): number
		state = state * 48271 % 2147483647
		return state % n + 1
	end
	for _ = 1, 3 do
		nextInt(1)
	end
	local list = table.clone(pool)
	for i = #list, 2, -1 do
		local j = nextInt(i)
		list[i], list[j] = list[j], list[i]
	end
	local out = {}
	for i = 1, math.min(count or #list, #list) do
		out[i] = list[i]
	end
	return out
end

-- Timed server event (Lucky Waters): a window of `duration` s at the start of every `period` s of
-- os.time, so every server agrees without messaging. Returns active, window end, next window start.
function Formulas.eventWindow(now: number, period: number, duration: number): (boolean, number, number)
	local start = now // period * period
	return now < start + duration, start + duration, start + period
end

return Formulas
