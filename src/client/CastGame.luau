--!strict
-- Fishing, client side. On the dock a big CAST button shows (also E / gamepad X):
--   1. the character slides to the end of the dock and a timing meter bounces: press again near the top for more luck
--   2. the rod swings and the bobber splashes down, then the hook sinks (DiveScene): tap a fish, or drag / W to look
--      at older regions
--   3. the hatch reveal (HatchStage), then you are taken home to place it (HoldFish)
-- Prismatic Eggs (Robux): bought = the server fires PrismaticEggs; as soon as nothing else is playing you are put
-- on the dock and they hatch one after another (OPEN NEXT EGG / LATER in between), then home with the best one,
-- the others in the bag. The HATCH EGG button on the dock starts the same row for eggs left for later.
-- Christmas Eggs (Robux, ChristmasEggs / HatchChristmasEgg) run the same row; eggs left over still hatch after the event.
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
local Cover = require(script.Parent.Cover)
local DiveScene = require(script.Parent.DiveScene)
local Sfx = require(script.Parent.Sfx)
local HoldFish = require(script.Parent.HoldFish)
local IndexPanel = require(script.Parent.IndexPanel)
local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local State = require(script.Parent.State)
local ShopPanel = require(script.Parent.ShopPanel)
local Toasts = require(script.Parent.Toasts)

local NO_REPLY = 3 -- s to wait for the server's FishDive before giving up the cast
-- s the tapped fish waits on the hook for the server's answer. After that it reads "got away", and for as long again
-- no other pick is sent, so a late answer is never taken for another fish.
local PICK_REPLY = 10
local EGG_CAP = 30 -- s an egg row waits for one egg answer ("Hatching..."); a later answer still gets its reveal
local COVER = Color3.fromHex("#06203A")
local CAST_DISTANCE = 30 -- studs from the dock end to where the bobber lands

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local startRemote = remotes:WaitForChild("FishStart") :: RemoteEvent
local castRemote = remotes:WaitForChild("FishCast") :: RemoteEvent
local zoneRemote = remotes:WaitForChild("FishZone") :: RemoteEvent
local pickRemote = remotes:WaitForChild("FishPick") :: RemoteEvent
local superRemote = remotes:WaitForChild("UseSuperCast") :: RemoteEvent

-- The two kinds of bought eggs that hatch in a row on the dock. count = the save field with the eggs left.
type EggKind = { id: string, count: string, icon: string, color: Color3, hatch: RemoteEvent, bought: RemoteEvent }
local PRISMATIC: EggKind = {
	id = "prismaticEgg", -- the flag on this kind's FishResult
	count = "prismaticEggs",
	icon = "🌈",
	color = Color3.fromHex("#C04DFF"),
	hatch = remotes:WaitForChild("HatchPrismaticEgg") :: RemoteEvent,
	bought = remotes:WaitForChild("PrismaticEggs") :: RemoteEvent,
}
local CHRISTMAS: EggKind = {
	id = "christmasEgg",
	count = "christmasEggs",
	icon = "🎄",
	color = Color3.fromHex("#D92B3A"),
	hatch = remotes:WaitForChild("HatchChristmasEgg") :: RemoteEvent,
	bought = remotes:WaitForChild("ChristmasEggs") :: RemoteEvent,
}
local EGG_KINDS = { PRISMATIC, CHRISTMAS }

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera
-- Roblox skips the camera subject update when the character respawns while the camera is Scriptable (dive, hatch,
-- the free lake item): back on Custom it then follows the dead body and the view freezes. Always follow the new one.
player.CharacterAdded:Connect(function(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and player.Character == character then
		camera.CameraSubject = humanoid
	end
end)

local screen = Ui.screen("CastGame", 4) -- under panels (5), so an open panel covers the CAST button
local busy = false
local meterCfg = Economy.fishing.meter
local METER_H = 380
local STOP_GRACE = 0.2 -- s: ignore the press that started the meter
local onDock = false
local pressed: BindableEvent = Instance.new("BindableEvent") -- fires on cast input
local pendingDive: any = nil
local pendingResult: any = nil -- the last FishResult of a cast (a pick's answer, or { closed })
-- A reveal is never skipped (user call 2026-12-21): every FishResult that carries an animal waits here until its
-- HatchStage has played. The cast or the egg row that asked for it plays it; one that comes too late for them is
-- played by the idle loop below as soon as nothing else is playing. Only leaving the game drops one.
local unshown: { any } = {}
local eggReply: any = nil -- the last answer to an egg remote: a hatch or a refusal
local eggAskedAt: number? = nil -- an egg remote is out and not answered yet: no second one before EGG_CAP

-- The dock buttons live in one bottom-centre frame that shrinks with the screen (Ui.scaleFactor, never over 1), so
-- on a phone the stack stays in the lower third. A button cannot take Ui.fit itself: pop() owns its UIScale.
local dockUi = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 1),
	Size = UDim2.fromOffset(540, 280),
	BackgroundTransparency = 1,
	Parent = screen,
})
local dockScale = Ui.make("UIScale", { Parent = dockUi })

local castButton = Ui.button("🎣 CAST", Ui.colors.good, function()
	pressed:Fire()
end, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -24),
	Size = UDim2.fromOffset(260, 86),
	Visible = false,
	Parent = dockUi,
})
local keyHint = Ui.label(if UserInputService.TouchEnabled then "" else "[E]", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -112),
	Size = UDim2.fromOffset(80, 26),
	Visible = false,
	Parent = dockUi,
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
	Parent = dockUi,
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

-- Prismatic Egg: hatch them on the dock (server HatchPrismaticEgg -> FishResult with prismaticEgg). Shown only while you own one.
local hatchEggs: (EggKind?) -> () -- defined after the cast state it shares
local prismaticButton = Ui.button("🌈 PRISMATIC EGG", Color3.fromHex("#FFB020"), function()
	task.spawn(hatchEggs, PRISMATIC)
end, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -208), -- stacked above the super button, still clear of the corners
	Size = UDim2.fromOffset(230, 56),
	Visible = false,
	Parent = dockUi,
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
-- Christmas Eggs: same place and rules. It reads only how many you own, so it stays after the event has ended.
local christmasButton = Ui.button("", CHRISTMAS.color, function()
	task.spawn(hatchEggs, CHRISTMAS)
end, {
	AnchorPoint = Vector2.new(0.5, 1),
	Visible = false,
	Parent = dockUi,
})
Ui.stroke(Color3.fromHex("#FFD23F"), 3).Parent = christmasButton
local layoutDock: () -> () -- defined under the last dock button
local function refreshEggs()
	for _, b in { { prismaticButton, PRISMATIC }, { christmasButton, CHRISTMAS } } :: { any } do
		local count = State.data and State.data[b[2].count] or 0
		b[1].Text = `{b[2].icon} HATCH EGG x{count}`
		b[1].Visible = castButton.Visible and count > 0
	end
	layoutDock()
end
task.spawn(function()
	while true do
		if castButton.Visible then
			refreshEggs()
		end
		task.wait(0.5)
	end
end)

-- between two eggs of a row: the big button (also E / gamepad X) opens the next one, LATER keeps the rest
local eggChoice: BindableEvent = Instance.new("BindableEvent") -- fires true = next, false = later
local nextButton = Ui.button("", Color3.fromHex("#C04DFF"), function()
	eggChoice:Fire(true)
end, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -92),
	Size = UDim2.fromOffset(350, 88),
	Visible = false,
	Parent = dockUi,
})
local laterButton = Ui.button("LATER", Ui.colors.panelLight, function()
	eggChoice:Fire(false)
end, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -24),
	Size = UDim2.fromOffset(150, 56),
	Visible = false,
	Parent = dockUi,
})
local allHatched = Ui.label("🌈 ALL HATCHED!", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.35),
	Size = UDim2.fromScale(0.8, 0.12),
	TextScaled = true,
	TextColor3 = Color3.fromHex("#FFE03D"),
	Visible = false,
	Parent = screen,
})
-- shown while an egg's answer is slow (over 1 s): the row stays open until it comes
local hatching = Ui.label("🌈 Hatching...", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.35),
	Size = UDim2.fromScale(0.6, 0.1),
	TextScaled = true,
	Visible = false,
	Parent = screen,
})

-- Tall screens: CAST, its key hint, SUPER and HATCH EGG stacked; OPEN NEXT EGG over LATER. Short screens (a phone
-- held sideways, Ui.small): SUPER and HATCH EGG side by side over CAST and LATER beside OPEN NEXT EGG, so with the
-- scale both stay in the lower third and clear of the thumbstick and jump corners.
-- Every button is at least 44 px tall after the scale. At the phone scale (0.6): CAST 76 -> 45 px, SUPER and HATCH
-- EGG 74 -> 44 px, OPEN NEXT EGG and LATER 88 -> 52 px; the stack tops out 172 * 0.6 = 103 px above the bottom edge.
layoutDock = function()
	local scale = math.min(1, Ui.scaleFactor())
	dockScale.Scale = scale
	local small = Ui.small()
	local h = math.max(56, math.ceil(44 / scale)) -- SUPER, HATCH EGG, stacked LATER
	local base = if small then -14 else -24 -- bottom edge of the lowest row
	local castH = if small then 76 else 86
	local row = base - castH - 8 -- short screens: the SUPER / HATCH EGG row, right over CAST
	local prismatic, christmas = prismaticButton.Visible, christmasButton.Visible
	local both = prismatic and christmas
	local beside = small and (prismatic or christmas)
	castButton.Position = UDim2.new(0.5, 0, 1, base)
	castButton.Size = UDim2.fromOffset(260, castH)
	keyHint.Position = UDim2.new(0.5, 0, 1, if small then row - h - 4 else -112)
	superButton.Position =
		UDim2.new(0.5, if small and both then -200 elseif beside then -120 else 0, 1, if small then row else -142)
	superButton.Size = UDim2.fromOffset(170, h)
	-- the two egg buttons share one slot; owning both, they stack (short screens: narrower, side by side)
	local eggSize = UDim2.fromOffset(if small and both then 190 else 230, h)
	prismaticButton.Position =
		UDim2.new(0.5, if small then (if both then -10 else 90) else 0, 1, if small then row else -152 - h)
	prismaticButton.Size = eggSize
	christmasButton.Position = UDim2.new(
		0.5,
		if small then (if both then 190 else 90) else 0,
		1,
		if small then row elseif both then -162 - 2 * h else -152 - h
	)
	christmasButton.Size = eggSize
	nextButton.Position = UDim2.new(0.5, if small then -80 else 0, 1, if small then base else -36 - h)
	laterButton.Position = UDim2.new(0.5, if small then 180 else 0, 1, base)
	laterButton.Size = UDim2.fromOffset(150, if small then 88 else h)
end
layoutDock()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutDock)

local function showButton(visible: boolean)
	castButton.Visible = visible
	keyHint.Visible = visible
	superButton.Visible = visible
	if visible then
		refreshSuper()
	end
	refreshEggs()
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

-- This result's reveal is about to play: it leaves the unshown list.
local function shown(res: any)
	local i = table.find(unshown, res)
	if i then
		table.remove(unshown, i)
	end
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
	IndexPanel.startFishing()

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
			Sfx.play("ui_click", 0.7)
			nap(0.25)
		end
		-- whip forward and launch
		if not calm then
			FishingFx.setRodAngle(weld, 20, 0.12)
			tween(hrp, 0.12, { CFrame = stand * CFrame.Angles(math.rad(8), 0, 0) }, Enum.EasingStyle.Back)
			tween(camera, 0.12, { FieldOfView = 62, CFrame = camGoal }, Enum.EasingStyle.Quad)
			Sfx.play("cast_whoosh")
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
				Sfx.play("bobber")
			end
		end
	end
	skipConn:Disconnect()
	diedConn:Disconnect()
	tween(hrp, 0.1, { CFrame = stand })
	tween(camera, 0.2, { FieldOfView = 70 })
	local function waitFor(get: () -> any, seconds: number): any
		local waited = os.clock()
		while get() == nil and os.clock() - waited < seconds do
			task.wait()
		end
		return get()
	end
	local dive = waitFor(function()
		return pendingDive
	end, NO_REPLY)
	local function cleanup()
		IndexPanel.side(nil)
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
	-- A pick whose answer took longer than PICK_REPLY reads as "it got away", but the server may have saved that
	-- fish. Its late answer is kept: the view closes on it and the hatch plays. Until it comes (or PICK_REPLY passes
	-- again) no other pick is sent, so an answer is never taken for the wrong fish.
	local missedAt: number? = nil
	local res = DiveScene.play(dive, function(eggId: string)
		zoneRemote:FireServer(eggId)
	end, function(id: number): any
		if missedAt then
			if pendingResult and pendingResult.result then
				return nil -- the late catch: stopped() is closing the view
			elseif pendingResult == nil and os.clock() - missedAt < PICK_REPLY then
				return nil
			end
			missedAt = nil -- answered late with "got away", or given up on
		end
		pendingResult = nil
		pickRemote:FireServer(id)
		local reply = waitFor(function()
			return pendingResult
		end, PICK_REPLY)
		if reply == nil then
			missedAt = os.clock()
		end
		return reply
	end, function(): boolean
		return pendingResult ~= nil
			and (pendingResult.closed == true or (missedAt ~= nil and pendingResult.result ~= nil))
	end)
	-- the view closed without showing a catch the server did answer (late, or the view ended first): hatch it now.
	-- After a respawn the idle loop does it instead, once the new character is there.
	if
		(res == nil or res.result == nil)
		and pendingResult
		and table.find(unshown, pendingResult)
		and player.Character == character
	then
		res = pendingResult
		pickRemote:FireServer(0) -- whatever dive the server still holds for this cast is over
		Cover.show(COVER, 0.2) -- DiveScene covers only a catch it showed itself
	end
	if res == nil or res.result == nil then
		pickRemote:FireServer(0)
		cleanup()
		return
	end
	-- 5. hatch it, then home
	shown(res)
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
		IndexPanel.side(nil)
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

-- A row of reveals on the dock, outside a cast: first every answered catch whose reveal has not played (unshown),
-- then, with a kind, the bought eggs of that kind one after another. You are put on the dock (the server checks it for
-- every egg), each egg is its own remote call, and after the row you go home carrying the best one; the
-- others wait in the bag. Stopping (LATER) loses nothing: unopened eggs stay in the save.
local eggsQueued: { [EggKind]: boolean } = {} -- eggs bought while something else was playing: the row starts when that ends

local function askNext(kind: EggKind, left: number): boolean
	local text = `{kind.icon} OPEN NEXT EGG ({left} left)`
	nextButton.Text = Ui.prompt(`{text}  [E]`, `{text}  (X)`, text)
	nextButton.BackgroundColor3 = kind.color
	laterButton.Text = Ui.prompt("LATER", "LATER  (B)", "LATER")
	layoutDock()
	nextButton.Visible, laterButton.Visible = true, true
	local again = eggChoice.Event:Wait()
	nextButton.Visible, laterButton.Visible = false, false
	return again
end

local function standsOnDock(dock: BasePart, hrp: BasePart): boolean
	local p = dock.CFrame:PointToObjectSpace(hrp.Position)
	local half = dock.Size / 2
	return math.abs(p.X) <= half.X + 1 and math.abs(p.Z) <= half.Z + 1 and p.Y > -2 and p.Y < 12
end

local function revealRow(wanted: EggKind?)
	local kind = wanted -- nil: only reveals still owed; the kind of an egg among them then sets it
	local wantEggs = wanted ~= nil
	Ui.closePanel() -- the shop
	local map = Workspace:WaitForChild("Map", 5)
	local dock = map and map:WaitForChild("Dock", 5) :: BasePart?
	local character = player.Character or player.CharacterAdded:Wait()
	local hrp = character:WaitForChild("HumanoidRootPart", 5) :: BasePart?
	if dock == nil or hrp == nil then
		return nil
	end
	local best: any = nil
	local eggs, left = 0, 0
	-- behind the Cover: onto the dock, where the stage is. Tested now, not from the 0.15 s dock loop.
	local function toDock(): boolean
		if standsOnDock(dock, hrp) then
			return false
		end
		character:PivotTo((castSpot(dock, hrp)))
		return true
	end
	local function playAll()
		while #unshown > 0 do
			local res = table.remove(unshown, 1)
			Cover.show(COVER, 0.2) -- every reveal starts behind it (HatchStage lifts it): the camera never snaps
			toDock()
			HatchStage.play(res.result, res.egg)
			if best == nil or AnimalStats.income(res.result.animal) > AnimalStats.income(best.animal) then
				best = res.result
			end
			for _, k in EGG_KINDS do
				if res[k.id] then
					kind = kind or k
					if k == kind then -- the other kind keeps its own count and its own button
						eggs += 1
						left = res.left or 0
					end
				end
			end
		end
	end
	playAll()
	-- an egg whose answer was owed just hatched: the next one is the player's choice, like between any two
	if kind and eggs > 0 then
		wantEggs = left > 0 and askNext(kind, left)
	end
	local problem: string? = nil
	local retried = false
	local asked = -math.huge
	while kind and wantEggs and player.Character == character do
		if eggAskedAt and os.clock() - eggAskedAt >= EGG_CAP then
			eggAskedAt = nil -- given up on (its reveal still plays if it ever comes): the player may ask again
		end
		if eggAskedAt == nil then
			task.wait(math.max(0, Economy.prismaticEgg.gap + 0.15 - (os.clock() - asked))) -- the server's pace
			Cover.show(COVER, 0.2)
			if toDock() then
				task.wait(0.5) -- the server has to see you on the dock
			end
			asked = os.clock()
			eggReply, eggAskedAt = nil, asked
			kind.hatch:FireServer()
		end
		-- Its answer, however late: the server answers every call (a hatch, or { refused, reason, left }), and no
		-- second egg is asked for while this one is out. Slow = the Cover lifts and "Hatching..." shows.
		local waited = os.clock()
		while
			eggReply == nil
			and eggAskedAt ~= nil
			and os.clock() - eggAskedAt < EGG_CAP
			and player.Character == character
		do
			if not hatching.Visible and os.clock() - waited > 1 then
				Cover.hide(0.35)
				hatching.Text = `{kind.icon} Hatching...`
				hatching.Visible = true
			end
			task.wait()
		end
		hatching.Visible = false
		local reply = eggReply
		if reply == nil then -- EGG_CAP, or a respawn
			if player.Character == character then
				problem = "The server is slow. Your egg hatches as soon as it answers."
			end
			Cover.hide(0.35)
			break
		end
		if reply.refused then
			-- Asked again only after the server said in so many words that it hatched nothing, once: not on the
			-- dock yet = stand there again; busy = its short pause after a cast.
			if (kind == CHRISTMAS) ~= (reply.christmasEgg == true) then
				continue -- a late refusal of the other kind of egg
			end
			if not retried and (reply.reason == "notOnDock" or reply.reason == "busy") then
				retried = true
				Cover.show(COVER, 0.2)
				if reply.reason == "notOnDock" then
					character:PivotTo((castSpot(dock, hrp)))
				end
				task.wait(1)
				continue
			end
			problem = if reply.reason == "notOnDock"
				then "Stand on the dock to hatch your eggs!"
				elseif reply.reason == "busy" or reply.reason == "session" then "Not now: tap HATCH EGG in a moment."
				else nil -- no eggs left: nothing to say
			Cover.hide(0.35)
			break
		end
		retried = false
		local before = eggs
		playAll() -- this egg (and any other answer that came meanwhile)
		if not reply[kind.id] and eggs == before then
			continue -- a late answer to the other kind of egg: this row has not opened its own yet
		end
		if left <= 0 or not askNext(kind, left) then
			break
		end
	end
	if problem then
		Toasts.show("bad", problem)
	end
	if kind and eggs > 1 and left == 0 then
		allHatched.Text = `{kind.icon} ALL HATCHED!`
		allHatched.Visible = true
		Sfx.play("milestone")
		task.wait(1.4)
		allHatched.Visible = false
	end
	return best
end

hatchEggs = function(kind: EggKind?)
	if busy or HatchStage.busy() then
		if kind then
			eggsQueued[kind] = true -- mid-cast, mid-dive or mid-hatch: the row starts when that is over
		end
		return
	end
	if kind then
		eggsQueued[kind] = nil
	end
	busy = true
	player:SetAttribute("Casting", true)
	showButton(false)
	local ok, best = pcall(revealRow, kind)
	if not ok then
		warn("[CastGame] reveal row failed: " .. tostring(best))
	end
	nextButton.Visible, laterButton.Visible, allHatched.Visible, hatching.Visible = false, false, false, false
	if kind then
		eggsQueued[kind] = nil -- eggs bought during this row were in it, or the player chose LATER
	end
	busy = false
	player:SetAttribute("Casting", nil)
	showButton(onDock)
	if ok and best then
		HoldFish.start(best) -- home, carrying the best one; the rest are in the bag / hotbar to place
	end
end

for _, kind in EGG_KINDS do
	kind.bought.OnClientEvent:Connect(function()
		eggsQueued[kind] = true
	end)
end
-- Idle = no cast, dive or hatch playing: start the bought eggs, and play every reveal that is still owed.
task.spawn(function()
	while true do
		local queued = next(eggsQueued)
		if (queued or #unshown > 0) and not busy and not HatchStage.busy() and player.Character then
			hatchEggs(queued)
		end
		task.wait(0.25)
	end
end)

-- ---------------------------------------------------------------- input + dock detection

pressed.Event:Connect(function()
	if not busy and onDock then
		task.spawn(cast)
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
		if not processed and nextButton.Visible then
			eggChoice:Fire(true)
		elseif not processed then
			pressed:Fire()
		end
	elseif input.KeyCode == Enum.KeyCode.ButtonB and laterButton.Visible then
		if not processed then
			eggChoice:Fire(false)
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
			now = standsOnDock(dock, hrp)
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

-- Every FishResult. One with an animal is owed a reveal (unshown). An egg's answer goes to the egg row, not to a
-- cast that may be running.
function CastGame.result(res: any)
	if res.result then
		table.insert(unshown, res)
	end
	if res.prismaticEgg or res.christmasEgg or res.refused then
		eggReply, eggAskedAt = res, nil
	else
		pendingResult = res
	end
end

return CastGame
