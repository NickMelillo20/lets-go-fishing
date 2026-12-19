--!strict
-- Fishing:
--   on the dock, client sends FishStart() -> server notes the meter start time ->
--   client sends FishCast(elapsed) when the player stops the meter -> server: meter value from
--   elapsed sets depth (reach x minPower..1) and the timing grade (luck + shine multiplier) ->
--   FishDive: depth, region and `targets` swimmers, each a full server roll at the cast's luck
--   (HatchService.candidate) -> the player steers the sinking hook into one -> FishPick(index) ->
--   that exact animal is saved (HatchService.commit) -> FishResult. No pick in time = nothing caught.
--   Cooldown covers the client's cast animation, dive and rarity climb.
-- Training: standing at the training pond adds rod.train x perSecond to Reach every second.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Formulas = require(ReplicatedStorage.Shared.Util.Formulas)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local PondBoost = require(ReplicatedStorage.Shared.Util.PondBoost)
local Analytics = require(script.Parent.Parent.Analytics)
local DataService = require(script.Parent.DataService)
local HatchService = require(script.Parent.HatchService)
local WorldService = require(script.Parent.WorldService)
local Net = require(script.Parent.Parent.Net)

local CAST_ANIM = 1.4 -- s of rod swing + bobber flight on the client before the hook sinks
local PACE = Economy.fishing.dive.pace or 1 -- client dive is this much slower on screen; widen the catch window to match
local CATCH_BEAT = 0.9 -- s the dive scene shows the caught egg before the reveal
local REEL_UP = 0.6 -- s after the reveal starts before the next cast
-- shortcut: elapsed is client-reported; it is clamped to a window around the server's own clock
-- (latency slack), so a cheater can nudge the timing within ~0.5 s but not pick any value.
-- Upgrade to a server-driven meter if timing exploits matter.
local EARLY_SLACK, LATE_SLACK = 0.5, 0.3

-- shortcut: the client says which swimmer it hooked; the server checks the index, the dive window and
-- that the swimmer could have reached the lure by then (Progress.diveSpawnAt at full sink speed), so a
-- cheater can still pick the best swimmer already on screen. Upgrade to server-simulated swimmer paths
-- + lure input if that matters.
local CATCH_MIN = 0.6 -- s into the dive before a catch counts

type Dive = {
	egg: any,
	depth: number,
	luck: number,
	grade: any,
	targets: { any },
	diveSeconds: number,
	opensAt: number,
	closesAt: number,
}
local dives: { [Player]: Dive } = {}

local meterStart: { [Player]: number } = {}
local busyUntil: { [Player]: number } = {}
local superArmed: { [Player]: boolean } = {} -- Super Lucky Cast armed for the next cast (not saved)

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

local function onStart(player: Player)
	if busyUntil[player] and os.clock() < busyUntil[player] then
		return
	end
	if not standingOnDock(player) then
		notify(player, "bad", "Stand on the dock to fish!")
		return
	end
	meterStart[player] = os.clock()
end

local onPick: (Player, number) -> ()

local function onCast(player: Player, elapsed: number)
	local started = meterStart[player]
	meterStart[player] = nil
	local data = DataService.get(player)
	if data == nil or started == nil then
		return
	end
	if not standingOnDock(player) then
		notify(player, "bad", "Stand on the dock to fish!")
		return
	end
	local serverElapsed = os.clock() - started
	elapsed = math.clamp(elapsed, serverElapsed - EARLY_SLACK, serverElapsed + LATE_SLACK)
	elapsed = math.min(elapsed, Economy.fishing.meter.timeout)
	local value = Progress.meterValue(math.max(0, elapsed))
	local grade = Progress.grade(value)

	local now = os.time()
	local depth = AnimalStats.castDepth(data, value) -- re-checks the chosen region is unlocked
	local egg = AnimalStats.eggAt(depth)
	local passLuck = player:GetAttribute("PassLuck") or 1 -- permanent luck game passes (ShopService)
	local luck = AnimalStats.castLuck(data, depth)
		* grade.mult
		* Progress.boostMult(data, "luck", now)
		* passLuck
		* AnimalStats.collectionLuck(data)
		* AnimalStats.plantLuck(data)
		* eventLuck(now)
	local shineMult = grade.mult
	local super = superArmed[player] and (data.superCasts or 0) > 0
	if super then
		data.superCasts -= 1
		luck *= Economy.superCast.luck
		shineMult *= Economy.superCast.shine
		superArmed[player] = nil
		player:SetAttribute("SuperArmed", false)
	end
	local diveSeconds = Economy.fishing.dive.aimSeconds + AnimalStats.sinkSeconds(data, depth)

	-- every swimmer is a real species roll at this cast's luck: the one you hook is the species you keep;
	-- its variant/size/mutation is the egg's own roll at commit, unseen until the reveal
	local candidates, targets = {}, {}
	for i = 1, Economy.fishing.dive.targets do
		local c = HatchService.candidate(data, egg.id, luck, shineMult, i == 1)
		c.super = super
		candidates[i] = c
		targets[i] = { species = c.animal.species, tier = c.animal.rarity }
	end
	local started2 = os.clock()
	dives[player] = {
		egg = egg,
		depth = depth,
		luck = luck,
		grade = grade,
		targets = candidates,
		diveSeconds = diveSeconds,
		opensAt = started2 + CAST_ANIM * 0.5 + CATCH_MIN,
		closesAt = started2 + CAST_ANIM + diveSeconds * PACE + 2,
	}
	busyUntil[player] = started2 + CAST_ANIM + diveSeconds + 30 -- replaced when the pick lands
	data.stats.casts += 1
	data.stats.bestDepth = math.max(data.stats.bestDepth, depth)
	DataService.markDirty(player)
	Net.fire(player, "FishDive", {
		egg = egg.id,
		depth = depth,
		luck = luck,
		diveSeconds = diveSeconds,
		grade = grade.id,
		targets = targets,
		super = super or nil,
	})
	-- no pick in time: count it as no catch
	local dive = dives[player]
	task.delay(CAST_ANIM + diveSeconds * PACE + 2.5, function()
		if dives[player] == dive then
			onPick(player, 0)
		end
	end)
end

function onPick(player: Player, index: number)
	local dive = dives[player]
	local data = DataService.get(player)
	if dive == nil or data == nil then
		return
	end
	local now = os.clock()
	if now < dive.opensAt or now > dive.closesAt then
		index = 0 -- too early / too late: no catch
	end
	-- a swimmer can't be hooked before it could have reached the lure at full sink speed
	local target = dive.targets[index]
	if
		target
		and now
			< dive.opensAt + Progress.diveSpawnAt(index, #dive.targets, dive.diveSeconds) / Economy.fishing.dive.boostSpeed
	then
		target = nil
	end
	dives[player] = nil
	if target == nil then
		busyUntil[player] = os.clock() + REEL_UP
		Net.fire(player, "FishResult", { egg = dive.egg.id, luck = dive.luck })
		return
	end
	local firstCast = data.stats.hatches == 0
	local result = HatchService.commit(data, target)
	data.stats.bestIncome = math.max(data.stats.bestIncome, AnimalStats.playerRate(data))
	DataService.markDirty(player)

	-- the rest (rare-catch news, milestone toast) waits until the client's hatch shows the name
	local a = result.animal
	local qRank = AnimalStats.shineRank(a.shine)
	local revealAt = CATCH_BEAT + Progress.revealSeconds(qRank, a.size ~= "Normal" or a.mutation ~= "None")
	busyUntil[player] = os.clock() + CATCH_BEAT + 1.5 + REEL_UP -- the hatch can be skipped, so this is only a floor
	Net.fire(player, "FishResult", {
		egg = dive.egg.id,
		luck = dive.luck,
		tier = result.animal.rarity,
		result = result,
	})
	HatchService.finish(player, { result }, revealAt)
	if firstCast then
		Analytics.onboarding(player, 2, "FirstCast")
		Analytics.onboarding(player, 3, "FirstHatch")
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
		local before = data.reach
		data.reach += AnimalStats.rod(data).train * Economy.training.perSecond * mult * Progress.boostMult(
			data,
			"reach",
			now
		)
		data.stats.trainSeconds += 1
		DataService.markDirty(player)
		for _, egg in AnimalStats.eggs do
			if before < egg.minDepth and data.reach >= egg.minDepth then
				notify(player, "good", `Reach {NumberFormat.meters(egg.minDepth)}: {egg.name}s unlocked! Go fish deep!`)
			end
		end
	end
end

local FishingService = {}

function FishingService.start()
	Net.on("FishStart", 4, function()
		return true
	end, onStart)
	Net.on("FishCast", 4, function(elapsed)
		return type(elapsed) == "number" and elapsed == elapsed and elapsed >= 0 and elapsed < 60
	end, onCast)
	Net.on("FishPick", 4, function(index)
		return type(index) == "number"
			and index == math.floor(index)
			and index >= 0
			and index <= Economy.fishing.dive.targets
	end, onPick)

	task.spawn(function()
		while true do
			task.wait(1)
			trainTick()
			eventTick()
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		dives[player] = nil
		meterStart[player] = nil
		busyUntil[player] = nil
		superArmed[player] = nil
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
end

return FishingService
