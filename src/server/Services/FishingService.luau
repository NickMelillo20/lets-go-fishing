--!strict
-- Fishing: on the dock, client sends FishStart() -> the server notes the meter start time -> FishCast(elapsed) when
--   the player stops the meter: its grade multiplies luck and shine chance of the whole cast -> FishDive: an
--   underwater view of your deepest region. While it is open the server sends one fish after the other (FishSwim),
--   each a full roll at your luck (HatchService.candidate). FishZone(egg) looks at another unlocked region.
--   FishPick(id) on a fish that is still in view saves exactly that animal (HatchService.commit) -> FishResult.
--   FishPick(0) stops.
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
local ZooService = require(script.Parent.ZooService)
local Net = require(script.Parent.Parent.Net)

local SWIM = Economy.fishing.swim
local CAST_ANIM = 1.4 -- s of rod swing + bobber flight on the client before the view opens
local CATCH_BEAT = 1.3 -- s the client shows the tapped fish on the hook before the reveal
local REEL_UP = 0.6 -- s before the next cast
-- shortcut: elapsed is client-reported; it is clamped to a window around the server's own clock (latency slack), so
-- a cheater can nudge the timing within ~0.5 s but not pick any value. Upgrade to a server-driven meter if it matters.
local EARLY_SLACK, LATE_SLACK = 0.5, 0.3
local PICK_SLACK = 1.5 -- s a fish stays catchable after it left the view (network lag)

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
	prismatic: boolean, -- Prismatic Egg: the fish you keep this cast is Prismatic, x2 income
}
local sessions: { [Player]: Session } = {}
local meterStart: { [Player]: number } = {}
local lastBurst: { [Player]: number } = {}
local busyUntil: { [Player]: number } = {}
local superArmed: { [Player]: boolean } = {} -- Super Lucky Cast armed for the next cast (not saved)
local prismaticArmed: { [Player]: boolean } = {} -- Prismatic Egg armed for the next cast (not saved)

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
	session.egg = egg
	session.fish = {}
	if now - (lastBurst[player] or -math.huge) >= SWIM.burstEvery then
		lastBurst[player] = now
		session.burst = SWIM.burst
		session.pity = true
		session.nextAt = math.min(session.nextAt, now)
	end
	data.stats.bestDepth = math.max(data.stats.bestDepth, AnimalStats.fishingDepth(data, egg.id))
	DataService.markDirty(player)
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
end

local function onCast(player: Player, elapsed: number)
	local data, started = DataService.get(player), meterStart[player]
	meterStart[player] = nil
	if data == nil or started == nil or not standingOnDock(player) then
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
	local super = superArmed[player] and (data.superCasts or 0) > 0
	if super then
		data.superCasts -= 1
		superArmed[player] = nil
		player:SetAttribute("SuperArmed", false)
	end
	local prismatic = prismaticArmed[player] == true and (data.prismaticEggs or 0) > 0
	if prismatic then
		data.prismaticEggs -= 1
		prismaticArmed[player] = nil
		player:SetAttribute("PrismaticArmed", false)
	end
	if super or prismatic then
		DataService.markDirty(player) -- the token is spent now: sync the count and save it
	end
	local session: Session = {
		prismatic = prismatic,
		grade = grade,
		egg = egg,
		fish = {},
		nextId = 1,
		nextAt = os.clock() + CAST_ANIM,
		burst = 0,
		pity = true,
		super = if super then Economy.fishing.superFish else 0,
	}
	sessions[player] = session
	local startsAt = session.nextAt
	enter(player, data, session, egg)
	session.nextAt = startsAt
	Net.fire(
		player,
		"FishDive",
		{ egg = egg.id, newZone = newZone, super = super or nil, prismatic = prismatic or nil }
	)
end

local function onZone(player: Player, eggId: string)
	local data, session = DataService.get(player), sessions[player]
	if data == nil or session == nil or session.egg.id == eggId or not AnimalStats.regionRange(data, eggId) then
		return
	end
	-- remembered for the next cast; "" = always the deepest
	data.settings.region = if AnimalStats.eggAt(data.reach).id == eggId then "" else eggId
	enter(player, data, session, AnimalStats.egg[eggId])
end

-- Sends the next fish of every open view when its time has come.
local function swimTick()
	local now = os.clock()
	for player, session in sessions do
		local data = DataService.get(player)
		if data == nil or not standingOnDock(player) then
			sessions[player] = nil
			Net.fire(player, "FishResult", { closed = true })
			continue
		end
		if now < session.nextAt then
			continue
		end
		for id, f in session.fish do
			if now > f.gone then
				session.fish[id] = nil
			end
		end
		session.burst = math.max(0, session.burst - 1)
		session.nextAt = now + (if session.burst > 0 then SWIM.burstGap else AnimalStats.fishGap(data))

		local egg = session.egg
		local passLuck = player:GetAttribute("PassLuck") or 1 -- permanent luck game passes (ShopService)
		local luck = AnimalStats.castLuck(data, AnimalStats.fishingDepth(data, egg.id))
			* Progress.luckBonus(data, os.time(), passLuck, eventLuck(os.time()))
			* session.grade.mult
		local shineMult = session.grade.mult
		local super = session.super > 0
		if super then -- the whole cast: every fish that swims in this dive gets the buff
			luck *= Economy.superCast.luck
			shineMult *= Economy.superCast.shine
		end
		-- a real species roll: the one you tap is the species you keep; its variant, size and mutation are the egg's
		-- own roll at commit, unseen until the reveal
		-- new-player boost: until they have caught a Mythic+, many swimmers after the first dive are Mythic+ (real roll among Mythic+ species)
		local floorOrder = Starter.forcedOrder(data.stats.hatches, data.stats.mythicHatches, math.random())
		local c = HatchService.candidate(data, egg.id, luck, shineMult, session.pity, floorOrder)
		c.super = super
		c.prismatic = session.prismatic
		session.pity = false
		local id = session.nextId
		session.nextId += 1
		session.fish[id] = { candidate = c, gone = now + SWIM.cross + PICK_SLACK }
		Net.fire(player, "FishSwim", {
			id = id,
			egg = egg.id,
			species = c.animal.species,
			tier = c.animal.rarity,
			super = super or nil,
		})
	end
end

local function onPick(player: Player, id: number)
	local session, data = sessions[player], DataService.get(player)
	if session == nil or data == nil then
		return
	end
	if id == 0 then
		sessions[player] = nil
		busyUntil[player] = os.clock() + REEL_UP
		return
	end
	local fish = session.fish[id]
	if fish == nil or os.clock() > fish.gone then
		Net.fire(player, "FishResult", {}) -- too late: it got away, the view stays open
		return
	end
	sessions[player] = nil
	local target = fish.candidate
	data.stats.casts += 1
	local result = HatchService.commit(data, target)
	data.stats.bestIncome = math.max(data.stats.bestIncome, AnimalStats.playerRate(data))
	DataService.markDirty(player)

	-- the rest (rare-catch news, milestone toast) waits until the client's hatch shows the name
	local revealAt = CATCH_BEAT + Progress.revealSeconds(result.animal)
	busyUntil[player] = os.clock() + CATCH_BEAT + 1.5 + REEL_UP -- the hatch can be skipped, so this is only a floor
	Net.fire(player, "FishResult", { egg = target.egg.id, luck = target.luck, result = result })
	HatchService.finish(player, { result }, revealAt)
	AnalyticsService.step(player, "first_fish_picked")
	task.delay(revealAt, AnalyticsService.step, player, "first_hatch_revealed")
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
	end
end

-- Flat Reach, with a toast for every region it opens.
local function addReach(player: Player, data: any, amount: number)
	DataService.markDirty(player)
	for _, egg in Progress.addReach(data, amount) do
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
	local r: any
	for _, reward in PICKUP.rewards do
		r = if reward.id == id then reward else r
	end
	if id == "boost" then
		local grants = { [r.boosts[pondRng:NextInteger(1, #r.boosts)]] = r.seconds }
		ZooService.accrue(player) -- a coin boost starts from now, not from the last accrual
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
		local result = HatchService.commit(data, HatchService.candidate(data, egg.id, luck), q)
		if lifted then
			result.oneIn = nil -- the Shiny was a gift: no odds to brag about
		end
		data.stats.bestIncome = math.max(data.stats.bestIncome, AnimalStats.playerRate(data))
		Net.fire(player, "PickupEgg", { egg = egg.id, luck = luck, result = result })
		HatchService.finish(player, { result }, Progress.revealSeconds(result.animal))
	end
end

-- One loop for every player in the circle.
local function trainTick()
	local now = os.time()
	for _, player in Players:GetPlayers() do
		local data = DataService.get(player)
		if data == nil then
			continue
		end
		local here = onPond(player)
		local boost = pondBoosts[player] or PondBoost.new(nextGap())
		pondBoosts[player] = boost
		local mult, event = PondBoost.tick(boost, here, os.clock(), BOOST, nextGap())
		player:SetAttribute("PondBoost", boost.ticks)
		if event then
			Net.fire(player, "PondBoost", if event == "open" then BOOST.window else 0)
		end
		if not here then
			continue
		end
		data.stats.trainSeconds += 1
		local reach2x = player:GetAttribute("Reach2x") == true
		addReach(player, data, AnimalStats.trainRate(data, reach2x) * mult * Progress.boostMult(data, "reach", now))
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
			eventTick()
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
		meterStart[player] = nil
		lastBurst[player] = nil
		busyUntil[player] = nil
		superArmed[player] = nil
		prismaticArmed[player] = nil
		pondBoosts[player] = nil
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
	end)
	Net.on("UsePrismaticEgg", 4, function(on)
		return type(on) == "boolean"
	end, function(player: Player, on: boolean)
		local data = DataService.get(player)
		local armed = on and data ~= nil and (data.prismaticEggs or 0) > 0
		prismaticArmed[player] = armed or nil
		player:SetAttribute("PrismaticArmed", armed)
	end)
end

return FishingService
