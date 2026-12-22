--!strict
-- Client entry: wires remotes to UI.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

require(script.State)
require(script.Hud)
require(script.WorldHints)
require(script.WalkZones)
require(script.PondFishing)
require(script.PondUpgrade)
require(script.PondBoost)
require(script.LeaderboardBoard)
require(script.ChristmasFx)
require(script.Music)
require(script.Hotbar)
require(script.RodFx)
require(script.AquariumLife)
require(script.ShopKeeper)
require(script.TitleTags)
require(script.Announcer)
require(script.SoldPopup)
require(script.AffordPopup)
local Toasts = require(script.Toasts)
local CastGame = require(script.CastGame)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local notify = remotes:WaitForChild("Notify") :: RemoteEvent
local fishResult = remotes:WaitForChild("FishResult") :: RemoteEvent

notify.OnClientEvent:Connect(function(msg)
	Toasts.show(msg.kind, msg.text, msg.color)
end)
fishResult.OnClientEvent:Connect(CastGame.result)
local fishDive = remotes:WaitForChild("FishDive") :: RemoteEvent
fishDive.OnClientEvent:Connect(CastGame.dive)
local fishSwim = remotes:WaitForChild("FishSwim") :: RemoteEvent
fishSwim.OnClientEvent:Connect(CastGame.fish)
require(script.SeaItem)
