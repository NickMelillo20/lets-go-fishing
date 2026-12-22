--!strict
-- Christmas event on this client only (the map itself: server ChristmasWorld): falling snow around the camera, and the
-- string lights (tag "XmasBulb") take turns glowing. Reduced motion: little snow, no twinkling.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Christmas = require(ReplicatedStorage.Shared.Config.Christmas)
local ChristmasRules = require(ReplicatedStorage.Shared.Util.Christmas)
local Ui = require(script.Parent.Ui)

if not ChristmasRules.active(Christmas, Workspace:GetServerTimeNow()) then
	return nil
end

local cloud = Instance.new("Part")
cloud.Name = "Snowfall"
cloud.Size = Vector3.new(90, 1, 90)
cloud.Anchored = true
cloud.Transparency = 1
cloud.CanCollide = false
cloud.CanQuery = false
cloud.CanTouch = false
local snow = Instance.new("ParticleEmitter")
snow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
snow.EmissionDirection = Enum.NormalId.Bottom
snow.Speed = NumberRange.new(7, 11)
snow.Lifetime = NumberRange.new(4, 5)
snow.SpreadAngle = Vector2.new(12, 12)
snow.Size = NumberSequence.new(0.35)
snow.Color = ColorSequence.new(Color3.new(1, 1, 1))
snow.LightInfluence = 0
snow.Parent = cloud
cloud.Parent = Workspace

local GROUPS = 3
local groups: { { [BasePart]: Color3 } } = { {}, {}, {} }
local nextGroup = 0

local function addBulb(b: Instance)
	if b:IsA("BasePart") then
		nextGroup = nextGroup % GROUPS + 1
		groups[nextGroup][b] = b.Color
	end
end
local function removeBulb(b: Instance)
	for _, group in groups do
		group[b :: any] = nil
	end
end
CollectionService:GetInstanceAddedSignal("XmasBulb"):Connect(addBulb)
CollectionService:GetInstanceRemovedSignal("XmasBulb"):Connect(removeBulb) -- streamed out
for _, b in CollectionService:GetTagged("XmasBulb") do
	addBulb(b)
end

RunService.Heartbeat:Connect(function()
	local camera = Workspace.CurrentCamera
	local at = camera.CFrame.Position
	-- ahead of the camera, so most flakes are on screen
	cloud.CFrame = CFrame.new(at + camera.CFrame.LookVector * Vector3.new(25, 0, 25) + Vector3.new(0, 26, 0))
	snow.Rate = if at.Y < 0 then 0 elseif Ui.calm() then 15 elseif Ui.input == "Touch" then 30 else 70 -- none under water
end)

task.spawn(function()
	local dark = 0
	local wasCalm = false
	while true do
		task.wait(0.7)
		local calm = Ui.calm()
		if calm and wasCalm then
			continue
		end
		wasCalm = calm
		local before = dark
		dark = if calm then 0 else dark % GROUPS + 1
		for b, color in groups[before] or {} do
			b.Color = color
		end
		for b, color in groups[dark] or {} do
			b.Color = color:Lerp(Color3.new(0, 0, 0), 0.6)
		end
	end
end)

return nil
