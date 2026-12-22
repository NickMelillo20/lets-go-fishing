--!strict
-- Tall upgrade cards in one sideways row, the Rod Shop layout (RodPanel): name and level on top, big icon,
-- a dark strip with the effect, the price button at the bottom. Used by UpgradePanel and AquariumPanel.
-- Scale-sized inside an aspect-ratio card, so one layout fits desktop and phone.

local Ui = require(script.Parent.Ui)

local CARD_ASPECT = 0.62 -- width / height, as the rod cards
local GAP = 12

export type Spec = {
	order: number,
	color: Color3, -- card color; dimmed here when the player can't pay
	icon: string, -- Icons name
	title: string,
	level: string, -- "Lv 3/20"
	progress: number?, -- 0..1 level bar under the level line
	lines: { { text: string, color: Color3? } }, -- at most 2: effect now, then what comes next
	price: string?, -- nil = MAX
	priceIcon: string,
	affordable: boolean,
	onBuy: () -> (), -- runs only when affordable; a poor press shakes the button
}

local UpgradeCard = {}

local function text(parent: Instance, s: string, pos: UDim2, size: UDim2, color: Color3?): TextLabel
	local l =
		Ui.label(s, { Position = pos, Size = size, ZIndex = 4, TextColor3 = color or Ui.colors.text, Parent = parent });
	-- phone cards are ~240 px tall: the 14 px floor would cut the small lines
	(l:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 10
	return l
end

-- Icons draw in scale units, so the offset box can be swapped for a scale one.
local function icon(parent: Instance, name: string, pos: UDim2, height: number, z: number): GuiObject
	local ic = Ui.icon(name, 32)
	ic.Size = UDim2.fromScale(height, height)
	ic.Position = pos
	ic.ZIndex = z
	for _, d in ic:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = z
		end
	end
	Ui.make("UIAspectRatioConstraint", { DominantAxis = Enum.DominantAxis.Height, Parent = ic })
	ic.Parent = parent
	return ic
end

-- Panel as wide as the Rod Shop, so three cards show without scrolling on desktop.
function UpgradeCard.widen(frame: Frame)
	if not Ui.small() then
		frame.Size = UDim2.fromScale(0.72, 0.8)
	end
	(frame:FindFirstChildOfClass("UISizeConstraint") :: UISizeConstraint).MaxSize = Vector2.new(1000, 600)
end

-- Clears `content` and returns the sideways row for the cards. The scroll survives the rebuild, and a moving row
-- stamps `ListScrolledAt` so Ui.scrolling(content, ...) holds a refresh while the player drags.
function UpgradeCard.row(content: Frame): ScrollingFrame
	local old = content:FindFirstChild("Row") :: ScrollingFrame?
	local keepX = if old then old.CanvasPosition.X else 0
	content:ClearAllChildren()
	local row = Ui.make("ScrollingFrame", {
		Name = "Row",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.None, -- sized below from the real card widths, as RodPanel
		ScrollingDirection = Enum.ScrollingDirection.X,
		HorizontalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Ui.colors.muted,
		Parent = content,
	}, {
		Ui.make("UIListLayout", {
			Name = "List",
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}) :: ScrollingFrame
	local list = row:FindFirstChild("List") :: UIListLayout
	local restoring = true -- our own move back is not the player scrolling
	list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		local width = list.AbsoluteContentSize.X
		-- cards that fit sit centered; a wider row starts at the left edge and scrolls
		local fits = width <= row.AbsoluteSize.X
		list.HorizontalAlignment = if fits then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left
		row.CanvasSize = UDim2.fromOffset(if fits then 0 else width, 0)
		if restoring then
			row.CanvasPosition = Vector2.new(keepX, 0)
		end
	end)
	row:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if not restoring then
			content:SetAttribute("ListScrolledAt", os.clock())
		end
	end)
	task.delay(0.2, function()
		restoring = false
	end)
	return row
end

-- One card. Returns it and its price button (for a purchase effect or gamepad focus).
function UpgradeCard.make(row: ScrollingFrame, spec: Spec): (Frame, TextButton)
	local dim = spec.price ~= nil and not spec.affordable
	local card = Ui.make("Frame", {
		Name = `Card{spec.order}`,
		BackgroundColor3 = if dim then spec.color:Lerp(Ui.colors.panel, 0.55) else spec.color,
		Size = UDim2.new(1, 0, 1, -18),
		LayoutOrder = spec.order,
		Parent = row,
	}, {
		Ui.make("UIAspectRatioConstraint", { AspectRatio = CARD_ASPECT, DominantAxis = Enum.DominantAxis.Height }),
		Ui.corner(16),
		Ui.stroke(Ui.colors.ink, 3),
		-- lighter top, a little deeper at the bottom
		Ui.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175)),
		}),
	}) :: Frame

	text(card, spec.title, UDim2.fromScale(0.05, 0.025), UDim2.fromScale(0.9, 0.1))
	text(card, spec.level, UDim2.fromScale(0.1, 0.125), UDim2.fromScale(0.8, 0.06), Ui.colors.accent)
	if spec.progress then
		local track = Ui.make("Frame", {
			Position = UDim2.fromScale(0.12, 0.2),
			Size = UDim2.fromScale(0.76, 0.025),
			BackgroundColor3 = Ui.colors.ink,
			ZIndex = 3,
			Parent = card,
		}, { Ui.corner(6) })
		Ui.make("Frame", {
			Size = UDim2.fromScale(math.clamp(spec.progress, 0.04, 1), 1),
			BackgroundColor3 = Ui.colors.accent,
			ZIndex = 3,
			Parent = track,
		}, { Ui.corner(6) })
	end

	-- landscape phones (card ~160-200 px tall, ~120 px wide): a smaller disc gives the price button a ~44 px touch
	-- target and the second text line room to wrap to two lines instead of being cut
	local small = Ui.small()
	-- big icon on a dark disc
	local disc = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, if small then 0.35 else 0.41),
		Size = if small then UDim2.fromScale(0.35, 0.35) else UDim2.fromScale(0.58, 0.58),
		BackgroundColor3 = Ui.colors.ink,
		BackgroundTransparency = 0.55,
		ZIndex = 2,
		Parent = card,
	}, { Ui.corner(999), Ui.make("UIAspectRatioConstraint", { DominantAxis = Enum.DominantAxis.Width }) })
	icon(disc, spec.icon, UDim2.fromScale(0.5, 0.5), 0.78, 3)

	local strip = Ui.make("Frame", {
		BackgroundColor3 = Ui.colors.ink,
		BackgroundTransparency = 0.35,
		Position = UDim2.fromScale(0.06, if small then 0.475 else 0.6),
		Size = UDim2.fromScale(0.88, if small then 0.25 else 0.19),
		ZIndex = 3,
		Parent = card,
	}, { Ui.corner(10) })
	for k, line in spec.lines do
		text(
			strip,
			line.text,
			UDim2.fromScale(0.04, if small then 0.04 + (k - 1) * 0.32 else 0.06 + (k - 1) * 0.47),
			UDim2.fromScale(0.92, if not small then 0.41 elseif k == 1 then 0.3 else 0.6),
			line.color or Ui.colors.money
		)
	end

	local button = Ui.button(
		spec.price or "MAX",
		if spec.price == nil then Ui.colors.panelLight elseif spec.affordable then Ui.colors.good else Ui.colors.panel,
		function()
			if spec.price == nil then
				return
			elseif spec.affordable then
				spec.onBuy()
			elseif Ui.pressed() then
				Ui.deny(Ui.pressed() :: GuiObject) -- too poor: red shake, low thud
			end
		end,
		{
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.975),
			Size = UDim2.fromScale(0.88, if small then 0.24 else 0.17),
			ZIndex = 4,
			Parent = card,
		}
	)
	if spec.price then
		-- icon on the left at full inner height, the price in a label to its right ('500T' scales down, never under it)
		button.Text = ""
		icon(button, spec.priceIcon, UDim2.fromScale(0.14, 0.5), if small then 0.7 else 1, 5)
		local tint = if spec.affordable then Ui.colors.text else Ui.colors.bad
		text(button, spec.price, UDim2.fromScale(0.28, 0), UDim2.fromScale(0.72, 1), tint).ZIndex = 5
	else
		button.AutoButtonColor = false
		button.TextColor3 = Ui.colors.accent
	end
	if spec.price and spec.affordable then
		Ui.shineSweep(card, 3, spec.order * 0.6, 16)
	end
	return card, button
end

return UpgradeCard
