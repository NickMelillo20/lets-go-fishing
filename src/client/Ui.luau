--!strict
-- Tiny UI kit: instance builder, theme, buttons, panels. One panel open at a time.
-- Look: bright saturated fills with a glossy top-light gradient, thick dark outlines,
-- chunky outlined text, colored header band on panels.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Sfx = require(script.Parent.Sfx)
local Ui = {}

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
		IgnoreGuiInset = false,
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
	}, { Ui.make("UIStroke", { Thickness = 2, Color = Ui.colors.ink }) })
	for k, v in props or {} do
		(l :: any)[k] = v
	end
	return l
end

-- Press feedback shared by buttons and tiles: hover grows + tilts, click squashes, bounces and ticks.
local function pop(b: GuiButton, onClick: () -> ())
	local scale = Ui.make("UIScale", { Parent = b })
	local rest = b.Rotation
	b.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1.08 }):Play()
		TweenService:Create(b, TweenInfo.new(0.15), { Rotation = rest - 2 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.15), { Scale = 1 }):Play()
		TweenService:Create(b, TweenInfo.new(0.15), { Rotation = rest }):Play()
	end)
	b.Activated:Connect(function()
		scale.Scale = 0.82
		TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Elastic), { Scale = 1 }):Play()
		Sfx.play("tick", 1.3)
		onClick()
	end)
end

function Ui.button(text: string, color: Color3, onClick: () -> (), props: { [string]: any }?): TextButton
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
	})
	for k, v in props or {} do
		(b :: any)[k] = v
	end
	pop(b, onClick)
	return b
end

-- Square menu tile: big emoji icon over a caption.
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
	Ui.label(icon, { Size = UDim2.fromScale(1, 0.62), Position = UDim2.fromScale(0, 0.04), Parent = b })
	Ui.label(caption, { Size = UDim2.new(1, -6, 0.3, 0), Position = UDim2.new(0, 3, 0.66, 0), Parent = b })
	for k, v in props or {} do
		(b :: any)[k] = v
	end
	pop(b, onClick)
	return b
end

local closeCurrent: (() -> ())? = nil
local openScreen: ScreenGui? = nil -- screen of the open panel (menu tiles toggle it closed)

-- Centered panel: colored header band with title + close button over a dark body.
-- Returns (frame, content, close).
function Ui.panel(screen: ScreenGui, title: string, onClose: (() -> ())?, color: Color3?): (Frame, Frame, () -> ())
	if closeCurrent then
		closeCurrent()
	end
	local frame = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.55, 0.75),
		BackgroundColor3 = Ui.colors.panel,
		Parent = screen,
	}, {
		Ui.corner(18),
		Ui.stroke(Ui.colors.ink, 4),
		Ui.make("UISizeConstraint", { MinSize = Vector2.new(320, 320), MaxSize = Vector2.new(720, 560) }),
	})
	local header = Ui.make("Frame", {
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
		if onClose then
			onClose()
		end
		-- shrink away, then remove
		local out = frame:FindFirstChildOfClass("UIScale")
		if out then
			TweenService
				:Create(out, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.6 })
				:Play()
		end
		frame.Interactable = false
		task.delay(0.14, function()
			frame:Destroy()
		end)
	end
	Ui.button("X", Ui.colors.bad, close, {
		Size = UDim2.fromOffset(48, 46),
		Position = UDim2.new(1, -60, 0, 7),
		ZIndex = 3,
		Parent = frame,
	})
	closeCurrent = close
	openScreen = screen

	local scale = Ui.make("UIScale", { Scale = 0.5, Parent = frame })
	TweenService:Create(scale, TweenInfo.new(0.32, Enum.EasingStyle.Back), { Scale = 1 }):Play()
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

function Ui.list(parent: Instance, padding: number?): ScrollingFrame
	return Ui.make("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		Parent = parent,
	}, {
		Ui.make("UIListLayout", { Padding = UDim.new(0, padding or 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
end

return Ui
