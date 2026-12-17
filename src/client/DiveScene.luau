--!strict
-- Full-screen dive after a cast. The hook sinks on its own; hold S / Down / the SINK button / R2 to
-- sink faster (it eases in and out). Steer left/right (mouse, A/D or arrows, touch drag, left stick):
-- the hook follows on a spring, so it speeds up and slows down smoothly. Every swimmer on screen is a
-- real server roll (species, rarity, variant): the one you hook is the one you keep. No decorative fish.
-- play() calls onPick(index) once (0 = nothing caught), shows the rarity catch beat, then returns.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local State = require(script.Parent.State)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Ui = require(script.Parent.Ui)
local AnimalPreview = require(script.Parent.AnimalPreview)
local Sfx = require(script.Parent.Sfx)

local LURE_Y = 0.36 -- lure's screen height (scale)
local RISE = 0.2 -- screen heights per second the targets drift up (we sink past them)
local CATCH_PX = 70 -- lure-to-target distance that counts as a bite
local STEER_W = 9 -- steering spring frequency: higher = snappier
local SINK_ACCEL = 4 -- how fast sink speed eases toward its goal (per second)
local CATCH_BEAT = 0.9 -- matches FishingService

local rng = Random.new()

local function tween(obj: Instance, seconds: number, props: { [string]: any }, style: Enum.EasingStyle?)
	local t = TweenService:Create(
		obj,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		props
	)
	t:Play()
	return t
end

local DiveScene = {}

function DiveScene.play(parent: Instance, dive: any, onPick: (number) -> ())
	local egg = AnimalStats.egg[dive.egg]
	local eggColor = Color3.fromHex(egg.color)
	local waterTop, waterBottom = Color3.fromHex(egg.water), Color3.fromHex(egg.deep)
	local settings = State.data and State.data.settings or {}
	local calm = settings.reducedMotion == true
	local shake = settings.screenShake ~= false and not calm

	local root = Ui.make("Frame", {
		Position = UDim2.fromOffset(0, -60), -- cover the top bar inset too
		Size = UDim2.new(1, 0, 1, 60),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 20,
		Parent = parent,
	})
	local water = Ui.make("UIGradient", { Rotation = 90, Parent = root })
	tween(root, 0.25, { BackgroundTransparency = 0 })
	Sfx.ambience("underwater")

	-- sun rays near the surface, fading as we go down
	local rays =
		Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 21, Parent = root })
	for i = 1, 6 do
		Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(i / 7, 0, -0.1, 0),
			Size = UDim2.new(0, 60, 1.2, 0),
			Rotation = -12 + i * 4,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
			ZIndex = 21,
			Parent = rays,
		}, { Ui.make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 1) }) })
	end

	-- line from the surface to the lure, and the lure (red/white ball with an egg-colored glow)
	local line = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0, 3, LURE_Y, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 26,
		Parent = root,
	})
	local lure = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, LURE_Y),
		Size = UDim2.fromOffset(44, 44),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 27,
		Parent = root,
	}, {
		Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Ui.stroke(Color3.new(1, 1, 1), 4),
		Ui.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHex("#FF4545")),
				ColorSequenceKeypoint.new(0.49, Color3.fromHex("#FF4545")),
				ColorSequenceKeypoint.new(0.51, Color3.new(1, 1, 1)),
				ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
			}),
		}),
	})
	local glow = Ui.make("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(160, 160),
		BackgroundTransparency = 1,
		Image = "rbxasset://textures/particles/sparkles_main.dds",
		ImageColor3 = eggColor,
		ImageTransparency = 0.3,
		ZIndex = 26,
		Parent = lure,
	})

	local depthLabel = Ui.label("0 m", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 74),
		Size = UDim2.fromOffset(360, 60),
		ZIndex = 30,
		Parent = root,
	})
	local hint = Ui.label(
		Ui.prompt(
			"🖱️ Steer: mouse or A / D  •  hold S to sink faster  •  the animal you hook is yours!",
			"🎮 Left stick to steer  •  hold R2 to sink faster  •  the animal you hook is yours!",
			"👆 Drag to steer  •  Hold SINK"
		),
		{
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 204),
			Size = UDim2.new(0.9, 0, 0, 32),
			TextColor3 = Ui.colors.accent,
			ZIndex = 30,
			Parent = root,
		}
	)
	local zoneLabel = Ui.label("", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 136),
		Size = UDim2.fromOffset(600, 40),
		ZIndex = 30,
		Parent = root,
	})
	local timerBack = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 184),
		Size = UDim2.fromOffset(360, 12),
		BackgroundColor3 = Ui.colors.ink,
		BackgroundTransparency = 0.3,
		ZIndex = 30,
		Parent = root,
	}, { Ui.corner(6) })
	local timerFill = Ui.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Ui.colors.accent,
		ZIndex = 31,
		Parent = timerBack,
	}, { Ui.corner(6) })

	type Mover = { obj: GuiObject, vx: number, vy: number, wobble: number, target: number? }
	local movers: { Mover } = {}

	local function spawnTarget(index: number, y: number)
		local t = dive.targets[index]
		local rarity = AnimalStats.rarity[t.tier]
		local color = Color3.fromHex(rarity.color)
		local holder = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(rng:NextNumber(0.12, 0.88), y),
			Size = UDim2.fromOffset(150, 150),
			BackgroundTransparency = 1,
			ZIndex = 23,
			Parent = root,
		})
		-- tier glow: bigger and brighter for rarer tiers
		Ui.make("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1.1 + rarity.order * 0.15, 1.1 + rarity.order * 0.15),
			BackgroundTransparency = 1,
			Image = "rbxasset://textures/particles/sparkles_main.dds",
			ImageColor3 = color,
			ImageTransparency = math.max(0, 0.45 - rarity.order * 0.07),
			ZIndex = 22,
			Parent = holder,
		})
		local _, model = AnimalPreview(
			holder,
			{ species = t.species, size = "Normal", mutation = "None", shine = t.shine },
			{ Size = UDim2.fromScale(1, 1), ZIndex = 23 }
		)
		model:PivotTo(CFrame.Angles(0, math.rad(rng:NextNumber(-60, 60)), 0))
		local secret = t.tier == "Secret"
		Ui.label(if secret then "???" else AnimalStats.speciesName(t.species), {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.84),
			Size = UDim2.fromOffset(190, 26),
			ZIndex = 24,
			Parent = holder,
		})
		local tag = if t.shine ~= "None" then `{t.shine:upper()} {t.tier:upper()}` else t.tier:upper()
		Ui.label(tag, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromOffset(190, 24),
			TextColor3 = if t.shine ~= "None"
				then Color3.fromHex(AnimalStats.shine[t.shine].color :: string)
				else color,
			ZIndex = 24,
			Parent = holder,
		})
		table.insert(movers, {
			obj = holder,
			vx = rng:NextNumber(-0.09, 0.09),
			vy = -RISE * rng:NextNumber(0.85, 1.15),
			wobble = rng:NextNumber(0, 6),
			target = index,
		})
	end

	local function spawnBubble()
		local size = rng:NextInteger(6, 16)
		local b = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(rng:NextNumber(0.05, 0.95), 1.05),
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.45,
			ZIndex = 24,
			Parent = root,
		}, { Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		table.insert(movers, { obj = b, vx = 0, vy = -rng:NextNumber(0.9, 1.5), wobble = 3 })
	end

	local function zoneBand(e: any)
		local band = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 1.05),
			Size = UDim2.new(1, 0, 0, 10),
			BackgroundColor3 = Color3.fromHex(e.color),
			BorderSizePixel = 0,
			ZIndex = 25,
			Parent = root,
		})
		Ui.label(`{e.name} zone  {NumberFormat.short(e.minDepth)} m`, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 20, 0, -4),
			Size = UDim2.fromOffset(420, 34),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromHex(e.color),
			ZIndex = 25,
			Parent = band,
		})
		table.insert(movers, { obj = band, vx = 0, vy = -RISE * 2, wobble = 0 })
		zoneLabel.Text = `Entering {e.name} zone!`
		zoneLabel.TextColor3 = Color3.fromHex(e.color)
	end

	-- targets: three already on screen, the rest rise in over the dive
	local total = #dive.targets
	local duration = math.max(2, dive.diveSeconds)
	local spawnAt: { number } = {}
	for i = 1, total do
		if i <= 3 then
			spawnTarget(i, 0.55 + i * 0.15)
			spawnAt[i] = -1
		else
			spawnAt[i] = Progress.diveSpawnAt(i, total, duration) -- in base-speed seconds of travel
		end
	end

	-- steering: mouse (when it moves), A/D or arrows, touch
	local lureX, goalX, velX = 0.5, 0.5, 0
	local sinkHeld, speed, travel = false, 1, 0
	local lastMouse = UserInputService:GetMouseLocation()
	-- a drag anywhere steers; touches on the SINK button (gameProcessed) don't
	local function touchAt(input: InputObject, processed: boolean)
		if input.UserInputType == Enum.UserInputType.Touch and not processed then
			goalX = input.Position.X / root.AbsoluteSize.X
		end
	end
	local inputConn = UserInputService.InputChanged:Connect(touchAt)
	local touchConn = UserInputService.InputBegan:Connect(touchAt)

	-- touch: hold to sink faster (bottom right, above the jump button's corner)
	local sinkButton = Ui.make("TextButton", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -170),
		Size = UDim2.fromOffset(110, 110),
		BackgroundColor3 = Color3.fromHex("#1E8FD8"),
		Text = "⬇\nSINK",
		TextScaled = true,
		Font = Enum.Font.FredokaOne,
		TextColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false,
		Visible = UserInputService.TouchEnabled,
		ZIndex = 32,
		Parent = root,
	}, { Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }), Ui.stroke(Color3.new(1, 1, 1), 3) })
	sinkButton.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			sinkHeld = true
		end
	end)
	sinkButton.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			sinkHeld = false
		end
	end)

	local caught = 0
	local passed: { [string]: boolean } = {}
	local start = os.clock()
	local last = start
	local nextBubble = 0
	local done = false
	local conn = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local dt = now - last
		last = now
		-- sink speed eases toward 1x or the boost (no instant jumps)
		local boosting = sinkHeld
			or UserInputService:IsKeyDown(Enum.KeyCode.S)
			or UserInputService:IsKeyDown(Enum.KeyCode.Down)
			or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonR2)
		local goalSpeed = if boosting then Economy.fishing.dive.boostSpeed else 1
		speed += (goalSpeed - speed) * math.min(1, dt * SINK_ACCEL)
		travel += dt * speed
		local t = math.min(1, travel / duration)
		local depth = dive.depth * (1 - (1 - t) ^ 2)
		depthLabel.Text = `{NumberFormat.short(depth)} m`
		timerFill.Size = UDim2.fromScale(1 - t, 1)

		water.Color = ColorSequence.new(waterTop:Lerp(waterBottom, t * 0.7), waterTop:Lerp(waterBottom, 0.5 + t * 0.5))
		for _, r in rays:GetChildren() do
			(r :: Frame).BackgroundTransparency = 0.6 + 0.4 * math.min(1, t * 2)
		end
		for _, e in AnimalStats.eggs do
			if e.minDepth > 0 and depth >= e.minDepth and not passed[e.id] then
				passed[e.id] = true
				zoneBand(e)
			end
		end

		local mouse = UserInputService:GetMouseLocation()
		-- touch also moves the mouse location (incl. presses on SINK), so only real mice steer here
		if Ui.input ~= "Touch" and (mouse - lastMouse).Magnitude > 1 then
			goalX = mouse.X / root.AbsoluteSize.X
			lastMouse = mouse
		end
		local keyDir = 0
		if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
			keyDir -= 1
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
			keyDir += 1
		end
		for _, input in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
			if input.KeyCode == Enum.KeyCode.Thumbstick1 and math.abs(input.Position.X) > 0.15 then
				keyDir += input.Position.X
			end
		end
		goalX = math.clamp(goalX + keyDir * 0.9 * dt, 0.04, 0.96)
		-- critically damped spring: accelerates toward the goal and settles without overshoot
		local step = math.min(dt, 1 / 30)
		velX += (STEER_W * STEER_W * (goalX - lureX) - 2 * STEER_W * velX) * step
		lureX += velX * step
		local lureY = LURE_Y + (speed - 1) * 0.03 -- the hook dips a little while boosting
		lure.Position = UDim2.fromScale(lureX, lureY)
		lure.Rotation = math.clamp(velX * 40, -35, 35)
		line.Position = UDim2.fromScale(lureX, 0)
		glow.Rotation = now * 60

		for i = 1, total do
			if spawnAt[i] >= 0 and travel >= spawnAt[i] then
				spawnAt[i] = -1
				spawnTarget(i, 1.12)
			end
		end
		nextBubble -= dt
		if nextBubble <= 0 then
			nextBubble = 0.06
			spawnBubble()
		end

		local lurePos = lure.AbsolutePosition + lure.AbsoluteSize / 2
		for i = #movers, 1, -1 do
			local m = movers[i]
			local p = m.obj.Position
			local x = p.X.Scale + m.vx * dt
			if m.target and (x < 0.08 or x > 0.92) then
				m.vx = -m.vx -- targets stay on screen
			end
			local y = p.Y.Scale + m.vy * dt * (if m.target or m.vx == 0 then speed else 1)
			m.obj.Position = UDim2.new(x, 0, y, math.sin(now * 3 + m.wobble) * 8)
			if m.target and not done then
				local center = m.obj.AbsolutePosition + m.obj.AbsoluteSize / 2
				if (center - lurePos).Magnitude < CATCH_PX then
					caught = m.target
					done = true
				end
			end
			if y < -0.2 or x < -0.3 or x > 1.3 then
				m.obj:Destroy()
				table.remove(movers, i)
			end
		end
		if t >= 1 then
			done = true
		end
	end)
	while not done do
		task.wait()
	end
	conn:Disconnect()
	inputConn:Disconnect()
	touchConn:Disconnect()
	onPick(caught)
	hint.Visible = false
	timerBack.Visible = false

	-- the catch beat
	local target = if caught > 0 then dive.targets[caught] else nil
	local tier = if target then target.tier else nil
	local color = if tier then Color3.fromHex(AnimalStats.rarity[tier].color) else Ui.colors.muted
	for _, m in movers do
		if m.target and m.target == caught then
			m.obj.ZIndex = 28
			tween(m.obj, 0.25, {
				Position = UDim2.new(lureX, 0, LURE_Y, 70),
				Size = UDim2.fromOffset(210, 210),
			}, Enum.EasingStyle.Back)
		elseif m.target then
			tween(m.obj, 0.3, { Position = m.obj.Position + UDim2.fromScale(0, 0.6) })
		end
	end
	local flash = Ui.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.2,
		ZIndex = 35,
		Parent = root,
	})
	tween(flash, 0.5, { BackgroundTransparency = 1 })
	local caughtName = if target and tier ~= "Secret" then AnimalStats.speciesName(target.species) else "???"
	local popup = Ui.label(if tier then `{tier:upper()} CATCH!  {caughtName}` else "It got away...", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.72),
		Size = UDim2.fromOffset(900, 80),
		TextColor3 = color,
		ZIndex = 36,
		Parent = root,
	})
	local pop = Ui.make("UIScale", { Scale = 2.4, Parent = popup })
	tween(pop, if calm then 0.1 else 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	if tier then
		local order = AnimalStats.rarity[tier].order
		Sfx.play("catch", 1 + order * 0.06)
		if order >= 5 then
			Sfx.play("boom", 0.9 + order * 0.05)
		end
		-- rarity burst: more, faster sparks for rarer catches (Shiny/Prismatic tint them)
		local sparkColor = if target.shine ~= "None"
			then Color3.fromHex(AnimalStats.shine[target.shine].color :: string)
			else color
		for k = 1, 6 + order * 4 do
			local a = k / (6 + order * 4) * math.pi * 2
			local spark = Ui.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(lureX, 0, LURE_Y, 70),
				Size = UDim2.fromOffset(10 + order * 2, 10 + order * 2),
				BackgroundColor3 = if target.shine == "Prismatic"
					then Color3.fromHSV(k / 12 % 1, 0.8, 1)
					else sparkColor,
				ZIndex = 34,
				Parent = root,
			}, { Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
			local dist = 140 + order * 30
			tween(spark, 0.5 + order * 0.05, {
				Position = UDim2.new(lureX, math.cos(a) * dist, LURE_Y, 70 + math.sin(a) * dist),
				BackgroundTransparency = 1,
			})
		end
		-- shake harder for rarer catches (off with reduced motion / screen shake setting)
		local amp = if shake then 4 + order * 3 else 0
		task.spawn(function()
			local s0 = os.clock()
			while os.clock() - s0 < 0.35 and root.Parent do
				root.Position = UDim2.fromOffset(rng:NextNumber(-amp, amp), -60 + rng:NextNumber(-amp, amp))
				task.wait()
			end
			root.Position = UDim2.fromOffset(0, -60)
		end)
	end
	zoneLabel.Text = `{egg.name}  •  Luck x{string.format("%.2f", dive.luck)}`
	zoneLabel.TextColor3 = eggColor
	task.wait(CATCH_BEAT)
	Sfx.ambience(nil)
	root:Destroy()
end

return DiveScene
