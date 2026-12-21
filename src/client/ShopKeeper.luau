--!strict
-- Brings the Rod Shop keeper to life (model: Visual/Fisherman, placed by WorldService, tag "ShopKeeper").
-- Everything is local Motor6D C0 writes on an anchored rig: breathing, looking at you when you are within
-- 20 studs, waving when you walk up, and every few seconds a shuffle along the counter, a rod show-off or a
-- wave. Also chases the colors of the stall's string-light bulbs. Runs only while the camera is within
-- 80 studs: then 6 C0 writes per frame and 12 color writes every 0.5 s.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local NEAR, ACTIVE = 20, 80

local function smooth(a: number, b: number, dt: number, rate: number): number
	return a + (b - a) * (1 - math.exp(-rate * dt))
end

local function run(keeper: Model)
	local root = keeper:WaitForChild("HumanoidRootPart") :: BasePart
	local torso = keeper:WaitForChild("Torso") :: BasePart
	local joints: { [string]: Motor6D } = {}
	for _, name in { "Neck", "Left Shoulder", "Right Shoulder", "Left Hip", "Right Hip" } do
		joints[name] = torso:WaitForChild(name) :: Motor6D
	end
	joints.RootJoint = root:WaitForChild("RootJoint") :: Motor6D
	local base: { [string]: CFrame } = {}
	for name, m in joints do
		base[name] = m.C0
	end
	local home = root.CFrame
	local lights = keeper.Parent and keeper.Parent:FindFirstChild("Lights")

	-- pose: current values; goal: where they head this frame
	local pose = { x = 0, yaw = 0, headYaw = 0, headPitch = 0, rArm = 0, lArmUp = 0, legs = 0 }
	local action, actionT, nextAt, goalX = "idle", 0, 3, 0
	local t, wasNear, waveCooldown, chaseT = 0, false, 0, 0
	local rng = Random.new()

	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if keeper.Parent == nil then
			conn:Disconnect()
			return
		end
		local cam = Workspace.CurrentCamera
		if cam == nil or (cam.CFrame.Position - home.Position).Magnitude > ACTIVE then
			return
		end
		t += dt
		actionT += dt
		waveCooldown -= dt

		-- who to look at: you, when close
		local char = Players.LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local d = hrp and home:PointToObjectSpace(hrp.Position)
		local near = d ~= nil and Vector3.new(d.X, 0, d.Z).Magnitude < NEAR
		if near and not wasNear and waveCooldown <= 0 and action ~= "shuffle" then
			action, actionT, waveCooldown = "wave", 0, 12
		end
		wasNear = near

		-- pick the next thing to do
		if action == "idle" and t >= nextAt then
			local roll = rng:NextNumber()
			action, actionT = if roll < 0.5 then "shuffle" elseif roll < 0.8 then "rod" else "wave", 0
			goalX = if action == "shuffle" then rng:NextNumber(-1.2, 1.2) else pose.x
		end

		local goal = { x = goalX, yaw = 0, headYaw = 0, headPitch = 0, rArm = 0, lArmUp = 0, legs = 0 }
		local walking = false
		if action == "shuffle" then
			walking = math.abs(goalX - pose.x) > 0.08
			goal.yaw = if walking then math.rad(goalX > pose.x and -35 or 35) else 0
			if not walking or actionT > 3 then
				action = "idle"
			end
		elseif action == "rod" then -- swing the rod up straight, give it a shake, put it back
			goal.rArm = if actionT < 1.6 then math.rad(45) + math.sin(actionT * 14) * 0.12 else 0
			if actionT > 2.2 then
				action = "idle"
			end
		elseif action == "wave" then
			goal.lArmUp = if actionT < 1.8 then math.rad(150) + math.sin(actionT * 12) * 0.3 else 0
			if actionT > 2.3 then
				action = "idle"
			end
		end
		if action == "idle" and nextAt < t then
			nextAt = t + rng:NextNumber(2.5, 5)
		end
		if d then -- head (and a little of the body) turns to you
			local local3 = d - Vector3.new(pose.x, 1.7, 0)
			local flat = Vector3.new(local3.X, 0, local3.Z).Magnitude
			if near and local3.Z < 2 then
				goal.headYaw = math.clamp(math.atan2(-local3.X, -local3.Z), -1.1, 1.1)
				goal.headPitch = math.clamp(math.atan2(local3.Y, flat), -0.35, 0.35)
				if not walking then
					goal.yaw = goal.headYaw * 0.3
				end
			end
		end

		pose.x = if walking then pose.x + math.clamp(goalX - pose.x, -2.2 * dt, 2.2 * dt) else pose.x
		pose.yaw = smooth(pose.yaw, goal.yaw, dt, 8)
		pose.headYaw = smooth(pose.headYaw, goal.headYaw - pose.yaw, dt, 6)
		pose.headPitch = smooth(pose.headPitch, goal.headPitch, dt, 6)
		pose.rArm = smooth(pose.rArm, goal.rArm, dt, 9)
		pose.lArmUp = smooth(pose.lArmUp, goal.lArmUp, dt, 9)
		pose.legs = smooth(pose.legs, if walking then math.sin(t * 11) * 0.5 else 0, dt, 12)

		local breathe = math.sin(t * 2.2)
		local bob = if walking then math.abs(math.sin(t * 11)) * 0.12 else breathe * 0.04
		joints.RootJoint.C0 = base.RootJoint * CFrame.new(pose.x, bob, 0) * CFrame.Angles(0, pose.yaw, 0)
		joints.Neck.C0 = base.Neck * CFrame.Angles(pose.headPitch, pose.headYaw, breathe * 0.03)
		joints["Right Shoulder"].C0 = base["Right Shoulder"] * CFrame.Angles(pose.rArm + breathe * 0.04, 0, 0)
		joints["Left Shoulder"].C0 = base["Left Shoulder"] * CFrame.Angles(pose.legs * 0.6, 0, -pose.lArmUp)
		joints["Left Hip"].C0 = base["Left Hip"] * CFrame.Angles(pose.legs, 0, 0)
		joints["Right Hip"].C0 = base["Right Hip"] * CFrame.Angles(-pose.legs, 0, 0)

		chaseT += dt
		if chaseT >= 0.5 and lights then -- string lights: colors step along the cord
			chaseT = 0
			local bulbs = lights:GetChildren()
			local colors = {}
			for i, b in bulbs do
				colors[i] = (b :: BasePart).Color
			end
			for i, b in bulbs do
				(b :: BasePart).Color = colors[i % #bulbs + 1]
			end
		end
	end)
end

CollectionService:GetInstanceAddedSignal("ShopKeeper"):Connect(function(m)
	task.spawn(run, m :: Model)
end)
for _, m in CollectionService:GetTagged("ShopKeeper") do
	task.spawn(run, m :: Model)
end

return nil
