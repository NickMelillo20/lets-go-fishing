--!strict
-- Hatch sequence: egg shake for hatchSeconds (skippable), flash, then the result:
-- one hatch = big card with a spinning 3D preview; a batch = grid of small cards.
-- Shows exactly the server result with its real odds ("1 in X"); no fake near-misses. Reduced motion: no shake, flash or confetti.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local preview = require(script.Parent.AnimalPreview)
local Sfx = require(script.Parent.Sfx)
local EggModel = require(script.Parent.EggModel)

local CARD_SECONDS = 10

local function confetti(screen: ScreenGui, color: Color3)
	local rng = Random.new()
	for _ = 1, 50 do
		local piece = Ui.make("Frame", {
			BackgroundColor3 = if rng:NextNumber() < 0.5 then color else Color3.fromHSV(rng:NextNumber(), 0.7, 1),
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(rng:NextInteger(8, 14), rng:NextInteger(12, 20)),
			Position = UDim2.new(rng:NextNumber(), 0, -0.05, 0),
			Rotation = rng:NextNumber(0, 360),
			ZIndex = 10,
			Parent = screen,
		})
		local t = TweenService:Create(
			piece,
			TweenInfo.new(rng:NextNumber(1.5, 2.8), Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{
				Position = UDim2.new(piece.Position.X.Scale + rng:NextNumber(-0.1, 0.1), 0, 1.05, 0),
				Rotation = piece.Rotation + rng:NextNumber(-360, 360),
			}
		)
		t.Completed:Connect(function()
			piece:Destroy()
		end)
		t:Play()
	end
end

-- Spinning light rays behind a reveal: spokes through the center, faded at both ends.
local function rays(parent: Instance, color: Color3, position: UDim2, size: number): Frame
	local holder = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	for i = 0, 11 do
		Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0, size * 0.09, 1, 0),
			Rotation = i * 15,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Parent = holder,
		}, {
			Ui.make("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0.35),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		})
	end
	return holder
end

-- Black bars that slide in at the top and bottom, like a cutscene.
local function letterbox(screen: ScreenGui, reduced: boolean): TextLabel
	local h = 0.1
	for _, top in { true, false } do
		local bar = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0, if top then 0 else 1),
			Position = UDim2.fromScale(0, if top then 0 else 1),
			Size = UDim2.fromScale(1, if reduced then h else 0),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
			ZIndex = 4,
			Parent = screen,
		})
		TweenService:Create(bar, TweenInfo.new(0.3), { Size = UDim2.fromScale(1, h) }):Play()
	end
	return Ui.label(Ui.prompt("CLICK TO CONTINUE", "PRESS A TO CONTINUE", "TAP TO CONTINUE"), {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.new(0.5, 0, 0.05, 0),
		TextColor3 = Color3.fromRGB(200, 200, 200),
		ZIndex = 5,
		Parent = screen,
	})
end

local function tween(
	obj: Instance,
	seconds: number,
	props: { [string]: any },
	style: Enum.EasingStyle?,
	dir: Enum.EasingDirection?
)
	local t = TweenService:Create(
		obj,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		props
	)
	t:Play()
	return t
end

-- Expanding ring that fades out (shockwave).
local function shockwave(parent: Instance, position: UDim2, color: Color3, size: number)
	local ring = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(40, 40),
		BackgroundTransparency = 1,
		ZIndex = 6,
		Parent = parent,
	}, { Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local stroke = Ui.make("UIStroke", { Color = color, Thickness = 10, Parent = ring })
	tween(ring, 0.5, { Size = UDim2.fromOffset(size, size) })
	tween(stroke, 0.5, { Thickness = 0, Transparency = 1 })
	task.delay(0.55, function()
		ring:Destroy()
	end)
end

-- Sparks flying out from a point.
local function sparks(parent: Instance, position: UDim2, color: Color3, count: number, reach: number)
	local rng = Random.new()
	for i = 1, count do
		local a = (i / count) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local d = reach * rng:NextNumber(0.6, 1.1)
		local size = rng:NextInteger(8, 16)
		local spark = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = position,
			Size = UDim2.fromOffset(size, size),
			Rotation = math.deg(a) + 45,
			BackgroundColor3 = if rng:NextNumber() < 0.7 then color else Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 7,
			Parent = parent,
		})
		tween(spark, rng:NextNumber(0.45, 0.7), {
			Position = position + UDim2.fromOffset(math.cos(a) * d, math.sin(a) * d),
			Size = UDim2.fromOffset(2, 2),
			BackgroundTransparency = 1,
		})
		task.delay(0.75, function()
			spark:Destroy()
		end)
	end
end

-- Shake a frame around its resting position for `seconds`.
local function shakeFrame(frame: GuiObject, amp: number, seconds: number)
	local home = frame.Position
	local rng = Random.new()
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < seconds and frame.Parent do
			local k = 1 - (os.clock() - t0) / seconds
			frame.Position = home + UDim2.fromOffset(rng:NextNumber(-amp, amp) * k, rng:NextNumber(-amp, amp) * k)
			task.wait()
		end
		frame.Position = home
	end)
end

local function tagLine(animal: any, oneIn: number?): string
	local tags = {}
	if animal.mutation ~= "None" then
		table.insert(tags, animal.mutation)
	end
	if animal.size ~= "Normal" then
		table.insert(tags, animal.size)
	end
	if oneIn then
		table.insert(tags, `1 in {NumberFormat.short(oneIn)}`)
	end
	return if #tags > 0 then table.concat(tags, " • ") else "Normal size"
end

-- quality ladder, Normal first (Config/Shines is rarest first)
local TIERS = table.clone(AnimalStats.shines)
table.sort(TIERS, function(a, b)
	return a.oneIn < b.oneIn
end)
local SHAKE = 0.6 -- s per egg shake in the quality climb

-- The egg's own quality roll (server sends result.quality; older results carry it on the animal).
local function qualityOf(r: any): any
	local a = r.animal
	return r.quality or { shine = a.shine, size = a.size, mutation = a.mutation }
end

-- "SHINY! ×3  1/64" (Normal: "Normal")
local function qualityText(shine: string?): string
	local t = AnimalStats.shine[shine or "None"]
	if t.oneIn <= 1 then
		return "Normal"
	end
	return `{string.upper(t.name)}! ×{t.incomeMult}  1/{NumberFormat.short(t.oneIn)}`
end

local function extraFlair(q: any): boolean
	return (q.size ~= nil and q.size ~= "Normal") or (q.mutation ~= nil and q.mutation ~= "None")
end

local function extraText(q: any): string
	local t = {}
	if q.size ~= nil and q.size ~= "Normal" then
		table.insert(t, q.size)
	end
	if q.mutation ~= nil and q.mutation ~= "None" then
		table.insert(t, q.mutation)
	end
	return table.concat(t, " • ")
end

local Reveal = {}

-- climb: the cast flow (one result): the egg climbs rarity tiers instead of shaking, and the
-- reveal closes itself sooner. onClose runs when the reveal is gone.
function Reveal.play(results: { any }, hatchSeconds: number, eggId: string, climb: boolean?, onClose: (() -> ())?)
	Ui.closePanel()
	local reduced = State.data ~= nil and State.data.settings.reducedMotion == true
	local egg = AnimalStats.egg[eggId]
	local best = results[1].animal
	for _, r in results do
		if AnimalStats.rarity[r.animal.rarity].order > AnimalStats.rarity[best.rarity].order then
			best = r.animal
		end
	end
	local bestRarity = AnimalStats.rarity[best.rarity]
	local bestColor = Color3.fromHex(bestRarity.color)
	local bestQ = qualityOf(results[1])
	for _, r in results do
		local q = qualityOf(r)
		if AnimalStats.shineRank(q.shine) > AnimalStats.shineRank(bestQ.shine) then
			bestQ = q
		end
	end
	bestQ.shine = bestQ.shine or "None"
	local qRank = AnimalStats.shineRank(bestQ.shine)
	local qColor = if qRank > 0 then Color3.fromHex(AnimalStats.shine[bestQ.shine].color :: string) else bestColor
	local qPower = 2 + qRank * 3 + (if extraFlair(bestQ) then 1 else 0) -- 2..9, egg pop strength
	local shakeOn = State.data == nil or State.data.settings.screenShake ~= false

	local screen = Ui.screen("Reveal", 15)
	screen.IgnoreGuiInset = true -- letterbox bars reach the very top
	Ui.make("Frame", {
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.4,
		Size = UDim2.fromScale(1, 1),
		Parent = screen,
	})
	-- radial tint behind the egg that takes each tier's color
	local tint = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromScale(1.6, 1.6),
		SizeConstraint = Enum.SizeConstraint.RelativeXX,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		Parent = screen,
	}, {
		Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Ui.make("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.35),
				NumberSequenceKeypoint.new(0.45, 0.85),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
	local stage = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = screen })

	-- 1. egg: shakes (bag hatch) or climbs rarity tiers (cast hatch)
	local egg3d = EggModel.new(if egg then Color3.fromHex(egg.color) else Color3.new(1, 1, 1), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(260, 260),
		ZIndex = 2,
		Parent = stage,
	})
	local eggFrame = egg3d.holder
	local eggScale = Ui.make("UIScale", { Parent = eggFrame })
	local eggRays = rays(stage, Color3.new(1, 1, 1), UDim2.fromScale(0.5, 0.45), 520)
	local status = Ui.label(if #results > 1 then `Hatching {#results} eggs...` else "Hatching...", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.65, 28),
		Size = UDim2.fromOffset(520, 64),
		ZIndex = 4,
		Parent = stage,
	})
	local statusScale = Ui.make("UIScale", { Parent = status })
	-- Settings: fast reveal, only with the Fast Reveal game pass
	local skipped = State.data ~= nil
		and State.data.settings.skipHatch == true
		and Players.LocalPlayer:GetAttribute("FastReveal") == true
	local skip = Ui.button(Ui.prompt("Skip", "Skip", "Tap to skip"), Ui.colors.panelLight, function()
		skipped = true
	end, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.76),
		Size = UDim2.fromOffset(160, 48),
		Parent = screen,
	})
	-- tap anywhere skips too (after a beat, so a stray tap from the dive doesn't)
	local skipShownAt = os.clock()
	local skipAnywhere = Ui.make("TextButton", {
		BackgroundTransparency = 1,
		Text = "",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 0,
		Parent = screen,
	})
	skipAnywhere.Activated:Connect(function()
		if os.clock() - skipShownAt > 0.3 then
			skipped = true
		end
	end)
	skip.Destroying:Connect(function()
		skipAnywhere:Destroy()
	end)

	local start = os.clock()
	local intensity = 0
	local shake = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local t = now - start
		local amp = if climb then intensity else math.min(1, t / hatchSeconds)
		if not climb then
			egg3d:crack(amp - 0.3)
		end
		egg3d:idle(now, amp, reduced)
		if not reduced then
			-- the egg drifts around the stage a little (calmer as tension builds)
			eggFrame.Position = UDim2.new(0.5, math.sin(t * 0.9) * 40 * (1 - amp), 0.45, math.sin(t * 1.4) * 14)
			eggRays.Rotation = t * 30
		end
	end)
	local function waitFor(seconds: number)
		local t0 = os.clock()
		while not skipped and os.clock() - t0 < seconds do
			task.wait()
		end
	end
	-- The species is what you hooked; the egg is its own roll for QUALITY (Normal / Shiny / Prismatic,
	-- plus size and mutation). Rarity color sets the backdrop; the egg look and the pop follow quality.
	tint.BackgroundColor3 = bestColor
	tint.BackgroundTransparency = 0.6
	if climb then
		-- the luck climb: the egg bounces once per tier. Beat the tier -> BIG bounce, rank up, show its
		-- 1/N; miss -> small bounce and a crack, climb over. Real server result, no fake near-miss.
		-- Fast Reveal skips this. Server timing: FishingService revealAt (SHAKE s per bounce).
		status.Text = "Normal  1/1"
		status.TextColor3 = Color3.new(1, 1, 1)
		for step = 1, qRank + 1 do
			local up = step <= qRank
			local t0 = os.clock()
			while not skipped and os.clock() - t0 < SHAKE do
				local k = (os.clock() - t0) / SHAKE
				intensity = math.sin(k * math.pi) * (if up then 0.5 + step * 0.08 else 0.3)
				task.wait()
			end
			intensity = 0
			if skipped then
				break
			end
			local tier = TIERS[step + 1]
			if up and tier then
				egg3d:setQuality(tier.id)
				status.Text = qualityText(tier.id)
				status.TextColor3 = Color3.fromHex(tier.color :: string)
				Sfx.play("tick", 1.1 + step * 0.15)
				if not reduced then
					eggScale.Scale = 1.25 + step * 0.04
					tween(eggScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
					statusScale.Scale = 1.5
					tween(statusScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
				end
			elseif tier then
				egg3d:crack(0.5) -- missed the next tier: it cracks
				Sfx.play("tick", 0.7)
			end
		end
	else
		waitFor(hatchSeconds)
	end
	-- quality lands: the egg turns gold / rainbow; bigger punch for better quality
	local eggPos = UDim2.fromScale(0.5, 0.45)
	egg3d:setQuality(bestQ.shine)
	status.Text = qualityText(bestQ.shine) .. (if extraFlair(bestQ) then `  + {extraText(bestQ)}` else "")
	status.TextColor3 = qColor
	Sfx.play("tick", 1 + qRank * 0.4)
	if qRank > 0 then
		Sfx.play("tick", 1.6 + qRank * 0.3) -- chime layer (a second one for Prismatic below)
	end
	if not reduced then
		statusScale.Scale = 1.4 + qRank * 0.4
		tween(statusScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		if qRank > 0 then
			eggScale.Scale = 1.3 + qRank * 0.15
			tween(eggScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			shockwave(stage, eggPos, qColor, 400 + qRank * 200)
			sparks(stage, eggPos, qColor, 12 + qRank * 10, 200 + qRank * 60)
		end
		if extraFlair(bestQ) then
			sparks(stage, eggPos, Color3.new(1, 1, 1), 8, 160)
		end
	end
	if qRank >= 5 then
		task.delay(0.15, Sfx.play, "tick", 2.4)
	end
	waitFor(0.5 + qRank * 0.3)
	-- anticipation: the egg cracks all the way and shakes hardest (longer for better quality, none when skipped)
	egg3d:crack(1)
	if not reduced and not skipped then
		intensity = 1
		Sfx.play("tick", 0.6)
		eggScale.Scale = 1.08
		tween(eggScale, 0.2, { Scale = 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		waitFor(0.2 + qRank * 0.15)
	end
	shake:Disconnect()
	-- POP: shell shards fly, ring + sparks in the quality color, louder for better quality
	egg3d:pop(screen, qPower, reduced)
	Sfx.play("pop", 1 + qPower * 0.04)
	if qRank > 0 then
		Sfx.play("boom", 0.9 + qPower * 0.05)
	end
	if not reduced then
		local at = UDim2.fromOffset(
			eggFrame.AbsolutePosition.X + eggFrame.AbsoluteSize.X / 2,
			eggFrame.AbsolutePosition.Y + eggFrame.AbsoluteSize.Y / 2
		)
		sparks(screen, at, qColor, 14 + qPower * 3, 260 + qPower * 25)
		shockwave(screen, at, qColor, 700 + qPower * 80)
		shockwave(screen, at, Color3.new(1, 1, 1), 500)
		if qRank >= 5 and shakeOn then
			shakeFrame(stage, 12, 0.3)
		end
	end
	tint:Destroy()
	eggFrame:Destroy()
	eggRays:Destroy()
	status:Destroy()
	skip:Destroy()

	-- 2. flash
	if not reduced then
		local flash = Ui.make("Frame", {
			BackgroundColor3 = qColor:Lerp(Color3.new(1, 1, 1), 0.6),
			Size = UDim2.fromScale(1, 1),
			ZIndex = 5,
			Parent = screen,
		})
		TweenService:Create(flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
		task.delay(0.6, function()
			flash:Destroy()
		end)
	end

	-- 3. result
	local conns: { RBXScriptConnection } = {}
	local hint = letterbox(screen, reduced)
	local card
	if #results == 1 then
		local animal = results[1].animal
		local shine = AnimalStats.shine[animal.shine or "None"]
		local prismatic = shine.indexAs == "Prismatic"
		local color = Color3.fromHex(AnimalStats.rarity[animal.rarity].color) -- rarity stays the base color
		local shineColor = if shine.color then Color3.fromHex(shine.color) else color
		card = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), -- so the pop-in scales from the center
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Parent = screen,
		})
		local glow = rays(card, shineColor:Lerp(Color3.new(1, 1, 1), 0.5), UDim2.fromScale(0.5, 0.52), 760)
		local _, model = preview(card, animal, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.52),
			Size = UDim2.fromScale(0.42, 0.5),
			ZIndex = 2,
		})
		local angle = 0
		table.insert(
			conns,
			RunService.RenderStepped:Connect(function(dt)
				angle += dt * 0.9
				model:PivotTo(CFrame.Angles(0, angle, 0)) -- ViewportFrame has no physics, so pivot moves every part
				if not reduced then
					glow.Rotation += dt * (if shine.id ~= "None" then 45 else 20)
					if prismatic then
						for i, ray in glow:GetChildren() do
							if ray:IsA("Frame") then
								ray.BackgroundColor3 = Color3.fromHSV((os.clock() * 0.4 + i / 12) % 1, 0.6, 1)
							end
						end
					end
				end
			end)
		)
		if results[1].newDiscovery then
			local text = "📖 NEW IN INDEX!" -- milestone progress lives in Rewards, not here
			Ui.label(text, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.375),
				Size = UDim2.fromScale(0.7, 0.05),
				TextColor3 = Color3.fromHex("#7CFFB0"),
				ZIndex = 4,
				Parent = card,
			})
		end
		-- quality line: the egg's own roll, always shown
		local quality = Ui.label(if shine.id == "None" then "Normal quality" else qualityText(shine.id), {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.31),
			Size = UDim2.fromScale(0.6, if shine.id == "None" then 0.05 else 0.08),
			TextColor3 = if shine.id == "None" then Ui.colors.muted else shineColor,
			ZIndex = 4,
			Parent = card,
		})
		if shine.id ~= "None" then
			local bannerScale = Ui.make("UIScale", { Parent = quality })
			table.insert(
				conns,
				RunService.RenderStepped:Connect(function()
					bannerScale.Scale = 1 + 0.08 * math.sin(os.clock() * 7)
					if prismatic then
						quality.TextColor3 = Color3.fromHSV((os.clock() * 0.5) % 1, 0.55, 1)
					end
				end)
			)
		end
		Ui.label(AnimalStats.fullName(animal):upper(), {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.12),
			Size = UDim2.fromScale(0.8, 0.11),
			ZIndex = 3,
			Parent = card,
		})
		Ui.label(animal.rarity, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.23),
			Size = UDim2.fromScale(0.5, 0.06),
			TextColor3 = color,
			ZIndex = 3,
			Parent = card,
		})
		Ui.label(`+{NumberFormat.short(AnimalStats.income(animal))}/s`, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.71),
			Size = UDim2.fromScale(0.5, 0.075),
			TextColor3 = Ui.colors.money,
			ZIndex = 3,
			Parent = card,
		})
		-- how lucky this was: the real odds of exactly this catch, big and tilted on the card corner
		local oneIn = results[1].oneIn
		if oneIn and oneIn > 1 then
			Ui.label(`1/{NumberFormat.short(oneIn)}`, {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(0.94, 0.4), -- clear of the letterbox bar and the HUD chips
				Size = UDim2.fromScale(0.28, 0.14),
				Rotation = 8,
				TextColor3 = if oneIn >= 1000 then Color3.fromHex("#FF5CF0") else Color3.fromHex("#FFD23D"),
				ZIndex = 4,
				Parent = card,
			})
		end
		Ui.label(tagLine(animal, nil):upper(), {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.79),
			Size = UDim2.fromScale(0.5, 0.055),
			TextColor3 = if AnimalStats.size[animal.size].scale > 1 then Ui.colors.money else Ui.colors.muted,
			ZIndex = 3,
			Parent = card,
		})
	else
		card = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0.9, 0, 0.72, 0),
			BackgroundTransparency = 1,
			Parent = screen,
		}, { Ui.make("UISizeConstraint", { MaxSize = Vector2.new(760, 520) }) })
		Ui.label(`{#results} HATCHED!`, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.new(1, 0, 0, 56),
			Parent = card,
		})
		local grid = Ui.make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 66),
			Size = UDim2.new(1, 0, 1, -66),
			Parent = card,
		}, {
			Ui.make("UIGridLayout", {
				CellSize = UDim2.new(0.2, -10, 0.5, -10),
				CellPadding = UDim2.fromOffset(10, 10),
				SortOrder = Enum.SortOrder.LayoutOrder,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
			}),
		})
		for i, r in results do
			local a = r.animal
			local color = Color3.fromHex(AnimalStats.rarity[a.rarity].color)
			local cell = Ui.make(
				"Frame",
				{ BackgroundColor3 = color:Lerp(Ui.colors.panel, 0.45), LayoutOrder = i, Parent = grid },
				{ Ui.corner(14), Ui.stroke(Ui.colors.ink, 3), Ui.shine() }
			)
			preview(cell, a, { Size = UDim2.fromScale(1, 0.58) })
			Ui.label(a.rarity, {
				Position = UDim2.fromScale(0.05, 0.58),
				Size = UDim2.fromScale(0.9, 0.14),
				TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.3),
				Parent = cell,
			})
			Ui.label(
				AnimalStats.name(a),
				{ Position = UDim2.fromScale(0.05, 0.72), Size = UDim2.fromScale(0.9, 0.13), Parent = cell }
			)
			Ui.label(`+{NumberFormat.short(AnimalStats.income(a))}/s`, {
				Position = UDim2.fromScale(0.05, 0.85),
				Size = UDim2.fromScale(0.9, 0.12),
				TextColor3 = Ui.colors.money,
				Parent = cell,
			})
		end
	end

	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		for _, c in conns do
			c:Disconnect()
		end
		screen:Destroy()
		if onClose then
			onClose()
		end
	end
	-- click anywhere to continue (after a beat, so the hatch click doesn't skip the reveal)
	local shownAt = os.clock()
	Ui.make("TextButton", {
		BackgroundTransparency = 1,
		Text = "",
		Size = UDim2.fromScale(1, 1),
		ZIndex = 10,
		Parent = screen,
	}).Activated
		:Connect(function()
			if os.clock() - shownAt > 0.5 then
				close()
			end
		end)
	-- gamepad: A continues (the full-screen button isn't selectable)
	table.insert(
		conns,
		game:GetService("UserInputService").InputBegan:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.ButtonA and os.clock() - shownAt > 0.5 then
				close()
			end
		end)
	)
	table.insert(
		conns,
		RunService.RenderStepped:Connect(function()
			hint.TextTransparency = 0.25 + 0.25 * math.sin(os.clock() * 4)
		end)
	)

	if not reduced then
		local scale = Ui.make("UIScale", { Scale = 0.2, Parent = card })
		tween(scale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		if bestRarity.order >= 3 then
			confetti(screen, bestColor)
		end
		if bestRarity.order >= 5 then
			task.delay(0.4, confetti, screen, Color3.new(1, 1, 1))
		end
		-- idle breathing on the result card
		table.insert(
			conns,
			RunService.RenderStepped:Connect(function()
				if os.clock() - shownAt > 0.45 then
					scale.Scale = 1 + 0.015 * math.sin(os.clock() * 3)
				end
			end)
		)
	end
	task.delay(if climb then 3 else CARD_SECONDS, close)
end

return Reveal
