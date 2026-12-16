--!strict
-- Full-screen dive after a cast. The lure sinks through the water while the player steers it
-- left/right (mouse, A/D or arrows, touch drag) into one of the server's target swimmers.
-- Each target is an animal from the egg's pool with a rarity tier: rarer = bigger luck multiplier.
-- Bubbles drift past, egg-zone bands scroll by, the sea darkens with depth.
-- play() calls onPick(index) once (0 = nothing caught), shows the catch beat, then returns.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Ui = require(script.Parent.Ui)
local AnimalPreview = require(script.Parent.AnimalPreview)
local Sfx = require(script.Parent.Sfx)

local SHALLOW_TOP, SHALLOW_BOTTOM = Color3.fromHex("#7FE3FF"), Color3.fromHex("#1E8FD8")
local DEEP_TOP, DEEP_BOTTOM = Color3.fromHex("#123A7A"), Color3.fromHex("#030B24")
local LURE_Y = 0.36 -- lure's screen height (scale)
local RISE = 0.2 -- screen heights per second the targets drift up (we sink past them)
local CATCH_PX = 62 -- lure-to-target distance that counts as a bite
local CATCH_BEAT = 0.9 -- matches FishingService

local rng = Random.new()
local tierMult: { [string]: number } = {}
for _, t in Economy.fishing.dive.tiers do
	tierMult[t.id] = t.mult
end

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
		if UserInputService.TouchEnabled
			then "👆 Drag to steer! Catch a glowing animal: rarer = more luck"
			else "🖱️ Steer with the mouse or A / D! Catch a glowing animal: rarer = more luck",
		{
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -30),
			Size = UDim2.fromOffset(900, 36),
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
			Size = UDim2.fromOffset(130, 130),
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
		local _, model = AnimalPreview(holder, { species = t.species, size = "Normal", mutation = "None" }, {
			Size = UDim2.fromScale(1, 1),
			ZIndex = 23,
		})
		model:PivotTo(CFrame.Angles(0, math.rad(rng:NextNumber(-60, 60)), 0))
		Ui.label(`{t.tier:upper()} x{tierMult[t.tier]}`, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.9),
			Size = UDim2.fromOffset(170, 30),
			TextColor3 = color,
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
		Ui.label(`{(e.name:gsub(" Egg$", ""))} zone  {NumberFormat.short(e.minDepth)} m`, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 20, 0, -4),
			Size = UDim2.fromOffset(420, 34),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromHex(e.color),
			ZIndex = 25,
			Parent = band,
		})
		table.insert(movers, { obj = band, vx = 0, vy = -RISE * 2, wobble = 0 })
		zoneLabel.Text = `Entering {(e.name:gsub(" Egg$", ""))} zone!`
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
			spawnAt[i] = (i - 3) / (total - 2) * (duration - 1.2)
		end
	end

	-- steering: mouse (when it moves), A/D or arrows, touch
	local lureX, goalX = 0.5, 0.5
	local lastMouse = UserInputService:GetMouseLocation()
	local function touchAt(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch then
			goalX = input.Position.X / root.AbsoluteSize.X
		end
	end
	local inputConn = UserInputService.InputChanged:Connect(touchAt)
	local touchConn = UserInputService.InputBegan:Connect(touchAt)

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
		local t = math.min(1, (now - start) / duration)
		local depth = dive.depth * (1 - (1 - t) ^ 2)
		depthLabel.Text = `{NumberFormat.short(depth)} m`
		timerFill.Size = UDim2.fromScale(1 - t, 1)

		water.Color = ColorSequence.new(SHALLOW_TOP:Lerp(DEEP_TOP, t), SHALLOW_BOTTOM:Lerp(DEEP_BOTTOM, t))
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
		if (mouse - lastMouse).Magnitude > 1 then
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
		goalX = math.clamp(goalX + keyDir * 0.9 * dt, 0.04, 0.96)
		local prevX = lureX
		lureX += (goalX - lureX) * math.min(1, dt * 10)
		lure.Position = UDim2.fromScale(lureX, LURE_Y)
		lure.Rotation = math.clamp((lureX - prevX) / math.max(dt, 1e-3) * 40, -35, 35)
		line.Position = UDim2.fromScale(lureX, 0)
		glow.Rotation = now * 60

		for i = 1, total do
			if spawnAt[i] >= 0 and now - start >= spawnAt[i] then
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
			local y = p.Y.Scale + m.vy * dt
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
	local tier = if caught > 0 then dive.targets[caught].tier else nil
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
	local popup = Ui.label(if tier then `{tier:upper()} CATCH!  Luck x{tierMult[tier]}` else "No bite...  Luck x1", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.72),
		Size = UDim2.fromOffset(900, 80),
		TextColor3 = color,
		ZIndex = 36,
		Parent = root,
	})
	local pop = Ui.make("UIScale", { Scale = 2.4, Parent = popup })
	tween(pop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	if tier then
		local order = AnimalStats.rarity[tier].order
		Sfx.play("catch", 1 + order * 0.06)
		-- shake harder for rarer catches
		local amp = 4 + order * 3
		task.spawn(function()
			local s0 = os.clock()
			while os.clock() - s0 < 0.35 and root.Parent do
				root.Position = UDim2.fromOffset(rng:NextNumber(-amp, amp), -60 + rng:NextNumber(-amp, amp))
				task.wait()
			end
			root.Position = UDim2.fromOffset(0, -60)
		end)
	end
	zoneLabel.Text =
		`{egg.name}!  Total luck x{string.format("%.2f", dive.luck * (if tier then tierMult[tier] else 1))}`
	zoneLabel.TextColor3 = eggColor
	task.wait(CATCH_BEAT)
	root:Destroy()
end

return DiveScene
