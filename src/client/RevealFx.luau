--!strict
-- Screen effects for the hatch reveal (HatchStage).

local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Ui)

-- Phones get half the pieces.
local function few(count: number): number
	local view = workspace.CurrentCamera.ViewportSize
	return if math.min(view.X, view.Y) < 500 then math.ceil(count / 2) else count
end

-- palette: the other colors, instead of every color of the rainbow.
local function confetti(screen: ScreenGui, color: Color3, palette: { Color3 }?)
	local rng = Random.new()
	for _ = 1, few(50) do
		local piece = Ui.make("Frame", {
			BackgroundColor3 = if rng:NextNumber() < 0.5
				then color
				elseif palette then palette[rng:NextInteger(1, #palette)]
				else Color3.fromHSV(rng:NextNumber(), 0.7, 1),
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
	count = few(count)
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
-- Stickers (stars, sparkles) that burst out of a point, tumble and fall.
local STICKERS = { "⭐", "✨", "💥", "🌟" }
local function stickers(parent: Instance, position: UDim2, count: number, reach: number, set: { string }?)
	local faces = set or STICKERS
	count = few(count)
	local rng = Random.new()
	for i = 1, count do
		local a = (i / count) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local d = reach * rng:NextNumber(0.75, 1.15)
		local size = rng:NextInteger(38, 72)
		local label = Ui.make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = position,
			Size = UDim2.fromOffset(size * 0.4, size * 0.4),
			BackgroundTransparency = 1,
			Text = faces[rng:NextInteger(1, #faces)],
			TextScaled = true,
			Rotation = rng:NextNumber(-40, 40),
			ZIndex = 7,
			Parent = parent,
		})
		local peak = position + UDim2.fromOffset(math.cos(a) * d, math.sin(a) * d * 0.7)
		tween(label, 0.3, { Position = peak, Size = UDim2.fromOffset(size, size) }, Enum.EasingStyle.Back)
		task.delay(0.3, function()
			tween(label, 0.45, {
				Position = peak + UDim2.fromOffset(math.cos(a) * 30, 160),
				Rotation = label.Rotation + rng:NextNumber(-120, 120),
				TextTransparency = 1,
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.45)
			label:Destroy()
		end)
	end
end

return {
	few = few,
	stickers = stickers,
	confetti = confetti,
	rays = rays,
	letterbox = letterbox,
	tween = tween,
	shockwave = shockwave,
	sparks = sparks,
}
