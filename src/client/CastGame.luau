--!strict
-- Fishing, client side. On the dock a big CAST button shows (also E / gamepad X):
--   1. the character slides to the end of the dock and a timing meter bounces: press again near the top for more luck
--   2. the rod swings and the bobber splashes down, then the hook sinks (DiveScene): tap a fish, or drag / W to look
--      at older regions
--   3. the hatch reveal (HatchStage), then you are taken home to place it (HoldFish)
-- A Cover hides every change of scene. The server rolls everything (FishStart -> FishCast -> FishDive, FishSwim... ->
-- FishPick(id) -> FishResult).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Ui = require(script.Parent.Ui)
local HatchStage = require(script.Parent.HatchStage)
local FishingFx = require(script.Parent.FishingFx)
local DiveScene = require(script.Parent.DiveScene)
local Sfx = require(script.Parent.Sfx)
local HoldFish = require(script.Parent.HoldFish)
local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local State = require(script.Parent.State)
local ShopPanel = require(script.Parent.ShopPanel)

local NO_REPLY = 3 -- s to wait for the server before giving up
local CAST_DISTANCE = 30 -- studs from the dock end to where the bobber lands

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local startRemote = remotes:WaitForChild("FishStart") :: RemoteEvent
local castRemote = remotes:WaitForChild("FishCast") :: RemoteEvent
local zoneRemote = remotes:WaitForChild("FishZone") :: RemoteEvent
local pickRemote = remotes:WaitForChild("FishPick") :: RemoteEvent
local superRemote = remotes:WaitForChild("UseSuperCast") :: RemoteEvent
local prismaticRemote = remotes:WaitForChild("UsePrismaticEgg") :: RemoteEvent

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local screen = Ui.screen("CastGame", 4) -- under panels (5), so an open panel covers the CAST button
local busy = false
local meterCfg = Economy.fishing.meter
local METER_H = 380
local STOP_GRACE = 0.2 -- s: ignore the press that started the meter
local onDock = false
local pressed: BindableEvent = Instance.new("BindableEvent") -- fires on cast input
local pendingDive: any = nil
local pendingResult: any = nil

local castButton = Ui.button("🎣 CAST", Ui.colors.good, function()
	pressed:Fire()
end, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -24),
	Size = UDim2.fromOffset(260, 86),
	Visible = false,
	Parent = screen,
})
local keyHint = Ui.label(if UserInputService.TouchEnabled then "" else "[E]", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -112),
	Size = UDim2.fromOffset(80, 26),
	Visible = false,
	Parent = screen,
})

-- Super Lucky Cast: arm the next cast (tokens from dailies, streak, Robux). No tokens: opens the Shop;
-- the player buys from there (the game never prompts a purchase itself).
local superButton = Ui.button("🌟 SUPER CAST", Color3.fromHex("#FFB020"), function()
	local count = State.data and State.data.superCasts or 0
	if count <= 0 then
		ShopPanel.open()
	else
		superRemote:FireServer(not player:GetAttribute("SuperArmed"))
	end
end, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -142), -- above CAST and its [E] hint: the jump button and thumbstick own the corners
	Size = UDim2.fromOffset(170, 56),
	Visible = false,
	Parent = screen,
})
local superStroke = Ui.stroke(Color3.fromHex("#FFF3B0"), 0)
superStroke.Parent = superButton
local function refreshSuper()
	local count = State.data and State.data.superCasts or 0
	local armed = player:GetAttribute("SuperArmed") == true
	superButton.Text = if count <= 0
		then "🌟 Get Super Casts"
		elseif armed then "ARMED x5 luck"
		else `🌟 SUPER x{count}`
	superStroke.Thickness = if armed then 5 else 0
end
player:GetAttributeChangedSignal("SuperArmed"):Connect(refreshSuper)
task.spawn(function()
	while true do
		if superButton.Visible then
			refreshSuper()
		end
		task.wait(0.5)
	end
end)

-- Prismatic Egg: arm the next cast's guaranteed Prismatic (+x2 income). Shown only while you own one or it is armed.
local prismaticButton = Ui.button("🌈 PRISMATIC EGG", Color3.fromHex("#FFB020"), function()
	if (State.data and State.data.prismaticEggs or 0) > 0 or player:GetAttribute("PrismaticArmed") == true then
		prismaticRemote:FireServer(not player:GetAttribute("PrismaticArmed"))
	end
end, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -208), -- stacked above the super button, still clear of the corners
	Size = UDim2.fromOffset(230, 56),
	Visible = false,
	Parent = screen,
})
local prismaticStroke = Ui.stroke(Color3.fromHex("#FFFFFF"), 3)
prismaticStroke.Parent = prismaticButton
local prismaticGradient = Ui.make("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#FFD24A")),
		ColorSequenceKeypoint.new(0.25, Color3.fromHex("#FF6AD5")),
		ColorSequenceKeypoint.new(0.5, Color3.fromHex("#5BD8FF")),
		ColorSequenceKeypoint.new(0.75, Color3.fromHex("#7CFF9B")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#FFD24A")),
	}),
	Parent = prismaticStroke,
})
if not Ui.calm() then
	TweenService:Create(
		prismaticGradient,
		TweenInfo.new(3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
		{ Rotation = 360 }
	):Play()
end
local function refreshPrismatic()
	local count = State.data and State.data.prismaticEggs or 0
	local armed = player:GetAttribute("PrismaticArmed") == true
	prismaticButton.Text = if armed then "ARMED: Prismatic!" else `🌈 PRISMATIC EGG x{count}`
	prismaticStroke.Thickness = if armed then 6 else 3
	prismaticButton.Visible = castButton.Visible and (count > 0 or armed)
end
player:GetAttributeChangedSignal("PrismaticArmed"):Connect(refreshPrismatic)
task.spawn(function()
	while true do
		if castButton.Visible then
			refreshPrismatic()
		end
		task.wait(0.5)
	end
end)

local function showButton(visible: boolean)
	castButton.Visible = visible
	keyHint.Visible = visible
	superButton.Visible = visible
	if visible then
		refreshSuper()
	end
	refreshPrismatic()
end

-- ---------------------------------------------------------------- helpers

local tween = FishingFx.tween

-- Dock end over the water: (stand CFrame facing the lake, water landing point).
local function castSpot(dock: BasePart, hrp: BasePart): (CFrame, Vector3)
	-- the dock end farther from spawn (origin) is the one over the lake
	local along = dock.CFrame.LookVector
	local half = dock.Size.Z / 2
	local endA, endB = dock.Position + along * half, dock.Position - along * half
	local outward = if endA.Magnitude > endB.Magnitude then along else -along
	local tip = if endA.Magnitude > endB.Magnitude then endA else endB
	local side = dock.CFrame.RightVector
	local offset = math.clamp((hrp.Position - dock.Position):Dot(side), -4, 4)
	local standY = dock.Position.Y + dock.Size.Y / 2 + hrp.Size.Y / 2 + 2
	local stand = Vector3.new(tip.X, standY, tip.Z) - outward * 2.5 + side * offset
	local landing = stand + outward * CAST_DISTANCE
	-- find the water surface under the landing point
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	params.IgnoreWater = false
	local hit = Workspace:Raycast(landing + Vector3.new(0, 40, 0), Vector3.new(0, -120, 0), params)
	local water = if hit then hit.Position else Vector3.new(landing.X, dock.Position.Y - 1, landing.Z)
	return CFrame.lookAt(stand, stand + outward), water
end

-- Timing meter: colored grade bands, a bouncing needle. Returns (frame, setValue).
local function meter(parent: Instance): (Frame, (number) -> ())
	local bar = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		-- offset scales with the meter so its labels stay on a 640x360 phone
		Position = UDim2.new(0.5, math.round(220 * Ui.scaleFactor()), 0.5, 0),
		Size = UDim2.fromOffset(70, METER_H),
		BackgroundColor3 = Ui.colors.panel,
		Parent = parent,
	}, { Ui.corner(16), Ui.stroke(Ui.colors.ink, 4) })
	-- not Ui.fit: the meter lives one cast, so a viewport listener per cast would leak
	Ui.make("UIScale", { Scale = Ui.scaleFactor(), Parent = bar })
	local data = State.data
	if data then -- the region this cast opens
		local egg = AnimalStats.fishingRegion(data)
		Ui.label(`🌊 {egg.name}`, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 0, -12),
			Size = UDim2.fromOffset(240, 34),
			TextColor3 = Color3.fromHex(egg.color),
			Parent = bar,
		})
	end
	local grades = meterCfg.grades
	for i, g in grades do
		local top = if i == 1 then 1 else grades[i - 1].at
		local color = Color3.fromHex(g.color)
		Ui.make("Frame", {
			Position = UDim2.fromScale(0, 1 - top),
			Size = UDim2.fromScale(1, top - g.at),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Parent = bar,
		}, { Ui.shine() })
		Ui.label(`{g.id} x{g.mult}`, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(1, 12, 1 - (top + g.at) / 2, 0),
			Size = UDim2.fromOffset(150, 26),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = color,
			Parent = bar,
		})
	end
	local needle = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(1, 26, 0, 10),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
		Parent = bar,
	}, { Ui.corner(5), Ui.stroke(Ui.colors.ink, 3) })
	Ui.label(if UserInputService.TouchEnabled then "TAP at the top!" else "Press E / CLICK at the top!", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 14),
		Size = UDim2.fromOffset(300, 30),
		Parent = bar,
	})
	return bar,
		function(v: number)
			needle.Position = UDim2.fromScale(0.5, 1 - v)
			needle.BackgroundColor3 = Progress.grade(v).id == "PERFECT" and Ui.colors.accent or Color3.new(1, 1, 1)
		end
end

local function gradePopup(gradeId: string)
	local g = meterCfg.grades[1]
	for _, x in meterCfg.grades do
		if x.id == gradeId then
			g = x
		end
	end
	local label = Ui.label(`{g.id}!` .. (if g.mult > 1 then `\nx{g.mult} LUCK` else ""), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromOffset(520, 130),
		TextColor3 = Color3.fromHex(g.color),
		Parent = screen,
	})
	local scale = Ui.make("UIScale", { Scale = 2.2, Parent = label })
	tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(1.1, function()
		tween(label, 0.3, { TextTransparency = 1 })
		task.wait(0.3)
		label:Destroy()
	end)
	if g.id == "PERFECT" then
		local flash = Ui.make("Frame", {
			BackgroundColor3 = Color3.fromHex("#FFF3B0"),
			BackgroundTransparency = 0.3,
			Size = UDim2.fromScale(1, 1),
			Parent = screen,
		})
		tween(flash, 0.4, { BackgroundTransparency = 1 })
		task.delay(0.4, function()
			flash:Destroy()
		end)
	end
end

-- ---------------------------------------------------------------- the cast

local function waitPress(timeout: number): boolean
	local got = false
	local conn = pressed.Event:Connect(function()
		got = true
	end)
	local t0 = os.clock()
	while not got and os.clock() - t0 < timeout do
		task.wait()
	end
	conn:Disconnect()
	return got
end

local function castInner()
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local hand = character and FishingFx.handOf(character)
	local map = Workspace:FindFirstChild("Map")
	local dock = map and map:FindFirstChild("Dock") :: BasePart?
	if hrp == nil or humanoid == nil or hand == nil or dock == nil or character == nil then
		return
	end
	busy = true
	player:SetAttribute("Casting", true) -- the Hud hides the goal text
	showButton(false)
	pendingDive = nil
	pendingResult = nil
	DiveScene.reset()
	startRemote:FireServer()

	-- 1. slide to the dock end, swing the camera out over the water
	local stand, water = castSpot(dock, hrp)
	-- freeze the player (not Anchored: an anchored root stops replicating its position)
	local walkSpeed, jumpPower, jumpHeight = humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight
	humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight = 0, 0, 0
	humanoid.AutoRotate = false
	hrp.AssemblyLinearVelocity = Vector3.zero
	tween(hrp, 0.35, { CFrame = stand })
	local rod, weld, tip = FishingFx.makeRod(hand)
	FishingFx.setRodAngle(weld, 60)
	camera.CameraType = Enum.CameraType.Scriptable
	local look = stand.LookVector
	local camGoal = CFrame.lookAt(
		stand.Position - look * 10 + stand.RightVector * 5 + Vector3.new(0, 5, 0),
		stand.Position + look * 22 + Vector3.new(0, -2, 0)
	)
	tween(camera, 0.55, { CFrame = camGoal }, Enum.EasingStyle.Sine)

	-- 2. timing meter: stop it near the top for more luck
	local meterFrame, setValue = meter(screen)
	local started = os.clock()
	local meterConn = RunService.RenderStepped:Connect(function()
		setValue(Progress.meterValue(os.clock() - started))
	end)
	task.wait(STOP_GRACE)
	waitPress(meterCfg.timeout - STOP_GRACE)
	local elapsed = os.clock() - started
	meterConn:Disconnect()
	setValue(Progress.meterValue(elapsed))
	castRemote:FireServer(elapsed)
	local grade = Progress.grade(Progress.meterValue(elapsed))
	gradePopup(grade.id)
	task.delay(0.5, function()
		meterFrame:Destroy()
	end)

	-- 3. the cast, one motion (<= 1.3 s, CAST_ANIM on the server is 1.4 s):
	--    wind-up 0.25 s (rod back over the shoulder, lean back, camera eases out)
	--    -> whip 0.08 s -> bobber flies 0.7 s on an arc (line + tinted trail) -> splash + bob 0.25 s.
	--    A tap, or the character dying, skips to the dive. Reduced motion: a quick 0.35 s lob, no lean/camera.
	local calm = Ui.calm()
	local gradeColor = Color3.fromHex(grade.color)
	local skip = false
	local skipConn = pressed.Event:Connect(function()
		skip = true
	end)
	local diedConn = humanoid.Died:Connect(function()
		skip = true
	end)
	local function nap(seconds: number) -- a wait a tap cuts short
		local t0 = os.clock()
		while not skip and os.clock() - t0 < seconds do
			task.wait()
		end
	end
	local bobber: BasePart? = nil
	if not skip then
		if not calm then
			FishingFx.setRodAngle(weld, 130, 0.25)
			tween(hrp, 0.25, { CFrame = stand * CFrame.Angles(math.rad(-10), 0, 0) }, Enum.EasingStyle.Sine)
			tween(camera, 0.25, { FieldOfView = 76, CFrame = camera.CFrame * CFrame.new(0, 0.4, 2.5) })
			Sfx.play("tick", 0.7)
			nap(0.25)
		end
		-- whip forward and launch
		if not calm then
			FishingFx.setRodAngle(weld, 20, 0.12)
			tween(hrp, 0.12, { CFrame = stand * CFrame.Angles(math.rad(8), 0, 0) }, Enum.EasingStyle.Back)
			tween(camera, 0.12, { FieldOfView = 62, CFrame = camGoal }, Enum.EasingStyle.Quad)
			Sfx.play("whoosh", 1 + math.random() * 0.1)
			nap(0.08)
		end
		local line
		bobber, line = FishingFx.makeBobber(tip, gradeColor)
		local thrown = bobber :: BasePart
		local flight = if calm then 0.35 else 0.7
		local landed = false
		task.spawn(function()
			FishingFx.fly(thrown, line, tip.WorldPosition, water, flight, if calm then 6 else 14)
			landed = true
		end)
		if not calm then
			tween(hrp, 0.3, { CFrame = stand })
			tween(camera, 0.5, { FieldOfView = 70 })
			FishingFx.setRodAngle(weld, 40, 0.4)
		end
		local t0 = os.clock()
		while not landed and not skip and os.clock() - t0 < flight + 0.3 do
			task.wait()
		end
		if landed and not skip then
			FishingFx.splash(water, gradeColor)
			Sfx.play("splash")
			if not calm then
				-- the bobber settles with a little bob
				tween(thrown, 0.12, { Position = water + Vector3.new(0, -0.5, 0) }, Enum.EasingStyle.Quad)
				nap(0.12)
				tween(thrown, 0.13, { Position = water + Vector3.new(0, 0.1, 0) }, Enum.EasingStyle.Back)
				nap(0.13)
			end
		end
	end
	skipConn:Disconnect()
	diedConn:Disconnect()
	tween(hrp, 0.1, { CFrame = stand })
	tween(camera, 0.2, { FieldOfView = 70 })
	local function waitFor(get: () -> any): any
		local waited = os.clock()
		while get() == nil and os.clock() - waited < NO_REPLY do
			task.wait()
		end
		return get()
	end
	local dive = waitFor(function()
		return pendingDive
	end)
	local function cleanup()
		rod:Destroy()
		if bobber then
			bobber:Destroy()
		end
		humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight = walkSpeed, jumpPower, jumpHeight
		humanoid.AutoRotate = true
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
		busy = false
		player:SetAttribute("Casting", nil)
		showButton(onDock)
	end
	if dive == nil then
		pickRemote:FireServer(0)
		cleanup()
		return
	end

	-- 4. the underwater view; the screen is covered when it returns a catch
	local res = DiveScene.play(dive, function(eggId: string)
		zoneRemote:FireServer(eggId)
	end, function(id: number): any
		pendingResult = nil
		pickRemote:FireServer(id)
		return waitFor(function()
			return pendingResult
		end)
	end, function(): boolean
		return pendingResult ~= nil and pendingResult.closed == true
	end)
	if res == nil or res.result == nil then
		pickRemote:FireServer(0)
		cleanup()
		return
	end
	-- 5. hatch it, then home
	HatchStage.play(res.result, res.egg, function()
		cleanup()
		HoldFish.start(res.result) -- teleport home carrying the catch; the player places it
	end)
end

-- A script error mid-cast must never strand the player frozen: restore everything and tell the server to drop the dive.
local function cast()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local walkSpeed, jumpPower, jumpHeight = nil, nil, nil
	if humanoid then
		walkSpeed, jumpPower, jumpHeight = humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight
	end
	local ok, err = pcall(castInner)
	if not ok then
		warn("[CastGame] cast failed: " .. tostring(err))
		if humanoid and humanoid.Parent and walkSpeed then
			humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight = walkSpeed, jumpPower, jumpHeight
			humanoid.AutoRotate = true
		end
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
		busy = false
		player:SetAttribute("Casting", nil)
		pickRemote:FireServer(0)
		showButton(onDock)
	end
end

-- ---------------------------------------------------------------- input + dock detection

pressed.Event:Connect(function()
	if not busy and onDock then
		task.spawn(cast)
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
		if not processed then
			pressed:Fire()
		end
	elseif busy and not processed then
		-- while the meter runs, any click / tap / space stops it
		local t = input.UserInputType
		if
			t == Enum.UserInputType.MouseButton1
			or t == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.Space
			or input.KeyCode == Enum.KeyCode.ButtonA
		then
			pressed:Fire()
		end
	end
end)

task.spawn(function()
	local dock = Workspace:WaitForChild("Map"):WaitForChild("Dock") :: BasePart
	while true do
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local now = false
		if hrp then
			local p = dock.CFrame:PointToObjectSpace(hrp.Position)
			local half = dock.Size / 2
			now = math.abs(p.X) <= half.X + 1 and math.abs(p.Z) <= half.Z + 1 and p.Y > -2 and p.Y < 12
		end
		if now ~= onDock then
			onDock = now
			player:SetAttribute("OnDock", now) -- the hotbar makes room for CAST
			showButton(now and not busy)
		end
		task.wait(0.15)
	end
end)

local CastGame = {}

CastGame.fish = DiveScene.fish

function CastGame.dive(dive: any)
	pendingDive = dive
end

function CastGame.result(res: any)
	pendingResult = res
end

return CastGame
