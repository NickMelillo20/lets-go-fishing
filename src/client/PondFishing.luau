--!strict
-- AFK fishing at the training pond: walking into the circle (Economy.training.radius, the same test as the
-- server's WorldService.inTrainingPond) slides the character to the nearest shore spot facing the water,
-- freezes it and loops a cast into the pond. A red LEAVE button ends it and steps the player outside;
-- a fresh move input also ends it and they walk out themselves. It starts again only after the player
-- walks out and back in. Purely visual: the server adds Reach
-- every second while the player is in the pond area (FishingService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local FishingFx = require(script.Parent.FishingFx)
local HoldFish = require(script.Parent.HoldFish)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local rng = Random.new()
local RADIUS = Economy.training.radius
local SHORE = RADIUS - 1.4 -- beach between the rock rim (~7.9) and the edge: well inside the server's radius
local OUTSIDE = RADIUS + 2.5 -- where LEAVE puts you

local function inPond(pos: Vector3, center: Vector3): boolean
	local d = pos - center
	return Vector3.new(d.X, 0, d.Z).Magnitude <= RADIUS and d.Y < 12
end

-- Flat direction from the pond center to pos (any direction if pos is the center).
local function outward(pos: Vector3, center: Vector3): Vector3
	local d = Vector3.new(pos.X - center.X, 0, pos.Z - center.Z)
	return if d.Magnitude > 0.01 then d.Unit else Vector3.new(1, 0, 0)
end

-- Raw move input (WASD, arrows, thumbstick, touch joystick) from the default PlayerModule controls, so it
-- reads even with WalkSpeed 0. Falls back to Humanoid.MoveDirection if the PlayerModule is not there.
local controls: any = nil
task.spawn(function() -- off the init path: never stall the other client modules
	pcall(function()
		controls = (require :: any)(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10)):GetControls()
	end)
end)
local function moveInput(humanoid: Humanoid): Vector3
	if controls then
		local ok, v = pcall(controls.GetMoveVector, controls)
		if ok and typeof(v) == "Vector3" then
			return v
		end
	end
	return humanoid.MoveDirection
end

-- LEAVE: bottom center, above the hotbar (12 px gap + 78 px row). Not Ui.fit: a fixed 60 px keeps it a
-- comfortable touch target on phones. Under panels (DisplayOrder 5), over the hotbar (2).
local screen = Ui.screen("PondLeave", 3)
local leaveButton: TextButton

-- The running session, or nil. stop() is idempotent and always restores movement first.
local current: { stop: (stepOut: boolean) -> () }? = nil
local armed = false -- true once the player has been seen outside the circle (with this character)

local function start(character: Model, hrp: BasePart, humanoid: Humanoid, center: Vector3, waterTop: number)
	local hand = FishingFx.handOf(character)
	if hand == nil then
		return
	end
	local running = true
	local walkSpeed, jumpPower, jumpHeight, autoRotate =
		humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight, humanoid.AutoRotate
	humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight = 0, 0, 0
	humanoid.AutoRotate = false
	hrp.AssemblyLinearVelocity = Vector3.zero

	local rod, weld, tip = FishingFx.makeRod(hand)
	local bobber: BasePart? = nil
	local conns: { RBXScriptConnection } = {}

	local session: { stop: (boolean) -> (), slide: Tween? } = {} :: any
	function session.stop(stepOut: boolean)
		if not running then
			return
		end
		running = false
		current = nil
		armed = false
		for _, c in conns do
			c:Disconnect()
		end
		if session.slide then -- a teleport mid-slide must not be dragged back to the shore
			session.slide:Cancel()
		end
		-- restore exactly what was there, even if the character is dying (a new one gets its own defaults)
		humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight = walkSpeed, jumpPower, jumpHeight
		humanoid.AutoRotate = autoRotate
		if bobber then
			bobber:Destroy()
		end
		rod:Destroy()
		leaveButton.Visible = false
		Players.LocalPlayer:SetAttribute("PondFishing", nil) -- local only: Hud shows the x2 Reach card while set
		if stepOut and character.Parent and humanoid.Health > 0 then
			local dir = outward(hrp.Position, center)
			local at = Vector3.new(center.X, hrp.Position.Y, center.Z) + dir * OUTSIDE
			character:PivotTo(CFrame.lookAt(at, at + dir))
		end
	end
	current = session

	-- end on death, respawn, or any teleport / push out of the circle (dock cast, going home)
	table.insert(
		conns,
		humanoid.Died:Connect(function()
			session.stop(false)
		end)
	)
	table.insert(
		conns,
		character.AncestryChanged:Connect(function()
			if character.Parent == nil then
				session.stop(false)
			end
		end)
	)
	-- walking away ends it too: after the slide, the move input must drop to zero once (a key held while
	-- walking in does not count), then any move input frees the player to walk out on their own
	local slideEnd = os.clock() + 0.35
	local released = false
	table.insert(
		conns,
		RunService.Heartbeat:Connect(function()
			if not inPond(hrp.Position, center) then
				session.stop(false)
			elseif os.clock() >= slideEnd then
				if moveInput(humanoid).Magnitude < 0.1 then
					released = true
				elseif released then
					session.stop(false)
				end
			end
		end)
	)
	leaveButton.Visible = true
	Players.LocalPlayer:SetAttribute("PondFishing", true)

	-- slide to the nearest shore spot, facing the water
	local dir = outward(hrp.Position, center)
	local spot = Vector3.new(center.X, hrp.Position.Y, center.Z) + dir * SHORE
	local slide = TweenService:Create(
		hrp,
		TweenInfo.new(0.35, Enum.EasingStyle.Quad),
		{ CFrame = CFrame.lookAt(spot, Vector3.new(center.X, spot.Y, center.Z)) }
	)
	slide:Play()
	session.slide = slide
	FishingFx.setRodAngle(weld, 60)

	-- the cast loop; a script error here must never leave the player frozen
	task.spawn(function()
		local ok, err = pcall(function()
			task.wait(0.35)
			while running do
				FishingFx.swing(weld, true) -- gentle flick
				if not running then
					break
				end
				local offset = Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3))
				local target = Vector3.new(center.X, waterTop + 0.2, center.Z) + offset
				local b, line = FishingFx.makeBobber(tip, Color3.fromHex("#FFB36B"))
				bobber = b
				FishingFx.fly(b, line, tip.WorldPosition, target, 0.55, 6)
				if not running then
					break
				end
				FishingFx.splash(target, Color3.fromHex("#BFEFFF"))
				FishingFx.setRodAngle(weld, 35)
				local t0 = os.clock()
				while running and os.clock() - t0 < 1.8 do
					b.Position = target + Vector3.new(0, math.sin(os.clock() * 8) * 0.15, 0)
					task.wait()
				end
				if running then
					-- reel in: a tug, then the bobber flies back to the rod tip
					FishingFx.setRodAngle(weld, 75)
					FishingFx.fly(b, line, b.Position, tip.WorldPosition, 0.3, 2)
				end
				b:Destroy()
				bobber = nil
				task.wait(0.2)
			end
		end)
		if not ok and running then
			warn("[PondFishing] " .. tostring(err))
			session.stop(false)
		end
	end)
end

leaveButton = Ui.button("LEAVE", Ui.colors.bad, function()
	if current then
		current.stop(true)
	end
end, {
	Name = "Leave",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -104),
	Size = UDim2.fromOffset(200, 60),
	Visible = false,
	Parent = screen,
})

player.CharacterAdded:Connect(function()
	if current then
		current.stop(false)
	end
	armed = false -- spawning inside the circle does not start fishing; walk out and in
end)

task.spawn(function()
	local pond = Workspace:WaitForChild("Map"):WaitForChild("TrainingPond")
	local anchor = pond:WaitForChild("SignAnchor") :: BasePart
	local water = pond:WaitForChild("Water") :: BasePart
	local center = anchor.Position -- WorldService TRAIN_CENTER
	local waterTop = water.Position.Y + water.Size.X / 2 -- cylinder height is its X size
	while true do
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if character and hrp and humanoid and humanoid.Health > 0 and current == nil then
			if not inPond(hrp.Position, center) then
				armed = true
			elseif
				armed
				and character:FindFirstChild("Fishing") == nil -- not mid dock cast (FishingFx.makeRod)
				and HoldFish.uid() == nil -- carrying a catch home: let them walk past
			then
				start(character, hrp, humanoid, center, waterTop)
			end
		end
		task.wait(0.1)
	end
end)

return {}
