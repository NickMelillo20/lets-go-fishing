--!strict
-- The luck roll, before the egg (HatchStage). "Luck x1" slams in over a row of lures. Each lure spins through its faces,
-- lands on the one the server rolled (result.lures), and its multiplier flies up into the total; a good face lands with
-- more color, sound and shake. Then a row of medals flips, one per other thing that made you luckier (depth, cast, boosts
-- ...: result.luck), each with its own object. The total slams in huge and docks under the top bar, where it keeps hopping.
-- What the numbers do: the lures drive the quality rolls of this fish (tag, Shiny / Prismatic, mutation, size); the other
-- pieces drive which fish show up. The total is the product of everything shown: nothing here is made up.
-- The spin runs at one speed and stops on the real face: it never slows down or waits on a better one.
-- Length: Progress.luckSeconds.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LureConfig = require(ReplicatedStorage.Shared.Config.Lures)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Lures = require(ReplicatedStorage.Shared.Util.Lures)
local LureBuilder = require(ReplicatedStorage.Shared.Visual.LureBuilder)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local LureTile = require(script.Parent.LureTile)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local Fx = require(script.Parent.RevealFx)

local WHITE = Color3.new(1, 1, 1)
local PAID = { RainbowLure = true, VoidLure = true, GlitchLure = true } -- on a prize tile
local LOOKS: { [string]: { name: string, color: string } } = {
	depth = { name = "DEPTH", color = "#2F7BFF" },
	rewards = { name = "REWARDS", color = "#FF7A3D" },
	plants = { name = "PLANTS", color = "#3ED34A" },
	christmas = { name = "CHRISTMAS", color = "#8CF3FF" },
	charms = { name = "CHARMS", color = "#FF5CB8" },
	boost = { name = "BOOST", color = "#A259FF" },
	waters = { name = "WATERS", color = "#2EE6E6" },
	cast = { name = "CAST", color = "#FF4D5E" },
	rod = { name = "OLD ROD", color = "#AEB6CE" }, -- below x1: a rod behind the region (AnimalStats.rodFit)
	super = { name = "SUPER", color = "#FFE03D" },
	egg = { name = "EGG", color = "#C77DFF" },
}
-- the total changes color as it grows (one step per x5); the last one turns rainbow
local HEAT = { "#7CFF9B", "#5BC8FF", "#8F9BFF", "#D07CFF", "#FF7CC8", "#FF9F43", "#FFE45C" }
-- how hard a lure lands: a usual face, a good one (at most GOOD of its rolls are that high), a jackpot
local GOOD = 0.28
local JACKPOT = 0.05
local BEATS = {
	{ color = WHITE, big = 1, bump = 0.18, kick = 0, sparks = 5, reach = 100 },
	{ color = Color3.fromHex("#5BE7FF"), big = 1.2, bump = 0.28, kick = 1, sparks = 10, reach = 160 },
	{ color = Color3.fromHex("#FFD23D"), big = 1.45, bump = 0.45, kick = 3, sparks = 18, reach = 260 },
}
local FLY = 0.3 -- a multiplier from its tile to the total
local SPIN_FACES = 25 -- faces per second while a lure spins
-- rows and total, as shares of the screen; the lowest text ends over the bottom black bar (0.9)
local LURE_Y, PIECE_Y, TOTAL_Y, SLAM_Y = 0.54, 0.765, 0.26, 0.36
local LETTER = 0.51 -- width of a letter, in heights of the text

type Stage = {
	screen: ScreenGui,
	lures: { Lures.Rolled },
	pieces: { Progress.LuckPiece },
	sure: string?, -- what this luck makes certain (result.sure)
	seconds: number,
	pace: { intro: number, first: number, lure: number, piece: number, outro: number },
	calm: boolean,
	run: (seconds: number, step: (k: number) -> ()) -> (), -- step(0..1) every frame, straight to 1 on a skip
	skipped: () -> boolean,
	kick: (number) -> (), -- camera pop
}

-- One lure or one medal, from its flip to its multiplier reaching the total.
type Slot = {
	mult: number,
	beat: number, -- index in BEATS
	lands: number,
	spin: number, -- seconds of its flip
	x: number,
	y: number,
	size: UDim2, -- of the largest square it may fill
	color: Color3,
	body: Frame,
	tag: TextLabel, -- stays under it: the face of a lure, the name of a medal
	fly: TextLabel,
	flyScale: UIScale,
	show: (q: number, started: boolean, landed: boolean) -> (), -- q = 0..1 through the flip
	started: boolean,
	landed: boolean,
	arrived: boolean,
}

local function times(n: number): string
	return if n >= 1000 then "x" .. NumberFormat.odds(n) else `x{(string.format("%.2f", n):gsub("%.?0+$", ""))}`
end

local function heat(total: number): Color3
	if total < 1 then
		return Ui.colors.muted -- an old rod took more than the rest gave
	end
	return Color3.fromHex(HEAT[math.clamp(1 + math.floor(math.log(math.max(total, 1), 5)), 1, #HEAT)])
end

local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end

local function beatOf(rolled: Lures.Rolled): number
	local atLeast = 0
	for _, c in Lures.chances(LureConfig.types, rolled.id) do
		if c.mult >= rolled.mult then
			atLeast += c.chance
		end
	end
	return if atLeast <= JACKPOT + 1e-9 then 3 elseif atLeast <= GOOD then 2 else 1
end

-- The square a tile or medal lives in: `size` of the screen, but never wider than its share of the row.
local function holder(row: Frame): Frame
	return Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Parent = row,
	}, { Ui.make("UIAspectRatioConstraint", { AspectRatio = 1 }) })
end

local function newSlot(
	row: Frame,
	i: number,
	count: number,
	pitch: number,
	y: number,
	mult: number,
	color: Color3
): Slot
	local x = 0.5 + (i - (count + 1) / 2) * pitch
	local fly = Ui.label(times(mult), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(math.max(pitch, 0.1), 0.09),
		TextColor3 = color,
		Visible = false,
		ZIndex = 8,
		Parent = row,
	})
	return {
		mult = mult,
		beat = 1,
		lands = 0,
		spin = 0.25,
		x = x,
		y = y,
		size = UDim2.fromScale(pitch * 0.86, 0.15),
		color = color,
		body = holder(row),
		tag = Ui.label("", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromScale(pitch * 0.94, 0.06),
			Visible = false,
			ZIndex = 4,
			Parent = row,
		}),
		fly = fly,
		flyScale = Ui.make("UIScale", { Parent = fly }),
		show = function() end,
		started = false,
		landed = false,
		arrived = false,
	}
end

local function lureSlot(row: Frame, i: number, count: number, rolled: Lures.Rolled, calm: boolean): Slot
	local beat = beatOf(rolled)
	local color = BEATS[beat].color
	local s = newSlot(
		row,
		i,
		count,
		math.min(if Ui.portrait() then 0.24 else 0.115, 0.96 / count),
		LURE_Y,
		rolled.mult,
		color
	)
	s.beat = beat
	local tile =
		LureTile.new(rolled.id, { Size = UDim2.fromScale(1, 1), Parent = s.body }, if PAID[rolled.id] then 3 else 2)
	local edge = tile:FindFirstChildWhichIsA("UIStroke") :: UIStroke
	local faces = Lures.get(LureConfig.types, rolled.id).faces
	local first = i -- lures of one kind do not spin in step
	s.show = function(q, started, landed)
		if landed then
			s.tag.Text = times(rolled.mult)
			s.tag.TextColor3 = color
			tile.BackgroundColor3 = Color3.fromHex(LureBuilder.colors[rolled.id].main)
			if beat > 1 then
				edge.Color = color
				edge.Thickness = beat + 2
			end
			LureTile.turn(tile, 0)
			LureTile.idle(tile)
		elseif started and not calm then
			local face = faces[1 + (first + math.floor(q * s.spin * SPIN_FACES)) % #faces]
			s.tag.Text = times(face.mult)
			s.tag.TextColor3 = Color3.fromHex("#9AA6BC") -- gray while it spins: not a result yet
			s.tag.Visible = true
			LureTile.turn(tile, q * math.pi * 4) -- two full turns, ends on the front
		end
	end
	return s
end

local function pieceSlot(row: Frame, i: number, count: number, piece: Progress.LuckPiece, calm: boolean): Slot
	local look = LOOKS[piece.id] or { name = piece.id:upper(), color = "#FFFFFF" }
	local color = Color3.fromHex(look.color)
	local pitch = math.min(if Ui.portrait() then 0.22 else 0.12, 0.94 / count)
	local s = newSlot(row, i, count, pitch, PIECE_Y, piece.mult, color:Lerp(WHITE, 0.25))
	s.size = UDim2.fromScale(s.size.X.Scale, 0.11)
	s.tag.Text = look.name
	s.tag.Size = UDim2.fromScale(s.tag.Size.X.Scale, 0.045)
	local tile = LureTile.new(piece.id, { Size = UDim2.fromScale(1, 1), Parent = s.body }, 2)
	for _, corner in tile:GetDescendants() do -- a round medal, so it does not read as one more lure
		if corner:IsA("UICorner") then
			corner.CornerRadius = UDim.new(0.5, 0)
		end
	end
	local art = tile:FindFirstChild("Art") :: ImageLabel -- or a ViewportFrame: both take ImageColor3
	local lit = tile.BackgroundColor3
	tile.BackgroundColor3 = Color3.fromHex("#4A5468") -- a dark shape until it has flipped
	art.ImageColor3 = Color3.fromHex("#20283A")
	s.show = function(q, started, landed)
		if q > 0.5 and art.ImageColor3 ~= WHITE then
			art.ImageColor3 = WHITE
			tile.BackgroundColor3 = lit
		end
		if landed then
			LureTile.turn(tile, 0)
			LureTile.idle(tile)
		elseif started and not calm then
			LureTile.turn(tile, q * math.pi * 2)
		end
	end
	return s
end

local LuckRoll = {}

LuckRoll.times = times
LuckRoll.DOCK_Y = 0.205 -- the bottom edge of the docked total (share of the screen); HatchStage keeps the odds number under it

-- Yields until the total has docked. Returns the function that keeps it hopping; call it every frame.
-- Everything lives in stage.screen, so destroying the screen cleans up.
function LuckRoll.play(stage: Stage): (now: number, card: boolean) -> ()
	local screen, calm, pace = stage.screen, stage.calm, stage.pace

	local row = Ui.make("Frame", { -- the darkened screen holds the lures and the medals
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
		total.Text = `Luck {times(value)}`
		total.TextColor3 = heat(value)
	end
	setTotal(1)
	local rolling = { LureTile.clover(total, -1), LureTile.clover(total, 1) } -- until the total slams

	-- the same sums as Progress.luckSeconds
	local slots: { Slot } = {}
	local at = pace.intro
	for i, rolled in stage.lures do
		at += if i == 1 then pace.first else pace.lure
		local s = lureSlot(row, i, #stage.lures, rolled, calm)
		s.lands, s.spin = at, pace.first
		table.insert(slots, s)
	end
	for i, piece in stage.pieces do
		at += pace.piece
		local s = pieceSlot(row, i, #stage.pieces, piece, calm)
		s.lands = at
		table.insert(slots, s)
	end
	local n = #slots
	local full = at + pace.outro
	local slamAt = at + FLY + 0.02
	local dockAt = full - 0.3
	-- what this much luck makes certain (Config/Lures.sure), under the slammed total
	local sure = if stage.sure
		then Ui.label(`SURE: {stage.sure}!`, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, SLAM_Y + 0.17),
			Size = UDim2.fromScale(0.8, 0.065),
			TextColor3 = Ui.colors.accent,
			Visible = false,
			ZIndex = 6,
			Parent = screen,
		})
		else nil
	local sureScale = if sure then Ui.make("UIScale", { Parent = sure }) else nil

	local product, bumpAt, bump, slammed = 1, -1, 0, false
	local power = 0 -- 0..1: how much luck, x1 to x128. Sizes the docked text and its hops
	local clovers: { ImageLabel } = {}
	-- the docked text in pixels: as high as its band allows, as wide as the screen allows. Returns the screen and the height.
	local function fit(): (Vector2, number)
		local view, wide = screen.AbsoluteSize, #total.Text * LETTER
		local h = math.min(view.Y * lerp(0.066, 0.08, power), view.X * 0.92 / (wide + 2.6))
		total.Size = UDim2.fromOffset(wide * h * 1.15, h)
		return view, h
	end
	local function dockText()
		if #clovers == 0 then
			total.Text = `Luck {times(product)}`
			for side = -1, 1, 2 do
				local clover = Ui.make("ImageLabel", { -- beside the text, not in it: the rainbow would dye them
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(0.5, 0, 0.5, 0),
					Size = UDim2.fromScale(1, 1),
					SizeConstraint = Enum.SizeConstraint.RelativeYY,
					BackgroundTransparency = 1,
					ZIndex = 6,
					Parent = total,
				})
				LureTile.picture(clover, "charms")
				table.insert(clovers, clover)
				local _, h = fit()
				clover.Position = UDim2.new(0.5, side * (#total.Text * LETTER / 2 + 0.75) * h, 0.5, 0)
			end
		end
	end
	local rainbow: UIGradient? = nil
	if not stage.skipped() then
		Sfx.play("luck_pop", 0.8)
	end
	stage.run(stage.seconds, function(k)
		local t, quiet = k * full, stage.skipped()
		local fall = 0.6 * math.clamp((t - dockAt) / 0.3, 0, 1) ^ 2
		for i, s in slots do
			local beat = BEATS[s.beat]
			local q = math.clamp(1 - (s.lands - t) / s.spin, 0, 1) -- its flip; the next one starts before it lands
			local enter = math.clamp((t - i / n * 0.15) / 0.15, 0, 1)
			local fly = (t - s.lands) / FLY
			if q > 0 and not s.started then
				s.started = true
				if not quiet then
					Sfx.play("luck_tick", 0.9 + 0.6 * i / n)
				end
			end
			if fly >= 0 and not s.landed then
				s.landed = true
				s.tag.Visible = true
				s.fly.Visible = true
				s.show(1, true, true)
				if not quiet then
					if s.beat == 1 then
						Sfx.play("luck_pop", 0.9 + 0.7 * i / n)
						if not calm then
							Fx.sparks(screen, UDim2.fromScale(s.x, s.y), s.color, beat.sparks, beat.reach)
						end
					else
						Sfx.play(if s.beat == 3 then "reveal_legendary" else "egg_rankup", 0.95 + 0.4 * i / n)
						stage.kick(beat.kick)
						if not calm then
							Fx.sparks(screen, UDim2.fromScale(s.x, s.y), beat.color, beat.sparks, beat.reach)
						end
					end
					if s.beat == 3 and not calm then
						Fx.shockwave(screen, UDim2.fromScale(s.x, s.y), beat.color, 360)
					end
				end
			elseif not s.landed then
				s.show(q, s.started, false)
			end

			-- the tile drops in, hops up while it spins and lands with a squash
			local y, grow = s.y + fall, 1
			if not calm then
				y -= 0.4 * (1 - enter) + 0.05 * math.sin(q * math.pi)
				grow += 0.15 * math.sin(q * math.pi)
				s.body.Rotation = 50 * q * (1 - q) * (if i % 2 == 0 then 1 else -1)
				if fly >= 0 then
					grow += (0.08 + 0.1 * s.beat) * math.exp(-4 * fly)
				end
			end
			s.body.Visible = enter > 0
			s.body.ZIndex = if q > 0 and fly < 0.5 then 3 else 1
			s.body.Position = UDim2.fromScale(s.x, y)
			s.body.Size = UDim2.fromScale(s.size.X.Scale * grow, s.size.Y.Scale * grow)
			s.tag.Position = UDim2.fromScale(s.x, s.y + s.size.Y.Scale / 2 + s.tag.Size.Y.Scale / 2 + 0.01 + fall)

			-- its multiplier pops out big, then flies up into the total
			if fly >= 0 then
				local up = if calm then 0 else math.clamp((fly - 0.35) / 0.65, 0, 1) ^ 2
				s.fly.Position = UDim2.fromScale(lerp(s.x, 0.5, up), lerp(s.y - 0.12, TOTAL_Y, up))
				s.flyScale.Scale = if calm then 1 else beat.big * (1 + 0.5 * math.exp(-8 * fly) - 0.3 * up)
			end
			if fly >= 1 and not s.arrived then
				s.arrived = true
				s.fly.Visible = calm and not slammed
				product *= s.mult
				bumpAt, bump = t, if s.mult < 1 then -beat.bump else beat.bump -- an old rod shrinks the total
				setTotal(product)
				if not (quiet or calm) then
					Fx.sparks(screen, UDim2.fromScale(0.5, TOTAL_Y), s.color, 5, 110)
				end
			end
		end

		if t >= slamAt and not slammed then
			slammed = true
			power = math.clamp(math.log(math.max(product, 1), 2) / 7, 0, 1)
			total.Text = times(product)
			for _, icon in rolling do
				icon:Destroy()
			end
			total.Size = UDim2.fromScale(0.38, 0.1) -- x2.4 below: the longest total still fits a narrow screen
			for _, s in slots do
				s.fly.Visible = false
			end
			if calm or product < 1 then
				total.TextColor3 = heat(product)
			else
				total.TextColor3 = WHITE
				rainbow = Ui.make("UIGradient", { Parent = total })
			end
			if not quiet then
				Sfx.play("luck_total", 1)
				stage.kick(5)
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
					Fx.shockwave(screen, UDim2.fromScale(0.5, SLAM_Y), heat(product), 900)
					Fx.sparks(screen, UDim2.fromScale(0.5, SLAM_Y), WHITE, 10 + n * 2, 320)
				end
			end
		end

		-- where the total stands: slams in, waits over the row, slams huge in the middle, docks under the top bar
		if slammed then
			local dock = math.clamp((t - dockAt) / 0.3, 0, 1)
			dock = 1 - (1 - dock) ^ 3
			local big = if calm then 2 else 2.4 + 1.6 * math.exp(-14 * (t - slamAt))
			if dock > 0 then
				dockText()
				local view, h = fit()
				totalScale.Scale = lerp(big * 0.1 * view.Y / h, 1, dock)
				total.Position =
					UDim2.fromOffset(view.X / 2, lerp(view.Y * SLAM_Y, view.Y * LuckRoll.DOCK_Y - h / 2, dock))
			else
				totalScale.Scale = big
				total.Position = UDim2.fromScale(0.5, SLAM_Y)
			end
			row.BackgroundTransparency = lerp(0.5, 1, dock)
			if sure and sureScale then
				local since = t - slamAt - 0.15
				sure.Visible = since >= 0 and dock == 0
				sureScale.Scale = if calm then 1 else 1 + 0.8 * math.exp(-14 * math.max(0, since))
			end
		else
			local settle = math.clamp(t / pace.intro, 0, 1) ^ 2
			total.Position = UDim2.fromScale(0.5, if calm then TOTAL_Y else lerp(0.4, TOTAL_Y, settle))
			totalScale.Scale = if calm
				then 1
				else 1 + 1.3 * math.exp(-12 * t) + (if bumpAt >= 0 then bump * math.exp(-10 * (t - bumpAt)) else 0)
		end
	end)
	row:Destroy()
	if sure then
		sure:Destroy()
	end

	-- docked: it hops from foot to foot under the black bar for the rest of the hatch, higher with more luck.
	-- card = the fish's name is on screen: a little smaller and higher, clear of it.
	local last, small = os.clock(), 0
	-- dive = it leaves the dock and flies into the odds number at `at` (px), k 0..1; gone at 1.
	return function(now: number, card: boolean, dive: { at: Vector2, k: number }?)
		if dive and dive.k >= 1 then
			total.Visible = false
			return
		end
		local dt = now - last
		last = now
		local view, h = fit()
		small += ((if card then 1 else 0) - small) * (1 - math.exp(-10 * dt))
		local size, up = lerp(1, 0.8, small), 0
		local middle = lerp(view.Y * LuckRoll.DOCK_Y, view.Y * 0.155 + 10, small) - h * size / 2
		if not calm then
			local beat = now / lerp(0.8, 0.65, power)
			local hop, u = math.floor(beat), beat % 1
			local side = if hop % 2 == 0 then 1 else -1
			local air = math.min(1, u / 0.6)
			up = 4 * air * (1 - air) * h * lerp(0.12, 0.22, power)
			size *= 1 + (if u > 0.6 then 0.06 * math.sin((u - 0.6) / 0.4 * math.pi) else 0) -- the bounce when it lands
			total.Rotation = side * math.cos(air * math.pi) * lerp(1.2, 2.5, power)
			for i, clover in clovers do
				clover.Rotation = 12 * math.sin(now * 5 + i * 1.6)
				clover.Position = UDim2.new(
					0.5,
					(i * 2 - 3) * (#total.Text * LETTER / 2 + 0.75) * h,
					0.5,
					-0.15 * h * math.abs(math.sin(now * 3.5 + i * 1.3))
				)
			end
		end
		totalScale.Scale = size
		total.Position = UDim2.fromOffset(view.X / 2, middle - up)
		if dive then -- a short wind-up, then it shoots in
			local e = dive.k * dive.k * (2.6 * dive.k - 1.6)
			total.Position = UDim2.fromOffset(lerp(view.X / 2, dive.at.X, e), lerp(middle - up, dive.at.Y, e))
			totalScale.Scale = size * (1 + 0.5 * math.sin(dive.k * math.pi))
		end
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
