--!strict
-- Boosts, shop items, daily quests and login streak. Shared so the client shows
-- exactly what the server will do.

local Shared = script.Parent.Parent
local AnimalStats = require(script.Parent.AnimalStats)
local Economy = require(Shared.Config.Economy)
local Quests = require(Shared.Config.Quests)
local Shop = require(Shared.Config.Shop)
local LureConfig = require(Shared.Config.Lures)
local Christmas = require(Shared.Config.Christmas)
local Grades = require(Shared.Config.Grades)
local Mutations = require(Shared.Config.Mutations)
local Rarities = require(Shared.Config.Rarities)
local Sizes = require(Shared.Config.Sizes)
local ChristmasRules = require(Shared.Util.Christmas)
local Formulas = require(Shared.Util.Formulas)
local Genetics = require(Shared.Util.Genetics)
local Lures = require(Shared.Util.Lures)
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

-- What the tank income is multiplied by right now. withFriend = the player attribute "WithFriend" (FriendService).
function Progress.coinMult(data: any, now: number, withFriend: boolean): number
	return Progress.boostMult(data, "coins", now) * (if withFriend then Economy.friends.coins else 1)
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
		* AnimalStats.christmasMult(data, "luck")
		* eventLuck
end

export type LuckPiece = { id: string, mult: number }

-- The lures a player casts with, in shown order: those of the rod in hand, then the paid ones they own.
-- perks[<lure id>] = true for an owned paid lure (server: data.receipts, client: the player attribute of that name).
function Progress.lures(data: any, perks: { [string]: any }): { string }
	local ids = table.clone(LureConfig.sets[AnimalStats.rod(data).id])
	for _, id in LureConfig.paid do
		if perks[id] then
			table.insert(ids, id)
		end
	end
	return ids
end

-- The total these lures usually roll (the middle one), for the HUD. Kept per set: the HUD asks every second.
local usual: { [string]: number } = {}
function Progress.lureLuck(ids: { string }): number
	local key = table.concat(ids, ",")
	usual[key] = usual[key] or Lures.median(LureConfig.types, ids)
	return usual[key]
end

-- The luck of a catch: its lures x its luck pieces. The number on screen, and what decides the quality of the fish.
function Progress.luckTotal(rolled: { Lures.Rolled }?, pieces: { LuckPiece }?): number
	local total = Lures.product(rolled or {})
	for _, piece in pieces or {} do
		total *= piece.mult
	end
	return total
end

-- Prismatic Egg: size, tag and mutation tables of one hatch at a lure roll's quality luck (HatchService rolls on these).
function Progress.prismaticQuality(luck: number): { sizes: { any }, grades: { any }, mutations: { any } }
	luck = math.max(1, luck) -- a paid egg never rolls worse than the plain tables
	local boost = Economy.prismaticEgg.luck * luck
	return {
		sizes = Genetics.luckyEntries(Sizes, boost),
		grades = Genetics.luckyEntries(Grades, boost),
		mutations = Genetics.qualityEntries(Mutations, luck),
	}
end

-- The exact odds of those tables over every roll these lures can make: what the shop card shows. perks = the paid lures.
function Progress.prismaticQualityOdds(data: any, perks: { [string]: any }): { [string]: { Genetics.Entry } }
	local odds: { [string]: { Genetics.Entry } } = {}
	for total, p in Lures.totals(LureConfig.types, Progress.lures(data, perks)) do
		for name, entries in Progress.prismaticQuality(Lures.quality(total, LureConfig.quality)) do
			local sums = odds[name]
			if not sums then
				sums = {}
				odds[name] = sums
			end
			for i, c in Genetics.chances(entries) do
				local e = sums[i] or { id = c.id, weight = 0 }
				e.weight += p * c.chance
				sums[i] = e
			end
		end
	end
	return odds
end

-- What multiplied your luck for one roll, for the luck roll before the hatch (client LuckRoll): { id, mult } in the order
-- they are played, at most 2 decimals each; anything at x1 is left out. The rod is not in it: its lures are
-- (result.lures), and the total shown is product of lures x product of these. extras: the caller's own (cast grade,
-- super cast, Prismatic Egg).
function Progress.luckPieces(
	data: any,
	depth: number,
	now: number,
	passLuck: number,
	eventLuck: number,
	extras: { LuckPiece }
): { LuckPiece }
	local fit = AnimalStats.rodFit(data, select(2, AnimalStats.eggAt(depth)))
	local all: { LuckPiece } = {
		{ id = "depth", mult = AnimalStats.castLuck(data, depth) / fit },
		{ id = "rod", mult = fit }, -- only shown while the rod is behind the region
		{ id = "rewards", mult = AnimalStats.collectionLuck(data) },
		{ id = "plants", mult = AnimalStats.plantLuck(data) },
		{ id = "christmas", mult = AnimalStats.christmasMult(data, "luck") },
		{ id = "charms", mult = passLuck },
		{ id = "boost", mult = Progress.boostMult(data, "luck", now) },
		{ id = "waters", mult = eventLuck },
	}
	table.move(extras, 1, #extras, #all + 1, all)
	local out: { LuckPiece } = {}
	for _, p in all do
		local mult = math.floor(p.mult * 100 + 0.5) / 100
		if mult ~= 1 then
			table.insert(out, { id = p.id, mult = mult })
		end
	end
	return out
end

-- Seconds of the luck roll and its pace (Economy.reveal.luck): the slow one only for a fish that is rare where it lives
-- (or a Secret). lures = result.lures, none for a Christmas Egg. LuckRoll plays the pace squeezed into the seconds.
-- It reads nothing the player cannot see yet: they picked the fish, its tag and variant are still hidden.
function Progress.luckSeconds(animal: any, pieces: { LuckPiece }?, lures: { Lures.Rolled }?): (number, any)
	local r = Economy.reveal.luck
	local rare = AnimalStats.isTop(animal.rarity)
		or AnimalStats.isEvent(animal.species)
		or (
			AnimalStats.rarity[animal.rarity].order >= 3
			and AnimalStats.tierShare(AnimalStats.speciesRegion[animal.species], animal.rarity) <= r.share
		)
	local pace = if rare then r.rare else r.common
	local n, m = #(lures or {}), #(pieces or {})
	if n + m == 0 then
		return 0, pace
	end
	local seconds = pace.intro + pace.piece * m + pace.outro
	if n > 0 then
		seconds += pace.first + pace.lure * (n - 1)
	end
	return if rare then seconds else math.min(seconds, r.cap.base + r.cap.lure * n), pace
end

-- Prismatic Egg: the region and tier table one hatch rolls on right now (your deepest region, your cast luck x
-- luckBonus x Economy.prismaticEgg.luck). One source for the server's roll (HatchService.prismaticCandidate) and
-- the odds on the shop card (ShopPanel). luckBonus = Progress.luckBonus(...).
function Progress.prismaticEggEntries(data: any, luckBonus: number): (any, { Genetics.Entry }, number)
	local cfg = Economy.prismaticEgg
	local egg = AnimalStats.eggAt(data.reach)
	local luck = AnimalStats.castLuck(data, AnimalStats.fishingDepth(data, egg.id)) * luckBonus * cfg.luck
	return egg,
		Genetics.premiumEntries(Rarities, egg.rarityWeights, egg.luckyWeights, luck, cfg.topTiers, cfg.minTiers),
		luck
end

-- Christmas Egg: its animals in display order, with the income each would have if it hatched right now. One source for
-- the server's roll (HatchService.christmasCandidate) and the odds the shop shows. chance and percent in %.
export type EggEntry = { species: string, name: string, chance: number, percent: number, income: number }
function Progress.christmasEggEntries(data: any): { EggEntry }
	local best, out = AnimalStats.bestPlainIncome(data), {}
	for _, e in Christmas.egg.animals do
		table.insert(out, {
			species = e.species,
			name = AnimalStats.speciesName(e.species),
			chance = e.chance,
			percent = e.percent,
			income = ChristmasRules.eggIncome(Christmas.egg, best, e.percent),
		})
	end
	return out
end

-- May this shop item be offered now? False only for the Christmas section outside the event.
function Progress.onSale(item: any, now: number): boolean
	return item.section ~= "christmasEgg" or ChristmasRules.active(Christmas, now)
end

-- Adds each granted boost's seconds on top of any time left.
function Progress.grant(data: any, grants: { [string]: number }, now: number)
	for id, n in grants do
		if id == "superCast" then
			data.superCasts = (data.superCasts or 0) + n -- tokens, not seconds
		elseif id == "prismaticEggs" or id == "christmasEggs" then
			data[id] = (data[id] or 0) + n -- tokens, not seconds
		else
			data.boosts[id] = math.max(data.boosts[id] or 0, now) + n
		end
	end
end

-- Reach (m) a reward pays right now: flat, or `gap` = a share of the distance between the player's deepest region and the
-- next one (daily and weekly quests, so they stay worth it at every depth). Never enough to skip a region.
function Progress.rewardReach(data: any, r: any): number
	local _, i = AnimalStats.eggAt(data.reach)
	return math.max(
		r.reach or 0,
		if r.gap then Formulas.niceRound(r.gap * Formulas.regionGap(AnimalStats.eggs, i)) else 0
	)
end

-- Flat Reach (m) from any reward. Returns the regions it opened, shallow first (Config/Eggs entries).
function Progress.addReach(data: any, meters: number): { any }
	if not (meters > 0 and meters < math.huge) then
		return {}
	end
	local before = data.reach
	data.reach += meters
	return Formulas.unlockedBy(AnimalStats.eggs, before, data.reach)
end

-- Reach (m) a Reach pack gives right now (Shop item.reach): a share of the player's Reach, at least `floor`. It never
-- shrinks as Reach grows, so the grant is at least what the card showed.
function Progress.reachPack(data: any, item: any): number
	return math.max(item.reach.floor, Formulas.niceRound(data.reach * item.reach.share))
end

-- Coins one fish sells for (its own income: species, rarity, tag, size, mutation, variant).
function Progress.sellPrice(animal: any): number
	return Formulas.sellPrice(AnimalStats.income(animal), Economy.sell)
end

-- [uid] = true for every excess fish (Formulas.excess). extra = a fish the client knows of before its
-- DataSync (the one just caught), with its uid. pick = Formulas.excess (hatch button) or Formulas.sellAll.
local function excessSet(data: any, pick: any, extra: any?, extraUid: string?): { [string]: boolean }
	local fish = {}
	local function add(uid: string, a: any)
		if AnimalStats.keepsake(a.species) then
			return -- never "extra"
		end
		table.insert(fish, {
			uid = uid,
			key = AnimalStats.discoveryKey(a.species, a.shine),
			income = AnimalStats.income(a),
			at = a.at or 0,
			tank = table.find(data.pens, uid) ~= nil,
		})
	end
	for uid, a in data.animals do
		if uid ~= extraUid then
			add(uid, a)
		end
	end
	if extra then
		add(extraUid or "", extra)
	end
	return pick(fish, #AnimalStats.cleanPens(data) >= AnimalStats.penCap(data))
end

-- Uids SELL ALL sells (SellExcess, stand, My Fish, Hud): bag fish weaker than the weakest tank fish; with free
-- tank slots only those that also have a better copy (Formulas.sellAll).
function Progress.excessUids(data: any): { string }
	local out = {}
	for uid in excessSet(data, Formulas.sellAll) do
		table.insert(out, uid)
	end
	return out
end

-- Hatch SELL button: a weaker duplicate, or (tank full) weaker than every tank fish. Pass its uid (FishResult.result.uid).
function Progress.isExcess(data: any, animal: any, uid: string?): boolean
	return excessSet(data, Formulas.excess, animal, uid)[uid or ""] == true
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
	if grants.prismaticEggs then
		table.insert(parts, `🥚 {grants.prismaticEggs} Prismatic Eggs`)
	end
	if grants.christmasEggs then
		table.insert(parts, `🎄 {grants.christmasEggs} Christmas Egg{if grants.christmasEggs == 1 then "" else "s"}`)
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

-- Seconds from the start of the hatch to the name landing (Economy.reveal); result = HatchService.commit's.
-- HatchStage builds the same stages: the luck roll, then the tags below the real one are quick, then the real tag,
-- Shiny, mutation and size.
-- The luck score of a hatch: its "1 in X" times the shown luck total, and that total. A score, not a chance: more luck
-- makes a fish more likely, so no text may put "1 in" before it. nil without odds or luck (a gift, a Christmas Egg).
function Progress.luckScore(result: any): (number?, number)
	local total = Progress.luckTotal(result.lures, result.luck)
	if result.oneIn == nil or total <= 1 then
		return nil, total
	end
	return result.oneIn * total, total
end

function Progress.revealSeconds(result: any): number
	local r = Economy.reveal
	local animal = result.animal
	local order = AnimalStats.rarity[animal.rarity].order
	local quick = AnimalStats.gradeRank(animal.grade) - 1
	local long = #AnimalStats.tags(animal)
	return Progress.luckSeconds(animal, result.luck, result.lures)
		+ r.slam
		+ r.bounce * r.bounces
		+ r.charge * quick
		+ r.climb * long
		+ r.tremble
		+ (if Progress.luckScore(result) then r.multiply else 0)
		+ (if order >= 5 then r.suspense else 0)
		+ r.leap
		+ r.name
end

-- Coins worth `seconds` of the player's current income, at least `min`.
function Progress.incomeCoins(data: any, seconds: number?, min: number?): number
	return math.floor(math.max(min or 0, AnimalStats.playerRate(data) * (seconds or 0)))
end

-- Coins a reward pays (quest, achievement, milestone, daily): income-scaled (capped by maxCoins) + flat, nice-rounded.
function Progress.rewardCoins(data: any, r: any): number
	return Formulas.rewardCoins(AnimalStats.playerRate(data), r)
end

local items: { [string]: any } = {}
for _, list in { Shop.robux, Shop.passes } do
	for _, item in list do
		items[item.id] = item
	end
end
Progress.shopItem = items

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
-- quests keep pace late game (the goal follows income as it grows during the period). Income of the best possible
-- tank, so emptying the tank does not shrink the goal.
function Progress.questTarget(q: any, data: any): number
	if not q.goalSeconds then
		return q.goal
	end
	local best = table.clone(data)
	best.pens = AnimalStats.bestPens(data)
	return math.max(
		Progress.incomeCoins(data, q.goalSeconds, q.goal),
		Progress.incomeCoins(best, q.goalSeconds, q.goal)
	)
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
