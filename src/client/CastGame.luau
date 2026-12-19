--!strict
-- Fishing, client side. On the dock a big CAST button shows (also E / gamepad X):
--   1. the character slides to the end of the dock facing the water and the camera swings to a
--      cinematic view over the lake
--   2. a timing meter bounces; press again near the top (PERFECT = x2 luck and shine chance)
--   3. the rod swings, the bobber flies out with a trail and splashes down
--   4. underwater dive (DiveScene): steer the sinking hook into a swimmer; that animal is your catch
--   5. the rarity reveal climbs to its tier, then you are taken home to place it (HoldFish)
-- The server rolls everything (FishStart / FishCast(elapsed) -> FishDive -> FishPick(i) -> FishResult).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Ui = require(script.Parent.Ui)
local HatchStage = require(script.Parent.HatchStage)
local FishingFx = require(script.Parent.FishingFx)
local DiveScene = require(script.Parent.DiveScene)
local Sfx = require(script.Parent.Sfx)
local HoldFish = require(script.Parent.HoldFish)
local RegionPicker = require(script.Parent.RegionPicker)
local State = require(script.Parent.State)
local ShopPanel = require(script.Parent.ShopPanel)

local METER_H = 380
local NO_REPLY = 3 -- s after the cast to wait for the server before giving up
local STOP_GRACE = 0.2 -- s: ignore the press that started the meter
local CAST_DISTANCE = 30 -- studs from the dock end to where the bobber lands
local meterCfg = Economy.fishing.meter

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local startRemote = remotes:WaitForChild("FishStart") :: RemoteEvent
local castRemote = remotes:WaitForChild("FishCast") :: RemoteEvent
local pickRemote = remotes:WaitForChild("FishPick") :: RemoteEvent
local superRemote = remotes:WaitForChild("UseSuperCast") :: RemoteEvent

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local screen = Ui.screen("CastGame", 4) -- under panels (5), so an open panel covers the CAST button
local busy = false
local onDock = false
local pressed: BindableEvent = Instance.new("BindableEvent") -- fires on cast input while busy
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
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0.5, 142, 1, -24),
	Size = UDim2.fromOffset(170, 64),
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

local function showButton(visible: boolean)
	castButton.Visible = visible
	keyHint.Visible = visible
	superButton.Visible = visible
	if visible then
		refreshSuper()
	end
	RegionPicker.setVisible(visible)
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
	if data then -- which region this cast fishes, and its depth range
		local egg, auto = RegionPicker.current(data)
		local text = if auto
			then `🌊 Auto (cast power)\n{RegionPicker.autoRangeText(data)}`
			else `🌊 {egg.name}\n{RegionPicker.rangeText(data, egg.id)}`
		Ui.label(text, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 0, -12),
			Size = UDim2.fromOffset(240, 56),
			TextColor3 = if auto then Ui.colors.text else Color3.fromHex(egg.color),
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

local function cast()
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
	showButton(false)
	pendingDive = nil
	pendingResult = nil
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

	-- 2. timing meter
	local meterFrame, setValue = meter(screen)
	local meterStart = os.clock()
	local meterConn = RunService.RenderStepped:Connect(function()
		setValue(Progress.meterValue(os.clock() - meterStart))
	end)
	task.wait(STOP_GRACE)
	waitPress(meterCfg.timeout - STOP_GRACE)
	local elapsed = os.clock() - meterStart
	meterConn:Disconnect()
	setValue(Progress.meterValue(elapsed))
	castRemote:FireServer(elapsed)
	local grade = Progress.grade(Progress.meterValue(elapsed))
	gradePopup(grade.id)
	task.delay(0.5, function()
		meterFrame:Destroy()
	end)

	-- 3. rod swing + bobber flight + splash (CAST_ANIM on the server: 1.4 s)
	tween(camera, 0.12, { FieldOfView = 62 })
	FishingFx.swing(weld)
	tween(camera, 0.4, { FieldOfView = 70 })
	local bobber, line = FishingFx.makeBobber(tip, Color3.fromHex(grade.color))
	FishingFx.fly(bobber, line, tip.WorldPosition, water, 0.7, 14)
	FishingFx.splash(water, Color3.fromHex(grade.color))
	Sfx.play("splash")
	tween(camera, 0.6, {
		CFrame = CFrame.lookAt(camGoal.Position + Vector3.new(0, 2, 0), water),
	}, Enum.EasingStyle.Sine)
	task.wait(0.25)

	-- 4. wait for the server's dive, steer the lure into a swimmer, then the hatch reveal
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
		bobber:Destroy()
		humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight = walkSpeed, jumpPower, jumpHeight
		humanoid.AutoRotate = true
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
		busy = false
		showButton(onDock)
	end
	if dive == nil then
		cleanup()
		return
	end

	-- bobber dips while the dive plays over the screen
	local bobConn = RunService.RenderStepped:Connect(function()
		bobber.Position = Vector3.new(water.X, water.Y + math.sin(os.clock() * 9) * 0.25 - 0.3, water.Z)
	end)
	DiveScene.play(screen, dive, function(index: number)
		pickRemote:FireServer(index)
	end)
	bobConn:Disconnect()
	local res = waitFor(function()
		return pendingResult
	end)
	if res == nil or res.result == nil then
		cleanup() -- nothing hooked: it got away, cast again
		return
	end
	rod:Destroy()
	HatchStage.play(res.result, res.egg, res.luck, true, function()
		cleanup()
		HoldFish.start(res.result) -- teleport home carrying the catch; the player places it
	end)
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
			showButton(now and not busy)
		end
		task.wait(0.15)
	end
end)

local CastGame = {}

function CastGame.dive(dive: any)
	pendingDive = dive
end

function CastGame.result(res: any)
	pendingResult = res
end

return CastGame
