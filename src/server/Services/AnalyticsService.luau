--!strict
-- Roblox Analytics (Creator Hub > Analytics): onboarding funnel, 30 s progress ticks, economy and progression events.
-- Server-only. Every call is pcall'd and never yields game code; a failure only warns. See docs/ANALYTICS.md.
-- Steps are logged once per player per session. Steps a returning player already passed are marked seen silently at
-- load, so the funnel counts each player once. shortcut: no persisted "logged" flags (would need a save migration).

local AnalyticsRbx = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Eggs = require(ReplicatedStorage.Shared.Config.Eggs)
local Funnel = require(ReplicatedStorage.Shared.Util.Funnel)
local DataService = require(script.Parent.DataService)

local TICK = 30 -- s between progress_tick events (2/min/player)
local WEALTH = 120 -- s between progress_wealth events
local LOOP = 2 -- s between state checks

type State = {
	seen: { [string]: boolean },
	last: string, -- last funnel step reached
	joinedAt: number,
	nextTick: number,
	nextWealth: number,
	econ: { tokens: number, at: number },
	buy: { tokens: number, at: number }, -- limiter of buy_pressed
	buyId: string?, -- funnel session of the open purchase attempt
	buyItem: string?,
}

local states: { [Player]: State } = {}
local depths: { number } = {}
for _, egg in Eggs do
	table.insert(depths, egg.minDepth)
end

local AnalyticsService = {}

local function safe(label: string, fn: () -> ())
	task.spawn(function()
		local ok, err = pcall(fn)
		if not ok then
			warn(`[Analytics] {label}: {err}`)
		end
	end)
end

local function customFields(fields: { [string]: any }?): { [string]: string }?
	local list = Funnel.fields(fields)
	if #list == 0 then
		return nil
	end
	local keys = {
		Enum.AnalyticsCustomFieldKeys.CustomField01,
		Enum.AnalyticsCustomFieldKeys.CustomField02,
		Enum.AnalyticsCustomFieldKeys.CustomField03,
	}
	local out = {}
	for i, v in list do
		out[keys[i].Name] = v
	end
	return out
end

local function log(player: Player, name: string, value: number, fields: { [string]: any }?)
	safe(name, function()
		AnalyticsRbx:LogCustomEvent(player, name, value, customFields(fields))
	end)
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
	safe(name, function()
		AnalyticsRbx:LogOnboardingFunnelStepEvent(
			player,
			index,
			name,
			{ [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = Funnel.timeBand(os.clock() - st.joinedAt) }
		)
	end)
end

local function purchaseStep(player: Player, id: string, step: number, name: string, itemId: string)
	safe(name, function()
		AnalyticsRbx:LogFunnelStepEvent(player, "RobuxPurchase", id, step, name, customFields({ item = itemId }))
	end)
end

-- Recurring funnel "RobuxPurchase", step 1: the player pressed BUY on a Robux item (one funnel session per attempt).
function AnalyticsService.buyPressed(player: Player, itemId: string)
	local st = states[player]
	if st == nil or not Funnel.allow(st.buy, os.clock(), 6, 5) then
		return
	end
	local id = HttpService:GenerateGUID(false)
	st.buyId, st.buyItem = id, itemId
	purchaseStep(player, id, 1, "buy_pressed", itemId)
end

-- Robux purchase: custom event "robux_purchase", value = Robux, breakdown by item id. Also step 2 of the
-- RobuxPurchase funnel, only when it follows a buy_pressed of the same item (a receipt retried at the next join
-- or a prompt from elsewhere logs no funnel step: the funnel would start at its end).
function AnalyticsService.purchase(player: Player, itemId: string, robux: number)
	log(player, "robux_purchase", robux, { item = itemId })
	local st = states[player]
	if st and st.buyId and st.buyItem == itemId then
		purchaseStep(player, st.buyId, 2, "purchased", itemId)
		st.buyId, st.buyItem = nil, nil
	end
end

-- Generic custom event. fields (max 3, sorted by key) become breakdown dimensions; a numeric `value` field is the value.
function AnalyticsService.event(player: Player, name: string, fields: { [string]: any }?)
	local value = 1
	local rest = fields
	if fields and type(fields.value) == "number" then
		value = fields.value
		rest = table.clone(fields)
		rest.value = nil
	end
	log(player, name, value, rest)
end

-- Coins flow. Rate limited (a purchase burst early on must not flood the budget).
local function economy(
	player: Player,
	sink: boolean,
	amount: number,
	itemSku: string,
	kind: string,
	fields: { [string]: any }?
)
	local st = states[player]
	local data = DataService.get(player)
	if st == nil or data == nil or amount <= 0 or not Funnel.allow(st.econ, os.clock(), 6, 10) then
		return
	end
	local balance = data.coins
	safe("economy", function()
		AnalyticsRbx:LogEconomyEvent(
			player,
			if sink then Enum.AnalyticsEconomyFlowType.Sink else Enum.AnalyticsEconomyFlowType.Source,
			"Coins",
			amount,
			balance,
			kind,
			itemSku,
			customFields(fields)
		)
	end)
end

-- fields: breakdown of the sku (the level bought); the sku itself stays one per item (Roblox groups after 100).
function AnalyticsService.sink(player: Player, itemSku: string, amount: number, fields: { [string]: any }?)
	economy(player, true, amount, itemSku, Enum.AnalyticsEconomyTransactionType.Shop.Name, fields)
end

function AnalyticsService.source(player: Player, itemSku: string, amount: number)
	economy(player, false, amount, itemSku, Enum.AnalyticsEconomyTransactionType.Gameplay.Name)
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

local lastRegion: { [Player]: number } = {}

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
		econ = { tokens = 10, at = now },
		buy = { tokens = 5, at = now },
	}
	states[player] = st
	lastRegion[player] = regionOf(data)
	derive(player, data, st, true)
	if data.stats.hatches > 0 then
		for _, name in { "first_cast_meter", "first_cast_done", "first_fish_picked", "first_hatch_revealed" } do
			st.seen[name] = true
		end
	end
	if data.stats.casts == 0 and data.stats.hatches == 0 then
		AnalyticsService.step(player, "joined")
	else
		st.seen.joined = true
	end
end

-- Ends the player's analytics session: clears the per-player tables and logs session_end once. Runs from the
-- DataService release (save still loaded) and again from PlayerRemoving, where it only clears what is left.
local function endSession(player: Player)
	local st = states[player]
	local data = DataService.get(player)
	states[player] = nil
	lastRegion[player] = nil
	if st then
		-- last funnel step + play time: where this player stopped
		log(player, "session_end", sessionSeconds(st), {
			a_last_step = st.last,
			b_region = if data then regionOf(data) else "unknown",
			c_total = if data then Funnel.timeBand(data.stats.playSeconds) else "unknown",
		})
	end
end

function AnalyticsService.start()
	DataService.onLoaded(onLoaded)
	DataService.onRelease(endSession)
	Players.PlayerRemoving:Connect(endSession)
	task.spawn(function()
		while true do
			task.wait(LOOP)
			local now = os.clock()
			for _, player in Players:GetPlayers() do
				local st, data = states[player], DataService.get(player)
				if st and data then
					local ok, err = pcall(function()
						derive(player, data, st, false)
						local region = regionOf(data)
						if region > (lastRegion[player] or region) then
							lastRegion[player] = region
							safe("progression", function()
								AnalyticsRbx:LogProgressionEvent(
									player,
									"Regions",
									Enum.AnalyticsProgressionType.Complete,
									region,
									`region_{region}`
								)
							end)
						end
						tick(player, data, st, now)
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
