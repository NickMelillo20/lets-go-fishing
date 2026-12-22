--!strict
-- Pure helpers for the server AnalyticsService: event and funnel names, field packing, bands, batching, rate limiter.
-- Roblox limits (create.roblox.com/docs/production/analytics/event-types, read 2026-12-22): 100 custom event names,
-- 10 funnels, 100 steps per funnel, 3 custom fields, 8,000 field combinations in the whole game, and
-- 120 + 20 x players calls per minute. tests/funnel.spec.luau checks the tables below against them.

local Funnel = {}

-- Order is the funnel position in Creator Hub (step 1 = first). Roblox marks every earlier step done when a later
-- one is logged, so the order is the order players really reach them (Economy prices, pacing v8). Once live data
-- exists: append only, reordering breaks old data.
Funnel.STEPS = {
	"joined",
	"first_cast_meter",
	"first_cast_done",
	"first_fish_picked",
	"first_hatch_revealed",
	"first_fish_placed_in_tank",
	"first_coins_earned",
	"first_playtime_gift_claimed", -- claimable at 30 s
	"first_quest_claimed", -- first1 (catch a fish) pays 100 coins
	"first_upgrade_bought", -- hook 25 or the Bamboo Rod 100
	"first_rod_bought",
	"first_pond_upgrade", -- 500 coins
	"reached_region_2", -- 250 m
	"reached_region_3", -- 1,000 m
	"ten_minutes_played",
	"reached_region_5", -- about 10 min
	"thirty_minutes_played",
	"reached_region_8", -- about 58 min
	"one_hour_played",
}

-- Every custom event -> how many field combinations it can make (the last three groups: an estimate of the real ones,
-- because rod, pond, region and tank grow together). A name that is not here is refused and counted as dropped.
Funnel.EVENTS = {
	-- fishing
	cast = 128, -- grade x region x super
	cast_gap = 6,
	loop_started = 2,
	region_pick = 16,
	fish_picked = 112, -- region x rarity
	fish_got_away = 16,
	dive_closed = 32,
	hatch = 133, -- source x rarity x shine (Christmas: only cast x shine and christmas_egg)
	new_index_entry = 128, -- region x rarity
	catch_outcome = 4,
	super_cast = 3,
	free_item_claimed = 4,
	-- pond
	pond_visit = 320, -- time band x region x boosts claimed
	pond_reach = 16,
	pond_boost = 3,
	reach_hint_shown = 1,
	-- tank, rods, upgrades (the buys themselves are Economy sinks and funnel steps)
	tank_change = 32,
	fish_sold = 3,
	rod_equipped = 29,
	upgrade_refused = 7,
	-- rewards
	quest_claimed = 100,
	daily_claimed = 7,
	playtime_claimed = 7,
	milestone_claimed = 80,
	cosmetic_equipped = 60,
	region_completed = 32,
	boost_started = 4,
	-- menus and Robux
	panel_opened = 12,
	shop_item_viewed = 30, -- Config/Shop items
	buy_cancelled = 30,
	robux_purchase = 30,
	setting_changed = 10,
	plot_visit = 1,
	feedback_sent = 1,
	-- session
	session_start = 32,
	session_last_action = 200,
	zone_seconds = 4,
	analytics_dropped = 6,
	session_end = 800,
	progress_tick = 1500,
	progress_wealth = 900,
}

-- Things that happen to the player: or come along with an action: never the "last action".
Funnel.PASSIVE = {
	reach_hint_shown = true,
	boost_started = true,
	zone_seconds = true,
	loop_started = true,
	cast_gap = true,
	new_index_entry = true,
	region_completed = true,
}

-- Recurring funnels with fixed steps: one funnel session per run. Roblox completes every skipped step by itself, so
-- a step is only logged right after the one before it.
Funnel.FUNNELS = {
	FishingLoop = { "dock_arrived", "meter_started", "cast_done", "fish_picked", "hatch_revealed", "cast_again" },
	PondVisit = { "entered_pond", "stayed_30s", "boost_offered", "boost_claimed" },
	Shop = { "shop_opened", "buy_pressed", "purchased" },
	RobuxPurchase = { "buy_pressed", "purchased" },
	Actions = { "did_once", "did_twice", "did_5_times", "did_20_times" }, -- TIMES
	Menus = { "menu_opened", "did_something" },
}
-- Funnels whose steps come from the config: Rods (28, one per rod bought), Upgrades (level_1..), Regions (16).
Funnel.GROWING = { "Rods", "Upgrades", "Regions" }

-- Economy.upgrades id -> its track in the Upgrades funnel (funnel session = the track, breakdown field = the track).
Funnel.TRACKS = {
	reel = "hook",
	income = "aquarium_ads",
	train = "pond",
	pens = "tank_slots",
	water = "water",
	plants = "plants",
	polish = "shiny_polish",
}

-- Every player action -> its area. Funnel "Actions": one funnel session per area and play session (Roblox keeps the 10
-- latest of a player, so at most 10 areas), steps = the TIMES-th action in it, breakdown fields = area and action.
-- tests/funnel.spec.luau: every event that is not in PASSIVE and is counted for a player has an area.
Funnel.AREAS = {
	cast = "fishing",
	region_pick = "fishing",
	fish_picked = "fishing",
	fish_got_away = "fishing",
	dive_closed = "fishing",
	hatch = "fishing",
	super_cast = "fishing",
	free_item_claimed = "fishing",
	pond_visit = "pond",
	pond_boost = "pond",
	tank_change = "tank",
	fish_sold = "selling",
	catch_outcome = "selling",
	rod_bought = "rods",
	rod_equipped = "rods",
	upgrade_bought = "upgrades",
	upgrade_refused = "upgrades",
	quest_claimed = "rewards",
	daily_claimed = "rewards",
	playtime_claimed = "rewards",
	milestone_claimed = "rewards",
	cosmetic_equipped = "rewards",
	shop_item_viewed = "shop",
	buy_pressed = "shop",
	buy_cancelled = "shop",
	robux_purchase = "shop",
	panel_opened = "menus",
	setting_changed = "social",
	plot_visit = "social",
	feedback_sent = "social",
}
Funnel.TIMES = { 1, 2, 5, 20 }

-- Panels the client may report as opened (their ScreenGui names) -> the areas a player can act in from there.
-- Funnel "Menus": opened, then an action in one of them within MENU_SECONDS. {} = only for reading, no funnel.
Funnel.PANELS = {
	ChristmasPanel = { "shop" },
	FeedbackPanel = { "social" },
	AquariumPanel = { "upgrades", "tank" },
	FishPanel = { "tank", "selling" },
	IndexPanel = {},
	InventoryPanel = { "tank", "selling" },
	PlaytimePanel = { "rewards" },
	ProfilePanel = {},
	QuestPanel = { "rewards" },
	RewardsPanel = { "rewards" },
	RodPanel = { "rods" },
	SettingsPanel = { "social" },
	ShopPanel = { "shop" },
	UpgradePanel = { "upgrades" },
} :: { [string]: { string } }
Funnel.MENU_SECONDS = 120

local INDEX: { [string]: number } = {}
for i, name in Funnel.STEPS do
	INDEX[name] = i
end

function Funnel.stepIndex(name: string): number?
	return INDEX[name]
end

-- How many regions a Reach unlocks: depths = every region's minDepth.
function Funnel.regionIndex(reach: number, depths: { number }): number
	local n = 0
	for _, d in depths do
		if d <= reach then
			n += 1
		end
	end
	return n
end

-- Coarse band of a duration, so a custom field has few distinct values (Roblox charts group by value).
function Funnel.timeBand(seconds: number): string
	return if seconds < 60
		then "0-1m"
		elseif seconds < 300 then "1-5m"
		elseif seconds < 900 then "5-15m"
		elseif seconds < 3600 then "15-60m"
		else "1h+"
end

-- Seconds between two casts.
function Funnel.gapBand(seconds: number): string
	return if seconds < 15
		then "0-15s"
		elseif seconds < 30 then "15-30s"
		elseif seconds < 60 then "30-60s"
		elseif seconds < 120 then "1-2m"
		elseif seconds < 300 then "2-5m"
		else "5m+"
end

-- Names and values may not hold commas, quotes or newlines (AnalyticsService reference).
function Funnel.clean(s: string): string
	return string.sub((string.gsub(s, "[,\"'\r\n]", "")), 1, 50)
end

-- Roblox charts break down by at most 3 string fields (CustomField01..03). Takes the first 3 keys in sorted order.
function Funnel.fields(t: { [string]: any }?): { string }
	local keys = {}
	for k in t or {} do
		table.insert(keys, k)
	end
	table.sort(keys)
	local out = {}
	for i = 1, math.min(3, #keys) do
		out[i] = Funnel.clean(tostring((t :: any)[keys[i]]))
	end
	return out
end

export type Tally = { [string]: { name: string, fields: { string }, value: number } }

-- Adds to a batch: one entry per event name + field values, sent later as one call with the total as its value.
function Funnel.tally(batch: Tally, name: string, fields: { [string]: any }?, n: number)
	local list = Funnel.fields(fields)
	local key = `{name},{table.concat(list, ",")}`
	local entry = batch[key]
	if entry then
		entry.value += n
	else
		batch[key] = { name = name, fields = list, value = n }
	end
end

-- Is the player in a zone, with a grace so a short step outside does not end the visit.
-- state = { seen: time last inside, nil = outside }. Returns "enter", "leave" or nil.
function Funnel.presence(state: { seen: number? }, here: boolean, now: number, grace: number): string?
	if here then
		local entered = state.seen == nil
		state.seen = now
		return if entered then "enter" else nil
	elseif state.seen and now - state.seen >= grace then
		state.seen = nil
		return "leave"
	end
	return nil
end

-- The loop funnel costs 6 calls: log the first 3 loops of a session, then every 5th.
function Funnel.sampled(n: number): boolean
	return n <= 3 or n % 5 == 0
end

type Bucket = { tokens: number, at: number }

-- Token bucket: refills it and takes one token, even below zero (a call that must go out now).
function Funnel.spend(state: Bucket, now: number, perMinute: number, burst: number)
	state.tokens = math.min(burst, state.tokens + (now - state.at) * perMinute / 60) - 1
	state.at = now
end

-- Returns true and spends one token if one is left.
function Funnel.allow(state: Bucket, now: number, perMinute: number, burst: number): boolean
	Funnel.spend(state, now, perMinute, burst)
	if state.tokens < 0 then
		state.tokens += 1
		return false
	end
	return true
end

return Funnel
