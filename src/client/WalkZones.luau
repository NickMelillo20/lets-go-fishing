--!strict
-- Walk-in stands: WorldService places invisible boxes tagged `WalkZone` with attribute Opens = "sell" | "rods" |
-- "upgrades" | "shop" | "aquarium" | "feedback" | "christmas" | "pond". Walking into a box opens its panel, walking out closes it (only if it is still the open one). Edge-triggered:
-- a player who closes the panel inside the box gets it again only after leaving and coming back. "pond" belongs to
-- PondFishing. "aquarium" (the Expand circle in each plot) opens only in your own plot and never while you carry a
-- fish, so the PLACE bar at the doorway stays free.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local AquariumPanel = require(script.Parent.AquariumPanel)
local ChristmasPanel = require(script.Parent.ChristmasPanel)
local FeedbackPanel = require(script.Parent.FeedbackPanel)
local FishPanel = require(script.Parent.FishPanel)
local HoldFish = require(script.Parent.HoldFish)
local RodPanel = require(script.Parent.RodPanel)
local ShopPanel = require(script.Parent.ShopPanel)
local Ui = require(script.Parent.Ui)
local UpgradePanel = require(script.Parent.UpgradePanel)

-- Opens value -> panel open function and its ScreenGui name
local PANELS: { [string]: { open: () -> (), screen: string } } = {
	sell = { open = FishPanel.open, screen = "FishPanel" }, -- My Fish: SELL per fish and SELL n EXTRA
	rods = { open = RodPanel.open, screen = "RodPanel" },
	upgrades = { open = UpgradePanel.open, screen = "UpgradePanel" },
	shop = { open = ShopPanel.open, screen = "ShopPanel" },
	aquarium = { open = AquariumPanel.open, screen = "AquariumPanel" },
	feedback = { open = FeedbackPanel.open, screen = "FeedbackPanel" },
	christmas = { open = ChristmasPanel.open, screen = "ChristmasPanel" },
}

-- the plot (child of workspace.Plots) the zone sits in is the local player's
local function mine(zone: Instance): boolean
	local plots = workspace:FindFirstChild("Plots")
	local node: Instance? = zone
	while node and node.Parent ~= plots do
		node = node.Parent
	end
	return plots ~= nil and node ~= nil and node:GetAttribute("OwnerUserId") == Players.LocalPlayer.UserId
end

local inside: { [BasePart]: boolean } = {}

local function contains(zone: BasePart, at: Vector3): boolean
	local p = zone.CFrame:PointToObjectSpace(at)
	local half = zone.Size / 2
	return math.abs(p.X) <= half.X and math.abs(p.Y) <= half.Y and math.abs(p.Z) <= half.Z
end

local function step()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	for _, zone in CollectionService:GetTagged("WalkZone") do
		local panel = PANELS[zone:GetAttribute("Opens") :: any]
		if not (panel and zone:IsA("BasePart") and zone:IsDescendantOf(workspace)) then
			continue
		end
		if panel.screen == "AquariumPanel" and not mine(zone) then -- other players' stands do nothing
			continue
		end
		local now = root ~= nil and contains(zone, root.Position)
		if now == (inside[zone] == true) then
			continue
		end
		inside[zone] = now or nil
		local open = Ui.openScreen()
		if now then
			local carrying = panel.screen == "AquariumPanel" and HoldFish.uid() ~= nil
			if not carrying and not (open and open.Name == panel.screen) then
				panel.open()
			end
		elseif open and open.Name == panel.screen then
			Ui.closePanel()
		end
	end
end

-- streamed-out zones leave the tag set; forget them so a re-stream counts as a fresh entry
CollectionService:GetInstanceRemovedSignal("WalkZone"):Connect(function(zone)
	inside[zone :: BasePart] = nil
end)

task.spawn(function()
	while true do
		task.wait(0.1) -- 10 Hz is plenty for walking speed
		step()
	end
end)

return {}
