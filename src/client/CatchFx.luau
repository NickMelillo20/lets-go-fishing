--!strict
-- The hit of a catch in the dive view (DiveScene): line slash, white flash on the fish, burst ring, sparkles and
-- bubbles flying out, tier tint, edge pulse, screen shake and the "HOOKED!" word. Every piece is built once with the
-- scene and only moved by step(), so the impact frame creates nothing (phones). Bigger tiers get more of each.
-- Art comes from Icons (hookGlow, catchBurst, sparkle); while an id is empty the piece is drawn from frames.

local TweenService = game:GetService("TweenService")

local Icons = require(script.Parent.Icons)
local Ui = require(script.Parent.Ui)

local MAX_SPARKS, MAX_BUBBLES = 28, 16
local SOFT = "rbxasset://textures/particles/sparkles_main.dds" -- built-in soft blob, the glow before hook_glow.png
local WHITE = Color3.new(1, 1, 1)
local SLASH, RING, TINT = 0.22, 0.45, 0.45

local rng = Random.new()

local CatchFx = {}
CatchFx.__index = CatchFx

type Piece = { obj: GuiObject, fade: string, a: number, d: number, life: number, size: number }

local function piece(root: Frame, image: string?, round: boolean, z: number): Piece
	local obj: GuiObject
	if image then
		obj = Ui.make("ImageLabel", { BackgroundTransparency = 1, Image = image })
	else
		obj = Ui.make("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Rotation = 45 })
		if round then
			Ui.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = obj })
		end
	end
	obj.AnchorPoint = Vector2.new(0.5, 0.5)
	obj.Visible = false
	obj.ZIndex = z
	obj.Parent = root
	return {
		obj = obj,
		fade = if image then "ImageTransparency" else "BackgroundTransparency",
		a = 0,
		d = 1,
		life = 0.5,
		size = 10,
	}
end

function CatchFx.new(root: Frame, calm: boolean)
	local self = setmetatable({
		root = root,
		calm = calm,
		at = UDim2.fromScale(0.5, 0.5),
		t0 = nil :: number?,
		slashAt = nil :: number?,
		reach = 0,
		ringSize = 0,
		rings = 0,
		tintFrom = 1,
		shakeAmp = 0,
		shakeLen = 1,
		shakeEnd = 0,
		sparks = {} :: { Piece },
		bubbles = {} :: { Piece },
		nSparks = 0,
		nBubbles = 0,
	}, CatchFx)

	self.slash = Ui.make("Frame", { -- the line snapping to the fish
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 6,
		Parent = root,
	}, {
		Ui.make("UIGradient", { Transparency = NumberSequence.new(1, 0) }),
		Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})
	self.glow = Ui.make("ImageLabel", { -- white flash on the fish, held through the hit-stop
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = Icons.image("hookGlow") or SOFT,
		Visible = false,
		ZIndex = 8,
		Parent = root,
	})
	local burst = Icons.image("catchBurst")
	self.ringObjs = {} :: { GuiObject }
	self.ringStrokes = {} :: { UIStroke }
	for i = 1, 2 do -- the second, white ring is for Legendary and better
		local ring: GuiObject
		if burst then
			ring = Ui.make("ImageLabel", { BackgroundTransparency = 1, Image = burst })
		else
			ring = Ui.make("Frame", { BackgroundTransparency = 1 }, {
				Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }),
			})
			self.ringStrokes[i] = Ui.make("UIStroke", { Thickness = 10, Parent = ring })
		end
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Visible = false
		ring.ZIndex = 6
		ring.Parent = root
		self.ringObjs[i] = ring
	end
	local sparkle = Icons.image("sparkle")
	for i = 1, MAX_SPARKS do
		self.sparks[i] = piece(root, sparkle, false, 8)
	end
	for i = 1, MAX_BUBBLES do
		self.bubbles[i] = piece(root, nil, true, 8)
	end
	self.tint = Ui.make("Frame", { -- the whole view in the tier color for a moment
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 9,
		Parent = root,
	})
	self.edge = Ui.make("Frame", { -- tier color at the top and bottom edge, from Epic
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 9,
		Parent = root,
	}, {
		Ui.make("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.28, 1),
				NumberSequenceKeypoint.new(0.72, 1),
				NumberSequenceKeypoint.new(1, 0),
			}),
		}),
	})
	self.word = Ui.label("HOOKED!", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(0.5, 0.13),
		Rotation = -6,
		Visible = false,
		ZIndex = 10,
		Parent = root,
	})
	local outline = self.word:FindFirstChildOfClass("UIStroke")
	if outline then
		outline.Thickness = 4
	end
	self.wordScale = Ui.make("UIScale", { Parent = self.word })
	return self
end

-- The line snaps from the hook to the fish (root pixels).
function CatchFx:whip(from: Vector2, to: Vector2)
	if self.calm then
		return
	end
	local mid, delta = (from + to) / 2, to - from
	self.slash.Position = UDim2.fromOffset(mid.X, mid.Y)
	self.slash.Size = UDim2.fromOffset(delta.Magnitude, 6)
	self.slash.Rotation = math.deg(math.atan2(delta.Y, delta.X))
	self.slash.BackgroundTransparency = 0.2
	self.slash.Visible = true
	self.slashAt = os.clock()
end

-- White flash on the fish: shown at once, it stands through the hit-stop and fades with the burst.
function CatchFx:flash(at: UDim2, size: number)
	self.glow.Position = at
	self.glow.Size = UDim2.fromOffset(size, size)
	self.glow.ImageTransparency = if self.calm then 0.5 else 0
	self.glow.Visible = true
end

-- The burst at `at` (root scale). order = the rarity's order, 1 (Common) to 7 (Secret); shake = setting on.
function CatchFx:burst(at: UDim2, order: number, color: Color3, shake: boolean)
	local now = os.clock()
	local height = self.root.AbsoluteSize.Y
	self.at, self.t0 = at, now
	self.tintFrom = if self.calm then 0.8 else 0.75 - order * 0.07
	self.tint.BackgroundColor3 = color
	self.tint.BackgroundTransparency = self.tintFrom
	self.word.Position = UDim2.fromScale(math.clamp(at.X.Scale, 0.27, 0.73), math.max(0.2, at.Y.Scale - 0.2))
	self.word.TextColor3 = color:Lerp(WHITE, 0.2)
	self.word.Visible = true
	if self.calm then -- no motion: the word and a soft tint only
		self.word.TextTransparency = 1
		TweenService:Create(self.word, TweenInfo.new(0.1), { TextTransparency = 0 }):Play()
		return
	end
	self.wordScale.Scale = 3
	TweenService:Create(
		self.wordScale,
		TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 + order * 0.04 }
	):Play()
	self.reach = height * (0.16 + order * 0.035)
	self.ringSize = height * (0.35 + order * 0.12)
	self.rings = if order >= 5 then 2 else 1
	for i = 1, self.rings do
		local ring = self.ringObjs[i]
		local tone = if i == 1 then color else WHITE
		if self.ringStrokes[i] then
			self.ringStrokes[i].Color = tone
		else
			(ring :: any).ImageColor3 = tone
		end
		ring.Position = at
		ring.Visible = true
	end
	if order >= 4 then
		self.edge.BackgroundColor3 = color
		self.edge.BackgroundTransparency = 0.35
	end
	self.nSparks = math.min(MAX_SPARKS, 7 + order * 3)
	self.nBubbles = math.min(MAX_BUBBLES, 5 + order)
	for i = 1, self.nSparks do
		local p = self.sparks[i]
		p.a = i / self.nSparks * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		p.d = rng:NextNumber(0.55, 1.1)
		p.life = rng:NextNumber(0.4, 0.65)
		p.size = rng:NextInteger(10, 18) + order * 2;
		(p.obj :: any)[if p.fade == "ImageTransparency" then "ImageColor3" else "BackgroundColor3"] = if i % 3
				== 0
			then WHITE
			else color
		p.obj.Visible = true
	end
	for i = 1, self.nBubbles do
		local p = self.bubbles[i]
		p.a = rng:NextNumber(0, math.pi * 2)
		p.d = rng:NextNumber(0.3, 0.8)
		p.life = rng:NextNumber(0.6, 0.95)
		p.size = rng:NextInteger(8, 20)
		p.obj.Visible = true
	end
	if shake then
		self.shakeAmp = height * 0.0025 * order
		self.shakeLen = 0.16 + order * 0.022
		self.shakeEnd = now + self.shakeLen
	end
end

-- The word leaves as the line pulls the fish up.
function CatchFx:leave()
	if self.calm then
		self.word.Visible = false
	else
		TweenService
			:Create(self.wordScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 })
			:Play()
	end
end

-- Screen shake this frame in pixels, never more than `margin` (what the punch zoom hides at the edges).
function CatchFx:shake(now: number, margin: number): (number, number)
	if now >= self.shakeEnd then
		return 0, 0
	end
	local amp = math.min(self.shakeAmp * (self.shakeEnd - now) / self.shakeLen, margin)
	return rng:NextNumber(-amp, amp), rng:NextNumber(-amp, amp)
end

local function fly(p: Piece, at: UDim2, t: number, reach: number, rise: number)
	local k = t / p.life
	if k >= 1 then
		p.obj.Visible = false
		return
	end
	local e = 1 - (1 - k) ^ 3
	local size = p.size * (1 - k * 0.7)
	p.obj.Position = at
		+ UDim2.fromOffset(math.cos(p.a) * p.d * reach * e, math.sin(p.a) * p.d * reach * e - rise * k * k)
	p.obj.Size = UDim2.fromOffset(size, size);
	(p.obj :: any)[p.fade] = k * k
end

function CatchFx:step(now: number)
	if self.slashAt then
		local k = (now - self.slashAt) / SLASH
		self.slash.BackgroundTransparency = 0.2 + 0.8 * math.min(1, k)
		if k >= 1 then
			self.slash.Visible, self.slashAt = false, nil
		end
	end
	local t0 = self.t0
	if t0 == nil then
		return
	end
	local t = now - t0
	local k = math.min(1, t / TINT)
	self.tint.BackgroundTransparency = self.tintFrom + (1 - self.tintFrom) * k
	self.glow.ImageTransparency = math.max(self.glow.ImageTransparency, math.min(1, t / 0.18))
	if self.calm then
		if k >= 1 then
			self.t0 = nil
		end
		return
	end
	self.edge.BackgroundTransparency = math.max(self.edge.BackgroundTransparency, math.min(1, 0.35 + t))
	for i = 1, self.rings do
		local ring = self.ringObjs[i]
		local r = math.clamp((t - (i - 1) * 0.07) / RING, 0, 1)
		local size = 40 + (self.ringSize * (1 + (i - 1) * 0.35) - 40) * (1 - (1 - r) ^ 3)
		ring.Size = UDim2.fromOffset(size, size)
		ring.Visible = r < 1
		local stroke = self.ringStrokes[i]
		if stroke then
			stroke.Thickness, stroke.Transparency = 12 * (1 - r), r
		else
			(ring :: any).ImageTransparency = r
		end
	end
	for i = 1, self.nSparks do
		fly(self.sparks[i], self.at, t, self.reach, 0)
	end
	for i = 1, self.nBubbles do
		fly(self.bubbles[i], self.at, t, self.reach, self.reach * 0.9)
	end
	if t > 1.2 then
		self.t0 = nil
	end
end

return CatchFx
