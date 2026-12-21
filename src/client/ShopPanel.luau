--!strict
-- Shop: permanent luck charms (game passes) and Robux boost cards (2x Luck / 2x Coins / bundles). Cards lift on hover, shine, and featured ones rock. Buying more of a boost adds time.
-- Rods have RodPanel; upgrades have their own stall (UpgradePanel).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyItem") :: RemoteEvent

local screen = Ui.screen("ShopPanel", 5)
local cards: { GuiObject } = {}

local NAVY = Color3.fromHex("#0F1736")
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHex("#FF4D4D")),
	ColorSequenceKeypoint.new(0.17, Color3.fromHex("#FFB02E")),
	ColorSequenceKeypoint.new(0.34, Color3.fromHex("#FFF04D")),
	ColorSequenceKeypoint.new(0.5, Color3.fromHex("#5CFF6A")),
	ColorSequenceKeypoint.new(0.67, Color3.fromHex("#44D8FF")),
	ColorSequenceKeypoint.new(0.84, Color3.fromHex("#B06CFF")),
	ColorSequenceKeypoint.new(1, Color3.fromHex("#FF4D4D")),
})

-- Orange-yellow heavy-outline title (section headers, banner title)
local function title(parent: Instance, text: string, props: { [string]: any }): TextLabel
	props.Parent = parent
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	local l = Ui.label(text, props)
	Ui.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromHex("#FFE45C"), Color3.fromHex("#FF8A1C")),
		Parent = l,
	});
	(l:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 3
	return l
end

local function section(parent: Instance, text: string, order: number)
	local row = Ui.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -10, 0, 34),
		LayoutOrder = order,
		Parent = parent,
	})
	title(row, text, { Size = UDim2.fromScale(1, 1) })
end

local function gridCols(): number
	return if Ui.portrait() then 2 else 3
end

local function grid(parent: Instance, rows: number, order: number): Frame
	local n = gridCols()
	return Ui.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -10, 0, rows * 226 - 12),
		LayoutOrder = order,
		Parent = parent,
	}, {
		Ui.make("UIGridLayout", {
			CellSize = UDim2.new(1 / n, -8, 0, 214),
			CellPadding = UDim2.fromOffset(10, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
end

-- Rainbow outline that turns once per 2 s (prismatic border)
local function prismEdge(edge: UIStroke)
	edge.Color = Color3.new(1, 1, 1)
	Ui.spin(Ui.make("UIGradient", { Color = RAINBOW, Parent = edge }), 2)
end

-- Pill on a tile's top edge: yellow GOOD VALUE style, or a turning rainbow for the best deals.
local function ribbon(parent: GuiObject, text: string, rainbow: boolean)
	local pill = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(math.clamp(#text * 10 + 26, 80, 140), 24),
		BackgroundColor3 = if rainbow then Color3.new(1, 1, 1) else Ui.colors.accent,
		ZIndex = 6,
		Parent = parent,
	}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 2) })
	if rainbow then
		Ui.spin(Ui.make("UIGradient", { Color = RAINBOW, Parent = pill }), 2)
	end
	Ui.label(text, { Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = pill })
end

-- Wide lime Buy button: Robux hexagon at the left, big price, optional caption. A `prism` button
-- (sale / best value) gets a turning rainbow border. Returns (button, price label, icon).
local function buyButton(
	price: string,
	caption: string?,
	prism: boolean,
	onClick: () -> (),
	props: { [string]: any }
): (TextButton, TextLabel, GuiObject)
	local b = Ui.make("TextButton", {
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = Color3.new(1, 1, 1),
	}, {
		Ui.corner(12),
		Ui.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.fromHex("#C8FF55"), Color3.fromHex("#25B52C")),
		}),
	})
	for k, v in props do
		(b :: any)[k] = v
	end
	local edge = Ui.stroke(Ui.colors.ink, 3)
	edge.Parent = b
	if prism then
		edge.Thickness = 4
		prismEdge(edge)
	end
	Ui.make("Frame", { -- glossy top highlight
		Position = UDim2.fromOffset(5, 3),
		Size = UDim2.new(1, -10, 0.3, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.7,
		Parent = b,
	}, { Ui.corner(8) })
	local icon = Ui.icon("robux", 26)
	icon.Position = UDim2.new(0, 22, if caption then 0.4 else 0.5, 0)
	icon.Parent = b
	local priceLabel = Ui.label(price, {
		Position = UDim2.fromOffset(40, 2),
		Size = UDim2.new(1, -46, if caption then 0.62 else 1, -4),
		Parent = b,
	});
	-- long prices (5+ digits) shrink instead of being cut
	(priceLabel:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 10
	if caption then
		local c = Ui.label(caption, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 4, 1, -1),
			Size = UDim2.new(1, -8, 0.36, 0),
			Parent = b,
		});
		(c:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 12
	end
	Ui.pressable(b, onClick)
	return b, priceLabel, icon
end

local function card(
	parent: Instance,
	item: any,
	order: number,
	price: string,
	onBuy: () -> ()
): (TextButton, TextLabel, GuiObject)
	local color = Color3.fromHex(item.color):Lerp(NAVY, 0.3)
	local frame = Ui.make("Frame", { BackgroundColor3 = color, LayoutOrder = order, Parent = parent }, {
		Ui.corner(16),
		Ui.stroke(Ui.colors.ink, 3),
	})
	Ui.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 160)),
		Parent = frame,
	})
	if item.image then
		local disc = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 10),
			Size = UDim2.fromOffset(80, 80),
			BackgroundColor3 = Ui.colors.ink,
			BackgroundTransparency = 0.45,
			ZIndex = 2,
			Parent = frame,
		}, { Ui.corner(999) })
		Ui.make("ImageLabel", {
			BackgroundTransparency = 1,
			Image = item.image,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 3,
			Parent = disc,
		})
	else
		Ui.label(item.icon, { Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 56), Parent = frame })
	end
	local top = if item.image then 92 else 68
	-- phones upright: 2 columns, so the name may take two lines (min 12 px) and the description sits lower
	local nameH = if Ui.portrait() then 34 else 24
	local nameLabel = Ui.label(
		item.name,
		{ Position = UDim2.new(0, 6, 0, top), Size = UDim2.new(1, -12, 0, nameH), TextWrapped = true, Parent = frame }
	);
	(nameLabel:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 12
	top += nameH - 24
	local desc = if item.luckMult
		then `x{item.luckMult} Luck`
		else item.desc or Progress.describeGrants(item.grants, "\n")
	local descLabel = Ui.label(desc, {
		Position = UDim2.new(0, 6, 0, top + 24),
		Size = UDim2.new(1, -12, 0, 30),
		TextColor3 = Color3.fromHex("#FFF6C8"),
		Parent = frame,
	});
	(descLabel:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 11
	local featured = item.tag ~= nil
	if featured then
		local t = tostring(item.tag):upper()
		ribbon(frame, t, t:find("BEST") ~= nil or t:find("GREAT") ~= nil)
		prismEdge(frame:FindFirstChildOfClass("UIStroke") :: UIStroke)
	end
	local button, priceLabel, icon = buyButton(price, nil, featured, onBuy, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -20, 0, 46),
		Parent = frame,
	})
	Ui.hoverLift(frame)
	Ui.shineSweep(frame, 3, order * 0.7, 16)
	table.insert(cards, frame)
	return button, priceLabel, icon
end

local HERO = "prismaticEggs10"

-- Wide hero tile: magenta scene, prismatic turning border, big art left, price button right.
local function heroTile(parent: Instance, item: any, order: number)
	local frame = Ui.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.new(1, -10, 0, 150),
		LayoutOrder = order,
		Parent = parent,
	}, { Ui.corner(18), Ui.stroke(Ui.colors.ink, 4) })
	Ui.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromHex("#FF6AF0"), Color3.fromHex("#4A1580")),
		Parent = frame,
	})
	prismEdge(frame:FindFirstChildOfClass("UIStroke") :: UIStroke)
	ribbon(frame, tostring(item.tag or "BEST DEAL"):upper(), true)
	Ui.label(item.icon, { Position = UDim2.fromOffset(8, 24), Size = UDim2.fromOffset(100, 90), Parent = frame })
	title(frame, item.name, {
		Position = UDim2.fromOffset(114, 22),
		Size = UDim2.new(1, -274, 0, 34),
		ZIndex = 3,
	})
	local d = Ui.label(item.desc or "", {
		Position = UDim2.fromOffset(114, 58),
		Size = UDim2.new(1, -274, 0, 70),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromHex("#FFF6C8"),
		Parent = frame,
	});
	(d:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 12
	buyButton(tostring(item.robux), "10 Prismatic Eggs", true, function()
		if item.productId and item.productId ~= 0 then
			MarketplaceService:PromptProductPurchase(Players.LocalPlayer, item.productId)
		elseif RunService:IsStudio() then
			buyRemote:FireServer(item.id) -- Studio test grant (no product created yet)
		end
	end, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 4),
		Size = UDim2.fromOffset(142, 64),
		Parent = frame,
	})
	Ui.shineSweep(frame, 3, 0, 18)
	table.insert(cards, frame)
end

local ShopPanel = {}

-- Limited offer clocks: the server sends offers = { [itemId] = secondsLeft } with a sync (key absent = hidden),
-- so count down locally from it. A product id of 0 is the placeholder: never prompt a purchase then.
local offerBase: { [string]: number } = {}
local offerAt = os.clock()
local function syncOffer(d: any)
	offerBase, offerAt = d.offers or {}, os.clock()
end
State.Changed:Connect(syncOffer)
if State.data then
	syncOffer(State.data)
end

local function itemLeft(itemId: string): number
	local item = Progress.shopItem[itemId]
	local base = offerBase[itemId]
	if not item or not base or not item.productId or item.productId == 0 then
		return 0
	end
	return math.max(0, math.ceil(base - (os.clock() - offerAt)))
end

-- longest clock over the live offers (0 = none), used by the Hud chip
function ShopPanel.offerLeft(): number
	local best = 0
	for _, o in Shop.offers do
		best = math.max(best, itemLeft(o.itemId))
	end
	return best
end

local function clock(s: number): string
	return string.format("%d:%02d", s // 60, s % 60)
end

-- One compact limited-offer tile (inside the banner); hides itself when its clock hits 0.
local function offerTile(parent: Instance, item: any, order: number)
	local frame = Ui.make("Frame", {
		BackgroundColor3 = Color3.fromHex(item.color):Lerp(NAVY, 0.45),
		LayoutOrder = order,
		Parent = parent,
	}, { Ui.corner(14), Ui.stroke(Ui.colors.ink, 3) })
	Ui.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(140, 140, 150)),
		Parent = frame,
	})
	-- upright phone: half-width tiles, so a smaller picture and a two-line name (min 12 px)
	local tall = Ui.portrait()
	if item.image then
		Ui.make("ImageLabel", {
			BackgroundTransparency = 1,
			Image = item.image,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, if tall then 8 else 10),
			Size = if tall then UDim2.fromOffset(44, 44) else UDim2.fromOffset(56, 56),
			Parent = frame,
		})
	else
		Ui.label(
			if type(item.icon) == "string" then item.icon else "🍀",
			{ Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, if tall then 44 else 52), Parent = frame }
		)
	end
	local offerName = Ui.label(item.name, {
		Position = UDim2.fromOffset(6, if tall then 54 else 66),
		Size = UDim2.new(1, -12, 0, if tall then 34 else 24),
		TextWrapped = true,
		Parent = frame,
	});
	(offerName:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 12
	if item.was then -- normal price crossed out in red, small Robux mark beside it
		local old = Ui.make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 90),
			Size = UDim2.new(1, 0, 0, 18),
			Parent = frame,
		})
		local mark = Ui.icon("robux", 14)
		mark.Position = UDim2.new(0.5, -28, 0.5, 0)
		mark.Parent = old
		local num = Ui.label(`<s>{item.was}</s>`, {
			Position = UDim2.new(0.5, -18, 0, 0),
			Size = UDim2.new(0, 56, 1, 0),
			RichText = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromHex("#FF5A5A"),
			Parent = old,
		});
		(num:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 12
	end
	ribbon(frame, if item.tag then tostring(item.tag):upper() else "LIMITED", item.was ~= nil)
	buyButton(tostring(item.robux), if item.perk then "FOREVER" else nil, item.was ~= nil, function()
		if itemLeft(item.id) > 0 and item.productId and item.productId ~= 0 then
			MarketplaceService:PromptProductPurchase(Players.LocalPlayer, item.productId)
		end
	end, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -14, 0, 52),
		Parent = frame,
	})
	table.insert(cards, frame)
	task.spawn(function()
		while frame.Parent do
			if itemLeft(item.id) <= 0 then
				frame.Visible = false
				return
			end
			task.wait(1)
		end
	end)
end

local TILE_H = 178
local TILES_Y = 92 -- tile tags (24 px pills) straddle the tile top, so keep them clear of the title (ends at 68)

-- Big night-sea banner: foam strip, string lights, orange title, clock, then the offer tiles.
local function offerBanner(parent: Instance, live: { any }, order: number, avail: number)
	local cols = math.clamp(if Ui.portrait() then 2 else avail // 180, 1, #live)
	local rows = math.ceil(#live / cols)
	local frame = Ui.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.new(1, -10, 0, TILES_Y + rows * (TILE_H + 8) + 2),
		LayoutOrder = order,
		Parent = parent,
	}, { Ui.corner(18), Ui.stroke(Ui.colors.ink, 4) })
	Ui.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromHex("#2F7BF0"), Color3.fromHex("#0B1B5C")),
		Parent = frame,
	})
	Ui.make("Frame", { -- snowy foam strip along the top border
		Position = UDim2.fromOffset(8, 4),
		Size = UDim2.new(1, -16, 0, 12),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 2,
		Parent = frame,
	}, { Ui.corner(6) })
	local lights = { "#FF4D4D", "#FFE45C", "#5CFF6A", "#44D8FF" }
	for i = 1, 12 do
		Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(i / 13, 0, 0, 20),
			Size = UDim2.fromOffset(9, 9),
			BackgroundColor3 = Color3.fromHex(lights[(i - 1) % 4 + 1]),
			ZIndex = 2,
			Parent = frame,
		}, { Ui.corner(999), Ui.stroke(Ui.colors.ink, 1) })
	end
	title(frame, "LIMITED TIME OFFERS", {
		Position = UDim2.fromOffset(14, 34),
		Size = UDim2.new(0.62, -14, 0, 34),
		ZIndex = 3,
	})
	local clockLabel = Ui.label("", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 38),
		Size = UDim2.new(0.38, -12, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
		Parent = frame,
	})
	local tiles = Ui.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(10, TILES_Y),
		Size = UDim2.new(1, -20, 1, -(TILES_Y + 8)),
		Parent = frame,
	}, {
		Ui.make("UIGridLayout", {
			CellSize = UDim2.new(1 / cols, -(8 * (cols - 1) + 2) / cols, 0, TILE_H), -- 2 px spare: exact fit wraps the last tile
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for i, item in live do
		offerTile(tiles, item, i)
	end
	Ui.shineSweep(frame, 4, 0, 18)
	table.insert(cards, frame)
	task.spawn(function()
		while frame.Parent do
			local left = ShopPanel.offerLeft()
			if left <= 0 then
				frame.Visible = false
				return
			end
			clockLabel.Text = `⏰ Ends in {clock(left)}`
			task.wait(1)
		end
	end)
end

function ShopPanel.open()
	table.clear(cards)
	local _, content = Ui.panel(screen, "🛒 SHOP", nil, Ui.colors.orange)
	local list = Ui.list(content, 8)

	local live = {}
	for i, o in Shop.offers do
		local offer = Progress.shopItem[o.itemId]
		if offer and itemLeft(o.itemId) > 0 then
			live[i] = offer
		end
	end
	local liveList = {}
	for i = 1, #Shop.offers do
		if live[i] then
			table.insert(liveList, live[i])
		end
	end
	if #liveList > 0 then
		local small = Ui.small()
		local panelW = math.clamp(
			workspace.CurrentCamera.ViewportSize.X * (if small then 0.78 elseif Ui.portrait() then 0.96 else 0.55),
			300,
			720
		)
		offerBanner(list, liveList, 0, panelW - 28 - 10 - 20)
	end

	local passes = {}
	for _, item in Shop.passes do
		-- id 0 = not created yet: hidden on a live server
		if not item.limited and (RunService:IsStudio() or (item.gamePassId and item.gamePassId ~= 0)) then
			table.insert(passes, item)
		end
	end
	section(list, "♾️ FOREVER PASSES", 10)
	local passGrid = grid(list, math.ceil(#passes / gridCols()), 11)
	for i, item in passes do
		local owned = Players.LocalPlayer:GetAttribute(`Pass_{item.id}`)
		local _, priceLabel, icon = card(passGrid, item, i, if owned then "OWNED" else tostring(item.robux), function()
			if Players.LocalPlayer:GetAttribute(`Pass_{item.id}`) then
				return
			elseif item.gamePassId and item.gamePassId ~= 0 then
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, item.gamePassId)
			elseif RunService:IsStudio() then
				buyRemote:FireServer(item.id) -- Studio test grant (no pass created yet)
			end
		end)
		Players.LocalPlayer:GetAttributeChangedSignal(`Pass_{item.id}`):Once(function()
			priceLabel.Text = "OWNED"
			icon.Visible = false
		end)
	end

	local hero = Progress.shopItem[HERO]
	if hero and (RunService:IsStudio() or (hero.productId and hero.productId ~= 0)) then
		section(list, "💎 BEST DEAL", 11.5)
		heroTile(list, hero, 11.6)
	end

	section(list, "⚡ BOOSTS", 12)
	local regular = {}
	for _, item in Shop.robux do
		-- limited offers have the banner; the hero deal has its own tile; id 0 = not created yet
		if
			not item.limited
			and item.id ~= HERO
			and (RunService:IsStudio() or (item.productId and item.productId ~= 0))
		then
			table.insert(regular, item)
		end
	end
	local robuxGrid = grid(list, math.ceil(#regular / gridCols()), 13)
	for i, item in regular do
		card(robuxGrid, item, i, tostring(item.robux), function()
			if item.productId and item.productId ~= 0 then
				MarketplaceService:PromptProductPurchase(Players.LocalPlayer, item.productId)
			elseif RunService:IsStudio() then
				buyRemote:FireServer(item.id) -- Studio test grant (no product created yet)
			end
		end)
	end

	Ui.stagger(cards)
end

return ShopPanel
