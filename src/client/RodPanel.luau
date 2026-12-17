--!strict
-- Rod shop: a horizontal, swipeable row of every rod card (EQUIPPED / OWNED / NEXT / LOCKED).
-- Rods are bought in order (BuyUpgrade "rod"); the server equips the newest one, so there is no equip button.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local State = require(script.Parent.State)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyUpgrade") :: RemoteEvent

local CARD_W, GAP = 150, 10
local screen = Ui.screen("RodPanel", 5)
local openContent: Frame? = nil
local lastSig = ""
local lastLevel: number? = nil

-- Rod tier color walks the rarity ladder (grey -> green -> ... -> pink) so better rods read warmer.
local function rodColor(i: number): Color3
	local r = Rarities[math.clamp(math.ceil(i * (#Rarities - 1) / #Economy.rods), 1, #Rarities - 1)]
	return Color3.fromHex(r.color)
end

local function calm(): boolean
	return State.data ~= nil and State.data.settings.reducedMotion == true
end

-- Centers the equipped/next pair in the row.
local function scrollTo(row: ScrollingFrame, index: number, animate: boolean)
	task.defer(function()
		if row.Parent == nil then
			return
		end
		local center = (index - 1) * (CARD_W + GAP) + CARD_W + GAP / 2 + 6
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
	Sfx.play("pop", 1.1 + math.random() * 0.1)
	if calm() then
		return
	end
	local s = Ui.make("UIScale", { Scale = 0.85, Parent = card })
	TweenService:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	for k = 1, 8 do
		local a = k / 8 * math.pi * 2
		local star = Ui.label("✨", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.3),
			Size = UDim2.fromOffset(28, 28),
			ZIndex = 5,
			Parent = card,
		})
		TweenService:Create(star, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, math.cos(a) * 70, 0.3, math.sin(a) * 70),
			TextTransparency = 1,
		}):Play()
		task.delay(0.4, star.Destroy, star)
	end
end

local function card(row: ScrollingFrame, i: number, data: any): (Frame, GuiObject?)
	local rod = Economy.rods[i]
	local owned = data.upgrades.rod + 1 -- index of the equipped rod
	local state = if i == owned
		then "EQUIPPED"
		elseif i < owned then "OWNED"
		elseif i == owned + 1 then "NEXT"
		else "LOCKED"
	local color = rodColor(i)
	local c = Ui.make("Frame", {
		BackgroundColor3 = if state == "EQUIPPED" then Ui.colors.panelLight else Ui.colors.panel,
		Size = UDim2.new(0, CARD_W, 1, -14),
		LayoutOrder = i,
		Parent = row,
	}, {
		Ui.corner(14),
		-- thickness + color + label carry the state, not color alone
		Ui.stroke(
			if state == "EQUIPPED" then Ui.colors.accent else Ui.colors.ink,
			if state == "EQUIPPED" then 5 else 3
		),
	})
	local dim = if state == "LOCKED" then 0.45 else 0
	-- icon: rod-colored disc with the rod emoji
	Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromScale(0.42, 0.24),
		BackgroundColor3 = color,
		BackgroundTransparency = dim,
		Parent = c,
	}, {
		Ui.make("UIAspectRatioConstraint", {}),
		Ui.corner(999),
		Ui.stroke(Ui.colors.ink, 3),
		Ui.label("🎣", { Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.1, 0.1) }),
	})
	local function line(text: string, y: number, h: number, tint: Color3?)
		Ui.label(text, {
			Position = UDim2.new(0, 6, y, 0),
			Size = UDim2.new(1, -12, h, 0),
			TextColor3 = tint or Ui.colors.text,
			TextTransparency = dim,
			Parent = c,
		})
	end
	line(rod.name, 0.32, 0.13, color)
	line(`🍀 Luck x{rod.luck}`, 0.46, 0.09)
	line(`🎣 +{rod.train * Economy.training.perSecond} m/s`, 0.56, 0.09, Ui.colors.muted)

	local action: GuiObject? = nil
	local bottom =
		{ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -16, 0, 48) }
	if state == "NEXT" then
		local affordable = data.coins >= rod.price
		local b = Ui.button(
			`💰 {NumberFormat.short(rod.price)}`,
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
		b.Parent = c
		action = b
		line(if affordable then "NEXT ROD" else "Need more coins", 0.66, 0.08, Ui.colors.accent)
	else
		local tag = Ui.label(if state == "LOCKED" then `🔒 {NumberFormat.short(rod.price)}` else state, bottom)
		tag.TextColor3 = if state == "EQUIPPED"
			then Ui.colors.accent
			elseif state == "OWNED" then Ui.colors.good
			else Ui.colors.muted
		tag.TextTransparency = dim
		tag.Parent = c
		if state == "LOCKED" then
			line("Buy previous first", 0.66, 0.08, Ui.colors.muted)
		elseif state == "EQUIPPED" then
			line("✔ In use", 0.66, 0.08, Ui.colors.good)
		end
	end
	return c, action
end

local function render(force: boolean?)
	local content = openContent
	local data = State.data
	if content == nil or data == nil then
		return
	end
	local level = data.upgrades.rod
	local cost = AnimalStats.upgradeCost("rod", level)
	local sig = `{level}|{cost ~= nil and data.coins >= cost}`
	if not force and sig == lastSig then
		return
	end
	lastSig = sig
	local old = content:FindFirstChild("Row") :: ScrollingFrame?
	local keepX = if old then old.CanvasPosition.X else 0
	content:ClearAllChildren()
	local row = Ui.make("ScrollingFrame", {
		Name = "Row",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		HorizontalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		ScrollBarThickness = 8,
		CanvasPosition = Vector2.new(keepX, 0),
		Parent = content,
	}, {
		Ui.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Ui.make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
	})
	local equippedCard: Frame? = nil
	local buy: GuiObject? = nil
	for i = 1, #Economy.rods do
		local c, action = card(row, i, data)
		if i == level + 1 then
			equippedCard = c
		end
		buy = buy or action
	end
	local bought = lastLevel ~= nil and level > lastLevel
	if force or bought then
		scrollTo(row, level + 1, bought)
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
	local _, content = Ui.panel(screen, "🎣 Rods", function()
		openContent = nil
	end, Ui.colors.orange)
	openContent = content
	lastLevel = State.data and State.data.upgrades.rod
	render(true)
end

State.Changed:Connect(function()
	render(false)
end)

return RodPanel
