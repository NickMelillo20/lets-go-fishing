-- Playtest bot: one simulated free-to-play player (a persona) from a fresh save, every event timestamped.
--
-- Usage:   lune run tools/playtest_bot.luau <persona> [seed=1] [hours=8]
--          lune run tools/playtest_bot.luau all [seed=1] [hours=8]     (every persona, one after another)
-- Output:  out/playtests/<persona>/seed<seed>/events.csv and summary.json
-- Report:  python tools/playtest_report.py   (aggregates every run into out/playtests/report/)
--
-- Model: tools/EconModel.luau, the same player model as tools/simulate_economy.luau (real Config, Formulas and
-- Genetics rolls, 1 tick = 1 s). The catch is applied when the cast starts; pond pop-ups, the hourly lake item,
-- Super Lucky Cast tokens and Robux are not modelled. Robux purchases are off for every persona (free-to-play).
--
-- Personas (behavior knobs; defaults in DEFAULT below):
--   optimal         buys the best value (heuristic: estimated income gain per coin, see valueOf); saves up to 60 s
--                   for the best item, else buys the best affordable one
--   cheapest_first  buys the cheapest upgrade the moment it can (= simulate_economy's player)
--   rod_rusher      saves for the next rod first (up to 5 min of income), other buys only when the rod is further away
--   tank_first      buys tank slots and income (Aquarium Ads) first, saves up to 3 min for them
--   afk_pond        trains at the pond 70% of the time (while a region is out of reach)
--   fisher_only     trains 40% in the first 10 min, then never trains again (Reach only from rewards)
--   casual          1.5x slower actions, idle 30% of every 10 min, picks a random fish of 4, OK-ish meter (x1.2),
--                   opens the shop every 3 min, claims rewards every 5 min
--   completionist   backfills every 2nd cast and always takes a fish it has not found yet if one swims by
--   seller          sells every fish that does not make the tank at once (hatch SELL)
--   hoarder         never sells (extra fish stay in the bag), buys only with 3x the price in hand
--   new_player      first 20 min: 1.5x action time, 25% mistakes (a missed meter + random fish on a cast, a skipped
--                   shop visit), checks the shop every 15 s; then plays like cheapest_first
--   speedrunner     fastest actions (cast overhead 11 s), sees 12 fish, PERFECT meter (x2), best value buying
-- Every non-seller persona keeps extra fish in the bag and bulk-sells at the stand every 5 min (casual: 10 min).
--
-- events.csv columns: t_sec, t_clock, event, detail, coins_before, coins_after, cost, reach_m, region, income_per_s,
--   luck_mult, tank_used, tank_cap, rod, hook_level, income_level, pond_level, unique_found, total_caught
-- event kinds: session_start, daily_reward, funnel, cast, catch, index_entry, place, bag, sell, sell_excess,
--   buy_rod, equip_rod, buy_hook, buy_income, buy_pond, buy_tank_slot, buy_water, buy_plants, stall,
--   region_unlocked, region_first_catch, region_completed, secret_found, milestone, achievement, quest_daily,
--   quest_weekly, playtime_gift, snapshot (every 60 s), session_end

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Economy = require("../src/shared/Config/Economy")
local Eggs = require("../src/shared/Config/Eggs")
local Quests = require("../src/shared/Config/Quests")
local Formulas = require("../src/shared/Util/Formulas")
local Funnel = require("../src/shared/Util/Funnel")
local EconModel = require("./EconModel")

local DEFAULT = {
	swimmers = 8, -- fish watched per cast before tapping one
	grade = 1.5, -- timing meter mult (GREAT)
	castOverhead = 14, -- s per cast besides watching fish
	actionMult = 1, -- x cast time
	backfillEvery = 4, -- every n-th cast goes to the shallowest unfinished region
	pick = "best", -- best | collector | random
	trainShare = 0.4, -- share of each 2 min at the pond while a region is out of reach
	trainStopAt = math.huge, -- s after which the player never trains again
	idleShare = 0, -- share of every 10 min doing nothing
	buy = "cheapest", -- cheapest | value | priority
	priority = nil :: { string }?,
	saveCap = 0, -- s of income the player will save for the item it wants
	buyMargin = 1, -- buys only with coins >= margin x price
	shopEvery = 1, -- s between shop checks
	claimEvery = 1, -- s between reward claims
	sellMode = "keep", -- instant | keep | never
	sellEvery = 300, -- s between bulk sells (keep)
	newbieUntil = 0, -- s of new-player handicap
	newbieMult = 1, -- x action time while a newbie
	mistakes = 0, -- chance of a mistake per cast / shop visit while a newbie
}

local PERSONAS = {
	optimal = { buy = "value", saveCap = 60 },
	cheapest_first = {},
	rod_rusher = { buy = "priority", priority = { "rod" }, saveCap = 300 },
	tank_first = { buy = "priority", priority = { "pens", "income" }, saveCap = 180 },
	afk_pond = { trainShare = 0.7 },
	fisher_only = { trainStopAt = 600 },
	casual = {
		actionMult = 1.5,
		idleShare = 0.3,
		pick = "random",
		swimmers = 4,
		grade = 1.2,
		shopEvery = 180,
		claimEvery = 300,
		sellEvery = 600,
	},
	completionist = { backfillEvery = 2, pick = "collector" },
	seller = { sellMode = "instant" },
	hoarder = { sellMode = "never", buyMargin = 3 },
	new_player = { newbieUntil = 1200, newbieMult = 1.5, mistakes = 0.25, shopEvery = 15 },
	speedrunner = { buy = "value", saveCap = 90, swimmers = 12, grade = 2, castOverhead = 11 },
}
local ORDER = {
	"optimal",
	"cheapest_first",
	"rod_rusher",
	"tank_first",
	"afk_pond",
	"fisher_only",
	"casual",
	"completionist",
	"seller",
	"hoarder",
	"new_player",
	"speedrunner",
}

local CHECKPOINT_MIN = { 5, 10, 15, 30, 45, 60, 90, 120, 180, 240, 360, 480 }
local BUY_EVENT = {
	rod = "buy_rod",
	reel = "buy_hook",
	income = "buy_income",
	train = "buy_pond",
	pens = "buy_tank_slot",
	water = "buy_water",
	plants = "buy_plants",
	polish = "buy_polish",
}

local function clock(t)
	t = math.floor(t)
	return string.format("%d:%02d:%02d", t // 3600, (t % 3600) // 60, t % 60)
end

local function oneIn(p)
	if p <= 0 then
		return "never"
	end
	local n = 1 / p
	return "1 in " .. (if n >= 100 then string.format("%d", math.floor(n + 0.5)) else string.format("%.1f", n))
end

local function describe(r)
	local parts = {}
	if r.coins and r.coins > 0 then
		table.insert(parts, "coins " .. r.coins)
	end
	if r.reach then
		table.insert(parts, "reach +" .. r.reach .. "m")
	end
	if r.luck then
		table.insert(parts, "luck +" .. math.floor(r.luck * 100 + 0.5) .. "%")
	end
	for id, n in r.boost or {} do
		table.insert(parts, string.format("boost %s %ds", id, n))
	end
	for _, k in { "title", "decoration", "cosmetic" } do
		if r[k] then
			table.insert(parts, k .. " " .. r[k])
		end
	end
	return table.concat(parts, " + ")
end

-- The price straight from the config tables, checked against every buy (independent of EconModel.upgradeCost).
local function configPrice(name, levelBefore)
	if name == "rod" then
		return Economy.rods[levelBefore + 2].price
	elseif name == "train" then
		return Economy.pond[levelBefore + 2].price
	end
	local u = Economy.upgrades[name]
	if u.prices then
		return u.prices[levelBefore + 1]
	end
	return Formulas.niceRound(Formulas.expCost(u.base, u.growth, levelBefore))
end

local function run(persona: string, seed: number, hours: number)
	local knobs = table.clone(DEFAULT)
	for k, v in assert(PERSONAS[persona], "unknown persona " .. persona) do
		knobs[k] = v
	end
	local K = knobs
	math.randomseed(seed)
	local m = EconModel.new({
		swimmers = K.swimmers,
		grade = K.grade,
		castOverhead = K.castOverhead,
		backfillEvery = K.backfillEvery,
		sellMode = K.sellMode,
	})
	local s = m.s
	local castCount = 0
	local errors = {}

	local rows = {
		"t_sec,t_clock,event,detail,coins_before,coins_after,cost,reach_m,region,income_per_s,luck_mult,tank_used,"
			.. "tank_cap,rod,hook_level,income_level,pond_level,unique_found,total_caught",
	}
	local function csv(v)
		v = tostring(v)
		if string.find(v, '[,"\n]') then
			return '"' .. string.gsub(v, '"', '""') .. '"'
		end
		return v
	end
	local function log(event, detail, delta, cost, luck)
		local after = s.coins
		local region = EconModel.eggIndexAt(s.reach)
		table.insert(
			rows,
			table.concat({
				tostring(s.t),
				clock(s.t),
				event,
				csv(detail or ""),
				string.format("%.0f", after - (delta or 0)),
				string.format("%.0f", after),
				if cost then string.format("%.0f", cost) else "",
				string.format("%.0f", s.reach),
				tostring(region),
				string.format("%.1f", m.incomePerSecond()),
				string.format("%.3f", luck or m.castLuck(s.reach, region)),
				tostring(#s.pens),
				tostring(m.penCap()),
				Economy.rods[s.levels.rod + 1].id,
				tostring(s.levels.reel),
				tostring(s.levels.income),
				tostring(s.levels.train),
				tostring(m.found),
				tostring(s.hatches),
			}, ",")
		)
		if after < -1e-6 then
			table.insert(errors, string.format("negative coins %.2f at %d (%s)", after, s.t, event))
		end
	end

	local funnelAt = {}
	local function funnel(step)
		if funnelAt[step] == nil then
			assert(Funnel.stepIndex(step), "unknown funnel step " .. step)
			funnelAt[step] = s.t
			log("funnel", string.format("%02d %s", Funnel.stepIndex(step) :: number, step))
		end
	end

	-- summary accumulators
	local rodAt, buysPer10, byType = {}, {}, {}
	local lastBuy, longestGap, longestGapAt, longestGapItem = 0, 0, 0, ""
	local recentExcess = {} -- { t, income } of fish that did not make the tank, for valueOf("pens")
	local regionFirst, regionComplete, secretAt = {}, {}, {}
	local claimsByKind = {}
	local soldCoins, soldCount = 0, 0

	m.on = function(kind, info)
		if kind == "catch" then
			log(
				"catch",
				string.format(
					"%s | %s | %s (base %s) | size %s | mutation %s | shine %s | tag %s | income %d/s | region %d%s%s",
					info.species,
					info.rarity,
					oneIn(info.chance),
					oneIn(info.baseChance),
					info.size,
					info.mutation,
					info.shine,
					info.grade,
					info.income,
					info.region,
					if info.backfill then " | backfill" else "",
					if info.pityForced then " | pity" else ""
				),
				0,
				nil,
				info.luck
			)
		elseif kind == "index" then
			log("index_entry", string.format("%s %s (#%d)", info.species, info.variant, info.found))
		elseif kind == "place" then
			log(
				"place",
				string.format(
					"%s income %d/s%s",
					info.action,
					info.income,
					if info.out then string.format(" (pushed out %d/s)", info.out) else ""
				)
			)
			funnel("first_fish_placed_in_tank")
		elseif kind == "bag" then
			log("bag", string.format("%s income %d/s kept in bag (%d)", info.why, info.income, #s.bag))
			table.insert(recentExcess, { s.t, info.income })
		elseif kind == "sell" then
			soldCoins += info.price
			soldCount += 1
			if info.why ~= "bulk" then
				log("sell", string.format("single (%s) income %d/s", info.why, info.income), info.price, info.price)
				table.insert(recentExcess, { s.t, info.income })
			end
		elseif kind == "buy" then
			local name = info.name
			local gap = s.t - lastBuy
			if gap > longestGap and s.t > 0 then
				longestGap, longestGapAt, longestGapItem = gap, s.t, name
				log("stall", string.format("waited %ds for next affordable upgrade (%s), new longest", gap, name))
			elseif gap >= 300 then
				log("stall", string.format("waited %ds for next affordable upgrade (%s)", gap, name))
			end
			lastBuy = s.t
			local label = if name == "rod"
				then Economy.rods[info.level + 1].name
				elseif name == "train" then "Pond"
				elseif name == "reel" then "Fishing Hook"
				elseif name == "pens" then "Tank slot " .. m.penCap()
				elseif name == "income" then "Income"
				else name:sub(1, 1):upper() .. name:sub(2)
			log(BUY_EVENT[name], string.format("%s level %d", label, info.level), -info.cost, info.cost)
			local b = s.t // 600 + 1
			buysPer10[b] = (buysPer10[b] or 0) + 1
			local bt = byType[name] or { count = 0, coins = 0 }
			bt.count += 1
			bt.coins += info.cost
			byType[name] = bt
			funnel("first_upgrade_bought")
			if name == "rod" then
				rodAt[Economy.rods[info.level + 1].id] = s.t
				log("equip_rod", Economy.rods[info.level + 1].name)
				funnel("first_rod_bought")
			elseif name == "train" then
				funnel("first_pond_upgrade")
			end
		elseif kind == "claim" then
			local ev = if info.kind == "daily"
				then "quest_daily"
				elseif info.kind == "weekly" then "quest_weekly"
				elseif info.kind == "playtime" then "playtime_gift"
				else info.kind
			local name = if info.kind == "playtime"
				then "gift at " .. clock(info.reward.at)
				elseif info.kind == "milestone" then string.format("%d discoveries", info.id)
				else tostring(info.reward.name or info.id)
			local d = describe(info.reward)
			if info.coins > 0 and not (info.reward.coins and info.reward.coins == info.coins) then
				d ..= " (paid " .. info.coins .. " coins)"
			end
			log(ev, name .. ": " .. d, info.coins)
			claimsByKind[ev] = (claimsByKind[ev] or 0) + 1
			if info.kind == "daily" or info.kind == "weekly" then
				funnel("first_quest_claimed")
			elseif info.kind == "playtime" then
				funnel("first_playtime_gift_claimed")
			end
		elseif kind == "opens" then
			log("region_unlocked", string.format("%d %s (%dm)", info.region, info.name, Eggs[info.region].minDepth))
			for _, n in { 2, 3, 5, 8 } do
				if info.region == n then
					funnel("reached_region_" .. n)
				end
			end
		elseif kind == "region" then
			regionFirst[info.region] = s.t
			log("region_first_catch", string.format("%d %s", info.region, info.name))
		elseif kind == "region_complete" then
			regionComplete[info.region] = s.t
			log(
				"region_completed",
				string.format("%d %s (+%dm reach)", info.region, Eggs[info.region].name, info.reach)
			)
		elseif kind == "secret" then
			secretAt[info.region] = s.t
			log("secret_found", string.format("%s in %d %s", info.species, info.region, Eggs[info.region].name))
		end
	end

	-- Estimated coins per second gained by the next level of `name` (heuristic for the value buyers).
	local function valueOf(name)
		local base = math.max(m.incomePerSecond(), 1)
		local L = s.levels
		if name == "income" then
			local p = Economy.upgrades.income.totals
			return base * (Formulas.incomeMultiplier(L.income + 1, p) / Formulas.incomeMultiplier(L.income, p) - 1)
		elseif name == "pens" then
			local best = 0
			for _, e in recentExcess do
				if s.t - e[1] <= 300 then
					best = math.max(best, e[2])
				end
			end
			return best * Formulas.incomeMultiplier(L.income, Economy.upgrades.income.totals)
		elseif name == "water" then
			local A = require("../src/shared/Config/Aquarium")
			local w, w2 = A.water[L.water + 1].coins, A.water[L.water + 2].coins
			return base * (w2 - w) / (1 + w + m.regionBonus())
		elseif name == "plants" then
			local A = require("../src/shared/Config/Aquarium")
			local p, p2 = A.plants[L.plants + 1].luck, A.plants[L.plants + 2].luck
			return base * (p2 - p) / (1 + p) * 0.5
		elseif name == "rod" then
			return base * (Economy.rods[L.rod + 2].real / Economy.rods[L.rod + 1].real - 1) * 0.5
		elseif name == "reel" then
			return base * 0.03
		elseif name == "train" then
			if not m.nextZoneOutOfReach() then
				return 0
			end
			return base * 0.5 * math.min(Economy.pond[L.train + 2].reach / Economy.pond[L.train + 1].reach - 1, 1)
		end
		return 0
	end

	local function chooseBuy(): string?
		local names = EconModel.UPGRADES
		local function cost(n)
			return m.upgradeCost(n) * K.buyMargin
		end
		local function cheapestOf(list, except)
			local best, c = nil, math.huge
			for _, n in list do
				if not (except and table.find(except, n)) and cost(n) < c then
					best, c = n, cost(n)
				end
			end
			return best, c
		end
		local inc = math.max(m.incomePerSecond(), 1e-9)
		local function soon(c)
			return (c - s.coins) / inc <= K.saveCap
		end
		local newbie = s.t < K.newbieUntil
		if K.buy == "cheapest" or newbie then
			local n, c = cheapestOf(names)
			return if n and s.coins >= c then n else nil
		elseif K.buy == "priority" then
			local n, c = cheapestOf(K.priority)
			if n and s.coins >= c then
				return n
			elseif n and c < math.huge and soon(c) then
				return nil -- saving for it
			end
			local o, oc = cheapestOf(names, K.priority)
			return if o and s.coins >= oc then o else nil
		else -- value
			local best, bestScore, bestAff, bestAffScore = nil, -1, nil, -1
			for _, n in names do
				local c = cost(n)
				if c < math.huge then
					local score = valueOf(n) / math.max(c, 1)
					if score > bestScore then
						best, bestScore = n, score
					end
					if s.coins >= c and score > bestAffScore then
						bestAff, bestAffScore = n, score
					end
				end
			end
			if best and s.coins >= cost(best) then
				return best
			elseif best and soon(cost(best)) then
				return nil
			end
			if bestAff then
				return bestAff
			end
			-- nothing has a value yet (no income): take the cheapest
			local n, c = cheapestOf(names)
			return if n and s.coins >= c then n else nil
		end
	end

	-- session
	local endT = math.floor(hours * 3600)
	s.t = 0
	log("session_start", string.format("persona %s seed %d hours %s", persona, seed, tostring(hours)))
	funnel("joined")
	log("daily_reward", "day 1 streak: " .. describe(Quests.streak[1]))
	local checkpoints = {}
	local prevCoins = 0
	for t = 0, endT do
		m.accrue(t)
		if s.earned > 0 then
			funnel("first_coins_earned")
		end
		if t % K.claimEvery == 0 then
			m.claimRewards(t, true)
			m.claimPlaytimeUpTo(t)
		end
		local newbie = t < K.newbieUntil
		local idle = K.idleShare > 0 and (t % 600) >= 600 * (1 - K.idleShare)
		local share = if t < K.trainStopAt then K.trainShare else 0
		local training = not idle and m.nextZoneOutOfReach() and (t % 120) >= 120 * (1 - share)
		if training then
			m.train(t)
		elseif not idle and t >= s.nextCast then
			local mistake = newbie and math.random() < K.mistakes
			local grade = if mistake then 1 else K.grade
			castCount += 1
			local region = EconModel.eggIndexAt(s.reach)
			log(
				"cast",
				string.format(
					"cast %d to region %d, meter x%.1f%s, watching %d fish",
					castCount,
					region,
					grade,
					if mistake then " (missed meter, random fish)" else "",
					K.swimmers
				),
				0,
				nil,
				m.castLuck(s.reach, region) * grade
			)
			if castCount == 1 then
				funnel("first_cast_meter")
				funnel("first_cast_done")
				funnel("first_fish_picked")
				funnel("first_hatch_revealed")
			end
			local dur = m.cast({ grade = grade, pick = if mistake then "random" else K.pick })
			s.nextCast = t + dur * K.actionMult * (if newbie then K.newbieMult else 1)
		end
		m.updateRegions(t)
		if K.sellMode == "keep" and t > 0 and t % K.sellEvery == 0 and #s.bag > 0 and not idle then
			local before = s.coins
			local n = #s.bag
			m.sellBag()
			log("sell_excess", string.format("sold %d extra fish at the stand", n), s.coins - before, s.coins - before)
		end
		if not idle and t % K.shopEvery == 0 and not (newbie and math.random() < K.mistakes) then
			for _ = 1, 50 do
				local n = chooseBuy()
				if not n then
					break
				end
				local lvl = s.levels[n]
				local expect = configPrice(n, lvl)
				local paid = m.buy(n)
				if paid ~= expect then
					table.insert(errors, string.format("%s level %d cost %s, config says %s", n, lvl + 1, paid, expect))
				end
				if s.levels[n] > Economy.upgrades[n].maxLevel then
					table.insert(errors, string.format("%s bought past max (%d)", n, s.levels[n]))
				end
			end
		end
		for _, sec in { 600, 1800, 3600 } do
			if t == sec then
				funnel(
					if sec == 600
						then "ten_minutes_played"
						elseif sec == 1800 then "thirty_minutes_played"
						else "one_hour_played"
				)
			end
		end
		if t > 0 and t % 60 == 0 then
			log("snapshot", string.format("coins %+.0f in the last minute", s.coins - prevCoins))
			prevCoins = s.coins
		end
		if t % 60 == 0 and table.find(CHECKPOINT_MIN, t // 60) then
			checkpoints[tostring(t // 60)] = {
				coins = s.coins,
				earned = s.earned,
				income_per_s = m.incomePerSecond(),
				reach_m = s.reach,
				region = EconModel.eggIndexAt(s.reach),
				unique_found = m.found,
				purchases = (function()
					local n = 0
					for _, v in byType do
						n += v.count
					end
					return n
				end)(),
			}
		end
	end
	log("session_end", string.format("%d casts, %d fish sold for %.0f coins", castCount, soldCount, soldCoins))

	local function map(t)
		local out = {}
		for k, v in t do
			out[tostring(k)] = v
		end
		return out
	end
	local per10 = {}
	for b = 1, math.ceil(endT / 600) do
		per10[b] = buysPer10[b] or 0
	end
	local totalBuys = 0
	for _, v in byType do
		totalBuys += v.count
	end
	local summary = {
		persona = persona,
		seed = seed,
		hours = hours,
		knobs = (function()
			local k = {}
			for n, v in K do
				k[n] = if v == math.huge then "never" else v
			end
			return k
		end)(),
		region_unlock_sec = map(m.opened),
		region_first_catch_sec = map(regionFirst),
		region_complete_sec = map(regionComplete),
		secret_found_sec = map(secretAt),
		rod_sec = rodAt,
		funnel_sec = funnelAt,
		purchases_per_10min = per10,
		purchases_total = totalBuys,
		purchases_by_type = byType,
		longest_gap_sec = longestGap,
		longest_gap_at_sec = longestGapAt,
		longest_gap_item = longestGapItem,
		checkpoints = checkpoints,
		claims = claimsByKind,
		final = {
			coins = s.coins,
			earned = s.earned,
			income_per_s = m.incomePerSecond(),
			reach_m = s.reach,
			region = EconModel.eggIndexAt(s.reach),
			levels = s.levels,
			rod = Economy.rods[s.levels.rod + 1].id,
			unique_found = m.found,
			casts = castCount,
			sold_count = soldCount,
			sold_coins = soldCoins,
			bag = #s.bag,
			train_seconds = s.trainSeconds,
		},
		sanity_errors = errors,
	}
	local dir = `out/playtests/{persona}/seed{seed}`
	fs.writeDir(dir)
	fs.writeFile(dir .. "/events.csv", table.concat(rows, "\n") .. "\n")
	fs.writeFile(dir .. "/summary.json", serde.encode("json", summary, true))
	return summary, #rows - 1
end

local function fmt(sec)
	return if sec then clock(sec) else "never"
end

local who = process.args[1] or "optimal"
local seed = tonumber(process.args[2]) or 1
local hours = tonumber(process.args[3]) or 8
local list = if who == "all" then ORDER else { who }
local bad = 0
print(
	string.format(
		"%-15s %9s %9s %9s %8s %6s %7s  %s",
		"persona",
		"region5",
		"region8",
		"region16",
		"longest",
		"buys",
		"events",
		"sanity"
	)
)
for _, p in list do
	local sm, n = run(p, seed, hours)
	local o = sm.region_unlock_sec
	bad += #sm.sanity_errors
	print(
		string.format(
			"%-15s %9s %9s %9s %8s %6d %7d  %s",
			p,
			fmt(o["5"]),
			fmt(o["8"]),
			fmt(o["16"]),
			fmt(sm.longest_gap_sec),
			sm.purchases_total,
			n,
			if #sm.sanity_errors == 0
				then "ok"
				else table.concat(sm.sanity_errors, "; ", 1, math.min(3, #sm.sanity_errors))
		)
	)
end
if bad > 0 then
	process.exit(1)
end
