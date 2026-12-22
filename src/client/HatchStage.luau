--!strict
-- The hatch of one catch, staged on the fishing dock with the lake behind it. First the luck roll (LuckRoll): your lures
-- flip, then your other luck, multiplied up to a total. Then the egg bursts out of the planks in a star of light with its odds
-- over it (server numbers, result.climb), higher for a rarer fish. The fish's tag climbs once, a new color per tag: GOOD,
-- GREAT, SUPER, ... up to the tag it really has (Config/Grades), so no color shows twice. Shiny or better, a mutation
-- and a size that is not Normal pop as extras under the tag. Each stage the egg trembles and swells, pops, spins, gets
-- larger, the camera moves in and the number counts up. A held tremble runs it to the full odds, then the egg bursts and
-- the fish jumps out.
-- The rarity of the fish is not announced: you picked the fish, so you know it.
-- Everything here is local; the server result is already final.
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
local LuckWords = require(ReplicatedStorage.Shared.Config.LuckWords)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local AnimalBuilder = require(ReplicatedStorage.Shared.Visual.AnimalBuilder)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local Cover = require(script.Parent.Cover)
local Toasts = require(script.Parent.Toasts)
local EggModel = require(script.Parent.EggModel)
local Christmas = require(ReplicatedStorage.Shared.Config.Christmas)
local Fx = require(script.Parent.RevealFx)
local LuckRoll = require(script.Parent.LuckRoll)
local LureTile = require(script.Parent.LureTile)

local CFG = Economy.reveal
local FISH_SIZE = 6.4 -- studs, longest side: every species fills the shot the same
local FISH_YAW = 1.1 -- resting angle: three-quarter view
local EGG_SCALE = 1.75 -- the egg model is 2.75 tall
local WHITE = Color3.new(1, 1, 1)
-- on the dock's planks (WorldService buildDock), in front of where you cast; -Z is toward the camera
local STAGE = CFrame.lookAlong(Vector3.new(0, 1, -63), Vector3.zAxis)

-- by rarity order; Common and Uncommon share one, Rare and Epic too
local REVEAL_SOUND = {
	"reveal_common",
	"reveal_common",
	"reveal_rare",
	"reveal_rare",
	"reveal_legendary",
	"reveal_mythic",
	"reveal_secret",
	"reveal_secret", -- Divine
}

-- Christmas Egg: snow and gold instead of the usual colors
local XMAS_GOLD = Color3.fromHex("#FFD23F")
local XMAS_BITS = { WHITE, XMAS_GOLD, Color3.fromHex("#E8313A"), Color3.fromHex("#1E9E4A") }
local XMAS_SNOW = { WHITE, Color3.fromHex("#DDF4FF"), XMAS_GOLD }
local XMAS_STICKERS = { "❄️", "⭐", "✨", "🎄" }

-- Chance of a Christmas Egg animal in %, and its place from the most common (1) to the rarest (6).
local function christmasChance(species: string): (number, number)
	for i, e in Christmas.egg.animals do
		if e.species == species then
			return e.chance, i
		end
	end
	return 100, 1
end

local function oneInText(n: number): string
	return `1 in {NumberFormat.odds(n)}`
end

local function hex(c: Color3): string
	return "#" .. c:ToHex()
end

-- A model posed by hand every frame (anchored, no welds), so it can squash, stretch and grow freely.
-- wide, tall: the stretch its Size was last written for.
type RigPart = { part: BasePart, rel: CFrame, size: Vector3, wide: number?, tall: number? }
type Rig = { model: Model, scale: number, parts: { RigPart } }

local function rig(model: Model, pivot: CFrame): Rig
	local parts: { RigPart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("WeldConstraint") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			table.insert(parts, { part = d, rel = pivot:ToObjectSpace(d.CFrame), size = d.Size })
		end
	end
	return { model = model, scale = model:GetScale(), parts = parts }
end

-- For the animals: setting Size on a mesh with bones leaves the bones behind, scaling the model does not.
local function show(r: Rig, cf: CFrame, scale: number)
	r.model:ScaleTo(r.scale * math.max(scale, 0.01))
	r.model:PivotTo(cf)
end

-- lid + open: these parts are moved on by `open` (world space). One bulk move, and Size only when the stretch changed: an egg
-- has up to 185 parts and is posed every frame.
local function pose(r: Rig, cf: CFrame, wide: number, tall: number, lid: { [BasePart]: boolean }, open: CFrame?)
	local parts, frames = {}, {}
	for _, p in r.parts do
		if p.part.Parent == nil then
			continue
		end
		local at = p.rel.Position
		local to = cf * CFrame.new(at.X * wide, at.Y * tall, at.Z * wide) * p.rel.Rotation
		table.insert(parts, p.part)
		table.insert(frames, if open and lid[p.part] then open * to else to)
		if p.wide ~= wide or p.tall ~= tall then
			p.wide, p.tall = wide, tall
			-- upright parts stretch exactly; tilted ones (speckles, cracks) scale evenly
			p.part.Size = if p.rel.UpVector.Y > 0.999
				then p.size * Vector3.new(wide, tall, wide)
				else p.size * ((wide * 2 + tall) / 3)
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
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
	count = Fx.few(count)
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

local tickedAt = 0 -- os.clock() of the last count tick: at most 14 a second

local HatchStage = {}
local playing = 0

local function perform(result: any, undo: { () -> () })
	local player = Players.LocalPlayer
	Ui.closePanel()

	local animal = result.animal
	local rarity = AnimalStats.rarity[animal.rarity]
	local rarityColor = Color3.fromHex(rarity.color)
	local shineId = animal.shine or "None"
	local shine = AnimalStats.shine[shineId]
	local shineColor = if shine.color then Color3.fromHex(shine.color) else rarityColor
	local gradeRank = AnimalStats.gradeRank(animal.grade)
	local calm = Ui.calm()
	-- A Christmas Egg: its exact chance in % (its odds round badly to "1 in X"), and a finish as big as its animal is
	-- rare. The seconds stay those of any other catch (Progress.revealSeconds).
	local xmas = result.christmasEgg == true
	local chance, power = 0, rarity.order -- power: how loud the finish is
	if xmas then
		chance, power = christmasChance(animal.species)
		power += 1
	end
	local stickerSet = if xmas then XMAS_STICKERS else nil
	-- the stages, in order; `odds` = the number each one counts up to
	type Stage = {
		name: string,
		color: Color3,
		quality: string?,
		extra: boolean?, -- shown under the tag, not instead of it
		recolor: boolean?, -- the egg takes the color
		grow: number,
		seconds: number,
		odds: number,
	}
	local steps: { Stage } = {}
	for i = 1, gradeRank do
		local g = AnimalStats.grades[i]
		table.insert(steps, {
			name = if xmas then "MERRY CHRISTMAS" else g.id:upper(), -- its animals all have the plain tag
			color = if xmas then XMAS_GOLD else Color3.fromHex(g.color),
			recolor = true,
			grow = 0.09,
			seconds = if i == gradeRank then CFG.climb else CFG.charge, -- the real tag gets its moment
			odds = 1,
		})
	end
	if shineId ~= "None" then
		table.insert(steps, {
			name = shine.name:upper(),
			color = shineColor,
			quality = shineId, -- the egg takes its look
			extra = true,
			grow = 0.1,
			seconds = CFG.climb,
			odds = 1,
		})
	end
	if animal.mutation ~= "None" then
		table.insert(steps, {
			name = animal.mutation:upper(),
			color = Color3.fromHex(AnimalStats.mutation[animal.mutation].color),
			extra = true,
			grow = 0.08,
			seconds = CFG.climb,
			odds = 1,
		})
	end
	if animal.size ~= "Normal" then
		table.insert(steps, {
			name = animal.size:upper(),
			color = Color3.fromHex("#8FE9FF"),
			extra = true,
			grow = (AnimalStats.size[animal.size].scale - 1) * 0.35, -- a Tiny one shrinks the egg
			seconds = CFG.climb,
			odds = 1,
		})
	end
	-- the number over the egg: the server's own list, the odds at x1 luck (HatchService oddsClimb). It starts at 1 and
	-- grows with every bounce: held back a little on the tags and the cracks (HOLD), exactly finalOdds before the burst.
	local finalOdds: number? = if xmas then 100 / chance else result.oneIn -- nil for a gift: no odds to show
	-- the odds times the luck total: a score, never called odds (Progress.luckScore)
	local score, luckTotal = Progress.luckScore(result)
	local climb: { number } = if xmas then {} else result.climb or {}
	local HOLD = 0.6
	for i, step in steps do
		step.odds = (climb[i + 1] or 1) ^ HOLD
	end
	local shakeOn = not calm and (State.data == nil or State.data.settings.screenShake ~= false)

	local origin, ground = STAGE, STAGE.Position
	local folder = Instance.new("Folder")
	folder.Name = "HatchStage"
	folder.Parent = Workspace

	-- on the dock the player turns round to watch the egg
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and root.Position.Y > ground.Y and (root.Position - ground).Magnitude < 20 then
		root.CFrame = CFrame.lookAlong(root.Position, origin.LookVector)
	end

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
	-- the camera moves in with every stage while the egg grows; it only drifts, never shakes
	local back, backGoal = 1.36, 1.36
	local aim, aimGoal = 3.4, 3.4 -- studs over the planks
	local eggTall = 2.75 -- studs with its ears, horns or hat, set when the egg is made
	local function frameEgg(size: number, step: number)
		local top = eggTall * EGG_SCALE * size + 2.1 -- the crown and the number on it
		local fill = math.min(0.66, 0.42 + 0.042 * step) -- share of the screen height, between the luck text and the bottom bar
		backGoal = top / (fill * 2 * math.tan(math.rad(25))) / 12.9
		aimGoal = top / 2 + 0.055 * top / fill -- a little below the middle: the luck text stands over the number
	end
	frameEgg(1, 0)
	local pop, popShown = 0, 0 -- camera pop: a fast zoom in (degrees) that eases back out. Never sideways

	local drift = 0

	local blur = Instance.new("DepthOfFieldEffect")
	blur.FocusDistance, blur.InFocusRadius, blur.NearIntensity, blur.FarIntensity = 12, 8, 0, 0.5
	blur.Parent = Lighting
	table.insert(undo, function()
		blur:Destroy()
	end)

	-- candy colors for the whole scene; every pop makes them jump
	local mood = Instance.new("ColorCorrectionEffect")
	mood.Saturation = if calm then 0 else 0.2
	mood.Parent = Lighting
	table.insert(undo, function()
		mood:Destroy()
	end)
	local function punch(color: Color3)
		if calm then
			return
		end
		mood.Saturation, mood.Contrast, mood.TintColor = 0.8, 0.25, WHITE:Lerp(color, 0.25)
		Fx.tween(mood, 0.4, { Saturation = 0.2, Contrast = 0, TintColor = WHITE })
	end

	local screen = Ui.screen("Reveal", 15)
	screen.ScreenInsets = Enum.ScreenInsets.None
	local hidden: { ScreenGui } = {} -- every other screen steps aside, toasts and cast buttons included
	table.insert(undo, function()
		screen:Destroy()
		for _, g in hidden do
			g.Enabled = true
		end
	end)
	for _, g in player.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g ~= screen and g ~= Cover.gui and g.Enabled then
			g.Enabled = false
			table.insert(hidden, g)
		end
	end
	local edges = vignette(screen)
	edges.Visible = false
	local hint = Fx.letterbox(screen, calm)
	local canSkip = player:GetAttribute("FastReveal") == true -- the Fast Reveal pass: nobody else can skip (user call)
	hint.Text = if canSkip then Ui.prompt("click to skip", "A to skip", "tap to skip") else ""
	local title = Ui.label("", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.2, 18), -- +18 px: clear of the Roblox top bar on phones (edge-to-edge gui)
		Size = UDim2.fromScale(0.56, 0.1),
		RichText = true,
		ZIndex = 4,
		Parent = screen,
	})
	local titleScale = Ui.make("UIScale", { Parent = title })
	local under = Ui.label("", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.27, 18),
		Size = UDim2.fromScale(0.5, 0.05),
		RichText = true,
		ZIndex = 4,
		Parent = screen,
	})
	local function flash(color: Color3, seconds: number, solid: number?)
		if calm then
			return
		end
		local f = Ui.make("Frame", {
			BackgroundColor3 = color,
			BackgroundTransparency = solid or 0.45, -- a tint, not a solid wall of color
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

	-- a light band that keeps sweeping over the stage words, like polished metal
	local bands: { UIGradient } = {}
	local function shimmer(label: TextLabel, color: Color3)
		label.TextColor3 = WHITE
		local g = label:FindFirstChildOfClass("UIGradient") or Ui.make("UIGradient", { Rotation = 20, Parent = label })
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, color),
			ColorSequenceKeypoint.new(0.4, color),
			ColorSequenceKeypoint.new(0.5, color:Lerp(WHITE, 0.85)),
			ColorSequenceKeypoint.new(0.6, color),
			ColorSequenceKeypoint.new(1, color),
		})
		if not table.find(bands, g) then
			table.insert(bands, g)
		end
	end
	-- the tier's name: slams in big at the bottom, then stays there small
	local tierWord = Ui.label("", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.81),
		Size = UDim2.fromScale(0.5, 0.09),
		ZIndex = 6,
		Parent = screen,
	})
	local wordScale = Ui.make("UIScale", { Parent = tierWord })
	-- the extras ("GOLDEN HUGE"), smaller, right under it
	local extraWord = Ui.label("", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.875),
		Size = UDim2.fromScale(0.5, 0.05),
		ZIndex = 6,
		Parent = screen,
	})
	local extraScale = Ui.make("UIScale", { Parent = extraWord })
	-- and once more beside the egg, left and right in turn
	local function shout(text: string, color: Color3, step: number)
		local side = if step % 2 == 0 then -1 else 1
		local l = Ui.label(text, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + side * 0.27, 0.5),
			Size = UDim2.fromScale(0.32, 0.12),
			Rotation = side * -7,
			ZIndex = 6,
			Parent = screen,
		})
		shimmer(l, color)
		local s = Ui.make("UIScale", { Scale = 0.3, Parent = l })
		Fx.tween(s, 0.1, { Scale = 1.4 })
		task.delay(0.1, function()
			Fx.tween(s, 0.2, { Scale = 1 })
		end)
		task.delay(0.85, function()
			Fx.tween(s, 0.2, { Scale = 0 })
		end)
		Debris:AddItem(l, 1.1)
	end
	-- the rarest tiers: a white cross cuts the screen
	local function cross()
		for _, size in { UDim2.new(1, 0, 0, 34), UDim2.new(0, 34, 1, 0) } do
			local bar = Ui.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = size,
				BackgroundColor3 = WHITE,
				BorderSizePixel = 0,
				ZIndex = 5,
				Parent = screen,
			})
			local thin = if size.X.Scale == 1 then UDim2.fromScale(1, 0) else UDim2.fromScale(0, 1)
			Fx.tween(bar, 0.45, { Size = thin })
			Debris:AddItem(bar, 0.5)
		end
	end

	-- the big hit shared by every rank-up: text slams in, flash, ring, sparks, camera pop; stronger per step
	local function burst(text: string, color: Color3, step: number, extra: boolean?)
		local word, scale = tierWord, wordScale
		if extra then
			word, scale = extraWord, extraScale
			word.Text = if word.Text == "" then text else `{word.Text} {text}`
		elseif text ~= "" then
			word.Text = text
		end
		shimmer(word, color)
		Sfx.play("egg_rankup", 0.9 + step * 0.08)
		pop = if shakeOn then 6 + step * 0.7 else 0
		flash(color, 0.25 + step * 0.04)
		if not calm then
			if text ~= "" then
				word.Rotation = if step % 2 == 0 then 9 else -9
				Fx.tween(word, 0.45, { Rotation = 0 }, Enum.EasingStyle.Elastic)
				scale.Scale = 1.7 + step * 0.08 -- big, snaps small, springs back
				task.delay(0.08, function()
					Fx.tween(scale, 0.08, { Scale = 0.35 })
					task.wait(0.08)
					Fx.tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
				end)
				shout(`{text}!`, color, step)
			end
			Fx.shockwave(screen, middle(), color, 600 + step * 130)
			Fx.sparks(screen, middle(), color, 10 + step * 6, 240 + step * 40)
			if step >= 5 then
				cross()
			end
		end
	end

	-- Fast Reveal owners: one tap skips to the result, or it starts skipped (setting). A tap on the result closes it for all.
	local skipped = canSkip and State.data ~= nil and State.data.settings.skipHatch == true
	local openedAt = os.clock()
	local landedAt: number? = nil
	local closed = false
	local selling = false -- a SELL waits for the server: taps don't close the stage meanwhile
	local function press()
		if landedAt then
			closed = closed or (os.clock() - landedAt > 0.35 and not selling)
		elseif canSkip and os.clock() - openedAt > 0.8 then -- a stray tap from the dive doesn't count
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
	type Dive = { at: Vector2, k: number }
	local luckFrame: ((number, boolean, Dive?) -> ())? = nil -- keeps the docked luck total hopping
	local dive: Dive? = nil -- the luck total on its way into the odds number
	local named = false -- the name card is on
	local conns = {
		UserInputService.InputBegan:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.ButtonA then
				press()
			end
		end),
		RunService.RenderStepped:Connect(function(dt)
			pop *= math.exp(-6 * dt)
			popShown += (pop - popShown) * (1 - math.exp(-40 * dt))
			local ease = 1 - math.exp(-5 * dt)
			back += (backGoal - back) * ease
			aim += (aimGoal - aim) * ease
			if luckFrame then
				luckFrame(os.clock(), named, dive)
			end
			drift += if calm then 0 else dt * 0.035 -- a slow walk around the egg
			eye = (
				origin
				* CFrame.Angles(0, math.min(drift, 0.35) - 0.12, 0)
				* CFrame.new(-3 * back, 4.6, -12.5 * back)
			).Position
			for _, g in bands do
				g.Offset = Vector2.new((os.clock() * 0.9) % 2 - 1, 0)
			end
			home = CFrame.lookAt(eye, ground + Vector3.new(0, aim, 0))
			camera.CFrame = home
			camera.FieldOfView = 50 - popShown
		end),
	}
	-- the character died or was replaced: straight to the end, everything is put back
	local function abort()
		skipped, closed = true, true
	end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		table.insert(conns, humanoid.Died:Connect(abort))
	end
	table.insert(conns, player.CharacterRemoving:Connect(abort))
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

	-- the animal, ready before the egg opens
	local model = AnimalBuilder.build(animal.species, 1, animal.mutation)
	local box, bounds = model:GetBoundingBox()
	model.PrimaryPart = nil -- turn and grow around the middle, not around the root part
	model.WorldPivot = box
	local fish = rig(model, box)
	AnimalBuilder.applyShine(model, shineId)
	local fit = FISH_SIZE / math.max(bounds.X, bounds.Y, bounds.Z)
	fit *= math.clamp(AnimalStats.size[animal.size].scale ^ 0.4, 0.8, 1.3)
	-- the odds ride on an invisible part: over the egg first, over the fish after it
	local anchor = block(folder, Vector3.one, CFrame.new(ground), WHITE)
	anchor.Transparency = 1
	local tag = Ui.make("BillboardGui", {
		Size = UDim2.fromScale(8.5, 1.35),
		LightInfluence = 0,
		AlwaysOnTop = true,
		Adornee = anchor,
		Parent = folder,
	})
	local odds = Ui.label("", { Size = UDim2.fromScale(1, 1), Parent = tag })
	local oddsScale = Ui.make("UIScale", { Parent = odds })
	local real: TextLabel? = nil -- "1 in X" over the score: it stays on screen to the end (user 2026-12-22)
	-- the number goes where the egg or fish takes it, but never up into the docked luck text
	local function seat(at: Vector3)
		local up, view = camera.CFrame.UpVector, camera.ViewportSize.Y
		local top = camera:WorldToViewportPoint(at + up * (if real then 1.75 else 0.95)) -- half its height, its lean and the line over a score
		local over = view * LuckRoll.DOCK_Y + 4 - top.Y
		if over > 0 then
			at -= up * over * 2 * top.Z * math.tan(math.rad(camera.FieldOfView / 2)) / view
		end
		anchor.CFrame = CFrame.new(at)
	end
	local function count(n: number, color: Color3)
		if xmas then -- runs down from 100% to its exact chance, in the tremble before the burst
			odds.Text = if n > 1
				then `[{(string.format(if n > 10 then "%.1f" else "%.0f", 100 / n):gsub("%.0$", ""))}%]`
				else ""
		else
			odds.Text = if finalOdds and n > 1 then `[{oneInText(n)}]` else ""
		end
		odds.TextColor3 = color
	end

	local clover: ImageLabel? = nil
	local function showScore(n: number)
		odds.Text = NumberFormat.odds(n)
		clover = clover or LureTile.clover(odds, -1)
		if not real and finalOdds then
			real = Ui.label(`[{oneInText(finalOdds)}]`, {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 0),
				Size = UDim2.fromScale(1, 0.6),
				Parent = odds,
			})
		end
		odds.TextColor3 = Ui.colors.money
	end

	RunService.RenderStepped:Wait() -- one frame with the camera in place, then lift the cover
	Cover.hide(0.2)

	-- 0. the luck roll: the lures and what else made this catch lucky (server lists), then the total stays under the top bar
	local luckSeconds, luckPace = Progress.luckSeconds(animal, result.luck, result.lures)
	if luckSeconds > 0 then
		luckFrame = LuckRoll.play({
			screen = screen,
			lures = result.lures or {},
			pieces = result.luck or {},
			sure = result.sure,
			seconds = luckSeconds,
			pace = luckPace,
			calm = calm,
			run = run,
			skipped = function()
				return skipped
			end,
			kick = function(amount: number)
				pop = if shakeOn then amount else 0
			end,
		})
	end

	-- 1. the egg drops in and slams into the ground
	local eggColor = Color3.fromHex("#FFF1D6") -- plain, not the region color: that could be the color of a tag
	if not skipped then
		-- the player picked this fish, so its own egg gives nothing away; a bought egg is a surprise and keeps its own look
		local lure = EggModel.new(eggColor, {
			galaxy = result.prismaticEgg == true,
			christmas = xmas,
			species = if xmas or result.prismaticEgg then nil else animal.species,
		})
		eggTall = lure.tall
		frameEgg(1, 0)
		local shell = lure.model
		shell.Parent = folder
		lure.holder:Destroy()
		lure:veins(Color3.fromHex("#E9FFF4"))
		local eggRig = rig(shell, shell:GetPivot() * CFrame.new(0, -1, 0)) -- posed from its bottom
		local lid: { [BasePart]: boolean } = {}
		for _, p in lure.top do
			lid[p] = true
		end
		local paintedAt = 0
		local eggAt = CFrame.new(0, 0.35, 0)
		local grow = 1 -- the egg gets bigger with every tier
		local turned = 0 -- and turns a little further each time
		local gap = 0 -- how far the top of the shell is lifted off (studs, 0 = closed)
		local function setEgg(y: number, tall: number, lean: number, spin: number?)
			local at = origin
				* eggAt
				* CFrame.new(0, y, 0)
				* CFrame.Angles(0, 0, lean)
				* CFrame.Angles(0, turned + (spin or 0), 0)
			local open: CFrame? = nil
			if gap > 0 then -- the top tips open around the back of the seam
				local hinge = at * CFrame.new(0, 1.5 * EGG_SCALE * grow * tall, EGG_SCALE * grow * 0.9)
				open = hinge * CFrame.Angles(-gap * 0.35, 0, 0) * CFrame.new(0, gap * 0.3, 0) * hinge:Inverse()
			end
			pose(eggRig, at, EGG_SCALE * grow / math.sqrt(tall), EGG_SCALE * grow * tall, lid, open)
			-- the number sits on the crown, so it bobs and leans with the egg
			seat((at * CFrame.new(0, eggTall * EGG_SCALE * grow * tall + 0.8, 0)).Position)
			odds.Rotation = math.deg(lean) * -0.5
			if lure.quality == "Prismatic" and os.clock() - paintedAt >= 0.1 then -- 10 colors a second look the same
				paintedAt = os.clock()
				lure:rainbow(lure:hue(os.clock()))
			end
		end
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = eggColor, 16, 0
		light.Parent = lure.core
		-- light rays behind the egg, stronger with every crack
		local board = Ui.make("BillboardGui", {
			Size = UDim2.fromScale(21, 21),
			StudsOffsetWorldSpace = Vector3.new(0, 2, 0),
			LightInfluence = 0,
			Adornee = lure.core,
			Parent = folder,
		})
		local glow = Ui.make("CanvasGroup", {
			BackgroundTransparency = 1,
			GroupTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Parent = board,
		})
		local spokes = Fx.rays(glow, eggColor:Lerp(WHITE, 0.6), UDim2.fromScale(0.5, 0.5), 600)
		count(1, WHITE)
		local twinkle = Instance.new("ParticleEmitter")
		twinkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		twinkle.Rate = if calm then 0 else 14
		twinkle.Lifetime = NumberRange.new(0.5, 1)
		twinkle.Speed = NumberRange.new(4, 8)
		twinkle.SpreadAngle = Vector2.new(180, 180)
		twinkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
		twinkle.LightEmission = 1
		twinkle.Parent = lure.core

		if xmas then
			twinkle.Color = ColorSequence.new(WHITE, XMAS_GOLD)
		end

		if not skipped and not calm then
			throw(folder, ground, { WHITE, eggColor:Lerp(WHITE, 0.7), Color3.fromHex("#DDF4FF") }, 22, 2.1, 36)
			pop = if shakeOn then 8 else 0
		end
		run(CFG.slam, function(k) -- up out of the ground, past its size, then down on it with a squash
			local e = 1 - (1 - k) ^ 3
			grow = if calm then 1 else math.max(0.05, e + 0.35 * math.sin(k * math.pi))
			setEgg(
				if calm then 0 else 2.2 * math.sin(k * math.pi),
				if calm then 1 else 1 + 0.25 * math.sin(k * math.pi),
				0
			)
			glow.GroupTransparency = 1 - 0.6 * k
			spokes.Rotation = os.clock() * 40
		end)
		grow = 1
		if not skipped then
			Sfx.play("egg_slam", 1)
			pop = if shakeOn then 5 else 0
			if not calm then
				Fx.shockwave(screen, middle(), WHITE, 900)
				throw(folder, ground, { Color3.fromHex("#B98A5A"), Color3.fromHex("#8A8F99") }, 10, 0.5, 16)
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

		-- white flash of the shell on every rank-up
		local function whiten()
			local h = Instance.new("Highlight")
			h.FillColor, h.FillTransparency, h.OutlineTransparency = WHITE, 0, 1
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.Adornee = shell
			h.Parent = folder
			Fx.tween(h, 0.25, { FillTransparency = 1 })
			Debris:AddItem(h, 0.3)
		end

		-- 2. it settles: one soft wobble
		run(CFG.bounce, function(k)
			local wave = math.sin(k * math.pi * 2) * (1 - k)
			setEgg(0, if calm then 1 else 1 - wave * 0.22, if calm then 0 else wave * 0.08)
			light.Brightness = k * 0.5
			spokes.Rotation = os.clock() * 40
		end)

		-- 3. the stages: it trembles and swells, then pops into the next look, larger, while the number counts up
		local shownOdds = 1
		for step, stage in steps do
			if skipped then
				break
			end
			local side = if step % 2 == 0 then -1 else 1
			local before, turnedFrom, size = grow, turned, grow + stage.grow
			local from, to = shownOdds, stage.odds
			shownOdds = to
			local strength = math.min(step, 8)
			local fired = false
			local ANTICIPATE = 0.32
			run(stage.seconds, function(k)
				if k < ANTICIPATE then
					local c = k / ANTICIPATE
					grow = if calm then before else before * (1 + 0.1 * c * c)
					setEgg(
						0,
						if calm then 1 else 1 + 0.03 * math.sin(os.clock() * 45) * c,
						if calm then 0 else 0.12 * c * math.sin(os.clock() * 38)
					)
					return
				end
				if not fired then
					fired = true
					if stage.quality then
						lure:setQuality(stage.quality)
					elseif stage.recolor then
						lure:setColor(stage.color)
					end
					light.Color = stage.color
					glow.GroupTransparency = 1 - math.min(1, 0.6 + strength * 0.08) * 0.9
					light.Brightness = 0.5 + strength * 0.05 -- more burns the egg out to white
					spokes:Destroy()
					spokes = Fx.rays(glow, stage.color:Lerp(WHITE, 0.15), UDim2.fromScale(0.5, 0.5), 600)
					frameEgg(size, step)
					if not skipped then
						burst(stage.name, stage.color, strength, stage.extra)
						punch(stage.color)
						if not calm then
							whiten()
							oddsScale.Scale = 1.9
							Fx.tween(oddsScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
							Fx.stickers(screen, middle(), 4 + strength, 230 + strength * 25, stickerSet)
							local bits = 6 + strength * 3
							throw(
								folder,
								ground + Vector3.new(0, 1, 0),
								{ stage.color, WHITE },
								bits,
								0.5,
								20 + strength * 2
							)
						end
					end
				end
				local e = (k - ANTICIPATE) / (1 - ANTICIPATE)
				local since = (k - ANTICIPATE) * stage.seconds -- seconds; it balloons in 0.08 s, then settles
				local out = 1 - (1 - math.min(1, e * 2.2)) ^ 3
				grow = size
					+ (
						if calm
							then 0
							else 0.4 * size * math.min(1, since / 0.08) * math.exp(-6 * math.max(0, since - 0.08))
					)
				-- a full spin for the parts that count, half of one for the tags on the way
				local spin = if calm then 0 elseif stage.seconds >= CFG.climb then math.pi * 2 else math.pi
				turned = turnedFrom + side * (0.7 + spin) * out
				-- jelly: it hops, stretched tall, lands flat and wobbles out
				local hop = math.min(1, e / 0.45)
				local jelly = if e < 0.45
					then 0.22 * math.sin(hop * math.pi)
					else -0.3 * math.cos((e - 0.45) * 22) * math.exp(-7 * (e - 0.45))
				if calm then
					setEgg(0, 1, 0)
				else
					setEgg(1.3 * math.sin(hop * math.pi), 1 + jelly, side * 0.14 * math.sin(hop * math.pi))
				end
				local done = math.min(1, since / math.min(0.55, stage.seconds * 0.5))
				count(if done >= 1 then to else from * (to / from) ^ done, stage.color)
				if done < 1 and not skipped and os.clock() - tickedAt > 0.07 then
					tickedAt = os.clock()
					Sfx.play("count_tick", 0.9 + 0.5 * done)
				end
				spokes.Rotation = os.clock() * (40 + step * 20)
			end)
			grow = size
		end

		-- 4. it can't hold any longer: hard wobbles, each one opens the seam further and shakes chips loose
		local last = CFG.bounces - 1
		for i = 1, last do
			lure:crack(i / last)
			if not skipped then
				Sfx.play("egg_wobble", 0.8 + i * 0.15)
				pop = if shakeOn then 2 + i else 0
				local chips = { lure.color, Color3.fromHex("#FFE45C") }
				throw(folder, ground + Vector3.new(0, 2.5, 0), chips, if calm then 0 else 4 + i * 2, 0.45, 14)
			end
			local side, from = if i % 2 == 0 then 1 else -1, gap
			local low = shownOdds
			local high = if finalOdds and not xmas then finalOdds ^ (HOLD + (0.95 - HOLD) * i / last) else low
			shownOdds = high
			if high > low and not calm and not skipped then
				oddsScale.Scale = 1.4
				Fx.tween(oddsScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
			end
			run(CFG.bounce, function(k)
				local wave = math.sin(k * math.pi)
				gap = from + (i / last - from) * math.min(1, k * 3)
				if high > low then
					count(low * (high / low) ^ math.min(1, k * 2), steps[#steps].color)
				end
				setEgg(
					0,
					if calm then 1 else 1 - 0.16 * math.sin(k * math.pi * 2),
					if calm then 0 else side * wave * (0.16 + i * 0.05)
				)
				light.Brightness = 0.7 + i * 0.2 * wave
				spokes.Rotation = os.clock() * (60 + i * 40)
			end)
		end

		-- it holds still but for a tremble that tightens, while the number runs up to the full odds of this fish
		if not skipped then
			Sfx.play("egg_charge", 1)
		end
		local lastColor = steps[#steps].color -- never empty: every fish has a tag
		run(CFG.tremble, function(k)
			local shake = if calm then 0 else math.sin(os.clock() * 60) * (0.03 + 0.05 * k)
			setEgg(0, if calm then 1 else 1 - 0.1 * k, shake)
			if finalOdds then
				count(if k >= 1 then finalOdds else shownOdds * (finalOdds / shownOdds) ^ k, lastColor)
			end
			light.Brightness = 0.7 + 0.5 * k
			spokes.Rotation = os.clock() * 160
		end)

		-- the luck total leaves the dock, hits the number and multiplies it
		if score and finalOdds then
			local HIT = 0.4 -- share of the time it flies
			local struck = false
			run(CFG.multiply, function(k)
				if k < HIT and not calm then
					local at = camera:WorldToViewportPoint(anchor.Position)
					dive = { at = Vector2.new(at.X, at.Y), k = k / HIT }
					setEgg(0, 0.9, math.sin(os.clock() * 60) * 0.08)
					return
				end
				if not struck then
					struck = true
					dive = { at = Vector2.zero, k = 1 }
					if not skipped then
						Sfx.play("luck_total", 1.15)
						if not calm then
							pop = if shakeOn then 6 else 0
							local at = camera:WorldToViewportPoint(anchor.Position)
							local spot = UDim2.fromOffset(at.X, at.Y)
							Fx.shockwave(screen, spot, Ui.colors.money, 700)
							Fx.sparks(screen, spot, Ui.colors.money, 14, 320)
						end
					end
				end
				local e = math.clamp((k - HIT) / (1 - HIT), 0, 1)
				showScore(if e >= 1 then score else finalOdds * (score / finalOdds) ^ e)
				oddsScale.Scale = if calm then 1 else 1 + 0.6 * (1 - e) ^ 2
				setEgg(
					0,
					if calm then 1 else 1 + 0.12 * (1 - e),
					if calm then 0 else math.sin(os.clock() * 60) * 0.08 * e
				)
			end)
		end

		-- a great one holds its breath: the lights go down, two heartbeats, then it goes off
		if rarity.order >= 5 and not skipped then
			Fx.tween(mood, 0.25, { Brightness = -0.22, Saturation = -0.3 })
			local beats = 0
			run(CFG.suspense, function(k)
				local beat = k * 3 % 1
				if not skipped and beats < 3 and k * 3 >= beats then
					beats += 1
					Sfx.play("egg_wobble", 0.5 + beats * 0.1)
					pop = if shakeOn then 2 + beats * 2 else 0
				end
				local thump = if calm then 0 else math.exp(-6 * beat) * (1 + k)
				setEgg(0, 1 + 0.07 * thump, if calm then 0 else 0.05 * k * math.sin(os.clock() * 50))
				spokes.Rotation = os.clock() * 160
				light.Brightness = 0.8 + thump * 0.5
			end)
		end
		mood.Brightness = 0

		-- only now the shell blows apart: white-out, the top half flies off, the rest shatters
		if not skipped then
			local shards = if xmas then XMAS_BITS else { lure.color, lure.color, lure.color:Lerp(WHITE, 0.5) }
			throw(folder, ground + Vector3.new(0, 1.5, 0), shards, if calm then 8 else 40, 1.1, 34)
			punch(WHITE)
			Sfx.play("egg_burst", 1)
			pop = if shakeOn then 11 else 0
			flash(WHITE, 0.6, 0)
			if not calm then
				Fx.shockwave(screen, middle(), lure.color, 1000)
				Fx.shockwave(screen, middle(), WHITE, 1500)
				Fx.stickers(screen, middle(), 10 + power * 2, 420, stickerSet)
				if xmas then -- a puff of snow and gold over the shards
					throw(folder, ground + Vector3.new(0, 2, 0), XMAS_SNOW, 24, 0.45, 44)
					Fx.sparks(screen, middle(), XMAS_GOLD, 12 + power * 4, 420)
				end
				for _, p in lure.top do
					if p ~= lure.top[1] then
						local weld = Instance.new("WeldConstraint")
						weld.Part0, weld.Part1, weld.Parent = lure.top[1], p, p
					end
					p.Parent = folder
					Debris:AddItem(p, 0.45) -- gone before the fish shows
				end
				for _, p in lure.top do
					p.Anchored = false
				end
				lure.top[1].AssemblyLinearVelocity = origin:VectorToWorldSpace(Vector3.new(14, 52, 22))
				lure.top[1].AssemblyAngularVelocity = Vector3.new(7, 3, -5)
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

	-- 5. the fish jumps out of the shell in full color: up, one spin, and it settles
	local function setFish(scale: number, yaw: number, up: number)
		local bob = if calm then 0 else math.sin(os.clock() * 2.2) * 0.12
		show(fish, origin * CFrame.new(0, 3 + bob + up, 0) * CFrame.Angles(0, yaw, 0), scale)
		seat(ground + Vector3.new(0, 6.4 + bob + up, 0))
	end
	edges.Visible = true
	backGoal, aimGoal = 1, 4.4 -- room over the number
	if score then
		showScore(score)
	else
		count(finalOdds or 1, if #steps > 0 then steps[#steps].color else WHITE)
	end
	odds.Rotation = 0
	fish.model.Parent = folder
	run(CFG.leap, function(k)
		local e = 1 - (1 - k) ^ 3
		setFish(
			fit * (if calm then 1 else 0.35 + 0.65 * e + 0.35 * math.sin(e * math.pi)),
			FISH_YAW + (if calm then 0 else e * math.pi * (if power >= 4 then 4 else 2)),
			if calm then 0 else 2.4 * math.sin(k * math.pi)
		)
	end)
	local pulse = 1 -- a short jump in size
	local idle = RunService.RenderStepped:Connect(function(dt)
		pulse += (1 - pulse) * math.min(1, dt * 7)
		setFish(fit * pulse, FISH_YAW + (if calm then 0 else math.sin(os.clock() * 1.1) * 0.35), 0)
	end)
	table.insert(conns, idle)

	tierWord.Text, extraWord.Text = "", ""
	tag:Destroy()
	aimGoal, named = 3.4, true

	-- 6. the name types itself, letter by letter
	local full = ""
	local function add(word: string, color: Color3)
		full ..= `<font color="{hex(color)}">{word}</font>`
	end
	for _, step in steps do
		if step.extra or (step == steps[gradeRank] and not xmas) then
			add(step.name .. " ", step.color)
		end
	end
	add(AnimalStats.name(animal), WHITE)
	title.MaxVisibleGraphemes = 0
	title.Text, title.TextColor3 = full, WHITE
	local letters = utf8.len(title.ContentText) or 0
	local shownBefore = 0
	run(if calm then 0 else CFG.name, function(k)
		local shown = math.floor(letters * k)
		if shown ~= shownBefore then
			shownBefore = shown
			title.MaxVisibleGraphemes = shown
			if not skipped then
				Sfx.play("count_tick", 1.4)
			end
		end
	end)
	title.MaxVisibleGraphemes = -1

	-- 7. it's yours: burst and a light pillar in the rarity color
	landedAt = os.clock()
	under.Text = `<font color="{hex(rarityColor)}">{animal.rarity:upper()}</font>`
	local function line(text: string, y: number, h: number, color: Color3, dy: number?): TextLabel
		return Ui.label(text, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, y, dy or 0),
			Size = UDim2.fromScale(0.5, h),
			TextColor3 = color,
			ZIndex = 4,
			Parent = screen,
		})
	end
	if result.newDiscovery then
		line("📖 NEW IN INDEX!", 0.32, 0.045, Color3.fromHex("#7CFFB0"), 18)
	end
	-- an excess catch (a duplicate, or worse than every fish in a full tank): SELL it here, next to KEEP (the old OK). A sold fish
	-- does not go home (HoldFish.start skips result.sold): the player stays on the dock, ready to cast again.
	local data = State.data
	-- autoSold: the bag was full, the server already sold it. No KEEP / SELL, and nothing to carry home
	local choosing = not result.autoSold
		and not (result.prismaticEgg or xmas) -- hatched in a row (CastGame): no KEEP / SELL stop in between
		and result.uid ~= nil
		and data ~= nil
		and Progress.isExcess(data, animal, result.uid)
	local lift = if choosing then -34 else 0 -- room for the KEEP / SELL row under the numbers
	-- one after the other: the rarity with the name, then what it earns
	local function popIn(label: TextLabel, wait: number)
		if calm then
			return
		end
		local s = Ui.make("UIScale", { Scale = 0, Parent = label })
		task.delay(wait, Fx.tween, s, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	popIn(under, 0)
	popIn(line(`+{NumberFormat.short(AnimalStats.income(animal))}/s`, 0.79, 0.07, Ui.colors.money, lift), 0.2)
	if xmas then
		local rare = chance < 5
		line(`{chance}% CHANCE`, 0.845, if rare then 0.05 else 0.04, if rare then XMAS_GOLD else Ui.colors.muted, lift)
	else
		-- the Reach this catch paid, its real odds and the sum behind the score share one line: the KEEP / SELL row and
		-- BAG FULL sit right under it. The sum is last: the clover goes after its end
		local parts = {}
		if result.reach then -- not for the hourly item
			table.insert(parts, `<font color="#7FD8FF">+{NumberFormat.meters(result.reach)} Reach</font>`)
		end
		local hasOdds = result.oneIn and result.oneIn > 1
		if hasOdds then
			table.insert(
				parts,
				if score
					then `{oneInText(result.oneIn)}  {LuckRoll.times(luckTotal)} luck = {NumberFormat.odds(score)}`
					else oneInText(result.oneIn)
			)
		end
		if #parts > 0 then
			local sum = line(table.concat(parts, "  •  "), 0.845, 0.04, Ui.colors.muted, lift)
			sum.RichText = true
			if hasOdds and score then
				LureTile.clover(sum, 1)
			end
		end
	end
	-- the luck word: only now, after the number counted up to the real odds. It is sized to the real odds and says nothing
	-- about rarity. Above the fish, clear of the NEW IN INDEX line and the KEEP / SELL row.
	-- A fish the player picked in the sea counts without its species: the word is for its lucky parts.
	local picked = if result.prismaticEgg then 1 else climb[1] or 1
	local luck = if finalOdds and not xmas then LuckWords.pick(finalOdds / picked) else nil
	if luck then
		local word = Ui.label(luck.text, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.4, 18),
			Size = UDim2.fromScale(0.6, 0.07),
			TextColor3 = Color3.fromHex(luck.color),
			ZIndex = 5,
			Parent = screen,
		})
		local slam = Ui.make("UIScale", { Parent = word })
		Sfx.play("luck_total", 1)
		run(if calm then 0 else 0.3, function(k) -- slams in from big and settles
			slam.Scale = 1 + 0.8 * (1 - k) ^ 3
		end)
		slam.Scale = 1
	end
	hint.Text = Ui.prompt("CLICK TO CONTINUE", "PRESS A TO CONTINUE", "TAP TO CONTINUE")
	if result.autoSold then
		result.sold = true -- HoldFish.start skips it: the player stays where they are
		Ui.leadIcon(
			line(`BAG FULL: SOLD  +{NumberFormat.short(Progress.sellPrice(animal))}`, 0.9, 0.05, Ui.colors.money),
			"moneybag"
		)
	end
	if choosing then
		local price = Progress.sellPrice(animal)
		local at = UDim2.new(0.5, 0, 1, -48) -- burst point: the row's middle
		hint.Text = ""
		-- bottom center, 20 px over the home indicator; the jump button (bottom-right 150 px) stays clear
		local row = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -20),
			Size = UDim2.fromScale(0.5, 0.1),
			BackgroundTransparency = 1,
			ZIndex = 11, -- over the tap-anywhere catcher
			Parent = screen,
		}, {
			Ui.make("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0.04, 0),
			}),
			Ui.make("UISizeConstraint", { MinSize = Vector2.new(270, 52), MaxSize = Vector2.new(560, 96) }), -- thumb-sized on a phone
		})
		local function sell()
			if result.sold or closed or os.clock() - (landedAt :: number) < 0.35 then -- not a leftover skip tap
				return
			end
			result.sold = true -- also blocks a second press while the server answers
			Sfx.play("sell")
			selling = true
			row.Visible = false
			ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SellFish"):FireServer(result.uid)
			-- only the server's DataSync (the uid gone from your fish) makes it SOLD; no answer in 3 s = it stays yours
			local t0 = os.clock()
			local seen = false -- the catch's DataSync may still be on its way: the uid must appear before its absence means sold
			while os.clock() - t0 < 3 and not closed do
				local has = State.data and State.data.animals[result.uid]
				if has then
					seen = true
				elseif seen then
					break
				end
				task.wait()
			end
			selling = false
			if not seen or (State.data and State.data.animals[result.uid]) then
				result.sold = nil -- KEEP flow: home, carrying it
				Toasts.show("bad", "Couldn't sell that fish. It is still yours.")
				closed = true
				return
			end
			Fx.shockwave(screen, at, Ui.colors.money, 700)
			Fx.sparks(screen, at, Ui.colors.money, 24, 300)
			Ui.leadIcon(line(`SOLD  +{NumberFormat.short(price)}`, 1, 0.07, Ui.colors.money, -48), "moneybag")
			task.delay(0.7, function()
				closed = true
			end)
		end
		Ui.button(Ui.prompt("KEEP", "Ⓐ KEEP", "KEEP"), Ui.colors.blue, function()
			closed = true
		end, { Size = UDim2.fromScale(0.38, 1), LayoutOrder = 1, Parent = row })
		local sellText = `SELL {NumberFormat.short(price)}`
		local sellButton = Ui.button(Ui.prompt(sellText, "Ⓧ " .. sellText, sellText), Ui.colors.good, function()
			task.spawn(sell)
		end, {
			Size = UDim2.fromScale(0.58, 1),
			LayoutOrder = 2,
			Parent = row,
		})
		Ui.buttonIcon(sellButton, "moneybag", 38)
		table.insert(
			conns,
			UserInputService.InputBegan:Connect(function(input, processed)
				if input.KeyCode == Enum.KeyCode.ButtonX and not processed then
					task.spawn(sell)
				end
			end)
		)
	end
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
		beam.Transparency = NumberSequence.new(if rarity.order <= 2 then 0.9 else 0.78, 1) -- pale colors burn the fish out
		beam.Parent = base
	end
	local shineLight = Instance.new("PointLight")
	shineLight.Color, shineLight.Range, shineLight.Brightness = rarityColor, 18, if rarity.order <= 2 then 0.8 else 2
	shineLight.Parent = base
	Sfx.play(REVEAL_SOUND[power] or "reveal_common", 1)
	pop = if shakeOn then 3 + power else 0
	if not calm then
		titleScale.Scale = 1.3
		Fx.tween(titleScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		Fx.shockwave(screen, middle(), rarityColor, 1100)
		Fx.sparks(screen, middle(), rarityColor, 14 + power * 4, 260 + power * 30)
		Sfx.play("confetti", 1)
		for _ = 1, if power >= 5 then 3 else 1 do
			Fx.confetti(screen, if xmas then WHITE else rarityColor, if xmas then XMAS_BITS else nil)
		end
		Fx.stickers(screen, middle(), 6 + power * 2, 380, stickerSet)
		if xmas and chance < 5 then -- the two rarest: a cross of light and gold rings, one more for the rarest
			cross()
			for i = 1, if chance <= 1 then 4 else 2 do
				task.delay(i * 0.22, function()
					if not closed then
						Fx.shockwave(screen, middle(), if i % 2 == 0 then WHITE else XMAS_GOLD, 1100 + i * 200)
						Fx.sparks(screen, middle(), XMAS_GOLD, 24, 420 + i * 40)
						Fx.confetti(screen, XMAS_GOLD, XMAS_BITS)
					end
				end)
			end
		end
	end
	while not closed and (choosing or os.clock() - landedAt < CFG.hold) do -- KEEP / SELL waits for the player
		task.wait()
	end
end

-- result: the server's { animal, oneIn, newDiscovery }. Yields until the reveal is over, then runs onClose behind the
-- Cover (put the player where they belong there) and lifts it.
function HatchStage.play(result: any, eggId: string, onClose: (() -> ())?)
	playing += 1
	if AnimalStats.egg[eggId] then
		-- whatever happens on stage, the camera and the screens come back
		local undo: { () -> () } = {}
		local ok, err = xpcall(perform, debug.traceback, result, undo)
		Cover.show(Color3.fromHex("#06203A"), 0.2)
		for _, step in undo do
			step()
		end
		if not ok then
			warn(`[HatchStage] {err}`)
		end
	end
	if onClose then
		local ok, err = pcall(onClose)
		if not ok then
			warn(`[HatchStage] onClose: {err}`)
		end
	end
	playing -= 1
	Cover.hide(0.35)
end

-- True while a hatch (and its onClose, e.g. the trip home) is playing.
function HatchStage.busy(): boolean
	return playing > 0
end

return HatchStage
