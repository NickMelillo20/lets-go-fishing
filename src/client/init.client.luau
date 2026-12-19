--!strict
-- Client entry: wires remotes to UI.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

require(script.State)
require(script.Hud)
require(script.WorldHints)
require(script.PondFishing)
require(script.PondBoost)
require(script.AquariumLife)
require(script.TitleTags)
require(script.Announcer)
local Toasts = require(script.Toasts)
local CastGame = require(script.CastGame)
local Reveal = require(script.Reveal)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local notify = remotes:WaitForChild("Notify") :: RemoteEvent
local fishResult = remotes:WaitForChild("FishResult") :: RemoteEvent
local hatchResult = remotes:WaitForChild("HatchResult") :: RemoteEvent

notify.OnClientEvent:Connect(function(msg)
	Toasts.show(msg.kind, msg.text, msg.color)
end)
fishResult.OnClientEvent:Connect(CastGame.result)
local fishDive = remotes:WaitForChild("FishDive") :: RemoteEvent
fishDive.OnClientEvent:Connect(CastGame.dive)
hatchResult.OnClientEvent:Connect(Reveal.play)
