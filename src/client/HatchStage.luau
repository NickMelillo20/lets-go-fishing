--!strict
-- The hatch of one catch, staged in the 3D world in front of the player: the egg slams into the ground,
-- bounces while glowing cracks spread, then ranks up: one big animation for every quality tier it reached, so
-- rarer catches run longer. Only then it bursts. The region's animals flip past as black silhouettes, the real
-- one gains its color, its name fills in and a burst in the rarity color ends it.
-- Everything here is local; the server result is already final.
-- The flips are only a show: they never stop on something rarer just before the result (no fake near-miss).
-- Timings: Economy.reveal (the server uses the same numbers through Progress.revealSeconds).

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Genetics = require(ReplicatedStorage.Shared.Util.Genetics)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local AnimalBuilder = require(ReplicatedStorage.Shared.Visual.AnimalBuilder)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local EggModel = require(script.Parent.EggModel)
local Fx = require(script.Parent.RevealFx)

local CFG = Economy.reveal
local FISH_SIZE = 6.4 -- studs, longest side: every species fills the shot the same
local FISH_YAW = 1.1 -- resting angle: three-quarter view
local EGG_SCALE = 1.75 -- the egg model is 2.75 tall
local WHITE = Color3.new(1, 1, 1)

-- quality ladder, Normal first (Config/Shines is rarest first)
local TIERS = table.clone(AnimalStats.shines)
table.sort(TIERS, function(a, b)
	return a.oneIn < b.oneIn
end)

local function oneInText(n: number): string
	return `1 in {if n < 10 then string.format("%.1f", n) else NumberFormat.short(math.floor(n))}`
end

local function hex(c: Color3): string
	return "#" .. c:ToHex()
end

-- A model posed by hand every frame (anchored, no welds), so it can squash, stretch and grow freely.
type Rig = { model: Model, parts: { { part: BasePart, rel: CFrame, size: Vector3 } } }

local function rig(model: Model, pivot: CFrame): Rig
	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("WeldConstraint") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			table.insert(parts, { part = d, rel = pivot:ToObjectSpace(d.CFrame), size = d.Size })
		end
	end
	return { model = model, parts = parts }
end

local function pose(r: Rig, cf: CFrame, wide: number, tall: number)
	for _, p in r.parts do
		local at = p.rel.Position
		p.part.CFrame = cf * CFrame.new(at.X * wide, at.Y * tall, at.Z * wide) * p.rel.Rotation
		-- upright parts stretch exactly; tilted ones (speckles, cracks) scale evenly
		p.part.Size = if p.rel.UpVector.Y > 0.999
			then p.size * Vector3.new(wide, tall, wide)
			else p.size * ((wide * 2 + tall) / 3)
	end
end

local function block(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = material or Enum.Material.SmoothPlastic
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Parent = parent
	return p
end

-- Loose pieces thrown outward from `at`; gravity does the rest.
local function throw(parent: Instance, at: Vector3, colors: { Color3 }, count: number, size: number, force: number)
	local rng = Random.new()
	for i = 1, count do
		local a = i / count * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local s = size * rng:NextNumber(0.5, 1.2)
		local p = block(
			parent,
			Vector3.new(s, s * 0.8, s * 0.35),
			CFrame.new(at + out * 1.2 + Vector3.new(0, rng:NextNumber(0, 2.5), 0))
				* CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0),
			colors[rng:NextInteger(1, #colors)]
		)
		p.Anchored = false
		p.AssemblyLinearVelocity = out * force * rng:NextNumber(0.5, 1)
			+ Vector3.new(0, force * rng:NextNumber(0.7, 1.3), 0)
		p.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-12, 12), rng:NextNumber(-12, 12), 0)
		Debris:AddItem(p, 1.4)
	end
end

-- Dark edges, so the eye stays on the middle.
local function vignette(screen: ScreenGui): Frame
	local holder =
		Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0, Parent = screen })
	for _, side in { { 0, 0, 0.35, 1, 0 }, { 0.65, 0, 0.35, 1, 180 }, { 0, 0, 1, 0.4, 90 }, { 0, 0.6, 1, 0.4, 270 } } do
		Ui.make("Frame", {
			Position = UDim2.fromScale(side[1], side[2]),
			Size = UDim2.fromScale(side[3], side[4]),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
			Parent = holder,
		}, {
			Ui.make("UIGradient", {
				Rotation = side[5],
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.35),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		})
	end
	return holder
end

-- Top right: which egg this is and the luck it was cast with.
local function eggCard(screen: ScreenGui, egg: any, luck: number?)
	local card = Ui.make("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0.115, 0),
		Size = UDim2.fromOffset(270, 84),
		BackgroundColor3 = Ui.colors.ink,
		BackgroundTransparency = 0.15,
		ZIndex = 3,
		Parent = screen,
	}, { Ui.corner(14), Ui.stroke(Ui.colors.ink, 3) })
	Ui.fit(card)
	local color = Color3.fromHex(egg.color)
	EggModel.new(
		color,
		{ Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(76, 76), ZIndex = 3, Parent = card }
	)
	Ui.label(`{egg.name} Egg`, {
		Position = UDim2.fromOffset(84, 8),
		Size = UDim2.new(1, -94, 0, 32),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = color,
		ZIndex = 3,
		Parent = card,
	})
	Ui.label(`🍀 {string.format("%.2f", luck or 1)}X LUCK`, {
		Position = UDim2.fromOffset(84, 44),
		Size = UDim2.new(1, -94, 0, 28),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.colors.money,
		ZIndex = 3,
		Parent = card,
	})
end

local HatchStage = {}

local function perform(result: any, eggId: string, root: BasePart, luck: number?, turn: boolean?, undo: { () -> () })
	local player = Players.LocalPlayer
	local egg = AnimalStats.egg[eggId]
	Ui.closePanel()

	local animal = result.animal
	local rarity = AnimalStats.rarity[animal.rarity]
	local rarityColor = Color3.fromHex(rarity.color)
	local shineId = animal.shine or "None"
	local shine = AnimalStats.shine[shineId]
	local shineColor = if shine.color then Color3.fromHex(shine.color) else rarityColor
	local qRank = AnimalStats.shineRank(shineId)
	local calm = Ui.calm()
	local shakeOn = not calm and (State.data == nil or State.data.settings.screenShake ~= false)

	-- the stage: an origin on the ground in front of the player, its -Z side toward the camera
	local face = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	if turn then
		face = -face
		root.CFrame = CFrame.lookAt(root.Position, root.Position + face)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {}
	for _, p in Players:GetPlayers() do
		table.insert(ignore, p.Character)
	end
	params.FilterDescendantsInstances = ignore
	local spot = root.Position + face * 7
	local hit = Workspace:Raycast(spot + Vector3.new(0, 6, 0), Vector3.new(0, -40, 0), params)
	local ground = if hit then hit.Position else spot - Vector3.new(0, 3, 0)
	local origin = CFrame.lookAt(ground, ground + face)
	local folder = Instance.new("Folder")
	folder.Name = "HatchStage"
	folder.Parent = Workspace

	local camera = Workspace.CurrentCamera
	table.insert(undo, function()
		folder:Destroy()
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
	end)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 50
	local eye = (origin * CFrame.new(-3, 4.6, -12.5)).Position
	local home = CFrame.lookAt(eye, ground + Vector3.new(0, 3.4, 0))
	local jolt = 0 -- camera shake, fades by itself

	local blur = Instance.new("DepthOfFieldEffect")
	blur.FocusDistance, blur.InFocusRadius, blur.NearIntensity, blur.FarIntensity = 12, 8, 0, 0.5
	blur.Parent = Lighting
	local dim = Instance.new("ColorCorrectionEffect")
	dim.Parent = Lighting
	table.insert(undo, function()
		blur:Destroy()
		dim:Destroy()
	end)

	local screen = Ui.screen("Reveal", 15)
	screen.IgnoreGuiInset = true
	local hidden: { ScreenGui } = {} -- every other screen steps aside, toasts and cast buttons included
	table.insert(undo, function()
		screen:Destroy()
		for _, g in hidden do
			g.Enabled = true
		end
	end)
	for _, g in player.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g ~= screen and g.Enabled then
			g.Enabled = false
			table.insert(hidden, g)
		end
	end
	local edges = vignette(screen)
	edges.Visible = false
	eggCard(screen, egg, luck)
	local hint = Fx.letterbox(screen, calm)
	hint.Text = Ui.prompt("click to skip", "A to skip", "tap to skip")
	local title = Ui.label("", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.175),
		Size = UDim2.fromScale(0.56, 0.1),
		RichText = true,
		ZIndex = 4,
		Parent = screen,
	})
	local titleScale = Ui.make("UIScale", { Parent = title })
	local under = Ui.label("", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.25),
		Size = UDim2.fromScale(0.5, 0.05),
		RichText = true,
		ZIndex = 4,
		Parent = screen,
	})
	local function caption(text: string, color: Color3, small: string, punch: number)
		title.Text, title.TextColor3, under.Text = text, color, small
		if not calm then
			titleScale.Scale = punch
			Fx.tween(titleScale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end
	local function flash(color: Color3, seconds: number)
		if calm then
			return
		end
		local f = Ui.make("Frame", {
			BackgroundColor3 = color,
			BackgroundTransparency = 0.45, -- a tint, not a solid wall of color
			Size = UDim2.fromScale(1, 1),
			ZIndex = 5,
			Parent = screen,
		})
		Fx.tween(f, seconds, { BackgroundTransparency = 1 })
		Debris:AddItem(f, seconds)
	end
	local function middle(): UDim2
		local p = camera:WorldToViewportPoint(ground + Vector3.new(0, 3, 0))
		return UDim2.fromOffset(p.X, p.Y)
	end

	-- the big hit shared by every rank-up: text slams in, flash, ring, sparks, shake; stronger per step
	local function burst(text: string, color: Color3, small: string, step: number)
		caption(text, color, small, 1.5 + step * 0.12)
		Sfx.play("tick", 1 + step * 0.16)
		Sfx.play("pop", 0.9 + step * 0.08)
		if step >= 3 then
			Sfx.play("boom", 0.9 + step * 0.06)
		end
		jolt = if shakeOn then 0.08 + step * 0.07 else 0
		flash(color, 0.2 + step * 0.04)
		if not calm then
			Fx.shockwave(screen, middle(), color, 600 + step * 130)
			Fx.sparks(screen, middle(), color, 10 + step * 6, 240 + step * 40)
			if step >= 3 then
				task.delay(0.12, function()
					if screen.Parent then
						Fx.shockwave(screen, middle(), WHITE, 500 + step * 130)
					end
				end)
			end
		end
	end

	-- one tap skips to the result, the next one closes it. Fast Reveal (game pass + setting) starts skipped.
	local skipped = State.data ~= nil
		and State.data.settings.skipHatch == true
		and player:GetAttribute("FastReveal") == true
	local openedAt = os.clock()
	local landedAt: number? = nil
	local closed = false
	local function press()
		if landedAt then
			closed = closed or os.clock() - landedAt > 0.35
		elseif os.clock() - openedAt > 0.3 then -- a stray tap from the dive doesn't count
			skipped = true
		end
	end
	Ui.make("TextButton", {
		BackgroundTransparency = 1,
		Text = "",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 10,
		Parent = screen,
	}).Activated
		:Connect(press)
	local conns = {
		UserInputService.InputBegan:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.ButtonA then
				press()
			end
		end),
		RunService.RenderStepped:Connect(function(dt)
			jolt *= math.exp(-9 * dt)
			local t = os.clock() * 40
			camera.CFrame = home * CFrame.new(math.sin(t) * jolt, math.cos(t * 1.3) * jolt, 0)
		end),
	}
	table.insert(undo, function()
		closed = true
		for _, c in conns do
			c:Disconnect()
		end
	end)
	-- calls step(0..1) every frame for `seconds`; a skip jumps straight to step(1)
	local function run(seconds: number, step: (number) -> ())
		local t0 = os.clock()
		while not skipped do
			local k = (os.clock() - t0) / seconds
			if k >= 1 then
				break
			end
			step(k)
			RunService.RenderStepped:Wait()
		end
		step(1)
	end

	-- the animals, built a few per frame while the egg is busy
	local function build(id: string, mutation: string?): (Rig, Highlight, number)
		local model = AnimalBuilder.build(id, 1, mutation)
		local box, size = model:GetBoundingBox()
		local r = rig(model, box)
		local dark = Instance.new("Highlight")
		dark.FillColor = Color3.new(0, 0, 0)
		dark.FillTransparency = 0
		dark.OutlineColor = WHITE
		dark.OutlineTransparency = 0.3
		dark.DepthMode = Enum.HighlightDepthMode.Occluded
		dark.Parent = model
		return r, dark, FISH_SIZE / math.max(size.X, size.Y, size.Z)
	end
	local others = {}
	for id in egg.species do
		local r = AnimalStats.speciesRarity[id]
		if id ~= animal.species and r ~= "Secret" then
			table.insert(others, { id = id, order = AnimalStats.rarity[r].order })
		end
	end
	local fish, dark, fit = build(animal.species, animal.mutation)
	fit *= math.clamp(AnimalStats.size[animal.size].scale ^ 0.4, 0.8, 1.3)
	local extras: { [string]: { any } } = {}
	task.spawn(function()
		for _, o in others do
			task.wait()
			if skipped or closed then
				return
			end
			extras[o.id] = { build(o.id) }
		end
	end)
	local tierChance, tierCount = {}, {}
	for _, c in Genetics.chances(Genetics.rarityEntries(Rarities, egg.rarityWeights, luck or 1)) do
		tierChance[c.id] = c.chance
	end
	for id in egg.species do
		local r = AnimalStats.speciesRarity[id]
		tierCount[r] = (tierCount[r] or 0) + 1
	end
	local function speciesLine(id: string, punch: number)
		local r = AnimalStats.speciesRarity[id]
		local color = Color3.fromHex(AnimalStats.rarity[r].color)
		local chance = (tierChance[r] or 0) / tierCount[r]
		local odds = if chance > 0 then oneInText(1 / chance) else ""
		caption(r:upper(), color, (odds:gsub("in (.+)", `in <font color="{hex(color)}">%1</font>`)), punch)
	end

	-- 1. the egg drops in and slams into the ground
	local eggColor = Color3.fromHex(egg.color)
	if not skipped then
		local lure = EggModel.new(eggColor, {})
		local shell = lure.model
		shell.Parent = folder
		lure.holder:Destroy()
		lure:veins(Color3.fromHex("#E9FFF4"))
		lure:idle(0, 0, true)
		local eggRig = rig(shell, shell:GetPivot() * CFrame.new(0, -1, 0)) -- posed from its bottom
		local eggAt = CFrame.new(0, 0.35, 0)
		local grow = 1 -- the egg gets bigger with every tier
		local function setEgg(y: number, tall: number, lean: number, spin: number?)
			pose(
				eggRig,
				origin * eggAt * CFrame.new(0, y, 0) * CFrame.Angles(0, spin or 0, lean),
				EGG_SCALE * grow / math.sqrt(tall),
				EGG_SCALE * grow * tall
			)
			if lure.quality == "Prismatic" then
				local hue = (os.clock() * 0.5) % 1
				lure.color = Color3.fromHSV(hue, 0.55, 1)
				for _, shellPart in lure.shell do
					shellPart.Color = lure.color
				end
			end
		end
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = eggColor, 16, 0
		light.Parent = lure.shell[1]
		-- light rays behind the egg, stronger with every crack
		local board = Ui.make("BillboardGui", {
			Size = UDim2.fromScale(15, 15),
			StudsOffsetWorldSpace = Vector3.new(0, 2, 0),
			LightInfluence = 0,
			Adornee = lure.shell[1],
			Parent = folder,
		})
		local glow = Ui.make("CanvasGroup", {
			BackgroundTransparency = 1,
			GroupTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Parent = board,
		})
		local spokes = Fx.rays(glow, eggColor:Lerp(WHITE, 0.6), UDim2.fromScale(0.5, 0.5), 600)

		run(CFG.slam, function(k)
			setEgg(24 * (1 - k * k), 1.15, 0)
		end)
		if not skipped then
			Sfx.play("boom", 1.3)
			jolt = if shakeOn then 0.5 else 0
			flash(WHITE, 0.25)
			if not calm then
				Fx.shockwave(screen, middle(), WHITE, 900)
				throw(folder, ground, { Color3.fromHex("#B98A5A"), Color3.fromHex("#8A8F99") }, 12, 0.6, 22)
			end
		end
		-- nest of sand and coral chunks, and dark cracks in the ground around it
		local rng = Random.new(11)
		for i = 1, 16 do
			local a = i / 16 * math.pi * 2
			block(
				folder,
				Vector3.new(1.1, 0.55, 0.6),
				origin
					* CFrame.Angles(0, a, 0)
					* CFrame.new(0, 0.25 + rng:NextNumber(-0.1, 0.2), 1.75)
					* CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.3, 0.3)),
				if i % 3 == 0
					then eggColor:Lerp(WHITE, 0.2)
					else Color3.fromHex("#E2C08A"):Lerp(WHITE, rng:NextNumber(0, 0.25))
			).Name =
				"Nest"
		end
		for i = 1, 9 do
			local long = rng:NextNumber(1.6, 3)
			block(
				folder,
				Vector3.new(0.14, 0.04, long),
				origin
					* CFrame.Angles(0, i / 9 * math.pi * 2 + rng:NextNumber(-0.2, 0.2), 0)
					* CFrame.new(0, 0.03, 1.8 + long / 2),
				Ui.colors.ink
			)
		end

		-- 2. bounces: cracks spread, light pours out
		local power = 0 -- 0..1, drives the glow behind and inside the egg
		local function bounce(i: number)
			if not skipped then
				Sfx.play("tick", 0.6 + i * 0.1)
			end
			local lean = (if i % 2 == 0 then 1 else -1) * 0.1
			local from = power
			run(CFG.bounce, function(k)
				local wave = math.sin(k * math.pi * 2) * (1 - k * 0.4)
				setEgg(
					if calm then 0 else math.max(0, -wave) * 0.7,
					if calm then 1 else 1 - wave * 0.24,
					if calm then 0 else lean * wave
				)
				power = math.min(1, from + k * 0.2)
				glow.GroupTransparency = 1 - power * 0.8
				light.Brightness = power * 2
				spokes.Rotation = os.clock() * 40
			end)
		end
		for i = 1, CFG.bounces - 1 do
			lure:crack(i / CFG.bounces * 0.7)
			bounce(i)
		end

		-- 3. the egg ranks up: for every quality tier it reached it crouches, then explodes upward in that tier's
		-- look, spins and slams back down, bigger each time. Real server result: it stops at the rolled tier.
		for step = 1, qRank do
			if skipped then
				break
			end
			local tier = TIERS[step + 1]
			local color = Color3.fromHex(tier.color :: string)
			local fired, landed = false, false
			run(CFG.climb, function(k)
				if k < 0.25 then -- crouch and tremble
					local c = k / 0.25
					setEgg(0, if calm then 1 else 1 - 0.3 * c, if calm then 0 else math.sin(os.clock() * 70) * 0.05 * c)
					return
				end
				if not fired then
					fired = true
					grow = 1 + step * 0.05
					lure:setQuality(tier.id)
					light.Color = color
					power = math.min(1, 0.45 + step * 0.08)
					glow.GroupTransparency = 1 - power * 0.8
					light.Brightness = 1.2 + step * 0.15 -- more burns the egg out to white
					spokes:Destroy()
					spokes = Fx.rays(glow, color:Lerp(WHITE, 0.35), UDim2.fromScale(0.5, 0.5), 600)
					if not skipped then
						burst(
							`{tier.name:upper()}!`,
							color,
							`×{tier.incomeMult} coins  •  {oneInText(tier.oneIn)}`,
							step
						)
						throw(
							folder,
							ground + Vector3.new(0, 1, 0),
							{ color, WHITE },
							if calm then 0 else 6 + step * 3,
							0.5,
							20 + step * 2
						)
					end
				end
				local air = math.min(1, (k - 0.25) / 0.5)
				if air >= 1 and not landed then
					landed = true
					if not skipped then
						Sfx.play("pop", 0.7)
						jolt = if shakeOn then 0.12 + step * 0.04 else 0
					end
				end
				local settle = math.max(0, (k - 0.75) / 0.25)
				setEgg(
					if calm then 0 else math.sin(air * math.pi) * (1.1 + step * 0.15),
					if calm
						then 1
						elseif landed then 1 - 0.22 * math.sin(settle * math.pi)
						else 1 + 0.2 * math.sin(air * math.pi),
					0,
					if calm then 0 else (1 - (1 - air) ^ 2) * math.pi * 2
				)
				spokes.Rotation = os.clock() * (40 + step * 20)
			end)
		end
		lure:crack(1)
		bounce(CFG.bounces)

		-- 4. only now the shell blows apart
		if not skipped then
			local shards = { lure.color, lure.color, lure.color:Lerp(WHITE, 0.5) }
			throw(folder, ground + Vector3.new(0, 1.5, 0), shards, if calm then 8 else 30, 1.1, 30)
			Sfx.play("pop", 1)
			Sfx.play("boom", 1)
			jolt = if shakeOn then 0.35 else 0
			flash(lure.color:Lerp(WHITE, 0.6), 0.5)
			if not calm then
				Fx.shockwave(screen, middle(), lure.color, 1000)
			end
		end
		shell:Destroy()
		board:Destroy()
		for _, c in folder:GetChildren() do
			if c.Name == "Nest" then
				c:Destroy()
			end
		end
	end

	-- 5. silhouettes flip past, slower and slower, and stop on the real one
	local function setFish(r: Rig, scale: number, yaw: number)
		local bob = if calm then 0 else math.sin(os.clock() * 2.2) * 0.12
		pose(r, origin * CFrame.new(0, 3 + bob, 0) * CFrame.Angles(0, yaw, 0), scale, scale)
	end
	local function popIn(k: number): number -- 0.55 -> 1.08 -> 1
		return if calm then 1 else 1 - 0.45 * (1 - k) ^ 2 + 0.1 * math.sin(k * math.pi)
	end
	edges.Visible = true
	Fx.tween(dim, 0.25, { Brightness = -0.12 })
	if not calm then
		local last = nil
		for i, seconds in CFG.flips do
			if skipped then
				break
			end
			local pool = {}
			for _, o in others do
				if extras[o.id] and o.id ~= last and (i < #CFG.flips or o.order <= rarity.order) then
					table.insert(pool, o.id)
				end
			end
			if #pool > 0 then
				last = pool[math.random(#pool)]
				local extra = extras[last]
				speciesLine(last, 1.25)
				Sfx.play("tick", 0.9 + i * 0.05)
				extra[1].model.Parent = folder
				run(seconds, function(k)
					setFish(extra[1], extra[3] * popIn(math.min(1, k * 2)), FISH_YAW)
				end)
				extra[1].model.Parent = nil
			end
		end
	end
	for _, extra in extras do
		extra[1].model:Destroy()
	end

	-- 6. the real one: it lunges, spins once and its color comes in
	local lights = {}
	for _, d in fish.model:GetDescendants() do
		if d:IsA("Light") then
			d.Enabled = false
			table.insert(lights, d)
		end
	end
	fish.model.Parent = folder
	if not skipped then
		speciesLine(animal.species, 1.5)
		Sfx.play("pop", 0.9)
	end
	run(CFG.color, function(k)
		local e = 1 - (1 - k) ^ 3
		dark.FillTransparency = math.clamp(k * 2 - 0.5, 0, 1)
		dark.OutlineTransparency = 0.3 + 0.7 * k
		setFish(
			fish,
			fit * (if calm then 1 else 1 + 0.35 * math.sin(e * math.pi)),
			FISH_YAW + (if calm then 0 else e * math.pi * 2)
		)
	end)
	dark:Destroy()
	AnimalBuilder.applyShine(fish.model, shineId)
	for _, l in lights do
		l.Enabled = true
	end
	Fx.tween(dim, 0.3, { Brightness = 0 })
	local pulse = 1 -- a short jump in size
	local idle = RunService.RenderStepped:Connect(function(dt)
		pulse += (1 - pulse) * math.min(1, dt * 7)
		setFish(fish, fit * pulse, FISH_YAW + (if calm then 0 else math.sin(os.clock() * 1.1) * 0.35))
	end)
	table.insert(conns, idle)

	-- 7. what else is special about it: size and mutation (the quality already showed on the egg)
	local special: { { text: string, color: Color3 } } = {}
	if shineId ~= "None" then
		table.insert(special, { text = shine.name, color = shineColor })
	end
	local extra = {}
	if animal.size ~= "Normal" then
		table.insert(special, { text = animal.size, color = Color3.fromHex("#8FE9FF") })
		table.insert(extra, animal.size:upper())
	end
	if animal.mutation ~= "None" then
		table.insert(special, { text = animal.mutation, color = Ui.colors.orange })
		table.insert(extra, animal.mutation:upper())
	end
	if #extra > 0 and not skipped then
		burst(table.concat(extra, " ") .. "!", special[#special].color, "", 1)
		pulse = if calm then 1 else 1.2
		run(CFG.special, function() end)
	end

	-- 8. the name fills in letter by letter (blanks first), in a random order
	local letters: { { ch: string, color: Color3, at: number } } = {}
	local function add(word: string, color: Color3)
		for ch in word:gmatch(".") do
			table.insert(letters, { ch = ch, color = color, at = math.random() * 0.95 })
		end
	end
	for _, s in special do
		add(s.text:upper() .. " ", s.color)
	end
	add(AnimalStats.name(animal), WHITE)
	under.Text, title.TextColor3 = "", WHITE
	local shownBefore = -1
	run(if calm then 0 else CFG.name, function(k)
		local out, shown = {}, 0
		for _, l in letters do
			local on = l.ch == " " or k >= l.at
			shown += if on then 1 else 0
			table.insert(out, `<font color="{hex(l.color)}">{if on then l.ch else "_"}</font>`)
		end
		if shown ~= shownBefore then
			shownBefore = shown
			title.Text = table.concat(out)
			if not skipped then
				Sfx.play("tick", 1.4)
			end
		end
	end)

	-- 9. it's yours: burst and a light pillar in the rarity color
	landedAt = os.clock()
	under.Text = `<font color="{hex(rarityColor)}">{animal.rarity:upper()}</font>`
	local function line(text: string, y: number, h: number, color: Color3)
		Ui.label(text, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, y),
			Size = UDim2.fromScale(0.5, h),
			TextColor3 = color,
			ZIndex = 4,
			Parent = screen,
		})
	end
	if result.newDiscovery then
		line("📖 NEW IN INDEX!", 0.305, 0.045, Color3.fromHex("#7CFFB0"))
	end
	line(`+{NumberFormat.short(AnimalStats.income(animal))}/s`, 0.79, 0.07, Ui.colors.money)
	if result.oneIn and result.oneIn > 1 then
		line(`1 in {NumberFormat.short(result.oneIn)}`, 0.845, 0.04, Ui.colors.muted)
	end
	hint.Text = Ui.prompt("CLICK TO CONTINUE", "PRESS A TO CONTINUE", "TAP TO CONTINUE")
	-- light pillar: two beams that fade out toward the sky
	local base = block(folder, Vector3.one, CFrame.new(ground), rarityColor)
	base.Transparency = 1
	local low, high = Instance.new("Attachment"), Instance.new("Attachment")
	high.Position = Vector3.new(0, 16, 0)
	low.Parent, high.Parent = base, base
	for _, width in { 2.5, 6 } do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = low, high
		beam.Width0, beam.Width1 = width, width * 1.3
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(rarityColor:Lerp(WHITE, 0.3))
		beam.Transparency = NumberSequence.new(0.72, 1)
		beam.Parent = base
	end
	local shineLight = Instance.new("PointLight")
	shineLight.Color, shineLight.Range, shineLight.Brightness = rarityColor, 18, 2
	shineLight.Parent = base
	Sfx.play("pop", 1.1)
	if rarity.order >= 4 or qRank >= 3 then
		Sfx.play("boom", 1)
	end
	jolt = if shakeOn then 0.08 * rarity.order else 0
	if not calm then
		titleScale.Scale = 1.3
		Fx.tween(titleScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		Fx.shockwave(screen, middle(), rarityColor, 1100)
		Fx.sparks(screen, middle(), rarityColor, 14 + rarity.order * 4, 260 + rarity.order * 30)
		if rarity.order >= 3 then
			Fx.confetti(screen, rarityColor)
		end
	end
	while not closed and os.clock() - landedAt < CFG.hold do
		task.wait()
	end
end

-- result: the server's { animal, oneIn, newDiscovery }. turn: the player spins round first, so the stage is
-- behind them (on the dock, not over the water). Yields until the reveal is over, then runs onClose.
function HatchStage.play(result: any, eggId: string, luck: number?, turn: boolean?, onClose: (() -> ())?)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and AnimalStats.egg[eggId] then
		-- whatever happens on stage, the camera and the screens come back
		local undo: { () -> () } = {}
		local ok, err = xpcall(perform, debug.traceback, result, eggId, root, luck, turn, undo)
		for _, step in undo do
			step()
		end
		if not ok then
			warn(`[HatchStage] {err}`)
		end
	end
	if onClose then
		onClose()
	end
end

return HatchStage
