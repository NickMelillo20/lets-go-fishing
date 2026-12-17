--!strict
-- Collection Index: every animal in every variant (Normal, Shiny, Prismatic), one ocean region at a
-- time. Found = 3D preview, name, rarity, variant, income. Not found = dark silhouette and "?";
-- undiscovered Secrets show nothing at all. Each unique discovery gives permanent luck (shown).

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
local VARIANT_LABEL = { None = "Normal", Shiny = "✨ Shiny", Prismatic = "🌈 Prismatic" }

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

	local found, total = AnimalStats.discoveries(data), AnimalStats.indexTotal()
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
		local n = 0
		for _, s in Species do
			if egg.species[s.id] then
				for _, v in VARIANTS do
					n += if data.discovered[AnimalStats.discoveryKey(s.id, v)] then 1 else 0
				end
			end
		end
		local on = egg.id == region
		Ui.button(`{egg.name} {n}/24`, if on then Color3.fromHex(egg.color) else Ui.colors.panelLight, function()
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
			CellSize = UDim2.new(1 / 3, -8, 0, 168),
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
		for v, variant in VARIANTS do
			local has = data.discovered[AnimalStats.discoveryKey(s.id, variant)] == true
			local secretHidden = s.rarity == "Secret" and not has
			local shine = AnimalStats.shine[variant]
			local color = if variant ~= "None"
				then Color3.fromHex(shine.color :: string)
				else Color3.fromHex(rarity.color)
			local cell = Ui.make("Frame", {
				BackgroundColor3 = if has then Ui.colors.panelLight else Ui.colors.panel,
				LayoutOrder = i * 3 + v,
				Parent = grid,
			}, { Ui.corner(12), Ui.stroke(if has then color else Ui.colors.ink, 3) })
			if secretHidden then
				Ui.label("❔", { Size = UDim2.new(1, 0, 0, 100), TextColor3 = Ui.colors.muted, Parent = cell })
			else
				local vp = AnimalPreview(
					cell,
					{ species = s.id, size = "Normal", mutation = "None", shine = if has then variant else nil },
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
			Ui.label(`{if secretHidden then "???" else s.rarity} • {VARIANT_LABEL[variant]}`, {
				Position = UDim2.fromOffset(4, 122),
				Size = UDim2.new(1, -8, 0, 20),
				TextColor3 = color,
				Parent = cell,
			})
			Ui.label(if has then `+{NumberFormat.short(s.baseIncome * shine.incomeMult)}/s  ✅` else egg.name, {
				Position = UDim2.fromOffset(4, 143),
				Size = UDim2.new(1, -8, 0, 20),
				TextColor3 = if has then Ui.colors.money else Ui.colors.muted,
				Parent = cell,
			})
		end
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
