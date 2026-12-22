--!strict
-- Collection Index. Tabs pick the variant (Normal, Shiny, Prismatic). Left: one block per ocean region, its
-- 8 animals as cards in their rarity color (black silhouette and "???" until caught) over a progress bar.
-- Right: the selected animal, big, and the region's completion reward with its claim button. Undiscovered
-- Secrets never show their silhouette. Under the regions of the Normal tab: the six animals of the paid Christmas Egg, in
-- a block of their own that counts for no total, luck or reward.
-- While fishing: a small INDEX button opens a compact view at the left edge (IndexPanel.side) with the Normal cards of
-- the region in view. DiveScene moves it with the region and hides it for a catch.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Christmas = require(ReplicatedStorage.Shared.Config.Christmas)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Species = require(ReplicatedStorage.Shared.Config.Species)
local Genetics = require(ReplicatedStorage.Shared.Util.Genetics)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local AnimalPreview = require(script.Parent.AnimalPreview)
local EggModel = require(script.Parent.EggModel)
local ChristmasEggView = require(script.Parent.ChristmasEggView)

local claimAchievement = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ClaimAchievement") :: RemoteEvent

local TABS = {
	{ id = "None", label = "Normal", icon = "🌊", color = Color3.fromHex("#E05CFF") },
	{ id = "Shiny", label = "Shiny", icon = "✨", color = Color3.fromHex("#FFB52E") },
	{ id = "Prismatic", label = "Prismatic", icon = "🌈", color = Color3.fromHex("#5C8DFF") },
}

local screen = Ui.screen("IndexPanel", 5)
local openContent: Frame? = nil
local variant = "None"
local selected = "" -- species id shown on the right
local lastSig = ""
local scrollY = 0
local rightColumn: Frame? = nil
local outlines: { [string]: { stroke: UIStroke, color: Color3 } } = {} -- species id -> its card outline
local drawing = 0 -- a newer render stops an older one that is still building

local byRegion: { [string]: { any } } = {}
for _, egg in AnimalStats.eggs do
	local list = {}
	for _, s in Species do
		if egg.species[s.id] then
			table.insert(list, s)
		end
	end
	table.sort(list, function(a, b)
		return AnimalStats.rarity[a.rarity].order < AnimalStats.rarity[b.rarity].order
	end)
	byRegion[egg.id] = list
end
local XMAS = { id = "ChristmasEgg", name = "Christmas Egg", color = "#FF6A70", water = "#2F6FE0", deep = "#0C2A7A" }
local eggAnimals: { [string]: any } = {} -- species id -> { chance, percent } (Config/Christmas.egg)
byRegion[XMAS.id] = {}
for _, e in Christmas.egg.animals do
	eggAnimals[e.species] = e
	table.insert(byRegion[XMAS.id], AnimalStats.species[e.species])
end
selected = byRegion[AnimalStats.eggs[1].id][1].id

-- Cards are too narrow on a phone for Ui.label's 14 px floor: the text got cut off.
local function label(text: string, props: { [string]: any }): TextLabel
	local l = Ui.label(text, props);
	(l:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 10
	return l
end

local function found(data: any, id: string, v: string): boolean
	return data.discovered[AnimalStats.discoveryKey(id, v)] == true
end

local function foundOf(data: any, egg: any, v: string): number
	local n = 0
	for _, s in byRegion[egg.id] do
		n += if found(data, s.id, v) then 1 else 0
	end
	return n
end

local function pct(x: number): string
	return (string.format("%.1f", x * 100):gsub("%.0$", ""))
end

-- Rarity-colored card face: lighter at the top, like a lit button.
local function face(color: Color3): Instance
	return Ui.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.35), color:Lerp(Ui.colors.ink, 0.15)),
	})
end

local function animalView(parent: Instance, s: any, has: boolean, v: string, props: { [string]: any })
	if s.rarity == "Secret" and not has then
		props.TextColor3 = Ui.colors.ink
		props.Parent = parent
		label("?", props)
		return
	end
	local vp = AnimalPreview(
		parent,
		{ species = s.id, size = "Normal", mutation = "None", shine = if v == "None" then nil else v },
		props
	)
	vp.CurrentCamera.FieldOfView = 29 -- closer than the default: the cards are small
	if not has then
		vp.Ambient, vp.LightColor = Color3.new(), Color3.new() -- no light at all = a black silhouette
		vp.ImageColor3 = Color3.new()
	end
end

local render: (force: boolean?) -> ()
local details: (parent: Instance, data: any) -> ()

-- Redrawing the whole Index rebuilds every model in view (a visible flash), so a click only swaps what changed.
local function pick(id: string)
	if id == selected then
		return
	end
	selected = id
	for other, o in outlines do
		o.stroke.Color = if other == id then Color3.new(1, 1, 1) else o.color
	end
	if rightColumn and State.data then
		rightColumn:ClearAllChildren()
		details(rightColumn, State.data)
	end
end

-- compact: the view while fishing. Only to look at (no click, no coins), always Normal, words sized for a tiny card.
local function card(parent: Instance, data: any, s: any, order: number, compact: boolean?)
	local v = if compact then "None" else variant
	local color = Color3.fromHex(AnimalStats.rarity[s.rarity].color)
	local has = found(data, s.id, v)
	local on = s.id == selected and not compact
	local b = Ui.button("", Color3.new(1, 1, 1), function()
		pick(s.id)
	end, { LayoutOrder = order, Interactable = not compact, AutoButtonColor = not compact, Parent = parent })
	for _, c in b:GetChildren() do -- the plain button shine and padding make way for the rarity face
		if c:IsA("UIGradient") or c:IsA("UIPadding") then
			c:Destroy()
		end
	end
	face(color).Parent = b
	for _, c in b:GetChildren() do
		if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
			local rest = color:Lerp(Ui.colors.ink, 0.55)
			c.Color = if on then Color3.new(1, 1, 1) else rest
			c.Thickness = if compact then 2 else 4
			if not compact then
				outlines[s.id] = { stroke = c, color = rest }
			end
		end
	end
	animalView(b, s, has, v, { Position = UDim2.fromScale(0, 0.12), Size = UDim2.fromScale(1, 0.72), ZIndex = 2 })
	label(if has then s.name else "???", {
		Position = UDim2.fromScale(0.04, 0.03),
		Size = UDim2.fromScale(0.92, if compact then 0.4 elseif Ui.small() then 0.3 else 0.22), -- phone: two lines at 10 px
		ZIndex = 3,
		Parent = b,
	})
	if has and not compact then
		local chip = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.69),
			Size = UDim2.fromScale(0.76, 0.2),
			BackgroundColor3 = Ui.colors.ink,
			BackgroundTransparency = 0.45,
			ZIndex = 3,
			Parent = b,
		}, { Ui.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
		-- an egg animal's coins depend on when it hatched: its share of your best fish is the same for all
		local coins = if eggAnimals[s.id]
			then `{eggAnimals[s.id].percent}%`
			else `+{NumberFormat.short(AnimalStats.indexIncome(data, s.id, v))}/s`
		label(coins, {
			Size = UDim2.fromScale(1, 1),
			TextColor3 = Ui.colors.money,
			ZIndex = 3,
			Parent = chip,
		})
	end
	label(s.rarity, {
		Position = UDim2.fromScale(0.04, if compact then 0.71 else 0.81),
		Size = UDim2.fromScale(0.92, if compact then 0.27 else 0.17),
		ZIndex = 3,
		Parent = b,
	})
end

-- How much of a region is found: fills up, green when complete.
local function countBar(n: number, of: number, props: { [string]: any }): Frame
	props.BackgroundColor3 = Ui.colors.ink
	local bar = Ui.make("Frame", props, { Ui.corner(9), Ui.stroke(Ui.colors.ink, 3) })
	if n > 0 then
		Ui.make("Frame", {
			Size = UDim2.fromScale(n / of, 1),
			BackgroundColor3 = if n == of then Ui.colors.good else Color3.fromHex("#B6F23A"),
			Parent = bar,
		}, { Ui.corner(9), Ui.shine() })
	end
	return bar
end

-- One region: tall egg card on the left, 4 x 2 animal cards, progress bar with its reward under them.
-- Returns the block and the grid its cards go in (render adds them, a few per frame).
local function regionBlock(list: Instance, data: any, egg: any, y: number): (Frame, Frame)
	local small = Ui.small()
	local cardH = if small then 84 else 112
	local color = Color3.fromHex(egg.color)
	local n, of = foundOf(data, egg, variant), #byRegion[egg.id]
	local block = Ui.make("Frame", {
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, -14, 0, cardH * 2 + 8 + 44),
		BackgroundTransparency = 1,
		Parent = list,
	})
	local side = Ui.make("Frame", {
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(0.19, -8, 1, -8),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = block,
	}, {
		Ui.corner(12),
		Ui.stroke(if n == of then Ui.colors.accent else Color3.new(1, 1, 1), 4),
		Ui.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.fromHex(egg.water), Color3.fromHex(egg.deep)),
		}),
	})
	label(egg.name, {
		Position = UDim2.fromScale(0.05, 0.03),
		Size = UDim2.fromScale(0.9, 0.22),
		TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.4),
		TextWrapped = true,
		ZIndex = 2,
		Parent = side,
	})
	local picture: { [string]: any } = {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.95, 0.48),
		Parent = side,
	}
	if egg == XMAS then
		ChristmasEggView(picture)
	else
		picture.species = byRegion[egg.id][1].id -- the egg of the first animal of the region
		EggModel.new(color, picture)
	end
	label(`({math.floor(n / of * 100)}%)`, {
		Position = UDim2.fromScale(0.05, 0.8),
		Size = UDim2.fromScale(0.9, 0.15),
		ZIndex = 2,
		Parent = side,
	})
	local grid = Ui.make("Frame", {
		Position = UDim2.fromScale(0.19, 0),
		Size = UDim2.new(0.81, 0, 0, cardH * 2 + 8),
		BackgroundTransparency = 1,
		Parent = block,
	}, {
		Ui.make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 4) }),
		Ui.make("UIGridLayout", {
			CellSize = UDim2.new(0.25, -9, 0, cardH - 6),
			CellPadding = UDim2.fromOffset(9, 9),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local bar = countBar(n, of, {
		Position = UDim2.new(0.19, 6, 1, -36),
		Size = UDim2.new(0.81, -30, 0, 30),
		Parent = block,
	})
	label(`{n}/{of}`, { Size = UDim2.fromScale(0.5, 1), ZIndex = 2, Parent = bar })
	local reward = AnimalStats.achievement[`region_{egg.id}`]
	if variant == "None" and reward then -- completion counts Normal variants
		label(`+{pct(reward.luck)}% LUCK FOREVER`, {
			Position = UDim2.fromScale(0.5, 0.1),
			Size = UDim2.new(0.5, -30, 0.8, 0),
			TextColor3 = Ui.colors.muted,
			ZIndex = 2,
			Parent = bar,
		})
		local gift = Ui.icon("gift", 40)
		gift.Position = UDim2.new(1, -4, 0.5, -2)
		gift.ZIndex = 3
		gift.Parent = bar
	end
	return block, grid
end

-- Right column: the selected animal, then its region's reward.
function details(parent: Instance, data: any)
	local small = Ui.small()
	-- landscape phones under 400 px tall: the column is ~185 px, so fewer, merged lines
	local tiny = workspace.CurrentCamera.ViewportSize.Y < 400
	local split = if small then 0.47 else 0.56
	local s = AnimalStats.species[selected]
	local egg = AnimalStats.speciesRegion[selected]
	local rarity = AnimalStats.rarity[s.rarity]
	local color = Color3.fromHex(rarity.color)
	local has = found(data, s.id, variant)
	local top = Ui.make("Frame", {
		Size = UDim2.new(1, 0, split, -4),
		BackgroundColor3 = Ui.colors.ink,
		BackgroundTransparency = 0.3,
		Parent = parent,
	}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 3) })
	local frame = Ui.make("Frame", {
		Position = UDim2.fromScale(0.05, 0.04),
		Size = UDim2.fromScale(0.9, if tiny then 0.56 elseif small then 0.41 else 0.58),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = top,
	}, { Ui.corner(14), Ui.stroke(color:Lerp(Ui.colors.ink, 0.4), 4), face(color) })
	animalView(frame, s, has, variant, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	label(if has then s.name else "???", {
		Position = UDim2.fromScale(0.04, if tiny then 0.62 elseif small then 0.48 else 0.64),
		Size = UDim2.fromScale(0.92, if tiny then 0.18 elseif small then 0.17 else 0.12),
		Parent = top,
	})
	local fromEgg = eggAnimals[s.id]
	if fromEgg then -- no region, no luck, no reward: the chance is the egg's own
		label(`{XMAS.name}  {fromEgg.chance}%`, {
			Position = UDim2.fromScale(0.04, if tiny then 0.8 elseif small then 0.65 else 0.765),
			Size = UDim2.fromScale(0.92, if tiny then 0.17 elseif small then 0.16 else 0.1),
			TextColor3 = color,
			Parent = top,
		})
		if not tiny then
			label(`{fromEgg.percent}% of your best fish's coins`, {
				Position = UDim2.fromScale(0.04, if small then 0.81 else 0.87),
				Size = UDim2.fromScale(0.92, if small then 0.16 else 0.09),
				TextColor3 = Ui.colors.money,
				Parent = top,
			})
		end
		return
	end
	-- your real share of catches in this region at 1x luck: fish missing from the index are more common (indexBoost)
	local entries, weights = Genetics.indexBoost(
		egg.species,
		AnimalStats.speciesRarity,
		Genetics.rarityEntries(Rarities, egg.rarityWeights, 1, nil),
		AnimalStats.foundIn(data, egg),
		Economy.fishing.indexBoost
	)
	-- a tier can hold several species; each gets its share of the tier by its own weight
	local same, chance = 0, 0
	for id, w in weights do
		same += if AnimalStats.speciesRarity[id] == s.rarity then w else 0
	end
	for _, c in Genetics.chances(entries) do
		if c.id == s.rarity then
			chance = c.chance * weights[s.id] / same * 100
		end
	end
	local boost = if weights[s.id] > egg.species[s.id] then "  BOOSTED" else ""
	label(`{s.rarity}  {string.format(if chance < 1 then "%.2g" else "%.1f", chance)}%{boost}`, {
		Position = UDim2.fromScale(0.04, if tiny then 0.8 elseif small then 0.65 else 0.765),
		Size = UDim2.fromScale(0.92, if tiny then 0.17 elseif small then 0.16 else 0.1),
		TextColor3 = color,
		Parent = top,
	})
	if not tiny then
		label(
			if has then `Your best: +{NumberFormat.short(AnimalStats.indexIncome(data, s.id, variant))}/s` else egg.name,
			{
				Position = UDim2.fromScale(0.04, if small then 0.81 else 0.87),
				Size = UDim2.fromScale(0.92, if small then 0.16 else 0.09),
				TextColor3 = if has then Ui.colors.money else Ui.colors.muted,
				Parent = top,
			}
		)
	end

	local reward = AnimalStats.achievement[`region_{egg.id}`]
	if reward == nil then -- a region without a completion achievement (yet) has no reward box
		return
	end
	local box = Ui.make("Frame", {
		Position = UDim2.new(0, 0, split, 4),
		Size = UDim2.new(1, 0, 1 - split, -4),
		BackgroundColor3 = Ui.colors.ink,
		BackgroundTransparency = 0.3,
		Parent = parent,
	}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 3) })
	local gift = Ui.icon("gift", if small then 36 else 60)
	gift.Position = UDim2.fromScale(0.18, 0.2)
	gift.Parent = box
	label(if small then egg.name else `{egg.name} Reward`, {
		Position = UDim2.fromScale(0.36, 0.05),
		Size = UDim2.fromScale(0.61, 0.17),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = box,
	})
	local coins = `+{NumberFormat.short(Progress.rewardCoins(data, reward))} coins`
	if tiny then -- one line, so the 44 px button below has room
		label(`{coins}  •  +{pct(reward.luck)}% luck`, {
			Position = UDim2.fromScale(0.36, 0.24),
			Size = UDim2.fromScale(0.61, 0.2),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.colors.accent,
			Parent = box,
		})
	else
		label(coins, {
			Position = UDim2.fromScale(0.36, 0.22),
			Size = UDim2.fromScale(0.61, 0.13),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.colors.money,
			Parent = box,
		})
		label(`+{pct(reward.luck)}% LUCK FOREVER`, {
			Position = UDim2.fromScale(0.03, if small then 0.36 else 0.42),
			Size = UDim2.fromScale(0.94, 0.16),
			TextColor3 = Ui.colors.accent,
			Parent = box,
		})
	end
	local claimed = data.achievements[reward.id] ~= nil
	local ready = Progress.achievementClaimable(data, reward)
	local claim = Ui.button(
		if claimed then "CLAIMED" elseif ready then "CLAIM" else "LOCKED",
		if ready then Ui.colors.good else Color3.fromHex("#6E7488"),
		function()
			if ready then
				Sfx.play("quest_done")
				claimAchievement:FireServer(reward.id)
			end
		end,
		{
			Position = if small then UDim2.new(0.05, 0, 1, -48) else UDim2.fromScale(0.05, 0.64),
			Size = if small then UDim2.new(0.9, 0, 0, 44) else UDim2.fromScale(0.9, 0.31),
			Parent = box,
		}
	)
	claim.Active, claim.AutoButtonColor = ready, ready
	claim.TextTransparency = if ready then 0 else 0.25
end

function render(force: boolean?)
	local content = openContent
	local data = State.data
	if content == nil or data == nil then
		return
	end
	local claims = 0
	for _ in data.achievements do
		claims += 1
	end
	local eggFound = 0 -- not in discoveries()
	for id in eggAnimals do
		eggFound += if data.discovered[AnimalStats.discoveryKey(id, "None")] then 1 else 0
	end
	local sig = `{variant}|{AnimalStats.discoveries(data)}|{eggFound}|{claims}`
	if not force and (sig == lastSig or Ui.scrolling(content, render)) then
		return
	end
	lastSig = sig
	drawing += 1
	local mine = drawing
	content:ClearAllChildren()
	table.clear(outlines)

	local small = Ui.small()
	local total, have = AnimalStats.indexTotal(), AnimalStats.discoveries(data)
	local luck = pct(AnimalStats.collectionLuck(data) - 1)

	-- variant tabs and the total luck from collecting. Phone: they share the left column, so the right one
	-- gets the full height for its CLAIM button; the pill also shows the unlocked count (no bottom bar).
	local tabW = if small then 0.16 else 0.2
	for i, t in TABS do
		local on = t.id == variant
		Ui.button(
			if small then t.label else `{t.icon} {t.label}`,
			if on then t.color else Color3.fromHex("#6E7488"),
			function()
				if t.id ~= "None" and eggAnimals[selected] then
					selected = byRegion[AnimalStats.eggs[1].id][1].id -- the egg animals have only the Normal tab
				end
				variant = t.id -- same layout per variant: the scroll stays on the region you were looking at
				render(true)
			end,
			{
				Position = UDim2.new((i - 1) * tabW, 2, 0, 2),
				Size = UDim2.new(tabW, -10, 0, 46),
				Parent = content,
			}
		)
	end
	local boost = Ui.make("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = if small then UDim2.new(0.73, -6, 0, 2) else UDim2.new(1, -2, 0, 2),
		Size = UDim2.new(if small then 0.24 else 0.34, 0, 0, 46),
		BackgroundColor3 = Color3.fromHex("#6E7488"),
		Parent = content,
	}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 3), Ui.shine() })
	local clover = Ui.icon("luck", 48)
	clover.Position = UDim2.new(0, 22, 0.5, 0)
	clover.Parent = boost
	label(if small then `{have}/{total}\n+{luck}% LUCK` else `INDEX LUCK +{luck}%`, {
		Position = UDim2.fromOffset(48, 7),
		Size = UDim2.new(1, -56, 1, -14),
		Parent = boost,
	})

	local right = Ui.make("Frame", {
		Position = UDim2.new(0.73, 4, 0, if small then 2 else 58),
		Size = UDim2.new(0.27, -6, 1, if small then -4 else -60),
		BackgroundTransparency = 1,
		Parent = content,
	})
	rightColumn = right
	details(right, data)

	-- bottom: everything unlocked, all variants
	local bottom = Ui.make("Frame", {
		Position = UDim2.new(0, 2, 1, -46),
		Size = UDim2.new(0.73, -8, 0, 44),
		BackgroundColor3 = Ui.colors.ink,
		Visible = not small,
		Parent = content,
	}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 3) })
	Ui.make("Frame", {
		Size = UDim2.fromScale(math.max(0.06, have / total), 1),
		BackgroundColor3 = Color3.fromHex("#B6F23A"),
		Parent = bottom,
	}, { Ui.corner(12), Ui.shine() })
	local book = Ui.icon("index", 50)
	book.Position = UDim2.new(0, 30, 0.5, 0)
	book.ZIndex = 2
	book.Parent = bottom
	label(`Unlocked: {have}/{total}`, {
		Position = UDim2.fromScale(0.1, 0.12),
		Size = UDim2.fromScale(0.8, 0.76),
		ZIndex = 2,
		Parent = bottom,
	})

	local holder = Ui.make("Frame", {
		Position = UDim2.fromOffset(2, 58),
		Size = UDim2.new(0.73, -8, 1, if small then -60 else -112),
		BackgroundColor3 = Ui.colors.ink,
		BackgroundTransparency = 0.3,
		Parent = content,
	}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 3) })
	local blockH = (if small then 84 else 112) * 2 + 8 + 44
	local blocks = table.clone(AnimalStats.eggs) :: { any }
	if variant == "None" then
		table.insert(blocks, XMAS)
	end
	local list = Ui.make("ScrollingFrame", {
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(1, -10, 1, -12),
		BackgroundTransparency = 1,
		CanvasSize = UDim2.fromOffset(0, #blocks * (blockH + 14)),
		ScrollBarThickness = 8,
		Parent = holder,
	})
	list.CanvasPosition = Vector2.new(0, scrollY)
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		scrollY = list.CanvasPosition.Y
		content:SetAttribute("ListScrolledAt", os.clock()) -- Ui.scrolling holds a rebuild while the player drags
	end)
	-- 128 animal models are too many for a phone at once: a region is built only when it scrolls near the view (what
	-- is in view first, then one block below and above), two cards per frame, and goes again more than two blocks away
	local built: { [number]: { frame: Frame, grid: Frame, cards: number } } = {}
	task.spawn(function()
		while drawing == mine and list.Parent ~= nil do
			local y, step = list.CanvasPosition.Y, blockH + 14
			local first, last = y // step + 1, (y + list.AbsoluteSize.Y) // step + 1 -- in view
			for i, b in built do
				local at = GuiService.SelectedObject -- a gamepad must not lose its place
				if (i < first - 2 or i > last + 2) and not (at and at:IsDescendantOf(b.frame)) then
					b.frame:Destroy()
					built[i] = nil
					for _, s in byRegion[blocks[i].id] do
						outlines[s.id] = nil
					end
				end
			end
			for k = first, last + 2 do
				local i = if k == last + 2 then first - 1 else k
				local egg, b = blocks[i], built[i]
				if egg and not b then
					local frame, grid = regionBlock(list, data, egg, (i - 1) * step)
					built[i] = { frame = frame, grid = grid, cards = 0 }
					break
				elseif egg and b.cards < #byRegion[egg.id] then
					for _ = 1, math.min(2, #byRegion[egg.id] - b.cards) do
						b.cards += 1
						card(b.grid, data, byRegion[egg.id][b.cards], b.cards)
					end
					break
				end
			end
			task.wait()
		end
	end)
end

-- ---------------------------------------------------------------- while fishing
local side = Ui.screen("IndexSide", 13) -- with the dive's buttons, over its water (12) and under the hatch (15)
side.Enabled = false
local sideOpen = false -- the player's choice, kept until they leave the game
local sideRegion: any = nil
local sideBody: Frame? = nil
local sideSig = ""
local sideDrawing = 0
local drawSide: () -> ()
local function toggleSide()
	sideOpen = not sideOpen
	drawSide()
end
local sideButton = Ui.button("", Ui.colors.purple, toggleSide, { Parent = side });
(sideButton:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 10

function drawSide()
	local data, egg = State.data, sideRegion
	if not side.Enabled or data == nil or egg == nil then
		return
	end
	sideButton.Text = (if sideOpen then "X INDEX" else "INDEX") .. Ui.prompt("", " (Y)", "")
	local view = workspace.CurrentCamera.ViewportSize
	local list = byRegion[egg.id]
	local n = foundOf(data, egg, "None")
	local sig = `{egg.id}|{n}|{view}|{sideOpen}`
	if sig == sideSig then
		return
	end
	sideSig = sig
	sideDrawing += 1
	local mine = sideDrawing
	if sideBody then
		sideBody:Destroy()
		sideBody = nil
	end
	-- Under STOP, or beside it on a phone held sideways (short of the depth in the middle). Upright phones get one
	-- column: fish cross the whole width, so most of their way stays free to tap, and the hint at the bottom too.
	local small, tall = Ui.small(), Ui.portrait()
	sideButton.Position = if small then UDim2.fromOffset(150, 6) else UDim2.fromOffset(16, 64)
	sideButton.Size = UDim2.fromOffset(if small then 72 elseif tall then 100 else 130, if small then 52 else 44)
	if not sideOpen then
		return
	end
	local cols = if tall then 1 else 2
	local rows = math.ceil(#list / cols)
	local top = if small then 66 else 118
	local head = if small then 24 elseif tall then 44 else 34
	local width = if tall then math.clamp(view.X * 0.26, 96, 180) else math.clamp(view.X * 0.19, 130, 250)
	local body = Ui.make("Frame", {
		Active = true, -- a tap on it never reaches the game
		Position = UDim2.fromOffset(if small then 8 else 16, top),
		Size = UDim2.new(0, width, 1, -top - (if tall then 64 else 8)),
		BackgroundColor3 = Color3.fromHex(egg.deep),
		BackgroundTransparency = 0.25,
		Parent = side,
	}, {
		Ui.corner(12),
		Ui.stroke(Ui.colors.ink, 3),
		Ui.make("UISizeConstraint", { MaxSize = Vector2.new(width, head + 20 + rows * width / cols * 0.95) }),
	})
	sideBody = body
	local bar = countBar(n, #list, {
		Position = UDim2.fromOffset(8, 7),
		Size = UDim2.new(1, -16, 0, head),
		Parent = body,
	})
	label(`{egg.name}{if tall then "\n" else "  "}{n}/{#list}`, {
		Position = UDim2.fromOffset(4, 1),
		Size = UDim2.new(1, -8, 1, -2),
		ZIndex = 2,
		Parent = bar,
	})
	local grid = Ui.make("Frame", {
		Position = UDim2.fromOffset(8, head + 14),
		Size = UDim2.new(1, -10, 1, -head - 16),
		BackgroundTransparency = 1,
		Parent = body,
	}, {
		Ui.make("UIGridLayout", {
			CellSize = UDim2.new(1 / cols, -6, 1 / rows, -6),
			CellPadding = UDim2.fromOffset(6, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	task.spawn(function()
		task.wait(0.2) -- regions passed with W / S held down, or a window being resized, build no models
		for i, s in list do -- one card per frame: the fish keep swimming smoothly
			if sideDrawing ~= mine then
				return
			end
			card(grid, data, s, i, true)
			task.wait()
		end
	end)
end

workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	drawSide()
end)
Ui.onInput(function()
	drawSide()
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.ButtonY and not processed and side.Enabled then
		toggleSide()
	end
end)

local IndexPanel = {}

-- The INDEX button and compact view for the region being fished in; nil hides both. The cards of that one region stay
-- built while hidden, so the next dive there shows them at once.
function IndexPanel.side(eggId: string?)
	side.Enabled = eggId ~= nil
	if eggId then
		sideRegion = AnimalStats.egg[eggId]
		drawSide()
	end
end

-- What is on screen of it: a tap there is not for the fish.
function IndexPanel.sideParts(): { GuiObject }
	return if side.Enabled then { sideButton, sideBody :: any } else {}
end

-- A cast or a dive starts: every open panel closes, an open Index goes on as the compact view.
function IndexPanel.startFishing()
	sideOpen = sideOpen or Ui.openScreen() == screen
	Ui.closePanel()
	if sideOpen and State.data then
		IndexPanel.side(AnimalStats.fishingRegion(State.data).id)
	end
end

function IndexPanel.open()
	local frame, content = Ui.panel(screen, "📖 Fish Index", function()
		openContent, rightColumn = nil, nil
		table.clear(outlines)
		drawing += 1
	end, Ui.colors.blue)
	-- bigger than other panels: it holds two columns
	local limit = frame:FindFirstChildOfClass("UISizeConstraint")
	if limit then
		limit.MaxSize = Vector2.new(1060, 700)
	end
	if Ui.small() then -- full width over the menu tiles: two columns don't fit beside them
		frame.Position, frame.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.98, 0.98)
	else
		frame.Size = UDim2.fromScale(0.68, 0.86)
	end
	openContent = content
	-- 16 regions are a long scroll on a phone: open on the region you fish in (block height as in render)
	local here = State.data and table.find(AnimalStats.eggs, AnimalStats.fishingRegion(State.data)) or 1
	scrollY = (here - 1) * ((if Ui.small() then 84 else 112) * 2 + 8 + 44 + 14)
	render(true)
end

State.Changed:Connect(function()
	render(false)
end)

return IndexPanel
