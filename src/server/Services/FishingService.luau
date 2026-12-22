--!strict
-- Fishing: on the dock, client sends FishStart() -> the server notes the meter start time -> FishCast(elapsed) when
--   the player stops the meter: its grade multiplies luck and shine chance of the whole cast -> FishDive: an
--   underwater view of your deepest region. While it is open the server sends one fish after the other (FishSwim),
--   each a full roll at your luck (HatchService.candidate). FishZone(egg) looks at another unlocked region.
--   FishPick(id) on a fish that is still in view saves exactly that animal (HatchService.commit) -> FishResult.
--   FishPick(0) stops. The view opens full: onCast sends its first fish at once, each already part of the way
--   across (FishSwim.k).
-- Prismatic Egg (Robux): HatchPrismaticEgg() on the dock hatches one: a Prismatic animal of your deepest region.
-- Training: standing at the training pond adds AnimalStats.trainRate to Reach every second.
-- Sea item: one per player on the floor of the fishing lake, back every Economy.pickup.seconds (ClaimPickup).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Formulas = require(ReplicatedStorage.Shared.Util.Formulas)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Genetics = require(ReplicatedStorage.Shared.Util.Genetics)
local PondBoost = require(ReplicatedStorage.Shared.Util.PondBoost)
local Starter = require(ReplicatedStorage.Shared.Util.Starter)
local AnalyticsService = require(script.Parent.AnalyticsService)
local DataService = require(script.Parent.DataService)
local HatchService = require(script.Parent.HatchService)
local WorldService = require(script.Parent.WorldService)
local AquariumService = require(script.Parent.AquariumService)
local Net = require(script.Parent.Parent.Net)

local SWIM = Economy.fishing.swim
local CAST_ANIM = 1.4 -- s of rod swing + bobber flight on the client before the view opens
local CATCH_BEAT = 1.3 -- s the client shows the tapped fish on the hook before the reveal
local REEL_UP = 0.6 -- s before the next cast
-- shortcut: elapsed is client-reported; it is clamped to a window around the server's own clock. Both remotes travel
-- the same way, so the server's elapsed already matches the client's minus jitter: the slack only covers jitter. A
-- cheater can nudge the timing within ~0.15 s (was 0.8 s of a 1.2 s period: PERFECT almost every cast, QA 2026-12-21).
-- Upgrade to a server-driven meter if it matters.
local EARLY_SLACK, LATE_SLACK = 0.15, 0.15
local PICK_SLACK = 15 -- s a fish stays catchable after it left the view: whatever the player still sees must be catchable (lag, hitches)

type Swimmer = { candidate: any, gone: number }
type Session = {
	grade: any, -- timing grade of the cast
	egg: any, -- the region in view
	fish: { [number]: Swimmer },
	nextId: number,
	nextAt: number,
	burst: number, -- fish left that come quickly, to fill the view
	pity: boolean, -- the next fish honours pity and the first-catch floor
	super: number, -- fish left at Super Lucky Cast luck
}
local sessions: { [Player]: Session } = {}
local meterStart: { [Player]: number } = {}
local lastBurst: { [Player]: number } = {}
local reachHinted: { [Player]: boolean } = {} -- got the "level your Reach" toast this visit
-- per player and region: when its last fish was sent (onZone seeds the fish missed since). Kept across casts, so a
-- recast gives no new first look
local lastFish: { [Player]: { [string]: number } } = {}
local busyUntil: { [Player]: number } = {}
local superArmed: { [Player]: boolean } = {} -- Super Lucky Cast armed for the next cast (not saved)
-- session.pity of a dive closed without a catch: the next cast starts with it, so stop + recast (2 s) cannot
-- re-roll the pity fish faster than region hopping does (SWIM.burstEvery, in `enter`)
local carryPity: { [Player]: boolean } = {}

local LUCKY = Economy.events.lucky

-- Lucky Waters: x LUCKY.luck cast luck during the event window (same on every server).
local function eventLuck(now: number): number
	local active = Formulas.eventWindow(now, LUCKY.period, LUCKY.duration)
	return if active then LUCKY.luck else 1
end

-- 1 s tick: publish the window for client countdowns and announce each start.
local wasLucky = false
local function eventTick()
	local active, untilT, nextT = Formulas.eventWindow(os.time(), LUCKY.period, LUCKY.duration)
	workspace:SetAttribute("LuckyUntil", if active then untilT else 0)
	workspace:SetAttribute("LuckyNext", nextT)
	if active and not wasLucky then
		local secs = LUCKY.duration
		Net.fireAll("Notify", {
			kind = "event",
			text = `🍀 LUCKY WATERS! x{LUCKY.luck} luck for {secs // 60}:{string.format("%02d", secs % 60)}`,
		})
	end
	wasLucky = active
end

local function notify(player: Player, kind: string, text: string)
	Net.fire(player, "Notify", { kind = kind, text = text })
end

local function standingOnDock(player: Player): boolean
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return hrp ~= nil and WorldService.onDock(hrp.Position)
end

-- Looks at a region: the fish of the old one are gone, new ones swim in.
local function enter(player: Player, data: any, session: Session, egg: any)
	local now = os.clock()
	session.egg = egg -- fish already swimming stay catchable (the client still shows them, e.g. after hopping back)
	if now - (lastBurst[player] or -math.huge) >= SWIM.burstEvery then
		lastBurst[player] = now
		-- the first fish of a region comes at once, so the view is never empty; inside the cap, or W/S
		-- hopping would bring a fish every 0.3 s (QA 2026-12-21)
		session.nextAt = math.min(session.nextAt, now + 0.3)
		session.burst = SWIM.burst
		session.pity = true
	end
	data.stats.bestDepth = math.max(data.stats.bestDepth, AnimalStats.fishingDepth(data, egg.id))
	DataService.markDirty(player)
end

-- One fish swims into the view of session.egg. k (0..1): it is already that far across when the view opens.
local function sendFish(player: Player, data: any, session: Session, now: number, k: number?)
	local egg = session.egg
	local passLuck = player:GetAttribute("PassLuck") or 1 -- permanent luck game passes (ShopService)
	local luck = AnimalStats.castLuck(data, AnimalStats.fishingDepth(data, egg.id))
		* Progress.luckBonus(data, os.time(), passLuck, eventLuck(os.time()))
		* session.grade.mult
	local shineMult = session.grade.mult * AnimalStats.shinyPolish(data.upgrades.polish)
	local super = session.super > 0
	if super then -- the whole cast: every fish that swims in this dive gets the buff
		luck *= Economy.superCast.luck
		shineMult *= Economy.superCast.shine
	end
	-- a real species roll: the one you tap is the species you keep; its variant, size and mutation are the egg's
	-- own roll at commit, unseen until the reveal
	-- new-player boost: until they have caught an Epic+, many swimmers after the first dive are Epic+ (real roll among Epic+ species)
	local floorOrder = Starter.forcedOrder(data.stats.hatches, data.stats.epicHatches, math.random())
	-- Christmas event: not on a guaranteed (pity) fish, and not before the first catch
	local event = if session.pity or data.stats.hatches == 0
		then nil
		else HatchService.eventCandidate(data, egg.id, luck, shineMult)
	local c = event or HatchService.candidate(data, egg.id, luck, shineMult, session.pity, floorOrder, nil, passLuck)
	c.super = super
	if not event then -- luck does not change the event chances: no luck roll before that hatch
		c.pieces = Progress.luckPieces(
			data,
			AnimalStats.fishingDepth(data, egg.id),
			os.time(),
			passLuck,
			eventLuck(os.time()),
			{
				{ id = "cast", mult = session.grade.mult },
				{ id = "super", mult = if super then Economy.superCast.luck else 1 },
			}
		)
	end
	session.pity = false
	local id = session.nextId
	session.nextId += 1
	local last = lastFish[player] or {}
	lastFish[player] = last
	last[egg.id] = now
	-- a seeded fish has less of the way left, but the client starts it only when the view opens (CAST_ANIM)
	session.fish[id] = {
		candidate = c,
		gone = now + (if k then CAST_ANIM + SWIM.cross * (1 - k) else SWIM.cross) + PICK_SLACK,
	}
	Net.fire(player, "FishSwim", {
		id = id,
		egg = egg.id,
		species = c.animal.species,
		tier = c.animal.rarity,
		super = super or nil,
		k = k,
	})
end

local function onStart(player: Player)
	local data = DataService.get(player)
	if data == nil or sessions[player] or os.clock() < (busyUntil[player] or 0) then
		return
	end
	if not standingOnDock(player) then
		notify(player, "bad", "Stand on the dock to fish!")
		return
	end
	meterStart[player] = os.clock()
	AnalyticsService.step(player, "first_cast_meter")
	AnalyticsService.castMeter(player)
end

local function onCast(player: Player, elapsed: number)
	local data, started = DataService.get(player), meterStart[player]
	meterStart[player] = nil
	-- busyUntil: FishStart was checked against it, but a Prismatic Egg hatch may have started since
	if data == nil or started == nil or os.clock() < (busyUntil[player] or 0) or not standingOnDock(player) then
		return
	end
	AnalyticsService.step(player, "first_cast_done")
	local serverElapsed = os.clock() - started
	elapsed = math.clamp(elapsed, serverElapsed - EARLY_SLACK, serverElapsed + LATE_SLACK)
	elapsed = math.clamp(elapsed, 0, Economy.fishing.meter.timeout)
	local grade = Progress.grade(Progress.meterValue(elapsed))
	local deepest = AnimalStats.eggAt(data.reach)
	local newZone = deepest.minDepth > 0 and data.stats.bestDepth < deepest.minDepth
	local egg = if newZone then deepest else AnimalStats.fishingRegion(data)
	if newZone then
		data.settings.region = "" -- a new region: go there, whatever was chosen before
	end
	-- the tokens are spent in onPick, only if this dive catches a fish: closing the view, walking off the dock or
	-- leaving keeps them
	local super = superArmed[player] and (data.superCasts or 0) > 0
	if super then
		superArmed[player] = nil
		player:SetAttribute("SuperArmed", false)
	end
	local session: Session = {
		grade = grade,
		egg = egg,
		fish = {},
		nextId = 1,
		nextAt = os.clock() + CAST_ANIM,
		burst = 0,
		pity = carryPity[player] ~= false,
		super = if super then Economy.fishing.superFish else 0,
	}
	sessions[player] = session
	carryPity[player] = nil
	local startsAt = session.nextAt
	enter(player, data, session, egg)
	-- the view opens with fish already swimming across (user 2026-12-21): the burst (or, inside the burstEvery cap,
	-- the one fish that was due at startsAt) is sent now, spread over the screen. Without a burst the next fish
	-- waits a full gap, so stop + recast still gives no extra roll.
	local seeds = math.max(1, session.burst)
	session.nextAt = startsAt + (if session.burst > 0 then 0 else AnimalStats.fishGap(data))
	session.burst = 0
	for i = 1, seeds do
		sendFish(player, data, session, os.clock(), 0.08 + 0.7 * (i - 0.5) / seeds)
	end
	AnalyticsService.cast(player, grade.id, egg.id, super)
	Net.fire(player, "FishDive", { egg = egg.id, newZone = newZone, super = super or nil })
end

local function onZone(player: Player, eggId: string)
	local data, session = DataService.get(player), sessions[player]
	if data == nil or session == nil or session.egg.id == eggId or not AnimalStats.regionRange(data, eggId) then
		return
	end
	-- remembered for the next cast; "" = always the deepest
	data.settings.region = if AnimalStats.eggAt(data.reach).id == eggId then "" else eggId
	enter(player, data, session, AnimalStats.egg[eggId])
	AnalyticsService.count(player, "region_pick", { a_region = eggId })
	-- a region is never empty (user 2026-12-21): the fish that would have swum by since its last one are already
	-- spread across the view, at most SWIM.burst (all of them on the first look). One per gap per region, so
	-- hopping gives no more rolls than each region's own stream of fish.
	local now = os.clock()
	session.burst = 0
	local last = (lastFish[player] or {})[eggId] or -math.huge
	local seeds = math.min(SWIM.burst, (now - last) // AnimalStats.fishGap(data))
	for i = 1, seeds do
		sendFish(player, data, session, now, 0.08 + 0.7 * (i - 0.5) / seeds)
	end
end

-- Sends the next fish of every open view when its time has come.
-- a dive that ends without a catch (stop, off the dock) re-arms its unspent tokens (BUGS B5)
local function dropDive(player: Player, session: Session)
	sessions[player] = nil
	carryPity[player] = session.pity
	local data = DataService.get(player)
	if data == nil then
		return
	end
	if session.super > 0 and (data.superCasts or 0) > 0 then
		superArmed[player] = true
		player:SetAttribute("SuperArmed", true)
	end
end

local function swimPlayer(player: Player, session: Session, now: number)
	local data = DataService.get(player)
	if data == nil or not standingOnDock(player) then
		dropDive(player, session)
		AnalyticsService.count(player, "dive_closed", { a_reason = "left_dock", b_region = session.egg.id })
		Net.fire(player, "FishResult", { closed = true })
		return
	end
	if now < session.nextAt then
		return
	end
	for id, f in session.fish do
		if now > f.gone then
			session.fish[id] = nil
		end
	end
	session.burst = math.max(0, session.burst - 1)
	session.nextAt = now + (if session.burst > 0 then SWIM.burstGap else AnimalStats.fishGap(data))
	sendFish(player, data, session, now)
end

-- pcall per player: one error must not stop fishing for the whole server; that player's dive closes
local function swimTick()
	local now = os.clock()
	for player, session in sessions do
		local ok, err = pcall(swimPlayer, player, session, now)
		if not ok then
			warn(`[FishingService] swimTick {player.UserId}: {err}`)
			pcall(dropDive, player, session)
			sessions[player] = nil
			pcall(Net.fire, player, "FishResult", { closed = true })
		end
	end
end

-- Economy.bag: never stops a catch; over the limit the worst bag fish or the catch itself is sold (AquariumService.fitBag).
-- result.autoSold tells the client its catch is gone; the SoldFish card waits until the reveal has played.
-- keep: the catch itself is never the one sold (a paid egg).
local function soldOverBag(player: Player, data: any, result: any, revealAt: number, keep: boolean?)
	local count, coins, catchSold =
		AquariumService.fitBag(player, data, result.uid, keep == true or result.newDiscovery == true)
	if count == 0 then
		return
	end
	result.autoSold = catchSold or nil
	task.delay(revealAt, function()
		if player.Parent == Players then
			Net.fire(player, "SoldFish", { count = count, coins = coins, bagFull = true })
		end
	end)
end

-- The pond pays nothing while a catch is still being shown: a modified client could teleport there between two catches.
-- shortcut: Fast Reveal owners are not held, the server cannot see when they skip; send the skip if that is abused.
local revealUntil: { [Player]: number } = {}

local function onPick(player: Player, id: number)
	local session, data = sessions[player], DataService.get(player)
	if session == nil or data == nil then
		return
	end
	if id == 0 then
		AnalyticsService.count(player, "dive_closed", { a_reason = "stopped", b_region = session.egg.id })
		dropDive(player, session)
		busyUntil[player] = os.clock() + REEL_UP
		return
	end
	local fish = session.fish[id]
	if fish == nil or os.clock() > fish.gone then
		AnalyticsService.count(player, "fish_got_away", { a_region = session.egg.id })
		Net.fire(player, "FishResult", {}) -- too late: it got away, the view stays open
		return
	end
	sessions[player] = nil
	local target = fish.candidate
	-- this dive's tokens (onCast): nothing else spends them, so the count is still > 0 here
	if target.super then
		data.superCasts = math.max(0, (data.superCasts or 0) - 1)
		AnalyticsService.count(player, "super_cast", { a_action = "used" })
	end
	if (data.superCasts or 0) == 0 and superArmed[player] then -- re-armed during the dive with the last token
		superArmed[player] = nil
		player:SetAttribute("SuperArmed", false)
	end
	data.stats.casts += 1
	AquariumService.accrue(player) -- income up to now at the old rate: the catch may raise it (Christmas reward)
	local result = HatchService.commit(data, target)
	if result.christmasDone then
		AquariumService.refresh(player) -- 2x gold counts from this second
		DataService.saveNow(player)
	end
	data.stats.bestIncome = math.max(data.stats.bestIncome, AnimalStats.playerRate(data))
	-- every catch pays Reach (Economy.catchReach), with the same boosts as the pond
	local reach = AnimalStats.catchReach(data, target.egg.id, target.animal.rarity)
		* (if player:GetAttribute("Reach2x") == true then 2 else 1)
		* Progress.boostMult(data, "reach", os.time())
	result.reach = math.max(1, math.floor(reach))
	local opened = Progress.addReach(data, result.reach)
	DataService.markDirty(player)

	-- the rest (rare-catch news, milestone toast) waits until the client's hatch shows the name
	local revealAt = CATCH_BEAT + Progress.revealSeconds(result)
	if player:GetAttribute("FastReveal") ~= true then
		revealUntil[player] = os.clock() + revealAt
	end
	soldOverBag(player, data, result, revealAt)
	AnalyticsService.caught(player, "cast", target.egg.id, result, revealAt)
	busyUntil[player] = os.clock() + CATCH_BEAT + 1.5 + REEL_UP -- the hatch can be skipped, so this is only a floor
	Net.fire(player, "FishResult", { egg = target.egg.id, luck = target.luck, result = result })
	HatchService.finish(player, { result }, revealAt)
	for _, egg in opened do
		task.delay(revealAt, function()
			if player.Parent == Players then
				notify(player, "good", `Reach {NumberFormat.meters(egg.minDepth)}: {egg.name} unlocked! Go fish there!`)
			end
		end)
	end
	AnalyticsService.step(player, "first_fish_picked")
	task.delay(revealAt, AnalyticsService.step, player, "first_hatch_revealed")
end

-- Prismatic Egg: its own egg, hatched on the dock outside a cast. A Prismatic animal (x Economy.prismaticEgg.bonus
-- income) of the deepest unlocked region; the species is rolled there at the player's luck x Economy.prismaticEgg.luck,
-- among the region's best tiers only (HatchService.prismaticCandidate). Bought eggs are hatched in a row: the
-- client asks for each one (after ShopService fires PrismaticEggs), at most one per Economy.prismaticEgg.gap s.
-- Every call is answered: a refusal is FishResult { refused = true, reason, left }, so the client never has to
-- read one out of a timeout (and never asks twice for one egg).
-- The Christmas Egg (Config/Christmas.egg) is hatched the same way, with its own animals and no luck.
type PaidEgg = {
	save: string, -- the save key that counts them
	flag: string, -- marks the result and the FishResult
	source: string, -- analytics
	flagRefusal: boolean?, -- a refusal carries the flag too
	candidate: (player: Player, data: any) -> any,
}
local PRISMATIC: PaidEgg = {
	save = "prismaticEggs",
	flag = "prismaticEgg",
	source = "prismatic_egg",
	candidate = function(player, data)
		local passLuck = player:GetAttribute("PassLuck") or 1
		local now = os.time()
		local c = HatchService.prismaticCandidate(data, Progress.luckBonus(data, now, passLuck, eventLuck(now)))
		local depth = AnimalStats.fishingDepth(data, c.egg.id)
		c.pieces = Progress.luckPieces(data, depth, now, passLuck, eventLuck(now), {
			{ id = "egg", mult = Economy.prismaticEgg.luck },
		})
		return c
	end,
}
local CHRISTMAS: PaidEgg = {
	save = "christmasEggs",
	flag = "christmasEgg",
	source = "christmas_egg",
	flagRefusal = true,
	candidate = function(_, data)
		return HatchService.christmasCandidate(data)
	end,
}

local function hatchPaidEgg(player: Player, kind: PaidEgg)
	local data = DataService.get(player)
	if data == nil then
		return -- no save loaded: nothing to hatch or report
	end
	local reason = if sessions[player]
		then "session"
		elseif os.clock() < (busyUntil[player] or 0) then "busy"
		elseif (data[kind.save] or 0) < 1 then "noEggs"
		elseif not standingOnDock(player) then "notOnDock"
		else nil
	if reason then
		local refusal: any = { refused = true, reason = reason, left = data[kind.save] or 0 }
		if kind.flagRefusal then
			refusal[kind.flag] = true
		end
		Net.fire(player, "FishResult", refusal)
		return
	end
	meterStart[player] = nil -- a cast meter that was running is void: its FishCast opens no dive over the hatch
	-- no yield from here to the end: the egg is spent and the animal saved together
	local c = kind.candidate(player, data)
	local result = HatchService.commit(data, c, c.quality)
	data[kind.save] -= 1 -- after the commit: an error in it leaves the paid egg in the save
	result[kind.flag] = true
	data.stats.bestIncome = math.max(data.stats.bestIncome, AnimalStats.playerRate(data))
	DataService.markDirty(player)

	local revealAt = Progress.revealSeconds(result)
	soldOverBag(player, data, result, revealAt, true) -- bag full: the worst bag fish goes, never this one
	AnalyticsService.caught(player, kind.source, c.egg.id, result)
	busyUntil[player] = os.clock() + Economy.prismaticEgg.gap
	Net.fire(
		player,
		"FishResult",
		{ egg = c.egg.id, luck = c.luck, result = result, [kind.flag] = true, left = data[kind.save] }
	)
	HatchService.finish(player, { result }, revealAt)
	-- the egg and its animal are in the same save, so a crash between two hatches loses neither; one write at
	-- the end of the row is enough (ten in a row would queue on the DataStore key)
	if data[kind.save] == 0 then
		DataService.saveNow(player)
	end
end

local BOOST = Economy.training.boost
local pondRng = Random.new()
local pondBoosts: { [Player]: PondBoost.State } = {} -- 2x Reach pop-ups (not saved)

local function nextGap(): number
	return pondRng:NextNumber(BOOST.minGap, BOOST.maxGap)
end

local function onPond(player: Player): boolean
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return hrp ~= nil and WorldService.inTrainingPond(hrp.Position)
end

local function onClaimPondBoost(player: Player)
	local boost = pondBoosts[player]
	if boost and PondBoost.claim(boost, onPond(player), os.clock(), BOOST, nextGap()) then
		player:SetAttribute("PondBoost", boost.ticks)
		AnalyticsService.pondBoost(player, "claimed")
	end
end

-- Flat Reach, with a toast for every region it opens.
local function addReach(player: Player, data: any, amount: number)
	DataService.markLight(player) -- every second at the pond: reach and stats ride the small sync
	for _, egg in Progress.addReach(data, amount) do
		DataService.markDirty(player) -- a region opened: send everything
		notify(player, "good", `Reach {NumberFormat.meters(egg.minDepth)}: {egg.name} unlocked! Go fish there!`)
	end
end

-- The sea item: one of Economy.pickup.rewards.
local PICKUP = Economy.pickup
local function onClaimPickup(player: Player)
	local data, now = DataService.get(player), os.time()
	local character = player.Character
	if
		data == nil
		or character == nil
		or sessions[player] ~= nil
		or now < data.pickupAt
		or not WorldService.nearSeaItem(character:GetPivot().Position)
	then
		return
	end
	data.pickupAt = now + PICKUP.seconds
	DataService.markDirty(player)
	local id = Genetics.pick(PICKUP.rewards, pondRng:NextNumber() % 1)
	AnalyticsService.count(player, "free_item_claimed", { a_kind = id })
	local r: any
	for _, reward in PICKUP.rewards do
		r = if reward.id == id then reward else r
	end
	if id == "boost" then
		local grants = { [r.boosts[pondRng:NextInteger(1, #r.boosts)]] = r.seconds }
		AquariumService.accrue(player) -- a coin boost starts from now, not from the last accrual
		Progress.grant(data, grants, now)
		notify(player, "announce", `🎁 Free item: {Progress.describeGrants(grants)}!`)
	elseif id == "reach" then
		local amount = Formulas.niceRound(AnimalStats.trainRate(data) * r.trainSeconds)
		notify(player, "announce", `🎁 Free item: +{NumberFormat.meters(amount)} Reach!`)
		addReach(player, data, amount)
	elseif id == "coins" then
		local coins = Progress.rewardCoins(data, r)
		data.coins += coins
		data.stats.coinsEarned += coins
		AnalyticsService.source(player, "free_item", coins)
		notify(player, "announce", `🎁 Free item: +{NumberFormat.short(coins)} coins!`)
	else -- an egg from the deepest region, at least Shiny
		local egg = AnimalStats.eggAt(data.reach)
		local passLuck = player:GetAttribute("PassLuck") or 1
		local luck = AnimalStats.castLuck(data, data.reach) * Progress.luckBonus(data, now, passLuck, eventLuck(now))
		local q = HatchService.rollQuality(data, 1)
		local lifted = AnimalStats.shineRank(q.shine) < AnimalStats.shineRank("Shiny")
		if lifted then
			q.shine = "Shiny"
		end
		local c = HatchService.candidate(data, egg.id, luck, nil, nil, nil, nil, passLuck)
		c.pieces = Progress.luckPieces(data, data.reach, now, passLuck, eventLuck(now), {})
		local result = HatchService.commit(data, c, q)
		if lifted then
			result.oneIn = nil -- the Shiny was a gift: no odds to brag about
		end
		data.stats.bestIncome = math.max(data.stats.bestIncome, AnimalStats.playerRate(data))
		soldOverBag(player, data, result, Progress.revealSeconds(result))
		AnalyticsService.caught(player, "free_item", egg.id, result)
		Net.fire(player, "PickupEgg", { egg = egg.id, luck = luck, result = result })
		HatchService.finish(player, { result }, Progress.revealSeconds(result))
	end
end

-- One small toast for a player who has played a while and never trained at the pond (user playtest 2026-12-21):
-- once per visit, and never over a dive or a hatch (both happen on the dock).
local function reachHint(player: Player, data: any)
	local hint = Economy.pondHint
	if
		reachHinted[player]
		or data.stats.playSeconds < hint.after
		or data.stats.trainSeconds >= hint.trained
		or sessions[player] ~= nil
		or standingOnDock(player)
	then
		return
	end
	reachHinted[player] = true
	AnalyticsService.count(player, "reach_hint_shown")
	notify(player, "announce", "🎣 Fish at the pond to level up your Reach and find better fish!")
end

-- Reach starts after this many seconds in a row in the circle, and those seconds are then paid too: a teleporting
-- client can't fish and train at once, and an honest player loses nothing.
local SETTLE = 3
local settled: { [Player]: number } = {} -- seconds in a row at the pond

local function trainPlayer(player: Player, now: number)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	local here = onPond(player)
	local boost = pondBoosts[player] or PondBoost.new(nextGap())
	pondBoosts[player] = boost
	local mult, event = PondBoost.tick(boost, here, os.clock(), BOOST, nextGap())
	player:SetAttribute("PondBoost", boost.ticks)
	if event then
		AnalyticsService.pondBoost(player, if event == "open" then "offered" else "missed")
		Net.fire(player, "PondBoost", if event == "open" then BOOST.window else 0)
	end
	if not here or os.clock() < (revealUntil[player] or 0) then
		settled[player] = nil
		reachHint(player, data)
		return
	end
	local stood = (settled[player] or 0) + 1
	settled[player] = stood
	if stood < SETTLE then
		return
	end
	local seconds = if stood == SETTLE then SETTLE else 1
	data.stats.trainSeconds += seconds
	local reach2x = player:GetAttribute("Reach2x") == true
	addReach(
		player,
		data,
		AnimalStats.trainRate(data, reach2x) * seconds * mult * Progress.boostMult(data, "reach", now)
	)
end

-- One loop for every player in the circle. pcall per player: one error must not stop training for the others.
local function trainTick()
	local now = os.time()
	for _, player in Players:GetPlayers() do
		local ok, err = pcall(trainPlayer, player, now)
		if not ok then
			warn(`[FishingService] trainTick {player.UserId}: {err}`)
		end
	end
end

local FishingService = {}

function FishingService.start()
	Net.on("FishStart", 4, function()
		return true
	end, onStart)
	Net.on("FishCast", 4, function(elapsed)
		return type(elapsed) == "number" and elapsed == elapsed
	end, onCast)
	Net.on("FishZone", 8, function(eggId)
		return type(eggId) == "string" and AnimalStats.egg[eggId] ~= nil
	end, onZone)
	Net.on("FishPick", 6, function(id)
		return type(id) == "number" and id == math.floor(id) and id >= 0
	end, onPick)
	Net.on("ClaimPickup", 4, function(...)
		return select("#", ...) == 0
	end, onClaimPickup)

	-- swimTick and trainTick pcall each player themselves
	task.spawn(function()
		while true do
			task.wait(0.1)
			swimTick()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			trainTick()
			pcall(eventTick)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
		meterStart[player] = nil
		lastBurst[player] = nil
		lastFish[player] = nil
		busyUntil[player] = nil
		revealUntil[player] = nil
		settled[player] = nil
		superArmed[player] = nil
		carryPity[player] = nil
		pondBoosts[player] = nil
		reachHinted[player] = nil
	end)
	Net.on("ClaimPondBoost", 4, function(...)
		return select("#", ...) == 0
	end, onClaimPondBoost)
	Net.on("UseSuperCast", 4, function(on)
		return type(on) == "boolean"
	end, function(player: Player, on: boolean)
		local data = DataService.get(player)
		local armed = on and data ~= nil and (data.superCasts or 0) > 0
		superArmed[player] = armed or nil
		player:SetAttribute("SuperArmed", armed)
		AnalyticsService.count(player, "super_cast", { a_action = if armed then "armed" else "disarmed" })
	end)
	Net.on("HatchPrismaticEgg", 2, function(...)
		return select("#", ...) == 0
	end, function(player)
		hatchPaidEgg(player, PRISMATIC)
	end)
	Net.on("HatchChristmasEgg", 2, function(...)
		return select("#", ...) == 0
	end, function(player)
		hatchPaidEgg(player, CHRISTMAS)
	end)
end

return FishingService
