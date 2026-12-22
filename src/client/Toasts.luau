--!strict
-- Stacked messages at the top of the screen (server Notify + local feedback).

local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)

local KIND_COLORS = {
	info = Color3.new(1, 1, 1),
	good = Color3.fromHex("#7CFF8A"),
	bad = Color3.fromHex("#FF7A7A"),
	announce = Color3.fromHex("#FFC83D"),
	milestone = Color3.fromHex("#FFD23D"),
	event = Color3.fromHex("#5CFF7A"), -- Lucky Waters start
}

local screen = Ui.screen("Toasts", 20)
local holder = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 70),
	Size = UDim2.new(0.6, 0, 0, 200),
	BackgroundTransparency = 1,
	Parent = screen,
}, {
	Ui.make("UIListLayout", {
		Padding = UDim.new(0, 4),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local order = 0
local Toasts = {}

-- AffordPopup's rod banner holds the top center for 10 s: toasts start under it (y = its bottom edge; nil = gone).
local floor = 0
local function place()
	-- under water the depth and zone name are at the top: go below them
	local top = if (screen.Parent :: Instance):FindFirstChild("Dive") then 112 else 70
	holder.Position = UDim2.new(0.5, 0, 0, math.max(top, floor))
end
function Toasts.below(y: number?)
	floor = y or 0
	place()
end

-- Banners only for what matters: rare catches, milestones, region unlocks and warnings. Routine
-- success ("good") is juice instead (button pop, coin flight); a failed buy shakes the pressed button.
local function routine(kind: string, text: string): boolean
	if kind == "good" then
		return not (string.find(text, "unlocked") or string.find(text, "forever"))
	end
	if kind == "bad" and string.find(text, "^Need ") then
		local button = Ui.pressed()
		if button then
			Ui.deny(button)
			return true
		end
	end
	return false
end

function Toasts.show(kind: string, text: string, color: string?)
	if routine(kind, text) then
		return
	end
	-- the 44 px banners would cover an open panel's header on a phone: hold them until it closes
	if (kind == "milestone" or kind == "event") and Ui.openScreen() then
		task.spawn(function()
			repeat
				task.wait(0.5)
			until Ui.openScreen() == nil
			Toasts.show(kind, text, color)
		end)
		return
	end
	place()
	-- at most 3 on screen: the oldest goes first
	local shown = {}
	for _, child in holder:GetChildren() do
		if child:IsA("TextLabel") then
			table.insert(shown, child)
		end
	end
	table.sort(shown, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i = 1, #shown - 2 do
		shown[i]:Destroy()
	end
	order += 1
	local huge = kind == "milestone" or kind == "event"
	local big = huge or kind == "announce"
	local l = Ui.label(text, {
		Size = UDim2.new(1, 0, 0, if huge then 44 elseif big then 34 else 26),
		TextColor3 = if color then Color3.fromHex(color) else (KIND_COLORS[kind] or KIND_COLORS.info),
		LayoutOrder = order,
		Parent = holder,
	})
	-- pop in
	local scale = Ui.make("UIScale", { Scale = 0.3, Parent = l })
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	if kind == "milestone" then
		Sfx.play("boom", 1.4)
	elseif kind == "event" then
		Sfx.play("tick", 1.6)
	end
	task.delay(if huge then 6 elseif big then 5 else 3, function()
		if l.Parent == nil then
			return
		end
		local t = TweenService:Create(l, TweenInfo.new(0.3), { TextTransparency = 1 })
		t:Play()
		t.Completed:Wait()
		l:Destroy()
	end)
end

return Toasts
