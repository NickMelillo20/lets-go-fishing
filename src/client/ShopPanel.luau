--!strict
-- Shop: permanent luck charms (game passes), Robux boost cards (2x Luck / 2x Coins / bundles) and
-- coin potions. Cards have a moving glint; prices pulse. Buying more of a boost adds time.
-- Rods have RodPanel; upgrades have their own stall (UpgradePanel).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyItem") :: RemoteEvent

local screen = Ui.screen("ShopPanel", 5)
local glints: { UIGradient } = {}
local pulses: { UIScale } = {}
local coinButtons: { [string]: TextButton } = {}
local loop: RBXScriptConnection? = nil

local function section(parent: Instance, text: string, order: number)
	Ui.label(text, {
		Size = UDim2.new(1, -10, 0, 34),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.colors.accent,
		LayoutOrder = order,
		Parent = parent,
	})
end

local function grid(parent: Instance, rows: number, order: number): Frame
	return Ui.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -10, 0, rows * 196 - 12),
		LayoutOrder = order,
		Parent = parent,
	}, {
		Ui.make("UIGridLayout", {
			CellSize = UDim2.new(1 / 3, -8, 0, 184),
			CellPadding = UDim2.fromOffset(10, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
end

local function card(parent: Instance, item: any, order: number, priceText: string, onBuy: () -> ()): TextButton
	local color = Color3.fromHex(item.color)
	local frame = Ui.make("Frame", { BackgroundColor3 = color, LayoutOrder = order, Parent = parent }, {
		Ui.corner(16),
		Ui.stroke(Ui.colors.ink, 3),
	})
	-- moving white glint across the card
	local glintFrame = Ui.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0,
		Size = UDim2.fromScale(1, 1),
		Parent = frame,
	}, { Ui.corner(16) })
	local glint = Ui.make("UIGradient", {
		Rotation = 25,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.42, 1),
			NumberSequenceKeypoint.new(0.5, 0.55),
			NumberSequenceKeypoint.new(0.58, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = glintFrame,
	})
	glint.Offset = Vector2.new(-1 + (order % 3) * 0.3, 0)
	table.insert(glints, glint)
	Ui.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)),
		Parent = frame,
	})
	Ui.label(item.icon, { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 56), Parent = frame })
	Ui.label(item.name, { Position = UDim2.new(0, 6, 0, 62), Size = UDim2.new(1, -12, 0, 28), Parent = frame })
	local desc = if item.luckMult
		then `x{item.luckMult} Luck`
		else item.desc or Progress.describeGrants(item.grants, "\n")
	Ui.label(desc, {
		Position = UDim2.new(0, 6, 0, 90),
		Size = UDim2.new(1, -12, 0, 36),
		TextColor3 = Color3.fromHex("#FFF6C8"),
		Parent = frame,
	})
	if item.tag then
		local ribbon = Ui.make("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 6),
			Size = UDim2.fromOffset(100, 24),
			Rotation = 6,
			BackgroundColor3 = Ui.colors.bad,
			ZIndex = 3,
			Parent = frame,
		}, { Ui.corner(8), Ui.stroke(Ui.colors.ink, 2) })
		Ui.label(item.tag, { Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = ribbon })
	end
	local button = Ui.button(priceText, Ui.colors.good, onBuy, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -20, 0, 44),
		Parent = frame,
	})
	table.insert(pulses, Ui.make("UIScale", { Parent = frame }))
	return button
end

local function refreshCoinPrices()
	local data = State.data
	if data == nil then
		return
	end
	for id, button in coinButtons do
		local price = Progress.shopPrice(data, Progress.shopItem[id])
		button.Text = `💰 {NumberFormat.short(price)}`
		button.BackgroundColor3 = if data.coins >= price then Ui.colors.good else Ui.colors.panelLight
	end
end

local ShopPanel = {}

function ShopPanel.open()
	table.clear(glints)
	table.clear(pulses)
	table.clear(coinButtons)
	local _, content = Ui.panel(screen, "🛒 SHOP", function()
		if loop then
			loop:Disconnect()
			loop = nil
		end
		table.clear(coinButtons)
	end, Ui.colors.orange)
	local list = Ui.list(content, 8)

	section(list, "♾️ FOREVER PASSES", 1)
	local passGrid = grid(list, math.ceil(#Shop.passes / 3), 2)
	for i, item in Shop.passes do
		local owned = Players.LocalPlayer:GetAttribute(`Pass_{item.id}`)
		local button = card(passGrid, item, i, if owned then "✅ OWNED" else `R$ {item.robux}`, function()
			if Players.LocalPlayer:GetAttribute(`Pass_{item.id}`) then
				return
			elseif item.gamePassId and item.gamePassId ~= 0 then
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, item.gamePassId)
			elseif RunService:IsStudio() then
				buyRemote:FireServer(item.id) -- Studio test grant (no pass created yet)
			end
		end)
		Players.LocalPlayer:GetAttributeChangedSignal(`Pass_{item.id}`):Once(function()
			button.Text = "✅ OWNED"
		end)
	end

	section(list, "⚡ BOOSTS", 3)
	local robuxGrid = grid(list, math.ceil(#Shop.robux / 3), 4)
	for i, item in Shop.robux do
		card(robuxGrid, item, i, `R$ {item.robux}`, function()
			if item.productId and item.productId ~= 0 then
				MarketplaceService:PromptProductPurchase(Players.LocalPlayer, item.productId)
			elseif RunService:IsStudio() then
				buyRemote:FireServer(item.id) -- Studio test grant (no product created yet)
			end
		end)
	end

	section(list, "🧪 COIN POTIONS", 5)
	local coinGrid = grid(list, math.ceil(#Shop.coin / 3), 6)
	for i, item in Shop.coin do
		coinButtons[item.id] = card(coinGrid, item, i, "", function()
			buyRemote:FireServer(item.id)
		end)
	end
	refreshCoinPrices()

	local start = os.clock()
	loop = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		for i, g in glints do
			g.Offset = Vector2.new(((t * 0.45 + i * 0.17) % 2) - 1, 0)
		end
		for i, s in pulses do
			s.Scale = 1 + 0.025 * math.sin(t * 4 + i)
		end
	end)
end

State.Changed:Connect(refreshCoinPrices)

return ShopPanel
