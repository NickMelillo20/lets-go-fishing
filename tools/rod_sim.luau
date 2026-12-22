-- Run: lune run tools/rod_sim.luau [seeds=5] [hours=20]
-- What the rod is worth: the same free player (cheapest upgrade first, 40% of the time at the pond) with the matching
-- rod, with rods kept one region behind, and with no rods at all. Prints the median time each region opens and, for
-- the matching player, the rod in hand and the share of the region's Reach that came from rewards.
local process = require("@lune/process")
local Economy = require("../src/shared/Config/Economy")
local Eggs = require("../src/shared/Config/Eggs")
local EconModel = require("./EconModel")

local SEEDS, HOURS = tonumber(process.args[1]) or 5, tonumber(process.args[2]) or 20
local SHOWN = { 2, 3, 4, 5, 8, 12, 16, 20 }

-- region that rod n (1 = Twig) is made for; before rods had a region: spread evenly
local function regionOf(n: number): number
	local rod: any = Economy.rods[n]
	return rod.region or (1 + (n - 1) * 19 / (#Economy.rods - 1))
end

local function run(seed: number, policy: string)
	math.randomseed(seed)
	local m = EconModel.new({
		swimmers = 8,
		grade = 1.5,
		castOverhead = 18,
		backfillEvery = 4,
		passLuck = if policy == "charms" then 3 else 1,
	})
	local s = m.s
	local catches, found, lastCatch = {}, {}, 0
	local rods, rewards, last, lastReward = {}, {}, { 0 }, 0
	local buys, wait, waitAt, lastRod = 0, 0, 0, nil
	local longest = 0
	m.on = function(kind, info)
		if kind == "opens" and info.region > 1 then
			rods[info.region] = s.levels.rod + 1
			local egg = Eggs[info.region]
			local gap = egg.minDepth - Eggs[info.region - 1].minDepth
			rewards[info.region] = (s.rewardReach - lastReward) / gap * 100
			catches[info.region] = (s.catchReach - lastCatch) / gap * 100
			found[info.region] = m.found
			lastReward, lastCatch = s.rewardReach, s.catchReach
			last[info.region] = s.t
		end
	end
	for t = 0, HOURS * 3600 do
		m.accrue(t)
		m.claimRewards(t)
		if
			m.nextZoneOutOfReach()
			and t % 120
				>= 120 * (1 - (if policy == "pond75" then 0.75 elseif policy == "pond15" then 0.15 else 0.4))
		then
			m.train(t)
		elseif t >= s.nextCast then
			s.nextCast = t + m.cast()
		end
		m.updateRegions(t)
		local best, cost = nil, math.huge
		for name in s.levels do
			local c = m.upgradeCost(name)
			if name == "rod" and c < math.huge then
				if
					policy == "none"
					or (policy == "behind" and regionOf(s.levels.rod + 2) > EconModel.eggIndexAt(s.reach) - 1)
				then
					c = math.huge
				end
			end
			if policy == "no " .. name then
				c = math.huge
			end
			if c < cost then
				best, cost = name, c
			end
		end
		if best and s.coins >= cost then
			m.buy(best)
			if last[20] == nil and t > 60 and t - waitAt > longest then
				longest = t - waitAt
			end
			waitAt = t
			buys += if t <= 600 then 1 else 0
			if s.levels.rod + 1 == #Economy.rods and not lastRod then
				lastRod = t
			end
		end
		if last[20] and (lastRod or policy ~= "match") then
			break
		end
	end
	return {
		opens = last,
		rods = rods,
		rewards = rewards,
		catches = catches,
		found = found,
		buys = buys,
		longest = longest,
		lastRod = lastRod,
	}
end

local function median(list: { number }): number
	table.sort(list)
	return list[(#list + 1) // 2]
end
local function clock(sec: number): string
	return if sec == math.huge
		then "never"
		elseif sec < 5400 then string.format("%.1fm", sec / 60)
		else string.format("%.2fh", sec / 3600)
end

for _, policy in { "match", "behind", "none", "no reel", "no plants", "charms", "pond75", "pond15" } do
	local runs = {}
	for seed = 1, SEEDS do
		runs[seed] = run(seed, policy)
	end
	local function of(f): number
		local list = {}
		for _, r in runs do
			table.insert(list, f(r) or math.huge)
		end
		return median(list)
	end
	local out = {}
	for _, i in
		if policy == "match"
			then nil or { 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20 }
			else SHOWN
	do
		table.insert(
			out,
			`{i}:{clock(of(function(r)
				return r.opens[i]
			end))}`
		)
	end
	print(policy, table.concat(out, " "))
	print(
		"",
		`buys in 10 min {of(function(r)
			return r.buys
		end)}, longest wait {clock(of(function(r)
			return r.longest
		end))}, last rod {clock(of(function(r)
			return r.lastRod
		end))}`
	)
	if policy == "match" then
		for title, key in
			{
				["rod in hand when it opens"] = "rods",
				["% of the way from rewards"] = "rewards",
				["% of the way from catches"] = "catches",
				["index entries"] = "found",
			}
		do
			local list = {}
			for i = 2, 20 do
				table.insert(
					list,
					`{i}:{math.floor(of(function(r)
						return r[key][i]
					end))}`
				)
			end
			print(title, table.concat(list, " "))
		end
	end
end
