--!strict
-- The underwater view of a cast: one still page per region, stacked like the sea. Fish swim in from the left and
-- right and out the other side; there is no timer. The hook (each rod has its own) follows your pointer.
--   * Tap / click a fish: the hook whips to it, the hit lands (hit-stop, flash, burst, shake: CatchFx, bigger for
--     rarer tiers), the fish fights on the hook and the other fish dart away, then the line rips it up.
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
local CatchFx = require(script.Parent.CatchFx)
local Cover = require(script.Parent.Cover)
local HookModel = require(script.Parent.HookModel)
local IndexPanel = require(script.Parent.IndexPanel)
local Icons = require(script.Parent.Icons)
local Fx = require(script.Parent.RevealFx)
local Sfx = require(script.Parent.Sfx)

local CROSS = Economy.fishing.swim.cross
local CATCH_BEAT = 1.3 -- matches FishingService
local LURE_Y = 0.27 -- where the hook hangs until there is a pointer to follow
local SKY_IMAGE = "rbxassetid://138446689298308" -- assets/backgrounds/Sky.png (ChatGPT, 2026-12-21)
local STEER = 16 -- how fast the hook catches up with the pointer: higher = snappier
local HOLD_STEP = 0.5 -- s per region while W / S is held
local HOOK = 0.2 -- size of the hook, part of the screen height
local WHIP = 0.14 -- s the hook takes to snap to a tapped fish (ease in)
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
	flee: Vector2?, -- where it darts to when another fish is hooked (scale, added to its path)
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
	if egg.bg then -- painted backdrop (ChatGPT, user 2026-12-21): edges fade into the gradient, so pages blend
		Ui.make("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Image = egg.bg,
			ScaleType = Enum.ScaleType.Crop,
			ZIndex = 1,
			Parent = page,
		}, {
			Ui.make("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.12, 0),
					NumberSequenceKeypoint.new(0.88, 0),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		})
		return {} -- the painting has its own light, rocks and weed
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
	local shakeOn = not calm and (data == nil or data.settings.screenShake ~= false)
	local eggs = AnimalStats.eggs
	local deepest = if data then #AnimalStats.unlockedRegions(data) else 1
	local current = table.find(eggs, AnimalStats.egg[dive.egg]) :: number
	deepest = math.max(deepest, current)

	IndexPanel.startFishing()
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
	Ui.make("ImageLabel", { -- painted sky, sun and sea surface above region 1, seen on the way in (user 2026-12-21)
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, -1),
		Size = UDim2.fromScale(1, 1),
		Image = SKY_IMAGE,
		ScaleType = Enum.ScaleType.Crop,
		Parent = sea,
	})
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
	if dive.super then -- Super Lucky Cast: golden water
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
		IndexPanel.side(egg.id)
	end
	showZone()

	-- ---------------------------------------------------------------- fish
	local fishes: { Fish } = {}
	local laneAt = rng:NextInteger(1, #LANES)
	local function spawn(msg: any, at: number)
		local page = table.find(eggs, AnimalStats.egg[msg.egg])
		-- a fish of a region just left still swims there, so hopping back never finds it empty
		if page == nil or os.clock() - at > CROSS then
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
			Visible = false, -- the frame loop shows it, posed, when its region is in view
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
		Ui.label(if AnimalStats.isTop(msg.tier) then "???" else AnimalStats.speciesName(msg.species), {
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
	-- the line from the surface and the hook of the equipped rod; its bend follows the pointer. The Fishing Hook upgrade
	-- colors its ring, glow and line
	local line = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = root,
	})
	local hookLevel = if State.data then State.data.upgrades.reel else 0
	local hookColor = Color3.fromHex(Economy.upgrades.reel.colors[hookLevel + 1])
	line.BackgroundColor3 = hookColor:Lerp(WHITE, 0.6)
	local rodId = if State.data then AnimalStats.rod(State.data).id else "Twig"
	local lure = HookModel.new(rodId, hookColor, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(HOOK, HOOK),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ZIndex = 8, -- in front of the fish it catches
		Parent = root,
	}, dive.super == true)
	local lureGlow = Ui.make("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(2.2, 2.2),
		BackgroundTransparency = 1,
		Image = Icons.image("hookGlow") or "rbxasset://textures/particles/sparkles_main.dds",
		ImageColor3 = hookColor,
		ImageTransparency = 0.3,
		ZIndex = 5,
		Parent = lure.holder,
	})
	local trail = {} -- pooled bubbles rising from the lure
	for k = 1, 22 do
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
	-- the middle of the hook, its speed, and where the pointer wants the bend (all scale); lineX = the top of the line,
	-- which trails behind
	local lureX, lureY, velX, velY, lineX = 0.5, -0.1, 0, 0, 0.5
	local aimX, aimY = 0.5, LURE_Y
	local seenInput = Ui.input
	local strike: Vector2? = nil -- where the hook shoots to (scale); nil = it hangs and follows the pointer
	local strikeFrom, strikeAt = Vector2.zero, 0
	local stretch, tug = 0, 0 -- the hook pulled long by the whip (part of its height); degrees the hooked fish tugs it
	local fx = CatchFx.new(root, calm)
	local hooked: Fish? = nil -- the fish on the hook: it squashes, fights and grows
	local hookedAt, freezeUntil = 0, 0
	local function placeLure()
		lure.holder.Position = UDim2.fromScale(lureX, lureY)
		local grown = HOOK * (1 + stretch * 0.4)
		lure.holder.Size = UDim2.fromScale(grown, grown)
	end
	-- a straight line from the surface to the ring, wherever the hook hangs and however it leans
	local function placeLine()
		local area = root.AbsoluteSize
		local lean, reach = math.rad(lure.holder.Rotation), HookModel.EYE * lure.holder.Size.Y.Scale * area.Y
		local ring = Vector2.new(lureX * area.X + math.sin(lean) * reach, lureY * area.Y - math.cos(lean) * reach)
		local top = Vector2.new(lineX * area.X, -4)
		line.Visible = ring.Y > 0
		line.Position = UDim2.fromOffset((top.X + ring.X) / 2, (top.Y + ring.Y) / 2)
		line.Size = UDim2.fromOffset(3 + math.max(0, stretch) * 6, (ring - top).Magnitude)
		line.Rotation = math.deg(math.atan2(top.X - ring.X, ring.Y - top.Y))
	end
	local function moveLure(now: number, dt: number, sink: number)
		if reeling then
			lureY = lure.holder.Position.Y.Scale -- the pull-up tween owns the hook: only the bubbles follow it
		elseif strike then
			-- the whip: it hangs for a blink, then snaps (ease in), pulled long on the way and squashed on landing
			local t = now - strikeAt
			local k = math.min(1, t / WHIP)
			local e = k * k * k
			lureX = strikeFrom.X + (strike.X - strikeFrom.X) * e
			lureY = strikeFrom.Y + (strike.Y - strikeFrom.Y) * e
			velX, velY = 0, 0
			local tilt = 0
			if calm then
				stretch = 0
			elseif k < 1 then
				stretch = 0.5 * k * k
				tilt = math.clamp((strikeFrom.X - strike.X) * 60, -28, 28) * math.sin(math.pi * k)
			else
				stretch = -0.25 * math.exp(-14 * (t - WHIP)) * math.cos(34 * (t - WHIP))
			end
			placeLure()
			lure.holder.Rotation = tilt + tug
		else
			-- critically damped spring: right behind the pointer, settles without overshoot
			local step = math.min(dt, 1 / 30)
			local bend = HookModel.BEND * HOOK
			local toX = aimX - bend.X * root.AbsoluteSize.Y / math.max(1, root.AbsoluteSize.X)
			local toY = aimY - bend.Y + (if calm then 0 else math.sin(now * 1.6) * 0.006)
			if plunging then -- it hangs in the middle of the view while the sea rushes by
				toX, toY = 0.5, LURE_Y + sink * 0.1
			end
			local spring = if plunging then 5 else STEER
			velX += (spring * spring * (toX - lureX) - 2 * spring * velX) * step
			velY += (spring * spring * (toY - lureY) - 2 * spring * velY) * step
			lureX += velX * step
			lureY += velY * step
			stretch = 0
			placeLure()
			-- it swings back against the move, and turns so its side shows
			local swing = if calm then 0 else math.clamp(velX * -16, -24, 24) + math.sin(now * 1.6) * 3
			lure.holder.Rotation += (swing - lure.holder.Rotation) * (1 - math.exp(-14 * dt))
			lure:turn(if calm then 0.3 else 0.3 + math.sin(now * 0.9) * 0.25 + math.clamp(velX * 0.5, -0.6, 0.6))
		end
		lineX += (lureX - lineX) * (1 - math.exp(-6 * dt))
		placeLine()
		lureGlow.Rotation = now * 60
		trailNext -= dt
		if trailNext <= 0 then
			-- a stream of bubbles while the line rips the fish up
			trailNext = if reeling then 0.02 else 0.1 - sink * 0.05
			trailIndex = trailIndex % #trail + 1
			local b = trail[trailIndex]
			local spread = if reeling then 0.035 else 0.01
			b.x, b.y, b.age = lureX + rng:NextNumber(-spread, spread), lureY + 0.03, 0
		end
		for _, b in trail do
			b.age += dt
			b.y -= dt * (0.08 + sink * 0.25)
			b.obj.Visible = b.age < 1
			b.obj.Position = UDim2.new(b.x, math.sin(b.age * 9 + b.x * 50) * 5, b.y, 0)
			b.obj.BackgroundTransparency = 0.5 + math.min(1, b.age) * 0.5
		end
	end

	-- The tier and name of the catch slam in under the fight. An opaque backing: the sea is already under it
	-- (ZIndex 1 vs 10), but a see-through label let swimmer names show between its letters (BUGS B7).
	local function catchBanner(color: Color3, text: string)
		local popup = Ui.label(text, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.88),
			Size = UDim2.fromScale(0.8, 0.1),
			TextColor3 = color,
			BackgroundColor3 = Ui.colors.ink,
			BackgroundTransparency = 0.15,
			ZIndex = 10,
			Parent = root,
		})
		Ui.make("UICorner", { CornerRadius = UDim.new(0.3, 0), Parent = popup })
		if not calm then
			local pop = Ui.make("UIScale", { Scale = 2.6, Parent = popup })
			Fx.tween(pop, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end
	local function hideButtons()
		hint.Visible, up.Visible, down.Visible, stop.Visible = false, false, false, false
		IndexPanel.side(nil) -- the catch and the hatch have the whole screen
	end

	local answer: any = nil -- the server's reply to the running catch
	local function catch(f: Fish)
		busy = true
		hideButtons()
		local rarity = AnimalStats.rarity[f.tier]
		local order = rarity.order
		local color = Color3.fromHex(rarity.color)
		local t0 = os.clock()
		answer = nil
		task.spawn(function()
			local ok, res = pcall(pick, f.id)
			answer = if ok and res then res else {}
		end)
		-- anticipation: the fish holds still and the hook whips to it
		local area = root.AbsoluteSize
		local center = f.holder.AbsolutePosition + f.holder.AbsoluteSize / 2 - root.AbsolutePosition
		f.holder.Parent = root
		f.holder.Position = UDim2.fromScale(center.X / area.X, center.Y / area.Y)
		f.holder.ZIndex = 7
		-- the bend of the hook lands on the middle of the fish
		local bend = HookModel.BEND * HOOK * area.Y
		strikeFrom, strikeAt = Vector2.new(lureX, lureY), t0
		strike = Vector2.new((center.X - bend.X) / area.X, (center.Y - bend.Y) / area.Y)
		fx:whip(Vector2.new(lureX * area.X, lureY * area.Y), center)
		Sfx.play("cast_whoosh", 1.5)
		task.wait(WHIP + 0.04)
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
		-- impact: white flash on the fish and the view punches in, frozen for a blink (longer for rarer tiers)
		local name = if AnimalStats.isTop(f.tier) then "???" else AnimalStats.speciesName(f.species)
		local at = f.holder.Position
		for _, child in f.holder:GetChildren() do
			if child:IsA("TextLabel") then
				child.Visible = false -- the banner says both; squashed text looks broken
			end
		end
		Sfx.play("catch", 1 + order * 0.06)
		Sfx.play("fish_bite", 0.9 + order * 0.04)
		if order >= 3 then
			Sfx.play("luck_pop", 0.9 + order * 0.05)
		end
		fx:flash(at, f.holder.AbsoluteSize.Y * 1.6)
		if not calm then
			local hold = 0.05 + order * 0.012 -- Common 0.06 s, Secret 0.13 s
			zoom.Scale = 1.07 + order * 0.012 -- never below 1, so nothing behind the water shows
			freezeUntil = os.clock() + hold
			task.wait(hold)
			Fx.tween(zoom, 0.45, { Scale = 1 })
			-- the other fish dart away from the hit, the near ones furthest
			for _, other in fishes do
				local p = other.holder.Position
				local away = Vector2.new(p.X.Scale - at.X.Scale, p.Y.Scale + 1 - pos - at.Y.Scale)
				local dist = math.max(away.Magnitude, 0.05)
				other.flee = away / dist * Vector2.new(1, 0.6) * (0.22 / (1 + dist * 3))
			end
		end
		-- burst: ring, sparkles, bubbles, tier tint, shake, "HOOKED!"; the fish squashes and fights on the hook
		hooked, hookedAt = f, os.clock()
		if order >= 5 then
			Sfx.play("egg_slam", 0.9 + order * 0.05)
		end
		fx:burst(at, order, color, shakeOn)
		task.delay(0.1, catchBanner, color, `{f.tier:upper()} CATCH!  {name}`)
		task.wait(math.max(0.3, CATCH_BEAT - 0.4 - (os.clock() - t0)))
		-- the yank: it dips, then the line rips it up out of the view with a streak and a stream of bubbles
		reeling = true
		fx:leave()
		Sfx.play("cast_whoosh", 0.8)
		Sfx.play("splash", 1.5)
		if not calm then
			local streak = Ui.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.45, 0),
				BackgroundColor3 = color:Lerp(WHITE, 0.4),
				BorderSizePixel = 0,
				ZIndex = 0,
				Parent = f.holder,
			}, { Ui.make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.35, 1) }) })
			Fx.tween(streak, 0.3, { Size = UDim2.fromScale(0.3, 3) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		local info =
			TweenInfo.new(0.34, if calm then Enum.EasingStyle.Quad else Enum.EasingStyle.Back, Enum.EasingDirection.In)
		local lift = UDim2.fromScale(0, -center.Y / area.Y - 0.35)
		TweenService:Create(f.holder, info, { Position = f.holder.Position + lift }):Play()
		TweenService:Create(lure.holder, info, { Position = lure.holder.Position + lift }):Play()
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
			task.spawn(function()
				-- the server has closed the dive by now: an error in the effects must not leave it stuck
				local ok = xpcall(catch, function(err)
					warn("[DiveScene] catch failed: " .. debug.traceback(tostring(err), 2))
				end, f)
				if not ok then
					while answer == nil and not done do
						task.wait()
					end
					if answer and answer.result ~= nil then
						outcome = answer -- the fish is caught: the hatch still plays
					end
					done = true
				end
			end)
		end
	end

	-- ---------------------------------------------------------------- input
	local function onButton(point: Vector2): boolean
		for _, b in { up, down, stop, table.unpack(IndexPanel.sideParts()) } :: { GuiObject } do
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
	local function aimAt(point: Vector2)
		local area = root.AbsoluteSize
		aimX, aimY = math.clamp(point.X / area.X, 0.02, 0.98), math.clamp(point.Y / area.Y, 0.1, 0.95)
	end
	local conns = {
		UserInputService.InputChanged:Connect(function(input) -- a finger that slides pulls the hook along
			if input.UserInputType == Enum.UserInputType.Touch then
				local point = Vector2.new(input.Position.X, input.Position.Y)
				if not onButton(point) then
					aimAt(point - root.AbsolutePosition) -- input positions leave out the top bar
				end
			end
		end),
		UserInputService.InputBegan:Connect(function(input, processed)
			-- typing in chat must not change region or catch a fish
			if
				UserInputService:GetFocusedTextBox()
				or (processed and input.UserInputType == Enum.UserInputType.Keyboard)
			then
				return
			end
			local key = input.KeyCode
			if isPointer(input) then
				local point = Vector2.new(input.Position.X, input.Position.Y)
				if not onButton(point) then
					if input.UserInputType == Enum.UserInputType.Touch then
						aimAt(point - root.AbsolutePosition) -- input positions leave out the top bar
					end
					take(fishAt(point))
				end
			elseif key == Enum.KeyCode.W or key == Enum.KeyCode.Up or key == Enum.KeyCode.DPadUp then
				go(-1)
			elseif key == Enum.KeyCode.S or key == Enum.KeyCode.Down or key == Enum.KeyCode.DPadDown then
				go(1)
			elseif key == Enum.KeyCode.ButtonA then
				local point = reticle.AbsolutePosition + reticle.AbsoluteSize / 2
				if not onButton(point) then
					take(fishAt(point))
				end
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
	local poseAt = 0 -- touch: next time the fish are posed
	local sunk = 0 -- repeat dives: 0 -> 1 ease-out, drives the number from 0 m
	Sfx.ambience("underwater")
	table.insert(
		conns,
		RunService.RenderStepped:Connect(function(dt)
			local now = os.clock()
			if now < freezeUntil then -- hit-stop: the whole view holds for a blink
				return
			end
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
					Sfx.play("bobber", 0.8 + math.min(passed, 12) * 0.06)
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
						Sfx.play("new_region")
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
				local typing = UserInputService:GetFocusedTextBox() ~= nil
				local w = not typing
					and (
						UserInputService:IsKeyDown(Enum.KeyCode.W)
						or UserInputService:IsKeyDown(Enum.KeyCode.Up)
						or UserInputService:IsGamepadButtonDown(pad1, Enum.KeyCode.DPadUp)
					)
				local s = not typing
					and (
						UserInputService:IsKeyDown(Enum.KeyCode.S)
						or UserInputService:IsKeyDown(Enum.KeyCode.Down)
						or UserInputService:IsGamepadButtonDown(pad1, Enum.KeyCode.DPadDown)
					)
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
				if math.abs(target - pos) < 1e-3 then -- snap: the easing never lands, and the depth read 2,499m for 2,500m
					pos = target
				end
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
				-- the cast's first fish (msg.k) are already k of the way across when the plunge lands
				spawn(q.msg, if q.msg.k then math.max(now, startAt + plunge - 0.4) - q.msg.k * CROSS else q.at)
			end
			-- phones pose at 30 Hz (a little under 1/30 s, so 60 fps frames land on every second one); they glide every frame
			local posing = Ui.input ~= "Touch" or now >= poseAt
			if posing then
				poseAt = now + 1 / 40
			end
			for index = #fishes, 1, -1 do
				local f = fishes[index]
				local k = (now - f.at) / CROSS
				if k >= 1 then -- fish of the other regions keep swimming, so a region you hop back to is not empty
					f.holder:Destroy()
					table.remove(fishes, index)
					continue
				end
				local x = -0.12 + 1.24 * k
				local flee = f.flee
				local dart = if flee then 1 - (1 - math.min(1, (now - hookedAt) / 0.4)) ^ 3 else 0
				f.holder.Position = UDim2.fromScale(
					(if f.dir > 0 then x else 1 - x) + (if flee then flee.X * dart else 0),
					f.page - 1 + f.lane + math.sin(now * 1.4 + f.beat) * 0.018 + (if flee then flee.Y * dart else 0)
				)
				-- another region, out of view: not drawn or posed, but it swims on, so scrolling there finds it in place
				local shown = math.abs(f.page - pos) < 1
				local appears = shown and not f.holder.Visible
				f.holder.Visible = shown
				if shown and (posing or appears) then
					local yaw = if f.dir > 0 then YAW_RIGHT else YAW_LEFT
					f.model:PivotTo(CFrame.Angles(0, yaw + math.sin(now * 2 + f.beat) * 0.12, 0))
					if f.rig then
						Swim.pose(f.rig, now * f.rig.rate + f.beat, 1)
					end
				end
			end
			local h = hooked
			if h then
				-- squash on the hit, spring back larger, then thrash; pulled long while the line rips it up
				local t = now - hookedAt
				local base = 0.31 + 0.1 * (1 - math.exp(-12 * t))
				local s = if calm
					then 1
					else (1 + 0.32 * math.exp(-7 * t) * math.cos(26 * t)) * (if reeling then 0.8 else 1)
				local wiggle = if calm then 0 else math.sin(t * 34) * (5 + 9 * math.exp(-3 * t))
				h.holder.Size = UDim2.fromScale(base * s, base / s)
				h.holder.Rotation = wiggle
				tug = wiggle * 0.5
				local yaw = if h.dir > 0 then YAW_RIGHT else YAW_LEFT
				h.model:PivotTo(CFrame.Angles(0, yaw + (if calm then 0 else math.sin(t * 30) * 0.3), 0))
				if h.rig then
					Swim.pose(h.rig, now * h.rig.rate * 3 + h.beat, 1)
				end
			end

			-- the hook follows the mouse, the finger or the gamepad aim
			if Ui.input == "Gamepad" then
				aimX, aimY = reticle.Position.X.Scale, reticle.Position.Y.Scale
			elseif Ui.input ~= "Touch" then
				aimAt(UserInputService:GetMouseLocation())
			end
			if Ui.input ~= seenInput then -- the player picked up another device
				seenInput = Ui.input
				if not (plunging or busy) then
					hint.Text = catchHint()
					showZone()
				end
			end
			moveLure(now, dt, math.clamp(speed * 0.5, 0, 1))
			fx:step(now)
			-- shake inside what the punch zoom hides, so no edge of the view shows
			local size = gui.AbsoluteSize
			local shakeX, shakeY = fx:shake(now, (zoom.Scale - 1) * math.min(size.X, size.Y) / 2)
			root.Position = UDim2.new(0.5, shakeX, 0.5, shakeY)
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
	IndexPanel.side(nil)
	Sfx.ambience(nil)
	gui:Destroy()
	return outcome
end

return DiveScene
