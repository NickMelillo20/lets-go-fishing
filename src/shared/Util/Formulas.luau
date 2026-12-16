--!strict
-- Every economy formula. Constants come from Config/Economy.luau and are passed in,
-- so this module stays pure (Lune tests + economy sim). docs/ECONOMY.md documents each.

local Formulas = {}

-- cost(n) = base * growth^n
function Formulas.expCost(base: number, growth: number, level: number): number
	return math.floor(base * growth ^ level)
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
	return (sum / #partBases) * rarityMult * mutationMult * sizeMult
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

-- Fish caught needed for milestone k: every m.every up to m.upTo, then every m.thenEvery.
function Formulas.milestoneAt(k: number, m: { every: number, upTo: number, thenEvery: number }): number
	local early = m.upTo // m.every
	return if k <= early then k * m.every else m.upTo + (k - early) * m.thenEvery
end

return Formulas
