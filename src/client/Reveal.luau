--!strict
-- Hatch reveals. One hatch plays in the world (HatchStage). A batch (eggs left in old saves) plays here:
-- egg shake for hatchSeconds (skippable), flash, then a grid of small cards.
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
local HatchStage = require(script.Parent.HatchStage)
local Fx = require(script.Parent.RevealFx)

local confetti, rays, letterbox = Fx.confetti, Fx.rays, Fx.letterbox
local tween, shockwave, sparks, shakeFrame = Fx.tween, Fx.shockwave, Fx.sparks, Fx.shakeFrame

local CARD_SECONDS = 10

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

function Reveal.play(results: { any }, hatchSeconds: number, eggId: string)
	if #results == 1 then
		HatchStage.play(results[1], eggId)
		return
	end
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

	-- 1. egg: shakes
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
		local amp = math.max(intensity, math.min(1, t / hatchSeconds))
		egg3d:crack(amp - 0.3)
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
	waitFor(hatchSeconds)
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
	local card = Ui.make("Frame", {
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
	task.delay(CARD_SECONDS, close)
end

return Reveal
