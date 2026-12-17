--!strict
-- Collection Index: one ocean region at a time, its 8 species as 8 cards (found/8). A species is found
-- once any variant of it is caught. Each card has a Shiny and a Prismatic badge, lit when that variant
-- is discovered. Not found = dark silhouette and "?"; undiscovered Secrets show nothing at all.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Species = require(ReplicatedStorage.Shared.Config.Species)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local AnimalPreview = require(script.Parent.AnimalPreview)
local EggPanel = require(script.Parent.EggPanel)

local screen = Ui.screen("IndexPanel", 5)
local openContent: Frame? = nil
local region = AnimalStats.eggs[1].id
local lastSig = ""

local VARIANTS = { "None", "Shiny", "Prismatic" }

-- Any variant of this species caught.
local function speciesFound(data: any, id: string): boolean
	for _, v in VARIANTS do
		if data.discovered[AnimalStats.discoveryKey(id, v)] then
			return true
		end
	end
	return false
end

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHex("#FF5C5C")),
	ColorSequenceKeypoint.new(0.25, Color3.fromHex("#FFE45C")),
	ColorSequenceKeypoint.new(0.5, Color3.fromHex("#5CFF8A")),
	ColorSequenceKeypoint.new(0.75, Color3.fromHex("#5CB8FF")),
	ColorSequenceKeypoint.new(1, Color3.fromHex("#FF5CF0")),
})

-- Small variant badge: lit (gold / rainbow) when discovered, dim and outlined when not.
local function badge(parent: Instance, xScale: number, text: string, lit: boolean, prismatic: boolean)
	local b = Ui.make("Frame", {
		Position = UDim2.new(xScale, 4, 1, -26),
		Size = UDim2.new(0.5, -6, 0, 22),
		BackgroundColor3 = if lit
			then (if prismatic then Color3.new(1, 1, 1) else Color3.fromHex("#FFC83D"))
			else Ui.colors.panel,
		BackgroundTransparency = if lit then 0 else 0.4,
		Parent = parent,
	}, { Ui.corner(11), Ui.stroke(if lit then Ui.colors.ink else Ui.colors.muted, if lit then 2 else 1) })
	if lit and prismatic then
		Ui.make("UIGradient", { Color = RAINBOW, Parent = b })
	end
	Ui.label(text, {
		Size = UDim2.fromScale(1, 1),
		TextSize = 14,
		TextColor3 = if lit then Color3.new(1, 1, 1) else Ui.colors.muted,
		TextTransparency = if lit then 0 else 0.3,
		Parent = b,
	})
end

local function pct(x: number): string
	return string.format("%.2f", x * 100)
end

local function render(force: boolean?)
	local content = openContent
	local data = State.data
	if content == nil or data == nil then
		return
	end
	local sig = `{region}|{AnimalStats.discoveries(data)}`
	if not force and sig == lastSig then
		return
	end
	lastSig = sig
	content:ClearAllChildren()

	local found, total = 0, #Species
	for _, sp in Species do
		found += if speciesFound(data, sp.id) then 1 else 0
	end
	Ui.label(
		`📖 {found}/{total} found ({math.floor(found / total * 1000) / 10}%)  •  🍀 +{pct(
			AnimalStats.collectionLuck(data) - 1
		)}% collection luck`,
		{
			Size = UDim2.new(1, -10, 0, 30),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.colors.accent,
			Parent = content,
		}
	)
	local have, need = AnimalStats.milestoneProgress(data)
	Ui.label(
		`Every {need} new finds = +{pct(AnimalStats.milestoneLuck())}% luck forever (claim in Rewards): {have}/{need}`,
		{
			Position = UDim2.fromOffset(0, 30),
			Size = UDim2.new(1, -10, 0, 22),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.colors.muted,
			Parent = content,
		}
	)

	-- region tabs
	local tabs = Ui.make("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 56),
		Size = UDim2.new(1, 0, 0, 50),
		BackgroundTransparency = 1,
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 4,
		Parent = content,
	}, {
		Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }),
	})
	for _, egg in AnimalStats.eggs do
		local n, of = 0, 0
		for _, s in Species do
			if egg.species[s.id] then
				of += 1
				n += if speciesFound(data, s.id) then 1 else 0
			end
		end
		local on = egg.id == region
		Ui.button(`{egg.name} {n}/{of}`, if on then Color3.fromHex(egg.color) else Ui.colors.panelLight, function()
			region = egg.id
			render(true)
		end, { Size = UDim2.fromOffset(210, 42), Parent = tabs })
	end

	local grid = Ui.make("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 112),
		Size = UDim2.new(1, 0, 1, -112),
		BackgroundTransparency = 1,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 6,
		Parent = content,
	}, {
		Ui.make("UIGridLayout", {
			CellSize = UDim2.new(1 / 4, -8, 0, 176),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local egg = AnimalStats.egg[region]
	local list = {}
	for _, s in Species do
		if egg.species[s.id] then
			table.insert(list, s)
		end
	end
	table.sort(list, function(a, b)
		return AnimalStats.rarity[a.rarity].order < AnimalStats.rarity[b.rarity].order
	end)
	for i, s in list do
		local rarity = AnimalStats.rarity[s.rarity]
		local color = Color3.fromHex(rarity.color)
		local has = speciesFound(data, s.id)
		local secretHidden = s.rarity == "Secret" and not has
		local cell = Ui.make("Frame", {
			BackgroundColor3 = if has then Ui.colors.panelLight else Ui.colors.panel,
			LayoutOrder = i,
			Parent = grid,
		}, { Ui.corner(12), Ui.stroke(if has then color else Ui.colors.ink, 3) })
		if secretHidden then
			Ui.label("❔", { Size = UDim2.new(1, 0, 0, 100), TextColor3 = Ui.colors.muted, Parent = cell })
		else
			local vp = AnimalPreview(
				cell,
				{ species = s.id, size = "Normal", mutation = "None", shine = nil },
				{ Size = UDim2.new(1, 0, 0, 100) }
			)
			if not has then
				-- silhouette: no light at all
				vp.Ambient = Color3.new()
				vp.LightColor = Color3.new()
				Ui.label(
					"?",
					{ Size = UDim2.new(1, 0, 0, 100), TextColor3 = Ui.colors.muted, ZIndex = 2, Parent = cell }
				)
			end
		end
		Ui.label(if has then s.name else "???", {
			Position = UDim2.fromOffset(4, 100),
			Size = UDim2.new(1, -8, 0, 22),
			Parent = cell,
		})
		Ui.label(if secretHidden then "???" else `{s.rarity} • +{NumberFormat.short(s.baseIncome)}/s`, {
			Position = UDim2.fromOffset(4, 122),
			Size = UDim2.new(1, -8, 0, 20),
			TextColor3 = color,
			Parent = cell,
		})
		local shiny = data.discovered[AnimalStats.discoveryKey(s.id, "Shiny")] == true
		local prism = data.discovered[AnimalStats.discoveryKey(s.id, "Prismatic")] == true
		badge(cell, 0, if shiny then "✨ Shiny" else "Shiny", shiny, false)
		badge(cell, 0.5, if prism then "🌈 Prism" else "Prism", prism, true)
	end
end

local IndexPanel = {}

function IndexPanel.open()
	local frame, content = Ui.panel(screen, "📖 INDEX", function()
		openContent = nil
	end, Ui.colors.purple)
	-- regions and catch odds open from here (header, left of the X)
	local odds = Ui.button("", Ui.colors.blue, EggPanel.open, {
		Size = UDim2.fromOffset(110, 46),
		Position = UDim2.new(1, -180, 0, 7),
		ZIndex = 3,
		Parent = frame,
	})
	local icon = Ui.icon("odds", 34)
	icon.Position = UDim2.new(0, 20, 0.5, 0)
	icon.Parent = odds
	Ui.label("Odds", { Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -40, 1, 0), Parent = odds })
	openContent = content
	render(true)
end

State.Changed:Connect(function()
	render(false)
end)

return IndexPanel
