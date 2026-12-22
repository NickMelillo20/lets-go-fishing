--!strict
-- Owns every player save. ProfileStore gives session locking, UpdateAsync writes, retries with
-- backoff and BindToClose; we also save every SAVE_INTERVAL (ProfileStore's own autosave is 300 s). A failed load kicks the player: defaults are never
-- written over a save we could not read.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProfileStore = require(script.Parent.Parent.Vendor.ProfileStore)
local Template = require(script.Parent.Parent.Data.Template)
local Migrations = require(script.Parent.Parent.Data.Migrations)
local Net = require(script.Parent.Parent.Net)
local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local Offers = require(ReplicatedStorage.Shared.Util.Offers)

local STORE_NAME = "BalanceTest_PlayerData_v2" -- v2: everyone starts fresh (user 2026-12-21); the old saves stay in PlayerData_v1
local SYNC_INTERVAL = 0.25 -- seconds; dirty players are synced in one batch
local SAVE_INTERVAL = 60 -- seconds; one profile:Save() per player, well inside DataStore budgets

-- Settings the client may change, with their check.
local SETTINGS: { [string]: (any) -> boolean } = {
	music = function(v)
		return type(v) == "number" and v >= 0 and v <= 1
	end,
	sfx = function(v)
		return type(v) == "number" and v >= 0 and v <= 1
	end,
	reducedMotion = function(v)
		return type(v) == "boolean"
	end,
	screenShake = function(v)
		return type(v) == "boolean"
	end,
	skipHatch = function(v)
		return type(v) == "boolean"
	end,
	-- "" = auto; a region id is also checked against the player's Reach in the handler
	region = function(v)
		return type(v) == "string" and #v <= 40
	end,
}

type Callback = (Player, any) -> ()

local store = ProfileStore.New(STORE_NAME, Template)
local profiles: { [Player]: any } = {}
local dirty: { [Player]: boolean } = {} -- true = whole snapshot (markDirty), false = light sync (markLight)
local closing: { [number]: any } = {} -- [UserId] = profile whose last save has not landed yet
local loadedCallbacks: { Callback } = {}
local releaseCallbacks: { Callback } = {}

local DataService = {}

-- limited offers: itemId -> seconds left; absent = hide (no product yet, bought, perk already owned, or over)
local function offersLeft(player: Player, data: any): { [string]: number }
	local offers = {}
	for _, offer in Shop.offers do
		local item = Progress.shopItem[offer.itemId]
		if item and item.productId ~= 0 then
			local flag = if item.perk then `perk:{item.perk}` else `offer:{offer.itemId}`
			local owned = item.perk ~= nil and player:GetAttribute(item.perk) == true
			local left =
				Offers.secondsLeft(data.stats.playSeconds, offer.windowSeconds, owned or data.receipts[flag] ~= nil)
			if left > 0 then
				offers[offer.itemId] = left
			end
		end
	end
	return offers
end

local function snapshot(player: Player, data: any): any
	local copy = table.clone(data)
	copy.offers = offersLeft(player, data)
	copy.receipts = nil -- server-only
	copy.lost = nil -- server-only: animals parked by Migrations.pruneSpecies
	return copy
end

-- Light sync: only what the 1 s ticks change (income, play time, pond Reach). client/State swaps these top-level
-- keys into its last snapshot, so the whole save (a 500-fish bag) is not sent again every second.
local function lightSnapshot(player: Player, data: any): any
	return {
		partial = true,
		coins = data.coins,
		reach = data.reach,
		stats = data.stats,
		playtime = data.playtime,
		offers = offersLeft(player, data),
	}
end

local function load(player: Player)
	local started = os.clock()
	-- a failed last save is retried by ProfileStore for a while. Loading on the same server before it lands would
	-- bring back the older copy and void the retry. Still waiting after 60 s: Cancel below is true, so kick.
	while closing[player.UserId] and player.Parent == Players and os.clock() - started <= 60 do
		task.wait(0.1)
	end
	local profile = store:StartSessionAsync(`Player_{player.UserId}`, {
		-- give up after 60 s too: with a Cancel given ProfileStore has no timeout of its own, and a player
		-- would walk a dead game while DataStores are down. The kick below tells them to rejoin.
		Cancel = function()
			return player.Parent ~= Players or os.clock() - started > 60
		end,
	})
	if profile == nil then
		if player.Parent == Players then
			player:Kick("Your data could not be loaded. Please rejoin in a minute.")
		end
		return
	end

	-- Migrate before Reconcile: Reconcile would stamp the current schemaVersion onto an old save.
	local migrated, err = Migrations.run(profile.Data, AnimalStats.species)
	if migrated == nil then
		warn(`[DataService] {player.UserId}: {err}`)
		profile:EndSession() -- Data untouched, so this saves nothing new
		player:Kick("This server is out of date for your save. Please rejoin.")
		return
	end
	profile.Data = migrated
	profile:AddUserId(player.UserId) -- GDPR erasure lookup
	profile:Reconcile()
	-- species missing from Config/Species would crash every income lookup: their animals wait in data.lost
	-- (never deleted) and come back into the bag when the species is known again
	local parked, lostEntries, restored = Migrations.pruneSpecies(profile.Data, AnimalStats.species)
	AnimalStats.refreshEggs(profile.Data)
	AnimalStats.restoreRecord(profile.Data)
	if lostEntries > 0 then -- event and egg entries are not discoveries
		profile.Data.stats.discoveries = AnimalStats.discoveries(profile.Data)
	end
	if parked + lostEntries + restored > 0 then
		warn(
			`[DataService] {player.UserId}: unknown species: parked {parked} animals in data.lost, dropped {lostEntries} index entries; restored {restored} animals`
		)
	end

	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		dirty[player] = nil
		if player.Parent == Players then
			player:Kick("Your save was opened on another server. Please rejoin.")
		end
	end)

	if player.Parent ~= Players then
		profile:EndSession()
		return
	end

	profiles[player] = profile
	-- StartSessionAsync waited for the API check, so the state is final here.
	if ProfileStore.DataStoreState ~= "Access" then
		warn(`[DataService] DataStores unavailable ({ProfileStore.DataStoreState}): progress will NOT be saved`)
		Net.fire(player, "Notify", {
			kind = "bad",
			text = "⚠️ Saving is OFF in Studio: publish the place, then Game Settings → Security → Enable Studio Access to API Services",
		})
	end
	for _, cb in loadedCallbacks do
		task.spawn(cb, player, profile.Data)
	end
	Net.fire(player, "DataSync", snapshot(player, profile.Data))
end

local function release(player: Player)
	local profile = profiles[player]
	if profile == nil then
		return
	end
	for _, cb in releaseCallbacks do
		local ok, err = pcall(cb, player, profile.Data)
		if not ok then
			warn(`[DataService] release callback failed: {err}`)
		end
	end
	local userId, now = player.UserId, os.time()
	profile.Data.lastLogout = now
	closing[userId] = profile
	profile.OnAfterSave:Connect(function(saved)
		-- another copy: an earlier save was still in flight, or another server owns the session now. The DataStore
		-- answers again, so the last save is through or refused within its longest retry pause (20 s).
		task.delay(if saved.lastLogout == now then 0 else 25, function()
			if closing[userId] == profile then
				closing[userId] = nil
			end
		end)
	end)
	profile:EndSession()
end

-- Data of a loaded player, or nil (not loaded yet, failed, or leaving).
function DataService.get(player: Player): any?
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

-- Runs for every player whose save loads, including ones already loaded.
function DataService.onLoaded(cb: Callback)
	table.insert(loadedCallbacks, cb)
	for player, profile in profiles do
		task.spawn(cb, player, profile.Data)
	end
end

-- Runs just before a save is released (leave/shutdown): last chance to write session state.
function DataService.onRelease(cb: Callback)
	table.insert(releaseCallbacks, cb)
end

-- Writes the save now instead of at the next autosave (Robux purchases).
function DataService.saveNow(player: Player)
	local profile = profiles[player]
	if profile then
		profile:Save()
	end
end

-- Saves now and yields until ProfileStore confirms the write (Robux purchases). true = the DataStore holds the
-- save. false = no confirmation within `timeout` seconds (a failed write fires no signal), no profile, or the
-- session ended; the change is still in memory and goes out with a later save.
-- holds(saved) checks the stored copy for the caller's change: a save already in flight may have been read
-- before that change, and its confirmation must not count. Without it the first confirmed save counts.
function DataService.saveAndWait(player: Player, timeout: number, holds: ((saved: any) -> boolean)?): boolean
	local profile = profiles[player]
	if profile == nil or not profile:IsActive() then
		return false
	end
	if ProfileStore.DataStoreState ~= "Access" then
		profile:Save()
		return true -- Studio without API access: ProfileStore writes to a mock table, nothing to confirm
	end
	if holds and holds(profile.LastSavedData) then
		return true -- an earlier save already stored it (a retry after a slow write): no second write
	end
	local result: boolean? = nil
	local waiting: thread? = nil
	local function finish(ok: boolean)
		if result == nil then
			result = ok
			if waiting then
				task.spawn(waiting)
			end
		end
	end
	-- OnAfterSave(LastSavedData) fires only after UpdateAsync returned; it also fires when another server took
	-- the session (nothing written), but OnSessionEnd fires just before it then.
	local saved = profile.OnAfterSave:Connect(function(data)
		if holds == nil or holds(data) then
			finish(true)
		end
	end)
	local ended = profile.OnSessionEnd:Connect(function()
		finish(false)
	end)
	task.delay(timeout, finish, false) -- not cancelled: a late call does nothing
	profile:Save()
	if result == nil then
		waiting = coroutine.running()
		coroutine.yield()
	end
	saved:Disconnect()
	ended:Disconnect()
	return result == true
end

-- Queue a client sync after mutating a player's data.
function DataService.markDirty(player: Player)
	if profiles[player] then
		dirty[player] = true
	end
end

-- Queue a light sync: use only when nothing but coins, reach, stats or playtime changed (the 1 s ticks).
-- Anything else needs markDirty; a markDirty in the same interval wins.
function DataService.markLight(player: Player)
	if profiles[player] and dirty[player] == nil then
		dirty[player] = false
	end
end

function DataService.start()
	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	Players.PlayerRemoving:Connect(release)

	-- One loop for all players instead of one sync per mutation.
	task.spawn(function()
		while true do
			task.wait(SYNC_INTERVAL)
			for player, full in dirty do
				local data = DataService.get(player)
				if data then
					local ok, err = pcall(function() -- one bad snapshot must not stop every player's sync
						local make = if full then snapshot else lightSnapshot
						Net.fire(player, "DataSync", make(player, data))
					end)
					if not ok then
						warn(`[DataService] sync {player.UserId}: {err}`)
					end
				end
			end
			table.clear(dirty)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(SAVE_INTERVAL)
			for _, profile in profiles do
				if profile:IsActive() then
					profile:Save()
				end
			end
		end
	end)

	Net.on("SetSetting", 10, function(key, value)
		return type(key) == "string" and SETTINGS[key] ~= nil and SETTINGS[key](value)
	end, function(player: Player, key: string, value: any)
		local data = DataService.get(player)
		if data then
			if key == "region" and value ~= "" and AnimalStats.regionRange(data, value) == nil then
				return -- unknown or not yet unlocked
			end
			if key == "skipHatch" and player:GetAttribute("FastReveal") ~= true then
				value = false -- Fast Reveal game pass (ShopService sets the attribute)
			end
			data.settings[key] = value
			DataService.markDirty(player)
		end
	end)
end

return DataService
