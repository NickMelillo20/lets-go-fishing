--!strict
-- Every economy formula. Constants come from Config/Economy.luau and are passed in,
-- so this module stays pure (Lune tests + economy sim). docs/ECONOMY.md documents each.

local Formulas = {}

-- cost(n) = base * growth^n
function Formulas.expCost(base: number, growth: number, level: number): number
	return Formulas.niceRound(base * growth ^ level) -- nice price: 15K, 20K, 250K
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

-- totals[level] = the total bonus at that level (Economy.upgrades.income.totals); level 0 = none
function Formulas.incomeMultiplier(incomeLevel: number, totals: { number }): number
	return 1 + (totals[math.min(incomeLevel, #totals)] or 0)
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
function Formulas.castLuck(zoneFrac: number, depthLuck: number, rodFit: number): number
	return (1 + depthLuck * math.clamp(zoneFrac, 0, 1)) * rodFit
end

-- How well a rod suits a region, floor..1: 1 with the newest rod made for it (or a later one), x step per rod behind.
function Formulas.rodFit(rods: { any }, index: number, region: number, step: number, floor: number): number
	local best = 1
	for i, rod in rods do
		if rod.region <= region then
			best = i
		end
	end
	return math.max(floor, step ^ math.max(0, best - index))
end

-- Reach (m) from the pond region i to the next one (the last region: its own depth).
function Formulas.regionGap(eggs: { any }, i: number): number
	return if eggs[i + 1] then eggs[i + 1].minDepth - eggs[i].minDepth else eggs[i].minDepth
end

-- Reach (m) one catch pays (Economy.catchReach). tier: 0 = the region's most common tier, 1 = its best.
function Formulas.catchReach(cfg: any, gap: number, tier: number, fit: number): number
	return gap * cfg.share * (1 + (cfg.best - 1) * tier) * fit
end

-- 0..1: where a rarity stands among the tiers of a region (0 = its lowest, 1 = its best or not in the region).
function Formulas.tierPlace(rarities: { any }, weights: { [string]: number }, id: string): number
	local n, at = 0, nil
	for _, r in rarities do
		if (weights[r.id] or 0) > 0 then
			n += 1
			at = if r.id == id then n else at
		end
	end
	return if at and n > 1 then (at - 1) / (n - 1) else 1
end

-- Every shown amount is built from 5s and 10s (user call 2026-12-19): under 100 the nearest 5 (never 0), above
-- that the second digit is 0 or 5 and the rest 0: 13,000 -> 15,000. Prices and rewards, never balances.
-- Multiplier of a perk: `factor` while on, else 1 (2x Reach perk).
function Formulas.perkMult(on: boolean?, factor: number): number
	return if on then factor else 1
end

function Formulas.niceRound(n: number): number
	if n <= 0 then
		return 0
	end
	local step = if n < 100 then 5 else 5 * 10 ^ (math.floor(math.log10(n)) - 1)
	return math.max(5, math.floor(n / step + 0.5) * step)
end

-- Coins one fish sells for: `sell.seconds` of its own income, nice-rounded, at least `sell.min`.
function Formulas.sellPrice(incomePerSecond: number, sell: { seconds: number, min: number }): number
	return math.max(sell.min, Formulas.niceRound(incomePerSecond * sell.seconds))
end

-- Fish worth selling. fish = { uid, key (species + variant), income, at, tank }. A fish outside the tank is
-- excess if a better copy of its key exists (ties: the tank copy, then the older, then the lower uid), or if
-- the tank is full and it earns less than every tank fish. Tank fish never are. Returns [uid] = true.
function Formulas.excess(fish: { any }, tankFull: boolean): { [string]: boolean }
	local function better(a: any, b: any): boolean
		if a.income ~= b.income then
			return a.income > b.income
		elseif a.tank ~= b.tank then
			return a.tank
		elseif a.at ~= b.at then
			return a.at < b.at
		end
		return a.uid < b.uid
	end
	local best: { [string]: any } = {}
	local weakest = math.huge
	for _, f in fish do
		if f.tank then
			weakest = math.min(weakest, f.income)
		end
		if best[f.key] == nil or better(f, best[f.key]) then
			best[f.key] = f
		end
	end
	local out = {}
	for _, f in fish do
		if not f.tank and (best[f.key] ~= f or (tankFull and f.income < weakest)) then
			out[f.uid] = true
		end
	end
	return out
end

-- SELL ALL (user call 2026-12-20): fish outside the tank that earn less than the weakest tank fish, when the
-- tank is full; with free slots only such fish that also have a better copy (excess rule 1). Empty tank: none.
function Formulas.sellAll(fish: { any }, tankFull: boolean): { [string]: boolean }
	local weakest = math.huge
	for _, f in fish do
		if f.tank then
			weakest = math.min(weakest, f.income)
		end
	end
	local dupes = Formulas.excess(fish, false)
	local out = {}
	for _, f in fish do
		if not f.tank and weakest < math.huge and f.income < weakest and (tankFull or dupes[f.uid]) then
			out[f.uid] = true
		end
	end
	return out
end

-- Coins a reward pays at `rate` coins/s: coinSeconds of income, at least minCoins, at most maxCoins (so a late
-- claim stays a small lump), plus flat coins; nice-rounded. Game (Progress.rewardCoins) and EconModel share it.
function Formulas.rewardCoins(rate: number, r: any): number
	local scaled = if r.coinSeconds or r.minCoins
		then math.floor(math.max(r.minCoins or 0, rate * (r.coinSeconds or 0)))
		else 0
	return Formulas.niceRound(math.min(r.maxCoins or math.huge, scaled) + (r.coins or 0))
end

-- Bag fish (not in the tank) { uid, income, order }, worst first: lowest income, then lower rarity order, then uid.
local function worstFirst(bag: { any }): { any }
	local sorted = table.clone(bag)
	table.sort(sorted, function(a, b)
		if a.income ~= b.income then
			return a.income < b.income
		elseif a.order ~= b.order then
			return a.order < b.order
		end
		return a.uid < b.uid
	end)
	return sorted
end

-- Uids to sell so a bag holds at most `max` fish: the worst ones (Economy.bag, and saves already over it on load).
function Formulas.bagTrim(bag: { any }, max: number): { string }
	local out = {}
	for i, f in worstFirst(bag) do
		if i > #bag - max then
			break
		end
		table.insert(out, f.uid)
	end
	return out
end

-- A catch { uid, income, order, newEntry } lands in a bag of `bag` fish (the catch not in it). Never stops a catch:
-- over `max`, a new Index entry or a catch that beats the bag's worst fish (more income, then rarer) keeps its place
-- and the worst fish go; else the catch itself is sold. Returns the uids to sell (empty while there is room).
function Formulas.bagOverflow(bag: { any }, catch: any, max: number): { string }
	if #bag + 1 <= max then
		return {}
	end
	local worst = worstFirst(bag)[1]
	if
		worst
		and (
			catch.newEntry
			or catch.income > worst.income
			or (catch.income == worst.income and catch.order > worst.order)
		)
	then
		return Formulas.bagTrim(bag, max - 1)
	end
	return { catch.uid }
end

-- Regions (shallow -> deep, each { minDepth }) a Reach change from `before` to `after` opens, shallow first.
function Formulas.unlockedBy(regions: { any }, before: number, after: number): { any }
	local out = {}
	for _, r in regions do
		if before < r.minDepth and after >= r.minDepth then
			table.insert(out, r)
		end
	end
	return out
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
