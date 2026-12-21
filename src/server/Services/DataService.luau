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

local STORE_NAME = "PlayerData_v1"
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
local dirty: { [Player]: boolean } = {}
local loadedCallbacks: { Callback } = {}
local releaseCallbacks: { Callback } = {}

local DataService = {}

local function snapshot(player: Player, data: any): any
	local copy = table.clone(data)
	-- limited offers: itemId -> seconds left; absent = hide (no product yet, bought, perk already owned, or over)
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
	copy.offers = offers
	copy.receipts = nil -- server-only
	return copy
end

local function load(player: Player)
	local profile = store:StartSessionAsync(`Player_{player.UserId}`, {
		Cancel = function()
			return player.Parent ~= Players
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
	-- species removed from Config/Species since this save was written would crash every income lookup
	local lostAnimals, lostEntries = Migrations.pruneSpecies(profile.Data, AnimalStats.species)
	if lostAnimals + lostEntries > 0 then
		warn(
			`[DataService] {player.UserId}: dropped {lostAnimals} animals, {lostEntries} index entries of unknown species`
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
	profile.Data.lastLogout = os.time()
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

-- Queue a client sync after mutating a player's data.
function DataService.markDirty(player: Player)
	if profiles[player] then
		dirty[player] = true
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
			for player in dirty do
				local data = DataService.get(player)
				if data then
					Net.fire(player, "DataSync", snapshot(player, data))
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
