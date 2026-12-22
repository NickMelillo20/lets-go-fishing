--!strict
-- Always-on HUD. Top bar, right after Roblox's own buttons: Inventory, Settings, Profile, Playtime gift. Left: Shop,
-- Quests, Index, Rewards. Right: the fish in your aquarium (FishPanel). Bottom left: luck, Reach and coins as big
-- outlined numbers (coins interpolated between syncs, "+" opens the Shop). Top: the goal text, the Lucky Waters chip,
-- the Super Lucky Cast card and boost timers. Coins fly to the counter on every gain and from it on every spend.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local InventoryPanel = require(script.Parent.InventoryPanel)
local IndexPanel = require(script.Parent.IndexPanel)
local ShopPanel = require(script.Parent.ShopPanel)
local ChristmasPanel = require(script.Parent.ChristmasPanel)
local RewardsPanel = require(script.Parent.RewardsPanel)
local QuestPanel = require(script.Parent.QuestPanel)
local SettingsPanel = require(script.Parent.SettingsPanel)
local GiftCard = require(script.Parent.GiftCard)
local PlaytimePanel = require(script.Parent.PlaytimePanel)
local ProfilePanel = require(script.Parent.ProfilePanel)
local FishPanel = require(script.Parent.FishPanel)
-- Upgrades, Rods and Aquarium open from their world stalls; odds from the Index.

local screen = Ui.screen("Hud", 1)

-- top bar: round dark buttons like Roblox's own, starting where those end (TopbarSafeInsets)
local topScreen = Ui.screen("TopBar", 1)
topScreen.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
local topBar = Ui.make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Parent = topScreen,
}, {
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}),
	Ui.make("UIPadding", { PaddingLeft = UDim.new(0, 8) }),
})
local TOP = 44 -- px, the size of Roblox's buttons, so not scaled
local TOP_COLOR = Color3.fromRGB(18, 18, 21)
local function topButton(name: string, order: number, onClick: () -> ()): TextButton
	local b = Ui.make("TextButton", {
		Name = name,
		Text = "",
		BackgroundColor3 = TOP_COLOR,
		BackgroundTransparency = 0.08,
		Size = UDim2.fromOffset(TOP, TOP),
		LayoutOrder = order,
		Parent = topBar,
	}, { Ui.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	Ui.pressable(b, onClick)
	return b
end
local function topIcon(b: TextButton, icon: string)
	local art = Ui.icon(icon, 30)
	art.Position = UDim2.fromOffset(TOP / 2, TOP / 2)
	art.Parent = b
end
topIcon(topButton("Inventory", 1, Ui.toggle("InventoryPanel", InventoryPanel.open)), "inventory")
topIcon(topButton("Settings", 2, Ui.toggle("SettingsPanel", SettingsPanel.open)), "settings")
Ui.make("ImageLabel", { -- your own face
	Image = `rbxthumb://type=AvatarHeadShot&id={Players.LocalPlayer.UserId}&w=150&h=150`,
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(4, 4),
	Size = UDim2.fromOffset(TOP - 8, TOP - 8),
	Parent = topButton("Profile", 3, Ui.toggle("ProfilePanel", ProfilePanel.open)),
}, { Ui.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
-- playtime gift: a pink bar fills up to the next one, then the button turns green, wiggles and reads CLAIM!
local giftButton = topButton("PlaytimeGift", 4, Ui.toggle("PlaytimePanel", PlaytimePanel.open))
giftButton.Size = UDim2.fromOffset(128, TOP)
giftButton.Visible = false
local GIFT_PINK = Color3.fromHex("#FF6FB5")
local giftStroke = Ui.make("UIStroke", {
	Color = GIFT_PINK,
	Thickness = 3,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	Parent = giftButton,
})
local giftFill = Ui.make("Frame", { -- grows from the left, in the button's own round shape
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = GIFT_PINK,
	Parent = giftButton,
}, { Ui.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
local giftGradient = Ui.make("UIGradient", { Parent = giftFill })
topIcon(giftButton, "gift")
local giftCaption = Ui.label("", {
	Position = UDim2.fromOffset(TOP, 10),
	Size = UDim2.new(1, -TOP - 10, 1, -20),
	Parent = giftButton,
})
local giftReady = false
GiftCard.start(giftButton)

-- top right: the Lucky Waters chip, boost timers under it
local topRight = Ui.make("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 6),
	Size = UDim2.fromOffset(264, 40),
	BackgroundTransparency = 1,
	Parent = screen,
})
Ui.fit(topRight)

-- bottom left: luck, Reach, coins, no boxes, just a big icon and outlined numbers
local ROW = 50 -- row height; taller on touch, where the small text sits under the number
local stats = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 14, 1, -10),
	Size = UDim2.fromOffset(440, 3 * ROW),
	BackgroundTransparency = 1,
	Parent = screen,
})
Ui.fit(stats)
-- one row: icon, big number, small rate right after it
local function statRow(
	icon: string,
	place: number,
	color: Color3,
	rateColor: Color3
): (Frame, GuiObject, TextLabel, TextLabel)
	local row = Ui.make("Frame", {
		Position = UDim2.fromScale(0, (place - 1) / 3),
		Size = UDim2.fromScale(1, 1 / 3),
		BackgroundTransparency = 1,
		Parent = stats,
	})
	local art = Ui.icon(icon, 46)
	art.Position = UDim2.new(0, 26, 0.5, 0)
	art.Parent = row
	local texts = Ui.make("Frame", {
		Position = UDim2.fromOffset(60, 0),
		Size = UDim2.new(1, -60, 1, 0),
		BackgroundTransparency = 1,
		Parent = row,
	}, {
		Ui.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 10),
		}),
	})
	local function text(size: number, textColor: Color3, order: number): TextLabel
		local l = Ui.label("0", {
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, size + 8),
			TextScaled = false,
			TextSize = size,
			TextColor3 = textColor,
			LayoutOrder = order,
			Parent = texts,
		});
		(l:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = if size > 30 then 4 else 3
		return l
	end
	return row, art, text(40, color, 1), text(26, rateColor, 2)
end
local _, _, luckStat, luckStatNote = statRow("luck", 1, Color3.fromHex("#7CF08A"), Ui.colors.text)
local reachRow, _, reachLabel, reachRateLabel = statRow("reach", 2, Color3.fromHex("#5CC8FF"), Ui.colors.accent)
local pill, coinIcon, coinsLabel, rateLabel = statRow("coin", 3, Ui.colors.money, Ui.colors.accent)
local pillScale = Ui.make("UIScale", { Parent = pill })
local reachScale = Ui.make("UIScale", { Parent = reachRow })
-- small "+" on the coin. Hidden on touch, where the thumbstick owns this corner (the Shop tile does the same).
local plus = Ui.button("+", Ui.colors.good, Ui.toggle("ShopPanel", ShopPanel.open), {
	Name = "ShopPlus",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, 46, 1, -8),
	Size = UDim2.fromOffset(28, 28),
	ZIndex = 3,
	Parent = pill,
})

-- Lucky Waters chip: glowing green countdown while the server event runs,
-- dim "in m:ss" otherwise. Times come from workspace attributes LuckyUntil / LuckyNext.
local luckyChip = Ui.make("Frame", {
	Size = UDim2.fromOffset(264, 40), -- full width of topRight: ~158 px on a phone
	BackgroundColor3 = Ui.colors.panel,
	Visible = false,
	Parent = topRight,
}, { Ui.corner(20), Ui.shine() })
local luckyStroke = Ui.stroke(Ui.colors.ink, 3)
luckyStroke.Parent = luckyChip
local luckyScale = Ui.make("UIScale", { Parent = luckyChip })
local luckyLabel = Ui.label("", {
	Position = UDim2.fromOffset(10, 4),
	Size = UDim2.new(1, -20, 1, -8),
	Parent = luckyChip,
})
local luckyActive = false

-- top center, always on: Reach so far out of what the next zone needs, its name and fish count
local zoneBar = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	BackgroundColor3 = Ui.colors.ink,
	ClipsDescendants = true,
	Visible = false,
	Parent = screen,
}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 3) })
local zoneFill = Ui.make("Frame", {
	BackgroundColor3 = Ui.colors.blue,
	Size = UDim2.fromScale(0, 1),
	Parent = zoneBar,
}, { Ui.corner(12), Ui.shine() })
local zoneText = Ui.label("", {
	Position = UDim2.fromScale(0.03, 0.12),
	Size = UDim2.fromScale(0.94, 0.76),
	ZIndex = 2,
	Parent = zoneBar,
})
-- phones: the bar is ~250 px, so its text may shrink to 11 px instead of cutting the name off
local zoneFit = zoneText:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint
zoneFit.MinTextSize = 12
local zoneScale = Ui.make("UIScale", { Parent = zoneBar })
local zoneNear = false -- within 10% of the next region: the bar pulses
local function showZone(reach: number)
	for _, egg in AnimalStats.eggs do
		if reach < egg.minDepth then
			local fish = 0
			for _ in egg.species do
				fish += 1
			end
			zoneFill.Size = UDim2.fromScale(math.max(0.04, reach / egg.minDepth), 1)
			zoneText.Text =
				`NEXT: {egg.name} • {fish} fish   {NumberFormat.meters(reach)} / {NumberFormat.meters(egg.minDepth)}`
			zoneNear = reach >= egg.minDepth * 0.9
			return
		end
	end
	zoneNear = false
	zoneFill.Size = UDim2.fromScale(1, 1)
	zoneText.Text = "Every zone unlocked!"
end

-- left: one column of 4 square tiles; 2x2 on very short screens (layout() sets the width, the grid wraps)
local TILE, GAP = 84, 10
local menu = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 14, 0.45, 0),
	Size = UDim2.fromOffset(TILE, 4 * TILE + 3 * GAP),
	BackgroundTransparency = 1,
	Parent = screen,
}, {
	Ui.make("UIGridLayout", {
		CellSize = UDim2.fromOffset(TILE, TILE),
		CellPadding = UDim2.fromOffset(GAP, GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
Ui.fit(menu)

local shopTile = Ui.tile(
	"shop",
	"Shop",
	Ui.colors.accent,
	Ui.toggle("ShopPanel", ShopPanel.open),
	{ LayoutOrder = 1, Parent = menu }
)
local questTile = Ui.tile(
	"quests",
	"Quests",
	Ui.colors.orange,
	Ui.toggle("QuestPanel", QuestPanel.open),
	{ LayoutOrder = 2, Parent = menu }
)
Ui.tile(
	"index",
	"Index",
	Ui.colors.purple,
	Ui.toggle("IndexPanel", IndexPanel.open),
	{ LayoutOrder = 3, Parent = menu }
)
local rewardTile = Ui.tile(
	"rewards",
	"Rewards",
	Color3.fromHex("#FF6FB5"),
	Ui.toggle("RewardsPanel", RewardsPanel.open),
	{ LayoutOrder = 4, Parent = menu }
)

-- right: the fish in your aquarium
local fishHolder = Ui.make("Frame", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -14, 0.5, 0),
	Size = UDim2.fromOffset(84, 84),
	BackgroundTransparency = 1,
	Parent = screen,
})
Ui.fit(fishHolder)
-- Christmas event, over My Fish while it runs: caught of 32
local eventButton: TextButton? = if ChristmasPanel.active()
	then Ui.button("🎄", Color3.fromHex("#C8232E"), Ui.toggle("ChristmasPanel", ChristmasPanel.open), {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 0, 0, -10),
		Size = UDim2.fromOffset(104, 46),
		Parent = fishHolder,
	})
	else nil
local fishTile =
	Ui.tile("aquarium", "My Fish", Ui.colors.orange, Ui.toggle("FishPanel", FishPanel.open), { Parent = fishHolder })
-- gold pill: how many extra fish you could sell (gold, not red: it is a hint, not a claim). Pops when it grows.
local extraPill = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, 6, 0, 6),
	Size = UDim2.fromOffset(36, 28),
	BackgroundColor3 = Ui.colors.accent,
	Visible = false,
	ZIndex = 3,
	Parent = fishTile,
}, { Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }), Ui.stroke(Ui.colors.ink, 3) })
local extraLabel = Ui.label("", {
	Size = UDim2.new(1, -6, 1, -2),
	Position = UDim2.fromOffset(3, 1),
	ZIndex = 4,
	Parent = extraPill,
})
local extraScale = Ui.make("UIScale", { Parent = extraPill })
local lastExtra = 0

-- Shop tile: slow gold/pink outline sweep (the one always-on accent)
local shopStroke = shopTile:FindFirstChildOfClass("UIStroke") :: UIStroke
shopStroke.Thickness = 4
shopStroke.Color = Color3.new(1, 1, 1)
local shopSpin = Ui.make("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#FFD23F")),
		ColorSequenceKeypoint.new(0.5, Color3.fromHex("#FF5CF0")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#FFD23F")),
	}),
	Parent = shopStroke,
})
-- once a minute: a bright shine passes over the tile (0.6 s) and it wiggles (0.5 s damped shake), half a minute
-- away from the Super Lucky Cast card's wiggle. Reduced motion: neither.
Ui.shineSweep(shopTile, 60, 30, 16, 0.1, 0.6)

RunService.RenderStepped:Connect(function()
	if not Ui.calm() then
		shopSpin.Rotation = (os.clock() * 60) % 360
	end
	local shopW = (os.clock() + 30) % 60
	shopTile.Rotation = if shopW < 0.5 and not Ui.calm()
		then 6 * math.sin(shopW * math.pi * 8) * (1 - shopW / 0.5)
		else 0
	giftButton.BackgroundColor3 = if giftReady
		then Ui.colors.good:Lerp(
			Color3.new(1, 1, 1),
			if Ui.calm() then 0 else 0.15 + 0.15 * math.sin(os.clock() * math.pi * 2)
		)
		else TOP_COLOR
	local giftW = os.clock() % 2.5
	giftButton.Rotation = if giftReady
			and giftW < 0.7
			and not Ui.calm()
		then 7 * math.sin(giftW * math.pi * 8) * (1 - giftW / 0.7)
		else 0
	-- gentle 2 s pulse on the Lucky chip while the event is live
	luckyScale.Scale = if luckyActive and not Ui.calm() then 1 + 0.04 * math.sin(os.clock() * math.pi) else 1
	-- almost at the next region: a quicker 1 s pulse on the zone bar
	zoneScale.Scale = if zoneNear and not Ui.calm() then 1 + 0.05 * math.sin(os.clock() * math.pi * 2) else 1
end)

-- red CLAIM! tag per tile, only while that menu has something to claim (playtest 2026-12-22: a small dot was missed).
-- It pops in and bobs, the tile glows gold and wiggles every 3 s until claimed. Reduced motion: tag and glow only.
local claimTiles: { { tile: GuiObject, dot: Frame, glow: Frame } } = {}
local function badge(tile: GuiObject): Frame
	local home = UDim2.new(0.5, 0, 0, 3)
	local dot = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = home,
		Size = UDim2.fromOffset(72, 26),
		BackgroundColor3 = Ui.colors.bad,
		Visible = false,
		ZIndex = 3,
		Parent = tile,
	}, { Ui.make("UICorner", { CornerRadius = UDim.new(1, 0) }), Ui.stroke(Ui.colors.ink, 3) })
	Ui.label("CLAIM!", { Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), ZIndex = 4, Parent = dot })
	local glow = Ui.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromHex("#FFE45C"),
		BackgroundTransparency = 0.7,
		Visible = false,
		ZIndex = 0,
		Parent = tile,
	}, { Ui.make("UICorner", { CornerRadius = UDim.new(0, 16) }) })
	table.insert(claimTiles, { tile = tile, dot = dot, glow = glow })
	local scale = Ui.make("UIScale", { Parent = dot })
	local bob = TweenService:Create(
		dot,
		TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = home - UDim2.fromOffset(0, 5) }
	)
	dot:GetPropertyChangedSignal("Visible"):Connect(function()
		bob:Cancel()
		dot.Position = home
		glow.Visible = dot.Visible
		tile.Rotation = 0
		if dot.Visible then
			scale.Scale = 0.2
			TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			Sfx.play("count_tick", 1.1)
			if not Ui.calm() then
				bob:Play()
			end
		end
	end)
	return dot
end
local rewardBadge = badge(rewardTile) -- milestones, achievements
local questBadge = badge(questTile) -- daily/weekly quests, daily reward, pinned first catch
RunService.RenderStepped:Connect(function()
	if Ui.calm() then
		return
	end
	for i, c in claimTiles do
		if c.dot.Visible then
			local w = (os.clock() + i * 1.5) % 3 -- the two tiles take turns
			c.tile.Rotation = if w < 0.7 then 9 * math.sin(w * math.pi * 8) * (1 - w / 0.7) else 0
			c.glow.BackgroundTransparency = 0.7 + 0.2 * math.sin(os.clock() * math.pi * 2)
		end
	end
end)
local FIRST = AnimalStats.achievement.first1

-- under the Lucky Waters chip (same parent, so it scales and moves with it): active boost timers
local boostList = Ui.make("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 40 + 16), -- a clear gap: the Lucky Waters pill is not part of the card below
	Size = UDim2.fromOffset(264, 134 + 90), -- + the Super Lucky Cast card on top
	BackgroundTransparency = 1,
	Parent = topRight,
}, { Ui.make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Right }) })
local function boostChip(color: Color3): TextLabel
	local chip = Ui.make("Frame", {
		Size = UDim2.fromOffset(220, 38),
		BackgroundColor3 = color,
		Visible = false,
		Parent = boostList,
	}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 3), Ui.shine() })
	return Ui.label("", { Size = UDim2.fromScale(1, 1), Parent = chip })
end
local luckChip = boostChip(Ui.colors.good)
local coinChip = boostChip(Ui.colors.orange)
local reachBoostChip = boostChip(Ui.colors.blue)
local luckFrame, coinFrame = luckChip.Parent :: Frame, coinChip.Parent :: Frame
Ui.leadIcon(coinChip, "moneybag")
local reachBoostFrame = reachBoostChip.Parent :: Frame

-- Robux cards: 5 Super Lucky Casts on top of the boost list, 2x Reach at the bottom right. Only the player's click
-- opens a purchase prompt. 84 px tall so the price stays readable at the 0.6 phone scale. Hover glows, never grows.
local CARD_H = 84
local function cardArt(parent: Instance, image: string)
	Ui.make("ImageLabel", {
		Image = image,
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.fromOffset(CARD_H - 8, CARD_H - 8),
		Parent = parent,
	})
end
-- glossy lime pill with the Robux price (Ui.robuxPrice); the returned function shows an offer's price, and its
-- struck old price if it has one. Not a button: the click goes to the card under it.
local function pricePill(parent: Instance, pos: UDim2, size: UDim2): (any) -> ()
	local box = Ui.make("Frame", {
		Position = pos,
		Size = size,
		BackgroundColor3 = Color3.fromHex("#7BE52B"),
		Parent = parent,
	}, { Ui.corner(10), Ui.stroke(Ui.colors.ink, 3), Ui.shine() })
	local shown: any, price: Frame? = nil, nil
	return function(offer: any)
		if offer == shown then
			return
		end
		shown = offer
		if price then
			price:Destroy()
		end
		price = Ui.robuxPrice(box, offer.robux, offer.was, {
			Position = UDim2.fromOffset(0, 3),
			Size = UDim2.new(1, 0, 0, size.Y.Offset - 10),
		})
	end
end

-- 5 Super Lucky Casts: the first-hour sale (superCast5Sale, 10 with the full 99 struck beside it) while its clock
-- runs, then the regular item. The whole card is the button. The Lucky Waters pill above it is a separate, free event.
local superPass, superSale = Progress.shopItem.superCast5, Progress.shopItem.superCast5Sale
local function superOffer(): any
	return if superSale and ShopPanel.itemLeft(superSale.id) > 0 then superSale else superPass
end
local boostCard = Ui.make("TextButton", {
	Size = UDim2.fromOffset(264, CARD_H),
	BackgroundColor3 = Color3.fromHex(superPass.color),
	AutoButtonColor = false,
	Text = "",
	LayoutOrder = -1,
	Parent = boostList,
}, { Ui.corner(16), Ui.stroke(Ui.colors.ink, 3), Ui.shine() })
cardArt(boostCard, superPass.image)
Ui.label("SUPER LUCKY CAST", {
	Position = UDim2.fromOffset(CARD_H - 4, 5),
	Size = UDim2.new(1, -CARD_H - 4, 0, 32),
	Parent = boostCard,
})
Ui.label("x5", {
	Position = UDim2.fromOffset(CARD_H - 4, 40),
	Size = UDim2.fromOffset(42, 38),
	Parent = boostCard,
})
local superPrice = pricePill(boostCard, UDim2.fromOffset(CARD_H + 42, 41), UDim2.new(1, -CARD_H - 50, 0, 36))
Ui.pressable(boostCard, function()
	ShopPanel.buy(superOffer()) -- only ever from a click
end, true)

-- Glossy look: a white highlight over the top half (ZIndex 0: over the card color, under its text), a bright shine
-- band every 2.5 s, and one short wiggle (0.5 s damped rotation shake) every minute (the Shop tile has the same
-- one, half a minute later). Reduced motion: gloss only, no sweep, no wiggle. Hover never grows it.
Ui.make("Frame", {
	Name = "Gloss",
	BackgroundColor3 = Color3.new(1, 1, 1),
	Position = UDim2.fromOffset(3, 3),
	Size = UDim2.new(1, -6, 0.5, -3),
	ZIndex = 0,
	Active = false,
	Parent = boostCard,
}, {
	Ui.corner(13),
	Ui.make("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new(0.45, 1),
	}),
})
Ui.shineSweep(boostCard, 2.5, 0, 16, 0.2)
RunService.RenderStepped:Connect(function()
	local w = os.clock() % 60
	boostCard.Rotation = if w < 0.5
			and boostCard.Visible
			and not Ui.calm()
		then 6 * math.sin(w * math.pi * 8) * (1 - w / 0.5)
		else 0
end)

-- bottom right: 2x Reach (the first-hour sale price while it runs), only while pond fishing, hidden once owned
-- In the corner on phones too: PondFishing sets the jump power to 0, and Roblox hides the jump button while it is 0.
local reachPass, reachSale = Progress.shopItem.reach2x, Progress.shopItem.reach2xSale
local function reachOffer(): any
	return if reachSale and ShopPanel.itemLeft(reachSale.id) > 0 then reachSale else reachPass
end
local reachHolder = Ui.make("Frame", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -14, 1, -12),
	Size = UDim2.fromOffset(200, CARD_H),
	BackgroundTransparency = 1,
	Parent = screen,
})
Ui.fit(reachHolder)
local reachCard = Ui.make("TextButton", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromHex(reachPass.color),
	AutoButtonColor = false,
	Text = "",
	Parent = reachHolder,
}, { Ui.corner(16), Ui.stroke(Ui.colors.ink, 3), Ui.shine() })
cardArt(reachCard, reachPass.image)
Ui.label("x2 REACH", {
	Position = UDim2.fromOffset(CARD_H - 4, 6),
	Size = UDim2.new(1, -CARD_H, 0, 38),
	Parent = reachCard,
})
local reachPrice = pricePill(reachCard, UDim2.fromOffset(CARD_H - 2, 44), UDim2.new(1, -CARD_H - 6, 0, 34))
-- always wiggling while shown (user call 2026-12-21); reduced motion keeps it still
RunService.RenderStepped:Connect(function()
	reachHolder.Rotation = if reachHolder.Visible and not Ui.calm() then 5 * math.sin(os.clock() * math.pi * 2.4) else 0
end)
Ui.pressable(reachCard, function()
	ShopPanel.buy(reachOffer())
end, true)

local function refreshCards()
	local me = Players.LocalPlayer
	-- only while AFK fishing at the pond (PondFishing sets the local attribute), and never once owned
	reachHolder.Visible = me:GetAttribute("PondFishing") == true and me:GetAttribute("Reach2x") ~= true
	reachPrice(reachOffer()) -- the sale price and the struck 99 while the first-hour clock runs
	superPrice(superOffer())
end
refreshCards()
Players.LocalPlayer.AttributeChanged:Connect(refreshCards)
task.spawn(function() -- the sale clock runs out on its own
	while true do
		task.wait(1)
		refreshCards()
	end
end)

-- Touch: the menu hugs the top-left; the stats sit in the bottom-left corner on every device
-- and the goal text narrows to fit between the menu and the counter.
-- Short keyboard windows (Ui.small) also hug the top-left so the menu clears the stats. Else: menu mid-left.
local function layout(_: string?)
	local touch = Ui.input == "Touch"
	local top = touch or Ui.small()
	-- under 300 px of safe height (Galaxy A06: 280) a 4-tall column reaches the thumbstick ring: go 2x2
	local grid = screen.AbsoluteSize.Y < 300
	menu.Size = if grid
		then UDim2.fromOffset(2 * TILE + GAP, 2 * TILE + GAP)
		else UDim2.fromOffset(TILE, 4 * TILE + 3 * GAP)
	menu.AnchorPoint = if top then Vector2.new(0, 0) else Vector2.new(0, 0.5)
	menu.Position = if top then UDim2.fromOffset(10, 8) else UDim2.new(0, 14, 0.45, 0)
	plus.Visible = not touch
	-- the stats sit in the bottom-left corner on every device (user call 2026-12-21); on touch they do not take
	-- input, so the thumbstick under them still works
	stats.Position = UDim2.new(0, 14, 1, -10)
	stats.Size = UDim2.fromOffset(440, 3 * (if touch then 64 else ROW))
	-- portrait phones: the corner card would reach the centered hotbar and LEAVE button (PondFishing), so it goes above both
	reachHolder.Position = UDim2.new(1, -14, 1, if touch and Ui.portrait() then -180 else -12)
	for number, small in { [luckStat] = luckStatNote, [reachLabel] = reachRateLabel, [coinsLabel] = rateLabel } do
		local row = (number.Parent :: Instance):FindFirstChildOfClass("UIListLayout") :: UIListLayout
		row.FillDirection = if touch then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal
		row.Padding = UDim.new(0, if touch then 0 else 10)
		number.TextSize, small.TextSize = if touch then 36 else 40, if touch then 22 else 26
		number.Size = UDim2.fromOffset(0, if touch then 38 else 48)
		small.Size = UDim2.fromOffset(0, if touch then 26 else 34)
	end
	-- portrait (375x812): zone bar spans the width under the top row, the menu column starts below it
	local portrait = screen.AbsoluteSize.X < screen.AbsoluteSize.Y
	if portrait then
		menu.AnchorPoint = Vector2.new(0, 0)
		menu.Position = UDim2.fromOffset(10, 70)
		zoneBar.Position = UDim2.new(0.5, 0, 0, 36)
		zoneBar.Size = UDim2.new(1, -20, 0, 26)
		return
	end
	zoneBar.Position = UDim2.new(0.5, 0, 0, if touch then 34 else 40)
	zoneBar.Size = UDim2.new(if touch then 0.4 else 0.36, 0, 0, if touch then 26 else 34)
end
Ui.onInput(layout)
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout) -- safe-area size, after insets

local function clock(seconds: number): string
	local h, m, sec = seconds // 3600, seconds % 3600 // 60, seconds % 60
	return if h > 0 then string.format("%d:%02d:%02d", h, m, sec) else string.format("%d:%02d", m, sec)
end

local baseCoins, rate, syncedAt = 0, 0, os.clock()
local pending = 0 -- gained coins still in flight: the counter counts up as they land
local firstSync = true
local lastReach: number? = nil
local trainingUntil = 0
local reachRate = "0"

local function bump(to: number, time: number)
	pillScale.Scale = to
	TweenService:Create(pillScale, TweenInfo.new(time, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- an absolute point in this screen's space (all HUD/panel screens share the same safe insets);
-- nil = screen center
local function toLocal(abs: Vector2?): Vector2
	return if abs then abs - screen.AbsolutePosition else screen.AbsoluteSize / 2
end

-- n coins arc from a to b (0.45-0.6 s, 0.03 s stagger); onLand runs as each arrives.
local function flyCoins(a: Vector2, b: Vector2, n: number, onLand: () -> ())
	local size = 40 * Ui.scaleFactor()
	for i = 1, n do
		task.delay((i - 1) * 0.03, function()
			local coin = Ui.icon("coin", size)
			coin.ZIndex = 20
			coin.Parent = screen
			local from = a + Vector2.new(math.random(-30, 30), math.random(-30, 30))
			local control = (from + b) / 2 + Vector2.new(math.random(-60, 60), -120)
			local duration = 0.45 + math.random() * 0.15
			local t0 = os.clock()
			while true do
				local t = math.min((os.clock() - t0) / duration, 1)
				local e = t * t -- ease in: coins speed up into the target
				local p = from:Lerp(control, e):Lerp(control:Lerp(b, e), e)
				coin.Position = UDim2.fromOffset(p.X, p.Y)
				if t >= 1 then
					break
				end
				RunService.Heartbeat:Wait()
			end
			coin:Destroy()
			onLand()
		end)
	end
end

-- Coins jumped (reward, sale, claim) or dropped (purchase) between syncs: fly coins, punch the counter,
-- float the change. Reduced motion: no flight, just the float.
local function coinPop(delta: number)
	local source = Ui.pressedAt()
	local float = Ui.label(`{if delta > 0 then "+" else "-"}{NumberFormat.short(math.floor(math.abs(delta)))}`, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromOffset(78, 6),
		Size = UDim2.fromOffset(160, 34),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = if delta > 0 then Ui.colors.money else Ui.colors.bad,
		ZIndex = 5,
		Parent = pill,
	})
	TweenService:Create(float, TweenInfo.new(0.8, Enum.EasingStyle.Quad), {
		Position = float.Position - UDim2.fromOffset(0, 40),
		TextTransparency = 1,
	}):Play()
	task.delay(0.85, function()
		float:Destroy()
	end)
	if Ui.calm() then
		bump(1.1, 0.12)
		return
	end
	local n = math.clamp(math.floor(math.log10(math.abs(delta) + 1) * 2.5), 5, 12)
	local target = toLocal(coinIcon.AbsolutePosition + coinIcon.AbsoluteSize / 2)
	if delta > 0 then
		pending += delta
		local share = delta / n
		flyCoins(toLocal(source), target, n, function()
			pending = math.max(0, pending - share)
			bump(1.15, 0.12)
			Sfx.play("coin", 1 + math.random() * 0.1)
		end)
	else
		bump(0.88, 0.15)
		Sfx.play("buy")
		if source then
			flyCoins(target, toLocal(source), n, function() end)
		end
	end
end

local function onData(d: any)
	local predicted = baseCoins + rate * math.min(os.clock() - syncedAt, 1.5)
	local delta = d.coins - predicted
	if not firstSync and math.abs(delta) > math.max(1, rate * 3) then
		coinPop(delta)
	end
	firstSync = false
	baseCoins = d.coins
	local withFriend = Players.LocalPlayer:GetAttribute("WithFriend") == true
	rate = AnimalStats.playerRate(d) * Progress.coinMult(d, os.time(), withFriend)
	syncedAt = os.clock()
	local friendGold = if withFriend then ` 👥 +{math.floor((Economy.friends.coins - 1) * 100 + 0.5)}%` else ""
	rateLabel.Text = `+{NumberFormat.short(rate)}/s{friendGold}`
	Sfx.setVolumes(d.settings.music, d.settings.sfx)
	-- reach chip: growth since the last sync means the player is training at the pond
	if lastReach and d.reach > lastReach then
		trainingUntil = os.clock() + 2.5
		if not Ui.calm() then
			reachScale.Scale = 1.12
			TweenService:Create(reachScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end
	lastReach = d.reach
	local perSecond = AnimalStats.trainRate(d, Players.LocalPlayer:GetAttribute("Reach2x") == true) * State.pondMult()
	reachRate = NumberFormat.short(perSecond)
	showZone(d.reach)
	reachLabel.Text = NumberFormat.meters(d.reach)
	local extra = #Progress.excessUids(d)
	extraPill.Visible = extra > 0
	extraLabel.Text = if extra > 99 then "99+" else tostring(extra)
	if extra > lastExtra and not Ui.calm() then
		extraScale.Scale = 1.3
		TweenService:Create(extraScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	lastExtra = extra
end
State.Changed:Connect(onData)
Players.LocalPlayer:GetAttributeChangedSignal("WithFriend"):Connect(function()
	if State.data then
		onData(State.data)
	end
end)
State.Changed:Connect(function()
	if eventButton then
		local have, total = ChristmasPanel.progress()
		eventButton.Text = `🎄 {have}/{total}`
	end
end)
if State.data then
	onData(State.data) -- first sync may have arrived before this module loaded
end

task.spawn(function()
	while true do
		-- smooth ticking between server syncs; capped so a missed sync never overshoots by much
		local shown = baseCoins + rate * math.min(os.clock() - syncedAt, 1.5) - pending
		coinsLabel.Text = NumberFormat.short(math.max(0, math.floor(shown)))
		local d = State.data
		if d then
			local now = os.time()
			local luck, coins = Progress.boostLeft(d, "luck", now), Progress.boostLeft(d, "coins", now)
			luckChip.Text = `🍀 2x Luck {clock(luck)}`
			coinChip.Text = `2x Coins {clock(coins)}`
			luckFrame.Visible = luck > 0
			coinFrame.Visible = coins > 0
			local reachId = if Progress.boostLeft(d, "reach3", now) > 0 then "reach3" else "reach"
			local reach = Progress.boostLeft(d, reachId, now)
			reachBoostChip.Text = `🎯 {Progress.boostName(reachId)} {clock(reach)}`
			reachBoostFrame.Visible = reach > 0
			rewardBadge.Visible = Progress.anyReward(d)
			questBadge.Visible = Progress.anyClaimable(d, now)
				or (
					FIRST ~= nil
					and not d.achievements[FIRST.id]
					and AnimalStats.achievementProgress(d, FIRST) >= FIRST.goal
				)
			local ready, nextIn, allDone = PlaytimePanel.status()
			giftReady = ready
			giftButton.Visible = not allDone
			giftStroke.Color = if ready then Color3.new(1, 1, 1) else GIFT_PINK
			giftFill.Visible = not ready
			local part = math.clamp(PlaytimePanel.progress(), 0.001, 0.998)
			giftGradient.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.25),
				NumberSequenceKeypoint.new(part, 0.25),
				NumberSequenceKeypoint.new(part + 0.001, 1),
				NumberSequenceKeypoint.new(1, 1),
			})
			giftCaption.Text = if ready then "CLAIM!" elseif nextIn then clock(math.max(0, math.ceil(nextIn))) else ""
			-- the cast meter / dive / reveal own the screen: hide the goal so it never touches the meter's region tag
			local playerGui = Players.LocalPlayer:FindFirstChild("PlayerGui")
			local casting = Players.LocalPlayer:GetAttribute("Casting") == true
				or (
					playerGui ~= nil
					and (playerGui:FindFirstChild("Dive") or playerGui:FindFirstChild("Reveal")) ~= nil
				)
			local training = os.clock() < trainingUntil
			-- the next-area goal shows only while standing at the AFK pond (where Reach grows), never during a cast
			local atPond = false
			local map = Workspace:FindFirstChild("Map")
			local pond = map and map:FindFirstChild("TrainingPond")
			local anchor = pond and pond:FindFirstChild("SignAnchor") :: BasePart?
			local hrp = Players.LocalPlayer.Character
				and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
			if anchor and hrp then
				local off = (hrp :: BasePart).Position - anchor.Position
				atPond = Vector3.new(off.X, 0, off.Z).Magnitude <= Economy.training.radius + 4
			end
			zoneBar.Visible = atPond and not casting
			local event = if luckyActive then Economy.events.lucky.luck else 1
			local passLuck = Players.LocalPlayer:GetAttribute("PassLuck") or 1
			-- the usual total of the player's own lures (paid ones are player attributes) x their luck sources
			local usual = Progress.lureLuck(Progress.lures(d, Players.LocalPlayer:GetAttributes()))
			luckStat.Text = `x{NumberFormat.short(usual * Progress.luckBonus(d, now, passLuck, event))}`
			luckStatNote.Text = "luck"
			reachRateLabel.Text = if training then `+{reachRate}m/s` else "reach"
			reachRateLabel.TextColor3 = if training then Ui.colors.accent else Ui.colors.text
		end
		local serverNow = workspace:GetServerTimeNow()
		local untilT, nextT = workspace:GetAttribute("LuckyUntil") or 0, workspace:GetAttribute("LuckyNext") or 0
		luckyActive = untilT > serverNow
		luckyChip.Visible = luckyActive or nextT > serverNow
		luckyLabel.Text = if luckyActive
			then `🍀 x2 LUCK {clock(math.ceil(untilT - serverNow))}`
			else `🍀 Lucky in {clock(math.max(0, math.ceil(nextT - serverNow)))}` -- short: fits the phone pill at 14 px
		luckyChip.BackgroundColor3 = if luckyActive then Ui.colors.good else Ui.colors.panel
		luckyChip.BackgroundTransparency = if luckyActive then 0 else 0.35
		luckyStroke.Color = if luckyActive then Color3.fromHex("#B8FFC8") else Ui.colors.ink
		luckyLabel.TextColor3 = if luckyActive then Ui.colors.text else Ui.colors.muted
		task.wait(0.1)
	end
end)

return {}
