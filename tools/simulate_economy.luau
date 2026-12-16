-- Run: lune run tools/simulate_economy.luau [seed]
-- Simulates one free-to-play player against the real config + formulas + RNG and
-- prints progress at fixed checkpoints. Also writes out/economy.csv for spreadsheets.
--
-- Player model (assumptions, tune here, documented in docs/ECONOMY.md):
--   * always active; in each 2-minute cycle trains TRAIN_SHARE of the time (only while a zone is
--     still out of reach), fishes the rest; each cast = CAST_OVERHEAD s (prompt + meter) + hook sink + reel up
--   * gains rod.train x Economy.training.perSecond each second while in the training circle
--   * cast strength rolled like the server: 1 - u^2 (mostly near full)
--   * hatches every egg right away; best animals fill the pens
--   * buys the cheapest affordable upgrade whenever it can

local fs = require("@lune/fs")
local process = require("@lune/process")

local Economy = require("../src/shared/Config/Economy")
local Eggs = require("../src/shared/Config/Eggs")
local Species = require("../src/shared/Config/Species")
local Rarities = require("../src/shared/Config/Rarities")
local Mutations = require("../src/shared/Config/Mutations")
local Sizes = require("../src/shared/Config/Sizes")
local Formulas = require("../src/shared/Util/Formulas")
local Genetics = require("../src/shared/Util/Genetics")
local NumberFormat = require("../src/shared/Util/NumberFormat")

local CAST_OVERHEAD = 2
local REEL_UP = 0.6 -- matches FishingService
local TRAIN_SHARE = 0.4
local CHECKPOINTS = { 5 * 60, 30 * 60, 3600, 5 * 3600, 10 * 3600, 25 * 3600, 50 * 3600, 100 * 3600 }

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
	levels = { rod = 0, reel = 0, pens = 0, income = 0 },
	reach = Economy.training.startReach,
	pity = {},
	hatches = 0,
	nextCast = 0,
	best = 1,
	bestEgg = 1,
	species = {} :: { [string]: boolean },
}

local function penCap()
	return Economy.startingPens + s.levels.pens
end

local function zonesComplete()
	local n = 0
	for _, egg in Eggs do
		local all = true
		for id in egg.species do
			all = all and s.species[id] == true
		end
		n += if all then 1 else 0
	end
	return n
end

local function incomePerSecond()
	local t = 0
	for _, v in s.pens do
		t += v
	end
	return t
		* Formulas.incomeMultiplier(s.levels.income, Economy.upgrades.income.perLevel)
		* (1 + Economy.zoneBonus * zonesComplete())
end

local function upgradeCost(name)
	local u = Economy.upgrades[name]
	if s.levels[name] >= u.maxLevel then
		return math.huge
	end
	if name == "rod" then
		return Economy.rods[s.levels.rod + 2].price
	end
	return Formulas.expCost(u.base, u.growth, s.levels[name])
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

local function castAndHatch(): number
	local f = Economy.fishing
	local depth = Formulas.castDepth(s.reach, 1 - math.random() ^ 2, f.minPower)
	local eggIndex = eggIndexAt(depth)
	local egg = Eggs[eggIndex]
	s.bestEgg = math.max(s.bestEgg, eggIndex)
	local nextDepth = if Eggs[eggIndex + 1] then Eggs[eggIndex + 1].minDepth else egg.minDepth * 2
	local frac = (depth - egg.minDepth) / (nextDepth - egg.minDepth)
	local luck = Formulas.castLuck(frac, f.depthLuck, Economy.rods[s.levels.rod + 1].luck, Economy.luck.cap)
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
	end
end

local function count(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

local rows = { "seconds,coins,income_per_s,reach,best_egg,rod,reel,pens,income_lvl,hatches,species,best_rarity" }
local checkpoint = 1
local firstSeen = {} -- egg id -> seconds when first caught

for t = 0, CHECKPOINTS[#CHECKPOINTS] do
	local inc = incomePerSecond()
	s.coins += inc
	local nextZone = Eggs[eggIndexAt(s.reach) + 1]
	local training = nextZone ~= nil and (t % 120) < 120 * TRAIN_SHARE
	if training then
		s.reach += Economy.training.perSecond * Economy.rods[s.levels.rod + 1].train
	elseif t >= s.nextCast then
		s.nextCast = t + castAndHatch()
	end
	if firstSeen[Eggs[s.bestEgg].id] == nil then
		firstSeen[Eggs[s.bestEgg].id] = t
	end
	shop()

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
			s.hatches,
			count(s.species),
			Rarities[s.best].id,
		}
		print(
			string.format(
				"%6.2fh  coins %-8s inc/s %-8s reach %-7s egg %-10s rod %-10s pens %2d inc %2d  hatches %5d  species %2d/%d  best %s",
				t / 3600,
				NumberFormat.short(s.coins),
				NumberFormat.short(inc),
				NumberFormat.short(s.reach),
				Eggs[s.bestEgg].id,
				Economy.rods[s.levels.rod + 1].id,
				penCap(),
				s.levels.income,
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
	print(string.format("first %-10s %s", egg.id, if at then string.format("%.2fh", at / 3600) else "never"))
end

if not fs.isDir("out") then
	fs.writeDir("out")
end
fs.writeFile("out/economy.csv", table.concat(rows, "\n") .. "\n")
print("wrote out/economy.csv")
