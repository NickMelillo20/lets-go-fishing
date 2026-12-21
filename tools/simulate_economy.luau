-- Run: lune run tools/simulate_economy.luau [seed] [swimmers]
-- Simulates one free-to-play player against the real config + formulas + RNG and
-- prints progress at fixed checkpoints. Also writes out/economy.csv for spreadsheets.
--
-- Player model (assumptions, tune here, documented in docs/ECONOMY.md):
--   * always active; in each 2-minute cycle fishes first, then trains the last TRAIN_SHARE of it (only while a zone is
--     still out of reach), fishes the rest; each cast = CAST_OVERHEAD s (cast, reveal, carry + place, walk back) + watching SWIMMERS fish swim by
--   * gains Economy.pond[level].reach each second while in the training circle
--   * hatches every egg right away; best animals fill the pens
--   * region choice (settings.region): every BACKFILL_EVERY-th cast goes to the shallowest region not yet
--     complete (all non-Secret animals found), anywhere in that region; the rest fish at full reach
--   * buys the cheapest affordable upgrade whenever it can (rod, reel, capacity, ads, water, plants)
--   * water adds to the coin multiplier, plants multiply cast luck, completed regions add Aquarium.regionBonus
--   * rolls like the server: species tied to rarity, quality tiers, sizes, mutations, Lucky Waters
--   * picks the best of the first SWIMMERS fish (on a backfill cast: one it has not found yet, if any swims by)
--     and claims gifts, milestones, achievements and the day's daily / weekly quests at once (a fast player;
--     pond pop-ups, the hourly lake item, charms and Robux are not modelled)
--   * sells every fish that does not make the tank (and the one a better fish pushes out): Economy.sell
--   * flat Reach from rewards (achievements, milestones, playtime gifts, quests) is added when claimed
--   * collection milestones and achievements: their permanent luck adds up, like AnimalStats.collectionLuck
--   * prices: Formulas.niceRound(expCost) (2 significant figures)

local fs = require("@lune/fs")
local process = require("@lune/process")

local Economy = require("../src/shared/Config/Economy")
local Eggs = require("../src/shared/Config/Eggs")
local Species = require("../src/shared/Config/Species")
local Rarities = require("../src/shared/Config/Rarities")
local Shines = require("../src/shared/Config/Shines")
local Mutations = require("../src/shared/Config/Mutations")
local Sizes = require("../src/shared/Config/Sizes")
local Grades = require("../src/shared/Config/Grades")
local Aquarium = require("../src/shared/Config/Aquarium")
local Quests = require("../src/shared/Config/Quests")
local Formulas = require("../src/shared/Util/Formulas")
local Genetics = require("../src/shared/Util/Genetics")
local NumberFormat = require("../src/shared/Util/NumberFormat")

local GRADE = 1.5 -- timing meter: GREAT on average
local CAST_OVERHEAD = 14 -- meter 2, cast + dive down 3, reveal 5, carry + place 4, walk back 3, less what overlaps
local REEL_UP = 0.6 -- matches FishingService
local TRAIN_SHARE = 0.4
local BACKFILL_EVERY = 4
local CHECKPOINTS = {
	5 * 60,
	15 * 60,
	30 * 60,
	45 * 60,
	3600,
	2 * 3600,
	3 * 3600,
	4 * 3600,
	5 * 3600,
	10 * 3600,
	25 * 3600,
	50 * 3600,
	100 * 3600,
	150 * 3600,
	200 * 3600,
}

math.randomseed(tonumber(process.args[1]) or 1)
-- how many fish the player lets swim by before clicking the best one
local SWIMMERS = tonumber(process.args[2]) or 8
local speciesRarity = {}
for _, sp in Species do
	speciesRarity[sp.id] = sp.rarity
end
local boost = { luck = 600, coins = 0, reach = 0, reach3 = 0 } -- seconds until each 2x / 3x ends; day 1 gives 10 min luck
local entries, found = {}, 0 -- Index entries (species x variant)
local shinyFinds, bestIncome = 0, 0
local rarityCount = {} -- rarity order -> catches of at least that rarity
local claimed = {} -- achievement id -> true
local luckyPhase = math.random(0, 599) -- when the first Lucky Waters starts
local function byId(list)
	local m = {}
	for _, e in list do
		m[e.id] = e
	end
	return m
end
local rarityById, mutationById, sizeById, speciesById = byId(Rarities), byId(Mutations), byId(Sizes), byId(Species)
local shineById = byId(Shines)
local gradeById = byId(Grades)

local s = {
	coins = 0,
	pens = {} :: { number }, -- incomes, sorted descending
	levels = { rod = 0, reel = 0, pens = 0, income = 0, train = 0, water = 0, plants = 0 },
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
	trainSeconds = 0,
	rewardReach = 0, -- flat Reach from rewards
	achLuck = 0, -- permanent luck from claimed achievements
}

-- region index -> { left = non-Secret species not yet found, secret = Secret id, done = bool }
local regions = {}
for i, egg in Eggs do
	local r = { left = {}, secret = nil, done = false, secretFound = false }
	for id in egg.species do
		if speciesById[id].rarity == "Secret" then
			r.secret = id
		else
			r.left[id] = true
		end
	end
	regions[i] = r
end
local regionDoneAt = {} -- region index -> seconds when completed

local function regionBonus()
	local b = 0
	for _, r in regions do
		if r.done then
			b += Aquarium.regionBonus.complete + (if r.secretFound then Aquarium.regionBonus.secret else 0)
		end
	end
	return b
end

local function penCap()
	return Economy.startingPens + s.levels.pens
end

local function incomePerSecond()
	local t = 0
	for _, v in s.pens do
		t += v
	end
	return t
		* Formulas.incomeMultiplier(s.levels.income, Economy.upgrades.income.perLevel)
		* (1 + Aquarium.water[s.levels.water + 1].coins + regionBonus())
end

local function upgradeCost(name)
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

local function sell(income)
	local v = Formulas.sellPrice(income, Economy.sell)
	s.coins += v
	s.earned += v
	s.sold += v
end

-- Puts the animal in a pen if it beats the worst one; whatever does not fit is sold.
local function place(income)
	if #s.pens < penCap() then
		table.insert(s.pens, income)
	elseif income > s.pens[#s.pens] then
		sell(s.pens[#s.pens])
		s.pens[#s.pens] = income
	else
		sell(income)
	end
	table.sort(s.pens, function(a, b)
		return a > b
	end)
end

local function eggIndexAt(depth)
	local idx = 1
	for i, egg in Eggs do
		if depth >= egg.minDepth then
			idx = i
		end
	end
	return idx
end

local function count(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

local function castAndHatch(): number
	local f = Economy.fishing
	local depth = s.reach
	local eggIndex = eggIndexAt(depth)
	s.bestEgg = math.max(s.bestEgg, eggIndex)
	local backfill = false
	if s.hatches % BACKFILL_EVERY == 0 then
		-- the deepest region counts too, or the last region never completes (its Commons never out-earn the rest)
		for j = 1, eggIndex do
			if not regions[j].done then
				depth = if j < eggIndex then Eggs[j + 1].minDepth - 0.1 else depth
				eggIndex = j
				backfill = true
				break
			end
		end
	end
	local egg = Eggs[eggIndex]
	local nextDepth = if Eggs[eggIndex + 1] then Eggs[eggIndex + 1].minDepth else egg.minDepth * 2
	local frac = (depth - egg.minDepth) / (nextDepth - egg.minDepth)
	local luck = math.min(
		Formulas.castLuck(frac, f.depthLuck, Economy.rods[s.levels.rod + 1].real, Economy.luck.cap)
			* (1 + Aquarium.plants[s.levels.plants + 1].luck)
			* (1 + (found // Economy.milestones.every) * Economy.milestones.luckEach + s.achLuck),
		Economy.luck.cap
	)
	if boost.luck > s.t then
		luck *= 2
	end
	if (s.t + luckyPhase) % Economy.events.lucky.period < Economy.events.lucky.duration then
		luck *= Economy.events.lucky.luck
	end
	luck *= GRADE
	local r
	for i = 1, SWIMMERS do
		local c = Genetics.rollHatch({
			speciesWeights = egg.species,
			speciesRarity = speciesRarity,
			rarityWeights = egg.rarityWeights,
			rarities = Rarities,
			mutations = Mutations,
			sizes = Sizes,
			luck = luck,
			pityRules = Economy.pity,
			pity = if i == 1 then s.pity else {},
			minOrder = if s.hatches == 0 and i == 1 then 2 else nil,
			nextNumber = math.random,
		})
		local left = regions[eggIndex].left
		local cNew, rNew = backfill and left[c.species] ~= nil, r ~= nil and backfill and left[r.species] ~= nil
		if
			r == nil
			or (cNew and not rNew)
			or (cNew == rNew and speciesById[c.species].baseIncome > speciesById[r.species].baseIncome)
		then
			r = c
		end
	end
	r.pity = Genetics.nextPity(Economy.pity, s.pity, rarityById[r.rarity].order)
	local q = Genetics.rollQuality(Shines, Mutations, Sizes, Grades, GRADE, math.random)
	if shinyFinds == 0 and q.shine == "None" and s.hatches + 1 >= Economy.firstShiny.sure then
		q.shine = "Shiny"
	end
	r.mutation, r.size = q.mutation, q.size
	local as = shineById[q.shine].indexAs
	if as ~= "None" then
		shinyFinds += 1
	end
	if as == "None" then
		s.species[r.species] = true
	end
	local key = r.species .. as
	if not entries[key] then
		entries[key] = true
		found += 1
	end
	local ord = rarityById[r.rarity].order
	for o = 1, ord do
		rarityCount[o] = (rarityCount[o] or 0) + 1
	end
	s.pity = r.pity
	s.hatches += 1
	local reg = regions[eggIndex]
	local wasSecret = reg.done and reg.secretFound
	if as == "None" then
		reg.left[r.species] = nil
	end
	reg.secretFound = reg.secretFound or r.species == reg.secret
	local rb = Aquarium.regionBonus :: any -- flat Reach for completing a region / its Secret (HatchService)
	local gain = 0
	if not reg.done and next(reg.left) == nil then
		reg.done = true
		regionDoneAt[eggIndex] = s.t
		gain += rb.completeReach or 0
	end
	if reg.done and reg.secretFound and not wasSecret then
		gain += rb.secretReach or 0
	end
	s.reach += gain
	s.rewardReach += gain
	s.best = math.max(s.best, rarityById[r.rarity].order)
	place(
		Formulas.animalIncome(
			{ speciesById[r.species].baseIncome },
			rarityById[r.rarity].incomeMult,
			mutationById[r.mutation].incomeMult,
			sizeById[r.size].incomeMult * gradeById[q.grade].incomeMult
		)
			* shineById[q.shine].incomeMult
			// 1
	)
	local gap = f.swim.gap * Economy.upgrades.reel.perLevel ^ s.levels.reel
	return CAST_OVERHEAD + f.swim.burst * f.swim.burstGap + math.max(0, SWIMMERS - f.swim.burst) * gap + REEL_UP
end

local events = { "minutes,kind,what,cost,income_per_s" }
local function event(kind, what, cost)
	table.insert(
		events,
		string.format("%.2f,%s,%s,%s,%.0f", s.t / 60, kind, tostring(what), tostring(cost or ""), incomePerSecond())
	)
end

local lastBuy, maxGap = 0, 0 -- longest wait between two buys before the last region
local gapEarly, gapLate = 0, 0 -- longest wait between buys: from minute 1 to 30, and after minute 30
local firstSeen = {} -- egg id -> seconds when first caught
local function shop()
	local cheapest, cost = nil, math.huge
	for name in s.levels do
		local c = upgradeCost(name)
		if c < cost then
			cheapest, cost = name, c
		end
	end
	if cheapest and s.coins >= cost then
		if firstSeen[Eggs[#Eggs].id] == nil and s.t > 60 then
			maxGap = math.max(maxGap, s.t - lastBuy)
			if s.t - lastBuy > 480 then
				print(string.format("GAP %.1f min before %s at %.2fh", (s.t - lastBuy) / 60, cheapest, s.t / 3600))
			end
		end
		if s.t > 60 and firstSeen[Eggs[#Eggs].id] == nil then
			if s.t <= 1800 then
				gapEarly = math.max(gapEarly, s.t - lastBuy)
			else
				gapLate = math.max(gapLate, s.t - math.max(lastBuy, 1800))
			end
		end
		lastBuy = s.t
		s.coins -= cost
		s.levels[cheapest] += 1
		event(cheapest, s.levels[cheapest], cost)
		if
			s.t <= 3600
			or cheapest == "train"
			or cheapest == "rod"
			or cheapest == "water"
			or cheapest == "plants"
			or (cheapest == "pens" and s.levels.pens % 5 == 0)
		then
			print(
				string.format(
					"%5.1fm  bought %s %d (%s, %.1f min of income)",
					s.t / 60,
					cheapest,
					s.levels[cheapest],
					NumberFormat.short(cost),
					cost / math.max(incomePerSecond(), 1e-9) / 60
				)
			)
		end
	end
end

local rows =
	{ "seconds,coins,income_per_s,reach,best_egg,rod,reel,pens,income_lvl,water,plants,hatches,species,best_rarity" }
local checkpoint = 1
local paid = {}
local opened = {} -- region index -> Reach passed its depth

-- one reward of any kind (quest, achievement, milestone, playtime gift)
local function claim(r)
	event("claim", r.id or r.at or "milestone", r.reach)
	local coins = r.coins or 0
	if r.coinSeconds or r.minCoins then
		coins += Formulas.niceRound(math.max(r.minCoins or 0, (r.coinSeconds or 0) * incomePerSecond()))
	end
	s.coins += coins
	s.earned += coins
	s.reach += r.reach or 0
	s.rewardReach += r.reach or 0
	s.achLuck += r.luck or 0
	for id, n in r.boost or {} do
		if boost[id] then -- superCast tokens are not modelled
			boost[id] = math.max(boost[id], s.t) + n
		end
	end
end
local periods = {
	{ pool = Quests.daily, count = Quests.dailyCount, seconds = 86400, seed = math.random(1, 100000) },
	{ pool = Quests.weekly, count = Quests.weeklyCount, seconds = 7 * 86400, seed = 1e6 + math.random(1, 100000) },
}

for t = 0, CHECKPOINTS[#CHECKPOINTS] do
	s.t = t
	local inc = incomePerSecond()
	bestIncome = math.max(bestIncome, inc)
	if boost.coins > t then
		inc *= 2
	end
	s.coins += inc
	s.earned += inc
	if not paid.million and s.earned >= 1e6 then
		paid.million = true
		print(string.format("%5.1fm  earned 1M total", t / 60))
		event("earned", "1M")
	end
	-- rewards are claimed as soon as they are reached (Quests, Economy.milestones, Economy.playtime)
	local regionsDone, regionAch = 0, {}
	for i, r in regions do
		regionsDone += if r.done then 1 else 0
		regionAch[Eggs[i].id] = r.done and r.secretFound
	end
	local stats = {
		hatches = s.hatches,
		casts = s.hatches,
		reach = s.reach,
		bestDepth = Eggs[s.bestEgg].minDepth,
		bestIncome = bestIncome,
		capacityUpgrades = s.levels.pens,
		aquariumUpgrades = s.levels.water + s.levels.plants,
		regionsCompleted = regionsDone,
		rareHatches = rarityCount[3] or 0,
		epicHatches = rarityCount[4] or 0,
		legendaryHatches = rarityCount[5] or 0,
		mythicHatches = rarityCount[6] or 0,
		secretFinds = rarityCount[7] or 0,
		discoveries = found,
		coinsEarned = s.earned,
		shinyFinds = shinyFinds,
		trainSeconds = s.trainSeconds,
		playSeconds = t,
	}
	for k = 1, found // Economy.milestones.every do
		if not paid[k] then
			paid[k] = true
			claim(Economy.milestones.rewards[k] or {})
		end
	end
	for _, g in Economy.playtime do
		if t == g.at then
			claim(g)
		end
	end
	for _, q in Quests.achievements do
		local done = if q.kind == "region"
			then regionAch[q.region]
			elseif q.kind == "collection" then count(s.species) >= q.goal
			else (stats[q.stat] or 0) >= q.goal
		if done and not claimed[q.id] then
			claimed[q.id] = true
			claim(q)
		end
	end
	-- daily and weekly quests: progress = stat growth since the period started (Game/Progress)
	for _, p in periods do
		local n = t // p.seconds
		if p.n ~= n then
			p.n, p.base, p.done = n, table.clone(stats), {}
			p.list = Formulas.seededPick(p.pool, p.count, p.seed + n)
		end
		for _, q in p.list do
			local goal = if q.goalSeconds then math.max(q.goal, q.goalSeconds * incomePerSecond()) else q.goal
			if not p.done[q.id] and (stats[q.stat] or 0) - (p.base[q.stat] or 0) >= goal then
				p.done[q.id] = true
				claim(q)
			end
		end
	end
	local nextZone = Eggs[eggIndexAt(s.reach) + 1]
	local training = nextZone ~= nil and (t % 120) >= 120 * (1 - TRAIN_SHARE)
	if training then
		s.trainSeconds += 1
		s.reach += Economy.pond[s.levels.train + 1].reach * (if boost.reach3 > t
			then 3
			elseif boost.reach > t then 2
			else 1)
	elseif t >= s.nextCast then
		s.nextCast = t + castAndHatch()
	end
	for i, egg in Eggs do
		if not opened[i] and s.reach >= egg.minDepth then
			opened[i] = true
			event("opens", egg.name)
		end
	end
	if firstSeen[Eggs[s.bestEgg].id] == nil then
		firstSeen[Eggs[s.bestEgg].id] = t
		event("region", Eggs[s.bestEgg].name)
	end
	shop()
	if t % 60 == 0 then
		event("reach", math.floor(s.reach))
		event("cum", math.floor(s.earned))
	end

	if t == CHECKPOINTS[checkpoint] then
		local cols = {
			t,
			s.coins,
			inc,
			s.reach,
			Eggs[s.bestEgg].id,
			Economy.rods[s.levels.rod + 1].id,
			s.levels.reel,
			penCap(),
			s.levels.income,
			s.levels.water,
			s.levels.plants,
			s.hatches,
			count(s.species),
			Rarities[s.best].id,
		}
		print(
			string.format(
				"%6.2fh  coins %-8s earned %-8s inc/s %-8s reach %-7s egg %-10s rod %-10s pens %2d inc %2d w%d p%d  hatches %5d  species %2d/%d  best %s  sold %s  rewardReach %s",
				t / 3600,
				NumberFormat.short(s.coins),
				NumberFormat.short(s.earned),
				NumberFormat.short(inc),
				NumberFormat.short(s.reach),
				Eggs[s.bestEgg].id,
				Economy.rods[s.levels.rod + 1].id,
				penCap(),
				s.levels.income,
				s.levels.water,
				s.levels.plants,
				s.hatches,
				count(s.species),
				#Species,
				Rarities[s.best].id,
				NumberFormat.short(s.sold),
				NumberFormat.short(s.rewardReach)
			)
		)
		table.insert(rows, table.concat(cols, ","))
		checkpoint += 1
	end
end

print(
	string.format("longest wait between buys: minute 1 to 30 %.1f s; after minute 30 %.1f min", gapEarly, gapLate / 60)
)
print(
	string.format(
		"longest wait between buys before the last region: %.1f min; sold for %s; flat Reach from rewards %s",
		maxGap / 60,
		NumberFormat.short(s.sold),
		NumberFormat.short(s.rewardReach)
	)
)
for _, egg in Eggs do
	local at = firstSeen[egg.id]
	local i = table.find(Eggs, egg)
	print(
		string.format(
			"region %d %-16s first %-7s complete %s",
			i,
			egg.id,
			if at then string.format("%.2fh", at / 3600) else "never",
			if regionDoneAt[i] then string.format("%.2fh", regionDoneAt[i] / 3600) else "never"
		)
	)
end

if not fs.isDir("out") then
	fs.writeDir("out")
end
fs.writeFile("out/economy.csv", table.concat(rows, "\n") .. "\n")
fs.writeFile(`out/timeline_{process.args[1] or 1}.csv`, table.concat(events, "\n") .. "\n")
print("wrote out/economy.csv and the timeline")
