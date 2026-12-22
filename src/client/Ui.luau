--!strict
-- Tiny UI kit: instance builder, theme, buttons, panels. One panel open at a time.
-- Look: bright saturated fills with a glossy top-light gradient, thick dark outlines,
-- chunky outlined text, colored header band on panels.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)
local Icons = require(script.Parent.Icons)
local Track = require(script.Parent.Track)
local Ui = {}

-- Reduced motion: the Roblox accessibility setting or the in-game toggle.
function Ui.calm(): boolean
	return GuiService.ReducedMotionEnabled or (State.data ~= nil and State.data.settings.reducedMotion == true)
end

-- Input type: "Touch" | "Gamepad" | "KeyboardAndMouse". PreferredInput when the engine has it,
-- else the last input used.
local function readInput(): string
	local ok, pref = pcall(function()
		return (UserInputService :: any).PreferredInput
	end)
	if ok and pref then
		return pref.Name
	end
	local last = UserInputService:GetLastInputType()
	if last == Enum.UserInputType.Touch then
		return "Touch"
	elseif string.find(last.Name, "Gamepad") then
		return "Gamepad"
	elseif last == Enum.UserInputType.Keyboard or string.find(last.Name, "Mouse") then
		return "KeyboardAndMouse"
	end
	return if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		then "Touch"
		else "KeyboardAndMouse"
end
Ui.input = readInput()
local inputListeners: { (string) -> () } = {}
local function refreshInput()
	local now = readInput()
	if now ~= Ui.input then
		Ui.input = now
		for _, fn in inputListeners do
			task.spawn(fn, now)
		end
	end
end
pcall(function()
	UserInputService:GetPropertyChangedSignal("PreferredInput" :: any):Connect(refreshInput)
end)
UserInputService.LastInputTypeChanged:Connect(refreshInput)

-- Calls fn now and whenever the input type changes.
function Ui.onInput(fn: (string) -> ())
	table.insert(inputListeners, fn)
	task.spawn(fn, Ui.input)
end

-- Picks the prompt text for the current input type.
function Ui.prompt(keyboard: string, gamepad: string, touch: string): string
	return if Ui.input == "Touch" then touch elseif Ui.input == "Gamepad" then gamepad else keyboard
end

-- One scale for fixed-pixel HUD pieces, from the viewport's short side (phone ~0.6, desktop 1-1.1).
function Ui.scaleFactor(): number
	local view = workspace.CurrentCamera.ViewportSize
	return math.clamp(math.min(view.X, view.Y) / 820, 0.6, 1.1)
end

-- Adds a UIScale to obj that follows Ui.scaleFactor(). Don't use on a button (pop() owns its UIScale).
function Ui.fit(obj: GuiObject): UIScale
	local s = Ui.make("UIScale", { Scale = Ui.scaleFactor(), Parent = obj })
	local watch = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		s.Scale = Ui.scaleFactor()
	end)
	s.Destroying:Once(function()
		watch:Disconnect()
	end)
	return s
end

-- Tall narrow screens (phone held upright): panels span the width, HUD stacks down.
function Ui.portrait(): boolean
	local view = workspace.CurrentCamera.ViewportSize
	return view.X < view.Y
end

-- Short screens (landscape phones): panels go near full screen.
function Ui.small(): boolean
	return workspace.CurrentCamera.ViewportSize.Y < 500
end

Ui.colors = {
	ink = Color3.fromHex("#14161F"), -- outlines and text stroke
	panel = Color3.fromHex("#262B3D"),
	panelLight = Color3.fromHex("#353C57"),
	accent = Color3.fromHex("#FFD23F"),
	money = Color3.fromHex("#7CFF4F"),
	good = Color3.fromHex("#3ED34A"),
	bad = Color3.fromHex("#FF4545"),
	blue = Color3.fromHex("#2F9BFF"),
	purple = Color3.fromHex("#A35CFF"),
	orange = Color3.fromHex("#FF9F1C"),
	text = Color3.new(1, 1, 1),
	muted = Color3.fromHex("#AEB6CE"),
}
Ui.font = Enum.Font.FredokaOne

function Ui.make(className: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(className)
	local parent = nil
	for k, v in props or {} do
		if k == "Parent" then
			parent = v
		else
			(inst :: any)[k] = v
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	inst.Parent = parent
	return inst
end

function Ui.corner(px: number?): UICorner
	return Ui.make("UICorner", { CornerRadius = UDim.new(0, px or 12) })
end

function Ui.stroke(color: Color3?, thickness: number?): UIStroke
	return Ui.make("UIStroke", {
		Color = color or Ui.colors.ink,
		Thickness = thickness or 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

-- Glossy top-light: tints the bottom of a fill darker.
function Ui.shine(): UIGradient
	return Ui.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 190, 190)),
		}),
	})
end

function Ui.screen(name: string, order: number?): ScreenGui
	return Ui.make("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, -- clear of the top bar and notches
		DisplayOrder = order or 0,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
end

function Ui.label(text: string, props: { [string]: any }?): TextLabel
	local l = Ui.make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Ui.font,
		Text = text,
		TextColor3 = Ui.colors.text,
		TextScaled = true,
	}, {
		Ui.make("UIStroke", { Thickness = 2, Color = Ui.colors.ink }),
		Ui.make("UITextSizeConstraint", { MinTextSize = 14, MaxTextSize = 100 }),
	})
	for k, v in props or {} do
		(l :: any)[k] = v
	end
	return l
end

-- Last pressed button: the source for coin flights and the target of a failed-buy shake.
local lastPressed: GuiObject? = nil
local lastPressedAt = 0
local lastPressedPos = Vector2.zero

-- The button pressed in the last 2 s (still on screen), else nil.
function Ui.pressed(): GuiObject?
	if lastPressed and lastPressed.Parent and os.clock() - lastPressedAt < 2 then
		return lastPressed
	end
	return nil
end

-- Screen center of the button pressed in the last 2 s, kept even if a panel re-render destroyed it.
function Ui.pressedAt(): Vector2?
	return if os.clock() - lastPressedAt < 2 then lastPressedPos else nil
end

-- Press feedback shared by buttons and tiles: hover grows, click squashes and springs back with a tick.
-- `glow` (wide cards): hover lights the outline instead, so the card keeps its exact size.
local function pop(b: GuiButton, onClick: () -> (), glow: boolean?)
	local scale = Ui.make("UIScale", { Parent = b })
	local edge: UIStroke? = nil -- the border, not the text outline (Ui.button has both)
	for _, child in b:GetChildren() do
		if child:IsA("UIStroke") and child.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
			edge = child
			break
		end
	end
	edge = edge or b:FindFirstChildOfClass("UIStroke")
	local edgeColor, edgeWidth = if edge then edge.Color else Color3.new(), if edge then edge.Thickness else 0
	local function hover(on: boolean)
		local quick = TweenInfo.new(0.1, Enum.EasingStyle.Quad)
		if not glow then
			TweenService:Create(scale, quick, { Scale = if on then 1.05 else 1 }):Play()
		elseif edge then
			TweenService:Create(edge, quick, {
				Color = if on then Color3.new(1, 1, 1) else edgeColor,
				Thickness = if on then edgeWidth + 2 else edgeWidth,
			}):Play()
		end
	end
	b.MouseEnter:Connect(function()
		hover(true)
	end)
	b.MouseLeave:Connect(function()
		hover(false)
	end)
	b.Activated:Connect(function()
		lastPressed, lastPressedAt = b, os.clock()
		lastPressedPos = b.AbsolutePosition + b.AbsoluteSize / 2
		local down = TweenService:Create(scale, TweenInfo.new(0.06, Enum.EasingStyle.Quad), { Scale = 0.9 })
		down.Completed:Once(function()
			TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end)
		down:Play()
		Sfx.play("ui_click")
		onClick()
	end)
end

-- Press feel (hover, squash, click) for a custom-built button. Once per button: it adds the UIScale.
-- Third arg true: hover glows the outline instead of growing (wide cards).
Ui.pressable = pop

-- Failed action (can't afford): the button flashes red, wiggles and thuds low. No text.
function Ui.deny(b: GuiObject)
	Sfx.play("ui_deny")
	local base = b:GetAttribute("BaseColor") or b.BackgroundColor3
	b:SetAttribute("BaseColor", base)
	b.BackgroundColor3 = Ui.colors.bad
	TweenService:Create(b, TweenInfo.new(0.35), { BackgroundColor3 = base }):Play()
	if Ui.calm() then
		return
	end
	task.spawn(function()
		for _, r in { -7, 7, -5, 5, -2, 0 } do
			b.Rotation = r
			task.wait(0.04)
		end
	end)
end

-- Icon from the shared set (Icons.make), size x size px, centered on its position.
function Ui.icon(name: string, size: number): GuiObject
	local icon: GuiObject = Icons.make(name, size)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	return icon
end

-- An icon as tall as the label, right before its text (after = right after it); follows the text as it changes.
-- A left-aligned label gets its text padded over for a leading icon; otherwise the icon hugs the text.
function Ui.leadIcon(label: TextLabel, name: string, after: boolean?): GuiObject
	local icon = Icons.make(name, 32)
	icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
	icon.Size = UDim2.fromScale(1, 1)
	icon.AnchorPoint = Vector2.new(if after then 0 else 1, 0.5)
	icon.ZIndex = label.ZIndex + 1
	icon.Parent = label
	local left = label.TextXAlignment == Enum.TextXAlignment.Left and not after
	local pad = if left then Ui.make("UIPadding", { Parent = label }) else nil
	local function place()
		if pad then
			pad.PaddingLeft = UDim.new(0, label.AbsoluteSize.Y + 4)
			icon.Position = UDim2.new(0, -4, 0.5, 0) -- UIPadding moves children too: back into the gap
		else
			local w, align = label.TextBounds.X, label.TextXAlignment
			local x = if align == Enum.TextXAlignment.Left
				then 0
				elseif align == Enum.TextXAlignment.Right then 1
				else 0.5
			local start = if align == Enum.TextXAlignment.Left
				then 0
				elseif align == Enum.TextXAlignment.Right then -w
				else -w / 2
			icon.Position = UDim2.new(x, if after then start + w + 4 else start - 4, 0.5, 0)
		end
	end
	label:GetPropertyChangedSignal("TextBounds"):Connect(place)
	label:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()
	return icon
end

-- An icon at the left of a Ui.button, the text starting right of it (Ui.button's UIPadding moves children too).
function Ui.buttonIcon(b: GuiButton, name: string, size: number): GuiObject
	(b:FindFirstChildOfClass("UIPadding") :: UIPadding).PaddingLeft = UDim.new(0, 46)
	local icon = Ui.icon(name, size)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, -38, 0.5, 0)
	icon.ZIndex = b.ZIndex + 1
	icon.Parent = b
	return icon
end

-- Store-style text (user reference 2026-12-21): FredokaOne `h` px tall, thick black outline, solid shadow straight down.
local function outlined(text: string, h: number, color: Color3): Frame
	local holder = Ui.make("Frame", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, h),
	})
	for i, c in { Ui.colors.ink, color } do -- the shadow first, the text over it
		Ui.make("TextLabel", {
			BackgroundTransparency = 1,
			Font = Ui.font,
			Text = text,
			TextSize = h,
			TextColor3 = c,
			AutomaticSize = Enum.AutomaticSize.X,
			Position = UDim2.fromOffset(0, if i == 1 then math.max(2, math.round(h * 0.08)) else 0),
			Size = UDim2.fromOffset(0, h),
			ZIndex = i,
			Parent = holder,
		}, { Ui.make("UIStroke", { Thickness = math.max(2, h * 0.09), Color = Ui.colors.ink }) })
	end
	return holder
end

-- A Robux price, the same look on every card and shop button: the Robux icon, then the number as `outlined` text.
-- `was` = the old price: small, red and struck through, left of the icon (props.wasAbove = true: centered over the
-- number instead, above the frame's top edge; leave room there). The frame's Size Y offset is the text height
-- (default 36 px); with no Size it is as wide as its content. The content is centered in the frame.
function Ui.robuxPrice(parent: Instance, robux: number, was: number?, props: { [string]: any }?): Frame
	local frame = Ui.make("Frame", {
		Name = "RobuxPrice",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 36),
		AutomaticSize = if props and props.Size then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
	}, {
		Ui.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 5),
		}),
	})
	local above = false
	for k, v in props or {} do
		if k == "wasAbove" then
			above = v
		else
			(frame :: any)[k] = v
		end
	end
	local h = if frame.Size.Y.Offset > 0 then frame.Size.Y.Offset else 36
	local icon = Icons.make("robux", h)
	icon.LayoutOrder = 2
	icon.Parent = frame
	local number = outlined(tostring(robux), h, Color3.new(1, 1, 1))
	number.LayoutOrder = 3
	number.Parent = frame
	if was then
		local wh = math.max(14, math.round(h * 0.6))
		local old = outlined(tostring(was), wh, Color3.fromHex("#FF4545"))
		Ui.make("Frame", { -- the strike, over the outline
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 1),
			Size = UDim2.new(1, 6, 0, math.max(2, math.round(wh * 0.12))),
			BackgroundColor3 = Color3.fromHex("#FF4545"),
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = old,
		}, { Ui.stroke(Ui.colors.ink, 1) })
		if above then
			old.AnchorPoint = Vector2.new(0.5, 1)
			old.Position = UDim2.fromScale(0.5, 0)
			old.ZIndex = 3
			old.Parent = number -- not in the row's layout
		else
			old.LayoutOrder = 1
			old.Parent = frame
		end
	end
	frame.Parent = parent
	return frame
end

-- `glow`: hover lights the border instead of growing the button (see pop).
function Ui.button(
	text: string,
	color: Color3,
	onClick: () -> (),
	props: { [string]: any }?,
	glow: boolean?
): TextButton
	local b = Ui.make("TextButton", {
		AutoButtonColor = true,
		BackgroundColor3 = color,
		Font = Ui.font,
		Text = text,
		TextColor3 = Ui.colors.text,
		TextScaled = true,
	}, {
		Ui.corner(12),
		Ui.stroke(),
		Ui.shine(),
		-- second stroke outlines the text (a Border stroke can't)
		Ui.make(
			"UIStroke",
			{ Thickness = 2, Color = Ui.colors.ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }
		),
		Ui.make("UIPadding", {
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
			PaddingTop = UDim.new(0, 5),
			PaddingBottom = UDim.new(0, 5),
		}),
		Ui.make("UITextSizeConstraint", { MinTextSize = 14, MaxTextSize = 100 }),
	})
	for k, v in props or {} do
		(b :: any)[k] = v
	end
	pop(b, onClick, glow)
	return b
end

-- Square menu tile: big icon (Ui.icon name) over a caption.
function Ui.tile(icon: string, caption: string, color: Color3, onClick: () -> (), props: { [string]: any }?): TextButton
	local b = Ui.make("TextButton", {
		AutoButtonColor = true,
		BackgroundColor3 = color,
		Text = "",
		Size = UDim2.fromOffset(84, 84),
	}, { Ui.corner(16), Ui.stroke(Ui.colors.ink, 3), Ui.shine() })
	-- darker bottom lip: reads as a raised, pressable block (the genre's drop-shadow look)
	local hue, sat, val = color:ToHSV()
	Ui.make("Frame", {
		Name = "Lip",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 10),
		BackgroundColor3 = Color3.fromHSV(hue, math.min(1, sat * 1.1), val * 0.6),
		Parent = b,
	}, { Ui.corner(16) })
	local art = Ui.icon(icon, 50)
	art.Position = UDim2.new(0.5, 0, 0, 32)
	art.Parent = b
	local label =
		Ui.label(caption, { Size = UDim2.new(1, -6, 0.3, 0), Position = UDim2.new(0, 3, 0.66, 0), Parent = b })
	-- phone tiles are ~50 px: "Rewards" needs ~10 px text there instead of cutting off
	local fitText = label:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint
	fitText.MinTextSize = 10
	for k, v in props or {} do
		(b :: any)[k] = v
	end
	pop(b, onClick)
	return b
end

-- One shared RenderStepped drives every idle effect (shine, spin); it stops when none are left.
local idle: { [Instance]: (number) -> () } = {}
local idleConn: RBXScriptConnection? = nil
local function addIdle(obj: Instance, fn: (number) -> ())
	idle[obj] = fn
	if idleConn == nil then
		idleConn = RunService.RenderStepped:Connect(function()
			local t = os.clock()
			for o, f in idle do
				if o:IsDescendantOf(game) then
					f(t)
				else
					idle[o] = nil
				end
			end
			if next(idle) == nil and idleConn then
				idleConn:Disconnect()
				idleConn = nil
			end
		end)
	end
end

-- The object's UIScale (made once for hoverLift; buttons already own one from pop).
local function scaleOf(obj: GuiObject): UIScale
	return obj:FindFirstChildOfClass("UIScale") or Ui.make("UIScale", { Parent = obj })
end

-- Soft white shine band sweeping across a card every `period` s (resting between sweeps). `peak` is the band's
-- center transparency (default 0.6; lower = brighter flash). `sweep` = seconds one pass takes (default 40% of the
-- period). Reduced motion: none.
function Ui.shineSweep(card: GuiObject, period: number?, phase: number?, corner: number?, peak: number?, sweep: number?)
	if Ui.calm() then
		return
	end
	local over = Ui.make("Frame", {
		Name = "Shine",
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.fromScale(1, 1),
		Active = false,
	}, { Ui.corner(corner or 14) })
	local g = Ui.make("UIGradient", {
		Rotation = 25,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.42, 1),
			NumberSequenceKeypoint.new(0.5, peak or 0.6),
			NumberSequenceKeypoint.new(0.58, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Offset = Vector2.new(-1, 0),
		Parent = over,
	})
	over.Parent = card
	local per, ph = period or 3, phase or 0
	local part = if sweep then sweep / per else 0.4 -- share of the period the band is moving
	addIdle(over, function(t)
		local f = ((t + ph) / per) % 1
		g.Offset = Vector2.new(if f < part then -1 + f / part * 2 else 1, 0)
	end)
end

-- Rotating gradient (a glow on a UIStroke or a frame): 1 turn per `seconds`.
function Ui.spin(g: UIGradient, seconds: number?)
	if Ui.calm() then
		return
	end
	local per = seconds or 4
	addIdle(g, function(t)
		g.Rotation = (t / per % 1) * 360
	end)
end

-- Hover/touch-press lift for a non-button card: grows 1.05 and shines once. Buttons get this from pop already.
function Ui.hoverLift(card: GuiObject)
	local scale = scaleOf(card)
	local function to(v: number)
		TweenService:Create(scale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = v }):Play()
	end
	card.MouseEnter:Connect(function()
		to(1.05)
	end)
	card.MouseLeave:Connect(function()
		to(1)
	end)
	card.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch then
			to(1.05)
		end
	end)
	card.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch then
			to(1)
		end
	end)
end

local closeCurrent: (() -> ())? = nil
local dimGui: ScreenGui? = nil -- full-screen dim behind a touch panel (made on first use)
local openScreen: ScreenGui? = nil -- screen of the open panel (menu tiles toggle it closed)

-- Centered panel: colored header band with title + close button over a dark body.
-- Returns (frame, content, close).
function Ui.panel(screen: ScreenGui, title: string, onClose: (() -> ())?, color: Color3?): (Frame, Frame, () -> ())
	if closeCurrent then
		closeCurrent()
	end
	local small = Ui.small()
	-- touch: dim backdrop makes the panel modal; tapping outside closes it
	-- The dim sits in its own full-screen gui (no safe insets) so the notch strips and top bar dim too;
	-- the invisible tap catcher stays in the panel's screen, above the CAST button.
	local backdrop: TextButton? = nil
	local dim: Frame? = nil
	if Ui.input == "Touch" then
		backdrop = Ui.make("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Parent = screen,
		})
		dimGui = dimGui
			or Ui.make("ScreenGui", {
				Name = "PanelDim",
				ResetOnSpawn = false,
				ScreenInsets = Enum.ScreenInsets.None,
				ClipToDeviceSafeArea = false,
				DisplayOrder = 4, -- over the HUD (1-3), under panels (5)
				Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
			})
		dim = Ui.make("Frame", {
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.55,
			Size = UDim2.fromScale(1, 1),
			Parent = dimGui,
		})
	end
	local frame = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		-- small screens: shifted right of the menu tiles, near full height
		Position = if small then UDim2.fromScale(0.58, 0.5) else UDim2.fromScale(0.5, 0.5),
		Size = if small
			then UDim2.fromScale(0.78, 0.96)
			elseif Ui.portrait() then UDim2.fromScale(0.96, 0.82)
			else UDim2.fromScale(0.55, 0.75),
		BackgroundColor3 = Ui.colors.panel,
		Parent = screen,
	}, {
		Ui.corner(18),
		Ui.stroke(Ui.colors.ink, 4),
		Ui.make("UISizeConstraint", { MinSize = Vector2.new(300, 220), MaxSize = Vector2.new(720, 560) }),
	})
	local header = Ui.make("Frame", {
		Name = "Header",
		BackgroundColor3 = color or Ui.colors.blue,
		Size = UDim2.new(1, 0, 0, 60),
		Parent = frame,
	}, { Ui.corner(18) })
	-- square off the header's bottom corners
	Ui.make("Frame", {
		BackgroundColor3 = color or Ui.colors.blue,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -18),
		Size = UDim2.new(1, 0, 0, 18),
		Parent = header,
	})
	Ui.label(title, {
		Size = UDim2.new(1, -90, 0, 44),
		Position = UDim2.fromOffset(18, 8),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
		Parent = header,
	})
	local content = Ui.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 72),
		Size = UDim2.new(1, -28, 1, -86),
		Parent = frame,
	})

	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		if closeCurrent == close then
			closeCurrent = nil
			openScreen = nil
		end
		task.defer(function()
			if openScreen == nil then -- not when another panel takes its place
				Sfx.play("ui_close")
			end
		end)
		if onClose then
			onClose()
		end
		-- shrink away, then remove
		local out = frame:FindFirstChildOfClass("UIScale")
		if out then
			TweenService
				:Create(out, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.6 })
				:Play()
		end
		frame.Interactable = false
		if backdrop then
			backdrop:Destroy()
		end
		if dim then
			dim:Destroy()
		end
		task.delay(0.12, function()
			frame:Destroy()
		end)
	end
	if backdrop then
		backdrop.Activated:Connect(close)
	end
	Ui.button("X", Ui.colors.bad, close, {
		Size = UDim2.fromOffset(48, 46),
		Position = UDim2.new(1, -60, 0, 7),
		ZIndex = 3,
		Parent = frame,
	})
	closeCurrent = close
	openScreen = screen
	Track("panel", screen.Name)
	Sfx.play("ui_open")

	-- One fluid pop: 0.7 -> overshoot -> 1 (Back Out, 0.3 s) with a quick fade. Driven by its own clock with a capped
	-- step: a TweenService tween runs on wall time, so the slow first frame of a big panel (the shop builds dozens of
	-- cards) skipped it to mid-overshoot and the player saw big, then small, then big.
	local scale = Ui.make("UIScale", { Scale = if Ui.calm() then 1 else 0.7, Parent = frame })
	if not Ui.calm() then
		frame.BackgroundTransparency = 1
		local t = 0
		local step: RBXScriptConnection
		step = RunService.RenderStepped:Connect(function(dt)
			t += math.min(dt, 1 / 30)
			local a = math.min(t / 0.3, 1)
			if closed then -- closing takes over the scale
				step:Disconnect()
				return
			end
			scale.Scale = 0.7 + 0.3 * TweenService:GetValue(a, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			frame.BackgroundTransparency = 1 - math.min(t / 0.15, 1)
			if a >= 1 then
				step:Disconnect()
			end
		end)
	end
	return frame, content, close
end

function Ui.openScreen(): ScreenGui?
	return openScreen
end

function Ui.closePanel()
	if closeCurrent then
		closeCurrent()
	end
end

-- Menu tile handler: opens the panel, or closes it when it is already open (however it was opened,
-- tile or world prompt). `name` is the panel's ScreenGui name.
function Ui.toggle(name: string, open: () -> ()): () -> ()
	return function()
		if openScreen and openScreen.Name == name then
			Ui.closePanel()
		else
			open()
		end
	end
end

-- True while the list in `parent` moved in the last 0.4 s: a rebuild now would destroy the frame under the
-- finger and kill the drag. `again(false)` then runs once, 0.4 s later (and may wait again).
-- shortcut: a finger held still for over 0.4 s is not seen as scrolling, track touch input if it shows.
function Ui.scrolling(parent: Instance, again: (boolean?) -> ()): boolean
	local at = parent:GetAttribute("ListScrolledAt")
	if not at or os.clock() - at > 0.4 then
		return false
	end
	if not parent:GetAttribute("ListPending") then
		parent:SetAttribute("ListPending", true)
		task.delay(0.4, function()
			parent:SetAttribute("ListPending", nil)
			if parent.Parent then
				again(false)
			end
		end)
	end
	return true
end

-- Panels clear and remake their list when data changes; the scroll is kept on the parent so it survives.
function Ui.list(parent: Instance, padding: number?): ScrollingFrame
	local keepY = parent:GetAttribute("ListScrollY") or 0
	local list = Ui.make("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		Parent = parent,
	}, {
		Ui.make("UIListLayout", { Padding = UDim.new(0, padding or 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	}) :: ScrollingFrame
	local restoring = false -- our own move back is not the player scrolling
	if keepY > 0 then
		-- AutomaticCanvasSize grows a frame later; until then the position is clamped to 0
		local grow
		grow = list:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(function()
			restoring = true
			list.CanvasPosition = Vector2.new(0, keepY)
			restoring = false
			if list.CanvasPosition.Y >= keepY - 1 then
				grow:Disconnect()
			end
		end)
		task.delay(0.5, function()
			grow:Disconnect()
		end)
	end
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		parent:SetAttribute("ListScrollY", list.CanvasPosition.Y)
		if not restoring then
			parent:SetAttribute("ListScrolledAt", os.clock())
		end
	end)
	return list
end

return Ui
