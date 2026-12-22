-- Shared player model for tools/simulate_economy.luau and tools/playtest_bot.luau.
-- One free-to-play player against the real config, formulas and RNG (Genetics.rollHatch / rollQuality), one tick = 1 s.
-- Uses the global math.random: seed it before EconModel.new, and keep the order of random calls here unchanged, or
-- simulate_economy stops matching its earlier runs for the same seed.
--
-- local m = EconModel.new({ swimmers = 8, grade = 1.5, ... })
-- m.on = function(kind, info) end        -- optional event hook (claim, cast, place, sell, buy, index, region_*, ...)
-- each tick: m.accrue(t); m.claimRewards(t); then m.train(t) or m.cast(); m.updateRegions(); buy with m.buy(name)
--
-- Simplifications (same as the economy sim): the catch is applied when the cast starts; pond pop-ups, the hourly lake
-- item, Super Lucky Cast tokens, charms and Robux are not modelled; Lucky Waters and boosts are.

local Economy = require("../src/shared/Config/Economy")
local Eggs = require("../src/shared/Config/Eggs")
local Species = require("../src/shared/Config/Species")
local Rarities = require("../src/shared/Config/Rarities")
local Shines = require("../src/shared/Config/Shines")
local Mutations = require("../src/shared/Config/Mutations")
local Sizes = require("../src/shared/Config/Sizes")
local Grades = require("../src/shared/Config/Grades")
local LureConfig = require("../src/shared/Config/Lures")
local Aquarium = require("../src/shared/Config/Aquarium")
local Quests = require("../src/shared/Config/Quests")
local Formulas = require("../src/shared/Util/Formulas")
local Genetics = require("../src/shared/Util/Genetics")
local Lures = require("../src/shared/Util/Lures")

local EconModel = {}

EconModel.REEL_UP = 0.6 -- matches FishingService
EconModel.UPGRADES = { "rod", "reel", "pens", "income", "train", "water", "plants", "polish" }

local function byId(list)
	local m = {}
	for _, e in list do
		m[e.id] = e
	end
	return m
end
local rarityById, mutationById, sizeById, speciesById = byId(Rarities), byId(Mutations), byId(Sizes), byId(Species)
local shineById, gradeById = byId(Shines), byId(Grades)
EconModel.speciesById, EconModel.rarityById = speciesById, rarityById

local speciesRarity = {}
for _, sp in Species do
	speciesRarity[sp.id] = sp.rarity
end

local function count(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
EconModel.count = count

local function eggIndexAt(depth)
	local idx = 1
	for i, egg in Eggs do
		if depth >= egg.minDepth then
			idx = i
		end
	end
	return idx
end
EconModel.eggIndexAt = eggIndexAt

-- Chance (0..1) that one fish of this egg at this luck is this species: tier chance x species share of its tier.
function EconModel.chance(egg, speciesId: string, luck: number): number
	local entries = Genetics.rarityEntries(Rarities, egg.rarityWeights, luck, nil, egg.luckyWeights)
	local total, tierW = 0, 0
	local rarity = speciesRarity[speciesId]
	for _, e in entries do
		total += e.weight
		if e.id == rarity then
			tierW = e.weight
		end
	end
	local spTotal = 0
	for id, w in egg.species do
		if speciesRarity[id] == rarity then
			spTotal += w
		end
	end
	if total <= 0 or spTotal <= 0 then
		return 0
	end
	return tierW / total * egg.species[speciesId] / spTotal
end

-- opts: swimmers (fish seen per cast), grade (timing meter mult), castOverhead (s), backfillEvery (casts)
function EconModel.new(opts)
	local o = opts or {}
	local m = {}
	m.swimmers = o.swimmers or 8
	m.grade = o.grade or 1.5
	m.castOverhead = o.castOverhead or 14
	m.backfillEvery = o.backfillEvery or 4
	m.sellMode = o.sellMode or "instant" -- instant: excess sold at once; keep: kept in the bag until sellBag(); never
	m.on = nil :: any

	m.boost = { luck = 600, coins = 0, reach = 0, reach3 = 0 } -- s until each 2x / 3x ends; day 1 gives 10 min luck
	m.entries, m.found = {}, 0 -- Index entries (species x variant)
	m.shinyFinds, m.bestIncome = 0, 0
	m.rarityCount = {} -- rarity order -> catches of at least that rarity
	m.claimed = {} -- achievement id -> true
	m.luckyPhase = math.random(0, 599) -- when the first Lucky Waters starts
	local s = {
		coins = 0,
		pens = {} :: { number }, -- incomes, sorted descending
		bag = {} :: { number }, -- excess fish incomes kept (sellMode keep / never)
		levels = { rod = 0, reel = 0, pens = 0, income = 0, train = 0, water = 0, plants = 0, polish = 0 },
		reach = Economy.training.startReach,
		pity = {},
		hatches = 0,
		nextCast = 25,
		best = 1,
		bestEgg = 1,
		species = {} :: { [string]: boolean },
		t = 0,
		earned = 0, -- lifetime coins (income + sales)
		sold = 0, -- coins from selling fish
		soldCount = 0,
		trainSeconds = 0,
		rewardReach = 0, -- flat Reach from rewards
		catchReach = 0, -- Reach from catches
		achLuck = 0, -- permanent luck from claimed achievements
	}
	m.s = s

	-- region index -> { left = species under the bonus tier not yet found, secrets = set of its best tier (Secret or Divine), done = bool }
	m.regions = {}
	for i, egg in Eggs do
		local r = { left = {}, secrets = {}, done = false, secretFound = false }
		local bonusTier = nil -- AnimalStats.bonusTier
		for _, tier in { "Secret", "Divine" } do
			bonusTier = if (egg.rarityWeights[tier] or 0) > 0 then tier else bonusTier
		end
		for id in egg.species do
			if speciesById[id].rarity == bonusTier then
				r.secrets[id] = true
			else
				r.left[id] = true
			end
		end
		m.regions[i] = r
	end
	m.regionDoneAt = {} -- region index -> seconds when completed
	m.opened = {} -- region index -> seconds when Reach passed its depth
	m.firstSeen = {} -- egg id -> seconds when first caught
	m.paid = {} -- milestone k -> true
	m.periods = {
		{
			kind = "daily",
			pool = Quests.daily,
			count = Quests.dailyCount,
			seconds = 86400,
			seed = math.random(1, 100000),
		},
		{
			kind = "weekly",
			pool = Quests.weekly,
			count = Quests.weeklyCount,
			seconds = 7 * 86400,
			seed = 1e6 + math.random(1, 100000),
		},
	}

	local function emit(kind, info)
		if m.on then
			m.on(kind, info or {})
		end
	end

	function m.regionBonus()
		local b = 0
		for _, r in m.regions do
			if r.done then
				b += Aquarium.regionBonus.complete + (if r.secretFound then Aquarium.regionBonus.secret else 0)
			end
		end
		return b
	end

	function m.penCap()
		return Economy.startingPens + s.levels.pens
	end

	function m.incomePerSecond()
		local t = 0
		for _, v in s.pens do
			t += v
		end
		return t
			* Formulas.incomeMultiplier(s.levels.income, Economy.upgrades.income.totals)
			* (1 + Aquarium.water[s.levels.water + 1].coins + m.regionBonus())
	end

	function m.upgradeCost(name)
		local u = Economy.upgrades[name]
		if s.levels[name] >= u.maxLevel then
			return math.huge
		end
		if name == "rod" then
			return Economy.rods[s.levels.rod + 2].price
		elseif name == "train" then
			return Economy.pond[s.levels.train + 2].price
		end
		if u.prices then
			return u.prices[s.levels[name] + 1]
		end
		return Formulas.niceRound(Formulas.expCost(u.base, u.growth, s.levels[name]))
	end

	local function sell(income, why)
		local v = Formulas.sellPrice(income, Economy.sell)
		s.coins += v
		s.earned += v
		s.sold += v
		s.soldCount += 1
		emit("sell", { income = income, price = v, why = why })
		return v
	end

	local function sortPens()
		table.sort(s.pens, function(a, b)
			return a > b
		end)
	end

	-- Fills free tank slots with the best bag fish (after a slot buy).
	local function fillFromBag()
		table.sort(s.bag, function(a, b)
			return a > b
		end)
		while #s.pens < m.penCap() and #s.bag > 0 do
			local v = table.remove(s.bag, 1)
			table.insert(s.pens, v)
			emit("place", { income = v, action = "from_bag" })
		end
		sortPens()
	end

	local function excess(income, why)
		if m.sellMode == "instant" then
			sell(income, why)
		else
			table.insert(s.bag, income)
			emit("bag", { income = income, why = why })
		end
	end

	-- Puts the animal in the tank if it beats the worst one; whatever does not fit is sold (or bagged).
	function m.place(income)
		if #s.pens < m.penCap() then
			table.insert(s.pens, income)
			emit("place", { income = income, action = "placed" })
		elseif income > s.pens[#s.pens] then
			local out = s.pens[#s.pens]
			s.pens[#s.pens] = income
			emit("place", { income = income, action = "replaced", out = out })
			excess(out, "pushed_out")
		else
			excess(income, "excess")
		end
		sortPens()
	end

	-- Sells every bag fish (SellExcess). Returns count, coins.
	function m.sellBag()
		local n, coins = 0, 0
		for _, v in s.bag do
			coins += sell(v, "bulk")
			n += 1
		end
		s.bag = {}
		return n, coins
	end

	function m.buy(name)
		local cost = m.upgradeCost(name)
		assert(cost < math.huge and s.coins >= cost, "cannot buy " .. name)
		s.coins -= cost
		s.levels[name] += 1
		if name == "pens" and #s.bag > 0 then
			fillFromBag()
		end
		emit("buy", { name = name, level = s.levels[name], cost = cost })
		return cost
	end

	function m.rodFit(region)
		return Formulas.rodFit(Economy.rods, s.levels.rod + 1, region, Economy.rodStep, Economy.rodFloor)
	end

	function m.reachBoost()
		return (if m.boost.reach3 > s.t then 3 elseif m.boost.reach > s.t then 2 else 1)
			* (1 + Aquarium.plants[s.levels.plants + 1].reach)
			* (1 + Economy.upgrades.reel.reach * s.levels.reel)
	end

	function m.castLuck(depth, eggIndex)
		local f = Economy.fishing
		local egg = Eggs[eggIndex]
		local nextDepth = if Eggs[eggIndex + 1] then Eggs[eggIndex + 1].minDepth else egg.minDepth * 2
		local frac = (depth - egg.minDepth) / (nextDepth - egg.minDepth)
		local luck = Formulas.castLuck(frac, f.depthLuck, m.rodFit(eggIndex))
			* (o.passLuck or 1)
			* (1 + Aquarium.plants[s.levels.plants + 1].luck)
			* (1 + (m.found // Economy.milestones.every) * Economy.milestones.luckEach + s.achLuck)
		if m.boost.luck > s.t then
			luck *= 2
		end
		if (s.t + m.luckyPhase) % Economy.events.lucky.period < Economy.events.lucky.duration then
			luck *= Economy.events.lucky.luck
		end
		return luck
	end

	-- One cast: rolls `swimmers` fish, picks one, hatches and places it. Returns the seconds the cast takes.
	-- c: { swimmers?, grade?, pick? = "best" | "collector" | "random" }. best = highest income (an unfound one on a
	-- backfill cast), collector = an unfound one on every cast, random = any of the fish seen.
	function m.cast(c)
		c = c or {}
		local swimmers = c.swimmers or m.swimmers
		local grade = c.grade or m.grade
		local pick = c.pick or "best"
		local f = Economy.fishing
		local depth = s.reach
		local eggIndex = eggIndexAt(depth)
		s.bestEgg = math.max(s.bestEgg, eggIndex)
		local backfill = false
		if s.hatches % m.backfillEvery == 0 then
			-- the deepest region counts too, or the last region never completes (its Commons never out-earn the rest)
			for j = 1, eggIndex do
				if not m.regions[j].done then
					depth = if j < eggIndex then Eggs[j + 1].minDepth - 0.1 else depth
					eggIndex = j
					backfill = true
					break
				end
			end
		end
		local egg = Eggs[eggIndex]
		local luck = m.castLuck(depth, eggIndex)
		local preLuck = luck
		luck *= grade
		local preferNew = backfill or pick == "collector"
		local r
		local seen = {}
		for i = 1, swimmers do
			local cand = Genetics.rollHatch({
				speciesWeights = egg.species,
				speciesRarity = speciesRarity,
				rarityWeights = egg.rarityWeights,
				luckyWeights = egg.luckyWeights,
				rarities = Rarities,
				mutations = Mutations,
				sizes = Sizes,
				luck = luck,
				paidLuck = o.passLuck,
				pityRules = Economy.pity,
				pity = if i == 1 then s.pity else {},
				minOrder = if s.hatches == 0 and i == 1 then 2 else nil,
				found = s.species,
				perFound = Economy.fishing.indexBoost,
				nextNumber = math.random,
			})
			table.insert(seen, cand)
			local left = m.regions[eggIndex].left
			local cNew, rNew =
				preferNew and left[cand.species] ~= nil, r ~= nil and preferNew and left[r.species] ~= nil
			if
				r == nil
				or (cNew and not rNew)
				or (cNew == rNew and speciesById[cand.species].baseIncome > speciesById[r.species].baseIncome)
			then
				r = cand
			end
		end
		if pick == "random" then
			r = seen[math.random(1, #seen)]
		end
		r.pity = Genetics.nextPity(Economy.pity, s.pity, rarityById[r.rarity].order)
		local rodLures = LureConfig.sets[Economy.rods[s.levels.rod + 1].id]
		local total = Lures.product(Lures.roll(LureConfig.types, rodLures, math.random))
		total *= luck -- Progress.luckPieces, the cast grade and the rod fit included
		local q = Genetics.rollQuality(
			Shines,
			Mutations,
			Sizes,
			Grades,
			1 + Economy.upgrades.polish.perLevel * s.levels.polish,
			math.random,
			Lures.quality(total, LureConfig.quality),
			1 + Economy.upgrades.polish.prismatic * s.levels.polish,
			Lures.sure(LureConfig.sure, total)
		)
		if m.shinyFinds == 0 and q.shine == "None" and s.hatches + 1 >= Economy.firstShiny.sure then
			q.shine = "Shiny"
		end
		r.mutation, r.size = q.mutation, q.size
		local as = shineById[q.shine].indexAs
		if as ~= "None" then
			m.shinyFinds += 1
		end
		if as == "None" then
			s.species[r.species] = true
		end
		local key = r.species .. as
		local newEntry = false
		if not m.entries[key] then
			m.entries[key] = true
			m.found += 1
			newEntry = true
		end
		local ord = rarityById[r.rarity].order
		for o = 1, ord do
			m.rarityCount[o] = (m.rarityCount[o] or 0) + 1
		end
		s.pity = r.pity
		s.hatches += 1
		local reg = m.regions[eggIndex]
		local wasSecret = reg.done and reg.secretFound
		if as == "None" then
			reg.left[r.species] = nil
		end
		local isSecret = reg.secrets[r.species] == true -- the first Secret of a region pays its award (HatchService)
		local secretNow = isSecret and not reg.secretFound
		reg.secretFound = reg.secretFound or isSecret
		local rb = Aquarium.regionBonus :: any -- flat Reach for completing a region / its Secret (HatchService)
		local gain = 0
		local completed = false
		if not reg.done and next(reg.left) == nil then
			reg.done = true
			m.regionDoneAt[eggIndex] = s.t
			gain += rb.completeReach or 0
			completed = true
		end
		if reg.done and reg.secretFound and not wasSecret then
			gain += rb.secretReach or 0
		end
		if gain > 0 then
			local gap = Formulas.regionGap(Eggs, eggIndexAt(s.reach))
			gain = math.max(gain, Formulas.niceRound(rb.gap * gap))
		end
		s.reach += gain
		s.rewardReach += gain
		local caught = Formulas.catchReach(
			Economy.catchReach,
			Formulas.regionGap(Eggs, eggIndex),
			Formulas.tierPlace(Rarities, egg.rarityWeights, r.rarity),
			m.rodFit(eggIndex)
		) * m.reachBoost()
		s.reach += caught
		s.catchReach += caught
		s.best = math.max(s.best, rarityById[r.rarity].order)
		local income = Formulas.animalIncome(
			{ speciesById[r.species].baseIncome },
			rarityById[r.rarity].incomeMult,
			mutationById[r.mutation].incomeMult,
			sizeById[r.size].incomeMult * gradeById[q.grade].incomeMult
		) * shineById[q.shine].incomeMult // 1
		emit("catch", {
			species = r.species,
			rarity = r.rarity,
			region = eggIndex,
			backfill = backfill,
			luck = luck,
			preLuck = preLuck,
			chance = EconModel.chance(egg, r.species, luck),
			baseChance = EconModel.chance(egg, r.species, 1),
			size = q.size,
			mutation = q.mutation,
			shine = q.shine,
			indexAs = as,
			grade = q.grade,
			income = income,
			swimmers = swimmers,
			pityForced = r.pityForced,
		})
		if newEntry then
			emit("index", { species = r.species, variant = if as == "None" then "Normal" else as, found = m.found })
		end
		if secretNow then
			emit("secret", { region = eggIndex, species = r.species })
		end
		if completed then
			emit("region_complete", { region = eggIndex, reach = rb.completeReach or 0, at0 = s.reach })
		end
		m.place(income)
		local gap = f.swim.gap * Economy.upgrades.reel.perLevel ^ s.levels.reel
		return m.castOverhead
			+ f.swim.burst * f.swim.burstGap
			+ math.max(0, swimmers - f.swim.burst) * gap
			+ EconModel.REEL_UP
	end

	-- Income for this second (x2 while the coin boost runs). Returns what was added.
	function m.accrue(t)
		s.t = t
		local inc = m.incomePerSecond()
		m.bestIncome = math.max(m.bestIncome, inc)
		if m.boost.coins > t then
			inc *= 2
		end
		s.coins += inc
		s.earned += inc
		return inc
	end

	-- one reward of any kind (quest, achievement, milestone, playtime gift). kind / id are for the event hook only.
	function m.claim(r, kind, id)
		local coins = Formulas.rewardCoins(m.incomePerSecond(), r) -- the game's own rule (maxCoins cap included)
		s.coins += coins
		s.earned += coins
		local at0 = s.reach
		local reach = math.max(
			r.reach or 0,
			if r.gap then Formulas.niceRound(r.gap * Formulas.regionGap(Eggs, eggIndexAt(s.reach))) else 0
		)
		s.reach += reach
		s.rewardReach += reach
		s.achLuck += r.luck or 0
		for bid, n in r.boost or {} do
			if m.boost[bid] then -- superCast tokens are not modelled
				m.boost[bid] = math.max(m.boost[bid], s.t) + n
			end
		end
		emit(
			"claim",
			{ reward = r, kind = kind, id = id or r.id or r.at or "milestone", coins = coins, reach = reach, at0 = at0 }
		)
		return coins
	end

	function m.stats(t)
		local regionsDone = 0
		for _, r in m.regions do
			regionsDone += if r.done then 1 else 0
		end
		return {
			hatches = s.hatches,
			casts = s.hatches,
			reach = s.reach,
			bestDepth = Eggs[s.bestEgg].minDepth,
			bestIncome = m.bestIncome,
			capacityUpgrades = s.levels.pens,
			aquariumUpgrades = s.levels.water + s.levels.plants,
			regionsCompleted = regionsDone,
			rareHatches = m.rarityCount[3] or 0,
			epicHatches = m.rarityCount[4] or 0,
			legendaryHatches = m.rarityCount[5] or 0,
			mythicHatches = m.rarityCount[6] or 0,
			secretFinds = m.rarityCount[7] or 0,
			discoveries = m.found,
			coinsEarned = s.earned,
			shinyFinds = m.shinyFinds,
			trainSeconds = s.trainSeconds,
			playSeconds = t,
		}
	end

	-- Claims every reward reached (Quests, Economy.milestones, Economy.playtime). playtime gifts only fire on their
	-- exact second: a player who claims late passes `claimPlaytime = false` and calls claimPlaytimeUpTo later.
	function m.claimRewards(t, skipPlaytime: boolean?)
		local regionAch = {}
		for i, r in m.regions do
			local n = 0
			for id in Eggs[i].species do
				n += if s.species[id] then 1 else 0
			end
			regionAch[Eggs[i].id] = n
		end
		local stats = m.stats(t)
		for k = 1, m.found // Economy.milestones.every do
			if not m.paid[k] then
				m.paid[k] = true
				m.claim(Economy.milestones.rewards[k] or {}, "milestone", k * Economy.milestones.every)
			end
		end
		if not skipPlaytime then
			for _, g in Economy.playtime do
				if t == g.at then
					m.claim(g, "playtime")
				end
			end
		end
		for _, q in Quests.achievements do
			local done = if q.kind == "region"
				then regionAch[q.region] >= q.goal
				elseif q.kind == "collection" then count(s.species) >= q.goal
				else (stats[q.stat] or 0) >= q.goal
			if done and not m.claimed[q.id] then
				m.claimed[q.id] = true
				m.claim(q, "achievement")
			end
		end
		-- daily and weekly quests: progress = stat growth since the period started (Game/Progress)
		for _, p in m.periods do
			local n = t // p.seconds
			if p.n ~= n then
				p.n, p.base, p.done = n, table.clone(stats), {}
				p.list = Formulas.seededPick(p.pool, p.count, p.seed + n)
			end
			for _, q in p.list do
				local goal = if q.goalSeconds then math.max(q.goal, q.goalSeconds * m.incomePerSecond()) else q.goal
				if not p.done[q.id] and (stats[q.stat] or 0) - (p.base[q.stat] or 0) >= goal then
					p.done[q.id] = true
					m.claim(q, p.kind)
				end
			end
		end
	end

	-- Playtime gifts reached by t and not yet claimed (for players who open Rewards late).
	m.giftsClaimed = {}
	function m.claimPlaytimeUpTo(t)
		for i, g in Economy.playtime do
			if t >= g.at and not m.giftsClaimed[i] then
				m.giftsClaimed[i] = true
				m.claim(g, "playtime")
			end
		end
	end

	function m.nextZoneOutOfReach()
		return Eggs[eggIndexAt(s.reach) + 1] ~= nil
	end

	-- One second at the training pond.
	function m.train(t)
		s.trainSeconds += 1
		s.reach += Economy.pond[s.levels.train + 1].reach * m.reachBoost() * m.rodFit(eggIndexAt(s.reach))
	end

	-- Region unlocks (Reach passed its depth) and first catches in a new deepest region.
	function m.updateRegions(t)
		for i, egg in Eggs do
			if not m.opened[i] and s.reach >= egg.minDepth then
				m.opened[i] = t
				emit("opens", { region = i, name = egg.name })
			end
		end
		if m.firstSeen[Eggs[s.bestEgg].id] == nil then
			m.firstSeen[Eggs[s.bestEgg].id] = t
			emit("region", { region = s.bestEgg, name = Eggs[s.bestEgg].name })
		end
	end

	return m
end

return EconModel
