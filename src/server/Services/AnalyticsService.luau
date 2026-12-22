--!strict
-- Roblox Analytics (Creator Hub > Analytics): onboarding and recurring funnels, custom events, economy, progression.
-- Server-only. Every call is pcall'd and never yields game code; a failure only warns. See docs/ANALYTICS.md.
-- Steps are logged once per player per session. Steps a returning player already passed are marked seen silently at
-- load, so the funnel counts each player once. shortcut: no persisted "logged" flags (would need a save migration).
-- Rate: `count` and `source` are batched per player and sent every FLUSH s and at leave (one call per name + fields,
-- value = how many). Every call goes through `send`: over the budget it waits in a queue, never lost without a count
-- (analytics_dropped).

local AnalyticsRbx = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Eggs = require(ReplicatedStorage.Shared.Config.Eggs)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Funnel = require(ReplicatedStorage.Shared.Util.Funnel)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local DataService = require(script.Parent.DataService)
local WorldService = require(script.Parent.WorldService)
local Net = require(script.Parent.Parent.Net)

local TICK = 30 -- s between progress_tick events (2/min/player)
local WEALTH = 120 -- s between progress_wealth events
local LOOP = 2 -- s between state checks
local FLUSH = 180 -- s between two sends of the batched counts
local ZONE_GRACE = 6 -- s outside the pond or dock before the visit is over
local SHOP_WINDOW = 180 -- s after opening the shop in which a BUY press belongs to that visit
-- Roblox allows 120 + 20 x players calls a minute. The refill stays at the part per player and the burst at half of
-- the flat 120, so it also fits if Roblox counts the players of all servers together.
local PER_PLAYER, BURST, QUEUE_MAX = 20, 60, 500

type Run = { id: string, step: number, fields: { [string]: any }?, skip: boolean?, at: number }

type State = {
	acts: { [string]: { id: string, n: number } }, -- area -> its Actions funnel session and how often
	menu: { name: string, at: number, run: Run }?, -- the menu opened last
	seen: { [string]: boolean },
	last: string, -- last funnel step reached
	joinedAt: number,
	nextTick: number,
	nextWealth: number,
	region: number,
	batch: Funnel.Tally,
	coins: { [string]: number }, -- coins earned since the last flush, by source
	earned: number, -- stats.coinsEarned at the last flush
	nextFlush: number,
	lastAction: string,
	track: { tokens: number, at: number }, -- limiter of the client's Track remote
	settings: { [string]: any },
	boosts: { [string]: number },
	dock: { seen: number? },
	pond: { seen: number? },
	loops: number,
	loop: Run?, -- FishingLoop in progress
	prevLoop: Run?, -- a finished loop that waits for its cast_again
	lastCast: number?,
	catch: string?, -- uid of the last catch, until its outcome is known
	visit: Run?, -- PondVisit in progress
	visitReach: number,
	visitTrain: number,
	visitClaims: number,
	shop: Run?,
	buy: { tokens: number, at: number }, -- limiter of buy_pressed
	buyId: string?, -- funnel session of the open purchase attempt
	buyItem: string?,
	cancelled: boolean, -- the open attempt's prompt was closed without buying
}

local states: { [Player]: State } = {}
local depths: { number } = {}
for _, egg in Eggs do
	table.insert(depths, egg.minDepth)
end

local AnalyticsService = {}

local budget = { tokens = BURST, at = os.clock() }
local queue: { { player: Player, label: string, fn: () -> () } } = {}
local dropped: { [string]: number } = {}

local function drop(reason: string)
	dropped[reason] = (dropped[reason] or 0) + 1
end

local function perMinute(): number
	return PER_PLAYER * math.max(1, #Players:GetPlayers())
end

local function run(label: string, fn: () -> ())
	task.spawn(function()
		local ok, err = pcall(fn)
		if not ok then
			drop("error")
			warn(`[Analytics] {label}: {err}`)
		end
	end)
end

-- Every AnalyticsService call. urgent: goes out now, whatever the budget (onboarding, purchases, leaving).
local function send(player: Player, label: string, fn: () -> (), urgent: boolean?)
	if urgent then
		Funnel.spend(budget, os.clock(), perMinute(), BURST)
		run(label, fn)
	elseif #queue == 0 and Funnel.allow(budget, os.clock(), perMinute(), BURST) then
		run(label, fn)
	elseif #queue < QUEUE_MAX then
		table.insert(queue, { player = player, label = label, fn = fn })
	else
		drop("queue_full")
	end
end

local function drainQueue()
	while #queue > 0 and Funnel.allow(budget, os.clock(), perMinute(), BURST) do
		local call = table.remove(queue, 1) :: any
		run(call.label, call.fn)
	end
end

local KEYS = {
	Enum.AnalyticsCustomFieldKeys.CustomField01.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField02.Name,
	Enum.AnalyticsCustomFieldKeys.CustomField03.Name,
}

local function keyed(list: { string }): { [string]: string }?
	if #list == 0 then
		return nil
	end
	local out = {}
	for i, v in list do
		out[KEYS[i]] = v
	end
	return out
end

local function customFields(fields: { [string]: any }?): { [string]: string }?
	return keyed(Funnel.fields(fields))
end

local function log(player: Player, name: string, value: number, fields: { [string]: any }?, urgent: boolean?)
	local custom = customFields(fields)
	send(player, name, function()
		AnalyticsRbx:LogCustomEvent(player, name, value, custom)
	end, urgent)
end

local function regionOf(data: any): number
	return Funnel.regionIndex(data.reach, depths)
end

-- Onboarding funnel step by name (Funnel.STEPS), once per player per session.
function AnalyticsService.step(player: Player, name: string)
	local st, index = states[player], Funnel.stepIndex(name)
	if st == nil or index == nil or st.seen[name] then
		return
	end
	st.seen[name] = true
	st.last = name
	local band = Funnel.timeBand(os.clock() - st.joinedAt)
	send(player, name, function()
		AnalyticsRbx:LogOnboardingFunnelStepEvent(player, index, name, { [KEYS[1]] = band })
	end, true)
end

local function funnelStep(
	player: Player,
	funnel: string,
	id: string,
	step: number,
	name: string,
	fields: { [string]: any }?,
	urgent: boolean?
)
	local custom, label = customFields(fields), Funnel.clean(name)
	send(player, `{funnel} {step}`, function()
		AnalyticsRbx:LogFunnelStepEvent(player, funnel, id, step, label, custom)
	end, urgent)
end

local function newRun(fields: { [string]: any }?, skip: boolean?): Run
	return { id = HttpService:GenerateGUID(false), step = 0, fields = fields, skip = skip, at = os.clock() }
end

-- Next step of a recurring funnel. Only right after the step before it: Roblox marks skipped steps as done.
local function advance(player: Player, funnel: string, r: Run?, step: number)
	if r == nil or r.step ~= step - 1 then
		return
	end
	r.step = step
	if not r.skip then
		funnelStep(player, funnel, r.id, step, Funnel.FUNNELS[funnel][step], r.fields)
	end
end

-- Funnels "Actions" and "Menus": called for every player action, name = a key of Funnel.AREAS.
local function act(player: Player, st: State, name: string)
	local area = Funnel.AREAS[name]
	if area == nil then
		return
	end
	local done = st.acts[area] or { id = HttpService:GenerateGUID(false), n = 0 }
	st.acts[area] = done
	done.n += 1
	local step = table.find(Funnel.TIMES, done.n)
	if step then
		funnelStep(player, "Actions", done.id, step, Funnel.FUNNELS.Actions[step], { a_area = area, b_action = name })
	end
	local menu = st.menu
	if menu and os.clock() - menu.at < Funnel.MENU_SECONDS and table.find(Funnel.PANELS[menu.name], area) then
		advance(player, "Menus", menu.run, 2)
	end
end

-- Counts something that can happen often: batched, sent as one event with value = the total (n, default 1).
-- fields: at most 3, sorted by key, few distinct values (Funnel.EVENTS).
function AnalyticsService.count(player: Player, name: string, fields: { [string]: any }?, n: number?)
	local st = states[player]
	if st == nil then
		return
	elseif Funnel.EVENTS[name] == nil then
		drop("unknown_event")
		return
	end
	if not Funnel.PASSIVE[name] then
		st.lastAction = name
		act(player, st, name)
	end
	Funnel.tally(st.batch, name, fields, n or 1)
end
local count = AnalyticsService.count

local function purchaseStep(player: Player, id: string, step: number, itemId: string)
	funnelStep(player, "RobuxPurchase", id, step, Funnel.FUNNELS.RobuxPurchase[step], { item = itemId }, true)
end

-- Recurring funnel "RobuxPurchase", step 1: the player pressed BUY on a Robux item (one funnel session per attempt).
function AnalyticsService.buyPressed(player: Player, itemId: string)
	local st = states[player]
	if st == nil then
		return
	elseif not Funnel.allow(st.buy, os.clock(), 6, 5) then
		drop("buy_rate")
		return
	end
	st.lastAction = "buy_pressed"
	act(player, st, "buy_pressed")
	local id = HttpService:GenerateGUID(false)
	st.buyId, st.buyItem = id, itemId
	st.cancelled = false
	purchaseStep(player, id, 1, itemId)
	if st.shop and os.clock() - st.shop.at < SHOP_WINDOW then
		advance(player, "Shop", st.shop, 2)
	end
end

-- Robux purchase: custom event "robux_purchase", value = Robux, breakdown by item id. Also step 2 of the
-- RobuxPurchase funnel, only when it follows a buy_pressed of the same item (a receipt retried at the next join
-- or a prompt from elsewhere logs no funnel step: the funnel would start at its end).
function AnalyticsService.purchase(player: Player, itemId: string, robux: number)
	log(player, "robux_purchase", robux, { item = itemId }, true)
	local st = states[player]
	if st then
		act(player, st, "robux_purchase")
	end
	if st and st.buyId and st.buyItem == itemId then
		purchaseStep(player, st.buyId, 2, itemId)
		advance(player, "Shop", st.shop, 3)
		st.buyId, st.buyItem = nil, nil
	end
end

-- The Roblox prompt was closed without buying. Exploit clients can fake it: it only counts an open attempt, once.
local function buyCancelled(player: Player?)
	local st = player and states[player]
	if player and st and st.buyId and not st.cancelled then
		st.cancelled = true
		count(player, "buy_cancelled", { a_item = st.buyItem })
	end
end

local function playBand(player: Player): string
	local data = DataService.get(player)
	return if data then Funnel.timeBand(data.stats.playSeconds) else "unknown"
end

local function economy(
	player: Player,
	flow: Enum.AnalyticsEconomyFlowType,
	amount: number,
	itemSku: string,
	kind: string,
	fields: { [string]: any }?,
	urgent: boolean?
)
	local data = DataService.get(player)
	if data == nil or amount <= 0 then
		return
	end
	local balance, custom = data.coins, customFields(fields)
	send(player, "economy", function()
		AnalyticsRbx:LogEconomyEvent(player, flow, "Coins", amount, balance, kind, itemSku, custom)
	end, urgent)
end

-- A coin upgrade was bought: the coins (fields: the level; the sku stays one per item, Roblox groups after 100) and
-- its funnel step. Rods: one step per rod. Everything else: funnel Upgrades, one funnel session per track.
function AnalyticsService.sink(player: Player, itemSku: string, amount: number, fields: { [string]: any }?)
	local st = states[player]
	if st == nil then
		return
	end
	st.lastAction = "upgrade_bought"
	act(player, st, if itemSku == "rod" then "rod_bought" else "upgrade_bought")
	economy(
		player,
		Enum.AnalyticsEconomyFlowType.Sink,
		amount,
		itemSku,
		Enum.AnalyticsEconomyTransactionType.Shop.Name,
		fields
	)
	local level, track = fields and fields.level, Funnel.TRACKS[itemSku]
	if itemSku == "rod" then
		funnelStep(player, "Rods", "rods", level, Economy.rods[level + 1].name, { a_play = playBand(player) })
	elseif track then
		funnelStep(player, "Upgrades", track, level, `level_{level}`, { a_track = track, b_play = playBand(player) })
	end
end

-- Coins earned, batched by source like the counts.
function AnalyticsService.source(player: Player, itemSku: string, amount: number)
	local st = states[player]
	if st then
		st.coins[itemSku] = (st.coins[itemSku] or 0) + amount
	end
end

local function flush(player: Player, data: any?, st: State, urgent: boolean?)
	local batch = st.batch
	st.batch = {}
	for _, e in batch do
		local custom = keyed(e.fields)
		send(player, e.name, function()
			AnalyticsRbx:LogCustomEvent(player, e.name, e.value, custom)
		end, urgent)
	end
	if data == nil then
		return
	end
	local coins, rest = st.coins, data.stats.coinsEarned - st.earned
	st.coins, st.earned = {}, data.stats.coinsEarned
	for _, amount in coins do
		rest -= amount
	end
	coins.tank_income = rest -- every other coin comes from the fish in the tank
	for sku, amount in coins do
		economy(
			player,
			Enum.AnalyticsEconomyFlowType.Source,
			amount,
			sku,
			Enum.AnalyticsEconomyTransactionType.Gameplay.Name,
			nil,
			urgent
		)
	end
end

-- What became of the last catch, asked at the next cast, the next catch or when the player leaves.
local function settleCatch(data: any?, st: State)
	local uid = st.catch
	st.catch = nil
	if uid and data then
		local outcome = if table.find(data.pens, uid) then "placed" elseif data.animals[uid] then "kept" else "sold"
		Funnel.tally(st.batch, "catch_outcome", { a_outcome = outcome }, 1)
	end
end

local function newLoop(player: Player, st: State)
	st.loops += 1
	local sampled = Funnel.sampled(st.loops)
	st.loop = newRun({ a_region = st.region, b_session = Funnel.timeBand(os.clock() - st.joinedAt) }, not sampled)
	count(player, "loop_started", { a_funnel = if sampled then "logged" else "sampled_out" })
	advance(player, "FishingLoop", st.loop, 1)
end

-- Came to the dock. A loop whose fish was caught stays open for its cast_again.
local function arrive(player: Player, st: State)
	local loop = st.loop
	if loop and loop.step >= 4 then
		advance(player, "FishingLoop", loop, 5) -- the hatch was skipped: it is over all the same
		st.prevLoop = loop
	end
	newLoop(player, st)
end

-- The cast meter started.
function AnalyticsService.castMeter(player: Player)
	local st = states[player]
	if st == nil then
		return
	end
	settleCatch(DataService.get(player), st)
	local entered = Funnel.presence(st.dock, true, os.clock(), ZONE_GRACE) == "enter"
	if entered or st.loop == nil or st.loop.step > 2 then -- step > 2: stayed on the dock after the last dive
		arrive(player, st)
	end
	advance(player, "FishingLoop", st.prevLoop, 6)
	st.prevLoop = nil
	advance(player, "FishingLoop", st.loop, 2)
end

function AnalyticsService.cast(player: Player, grade: string, region: string, super: boolean)
	local st = states[player]
	if st == nil then
		return
	end
	local now = os.clock()
	count(player, "cast", { a_grade = grade, b_region = region, c_super = if super then "super" else "normal" })
	if st.lastCast then
		count(player, "cast_gap", { a_gap = Funnel.gapBand(now - st.lastCast) })
	end
	st.lastCast = now
	advance(player, "FishingLoop", st.loop, 3)
end

-- An animal was caught or hatched. source = "cast" | "prismatic_egg" | "christmas_egg" | "free_item"; revealAt = s until its hatch is over.
function AnalyticsService.caught(player: Player, source: string, region: string, result: any, revealAt: number?)
	local st = states[player]
	if st == nil then
		return
	end
	local animal = result.animal
	settleCatch(DataService.get(player), st)
	if source == "cast" then
		count(player, "fish_picked", { a_region = region, b_rarity = animal.rarity })
		local loop = st.loop
		advance(player, "FishingLoop", loop, 4)
		task.delay(revealAt or 0, function()
			if states[player] == st then
				advance(player, "FishingLoop", loop, 5)
			end
		end)
	end
	count(player, "hatch", { a_source = source, b_rarity = animal.rarity, c_shine = animal.shine })
	if result.newDiscovery then
		count(player, "new_index_entry", { a_region = region, b_rarity = animal.rarity })
	end
	if result.regionAward then
		count(player, "region_completed", { a_region = result.regionAward.egg, b_status = result.regionAward.status })
	end
	if result.autoSold then
		count(player, "catch_outcome", { a_outcome = "auto_sold" })
	else
		st.catch = result.uid
	end
end

-- The 2x Reach pop-up at the pond: "offered" | "claimed" | "missed".
function AnalyticsService.pondBoost(player: Player, what: string)
	local st = states[player]
	if st == nil then
		return
	end
	if what == "claimed" then
		count(player, "pond_boost", { a_result = what })
		st.visitClaims += 1
		advance(player, "PondVisit", st.visit, 4)
	else
		Funnel.tally(st.batch, "pond_boost", { a_result = what }, 1) -- the game did it, not the player
		if what == "offered" then
			advance(player, "PondVisit", st.visit, 2) -- offers can come before 30 s
			advance(player, "PondVisit", st.visit, 3)
		end
	end
end

local function leavePond(player: Player, data: any?, st: State, urgent: boolean?)
	if st.visit == nil then
		return
	end
	st.visit = nil
	if data == nil then
		return
	end
	local seconds = data.stats.trainSeconds - st.visitTrain
	log(player, "pond_visit", seconds, {
		a_time = Funnel.timeBand(seconds),
		b_region = st.region,
		c_boosts = math.min(st.visitClaims, 3),
	}, urgent)
	log(player, "pond_reach", math.floor(data.reach - st.visitReach), { a_region = st.region }, urgent)
end

local function places(player: Player, data: any, st: State, now: number)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hrp == nil then
		return
	end
	local pos = hrp.Position
	local onDock, onPond, plot = WorldService.onDock(pos), WorldService.inTrainingPond(pos), WorldService.plotOf(player)
	if Funnel.presence(st.dock, onDock, now, ZONE_GRACE) == "enter" then
		arrive(player, st)
	end
	local pond = Funnel.presence(st.pond, onPond, now, ZONE_GRACE)
	if pond == "enter" then
		st.visit = newRun({ a_region = st.region, b_session = Funnel.timeBand(now - st.joinedAt) })
		st.visitReach, st.visitTrain, st.visitClaims = data.reach, data.stats.trainSeconds, 0
		st.lastAction = "pond_visit"
		act(player, st, "pond_visit")
		advance(player, "PondVisit", st.visit, 1)
	elseif pond == "leave" then
		leavePond(player, data, st)
	elseif st.visit and now - st.visit.at >= 30 then
		advance(player, "PondVisit", st.visit, 2)
	end
	local zone = if onDock
		then "dock"
		elseif onPond then "pond"
		elseif plot and WorldService.inPlot(plot, pos) then "own_aquarium"
		else "elsewhere"
	count(player, "zone_seconds", { a_zone = zone }, LOOP)
end

-- Settings and boosts that changed since the last check (DataService and Progress.grant stay free of analytics).
local function changes(player: Player, data: any, st: State)
	for key, value in data.settings do
		if key ~= "region" and st.settings[key] ~= value then -- the region is region_pick
			st.settings[key] = value
			local shown = if type(value) == "number" then (if value > 0 then "on" else "off") else tostring(value)
			count(player, "setting_changed", { a_key = key, b_value = shown })
		end
	end
	for id, untilT in data.boosts do
		if untilT > (st.boosts[id] or 0) then
			count(player, "boost_started", { a_boost = id })
		end
		st.boosts[id] = untilT
	end
end

local function sumValues(t: { [string]: number }): number
	local n = 0
	for _, v in t do
		n += v
	end
	return n
end

-- Steps that follow from saved state; run silently at load (baseline), then every LOOP seconds.
local function derive(player: Player, data: any, st: State, silent: boolean)
	local function mark(name: string, cond: boolean)
		if cond and not st.seen[name] then
			if silent then
				st.seen[name] = true
			else
				AnalyticsService.step(player, name)
			end
		end
	end
	local region, secs = regionOf(data), data.stats.playSeconds
	mark("first_fish_placed_in_tank", #data.pens > 0)
	mark("first_coins_earned", data.stats.coinsEarned > 0)
	mark("first_playtime_gift_claimed", next(data.playtime.claimed) ~= nil)
	mark(
		"first_quest_claimed",
		next(data.quests.claimed) ~= nil or next(data.weekly.claimed) ~= nil or next(data.achievements) ~= nil
	)
	mark("first_upgrade_bought", sumValues(data.upgrades) > 0)
	mark("first_rod_bought", data.upgrades.rod > 0)
	mark("first_pond_upgrade", data.upgrades.train > 0)
	mark("reached_region_2", region >= 2)
	mark("reached_region_3", region >= 3)
	mark("ten_minutes_played", secs >= 600)
	mark("reached_region_5", region >= 5)
	mark("thirty_minutes_played", secs >= 1800)
	mark("reached_region_8", region >= 8)
	mark("one_hour_played", secs >= 3600)
end

local function sessionSeconds(st: State): number
	return math.floor(os.clock() - st.joinedAt)
end

-- progress_tick: value = seconds covered, breakdown = region / rod level / pond level. progress_wealth: value = total
-- gold, breakdown = tank count / region / session time band.
local function tick(player: Player, data: any, st: State, now: number)
	if now >= st.nextTick then
		st.nextTick = now + TICK
		log(
			player,
			"progress_tick",
			TICK,
			{ a_region = regionOf(data), b_rod = data.upgrades.rod + 1, c_pond = data.upgrades.train }
		)
	end
	if now >= st.nextWealth then
		st.nextWealth = now + WEALTH
		log(player, "progress_wealth", math.floor(data.stats.coinsEarned), {
			a_tank = #data.pens,
			b_region = regionOf(data),
			c_session = Funnel.timeBand(sessionSeconds(st)),
		})
	end
end

local function regionStep(player: Player, region: number)
	funnelStep(player, "Regions", "regions", region, Eggs[region].name, { a_play = playBand(player) })
end

local function onLoaded(player: Player, data: any)
	if player.Parent ~= Players then
		return -- left while loading: nothing would clear the state
	end
	local now = os.clock()
	local st: State = {
		seen = {},
		last = "none",
		joinedAt = now,
		nextTick = now + TICK,
		nextWealth = now + WEALTH,
		buy = { tokens = 5, at = now },
		cancelled = false,
		region = regionOf(data),
		acts = {},
		batch = {},
		coins = {},
		earned = data.stats.coinsEarned,
		nextFlush = now + FLUSH,
		lastAction = "none",
		track = { tokens = 10, at = now },
		settings = table.clone(data.settings),
		boosts = table.clone(data.boosts),
		dock = {},
		pond = {},
		loops = 0,
		visitReach = 0,
		visitTrain = 0,
		visitClaims = 0,
	}
	states[player] = st
	derive(player, data, st, true)
	if data.stats.hatches > 0 then
		for _, name in { "first_cast_meter", "first_cast_done", "first_fish_picked", "first_hatch_revealed" } do
			st.seen[name] = true
		end
	end
	local new = data.stats.casts == 0 and data.stats.hatches == 0
	if new then
		AnalyticsService.step(player, "joined")
		regionStep(player, 1)
	else
		st.seen.joined = true
	end
	log(player, "session_start", 1, { a_player = if new then "new" else "returning", b_region = st.region })
end

-- Ends the player's analytics session: clears the per-player tables and logs session_end once. Runs from the
-- DataService release (save still loaded) and again from PlayerRemoving, where it only clears what is left.
local function endSession(player: Player)
	local st = states[player]
	local data = DataService.get(player)
	states[player] = nil
	if st then
		leavePond(player, data, st, true)
		settleCatch(data, st)
		flush(player, data, st, true)
		-- what still waits in the queue goes out now: later the player is gone
		for i = #queue, 1, -1 do
			if queue[i].player == player then
				local call = table.remove(queue, i) :: any
				Funnel.spend(budget, os.clock(), perMinute(), BURST)
				run(call.label, call.fn)
			end
		end
		log(
			player,
			"session_last_action",
			sessionSeconds(st),
			{ a_action = st.lastAction, b_total = playBand(player) },
			true
		)
		-- last funnel step + play time: where this player stopped
		log(player, "session_end", sessionSeconds(st), {
			a_last_step = st.last,
			b_region = if data then regionOf(data) else "unknown",
			c_total = playBand(player),
		}, true)
	end
end

-- Client report (untrusted, names from fixed lists): a panel was opened, or the odds of a shop item.
local function onTrack(player: Player, kind: string, name: string)
	local st = states[player]
	if st == nil then
		return
	elseif not Funnel.allow(st.track, os.clock(), 30, 10) then
		drop("client_rate")
		return
	end
	if kind == "item" then
		count(player, "shop_item_viewed", { a_item = name })
		return
	end
	count(player, "panel_opened", { a_panel = name })
	st.menu = nil
	if #Funnel.PANELS[name] > 0 then
		local menu = { name = name, at = os.clock(), run = newRun({ a_menu = name }) }
		st.menu = menu
		advance(player, "Menus", menu.run, 1)
	end
	st.shop = nil
	if name == "ShopPanel" then
		st.shop = newRun({ a_region = st.region, b_session = Funnel.timeBand(sessionSeconds(st)) })
		advance(player, "Shop", st.shop, 1)
	end
end

local function reportDropped()
	local player = Players:GetPlayers()[1]
	if player == nil or next(dropped) == nil then
		return
	end
	local list = dropped
	dropped = {}
	for reason, n in list do
		warn(`[Analytics] dropped {n} ({reason})`)
		log(player, "analytics_dropped", n, { a_reason = reason })
	end
end

-- The services call these in the middle of a catch or a buy: an error in here must never stop one.
for name, fn in AnalyticsService :: any do
	(AnalyticsService :: any)[name] = function(...)
		local ok, err = pcall(fn, ...)
		if not ok then
			drop("error")
			warn(`[Analytics] {name}: {err}`)
		end
	end
end

function AnalyticsService.start()
	DataService.onLoaded(onLoaded)
	DataService.onRelease(endSession)
	Players.PlayerRemoving:Connect(endSession)
	Net.on("Track", 5, function(kind, name)
		return type(name) == "string"
			and (
				(kind == "panel" and Funnel.PANELS[name] == true)
				or (kind == "item" and Progress.shopItem[name] ~= nil)
			)
	end, onTrack)
	-- only listens: ShopService grants
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, _, bought)
		if not bought then
			buyCancelled(Players:GetPlayerByUserId(userId))
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, _, bought)
		if not bought then
			buyCancelled(player)
		end
	end)
	task.spawn(function()
		local nextReport = os.clock() + FLUSH
		while true do
			task.wait(LOOP)
			local now = os.clock()
			drainQueue()
			if now >= nextReport then
				nextReport = now + FLUSH
				reportDropped()
			end
			for _, player in Players:GetPlayers() do
				local st, data = states[player], DataService.get(player)
				if st and data then
					local ok, err = pcall(function()
						derive(player, data, st, false)
						local region = regionOf(data)
						if region > st.region then
							st.region = region
							regionStep(player, region)
							send(player, "progression", function()
								AnalyticsRbx:LogProgressionEvent(
									player,
									"Regions",
									Enum.AnalyticsProgressionType.Complete,
									region,
									`region_{region}`
								)
							end)
						end
						places(player, data, st, now)
						changes(player, data, st)
						tick(player, data, st, now)
						if now >= st.nextFlush then
							st.nextFlush = now + FLUSH
							flush(player, data, st)
						end
					end)
					if not ok then
						warn(`[Analytics] loop: {err}`)
					end
				end
			end
		end
	end)
end

return AnalyticsService
