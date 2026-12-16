--!strict
-- Fishing for eggs:
--   on the dock, client sends FishStart() -> server notes the meter start time ->
--   client sends FishCast(elapsed) when the player stops the meter -> server: meter value from
--   elapsed sets depth (reach x minPower..1) and the timing grade (luck + shine multiplier) ->
--   FishDive: depth, egg and `targets` swimmers (each a rarity tier with a luck mult) ->
--   the player steers the lure and catches one -> FishPick(index) -> the egg hatches with
--   luck x tier mult (HatchService.roll) -> FishResult. No pick in time = auto pick 0 (no catch).
--   Cooldown covers the client's cast animation, dive and rarity climb.
-- Training: standing at the training pond adds rod.train x perSecond to Reach every second.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Formulas = require(ReplicatedStorage.Shared.Util.Formulas)
local Genetics = require(ReplicatedStorage.Shared.Util.Genetics)
local Analytics = require(script.Parent.Parent.Analytics)
local DataService = require(script.Parent.DataService)
local HatchService = require(script.Parent.HatchService)
local WorldService = require(script.Parent.WorldService)
local Net = require(script.Parent.Parent.Net)

local CAST_ANIM = 1.4 -- s of rod swing + bobber flight on the client before the hook sinks
local CATCH_BEAT = 0.9 -- s the dive scene shows the caught egg before the reveal
local REEL_UP = 0.6 -- s after the reveal starts before the next cast
-- shortcut: elapsed is client-reported; it is clamped to a window around the server's own clock
-- (latency slack), so a cheater can nudge the timing within ~0.5 s but not pick any value.
-- Upgrade to a server-driven meter if timing exploits matter.
local EARLY_SLACK, LATE_SLACK = 0.5, 0.3

-- shortcut: the client says which swimmer it caught; the server only checks the index and timing,
-- so a cheater can always pick the best tier (worst case x4.5 luck). Upgrade to server-simulated
-- swimmer paths + lure input if that matters.
local CATCH_MIN = 0.6 -- s into the dive before a catch counts
local rng = Random.new()

type Dive = { egg: any, depth: number, luck: number, grade: any, targets: { any }, opensAt: number, closesAt: number }
local dives: { [Player]: Dive } = {}

local meterStart: { [Player]: number } = {}
local busyUntil: { [Player]: number } = {}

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
	local depth = Formulas.castDepth(AnimalStats.maxDepth(data), value, Economy.fishing.minPower)
	depth = math.floor(depth * 10) / 10
	local egg = AnimalStats.eggAt(depth)
	local passLuck = player:GetAttribute("PassLuck") or 1 -- permanent luck game passes (ShopService)
	local luck = AnimalStats.castLuck(data, depth)
		* grade.mult
		* Progress.boostMult(data, "luck", now)
		* passLuck
		* AnimalStats.collectionLuck(data)
	local diveSeconds = Economy.fishing.dive.aimSeconds + AnimalStats.sinkSeconds(data, depth)

	-- each swimmer shows a species of its own tier (any species if this egg has none of that tier)
	local all, byTier = {}, {}
	for id in egg.species do
		table.insert(all, id)
		local tier = AnimalStats.speciesRarity[id]
		byTier[tier] = byTier[tier] or {}
		table.insert(byTier[tier], id)
	end
	table.sort(all)
	for _, list in byTier do
		table.sort(list)
	end
	local targets = {}
	for i = 1, Economy.fishing.dive.targets do
		local tier = Genetics.pick(Economy.fishing.dive.tiers, rng:NextNumber())
		local pool = byTier[tier] or all
		targets[i] = { tier = tier, species = pool[rng:NextInteger(1, #pool)] }
	end
	local started2 = os.clock()
	dives[player] = {
		egg = egg,
		depth = depth,
		luck = luck,
		grade = grade,
		targets = targets,
		opensAt = started2 + CAST_ANIM * 0.5 + CATCH_MIN,
		closesAt = started2 + CAST_ANIM + diveSeconds + 2,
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
	})
	-- no pick in time: count it as no catch
	local dive = dives[player]
	task.delay(CAST_ANIM + diveSeconds + 2.5, function()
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
	dives[player] = nil
	local target = dive.targets[index]
	local tierMult = 1
	if target then
		for _, t in Economy.fishing.dive.tiers do
			if t.id == target.tier then
				tierMult = t.mult
			end
		end
	end
	local luck = dive.luck * tierMult
	local firstCast = data.stats.hatches == 0
	local result = HatchService.roll(data, dive.egg.id, luck, dive.grade.mult)
	DataService.markDirty(player)

	-- client: catch beat, rarity climbs one tier per climbStep, reveal
	local order = AnimalStats.rarity[result.animal.rarity].order
	local revealAt = CATCH_BEAT + (order - 1) * Economy.fishing.climbStep + 0.6
	busyUntil[player] = os.clock() + revealAt + REEL_UP
	Net.fire(player, "FishResult", {
		egg = dive.egg.id,
		luck = luck,
		tier = if target then target.tier else nil,
		result = result,
	})
	HatchService.finish(player, { result }, revealAt)
	if firstCast then
		Analytics.onboarding(player, 2, "FirstCast")
		Analytics.onboarding(player, 3, "FirstHatch")
	end
end

-- One loop for every player in the circle.
local function trainTick()
	for _, player in Players:GetPlayers() do
		local data = DataService.get(player)
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if data == nil or hrp == nil or not WorldService.inTrainingPond(hrp.Position) then
			continue
		end
		local before = data.reach
		data.reach += AnimalStats.rod(data).train * Economy.training.perSecond
		data.stats.trainSeconds += 1
		DataService.markDirty(player)
		for _, egg in AnimalStats.eggs do
			if before < egg.minDepth and data.reach >= egg.minDepth then
				notify(player, "good", `Reach {egg.minDepth}m: {egg.name}s unlocked! Go fish deep!`)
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
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		dives[player] = nil
		meterStart[player] = nil
		busyUntil[player] = nil
	end)
end

return FishingService
