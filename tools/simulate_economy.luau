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

-- The player model lives in tools/EconModel.luau (shared with tools/playtest_bot.luau).

local fs = require("@lune/fs")
local process = require("@lune/process")

local Eggs = require("../src/shared/Config/Eggs")
local Species = require("../src/shared/Config/Species")
local Rarities = require("../src/shared/Config/Rarities")
local Economy = require("../src/shared/Config/Economy")
local NumberFormat = require("../src/shared/Util/NumberFormat")
local EconModel = require("./EconModel")

local GRADE = 1.5 -- timing meter: GREAT on average
local CAST_OVERHEAD = 18 -- meter 2, cast + dive down 3, reveal 9 (mean of all regions 8.7, luck roll included), carry + place 4, walk back 3, less what overlaps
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
local m = EconModel.new({
	swimmers = SWIMMERS,
	grade = GRADE,
	castOverhead = CAST_OVERHEAD,
	backfillEvery = BACKFILL_EVERY,
})
local s = m.s
local count = EconModel.count
local incomePerSecond = m.incomePerSecond

local events = { "minutes,kind,what,cost,income_per_s" }
local function event(kind, what, cost)
	table.insert(
		events,
		string.format("%.2f,%s,%s,%s,%.0f", s.t / 60, kind, tostring(what), tostring(cost or ""), incomePerSecond())
	)
end
m.on = function(kind, info)
	if kind == "claim" then
		event("claim", if info.kind == "milestone" then "milestone" else info.id, info.reward.reach)
	elseif kind == "opens" then
		event("opens", info.name)
	elseif kind == "region" then
		event("region", info.name)
	end
end

local lastBuy, maxGap = 0, 0 -- longest wait between two buys before the last region
local gapEarly, gapLate = 0, 0 -- longest wait between buys: from minute 1 to 30, and after minute 30
local firstSeen = m.firstSeen
local function shop()
	local cheapest, cost = nil, math.huge
	for name in s.levels do
		local c = m.upgradeCost(name)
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
		m.buy(cheapest)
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

for t = 0, CHECKPOINTS[#CHECKPOINTS] do
	local inc = m.accrue(t)
	if not paid.million and s.earned >= 1e6 then
		paid.million = true
		print(string.format("%5.1fm  earned 1M total", t / 60))
		event("earned", "1M")
	end
	-- rewards are claimed as soon as they are reached (Quests, Economy.milestones, Economy.playtime)
	m.claimRewards(t)
	local training = m.nextZoneOutOfReach() and (t % 120) >= 120 * (1 - TRAIN_SHARE)
	if training then
		m.train(t)
	elseif t >= s.nextCast then
		s.nextCast = t + m.cast()
	end
	m.updateRegions(t)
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
			m.penCap(),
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
				m.penCap(),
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
			if m.regionDoneAt[i] then string.format("%.2fh", m.regionDoneAt[i] / 3600) else "never"
		)
	)
end

if not fs.isDir("out") then
	fs.writeDir("out")
end
fs.writeFile("out/economy.csv", table.concat(rows, "\n") .. "\n")
fs.writeFile(`out/timeline_{process.args[1] or 1}.csv`, table.concat(events, "\n") .. "\n")
print("wrote out/economy.csv and the timeline")
