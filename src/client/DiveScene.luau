--!strict
-- The underwater view of a cast: one still page per region, stacked like the sea. Fish swim in from the left and
-- right and out the other side; there is no timer. The hook hangs in the water and glides after your pointer.
--   * Tap / click a fish: the hook shoots to it, then the line pulls it up.
--   * Opening it sinks past the older regions down to yours (longer, with a banner, the first time in a new region).
--   * W / Up goes up to an older region, S / Down back down (D-pad on touch and gamepad). The mouse never does.
-- Every fish is a real server roll (FishingService): the one you tap is the one you keep. No decorative fish.
-- play() returns the server's FishResult once a fish is caught, with the Cover left on (HatchStage lifts it), or nil
-- when the player stops.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Swim = require(ReplicatedStorage.Shared.Visual.Swim)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local AnimalPreview = require(script.Parent.AnimalPreview)
local Cover = require(script.Parent.Cover)
local HookModel = require(script.Parent.HookModel)
local Fx = require(script.Parent.RevealFx)
local Sfx = require(script.Parent.Sfx)

local CROSS = Economy.fishing.swim.cross
local CATCH_BEAT = 1.3 -- matches FishingService
local LURE_Y = 0.27 -- the hook hangs above the fish
local STEER = 5 -- steering spring frequency: higher = snappier
local HOLD_STEP = 0.5 -- s per region while W / S is held
local HOOK = 0.15 -- size of the hook, part of the screen height
local LANES = { 0.5, 0.7, 0.42, 0.6 } -- heights fish swim at, in turn, so they rarely cover each other
local YAW_RIGHT, YAW_LEFT = math.rad(25), math.rad(-99) -- side view turned a little to the camera (AnimalPreview)
local WHITE = Color3.new(1, 1, 1)

local rng = Random.new()

type Fish = {
	id: number,
	page: number,
	tier: string,
	species: string,
	holder: Frame,
	model: Model,
	rig: any,
	dir: number,
	lane: number,
	at: number,
	beat: number,
}

local queue: { { msg: any, at: number } } = {} -- fish the server sent, not on screen yet

local DiveScene = {}

-- A new cast: forget fish of the last one.
function DiveScene.reset()
	table.clear(queue)
end

function DiveScene.fish(msg: any)
	table.insert(queue, { msg = msg, at = os.clock() })
end

-- One region: water, light, ledges with weed at the sides.
local function buildPage(sea: Frame, i: number, egg: any, above: any?, below: any?, locked: boolean): { Frame }
	local top, bottom = Color3.fromHex(egg.water), Color3.fromHex(egg.deep)
	local page = Ui.make("Frame", {
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0, i - 1),
		Size = UDim2.new(1, 0, 1, 1), -- 1 px over the next page: no seam
		ZIndex = 1,
		Parent = sea,
	}, {
		Ui.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, if above then Color3.fromHex(above.deep):Lerp(top, 0.5) else top),
				ColorSequenceKeypoint.new(0.35, top:Lerp(bottom, 0.25)),
				ColorSequenceKeypoint.new(1, if below then bottom:Lerp(Color3.fromHex(below.water), 0.5) else bottom),
			}),
		}),
	})
	if locked then
		page.BackgroundColor3 = Color3.fromRGB(110, 110, 120)
		return {}
	end
	-- sun rays, weaker the deeper you are
	for k = 1, if i <= 4 then 6 else 0 do
		Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(k / 7, -0.1),
			Size = UDim2.fromScale(0.05 + k % 3 * 0.015, 1.1),
			Rotation = -12 + k * 4,
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			Parent = page,
		}, {
			Ui.make("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({ -- soft at both ends, so no edge shows while scrolling
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.3, 0.7 + i * 0.06),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		})
	end
	local dark = bottom:Lerp(Color3.new(0, 0, 0), 0.45)
	local weeds = {}
	local pageRng = Random.new(i)
	for _, side in { 0, 1 } do
		for k = 1, 5 do -- weed behind the rocks
			table.insert(
				weeds,
				Ui.make("Frame", {
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.fromScale(math.abs(side - (k - 0.5) * 0.034), 0.99),
					Size = UDim2.fromScale(0.011, pageRng:NextNumber(0.2, 0.38) * (1 - k * 0.08)),
					BackgroundColor3 = Color3.fromHex(egg.color):Lerp(bottom, pageRng:NextNumber(0.25, 0.55)),
					BorderSizePixel = 0,
					Parent = page,
				}, { Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
			)
		end
		for k = 1, 4 do
			local size = 0.3 - k * 0.05
			Ui.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(math.abs(side - (k - 1) * 0.06), 1.02),
				Size = UDim2.fromScale(size, size),
				SizeConstraint = Enum.SizeConstraint.RelativeYY,
				BackgroundColor3 = dark:Lerp(bottom, k * 0.12),
				BorderSizePixel = 0,
				Parent = page,
			}, { Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
	end
	return weeds
end

-- dive: the server's FishDive { egg, newZone, super }. onZone(eggId): another region is in view.
-- pick(id): asks the server for that fish and yields its FishResult. stopped(): the cast ended outside.
function DiveScene.play(dive: any, onZone: (string) -> (), pick: (number) -> any, stopped: () -> boolean): any?
	local player = Players.LocalPlayer
	local character = player.Character
	local data = State.data
	local calm = Ui.calm()
	local eggs = AnimalStats.eggs
	local deepest = if data then #AnimalStats.unlockedRegions(data) else 1
	local current = table.find(eggs, AnimalStats.egg[dive.egg]) :: number
	deepest = math.max(deepest, current)

	local gui = Ui.screen("Dive", 12)
	gui.ScreenInsets = Enum.ScreenInsets.None -- edge to edge, so nothing of the dock shows
	local root = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromHex("#BDEBFF"), -- sky, seen for a moment on the way in
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Active = true,
		Parent = gui,
	})
	local zoom = Ui.make("UIScale", { Parent = root })
	local sea = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = root })
	local weeds: { { Frame } } = {}
	for i = 1, math.min(deepest + 1, #eggs) do
		weeds[i] = buildPage(sea, i, eggs[i], eggs[i - 1], eggs[i + 1], i > deepest)
	end
	Ui.make("Frame", { -- the surface
		AnchorPoint = Vector2.new(0, 1),
		Size = UDim2.new(1, 0, 0, 12),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = sea,
	})
	if eggs[deepest + 1] then
		Ui.label(`🔒 {eggs[deepest + 1].name}: Reach {NumberFormat.meters(eggs[deepest + 1].minDepth)}`, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, deepest + 0.05),
			Size = UDim2.fromScale(0.6, 0.06),
			TextColor3 = Ui.colors.muted,
			ZIndex = 2,
			Parent = sea,
		})
	end
	if dive.prismatic then -- Prismatic Egg: slow rainbow water (wins over super)
		local tint = Ui.make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.72,
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = root,
		})
		local rainbow = Ui.make("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHex("#FF5A5A")),
				ColorSequenceKeypoint.new(0.2, Color3.fromHex("#FFD24A")),
				ColorSequenceKeypoint.new(0.4, Color3.fromHex("#5CE68A")),
				ColorSequenceKeypoint.new(0.6, Color3.fromHex("#4AC8FF")),
				ColorSequenceKeypoint.new(0.8, Color3.fromHex("#B07CFF")),
				ColorSequenceKeypoint.new(1, Color3.fromHex("#FF5A5A")),
			}),
			Parent = tint,
		})
		if not calm then
			TweenService:Create(
				rainbow,
				TweenInfo.new(8, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
				{ Rotation = 360 }
			):Play()
		end
	elseif dive.super then -- Super Lucky Cast: golden water
		Ui.make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromHex("#FFC233"),
			BackgroundTransparency = 0.75,
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = root,
		})
	end

	-- bubbles and, while sinking, speed lines (pooled)
	local specks = {}
	for k = 1, 26 do
		local line = k > 14
		local size = 5 + k % 4 * 4
		specks[k] = {
			line = line,
			x = rng:NextNumber(0.02, 0.98),
			y = rng:NextNumber(0, 1.2),
			speed = rng:NextNumber(0.08, 0.2),
			obj = Ui.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = if line then UDim2.new(0, 3, 0.16, 0) else UDim2.fromOffset(size, size),
				BackgroundColor3 = WHITE,
				BackgroundTransparency = if line then 1 else 0.6,
				BorderSizePixel = 0,
				ZIndex = 3,
				Parent = root,
			}, { Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
		}
	end

	-- HUD
	local depthLabel = Ui.label("0m", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 58),
		Size = UDim2.fromScale(0.4, 0.12),
		ZIndex = 8,
		Parent = root,
	})
	local zoneLabel = Ui.label("", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.12, 62),
		Size = UDim2.fromScale(0.5, 0.05),
		ZIndex = 8,
		Parent = root,
	})
	local depthScale = Ui.make("UIScale", { Parent = depthLabel })
	local zoneScale = Ui.make("UIScale", { Parent = zoneLabel })
	local function punch(s: UIScale, from: number)
		if not calm then
			s.Scale = from
			Fx.tween(s, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end
	local function catchHint(): string
		local text = Ui.prompt("CLICK a fish to catch it", "Aim with the stick, A to catch", "TAP a fish to catch it")
		return if deepest > 1
			then `{text}  •  {Ui.prompt("W / S: other zones", "D-pad: other zones", "▲ ▼: other zones")}`
			else text
	end
	local hint = Ui.label(catchHint(), {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromScale(0.5, 0.05),
		TextColor3 = Ui.colors.accent,
		ZIndex = 8,
		Parent = root,
	})

	local goal = current :: number -- the page we are going to
	local pos = math.max(0.4, if dive.newZone then 0.4 else current - 0.8) -- page in view; 1 = the first region
	local plunging, busy, done, reeling = true, false, false, false
	local outcome: any? = nil

	local peekUntil, stepAt, held = 0, 0, 0
	local function go(step: number)
		if not (plunging or busy or done) then
			local to = math.round(goal) + step
			peekUntil = if to > deepest and eggs[to] then os.clock() + 0.7 else 0 -- a look at the locked region
			goal = math.clamp(to, 1, deepest)
			stepAt = os.clock() + HOLD_STEP
		end
	end
	-- buttons live in the safe area: the edge-to-edge Dive screen put them under a landscape notch
	local controls = Ui.screen("DiveControls", 13)
	gui.Destroying:Once(function()
		controls:Destroy()
	end)
	-- touch has no W / S: a two-button D-pad at the right thumb
	local function pad(text: string, step: number, y: number)
		return Ui.button(text, Ui.colors.blue, function()
			go(step)
		end, {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -20, y, 0),
			Size = UDim2.fromScale(0.21, 0.21),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			ZIndex = 9,
			Parent = controls,
		})
	end
	local up, down = pad("▲", -1, 0.7), pad("▼", 1, 0.96)
	local stop = Ui.button("STOP", Ui.colors.bad, function()
		if not busy then
			done = true
		end
	end, {
		Position = UDim2.fromOffset(16, 6),
		Size = UDim2.fromOffset(130, 52),
		ZIndex = 9,
		Parent = controls,
	})
	local reticle = Ui.make("Frame", { -- gamepad aim
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(46, 46),
		BackgroundTransparency = 1,
		ZIndex = 9,
		Parent = root,
	}, { Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }), Ui.stroke(WHITE, 4) })
	local function showZone()
		local egg = eggs[current]
		zoneLabel.Text = `{egg.name}`
		zoneLabel.TextColor3 = Color3.fromHex(egg.color):Lerp(WHITE, 0.25)
		local touch = Ui.input == "Touch" and not plunging
		up.Visible, down.Visible = touch and current > 1, touch and current < deepest
		hint.Visible = not plunging
	end
	showZone()

	-- ---------------------------------------------------------------- fish
	local fishes: { Fish } = {}
	local laneAt = rng:NextInteger(1, #LANES)
	local function spawn(msg: any, at: number)
		local page = table.find(eggs, AnimalStats.egg[msg.egg])
		if page ~= current or os.clock() - at > CROSS then
			return
		end
		local rarity = AnimalStats.rarity[msg.tier]
		local color = Color3.fromHex(rarity.color)
		laneAt = laneAt % #LANES + 1
		local holder = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(-1, 0),
			Size = UDim2.fromScale(0.31, 0.31),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundTransparency = 1,
			ZIndex = 4,
			Parent = sea,
		})
		-- tier glow from Rare up: bigger and brighter for rarer tiers
		Ui.make("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1.1 + rarity.order * 0.15, 1.1 + rarity.order * 0.15),
			BackgroundTransparency = 1,
			Image = "rbxasset://textures/particles/sparkles_main.dds",
			ImageColor3 = color,
			ImageTransparency = math.max(0, 0.45 - rarity.order * 0.07),
			Visible = rarity.order >= 3,
			ZIndex = 1,
			Parent = holder,
		})
		local _, model = AnimalPreview(
			holder,
			{ species = msg.species, size = "Normal", mutation = "None" },
			{ Size = UDim2.fromScale(1, 1), ZIndex = 2 }
		)
		Ui.label(if msg.tier == "Secret" then "???" else AnimalStats.speciesName(msg.species), {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.82),
			Size = UDim2.fromScale(1.3, 0.15),
			ZIndex = 3,
			Parent = holder,
		})
		Ui.label(msg.tier:upper(), {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.97),
			Size = UDim2.fromScale(1.3, 0.14),
			TextColor3 = color,
			ZIndex = 3,
			Parent = holder,
		})
		table.insert(fishes, {
			id = msg.id,
			page = page,
			tier = msg.tier,
			species = msg.species,
			holder = holder,
			model = model,
			rig = Swim.attach(model, tostring(model:GetAttribute("Plan"))),
			dir = if msg.id % 2 == 0 then 1 else -1, -- left and right in turn
			lane = LANES[laneAt] + rng:NextNumber(-0.03, 0.03),
			at = at,
			beat = rng:NextNumber(0, 6),
		})
	end

	-- ---------------------------------------------------------------- the hook
	-- the line from the surface and the hook; it glides after your pointer. The Hook upgrade sets its color
	local line = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = root,
	})
	local hookLevel = if State.data then State.data.upgrades.reel else 0
	local hookColor = Color3.fromHex(Economy.upgrades.reel.colors[hookLevel + 1])
	local lure = HookModel.new(hookColor, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(HOOK, HOOK),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ZIndex = 8, -- in front of the fish it catches
		Parent = root,
	})
	local lureGlow = Ui.make("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(2.2, 2.2),
		BackgroundTransparency = 1,
		Image = "rbxasset://textures/particles/sparkles_main.dds",
		ImageColor3 = hookColor,
		ImageTransparency = 0.3,
		ZIndex = 5,
		Parent = lure.holder,
	})
	local trail = {} -- pooled bubbles rising from the lure
	for k = 1, 14 do
		local size = 6 + k % 4 * 3
		trail[k] = {
			x = 0,
			y = 0,
			age = 99,
			obj = Ui.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(size, size),
				BackgroundColor3 = WHITE,
				BackgroundTransparency = 1,
				Visible = false,
				ZIndex = 4,
				Parent = root,
			}, { Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
		}
	end
	local trailNext, trailIndex = 0, 0
	local lureX, lureY, velX, aimX = 0.5, -0.1, 0, 0.5
	local seenInput = Ui.input
	local strike: Vector2? = nil -- where the hook shoots to (scale); nil = it hangs and follows the pointer
	local function placeLure()
		lure.holder.Position = UDim2.fromScale(lureX, lureY)
		line.Position = UDim2.fromScale(lureX, 0)
		line.Size = UDim2.new(0, 3, math.max(0, lureY - HookModel.EYE * HOOK), 0)
	end
	local function moveLure(now: number, dt: number, sink: number)
		if strike then
			local k = 1 - math.exp(-22 * dt)
			lureX += (strike.X - lureX) * k
			lureY += (strike.Y - lureY) * k
			velX = 0
		else
			-- critically damped spring with a speed cap: eases in, glides, settles without overshoot
			local step = math.min(dt, 1 / 30)
			velX += (STEER * STEER * (aimX - lureX) - 2 * STEER * velX) * step
			velX = math.clamp(velX, -0.75, 0.75)
			lureX += velX * step
			local bob = if calm then 0 else math.sin(now * 1.6) * 0.012
			lureY += (LURE_Y + sink * 0.1 + bob - lureY) * (1 - math.exp(-5 * dt))
		end
		placeLure()
		lureGlow.Rotation = now * 60
		lure.holder.Rotation = velX * -14 + (if calm or strike then 0 else math.sin(now * 1.6) * 3)
		trailNext -= dt
		if trailNext <= 0 then
			trailNext = 0.1 - sink * 0.05
			trailIndex = trailIndex % #trail + 1
			local b = trail[trailIndex]
			b.x, b.y, b.age = lureX + rng:NextNumber(-0.01, 0.01), lureY + 0.03, 0
		end
		for _, b in trail do
			b.age += dt
			b.y -= dt * (0.08 + sink * 0.25)
			b.obj.Visible = b.age < 1
			b.obj.Position = UDim2.new(b.x, math.sin(b.age * 9 + b.x * 50) * 5, b.y, 0)
			b.obj.BackgroundTransparency = 0.5 + math.min(1, b.age) * 0.5
		end
	end

	-- Hit-stop and punch zoom, flash, popup. The zoom never goes below 1, so nothing behind the water shows.
	local function celebrate(at: UDim2, order: number, color: Color3, text: string)
		Sfx.play("pop", 0.8 + order * 0.05)
		Sfx.play("catch", 1 + order * 0.06)
		if order >= 5 then
			Sfx.play("boom", 0.9 + order * 0.05)
		end
		local flash = Ui.make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = color,
			BackgroundTransparency = if calm then 0.7 else 0.25,
			BorderSizePixel = 0,
			ZIndex = 9,
			Parent = root,
		})
		Fx.tween(flash, 0.5, { BackgroundTransparency = 1 })
		local popup = Ui.label(text, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.88),
			Size = UDim2.fromScale(0.8, 0.1),
			TextColor3 = color,
			ZIndex = 10,
			Parent = root,
		})
		if not calm then
			zoom.Scale = 1.06 + order * 0.01
			Fx.tween(zoom, 0.4, { Scale = 1 })
			Fx.shockwave(root, at, color, 260 + order * 90)
			Fx.sparks(root, at, color, 6 + order * 4, 140 + order * 30)
			local pop = Ui.make("UIScale", { Scale = 2.4, Parent = popup })
			Fx.tween(pop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end
	local function hideButtons()
		hint.Visible, up.Visible, down.Visible, stop.Visible = false, false, false, false
	end

	local function catch(f: Fish)
		busy = true
		hideButtons()
		local rarity = AnimalStats.rarity[f.tier]
		local color = Color3.fromHex(rarity.color)
		local t0 = os.clock()
		local answer: any = nil
		task.spawn(function()
			answer = pick(f.id) or {}
		end)
		-- the fish holds still and the hook shoots to it
		local area = root.AbsoluteSize
		local center = f.holder.AbsolutePosition + f.holder.AbsoluteSize / 2 - root.AbsolutePosition
		f.holder.Parent = root
		f.holder.Position = UDim2.fromScale(center.X / area.X, center.Y / area.Y)
		f.holder.ZIndex = 7
		-- the bend of the hook lands on the middle of the fish
		local bend = HookModel.BEND * HOOK * area.Y
		strike = Vector2.new((center.X - bend.X) / area.X, (center.Y - bend.Y) / area.Y)
		Sfx.play("splash", 1.3)
		task.wait(0.22)
		while answer == nil do
			task.wait()
		end
		if answer.result == nil then
			f.holder:Destroy()
			strike = nil -- the hook swings back
			if answer.closed then
				done = true
				return
			end
			hint.Text, stop.Visible = "It got away! Try the next one", true
			busy = false
			showZone()
			return
		end
		-- hooked: it jumps onto the hook, its rarity shows, then the line pulls it up out of the view
		local name = if f.tier == "Secret" then "???" else AnimalStats.speciesName(f.species)
		Fx.tween(f.holder, 0.3, { Size = UDim2.fromScale(0.42, 0.42) }, Enum.EasingStyle.Back)
		celebrate(f.holder.Position, rarity.order, color, `{f.tier:upper()} CATCH!  {name}`)
		task.wait(math.max(0.3, CATCH_BEAT - 0.4 - (os.clock() - t0)))
		reeling = true
		local info = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local lift = UDim2.fromScale(0, -center.Y / area.Y - 0.35)
		TweenService:Create(f.holder, info, { Position = f.holder.Position + lift }):Play()
		TweenService:Create(lure.holder, info, { Position = lure.holder.Position + lift }):Play()
		TweenService:Create(line, info, { Size = UDim2.new(0, 3, 0, 0) }):Play()
		task.wait(0.2)
		outcome = answer
		done = true
	end

	local function fishAt(point: Vector2): Fish?
		local best, bestDist = nil, math.huge
		for _, f in fishes do
			local size = f.holder.AbsoluteSize
			local dist = (f.holder.AbsolutePosition + size / 2 - point).Magnitude
			if f.page == current and dist < size.X / 2 + 16 and dist < bestDist then
				best, bestDist = f, dist
			end
		end
		return best
	end
	local function take(f: Fish?)
		if f and not (plunging or busy or done) then
			table.remove(fishes, table.find(fishes, f))
			task.spawn(catch, f)
		end
	end

	-- ---------------------------------------------------------------- input
	local function onButton(point: Vector2): boolean
		for _, b in { up, down, stop } do
			local p, s = b.AbsolutePosition, b.AbsoluteSize
			if b.Visible and point.X >= p.X and point.X <= p.X + s.X and point.Y >= p.Y and point.Y <= p.Y + s.Y then
				return true
			end
		end
		return false
	end
	local function isPointer(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	local conns = {
		UserInputService.InputBegan:Connect(function(input)
			local key = input.KeyCode
			if isPointer(input) then
				local point = Vector2.new(input.Position.X, input.Position.Y)
				if not onButton(point) then
					if input.UserInputType == Enum.UserInputType.Touch then
						aimX = math.clamp(point.X / root.AbsoluteSize.X, 0.04, 0.96)
					end
					take(fishAt(point))
				end
			elseif key == Enum.KeyCode.W or key == Enum.KeyCode.Up or key == Enum.KeyCode.DPadUp then
				go(-1)
			elseif key == Enum.KeyCode.S or key == Enum.KeyCode.Down or key == Enum.KeyCode.DPadDown then
				go(1)
			elseif key == Enum.KeyCode.ButtonA then
				local point = reticle.AbsolutePosition + reticle.AbsoluteSize / 2
				take(fishAt(point))
			elseif key == Enum.KeyCode.ButtonB and not busy then
				done = true
			end
		end),
	}

	-- ---------------------------------------------------------------- every frame
	local startPos, startAt = pos, os.clock()
	local pages = current - pos
	local plunge = if calm
		then 0.2
		elseif dive.newZone then math.max(1.6, math.min(0.9 + pages * 0.55, 3 + pages * 0.1))
		else 0.7 -- 16 zones: 4.5 s, each zone name still readable
	local passed = math.floor(pos)
	local sunk = 0 -- repeat dives: 0 -> 1 ease-out, drives the number from 0 m
	Sfx.ambience("underwater")
	table.insert(
		conns,
		RunService.RenderStepped:Connect(function(dt)
			local now = os.clock()
			local before = pos
			if plunging then
				local k = math.min(1, (now - startAt) / plunge)
				local e = if dive.newZone then k * k * (3 - 2 * k) else 1 - (1 - k) ^ 3
				pos = startPos + pages * e
				sunk = e
				if math.floor(pos) > passed and dive.newZone then -- sinking past an older region
					passed = math.floor(pos)
					zoneLabel.Text = eggs[math.clamp(passed, 1, #eggs)].name
					punch(zoneScale, 1.3)
					Sfx.play("tick", 0.7 + math.min(passed, 12) * 0.06)
				end
				if k >= 1 then
					plunging = false
					showZone()
					punch(depthScale, 1.35) -- lands on the final depth
					if dive.newZone then
						local color = Color3.fromHex(eggs[current].color)
						local banner = Ui.label(`🌊 NEW ZONE!\n{eggs[current].name}`, {
							AnchorPoint = Vector2.new(0.5, 0.5),
							Position = UDim2.fromScale(0.5, 0.45),
							Size = UDim2.fromScale(0.7, 0.26),
							TextColor3 = color:Lerp(WHITE, 0.3),
							ZIndex = 10,
							Parent = root,
						})
						local s = Ui.make("UIScale", { Scale = if calm then 1 else 2, Parent = banner })
						Fx.tween(s, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
						Sfx.play("boom", 1.1)
						task.delay(1.6, function()
							Fx.tween(s, 0.25, { Scale = 0 })
							task.wait(0.25)
							banner:Destroy()
						end)
					end
				end
			else
				-- W / Up and S / Down held: one region after the other
				local pad1 = Enum.UserInputType.Gamepad1
				local w = UserInputService:IsKeyDown(Enum.KeyCode.W)
					or UserInputService:IsKeyDown(Enum.KeyCode.Up)
					or UserInputService:IsGamepadButtonDown(pad1, Enum.KeyCode.DPadUp)
				local s = UserInputService:IsKeyDown(Enum.KeyCode.S)
					or UserInputService:IsKeyDown(Enum.KeyCode.Down)
					or UserInputService:IsGamepadButtonDown(pad1, Enum.KeyCode.DPadDown)
				if w == s then
					held = 0
				elseif now > stepAt then
					go(if w then -1 else 1)
					held += 1
					if held > 2 then -- a long hold speeds up: 16 regions at 0.5 s each is too slow
						stepAt = now + HOLD_STEP / 2.5
					end
				end
				local target = if now < peekUntil then deepest + 0.3 else goal
				pos += (target - pos) * (1 - math.exp(-8 * dt))
				local near = math.clamp(math.round(pos), 1, deepest)
				if near ~= current and not busy then
					current = near
					showZone()
					hint.Text = catchHint()
					onZone(eggs[current].id)
				end
			end
			sea.Position = UDim2.fromScale(0, 1 - pos)

			-- depth between the tops of the two regions in view
			local at = math.clamp(pos, 1, #eggs)
			local i = math.floor(at)
			local from, to = eggs[i].minDepth, if eggs[i + 1] then eggs[i + 1].minDepth else eggs[i].minDepth
			depthLabel.Text = NumberFormat.meters(
				if plunging and (calm or not dive.newZone)
					then eggs[current].minDepth * (if calm then 1 else sunk)
					else from + (to - from) * (at - i)
			)

			local speed = math.abs(pos - before) / math.max(dt, 1e-3)
			for _, s in specks do
				s.y -= dt * s.speed + (pos - before) * (if s.line then 1.4 else 1)
				if s.y < -0.2 then
					s.y, s.x = 1.15, rng:NextNumber(0.02, 0.98)
				elseif s.y > 1.2 then
					s.y, s.x = -0.15, rng:NextNumber(0.02, 0.98)
				end
				s.obj.Position = UDim2.new(s.x, if s.line then 0 else math.sin(now * 2 + s.x * 40) * 6, s.y, 0)
				if s.line then
					s.obj.BackgroundTransparency = 1 - math.clamp((speed - 0.6) * 0.3, 0, 0.45)
				end
			end
			for page, list in weeds do
				if math.abs(page - pos) < 1 and not calm then
					for k, w in list do
						w.Rotation = math.sin(now * 1.1 + k) * 5
					end
				end
			end

			for _ = 1, #queue do
				local q = table.remove(queue, 1) :: any
				spawn(q.msg, q.at)
			end
			for index = #fishes, 1, -1 do
				local f = fishes[index]
				local k = (now - f.at) / CROSS
				if k >= 1 or (f.page ~= current and math.abs(f.page - pos) >= 1) then
					f.holder:Destroy()
					table.remove(fishes, index)
					continue
				end
				local x = -0.12 + 1.24 * k
				f.holder.Position = UDim2.fromScale(
					if f.dir > 0 then x else 1 - x,
					f.page - 1 + f.lane + math.sin(now * 1.4 + f.beat) * 0.018
				)
				local yaw = if f.dir > 0 then YAW_RIGHT else YAW_LEFT
				f.model:PivotTo(CFrame.Angles(0, yaw + math.sin(now * 2 + f.beat) * 0.12, 0))
				if f.rig then
					Swim.pose(f.rig, now * f.rig.rate + f.beat, 1)
				end
			end

			-- the hook glides after the mouse, the finger or the gamepad aim
			if Ui.input == "Gamepad" then
				aimX = reticle.Position.X.Scale
			elseif Ui.input ~= "Touch" then
				aimX = math.clamp(UserInputService:GetMouseLocation().X / root.AbsoluteSize.X, 0.04, 0.96)
			end
			if Ui.input ~= seenInput then -- the player picked up another device
				seenInput = Ui.input
				if not (plunging or busy) then
					hint.Text = catchHint()
					showZone()
				end
			end
			if not reeling then
				moveLure(now, dt, math.clamp(speed * 0.5, 0, 1))
			end
			reticle.Visible = Ui.input == "Gamepad" and not busy
			if reticle.Visible then
				for _, input in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
					if input.KeyCode == Enum.KeyCode.Thumbstick1 and input.Position.Magnitude > 0.15 then
						local p = reticle.Position
						reticle.Position = UDim2.fromScale(
							math.clamp(p.X.Scale + input.Position.X * dt * 0.7, 0.03, 0.97),
							math.clamp(p.Y.Scale - input.Position.Y * dt * 1.1, 0.05, 0.95)
						)
					end
				end
			end
		end)
	)

	while not done do
		if player.Character ~= character or stopped() then
			done = true
		end
		task.wait()
	end
	if outcome then
		task.wait(0.15) -- the line is pulling it up
		Cover.show(Color3.fromHex(eggs[current].deep), 0.2)
	end
	for _, c in conns do
		c:Disconnect()
	end
	Sfx.ambience(nil)
	gui:Destroy()
	return outcome
end

return DiveScene
