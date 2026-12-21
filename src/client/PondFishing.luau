--!strict
-- AFK fishing at the training pond: while the player stands still on the beach, the character
-- faces the water and keeps casting a bobber into the pond. Purely visual; the server adds
-- Reach every second while the player is in the pond area (FishingService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local FishingFx = require(script.Parent.FishingFx)

local player = Players.LocalPlayer
local rng = Random.new()

local function inPond(hrp: BasePart, center: Vector3): boolean
	local d = hrp.Position - center
	return Vector3.new(d.X, 0, d.Z).Magnitude <= Economy.training.radius and d.Y < 12
end

-- One fishing session: runs until the player moves or leaves. `active` is checked between steps.
local function session(character: Model, hrp: BasePart, humanoid: Humanoid, center: Vector3, waterTop: number)
	local hand = FishingFx.handOf(character)
	if hand == nil then
		return
	end
	local function active(): boolean
		return character.Parent ~= nil
			and humanoid.MoveDirection.Magnitude < 0.1
			and humanoid.Health > 0
			and inPond(hrp, center)
	end
	-- face the water
	local pos = hrp.Position
	hrp.CFrame = CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z))
	local rod, weld, tip = FishingFx.makeRod(hand)
	FishingFx.setRodAngle(weld, 60)
	local bobber: BasePart? = nil
	while active() do
		FishingFx.swing(weld, true) -- gentle flick
		if not active() then
			break
		end
		local offset = Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3))
		local target = Vector3.new(center.X, waterTop + 0.2, center.Z) + offset
		local b, line = FishingFx.makeBobber(tip, Color3.fromHex("#FFB36B"))
		bobber = b
		FishingFx.fly(b, line, tip.WorldPosition, target, 0.55, 6)
		FishingFx.splash(target, Color3.fromHex("#BFEFFF"))
		FishingFx.setRodAngle(weld, 35)
		local t0 = os.clock()
		while active() and os.clock() - t0 < 1.8 do
			b.Position = target + Vector3.new(0, math.sin(os.clock() * 8) * 0.15, 0)
			task.wait()
		end
		if active() then
			-- reel in: a tug, then the bobber flies back to the rod tip
			FishingFx.setRodAngle(weld, 75)
			FishingFx.fly(b, line, b.Position, tip.WorldPosition, 0.3, 2)
		end
		b:Destroy()
		bobber = nil
		task.wait(0.2)
	end
	if bobber then
		bobber:Destroy()
	end
	rod:Destroy()
end

task.spawn(function()
	local pond = Workspace:WaitForChild("Map"):WaitForChild("TrainingPond")
	local anchor = pond:WaitForChild("SignAnchor") :: BasePart
	local water = pond:WaitForChild("Water") :: BasePart
	local center = anchor.Position
	local waterTop = water.Position.Y + water.Size.X / 2 -- cylinder height is its X size
	while true do
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if
			character
			and hrp
			and humanoid
			and inPond(hrp, center)
			and humanoid.MoveDirection.Magnitude < 0.1
			and character:FindFirstChild("Fishing") == nil -- not already fishing (FishingFx.makeRod)
		then
			session(character, hrp, humanoid, center, waterTop)
		end
		task.wait(0.3)
	end
end)

return {}
