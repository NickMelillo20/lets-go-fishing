-- Run: lune run tools/simulate_economy.luau [seed]
-- Simulates one free-to-play player against the real config + formulas + RNG and
-- prints progress at fixed checkpoints. Also writes out/economy.csv for spreadsheets.
--
-- Player model (assumptions, tune here, documented in docs/ECONOMY.md):
--   * always active; in each 2-minute cycle fishes first, then trains the last TRAIN_SHARE of it (only while a zone is
--     still out of reach), fishes the rest; each cast = CAST_OVERHEAD s (meter, reveal, carry + place, walk back) + hook sink + reel up
--   * gains rod.train x Economy.training.perSecond each second while in the training circle
--   * cast strength rolled like the server: 1 - u^2 (mostly near full)
--   * hatches every egg right away; best animals fill the pens
--   * region choice (settings.region): every BACKFILL_EVERY-th cast goes to the shallowest region not yet
--     complete (all non-Secret animals found), anywhere in that region; the rest fish at full reach
--   * buys the cheapest affordable upgrade whenever it can (rod, reel, capacity, ads, water, plants)
--   * water adds to the coin multiplier, plants multiply cast luck, completed regions add Aquarium.regionBonus
--     (shines are not rolled here: every catch counts as a Normal discovery)
--   * collection milestones: +Economy.milestones.luckEach cast luck per `every` species found
--   * prices: Formulas.niceRound(expCost) (2 significant figures)

local fs = require("@lune/fs")
local process = require("@lune/process")

local Economy = require("../src/shared/Config/Economy")
local Eggs = require("../src/shared/Config/Eggs")
local Species = require("../src/shared/Config/Species")
local Rarities = require("../src/shared/Config/Rarities")
local Mutations = require("../src/shared/Config/Mutations")
local Sizes = require("../src/shared/Config/Sizes")
local Aquarium = require("../src/shared/Config/Aquarium")
local Quests = require("../src/shared/Config/Quests")
local Formulas = require("../src/shared/Util/Formulas")
local Genetics = require("../src/shared/Util/Genetics")
local NumberFormat = require("../src/shared/Util/NumberFormat")

local CAST_OVERHEAD = 14 + Economy.fishing.dive.aimSeconds * Economy.fishing.dive.pace -- meter 2, reveal 5, carry + place 4, walk back 3, plus the on-screen aim window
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

local function byId(list)
	local m = {}
	for _, e in list do
		m[e.id] = e
	end
	return m
end
local rarityById, mutationById, sizeById, speciesById = byId(Rarities), byId(Mutations), byId(Sizes), byId(Species)

local s = {
	coins = Economy.startingCoins,
	pens = {} :: { number }, -- incomes, sorted descending
	levels = { rod = 0, reel = 0, pens = 0, income = 0, train = 0, water = 0, plants = 0 },
	reach = Economy.training.startReach,
	pity = {},
	hatches = 0,
	nextCast = 0,
	best = 1,
	bestEgg = 1,
	species = {} :: { [string]: boolean },
	t = 0,
	earned = 0, -- lifetime coins (income + sales)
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
	end
	if u.prices then
		return u.prices[s.levels[name] + 1]
	end
	return Formulas.niceRound(Formulas.expCost(u.base, u.growth, s.levels[name]))
end

-- Puts the animal in a pen if it beats the worst one; whatever drops out is sold (Sell button).
local function place(income)
	local sold = income
	if #s.pens < penCap() then
		table.insert(s.pens, income)
		sold = 0
	elseif income > s.pens[#s.pens] then
		sold = s.pens[#s.pens]
		s.pens[#s.pens] = income
	end
	s.coins += math.floor(sold * Economy.sellSeconds)
	s.earned += math.floor(sold * Economy.sellSeconds)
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
	local power = 1 - math.random() ^ 2
	local depth = Formulas.castDepth(s.reach, power, f.minPower)
	local eggIndex = eggIndexAt(depth)
	s.bestEgg = math.max(s.bestEgg, eggIndex)
	if s.hatches % BACKFILL_EVERY == 0 then
		for j = 1, eggIndex - 1 do
			if not regions[j].done then
				eggIndex = j
				depth = Eggs[j].minDepth + power * (Eggs[j + 1].minDepth - Eggs[j].minDepth)
				break
			end
		end
	end
	local egg = Eggs[eggIndex]
	local nextDepth = if Eggs[eggIndex + 1] then Eggs[eggIndex + 1].minDepth else egg.minDepth * 2
	local frac = (depth - egg.minDepth) / (nextDepth - egg.minDepth)
	local luck = math.min(
		Formulas.castLuck(frac, f.depthLuck, Economy.rods[s.levels.rod + 1].luck, Economy.luck.cap)
			* (1 + Aquarium.plants[s.levels.plants + 1].luck)
			* (1 + (count(s.species) // Economy.milestones.every) * Economy.milestones.luckEach),
		Economy.luck.cap
	)
	local r = Genetics.rollHatch({
		speciesWeights = egg.species,
		rarityWeights = egg.rarityWeights,
		rarities = Rarities,
		mutations = Mutations,
		sizes = Sizes,
		luck = luck,
		pityRules = Economy.pity,
		pity = s.pity,
		minOrder = if s.hatches == 0 then 2 else nil,
		nextNumber = math.random,
	})
	s.pity = r.pity
	s.hatches += 1
	s.species[r.species] = true
	local reg = regions[eggIndex]
	reg.left[r.species] = nil
	reg.secretFound = reg.secretFound or r.species == reg.secret
	if not reg.done and next(reg.left) == nil then
		reg.done = true
		regionDoneAt[eggIndex] = s.t
	end
	s.best = math.max(s.best, rarityById[r.rarity].order)
	place(
		Formulas.animalIncome(
			{ speciesById[r.species].baseIncome },
			rarityById[r.rarity].incomeMult,
			mutationById[r.mutation].incomeMult,
			sizeById[r.size].incomeMult
		)
	)
	return CAST_OVERHEAD + Formulas.sinkSeconds(depth, f, s.levels.reel, Economy.upgrades.reel.perLevel) + REEL_UP
end

local events = { "minutes,kind,what,cost" }
local function event(kind, what, cost)
	table.insert(events, string.format("%.1f,%s,%s,%s", s.t / 60, kind, tostring(what), tostring(cost or "")))
end

local function shop()
	local cheapest, cost = nil, math.huge
	for name in s.levels do
		local c = upgradeCost(name)
		if c < cost then
			cheapest, cost = name, c
		end
	end
	if cheapest and s.coins >= cost then
		s.coins -= cost
		s.levels[cheapest] += 1
		event(cheapest, s.levels[cheapest], cost)
		if
			s.t <= 3600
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
local firstSeen = {} -- egg id -> seconds when first caught

for t = 0, CHECKPOINTS[#CHECKPOINTS] do
	s.t = t
	local inc = incomePerSecond()
	local before = s.earned
	s.coins += inc
	s.earned += inc
	if before < 1e6 and s.earned >= 1e6 then
		print(string.format("%5.1fm  earned 1M total", t / 60))
		event("earned", "1M")
	end
	-- one-time flat Reach: cast-down goals and collection milestones (daily / weekly Reach and 2x boosts not modelled)
	for _, q in Quests.achievements do
		if q.stat == "bestDepth" and q.reach and not paid[q.id] and Eggs[s.bestEgg].minDepth >= q.goal then
			paid[q.id] = true
			s.reach += q.reach
		end
	end
	for k = 1, count(s.species) // Economy.milestones.every do
		if not paid[k] then
			paid[k] = true
			s.reach += (Economy.milestones.rewards[k] or {}).reach or 0
		end
	end
	local nextZone = Eggs[eggIndexAt(s.reach) + 1]
	local training = nextZone ~= nil and (t % 120) >= 120 * (1 - TRAIN_SHARE)
	if training then
		s.reach += Economy.training.perSecond * Economy.rods[s.levels.rod + 1].train * (1 + Economy.upgrades.train.perLevel * s.levels.train)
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
				"%6.2fh  coins %-8s earned %-8s inc/s %-8s reach %-7s egg %-10s rod %-10s pens %2d inc %2d w%d p%d  hatches %5d  species %2d/%d  best %s",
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
				Rarities[s.best].id
			)
		)
		table.insert(rows, table.concat(cols, ","))
		checkpoint += 1
	end
end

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
