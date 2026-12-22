--!strict
-- The luck roll, before the egg (HatchStage): "Luck x1" slams in over a row of fishing bobbers, one per thing that made
-- you luckier on this catch (rod, depth, cast, boosts ...). They flip one by one, each multiplier flies up into the total,
-- then the total slams in huge and docks in the top bar. The pieces come from the server (Progress.luckPieces) and the
-- total is their product: nothing here is made up. Length: Progress.luckSeconds.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local Fx = require(script.Parent.RevealFx)

local CFG = Economy.reveal.luck
local WHITE = Color3.new(1, 1, 1)
local LOOKS: { [string]: { name: string, color: string } } = {
	rod = { name = "ROD", color = "#FFB020" },
	depth = { name = "DEPTH", color = "#2F7BFF" },
	rewards = { name = "REWARDS", color = "#FF7A3D" },
	plants = { name = "PLANTS", color = "#3ED34A" },
	christmas = { name = "CHRISTMAS", color = "#8CF3FF" },
	charms = { name = "CHARMS", color = "#FF5CB8" },
	boost = { name = "BOOST", color = "#A259FF" },
	waters = { name = "WATERS", color = "#2EE6E6" },
	cast = { name = "CAST", color = "#FF4D5E" },
	super = { name = "SUPER", color = "#FFE03D" },
	egg = { name = "EGG", color = "#C77DFF" },
}
-- the total changes color as it grows (one step per x3 or so); the last one turns rainbow
local HEAT = { "#7CFF9B", "#5BC8FF", "#8F9BFF", "#D07CFF", "#FF7CC8", "#FF9F43", "#FFE45C" }

type Stage = {
	screen: ScreenGui,
	pieces: { Progress.LuckPiece },
	seconds: number,
	calm: boolean,
	run: (seconds: number, step: (k: number) -> ()) -> (), -- step(0..1) every frame, straight to 1 on a skip
	skipped: () -> boolean,
	kick: (number) -> (), -- camera pop
}

local function times(n: number): string
	return if n >= 1000 then "x" .. NumberFormat.odds(n) else `x{(string.format("%.2f", n):gsub("%.?0+$", ""))}`
end

local function heat(total: number): Color3
	return Color3.fromHex(HEAT[math.clamp(1 + math.floor(math.log(total, 3)), 1, #HEAT)])
end

local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end

local function halves(top: Color3, bottom: Color3): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.49, top),
		ColorSequenceKeypoint.new(0.5, bottom),
		ColorSequenceKeypoint.new(1, bottom),
	})
end

local LuckRoll = {}

-- Yields until the total has docked. Returns the function that keeps its rainbow moving; call it every frame.
-- Everything lives in stage.screen, so destroying the screen cleans up.
function LuckRoll.play(stage: Stage): (now: number) -> ()
	local screen, calm, n = stage.screen, stage.calm, #stage.pieces
	local full = CFG.intro + CFG.piece * n + CFG.outro
	local slamAt = CFG.intro + CFG.piece * n + 0.25
	local dockAt = full - 0.3

	local row = Ui.make("Frame", { -- the darkened screen holds the bobbers
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Parent = screen,
	})
	local total = Ui.label("", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(0.6, 0.1),
		ZIndex = 6,
		Parent = screen,
	})
	local totalScale = Ui.make("UIScale", { Parent = total })
	local function setTotal(value: number)
		total.Text = `🍀 Luck {times(value)} 🍀`
		total.TextColor3 = heat(value)
	end
	setTotal(1)

	local width = math.min(0.11, 0.94 / n)
	local bobbers = {}
	for i, piece in stage.pieces do
		local look = LOOKS[piece.id] or { name = piece.id:upper(), color = "#FFFFFF" }
		local x = 0.5 + (i - (n + 1) / 2) * width
		local color = Color3.fromHex(look.color)
		local body = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			Parent = row,
		})
		Ui.make("Frame", { -- the pin on top
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.06),
			Size = UDim2.fromScale(0.16, 0.24),
			BackgroundColor3 = WHITE,
			Parent = body,
		}, { Ui.stroke(Ui.colors.ink, 2) })
		local ball = Ui.make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = WHITE,
			Parent = body,
		}, { Ui.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Ui.stroke(Ui.colors.ink, 3) })
		local paint = Ui.make("UIGradient", {
			Rotation = 90,
			Color = halves(Color3.fromHex("#4A5468"), Color3.fromHex("#8A94A8")), -- gray until it has flipped
			Parent = ball,
		})
		local name = Ui.label(look.name, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, 0.735),
			Size = UDim2.fromScale(width * 0.94, 0.045),
			Visible = false,
			Parent = row,
		})
		local mult = Ui.label(times(piece.mult), {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromScale(math.max(width, 0.1), 0.075),
			TextColor3 = color:Lerp(WHITE, 0.25),
			Visible = false,
			ZIndex = 4,
			Parent = row,
		})
		bobbers[i] = {
			mult = piece.mult,
			x = x,
			color = color,
			body = body,
			paint = paint,
			name = name,
			label = mult,
			scale = Ui.make("UIScale", { Parent = mult }),
			flipped = false,
			landed = false,
			arrived = false,
		}
	end

	local product, bumpAt, slammed = 1, -1, false
	local rainbow: UIGradient? = nil
	if not stage.skipped() then
		Sfx.play("luck_pop", 0.8)
	end
	stage.run(stage.seconds, function(k)
		local t, quiet = k * full, stage.skipped()
		for i, b in bobbers do
			local lands = CFG.intro + i * CFG.piece
			local q = math.clamp(1 - (lands - t) / (CFG.piece * 1.6), 0, 1) -- its flip; the next one starts before it lands
			local fall = math.clamp((t - dockAt) / 0.3, 0, 1)
			local enter = math.clamp((t - i / n * 0.15) / 0.15, 0, 1)
			if q > 0.5 and not b.flipped then
				b.flipped = true
				b.paint.Color = halves(b.color, WHITE)
				if not quiet then
					Sfx.play("luck_tick", 0.9 + i * 0.06)
				end
			end
			local y = 0.63 - 0.4 * (1 - enter) + 0.6 * fall * fall
			local turn = 1
			if calm then
				y = 0.63
			else
				y -= 0.13 * math.sin(q * math.pi)
				turn = math.max(0.08, math.abs(math.cos(q * math.pi * 3)))
				b.body.Rotation = 180 * q * (1 - q) * (if i % 2 == 0 then 1 else -1)
			end
			b.body.Visible = enter > 0
			b.body.Position = UDim2.fromScale(b.x, y)
			local size = 0.1 * (1 + 0.5 * math.sin(q * math.pi) * (if calm then 0 else 1))
			b.body.Size = UDim2.fromScale(size * turn, size)

			-- its multiplier pops out, then flies up into the total
			local fly = (t - lands) / (CFG.piece * 0.7)
			if fly >= 0 and not b.landed then
				b.landed = true
				b.name.Visible = true
				b.label.Visible = true
				if not quiet then
					Sfx.play("luck_pop", 0.9 + i * 0.08)
				end
			end
			if fly >= 0 then
				b.name.Position = UDim2.fromScale(b.x, 0.735 + 0.6 * fall * fall)
				local up = if calm then 0 else math.clamp((fly - 0.35) / 0.65, 0, 1) ^ 2
				b.label.Position = UDim2.fromScale(lerp(b.x, 0.5, up), lerp(0.53, 0.26, up))
				b.scale.Scale = if calm then 1 else 1 + 0.7 * math.exp(-8 * fly) - 0.3 * up
			end
			if fly >= 1 and not b.arrived then
				b.arrived = true
				b.label.Visible = calm and not slammed
				product *= b.mult
				bumpAt = t
				setTotal(product)
				if not (quiet or calm) then
					Fx.sparks(screen, UDim2.fromScale(0.5, 0.26), b.color, 6, 110)
				end
			end
		end

		if t >= slamAt and not slammed then
			slammed = true
			total.Text = times(product)
			for _, b in bobbers do
				b.label.Visible = false
			end
			if calm then
				total.TextColor3 = heat(product)
			else
				total.TextColor3 = WHITE
				rainbow = Ui.make("UIGradient", { Parent = total })
			end
			if not quiet then
				Sfx.play("luck_total", 1)
				stage.kick(8)
				if not calm then
					local tint = Ui.make("Frame", { -- one soft pulse of color, not a flash
						BackgroundColor3 = heat(product),
						BackgroundTransparency = 0.7,
						Size = UDim2.fromScale(1, 1),
						ZIndex = 3,
						Parent = screen,
					})
					Fx.tween(tint, 0.6, { BackgroundTransparency = 1 })
					Debris:AddItem(tint, 0.65)
					Fx.shockwave(screen, UDim2.fromScale(0.5, 0.42), heat(product), 900)
					Fx.sparks(screen, UDim2.fromScale(0.5, 0.42), WHITE, 10 + n * 2, 320)
				end
			end
		end

		-- where the total stands: slams in, waits over the row, slams huge in the middle, docks in the top bar
		if slammed then
			local dock = math.clamp((t - dockAt) / 0.3, 0, 1)
			dock = 1 - (1 - dock) ^ 3
			if dock > 0 then
				total.Text = `🍀 Luck {times(product)} 🍀`
			end
			local big = if calm then 2 else 2.4 + 1.6 * math.exp(-14 * (t - slamAt))
			totalScale.Scale = lerp(big, 0.62, dock)
			total.Position = UDim2.fromScale(0.5, lerp(0.42, 0.05, dock))
			row.BackgroundTransparency = lerp(0.5, 1, dock)
		else
			local settle = math.clamp(t / CFG.intro, 0, 1) ^ 2
			total.Position = UDim2.fromScale(0.5, if calm then 0.26 else lerp(0.4, 0.26, settle))
			totalScale.Scale = if calm
				then 1
				else 1 + 1.3 * math.exp(-12 * t) + (if bumpAt >= 0 then 0.4 * math.exp(-10 * (t - bumpAt)) else 0)
		end
	end)
	row:Destroy()

	return function(now: number)
		if rainbow then
			local keys = {}
			for i = 0, 6 do
				keys[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6 * 0.8 - now * 0.5) % 1, 0.6, 1))
			end
			rainbow.Color = ColorSequence.new(keys)
		end
	end
end

return LuckRoll
