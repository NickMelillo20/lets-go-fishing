--!strict
-- Shop (Robux only): the Starter Bundle hero card, first-hour offers, bundles, boosts, super casts, eggs and forever
-- passes, plus the permanent lures and the Reach packs. Sections are read from what each item grants. Buying more of a boost adds time.
-- While the Christmas Egg is on sale, its wide banner (six animals, their odds and coins) stands above everything.
-- Rods have RodPanel; upgrades have their own stall (UpgradePanel).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Christmas = require(ReplicatedStorage.Shared.Config.Christmas)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local IconArt = require(ReplicatedStorage.Shared.Config.IconArt)
local LureConfig = require(ReplicatedStorage.Shared.Config.Lures)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Genetics = require(ReplicatedStorage.Shared.Util.Genetics)
local Lures = require(ReplicatedStorage.Shared.Util.Lures)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local AnimalPreview = require(script.Parent.AnimalPreview)
local ChristmasEggView = require(script.Parent.ChristmasEggView)
local LureTile = require(script.Parent.LureTile)
local State = require(script.Parent.State)
local Track = require(script.Parent.Track)
local Ui = require(script.Parent.Ui)

local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyItem") :: RemoteEvent

local screen = Ui.screen("ShopPanel", 5)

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

-- Rainbow outline that turns once per 2 s (prismatic border)
local function prismEdge(edge: UIStroke)
	edge.Color = Color3.new(1, 1, 1)
	Ui.spin(Ui.make("UIGradient", { Color = RAINBOW, Parent = edge }), 2)
end

-- Pill on a tile's top edge: yellow GOOD VALUE style, or a turning rainbow for the best deals.
local function ribbon(parent: GuiObject, text: string, rainbow: boolean): Frame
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
	local l =
		Ui.label(text, { Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -12, 1, 0), ZIndex = 7, Parent = pill });
	(l:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 10
	return pill
end

-- Ui.robuxPrice (bold outlined number, Robux icon, red struck old price) when Ui has it; else the label below.
local robuxPrice = (Ui :: any).robuxPrice :: ((Instance, number, number?, { [string]: any }?) -> Frame)?

local GREEN = ColorSequence.new(Color3.fromHex("#C8FF55"), Color3.fromHex("#25B52C"))
local GREY = ColorSequence.new(Color3.fromHex("#B9C0D4"), Color3.fromHex("#6B7390"))

-- Wide lime Buy button: Robux mark, big price (old price struck in red before it), optional caption. A `prism`
-- button (sale / best value) gets a turning rainbow border. Returns the button and setDone(text), which swaps
-- the price for a word ("OWNED") and greys the button out.
local function buyButton(
	item: any,
	caption: string?,
	prism: boolean,
	onClick: () -> (),
	props: { [string]: any }
): (TextButton, (string) -> ())
	local fill = Ui.make("UIGradient", { Rotation = 90, Color = GREEN })
	local b = Ui.make("TextButton", {
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = Color3.new(1, 1, 1),
	}, { Ui.corner(12), fill })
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
	local priceH = if caption then 0.62 else 1
	local parts: { Instance } = {}
	if robuxPrice then
		table.insert(
			parts,
			robuxPrice(b, item.robux or 0, item.was, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, priceH / 2),
				wasAbove = item.wasAbove,
				-- its Y offset is the text height: every caller gives the button a fixed pixel height
				Size = UDim2.new(
					1,
					-12,
					0,
					if caption then b.Size.Y.Offset // 2 else math.min(36, b.Size.Y.Offset - 16)
				),
			})
		)
	else
		local icon = Ui.icon("robux", 24)
		icon.Position = UDim2.new(0, 20, priceH / 2, 0)
		icon.Parent = b
		local shown = tostring(item.robux or 0)
		if item.was then
			shown = `<font color="#FF5A5A"><s>{item.was}</s></font> {shown}`
		end
		local priceLabel = Ui.label(shown, {
			Position = UDim2.fromOffset(36, 2),
			Size = UDim2.new(1, -42, priceH, -4),
			RichText = true,
			Parent = b,
		});
		-- long prices (5+ digits) shrink instead of being cut
		(priceLabel:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 10
		parts = { icon, priceLabel }
	end
	if caption then
		local c = Ui.label(caption, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 4, 1, -1),
			Size = UDim2.new(1, -8, 0.36, 0),
			Parent = b,
		});
		(c:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 12
		table.insert(parts, c)
	end
	Ui.pressable(b, onClick)
	local function setDone(text: string)
		for _, part in parts do
			part:Destroy()
		end
		parts = { Ui.label(text, { Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 1, -8), Parent = b }) }
		fill.Color = GREY
		b.Interactable = false
	end
	return b, setDone
end

-- Item picture on a bright tile (LureTile): the uploaded art (`image`, or its icon in Config/IconArt), else its 3D model
-- (lures, Reach packs), else the emoji. The better the item, the richer the tile.
local PRIZE = { reachPack1 = 1, reachPack2 = 2, reachPack3 = 3 }
local function art(parent: Instance, item: any, size: number, props: { [string]: any })
	props.Size = UDim2.fromOffset(size, size)
	props.ZIndex = 2
	props.Parent = parent
	local rich = PRIZE[item.id] or (if item.perk or item.tag then 3 else 2)
	local tile: Frame
	local model = if item.paidRandom and item.perk then item.perk elseif PRIZE[item.id] then item.id else nil
	if model and not item.image then
		tile = LureTile.new(model, props, rich)
	else
		local color = Color3.fromHex(item.color)
		tile = LureTile.plate(color:Lerp(Color3.new(1, 1, 1), 0.35), color:Lerp(NAVY, 0.6), props, rich)
		local inside = {
			Name = "Art",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			ZIndex = 3,
			Parent = tile,
		} :: { [string]: any }
		if item.image or IconArt.find(item.id) then
			inside.BackgroundTransparency = 1
			inside.Image = item.image or ""
			inside.ScaleType = Enum.ScaleType.Fit
			inside.Size = UDim2.fromScale(1.08, 1.08)
			local label = Ui.make("ImageLabel", inside)
			if not item.image then
				LureTile.picture(label, item.id)
			end
		else
			inside.Size = UDim2.fromScale(0.76, 0.76)
			Ui.label(if type(item.icon) == "string" then item.icon else "🎁", inside)
		end
	end
	LureTile.idle(tile)
end

-- Text with a capped size, so every card's name (and every description) is the same size.
local function text(parent: Instance, s: string, min: number, max: number, props: { [string]: any }): TextLabel
	props.Parent = parent
	props.TextWrapped = true
	local l = Ui.label(s, props)
	local c = l:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint
	c.MinTextSize, c.MaxTextSize = min, max
	return l
end

-- A paid random item (Prismatic Egg) is offered only where Roblox's PolicyService allows it: the server sets
-- PaidRandomRestricted (ShopService); unset = not known yet = not offered. The Christmas Egg only during the event.
local function allowed(item: any): boolean
	return Progress.onSale(item, workspace:GetServerTimeNow())
		and (not item.paidRandom or Players.LocalPlayer:GetAttribute("PaidRandomRestricted") == false)
end

-- An odds card of its own over the shop: a shop tile is too narrow to print odds readably on a phone. Returns
-- line(text, color, px) to fill it. Fixed text size (14 px and up, never scaled down); the list scrolls if the
-- screen is very short. owner: the shop tile; the popup goes when the shop does.
local function oddsCard(heading: string, owner: Instance): (string, Color3?, number?) -> ()
	local holder = Ui.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 20, -- over the shop panel
		Parent = screen,
	})
	local function close()
		holder:Destroy()
	end
	owner.Destroying:Once(close)
	local backdrop = Ui.make("TextButton", { -- dims the shop; a tap outside the card closes
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		Size = UDim2.fromScale(1, 1),
		Parent = holder,
	})
	backdrop.Activated:Connect(close)
	local view = screen.AbsoluteSize
	local box = Ui.make("Frame", {
		Active = true, -- a tap on the card is not a tap on the backdrop
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(math.min(480, view.X - 24), math.min(400, view.Y - 12)),
		BackgroundColor3 = Ui.colors.panel,
		ZIndex = 2,
		Parent = holder,
	}, { Ui.corner(16), Ui.stroke(Ui.colors.ink, 4) })
	Ui.label(heading, {
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(1, -78, 0, 32),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.colors.accent,
		Parent = box,
	})
	Ui.button("X", Ui.colors.bad, close, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 4),
		Size = UDim2.fromOffset(48, 44), -- touch target
		Parent = box,
	})
	local body = Ui.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 50),
		Size = UDim2.new(1, -24, 1, -60),
		Parent = box,
	})
	local list = Ui.list(body, 4)
	local order = 0
	local function line(s: string, color: Color3?, px: number?)
		order += 1
		Ui.label(s, {
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, -14, 0, 0), -- clear of the scroll bar
			TextScaled = false,
			TextSize = px or 14,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = color or Ui.colors.text,
			LayoutOrder = order,
			Parent = list,
		})
	end
	return line
end

-- The real odds of a paid random item, all of them, from the tables the server rolls on: a lure's own faces
-- (Lures.chances), or the Prismatic Egg (Progress.prismaticEggEntries, Progress.prismaticQualityOdds) at the player's luck of
-- the moment it opens.
local function oddsPopup(item: any, owner: Instance)
	local d = State.data
	if d == nil then
		return
	end
	Track("item", item.id)
	if item.perk then
		local line = oddsCard(`{item.icon} {item.name:upper()} ODDS`, owner)
		line("On every catch this lure lands on one of these:", Ui.colors.accent)
		for _, c in Lures.chances(LureConfig.types, item.perk) do
			line(`x{c.mult}:  {Genetics.percent(c.chance)}%`, nil, 17)
		end
		line(
			"One more lure on every catch, on every rod, forever. Its number multiplies the total of your rod's lures; x1 changes nothing."
		)
		line(
			"On the same rod, a higher lure total makes better tags, Shiny, Prismatic, mutations and sizes more likely. Twice the total is not twice the chance, and it does not change which fish you hook. Prismatic Eggs roll your lures too.",
			Ui.colors.muted
		)
		return
	end
	local cfg = Economy.prismaticEgg
	local now = workspace:GetServerTimeNow()
	local event = if (workspace:GetAttribute("LuckyUntil") or 0) > now then Economy.events.lucky.luck else 1
	local passLuck = Players.LocalPlayer:GetAttribute("PassLuck") or 1
	local egg, entries = Progress.prismaticEggEntries(d, Progress.luckBonus(d, now, passLuck, event))
	local line = oddsCard(`{item.icon} PRISMATIC EGG ODDS`, owner)
	-- the rarity rows come first: all of them (7 at most) show without scrolling on a landscape phone (body ~210 px up)
	line("RARITY, at your luck right now:", Ui.colors.accent)
	for _, c in Genetics.chances(entries) do
		local color: Color3? = nil
		for _, r in Rarities do
			if r.id == c.id then
				color = Color3.fromHex(r.color)
			end
		end
		line(`{c.id}:  {Genetics.percent(c.chance)}%`, color, 17)
	end
	line(
		`Each egg hatches one animal from your deepest region ({egg.name}). It is always Prismatic, with x{cfg.bonus} income.`
	)
	local quality = Progress.prismaticQualityOdds(d, Players.LocalPlayer:GetAttributes())
	line("With the lures you have now, over all their rolls:", Ui.colors.accent)
	line(`SIZE:  {Genetics.oddsLine(quality.sizes)}`)
	line(`TAG:  {Genetics.oddsLine(quality.grades)}`)
	line(`MUTATION:  {Genetics.oddsLine(quality.mutations)}`)
	line("More luck (a boost, Lucky Waters) moves the rarity odds. Each egg rolls when you hatch it.", Ui.colors.muted)
end

local function bigPercent(n: number): string -- 1000 -> "1,000%"
	return (string.gsub(tostring(n), "^(%d+)(%d%d%d)$", "%1,%2")) .. "%"
end

-- Every animal of the Christmas Egg with its exact chance and what it would earn this player if it hatched now.
local function christmasOdds(owner: Instance)
	local d = State.data
	if d == nil then
		return
	end
	Track("item", "christmasEggs1")
	local line = oddsCard("🎄 CHRISTMAS EGG ODDS", owner)
	line("Each egg hatches one of these six:", Ui.colors.accent)
	for _, e in Progress.christmasEggEntries(d) do
		line(`{e.chance}%  {e.name}:  {NumberFormat.short(e.income)} coins/s  ({bigPercent(e.percent)})`, nil, 17)
	end
	line(
		`The second % is of your best fish's coins. Your best fish is the one that earns the most, in your tank or bag, without the animals from paid eggs. It counts as at least {Christmas.egg.floor} coins/s.`
	)
	line("Catch a better fish and these animals earn more too, by themselves. Their coins/s never go down.")
	line("Luck, lures and boosts do not change these chances. Each egg rolls on its own.", Ui.colors.muted)
	line("Eggs you did not open stay yours: hatch them on the dock, also after the event.", Ui.colors.muted)
end

local function describe(item: any): string
	return if item.luckMult
		then `x{item.luckMult} Luck, forever\nBest fish far more often`
		else item.desc or Progress.describeGrants(item.grants, "\n")
end

-- A phone redraws every shine each frame: only the hero and the offer banner sweep there.
local function lively(): boolean
	return Ui.input ~= "Touch"
end

-- Side of a card's picture. Upright cards are narrow: the ODDS button has to fit beside a lure.
local function artPx(): number
	return if Ui.small() then 56 elseif Ui.portrait() then 72 else 88
end

-- Card rows: art, name (two lines on tall cards), description, 48 px buy button. Short on landscape phones,
-- where the panel body is only about 200 px high.
local function cardHeight(): number
	return artPx() + (if Ui.small() then 140 else 160)
end

local function grid(parent: Instance, count: number, order: number): Frame
	local n = if Ui.portrait() then 2 else 3
	local h, rows = cardHeight(), math.ceil(count / n)
	return Ui.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -10, 0, 8 + rows * (h + 14) - 14),
		LayoutOrder = order,
		Parent = parent,
	}, {
		Ui.make("UIPadding", { PaddingTop = UDim.new(0, 8) }), -- the first row's tag pills stand 12 px over the cards
		Ui.make("UIGridLayout", {
			CellSize = UDim2.new(1 / n, -8, 0, h),
			CellPadding = UDim2.fromOffset(10, 14),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
end

-- Reach pack: the exact metres it gives right now in a pill, and its value ribbon only while the pack really gives
-- more metres per Robux than the packs listed before it (rounding and the floors can break that for a while).
local function reachPill(frame: GuiObject, item: any, y: number, h: number, value: Frame?)
	local pill = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, y + h / 2),
		Size = UDim2.new(1, -16, 0, math.min(h, 32)),
		BackgroundColor3 = Ui.colors.ink,
		BackgroundTransparency = 0.45,
		Parent = frame,
	}, { Ui.corner(10) })
	local amount = text(pill, "", 10, 18, { Position = UDim2.fromOffset(6, 2), Size = UDim2.new(1, -12, 1, -4) })
	task.spawn(function()
		while frame.Parent do
			local d = State.data
			if d then
				local meters = Progress.reachPack(d, item)
				amount.Text = `+{NumberFormat.meters(meters)} Reach`
				if value then
					value.Visible = true
					for _, other in Shop.robux do
						if other == item then
							break
						elseif other.reach then
							local rate = Progress.reachPack(d, other) / (other.robux :: number)
							value.Visible = value.Visible and meters / item.robux > rate
						end
					end
				end
			end
			task.wait(0.5)
		end
	end)
end

local function card(parent: Instance, item: any, order: number, owned: boolean, onBuy: () -> ()): (string) -> ()
	local short = Ui.small()
	local frame = Ui.make("Frame", {
		BackgroundColor3 = Color3.fromHex(item.color):Lerp(NAVY, 0.3),
		LayoutOrder = order,
		Parent = parent,
	}, { Ui.corner(16) })
	local edge = Ui.stroke(Ui.colors.ink, 3)
	edge.Parent = frame
	Ui.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 160)),
		Parent = frame,
	})
	local lure = item.paidRandom and item.perk ~= nil
	-- short cards: the egg tile has smaller art, so its SEE THE ODDS button below is 44 px tall, not 34
	local artSize = if short and item.paidRandom and not lure then 46 else artPx()
	if lure then
		-- in the middle of the room right of the ODDS button
		art(frame, item, artSize, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 32, 0, 14) })
		Ui.button("ODDS", Ui.colors.blue, function()
			oddsPopup(item, frame)
		end, {
			Position = UDim2.fromOffset(8, 14 + (artSize - 44) / 2),
			Size = UDim2.fromOffset(56, 44), -- touch target
			Parent = frame,
		})
	else
		art(frame, item, artSize, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14) })
	end
	local y = 14 + artSize + 4
	local nameH = if short then 22 else 32
	text(frame, item.name, 12, 20, { Position = UDim2.fromOffset(6, y), Size = UDim2.new(1, -12, 0, nameH) })
	y += nameH + 2
	local value: Frame? = nil
	if item.tag then
		local t = tostring(item.tag):upper()
		value = ribbon(frame, t, t:find("BEST") ~= nil or t:find("GREAT") ~= nil or t:find("MOST") ~= nil)
	end
	if item.reach then
		reachPill(frame, item, y, cardHeight() - y - 62, value)
	elseif item.paidRandom and not lure then
		-- a paid random item shows its odds before any purchase: one tap, in place of the description. The tile
		-- is too narrow to print them readably on a phone.
		-- shortcut: only this grid tile has the button; a paid random item made hero or limited offer needs one too.
		Ui.button("SEE THE ODDS", Ui.colors.blue, function()
			oddsPopup(item, frame)
		end, {
			Position = UDim2.fromOffset(8, y),
			Size = UDim2.new(1, -16, 0, cardHeight() - y - 64),
			Parent = frame,
		})
	else
		text(frame, describe(item), 10, 15, {
			Position = UDim2.fromOffset(6, y),
			Size = UDim2.new(1, -12, 0, cardHeight() - y - 62), -- down to 4 px over the button
			TextColor3 = Color3.fromHex("#FFF6C8"),
		})
	end
	local featured = item.tag ~= nil and not owned
	if featured then
		prismEdge(edge)
	end
	local _, setDone = buyButton(item, nil, featured, onBuy, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.new(1, -20, 0, 48),
		Parent = frame,
	})
	if owned then
		setDone("OWNED")
	end
	Ui.hoverLift(frame)
	if lively() then
		Ui.shineSweep(frame, 3, order * 0.7, 16)
	end
	return setDone
end

-- The Starter Bundle: one wide card at the very top of the shop, the best first buy.
local function heroTile(parent: Instance, item: any, order: number, onBuy: () -> ())
	local tall = Ui.portrait()
	local h = if tall then 190 elseif Ui.small() then 124 else 150
	local frame = Ui.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.new(1, -10, 0, h),
		LayoutOrder = order,
		Parent = parent,
	}, { Ui.corner(18) })
	local edge = Ui.stroke(Ui.colors.ink, 5)
	edge.Parent = frame
	prismEdge(edge)
	Ui.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromHex(item.color), NAVY),
		Parent = frame,
	})
	Ui.make("Frame", { -- soft glow behind the art and the text
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(1, -12, 0.5, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.82,
		Parent = frame,
	}, { Ui.corner(14) })
	ribbon(frame, "BEST FIRST BUY", true)
	-- upright phone: art and text on top, the buy button full width under them; else the button sits at the right
	local artSize = if tall then 84 else h - 44
	local rowH = if tall then h - 78 else h
	art(frame, item, artSize, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0, rowH / 2 + 4) })
	local x = artSize + 26
	local w = UDim2.new(1, -(x + (if tall then 12 else 176)), 0, 0)
	local top = rowH / 2 + 4 - 40
	title(frame, item.name, {
		Position = UDim2.fromOffset(x, top),
		Size = w + UDim2.fromOffset(0, 32),
		ZIndex = 3,
	})
	text(frame, describe(item), 12, 18, {
		Position = UDim2.fromOffset(x, top + 34),
		Size = w + UDim2.fromOffset(0, 46),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = Color3.fromHex("#FFF6C8"),
		ZIndex = 3,
	})
	buyButton(item, nil, true, onBuy, {
		AnchorPoint = if tall then Vector2.new(0.5, 1) else Vector2.new(1, 0.5),
		Position = if tall then UDim2.new(0.5, 0, 1, -12) else UDim2.new(1, -14, 0.5, 4),
		Size = if tall then UDim2.new(1, -28, 0, 56) else UDim2.fromOffset(150, 64),
		ZIndex = 3,
		Parent = frame,
	})
	Ui.shineSweep(frame, 3, 0, 18)
end

local ShopPanel = {}

-- A lure is a product, not a pass, so Roblox would sell it twice: a paid perk counts as owned from the end of its
-- prompt, before the server's receipt has set the attribute.
local paidPerks: { [string]: boolean } = {}
MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, bought)
	for _, item in Shop.robux do
		if bought and userId == Players.LocalPlayer.UserId and item.perk and item.productId == productId then
			paidPerks[item.perk] = true
		end
	end
end)

-- Owned forever: as a pass, or as a perk (a first-hour sale or a lure).
local function owned(item: any): boolean
	local player, perk = Players.LocalPlayer, item.perk or item.attribute
	return player:GetAttribute(`Pass_{item.id}`) == true
		or (perk ~= nil and (player:GetAttribute(perk) == true or paidPerks[perk] == true))
end

-- One purchase path for the shop cards and the HUD cards. Only ever called from a player's click.
function ShopPanel.buy(item: any)
	if not allowed(item) then
		return -- never prompt a paid random item where it is restricted (or not checked yet)
	elseif owned(item) or (item.perk and State.data == nil) then -- no data yet: a perk may be owned already
		return
	elseif item.gamePassId and item.gamePassId ~= 0 then
		buyRemote:FireServer(item.id) -- analytics only: step 1 of the RobuxPurchase funnel (the server grants nothing)
		MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, item.gamePassId)
	elseif item.productId and item.productId ~= 0 then
		buyRemote:FireServer(item.id) -- analytics only: step 1 of the RobuxPurchase funnel (the server grants nothing)
		MarketplaceService:PromptProductPurchase(Players.LocalPlayer, item.productId)
	elseif RunService:IsStudio() then
		buyRemote:FireServer(item.id) -- Studio test grant (no pass or product created yet)
	end
end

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
ShopPanel.itemLeft = itemLeft -- the HUD's 2x Reach card shows the sale price while it runs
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

local TILE_H = 170
local TILES_Y = 92 -- tile tags (24 px pills) straddle the tile top, so keep them clear of the title (ends at 68)

-- One compact limited-offer tile (inside the banner); hides itself when its clock hits 0 (over, or bought).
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
	art(frame, item, 56, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14) })
	text(frame, item.name, 12, 20, { Position = UDim2.fromOffset(6, 72), Size = UDim2.new(1, -12, 0, 34) })
	local sale = item.was ~= nil
	ribbon(frame, if item.tag then tostring(item.tag):upper() else "LIMITED", sale)
	buyButton(item, if item.perk then "FOREVER" else nil, sale, function()
		if itemLeft(item.id) > 0 then
			ShopPanel.buy(item)
		end
	end, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -14, 0, 52),
		Parent = frame,
	})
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

-- Big night-sea banner: foam strip, string lights, orange title, clock, then the offer tiles.
local function offerBanner(parent: Instance, live: { any }, order: number)
	local cols = math.min(#live, if Ui.portrait() then 2 else 3)
	local rows = math.ceil(#live / cols)
	local frame = Ui.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.new(1, -10, 0, TILES_Y + rows * (TILE_H + 14) - 4),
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
	title(frame, "FIRST HOUR OFFERS", {
		Position = UDim2.fromOffset(14, 34),
		Size = UDim2.new(1, -124, 0, 34),
		ZIndex = 3,
	})
	local clockLabel = Ui.label("", { -- short text: "Ends in" did not fit beside the title on a phone
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 38),
		Size = UDim2.fromOffset(92, 26),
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
			CellSize = UDim2.new(1 / cols, -8, 0, TILE_H), -- spare width: an exact fit wraps the last tile
			CellPadding = UDim2.fromOffset(8, 14), -- 14: room for the second row's tag pills
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for i, item in live do
		offerTile(tiles, item, i)
	end
	Ui.shineSweep(frame, 4, 0, 18)
	task.spawn(function()
		while frame.Parent do
			local left = ShopPanel.offerLeft()
			if left <= 0 then
				frame.Visible = false
				return
			end
			clockLabel.Text = `⏰ {clock(left)}`
			task.wait(1)
		end
	end)
end

-- ---------------------------------------------------------------- Christmas Egg banner

local CHRISTMAS_GREEN, CHRISTMAS_GOLD = Color3.fromHex("#8CFF6A"), Color3.fromHex("#FFD23F")

-- Night sky, moon, hills, and snow lying on the top edge. In a CanvasGroup: it cuts everything to the round corners.
local function snowScene(frame: Frame, w: number, h: number)
	local scene = Ui.make("CanvasGroup", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 0,
		Parent = frame,
	}, {
		Ui.corner(18),
		Ui.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHex("#0C2A7A")),
				ColorSequenceKeypoint.new(0.6, Color3.fromHex("#1F6FD6")),
				ColorSequenceKeypoint.new(1, Color3.fromHex("#5FB4F5")),
			}),
		}),
	})
	local function ball(x: number, y: number, wide: number, tall: number, color: string, clear: number?, z: number?)
		Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(wide, tall),
			BackgroundColor3 = Color3.fromHex(color),
			BackgroundTransparency = clear or 0,
			ZIndex = z or 1,
			Parent = scene,
		}, { Ui.corner(999) })
	end
	ball(w * 0.55, h * 0.42, 130, 130, "#BFE4FF", 0.8) -- the moon and its halo
	ball(w * 0.55, h * 0.42, 92, 92, "#E8F6FF", 0.65)
	ball(w * 0.2, h + 10, w * 0.8, 110, "#CBE6FF", 0.35)
	ball(w * 0.8, h + 14, w * 0.9, 130, "#EAF6FF", 0.4)
	local rng = Random.new(25) -- the same sky every time
	for _ = 1, 26 do
		local px = rng:NextInteger(2, 5)
		ball(rng:NextNumber(0, w), rng:NextNumber(26, h * 0.85), px, px, "#FFFFFF", rng:NextNumber(0.1, 0.5))
	end
	Ui.make(
		"Frame",
		{ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, 10), ZIndex = 2, Parent = scene }
	)
	local x = 0
	while x < w do
		local lump = rng:NextInteger(26, 54)
		ball(x + lump / 2, 8, lump + 10, rng:NextInteger(16, 26), "#FFFFFF", 0, 2)
		x += lump
	end
	-- holly in the corner
	for _, leaf in { { 20, 22, 24 }, { 42, 22, -24 } } do
		Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(leaf[1], leaf[2]),
			Size = UDim2.fromOffset(28, 14),
			Rotation = leaf[3],
			BackgroundColor3 = Color3.fromHex("#1E9E4A"),
			ZIndex = 3,
			Parent = scene,
		}, { Ui.corner(7), Ui.stroke(Ui.colors.ink, 2) })
	end
	for _, at in { { 26, 26 }, { 36, 26 }, { 31, 18 } } do
		Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(at[1], at[2]),
			Size = UDim2.fromOffset(11, 11),
			BackgroundColor3 = Color3.fromHex("#F0353F"),
			ZIndex = 4,
			Parent = scene,
		}, { Ui.corner(999), Ui.stroke(Ui.colors.ink, 2) })
	end
end

-- One animal: its coins on the top edge, its chance in the bottom corner. rank 1..6, weakest first.
local function eggAnimal(parent: Instance, e: any, rank: number, px: number, props: { [string]: any })
	local best, rare = rank == #Christmas.egg.animals, e.chance < 5
	local tile = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
		Parent = parent,
	}, { Ui.corner(12) })
	for k, v in props do
		(tile :: any)[k] = v
	end
	local edge = Ui.stroke(Ui.colors.ink, if best then 4 else 3)
	edge.Parent = tile
	Ui.make("UIGradient", {
		Rotation = 90,
		Color = if best
			then RAINBOW
			else ColorSequence.new(
				Color3.fromHex("#3E8DF2"),
				Color3.fromHex(if rare then "#7A3DF0" else "#123B9C")
			),
		Parent = tile,
	})
	if best then
		prismEdge(edge)
	end
	AnimalPreview(tile, { species = e.species, size = "Normal", mutation = "None" }, { Size = UDim2.fromScale(1, 1) })
	local coins = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(1, 0, 0, px + 7),
		BackgroundColor3 = Ui.colors.ink,
		BackgroundTransparency = 0.15,
		ZIndex = 4,
		Parent = tile,
	}, { Ui.corner(8) })
	text(coins, `{bigPercent(e.percent)}`, 11, px, {
		Size = UDim2.fromScale(1, 1),
		TextColor3 = CHRISTMAS_GREEN,
	})
	local big = math.round(px * (if rare then 1.6 else 1.3))
	text(tile, `{e.chance}%`, 11, big, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -1),
		Size = UDim2.new(1, -6, 0, big + 2),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = if rare then CHRISTMAS_GOLD else Color3.new(1, 1, 1),
		ZIndex = 5,
	})
end

-- The banner: egg, title, clock, the six animals from weak to strong, and the packs. Laid out in pixels from the
-- width the panel gets (Ui.panel). Upright phones stack it: two rows of animals, two rows of packs.
local function christmasBanner(parent: Instance, packs: { any }, order: number)
	local view = screen.AbsoluteSize
	local share = if Ui.small() then 0.78 elseif Ui.portrait() then 0.96 else 0.55
	local w = math.clamp(view.X * share, 300, 720) - 38 -- the panel's margins and the list's scroll bar
	local tall = w < 440
	local roomy = w >= 600
	local animals = Christmas.egg.animals

	local eggW = if tall then 92 elseif roomy then 150 else 100
	local x = eggW + 14 -- everything right of the egg
	local titleH = if roomy then 42 else 30
	local px = if roomy then 16 elseif tall then 15 else 12 -- the coins text on a tile

	-- the animals: {x, bottom, width, height}
	local spots: { { number } } = {}
	local bottom: number
	if tall then
		local cell = (w - 20 - 2 * 8) / 3
		for i = 1, #animals do
			local row = (i - 1) // 3
			local high = if row == 0 then 66 + i * 4 else 72 + i * 5
			spots[i] = { 10 + (i - 1) % 3 * (cell + 8), if row == 0 then 244 else 368, cell, high }
		end
		bottom = 368
	else
		local room = w - x - 10 - 5 * (#animals - 1)
		local parts, sum = { 11, 12, 13.5, 15.5, 18, 22 }, 92
		local top = 22 + titleH + 20 + (px + 7) / 2 + 2
		bottom = top + room * 22 / sum * 1.05
		local at = x
		for i = 1, #animals do
			local wide = room * parts[i] / sum
			spots[i] = { at, bottom, wide, wide * 1.05 }
			at += wide + 5
		end
	end

	local cols = if tall then math.min(2, #packs) else #packs
	local packH = if roomy or tall then 60 else 52
	local packGap = 24 -- over each row: room for the struck old price
	local rows = math.ceil(#packs / cols)
	local h = math.ceil(bottom + rows * (packH + packGap) + 10)
	local frame = Ui.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -10, 0, h),
		LayoutOrder = order,
		Parent = parent,
	}, { Ui.corner(18), Ui.stroke(Ui.colors.ink, 4) })
	snowScene(frame, w, h)

	-- the egg, ODDS under it (upright phone: beside it, under the clock)
	local function openOdds()
		christmasOdds(frame)
	end
	ChristmasEggView({
		ZIndex = 3,
		Parent = frame,
		Position = UDim2.fromOffset(6, 26),
		Size = UDim2.fromOffset(eggW, if tall then 104 else bottom - 26 - 50),
	})
	Ui.button("ODDS", Ui.colors.blue, openOdds, {
		AnchorPoint = Vector2.new(0, 1),
		Position = if tall then UDim2.fromOffset(x, 128) else UDim2.fromOffset(12, bottom),
		Size = UDim2.fromOffset(if tall then 104 else eggW - 12, 44), -- touch target
		ZIndex = 4,
		Parent = frame,
	})
	local clockW = if roomy then 170 else 122
	title(frame, "CHRISTMAS EGG", {
		Position = UDim2.fromOffset(x, 24),
		Size = UDim2.fromOffset(w - x - (if tall then 10 else clockW + 16), titleH),
		ZIndex = 3,
	})
	local clockLabel = text(frame, "", 11, if roomy then 20 else 15, {
		AnchorPoint = Vector2.new(if tall then 0 else 1, 0),
		Position = if tall then UDim2.fromOffset(x, 58) else UDim2.fromOffset(w - 10, 24 + (titleH - 22) / 2),
		Size = UDim2.fromOffset(if tall then w - x - 10 else clockW, 22),
		TextXAlignment = if tall then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right,
		ZIndex = 3,
	})
	-- what the two numbers on every animal mean
	text(
		frame,
		`<font color="#{CHRISTMAS_GREEN:ToHex()}">Top: % of your best fish's coins</font>   Bottom: chance`,
		11,
		if roomy then 16 else 13,
		{
			RichText = true,
			Position = if tall then UDim2.fromOffset(8, 136) else UDim2.fromOffset(x, 23 + titleH),
			Size = UDim2.fromOffset(w - (if tall then 16 else x + 8), 17),
			TextXAlignment = if tall then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
			ZIndex = 3,
		}
	)

	for i, e in animals do
		local s = spots[i]
		eggAnimal(frame, e, i, px, { Position = UDim2.fromOffset(s[1], s[2]), Size = UDim2.fromOffset(s[3], s[4]) })
	end

	-- packs, the biggest first
	local single = Progress.shopItem.christmasEggs1.robux :: number
	local packW = (w - 20 - (cols - 1) * 10) / cols
	for i, item in packs do
		local count = item.grants.christmasEggs :: number
		local alone = count * single -- what the same eggs cost one by one
		local button = buyButton(
			{ robux = item.robux, was = if alone > item.robux then alone else nil, wasAbove = true },
			`{count} EGG{if count == 1 then "" else "S"}`,
			i == 1 and count > 1,
			function()
				ShopPanel.buy(item)
			end,
			{
				Position = UDim2.fromOffset(
					10 + (i - 1) % cols * (packW + 10),
					bottom + packGap + (i - 1) // cols * (packH + packGap)
				),
				Size = UDim2.fromOffset(packW, packH),
				ZIndex = 3,
				Parent = frame,
			}
		)
		-- the pack's picture sits on the corner, clear of the price and the struck old price
		local side = math.min(packW * 0.26, 54)
		local label = Ui.make("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(0, -2),
			Size = UDim2.fromOffset(side, side),
			BackgroundTransparency = 1,
			ZIndex = 5,
			Parent = button,
		})
		label.Visible = LureTile.picture(label, item.id)
	end

	task.spawn(function()
		while frame.Parent do
			local left = math.floor(Christmas.endsAt - workspace:GetServerTimeNow())
			if not allowed(packs[1]) then
				frame.Visible = false -- the sale is over
				return
			end
			local days, hours, minutes = left // 86400, left % 86400 // 3600, left % 3600 // 60
			clockLabel.Text = if days > 0
				then `⏰ Ends in {days}d {hours}h`
				elseif hours > 0 then `⏰ Ends in {hours}h {minutes}m`
				else `⏰ Ends in {minutes}m {left % 60}s`
			task.wait(1)
		end
	end)
end

-- id 0 = pass or product not created yet: hidden on a live server, a free test grant in Studio
local function listed(item: any): boolean
	local id = item.gamePassId or item.productId
	return allowed(item) and (RunService:IsStudio() or (id ~= nil and id ~= 0))
end

-- Which section a Robux item belongs in, read from what it grants (no item ids here: the list changes often).
local function kindOf(item: any): string
	if item.reach then
		return "reach"
	elseif item.perk then
		return "lures"
	end
	local n = 0
	for key in item.grants do
		n += 1
		if string.find(string.lower(key), "egg") then
			return "eggs"
		end
	end
	if string.find(string.lower(item.name), "egg") then
		return "eggs"
	elseif item.grants.superCast then
		return "casts"
	end
	return if n > 1 then "bundles" else "boosts"
end

local SECTIONS = {
	{ kind = "bundles", title = "🎁 BUNDLES" },
	{ kind = "lures", title = "🎣 LURES", note = "Lures are permanent!" },
	{
		kind = "reach",
		title = "🎯 REACH PACKS",
		note = "Packs grow with your Reach: the number shown is what you get now.",
	},
	{ kind = "boosts", title = "⚡ BOOSTS" },
	{ kind = "casts", title = "🌟 SUPER LUCKY CASTS" },
	{ kind = "eggs", title = "🥚 EGGS" },
}

-- A card in `grid` that turns to OWNED once the item is owned forever.
local function ownable(parent: Frame, item: any, i: number)
	local setDone = card(parent, item, i, owned(item), function()
		ShopPanel.buy(item)
	end)
	if not owned(item) then
		local watch: RBXScriptConnection
		watch = Players.LocalPlayer.AttributeChanged:Connect(function()
			if owned(item) then
				watch:Disconnect()
				setDone("OWNED")
			end
		end)
		parent.Destroying:Once(function()
			watch:Disconnect()
		end)
	end
end

function ShopPanel.open()
	local _, content = Ui.panel(screen, "🛒 SHOP", nil, Ui.colors.orange)
	local list = Ui.list(content, 8)
	-- the hero's tag pill stands 12 px over its top edge
	Ui.make("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 6), Parent = list })

	local packs = {}
	for _, item in Shop.robux do
		if item.section == "christmasEgg" and listed(item) then
			table.insert(packs, item)
		end
	end
	if #packs > 0 then
		table.sort(packs, function(a, b)
			return a.grants.christmasEggs > b.grants.christmasEggs
		end)
		christmasBanner(list, packs, -1)
	end

	-- Starter Bundle next: the wide hero card
	local hero: any = nil
	for _, item in Shop.robux do
		if not item.limited and listed(item) and string.find(string.lower(item.name), "starter") then
			hero = item
			break
		end
	end
	if hero then
		heroTile(list, hero, 0, function()
			ShopPanel.buy(hero)
		end)
	end

	local live, onSale = {}, {}
	for _, o in Shop.offers do
		local offer = Progress.shopItem[o.itemId]
		if offer and itemLeft(o.itemId) > 0 then
			table.insert(live, offer)
			if offer.perk then
				onSale[offer.perk] = true
			end
		end
	end
	if #live > 0 then
		offerBanner(list, live, 1)
	end

	local byKind: { [string]: { any } } = {}
	for _, item in Shop.robux do
		-- limited offers and the Christmas Egg have their banners; the hero has its own card
		if not item.limited and item.section ~= "christmasEgg" and item ~= hero and listed(item) then
			local kind = kindOf(item)
			byKind[kind] = byKind[kind] or {}
			table.insert(byKind[kind], item)
		end
	end
	local order = 10
	for _, s in SECTIONS do
		local items = byKind[s.kind]
		if items then
			section(list, s.title, order)
			local g = grid(list, #items, order + 1)
			for i, item in items do
				ownable(g, item, i)
			end
			if s.note then
				text(list, s.note, 12, 18, {
					Size = UDim2.new(1, -10, 0, 24),
					TextColor3 = Ui.colors.money,
					LayoutOrder = order + 2,
				})
			end
			order += 3
		end
	end

	local passes = {}
	for _, item in Shop.passes do
		-- a perk on sale in the banner is not listed again here at its full price
		if not item.limited and listed(item) and not (item.attribute and onSale[item.attribute]) then
			table.insert(passes, item)
		end
	end
	if #passes > 0 then
		section(list, "♾️ FOREVER PASSES", order)
		local g = grid(list, #passes, order + 1)
		for i, item in passes do
			ownable(g, item, i)
		end
	end
end

return ShopPanel
