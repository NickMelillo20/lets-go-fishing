--!strict
-- The free item: a gift on the floor of the fishing lake, back left corner seen from the dock, one per player.
-- Swim down and walk over it to claim it; it is gone until it comes back (Economy.pickup). The server
-- checks the time and your position and rolls the reward: boosts, Reach and coins show as a toast, an egg hatches
-- and takes you home with the animal.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local HatchStage = require(script.Parent.HatchStage)
local HoldFish = require(script.Parent.HoldFish)
local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local RETRY = 2 -- s before asking again when no answer came
local POS = Economy.pickup.position
local FLOOR = Vector3.new(POS.x, POS.y, POS.z)
local GOLD = Color3.fromHex("#FFD23F")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local claimRemote = remotes:WaitForChild("ClaimPickup") :: RemoteEvent
local eggRemote = remotes:WaitForChild("PickupEgg") :: RemoteEvent

local function block(parent: Instance, size: Vector3, position: Vector3, color: string): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.Position = size, position
	p.Color = Color3.fromHex(color)
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

local spot = Instance.new("Model")
spot.Name = "SeaItem"
local stand = block(spot, Vector3.new(6, 0.6, 6), FLOOR + Vector3.new(0, 0.3, 0), "#FFD23F")
stand.Material = Enum.Material.Neon -- glows on the dark lake floor
block(spot, Vector3.new(5, 0.7, 5), FLOOR + Vector3.new(0, 0.35, 0), "#7A4FD0")
Ui.make("PointLight", { Color = GOLD, Brightness = 0.6, Range = 16, Parent = stand })
local bubbles = Ui.make("ParticleEmitter", {
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(GOLD),
	LightEmission = 1,
	Rate = 12,
	Speed = NumberRange.new(5, 8),
	Lifetime = NumberRange.new(2, 3),
	Size = NumberSequence.new(0.7, 0),
	Parent = stand,
})

local gift = Instance.new("Model")
gift.PrimaryPart = block(gift, Vector3.new(2.7, 2.2, 2.7), Vector3.zero, "#B05CFF")
block(gift, Vector3.new(3.1, 0.7, 3.1), Vector3.new(0, 1.25, 0), "#C98BFF")
block(gift, Vector3.new(0.6, 2.9, 3.2), Vector3.new(0, 0.2, 0), "#FFD23F")
block(gift, Vector3.new(3.2, 2.9, 0.6), Vector3.new(0, 0.2, 0), "#FFD23F")
block(gift, Vector3.new(1.4, 0.5, 0.5), Vector3.new(0.6, 1.85, 0), "#FFD23F")
block(gift, Vector3.new(1.4, 0.5, 0.5), Vector3.new(-0.6, 1.85, 0), "#FFD23F")

spot.Parent = Workspace

local asked = -RETRY
RunService.Heartbeat:Connect(function()
	local data = State.data
	if data == nil then
		return
	end
	local now = os.clock()
	local left = math.ceil(data.pickupAt - Workspace:GetServerTimeNow())
	local ready = left <= 0 and now - asked > RETRY
	gift.Parent = if ready then spot else nil
	bubbles.Enabled = ready
	if not ready then
		return
	end
	local bob = if Ui.calm() then 0 else math.sin(now * 2) * 0.4
	local turn = if Ui.calm() then 0 else now
	gift:PivotTo(CFrame.new(FLOOR + Vector3.new(0, 2.8 + bob, 0)) * CFrame.Angles(0, turn, 0))

	local character = Players.LocalPlayer.Character
	if character and (character:GetPivot().Position - FLOOR).Magnitude < Economy.pickup.radius then
		asked = now
		Sfx.play("luck_pop")
		claimRemote:FireServer()
	end
end)

eggRemote.OnClientEvent:Connect(function(msg)
	HatchStage.play(msg.result, msg.egg, function()
		HoldFish.start(msg.result)
	end)
end)

return nil
