--!strict
-- Creates the RemoteEvents from Shared/Remotes and wraps client->server handlers
-- with a per-player rate limit and an argument validator. Never trust client args.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local folder = Instance.new("Folder")
folder.Name = "Remotes"
local events: { [string]: RemoteEvent } = {}
for name in Remotes do
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = folder
	events[name] = event
end
folder.Parent = ReplicatedStorage

local Net = {}

function Net.fire(player: Player, name: string, ...: any)
	events[name]:FireClient(player, ...)
end

function Net.fireAll(name: string, ...: any)
	events[name]:FireAllClients(...)
end

-- validate gets the raw client args and must return true only for well-formed input.
-- Calls over maxPerSecond in a 1 s window, or failing validation, are dropped and logged.
function Net.on(name: string, maxPerSecond: number, validate: (...any) -> boolean, handler: (Player, ...any) -> ())
	local windows: { [Player]: { start: number, count: number } } = {}
	Players.PlayerRemoving:Connect(function(player)
		windows[player] = nil
	end)
	events[name].OnServerEvent:Connect(function(player, ...)
		local now = os.clock()
		local w = windows[player]
		if w == nil or now - w.start >= 1 then
			w = { start = now, count = 0 }
			windows[player] = w
		end
		w.count += 1
		if w.count > maxPerSecond then
			return
		end
		if not validate(...) then
			warn(`[Net] rejected {name} from {player.UserId}`)
			return
		end
		handler(player, ...)
	end)
end

return Net
