--!strict
-- Rod shop: a horizontal, swipeable row of tall rod cards. Each card shows the real rod model (tilted,
-- in a ViewportFrame) over an animated effect cloud from Config/RodLooks, the rod's tier word and tint,
-- its lures, and one button (EQUIPPED / EQUIP / buy / locked).
-- Rods are bought in order (BuyUpgrade "rod"; buying equips it). Any owned rod can be held again (EquipRod).

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Formulas = require(ReplicatedStorage.Shared.Util.Formulas)
local Eggs = require(ReplicatedStorage.Shared.Config.Eggs)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local LureConfig = require(ReplicatedStorage.Shared.Config.Lures)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local RodFx = require(ReplicatedStorage.Shared.Config.RodFx)
local RodLooks = require(ReplicatedStorage.Shared.Config.RodLooks)
local RodBuilder = require(ReplicatedStorage.Shared.Visual.RodBuilder)
local LureTile = require(script.Parent.LureTile)
local State = require(script.Parent.State)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local buyRemote = remotes:WaitForChild("BuyUpgrade") :: RemoteEvent
local equipRemote = remotes:WaitForChild("EquipRod") :: RemoteEvent

local CARD_ASPECT = 0.62 -- width / height, like the reference cards
local GAP = 12
local ART_Y, ART_H = 0.285, 0.335 -- art area, in card heights: under the name, tier and region lines
-- landscape phones (card ~160-240 px tall): a shorter art area and lure strip leave room for two rows of lures and a ~44 px button
local function artH(): number
	return if Ui.small() then 0.235 else ART_H
end
local screen = Ui.screen("RodPanel", 5)
local openContent: Frame? = nil
local lastSig = ""
local lastLevel: number? = nil
local animConn: RBXScriptConnection? = nil
local animators: { (number) -> () } = {}

-- Tier walks the whole rarity ladder over the rod list (Common ... Secret), whatever its length.
local function tierOf(i: number): Rarities.Rarity
	return Rarities[math.clamp(math.ceil(i * #Rarities / #Economy.rods), 1, #Rarities)]
end

local function calm(): boolean
	return Ui.calm() or (State.data ~= nil and State.data.settings.reducedMotion == true)
end

local function shade(c: Color3, v: number): Color3
	local h, s, val = c:ToHSV()
	return Color3.fromHSV(h, s, val * v)
end

-- Bright card fill per tier. Common's rarity grey is too pale for a card, so it gets the steel blue-grey.
local function cardColor(tier: Rarities.Rarity): Color3
	if tier.id == "Common" then
		return Color3.fromHex("#7F93B5")
	end
	local h, s, v = Color3.fromHex(tier.color):ToHSV()
	return Color3.fromHSV(h, math.min(1, s * 1.1), math.min(v, 0.85))
end

-- Centers card `index` in the row.
local function scrollTo(row: ScrollingFrame, index: number, animate: boolean)
	task.defer(function()
		local first = row:FindFirstChild("Card1") :: GuiObject?
		if row.Parent == nil or first == nil then
			return
		end
		local w = first.AbsoluteSize.X + GAP
		local center = (index - 0.5) * w + 8
		local maxX = math.max(0, row.AbsoluteCanvasSize.X - row.AbsoluteWindowSize.X)
		local x = math.clamp(center - row.AbsoluteWindowSize.X / 2, 0, maxX)
		if animate and not calm() then
			TweenService:Create(
				row,
				TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
				{ CanvasPosition = Vector2.new(x, 0) }
			):Play()
		else
			row.CanvasPosition = Vector2.new(x, 0)
		end
	end)
end

-- Purchase juice: card squash-pop plus a ring of sparkles.
local function celebrate(card: Frame)
	Sfx.play("rod_equip")
	if calm() then
		return
	end
	local s = Ui.make("UIScale", { Scale = 0.85, Parent = card })
	TweenService:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	for k = 1, 8 do
		local a = k / 8 * math.pi * 2
		local star = Ui.label("✨", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.4),
			Size = UDim2.fromOffset(28, 28),
			ZIndex = 8,
			Parent = card,
		})
		TweenService:Create(star, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, math.cos(a) * 80, 0.4, math.sin(a) * 80),
			TextTransparency = 1,
		}):Play()
		task.delay(0.4, star.Destroy, star)
	end
end

local function text(parent: Instance, s: string, pos: UDim2, size: UDim2, props: { [string]: any }?): TextLabel
	local l = Ui.label(s, { Position = pos, Size = size, ZIndex = 4, Parent = parent })
	for k, v in props or {} do
		(l :: any)[k] = v
	end
	-- phone cards are ~240 px tall: the 14 px floor would cut the small lines
	(l:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 10
	return l
end

-- Scale-sized painted icon (Icons draw in scale units, so the offset box can be swapped).
local function icon(parent: Instance, name: string, pos: UDim2, height: number, z: number?): GuiObject
	local ic = Ui.icon(name, 32)
	ic.Size = UDim2.fromScale(height, height)
	ic.Position = pos
	ic.ZIndex = z or 4
	for _, d in ic:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = z or 4
		end
	end
	Ui.make("UIAspectRatioConstraint", { DominantAxis = Enum.DominantAxis.Height, Parent = ic })
	ic.Parent = parent
	return ic
end

-- Icon + text inside a Ui.button. Children sit inside its UIPadding, so both are placed in that inner box:
-- icon on the left at full inner height, the button's own text moved into a label to its right.
local function withIcon(b: TextButton, name: string, tint: Color3)
	local s = b.Text
	b.Text = ""
	icon(b, name, UDim2.fromScale(0.14, 0.5), if Ui.small() then 0.7 else 1, 5) -- the taller phone button: same icon size
	text(b, s, UDim2.fromScale(0.28, 0), UDim2.fromScale(0.72, 1), { TextColor3 = tint, ZIndex = 5 })
end

-- The rod's lures, centered in `holder`: one row of up to 8, on landscape phones up to 2 rows of 4 (8 in a row
-- would be ~14 px each there).
local function lureRow(holder: Frame, ids: { string })
	local small = Ui.small()
	local perRow = if small then 4 else 8
	local rows = math.ceil(#ids / perRow)
	-- tile pitch in holder widths: few lures are drawn larger, as far as the holder's height allows
	local pitch = if not small then math.min(0.16, 0.97 / #ids) elseif rows == 1 then 0.24 else 0.17
	for k, id in ids do
		local line = (k - 1) // perRow
		local inLine = math.min(perRow, #ids - line * perRow)
		local tile = LureTile.new(id, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + ((k - 1) % perRow - (inLine - 1) / 2) * pitch, (line + 0.5) / rows),
			Size = UDim2.fromScale(pitch * 0.86, pitch * 0.86),
			SizeConstraint = Enum.SizeConstraint.RelativeXX,
			Parent = holder,
		});
		(tile:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 1.5
	end
end

-- All 29 rods together have 176 tiles, each a live ViewportFrame: only the cards on screen (half a card of margin) have their tiles.
local function watchLures(row: ScrollingFrame, cards: { Frame })
	local holders = {}
	for i, c in cards do
		holders[i] = c:FindFirstChild("Lures", true) :: Frame
	end
	task.wait() -- the first layout pass
	while row.Parent do
		local left, width = row.AbsolutePosition.X, row.AbsoluteSize.X
		for i, c in cards do
			local x, w = c.AbsolutePosition.X, c.AbsoluteSize.X
			local near = w > 0 and x + w * 1.5 > left and x - w * 0.5 < left + width
			local holder = holders[i]
			local built = holder:FindFirstChildWhichIsA("GuiObject") ~= nil
			if near and not built then
				lureRow(holder, LureConfig.sets[Economy.rods[i].id])
			elseif built and not near then
				holder:ClearAllChildren()
			end
		end
		task.wait()
	end
end

-- Soft round blob: stacked circles fake a radial falloff (UIGradient is linear only).
-- `strength` is the opacity at the center. Returns the holder so it can drift and pulse.
local function blob(
	parent: Instance,
	color: Color3,
	x: number,
	y: number,
	size: number,
	strength: number,
	z: number
): Frame
	local holder = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(size, size),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundTransparency = 1,
		ZIndex = z,
		Parent = parent,
	})
	local rings = 5
	local each = 1 - (1 - math.clamp(strength, 0, 0.98)) ^ (1 / rings)
	for k = 1, rings do
		local s = 1 - (k - 1) / rings
		Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(s, s),
			BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), (k - 1) / rings * 0.5),
			BackgroundTransparency = 1 - each,
			ZIndex = z,
			Parent = holder,
		}, { Ui.corner(999) })
	end
	return holder
end

-- Effect cloud behind the rod, from the rod's RodLooks fx and glow color: none for the first rod, then a
-- glow, drifting clouds, a spark spray (or rising bubbles), twinkles and turning rays, all growing with the fx.
-- Returns an animator (time) -> () or nil when it is still.
local function effects(area: Frame, look: RodLooks.RodLook, glow: string, dim: boolean): ((number) -> ())?
	local fx = look.fx
	local power = (fx.sparkles or 0) + (fx.bubbles or 0) + (fx.aura or 0) + (fx.light or 0) * 2 + (fx.trail or 0) * 10
	if power <= 0 then
		return nil
	end
	local p = math.clamp(math.sqrt(power / 38), 0.15, 1)
	local keep = if dim then 0.85 else 1 -- locked rods: same effect, a little fainter
	local color = Color3.fromHex(glow)
	local deep = shade(color, 0.7)
	local rng = Random.new(power * 1000)

	local core = blob(area, color, 0.5, 0.5, 0.55 + 0.5 * p, (0.35 + 0.55 * p) * keep, 1)
	local clouds: { { f: Frame, a: number, r: number } } = {}
	for k = 1, 1 + math.round(p * 4) do
		local a = k / (1 + math.round(p * 4)) * math.pi * 2
		local tint = if k % 2 == 0 then deep else color:Lerp(Color3.new(1, 1, 1), 0.2)
		clouds[k] = {
			f = blob(area, tint, 0.5, 0.5, 0.4 + 0.25 * p, (0.25 + 0.4 * p) * keep, 1),
			a = a,
			r = 0.12 + 0.12 * p,
		}
	end
	local rays: Frame? = nil
	if fx.aura or fx.trail or p > 0.45 then
		local r = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1.3, 1.3),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundTransparency = 1,
			ZIndex = 1,
			Parent = area,
		})
		local n = math.clamp(math.round(5 + p * 7), 5, 12)
		for k = 1, n do
			Ui.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.05 + 0.05 * p, 1),
				Rotation = k * 180 / n,
				BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.3),
				BackgroundTransparency = 1 - (0.5 + 0.4 * p) * keep,
				BorderSizePixel = 0,
				ZIndex = 1,
				Parent = r,
			}, {
				Ui.make("UIGradient", {
					Rotation = 90,
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.5, 0),
						NumberSequenceKeypoint.new(1, 1),
					}),
				}),
			})
		end
		rays = r
	end
	-- spark spray: dots fly out from the middle and fade; bubble rods send them upward instead
	local up = (fx.bubbles or 0) > 0
	local dots: { { f: Frame, bubble: boolean, a: number, off: number, speed: number } } = {}
	for k = 1, math.round(4 + p * 14) do
		local f = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromScale(0.035 + rng:NextNumber() * 0.04, 0.035 + rng:NextNumber() * 0.04),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundColor3 = if k % 3 == 0 then Color3.new(1, 1, 1) else color:Lerp(Color3.new(1, 1, 1), 0.35),
			ZIndex = 3,
			Parent = area,
		}, { Ui.corner(999) })
		local bubble = up and k % 2 == 0
		if bubble then
			Ui.stroke(color, 1).Parent = f
		end
		dots[k] = {
			f = f,
			bubble = bubble,
			a = rng:NextNumber() * math.pi * 2,
			off = rng:NextNumber(),
			speed = 0.35 + rng:NextNumber() * 0.4,
		}
	end
	local sparks: { TextLabel } = {}
	for k = 1, math.clamp(math.round((fx.sparkles or 0) * 0.8), 0, 8) do
		local a = k * 2.4
		sparks[k] = Ui.label("✦", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + math.cos(a) * 0.36, 0.5 + math.sin(a) * 0.38),
			Size = UDim2.fromScale(0.16, 0.16),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			TextColor3 = Color3.new(1, 1, 1):Lerp(color, 0.3),
			ZIndex = 3,
			Parent = area,
		})
	end

	local function place(t: number)
		for _, d in dots do
			local u = (t * d.speed + d.off) % 1
			if d.bubble then
				d.f.Position =
					UDim2.fromScale(0.5 + math.cos(d.a) * 0.3 + math.sin(t * 2 + d.off * 6) * 0.03, 0.95 - u * 0.9)
				d.f.BackgroundTransparency = 0.6 + u * 0.4
			else
				local dist = 0.05 + u * 0.5
				d.f.Position = UDim2.fromScale(0.5 + math.cos(d.a) * dist * 0.75, 0.5 + math.sin(d.a) * dist)
				d.f.BackgroundTransparency = 1 - (1 - u) * keep
			end
		end
	end
	if calm() then
		place(0.4)
		return nil
	end
	return function(t: number)
		if rays then
			rays.Rotation = t * 20
		end
		local pulse = 1 + math.sin(t * (1.5 + p * 2)) * 0.07
		local s = (0.55 + 0.5 * p) * pulse
		core.Size = UDim2.fromScale(s, s)
		for k, c in clouds do
			local a = c.a + t * 0.4 * (if k % 2 == 0 then -1 else 1)
			c.f.Position = UDim2.fromScale(0.5 + math.cos(a) * c.r * 1.2, 0.5 + math.sin(a) * c.r)
		end
		for k, sp in sparks do
			local w = math.sin(t * 3 + k * 1.7)
			sp.TextTransparency = math.clamp(0.4 - w * 0.6, 0, 1)
			sp.Rotation = t * 60 + k * 40
		end
		place(t)
	end
end

-- The real held rod (RodBuilder), tilted tip up-right along the art area's diagonal, about 80% of it.
-- Aimed from the Tip and Grip attachments: a sculpted Body can be turned inside its own part.
local function rodView(area: Frame, i: number, dim: boolean)
	local vp = Ui.make("ViewportFrame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Ambient = Color3.fromRGB(210, 210, 220),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-1, -1, -1),
		ImageColor3 = if dim then Color3.fromRGB(215, 215, 220) else Color3.new(1, 1, 1),
		ZIndex = 2,
		Parent = area,
	})
	local model = RodBuilder.build(i)
	for _, d in model:GetDescendants() do -- particles, trails and lights don't render in a viewport
		if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Light") then
			d:Destroy()
		end
	end
	local handle = model.PrimaryPart :: BasePart
	local tip = handle:FindFirstChild("Tip") :: Attachment
	local grip = handle:FindFirstChild("Grip") :: Attachment
	local from = (tip.WorldPosition - grip.WorldPosition).Unit
	local aspect = CARD_ASPECT / artH()
	local to = Vector3.new(aspect, 1, 0.25).Unit -- the area's diagonal, turned a little toward the camera
	local axis = from:Cross(to)
	local turn = if axis.Magnitude < 1e-4
		then (if from:Dot(to) > 0 then CFrame.identity else CFrame.Angles(0, 0, math.pi))
		else CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(from:Dot(to), -1, 1)))
	model:PivotTo(turn * model:GetPivot())
	model.Parent = vp
	-- world box of the parts (GetBoundingBox is in the handle's axes)
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local h = part.Size / 2
			for _, c in { Vector3.new(1, 1, 1), Vector3.new(1, 1, -1), Vector3.new(1, -1, 1), Vector3.new(1, -1, -1) } do
				for _, sgn in { 1, -1 } do
					local w = part.CFrame:PointToWorldSpace(h * c * sgn)
					lo, hi = lo:Min(w), hi:Max(w)
				end
			end
		end
	end
	local center, ext = (lo + hi) / 2, hi - lo
	local fov = 30
	local viewH = math.max(ext.Y, ext.X / aspect) / 0.82
	local cam = Ui.make("Camera", { FieldOfView = fov, Parent = vp })
	cam.CFrame =
		CFrame.lookAt(center + Vector3.new(0, 0, viewH / (2 * math.tan(math.rad(fov / 2))) + ext.Z / 2), center)
	vp.CurrentCamera = cam
end

local function card(row: ScrollingFrame, i: number, data: any): (Frame, GuiObject?, ((number) -> ())?)
	local rod = Economy.rods[i]
	local newest = data.upgrades.rod + 1 -- index of the best owned rod
	local state = if i == AnimalStats.rodIndex(data)
		then "EQUIPPED"
		elseif i <= newest then "EQUIP"
		elseif i == newest + 1 then "NEXT"
		else "LOCKED"
	local tier = tierOf(i)
	local locked = state == "LOCKED"
	local c = Ui.make("Frame", {
		Name = `Card{i}`,
		BackgroundColor3 = cardColor(tier),
		Size = UDim2.new(1, 0, 1, -18),
		LayoutOrder = i,
		Parent = row,
	}, {
		Ui.make("UIAspectRatioConstraint", { AspectRatio = CARD_ASPECT, DominantAxis = Enum.DominantAxis.Height }),
		Ui.corner(16),
		-- color + tier word + border thickness carry the tier; the equipped card gets a gold ring
		Ui.stroke(
			if state == "EQUIPPED" then Ui.colors.accent else Ui.colors.ink,
			if state == "EQUIPPED" then 5 else 2 + tier.order * 0.3
		),
		-- lighter top, a little deeper at the bottom
		Ui.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(175, 175, 175)),
			}),
		}),
	})
	-- faint diagonal stripes over the card, like the reference's pattern
	local pattern = Ui.make("Frame", {
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 1, -8),
		ZIndex = 1,
		Parent = c,
	})
	for k = -3, 8 do
		Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(k * 0.16, 0.5),
			Size = UDim2.new(0.05, 0, 2, 0),
			Rotation = 30,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.9,
			BorderSizePixel = 0,
			ZIndex = 1,
			Parent = pattern,
		})
	end

	text(c, rod.name, UDim2.fromScale(0.05, 0.025), UDim2.fromScale(0.9, 0.1))
	local word = text(c, tier.id, UDim2.fromScale(0.15, 0.12), UDim2.fromScale(0.7, 0.055))
	if tier.id == "Secret" then -- top tier: rainbow word, like the genre's top rarity
		Ui.make("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHex("#FF5E5E")),
				ColorSequenceKeypoint.new(0.33, Color3.fromHex("#FFE45E")),
				ColorSequenceKeypoint.new(0.66, Color3.fromHex("#5EFFB0")),
				ColorSequenceKeypoint.new(1, Color3.fromHex("#7A8BFF")),
			}),
			Parent = word,
		})
	end

	-- the region it is made for, and what it does where the player fishes now (AnimalStats.rodFit)
	local _, at = AnimalStats.eggAt(data.reach)
	local phone = Ui.small() -- ~115 px for a line there: about 20 letters
	local made = Eggs[rod.region].name
	local fit = Formulas.rodFit(Economy.rods, i, at, Economy.rodStep, Economy.rodFloor)
	text(c, if phone then made else `Made for {made}`, UDim2.fromScale(0.05, 0.175), UDim2.fromScale(0.9, 0.055))
	text(
		c,
		`{if fit >= 1 then "Full" else `{math.floor(fit * 100 + 0.5)}%`} Reach {if phone then "+" else "and"} luck`,
		UDim2.fromScale(0.05, 0.23),
		UDim2.fromScale(0.9, 0.055),
		{ TextColor3 = if fit >= 1 then Ui.colors.money else Color3.fromHex("#FF9A9A") } -- light: cards can be green or red
	)

	-- no box: the effects and rod sit straight on the card
	local area = Ui.make("Frame", {
		Name = "Art",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, ART_Y),
		Size = UDim2.fromScale(1, artH()),
		ZIndex = 1,
		Parent = c,
	})
	local look, held = RodLooks[math.min(i, #RodLooks)], RodFx.rods[rod.id]
	-- same color as the effects on the held rod
	local animate = effects(area, look, if held and held.tip then held.tip.color else look.glow, locked)
	rodView(area, i, locked)

	-- stat strip: the rod's lures (tiles by watchLures)
	local small = Ui.small()
	local strip = Ui.make("Frame", {
		BackgroundColor3 = Ui.colors.ink,
		BackgroundTransparency = 0.35,
		Position = UDim2.fromScale(0.06, ART_Y + artH()),
		Size = UDim2.fromScale(0.88, if small then 0.2 else 0.17),
		ZIndex = 3,
		Parent = c,
	}, { Ui.corner(10) })
	Ui.make("Frame", {
		Name = "Lures",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.02, 0.05),
		Size = UDim2.fromScale(0.96, 0.9),
		ZIndex = 4,
		Parent = strip,
	})

	local bottom = {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.975),
		Size = UDim2.fromScale(0.88, if Ui.small() then 0.24 else 0.17),
		ZIndex = 4,
	}
	local action: GuiObject? = nil
	local b: TextButton
	if state == "NEXT" then
		local affordable = data.coins >= rod.price
		b = Ui.button(
			NumberFormat.short(rod.price),
			if affordable then Ui.colors.good else Ui.colors.panelLight,
			function()
				if affordable then
					buyRemote:FireServer("rod")
				elseif Ui.pressed() then
					Ui.deny(Ui.pressed() :: GuiObject)
				end
			end,
			bottom
		)
		withIcon(b, "coin", if affordable then Ui.colors.text else Ui.colors.bad)
		action = b
	elseif state == "EQUIP" then
		b = Ui.button("EQUIP", Color3.fromHex("#F2F4F8"), function()
			equipRemote:FireServer(i)
			Sfx.play("rod_equip")
		end, bottom)
		b.TextColor3 = Ui.colors.ink
		for _, s in b:GetChildren() do -- dark text on white: drop the dark text outline
			if s:IsA("UIStroke") and s.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
				s.Enabled = false
			end
		end
		action = b
	elseif state == "LOCKED" then
		b = Ui.button(NumberFormat.short(rod.price), Ui.colors.panelLight, function()
			if Ui.pressed() then
				Ui.deny(Ui.pressed() :: GuiObject) -- buy the earlier rods first
			end
		end, bottom)
		b.AutoButtonColor = false
		withIcon(b, "lock", Ui.colors.muted)
	else -- EQUIPPED
		b = Ui.button("EQUIPPED", Ui.colors.panelLight, function() end, bottom)
		b.AutoButtonColor = false
		b.TextColor3 = Ui.colors.accent
	end
	b.Parent = c
	return c, action, animate
end

local function stopAnim()
	if animConn then
		animConn:Disconnect()
		animConn = nil
	end
	table.clear(animators)
end

local function render(force: boolean?)
	local content = openContent
	local data = State.data
	if content == nil or data == nil then
		return
	end
	local level = data.upgrades.rod
	local cost = AnimalStats.upgradeCost("rod", level)
	local sig =
		`{level}|{AnimalStats.rodIndex(data)}|{select(2, AnimalStats.eggAt(data.reach))}|{cost ~= nil and data.coins >= cost}`
	if not force and (sig == lastSig or Ui.scrolling(content, render)) then
		return
	end
	lastSig = sig
	stopAnim()
	local old = content:FindFirstChild("Row") :: ScrollingFrame?
	local keepX = if old then old.CanvasPosition.X else 0
	content:ClearAllChildren()
	local row = Ui.make("ScrollingFrame", {
		Name = "Row",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, if Ui.small() then 0 else -32), -- phones: no footer, the cards need the height
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.None, -- sized below from the real card widths (aspect-ratio cards made Automatic lag)
		ScrollingDirection = Enum.ScrollingDirection.X,
		HorizontalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Ui.colors.muted,
		CanvasPosition = Vector2.new(keepX, 0),
		Parent = content,
	}, {
		Ui.make("UIListLayout", {
			Name = "List",
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Ui.make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
	})
	row:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		content:SetAttribute("ListScrolledAt", os.clock()) -- Ui.scrolling holds a rebuild while the player drags
	end)
	local rowList = row:FindFirstChild("List") :: UIListLayout
	local function fitCanvas()
		-- content + left/right padding + a little end room, so the last card ends clean
		row.CanvasSize = UDim2.fromOffset(rowList.AbsoluteContentSize.X + 24, 0)
	end
	rowList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fitCanvas)
	-- footer hint, like the reference
	local foot = Ui.make("Frame", {
		Visible = not Ui.small(),
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(1, 0, 0, 28),
		Parent = content,
	})
	icon(foot, "luck", UDim2.new(0, 14, 0.5, 0), 1)
	text(
		foot,
		`You fish in {AnimalStats.eggAt(data.reach).name}: its rod gives full Reach and luck. Better lures = better fish!`,
		UDim2.fromOffset(32, 0),
		UDim2.new(1, -32, 1, 0),
		{
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.colors.accent,
		}
	)

	local equippedCard: Frame? = nil
	local cards: { Frame } = {}
	local buy: GuiObject? = nil
	for i = 1, #Economy.rods do
		local c, action, animate = card(row, i, data)
		cards[i] = c
		if i == level + 1 then
			equippedCard = c
		end
		buy = buy or action
		if animate then
			table.insert(animators, animate)
		end
	end
	task.spawn(watchLures, row, cards)
	if #animators > 0 then
		local t0 = os.clock()
		animConn = RunService.Heartbeat:Connect(function()
			if row.Parent == nil then
				stopAnim()
				return
			end
			local t = os.clock() - t0
			for _, fn in animators do
				fn(t)
			end
		end)
	end
	local bought = lastLevel ~= nil and level > lastLevel
	if force or bought then
		-- open on the next rod to buy (or the last one when all are owned)
		scrollTo(row, math.min(level + 2, #Economy.rods), bought)
	end
	if bought and equippedCard then
		celebrate(equippedCard)
	end
	lastLevel = level
	if Ui.input == "Gamepad" then
		GuiService.SelectedObject = buy
	end
end

local RodPanel = {}

function RodPanel.open()
	local frame, content = Ui.panel(screen, "Rod Shop", function()
		openContent = nil
		stopAnim()
	end, Ui.colors.orange)
	-- wider than the house panel: about 3 cards on desktop, 2+ on phones
	if not Ui.small() then
		frame.Size = UDim2.fromScale(0.72, 0.8)
	end
	(frame:FindFirstChildOfClass("UISizeConstraint") :: UISizeConstraint).MaxSize = Vector2.new(1000, 600)
	openContent = content
	lastLevel = State.data and State.data.upgrades.rod
	render(true)
end

State.Changed:Connect(function()
	render(false)
end)

return RodPanel
