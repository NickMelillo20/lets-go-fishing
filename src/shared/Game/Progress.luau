--!strict
-- Boosts, cast timing, shop prices, daily quests and login streak. Shared so the client shows
-- exactly what the server will do.

local Shared = script.Parent.Parent
local AnimalStats = require(script.Parent.AnimalStats)
local Economy = require(Shared.Config.Economy)
local Quests = require(Shared.Config.Quests)
local Shop = require(Shared.Config.Shop)
local Formulas = require(Shared.Util.Formulas)
local Playtime = require(Shared.Util.Playtime)

local DAY = 86400
local WEEK = DAY * 7

local Progress = {}

function Progress.day(t: number): number
	return t // DAY
end

-- UTC week number (weeks start on Thursday, the Unix epoch's weekday; fine for a weekly reset).
function Progress.week(t: number): number
	return t // WEEK
end

function Progress.secondsToNextWeek(t: number): number
	return WEEK - t % WEEK
end

-- Base-speed seconds into the dive when swimmer i (of n) appears: 3 at once, the rest spread out.
-- Server (FishingService) and client (DiveScene) both use it.
function Progress.diveSpawnAt(i: number, n: number, duration: number): number
	if i <= 3 then
		return 0
	end
	return (i - 3) / math.max(1, n - 2) * math.max(0, duration - 1.2)
end

function Progress.secondsToNextDay(t: number): number
	return DAY - t % DAY
end

function Progress.boostLeft(data: any, id: string, now: number): number
	return math.max(0, (data.boosts[id] or 0) - now)
end

function Progress.boostMult(data: any, id: string, now: number): number
	if id == "reach" and Progress.boostLeft(data, "reach3", now) > 0 then
		return 3 -- replaces a running 2x, does not multiply with it
	end
	return if Progress.boostLeft(data, id, now) > 0 then Economy.boostMult else 1
end

-- Every timed boost in display order, and its name: "2x Luck", "3x Reach".
Progress.boostIds = { "luck", "coins", "reach", "reach3" }
function Progress.boostName(id: string): string
	return if id == "reach3" then "3x Reach" else `{Economy.boostMult}x {id:sub(1, 1):upper()}{id:sub(2)}`
end

-- Luck on top of the rod and depth: timed boost, game passes, collection, plants, Lucky Waters.
function Progress.luckBonus(data: any, now: number, passLuck: number, eventLuck: number): number
	return Progress.boostMult(data, "luck", now)
		* passLuck
		* AnimalStats.collectionLuck(data)
		* AnimalStats.plantLuck(data)
		* eventLuck
end

-- Adds each granted boost's seconds on top of any time left.
function Progress.grant(data: any, grants: { [string]: number }, now: number)
	for id, n in grants do
		if id == "superCast" then
			data.superCasts = (data.superCasts or 0) + n -- tokens, not seconds
		else
			data.boosts[id] = math.max(data.boosts[id] or 0, now) + n
		end
	end
end

-- "2x Luck 1h + 2x Coins 15m" (sep joins the parts)
function Progress.describeGrants(grants: { [string]: number }, sep: string?): string
	local parts = {}
	for _, id in Progress.boostIds do
		local s = grants[id]
		if s then
			local time = if s >= 3600 then `{s // 3600}h` else `{s // 60} min`
			table.insert(parts, `{Progress.boostName(id)} {time}`)
		end
	end
	if grants.superCast then
		table.insert(parts, `🌟 {grants.superCast} Super Lucky Cast`)
	end
	return table.concat(parts, sep or " + ")
end

-- Meter value 0..1 at `elapsed` s after it starts: ping-pong 0 -> 1 -> 0.
function Progress.meterValue(elapsed: number): number
	local t = (elapsed / Economy.fishing.meter.period) % 1
	return 1 - math.abs(1 - 2 * t)
end

function Progress.grade(value: number): any
	for _, g in Economy.fishing.meter.grades do
		if value >= g.at then
			return g
		end
	end
	return Economy.fishing.meter.grades[#Economy.fishing.meter.grades]
end

-- Seconds from the start of the hatch to the name landing (Economy.reveal).
-- qRank: quality tiers climbed, one step each; special: a size or mutation to show.
function Progress.revealSeconds(qRank: number, special: boolean): number
	local r = Economy.reveal
	local t = r.slam + r.bounce * r.bounces + r.climb * qRank + r.color + r.name
	for _, flip in r.flips do
		t += flip
	end
	return t + (if special then r.special else 0)
end

-- Coins worth `seconds` of the player's current income, at least `min`.
function Progress.incomeCoins(data: any, seconds: number?, min: number?): number
	return math.floor(math.max(min or 0, AnimalStats.playerRate(data) * (seconds or 0)))
end

-- Coins a reward pays (quest, achievement, milestone, daily): income-scaled + flat, rounded to end in 0 or 5.
function Progress.rewardCoins(data: any, r: any): number
	local coins = if r.coinSeconds or r.minCoins then Progress.incomeCoins(data, r.coinSeconds, r.minCoins) else 0
	return Formulas.niceRound(coins + (r.coins or 0))
end

local items: { [string]: any } = {}
for _, list in { Shop.coin, Shop.robux, Shop.passes } do
	for _, item in list do
		items[item.id] = item
	end
end
Progress.shopItem = items

function Progress.shopPrice(data: any, item: any): number
	return Progress.incomeCoins(data, item.incomeSeconds, item.minCoins)
end

-- Today's / this week's quests from the pools: the same picks on server and client.
function Progress.dailyQuests(day: number): { any }
	return Formulas.seededPick(Quests.daily, (Quests :: any).dailyCount, day)
end

function Progress.weeklyQuests(week: number): { any }
	-- offset so a week's picks don't mirror the daily picks of day == week
	return Formulas.seededPick(Quests.weekly, (Quests :: any).weeklyCount, week + 1e6)
end

-- Active quests of a period (data.quests or data.weekly).
function Progress.periodQuests(data: any, period: any): { any }
	return if period == data.weekly then Progress.weeklyQuests(period.week) else Progress.dailyQuests(period.day)
end

-- A quest's goal. goalSeconds = seconds of the player's current income, at least q.goal, so coin
-- quests keep pace late game (the goal follows income as it grows during the period).
function Progress.questTarget(q: any, data: any): number
	return if q.goalSeconds then Progress.incomeCoins(data, q.goalSeconds, q.goal) else q.goal
end

-- period = data.quests (daily) or data.weekly: progress = stat growth since the period's base.
function Progress.questProgress(data: any, q: any, period: any?): number
	local p = period or data.quests
	local base = p.base[q.stat] or 0
	return math.clamp((data.stats[q.stat] or 0) - base, 0, Progress.questTarget(q, data))
end

function Progress.questClaimable(data: any, q: any, period: any?): boolean
	local p = period or data.quests
	if Progress.questProgress(data, q, p) < Progress.questTarget(q, data) or p.claimed[q.id] then
		return false
	end
	for _, active in Progress.periodQuests(data, p) do
		if active.id == q.id then
			return true
		end
	end
	return false
end

function Progress.achievementClaimable(data: any, q: any): boolean
	return not data.achievements[q.id] and AnimalStats.achievementProgress(data, q) >= q.goal
end

-- Anything in the Rewards panel to claim (milestones, achievements).
function Progress.anyReward(data: any): boolean
	if #AnimalStats.claimableMilestones(data) > 0 then
		return true
	end
	for _, q in Quests.achievements do
		if Progress.achievementClaimable(data, q) then
			return true
		end
	end
	return false
end

-- Calendar day the next login reward is for (1..), or nil if today's is already claimed.
-- Missing a day resets the streak to day 1 (user call, 2026-12-16).
function Progress.dailyNext(data: any, now: number): number?
	local today = Progress.day(now)
	if data.daily.day == today then
		return nil
	end
	return if data.daily.day == today - 1 then data.daily.streak + 1 else 1
end

function Progress.dailyReward(streakDay: number): any
	return Quests.streak[(streakDay - 1) % #Quests.streak + 1]
end

-- Adds play seconds (server tick), resetting on a new UTC day. Returns true if the client should be
-- synced now: the day rolled or a gift tier was just reached.
function Progress.playtimeTick(data: any, now: number, seconds: number): boolean
	local p, changed = Playtime.tick(data.playtime, Progress.day(now), seconds, Economy.playtime)
	data.playtime = p
	return changed
end

-- Indexes of playtime gifts (Economy.playtime) reached today and not yet claimed.
function Progress.playtimeClaimable(data: any, now: number?): { number }
	return Playtime.claimable(data.playtime, Progress.day(now or os.time()), Economy.playtime)
end

-- Anything to claim inside the Quests menu: daily reward or a quest (its "!" badge). Playtime gifts have their own tile.
function Progress.anyClaimable(data: any, now: number): boolean
	if Progress.dailyNext(data, now) ~= nil then
		return true
	end
	local today = data.quests.day == Progress.day(now)
	for _, q in if today then Progress.dailyQuests(data.quests.day) else {} do
		if Progress.questClaimable(data, q) then
			return true
		end
	end
	if data.weekly.week == Progress.week(now) then
		for _, q in Progress.weeklyQuests(data.weekly.week) do
			if Progress.questClaimable(data, q, data.weekly) then
				return true
			end
		end
	end
	return false
end

return Progress
