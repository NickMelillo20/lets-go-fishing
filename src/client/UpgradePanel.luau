--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyUpgrade") :: RemoteEvent

local U = Economy.upgrades
local function pct(x: number): string
	return tostring(math.round(x * 100))
end
-- per-level numbers come from Config/Economy, so a rebalance updates the text (reel.perLevel is the swim gap multiplier)
local function nowNext(id: string, level: number): string
	if id == "train" then
		local now, nxt = Economy.pond[level + 1], Economy.pond[level + 2]
		return if nxt
			then `Reach/s  {NumberFormat.short(now.reach)}  ->  {NumberFormat.short(nxt.reach)}`
			else `Reach/s  {NumberFormat.short(now.reach)} (best)`
	elseif id == "income" then
		local per = U.income.perLevel
		return if level < U.income.maxLevel
			then `Income  +{pct(level * per)}%  ->  +{pct((level + 1) * per)}%`
			else `Income  +{pct(level * per)}% (best)`
	end
	return `Level {level}`
end
local ROWS = {
	{
		id = "reel",
		name = "Fishing Hook",
		icon = "rods",
		color = Ui.colors.blue,
		desc = `New hook color, fish swim by {pct(1 - U.reel.perLevel)}% more often`,
	},
	{
		id = "train",
		name = "Pond Training",
		icon = "pond",
		color = Ui.colors.orange,
		desc = "Bigger pond, more Reach per second",
	},
	{
		id = "income",
		name = "Aquarium Ads",
		icon = "moneybag",
		color = Ui.colors.purple,
		desc = `+{pct(U.income.perLevel)}% income from every fish in your tank`,
	},
}

local screen = Ui.screen("UpgradePanel", 5)
local openContent: Frame? = nil

local lastSig = ""
local rodsButton: TextLabel? = nil

-- current reach (grows every second at the pond, so this updates in place); rods are sold at the Rod Shop stand
local function rodsText(data: any): string
	return `🎯 {NumberFormat.meters(AnimalStats.maxDepth(data))} reach  •  rods: see the 🎣 Rod Shop stand`
end

local function render(force: boolean?)
	local content = openContent
	local data = State.data
	if content == nil or data == nil then
		return
	end
	local parts = {}
	for _, row in ROWS do
		local cost = AnimalStats.upgradeCost(row.id, data.upgrades[row.id])
		table.insert(parts, `{data.upgrades[row.id]}{cost ~= nil and data.coins >= cost}`)
	end
	local sig = table.concat(parts, "|")
	if not force and sig == lastSig then
		return
	end
	lastSig = sig
	content:ClearAllChildren()
	local rowCards: { GuiObject } = {}
	local list = Ui.list(content, 8)
	local banner = Ui.make("Frame", {
		BackgroundColor3 = Ui.colors.panelLight,
		Size = UDim2.new(1, -10, 0, 56),
		LayoutOrder = 0,
		Parent = list,
	}, { Ui.corner(14), Ui.stroke(Ui.colors.ink, 3) })
	Ui.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)),
		Parent = banner,
	})
	local bannerIcon = Ui.icon("reach", 40)
	bannerIcon.Position = UDim2.fromOffset(32, 28)
	bannerIcon.Parent = banner
	rodsButton = Ui.label(rodsText(data), {
		Position = UDim2.fromOffset(60, 0),
		Size = UDim2.new(1, -70, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = banner,
	})
	for i, row in ROWS do
		local level = data.upgrades[row.id]
		local maxLevel = U[row.id].maxLevel
		local cost = AnimalStats.upgradeCost(row.id, level)
		local affordable = cost ~= nil and data.coins >= cost
		-- the whole card is a button: tap it anywhere to buy; unaffordable cards are dimmed
		local item = Ui.make("TextButton", {
			AutoButtonColor = false,
			Text = "",
			BackgroundColor3 = if affordable or cost == nil then row.color else row.color:Lerp(Ui.colors.panel, 0.6),
			Size = UDim2.new(1, -10, 0, 104),
			LayoutOrder = i,
			Parent = list,
		}, { Ui.corner(16), Ui.stroke(Ui.colors.ink, 3) })
		Ui.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)),
			Parent = item,
		})
		local function buy(target: GuiObject)
			if affordable then
				buyRemote:FireServer(row.id)
				Sfx.play("pop", 1.25)
			elseif cost then
				Ui.deny(target)
			end
		end
		Ui.pressable(item, function()
			buy(item)
		end)
		table.insert(rowCards, item)
		-- big icon on a dark disc
		local disc = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 10, 0.5, 0),
			Size = UDim2.fromOffset(76, 76),
			BackgroundColor3 = Ui.colors.ink,
			BackgroundTransparency = 0.45,
			Parent = item,
		}, { Ui.corner(999) })
		local icon = Ui.icon(row.icon, 56)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Parent = disc
		local title = Ui.label(`{row.name}  Lv {level}/{maxLevel}`, {
			Position = UDim2.fromOffset(96, 6),
			Size = UDim2.new(0.5, -96, 0, 28),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = item,
		});
		-- long names shrink, not cut, in a 640 px wide panel
		(title:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 12
		-- level bar
		local track = Ui.make("Frame", {
			Position = UDim2.fromOffset(96, 38),
			Size = UDim2.new(0.5, -96, 0, 12),
			BackgroundColor3 = Ui.colors.ink,
			Parent = item,
		}, { Ui.corner(6) })
		Ui.make("Frame", {
			Size = UDim2.fromScale(math.clamp(level / maxLevel, 0.04, 1), 1),
			BackgroundColor3 = Ui.colors.accent,
			Parent = track,
		}, { Ui.corner(6) })
		local effect = Ui.label(nowNext(row.id, level), {
			Position = UDim2.fromOffset(96, 54),
			Size = UDim2.new(0.5, -96, 0, 20),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromHex("#FFF6C8"),
			Parent = item,
		});
		(effect:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 12
		local desc = Ui.label(row.desc, {
			Position = UDim2.fromOffset(96, 76),
			Size = UDim2.new(0.5, -96, 0, 22),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.colors.muted,
			Parent = item,
		});
		(desc:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 12
		local buyButton = Ui.button(
			if cost then NumberFormat.short(cost) else "MAX",
			if affordable then Ui.colors.good else Ui.colors.panel,
			function()
				buy(item)
			end,
			{
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.new(0.34, 0, 0, 58),
				Parent = item,
			}
		)
		if cost then
			-- text starts right of the coin, so '500T' / '1Qa' scale down instead of sliding under it
			(buyButton:FindFirstChildOfClass("UIPadding") :: UIPadding).PaddingLeft = UDim.new(0, 46)
			local coin = Ui.icon("coin", 34)
			coin.AnchorPoint = Vector2.new(0, 0.5)
			coin.Position = UDim2.new(0, 8, 0.5, 0)
			coin.ZIndex = buyButton.ZIndex + 1
			coin.Parent = buyButton
		end
		if affordable then
			Ui.pulse(buyButton, "wiggle", i)
			Ui.shineSweep(item, 3, i * 0.6, 14)
		end
	end
	if force then
		Ui.stagger(rowCards)
	end
end

local UpgradePanel = {}

function UpgradePanel.open()
	local _, content = Ui.panel(screen, "Upgrades", function()
		openContent = nil
	end, Ui.colors.good)
	openContent = content
	render(true)
end

State.Changed:Connect(function(data)
	render(false)
	if openContent and rodsButton then
		rodsButton.Text = rodsText(data)
	end
end)

return UpgradePanel
