--!strict
-- Pure helpers for the server AnalyticsService: the ordered onboarding steps, custom-field packing and a rate limiter.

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

-- Roblox charts break down by at most 3 string fields (CustomField01..03). Takes the first 3 keys in sorted order.
function Funnel.fields(t: { [string]: any }?): { string }
	local keys = {}
	for k in t or {} do
		table.insert(keys, k)
	end
	table.sort(keys)
	local out = {}
	for i = 1, math.min(3, #keys) do
		out[i] = string.sub(tostring((t :: any)[keys[i]]), 1, 50)
	end
	return out
end

-- Token bucket: state = { tokens, at }. Returns true and spends one token if allowed.
function Funnel.allow(state: { tokens: number, at: number }, now: number, perMinute: number, burst: number): boolean
	state.tokens = math.min(burst, state.tokens + (now - state.at) * perMinute / 60)
	state.at = now
	if state.tokens < 1 then
		return false
	end
	state.tokens -= 1
	return true
end

return Funnel
