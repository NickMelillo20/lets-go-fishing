--!strict
-- Owns every player save. ProfileStore gives session locking, autosave (300 s),
-- retries and BindToClose. A failed load kicks the player: defaults are never
-- written over a save we could not read.

local Players = game:GetService("Players")

local ProfileStore = require(script.Parent.Parent.Vendor.ProfileStore)
local Template = require(script.Parent.Parent.Data.Template)
local Migrations = require(script.Parent.Parent.Data.Migrations)
local Net = require(script.Parent.Parent.Net)

local STORE_NAME = "PlayerData_v1"
local SYNC_INTERVAL = 0.25 -- seconds; dirty players are synced in one batch

type Callback = (Player, any) -> ()

local store = ProfileStore.New(STORE_NAME, Template)
local profiles: { [Player]: any } = {}
local dirty: { [Player]: boolean } = {}
local loadedCallbacks: { Callback } = {}
local releaseCallbacks: { Callback } = {}

local DataService = {}

local function snapshot(data: any): any
	local copy = table.clone(data)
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
	local migrated, err = Migrations.run(profile.Data)
	if migrated == nil then
		warn(`[DataService] {player.UserId}: {err}`)
		profile:EndSession() -- Data untouched, so this saves nothing new
		player:Kick("This server is out of date for your save. Please rejoin.")
		return
	end
	profile.Data = migrated
	profile:AddUserId(player.UserId) -- GDPR erasure lookup
	profile:Reconcile()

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
	for _, cb in loadedCallbacks do
		task.spawn(cb, player, profile.Data)
	end
	Net.fire(player, "DataSync", snapshot(profile.Data))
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
					Net.fire(player, "DataSync", snapshot(data))
				end
			end
			table.clear(dirty)
		end
	end)
end

return DataService
