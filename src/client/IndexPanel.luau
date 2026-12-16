--!strict
-- Animal Index: one tab per egg zone. Found species show their model; unfound ones are a black
-- silhouette with "???". Each zone shows its progress and the coin bonus for completing it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local preview = require(script.Parent.AnimalPreview)

local screen = Ui.screen("IndexPanel", 5)
local selected = 1

local IndexPanel = {}

local function zoneIds(egg: any): { string }
	local ids = {}
	for id in egg.species do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b) -- common first, secret last
		local ra = AnimalStats.rarity[AnimalStats.speciesRarity[a]].order
		local rb = AnimalStats.rarity[AnimalStats.speciesRarity[b]].order
		return if ra ~= rb then ra < rb else a < b
	end)
	return ids
end

local function found(data: any, egg: any): number
	local n = 0
	for id in egg.species do
		n += if data.index[id] then 1 else 0
	end
	return n
end

local render: (content: Frame) -> ()

render = function(content: Frame)
	content:ClearAllChildren()
	local data = State.data
	if data == nil then
		return
	end

	-- left: zone tabs
	local tabs = Ui.make("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 150, 1, -52),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		Parent = content,
	}, { Ui.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	for i, egg in AnimalStats.eggs do
		local total = AnimalStats.count(egg.species)
		local pct = math.floor(found(data, egg) / total * 100)
		local tab = Ui.button(`{(egg.name:gsub(" Egg", ""))}\n({pct}%)`, Color3.fromHex(egg.color), function()
			selected = i
			render(content)
		end, { Size = UDim2.new(1, -10, 0, 70), LayoutOrder = i, Parent = tabs })
		if i == selected then
			local s = tab:FindFirstChildOfClass("UIStroke") :: UIStroke
			s.Color = Color3.new(1, 1, 1)
			s.Thickness = 4
		end
	end

	-- right: species grid of the selected zone
	local egg = AnimalStats.eggs[selected]
	local grid = Ui.make("ScrollingFrame", {
		BackgroundColor3 = Ui.colors.panelLight,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(160, 0),
		Size = UDim2.new(1, -160, 1, -96),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		Parent = content,
	}, {
		Ui.corner(12),
		Ui.make("UIPadding", {
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
			PaddingTop = UDim.new(0, 8),
			PaddingBottom = UDim.new(0, 8),
		}),
		Ui.make("UIGridLayout", {
			CellSize = UDim2.fromOffset(112, 124),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local zoneColor = Color3.fromHex(egg.color)
	for i, id in zoneIds(egg) do
		local have = data.index[id] == true
		local cell = Ui.make("Frame", {
			BackgroundColor3 = if have then zoneColor else Ui.colors.panel,
			LayoutOrder = i,
			Parent = grid,
		}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 3), Ui.shine() })
		local vp = preview(cell, { species = id, size = "Normal", mutation = "None" }, {
			Position = UDim2.fromOffset(4, 4),
			Size = UDim2.new(1, -8, 1, -36),
		})
		if not have then
			vp.ImageColor3 = Color3.new(0, 0, 0) -- silhouette
		end
		Ui.label(if have then AnimalStats.speciesName(id) else "???", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -6),
			Size = UDim2.new(1, -8, 0, 24),
			Parent = cell,
		})
		local rarity = AnimalStats.rarity[AnimalStats.speciesRarity[id]]
		Ui.label(rarity.id:upper(), {
			Position = UDim2.fromOffset(6, 4),
			Size = UDim2.new(0.7, 0, 0, 18),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromHex(rarity.color),
			Parent = cell,
		})
		-- best shine caught of this species: each one is permanent luck (Config/Shines luckBonus)
		local shine = data.shinyIndex[id]
		if shine then
			Ui.label(if shine == "Prismatic" then "🌈" else "✨", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -4, 0, 2),
				Size = UDim2.fromOffset(26, 26),
				Parent = cell,
			})
		end
	end

	-- bottom: zone progress bar + reward, then the overall count
	local total = AnimalStats.count(egg.species)
	local n = found(data, egg)
	local bar = Ui.make("Frame", {
		BackgroundColor3 = Ui.colors.panelLight,
		Position = UDim2.new(0, 160, 1, -88),
		Size = UDim2.new(1, -160, 0, 34),
		Parent = content,
	}, { Ui.corner(17), Ui.stroke(Ui.colors.ink, 3) })
	Ui.make("Frame", {
		BackgroundColor3 = Ui.colors.money,
		Size = UDim2.fromScale(math.max(n / total, 0.02), 1),
		Parent = bar,
	}, { Ui.corner(17), Ui.shine() })
	local bonus = math.floor(Economy.zoneBonus * 100)
	Ui.label(
		if n >= total then `{n}/{total}  COMPLETE: +{bonus}% coins` else `{n}/{total}  Complete for +{bonus}% coins`,
		{
			Size = UDim2.new(1, -16, 1, -6),
			Position = UDim2.fromOffset(8, 3),
			ZIndex = 2,
			Parent = bar,
		}
	)
	Ui.label(
		`📖 {AnimalStats.count(data.index)}/{AnimalStats.indexTotal()}   ✨ Shiny / 🌈 Prismatic found: {AnimalStats.count(
			data.shinyIndex
		)}  (+{math.floor((AnimalStats.collectionLuck(data) - 1) * 100 + 0.5)}% luck)`,
		{
			Position = UDim2.new(0, 0, 1, -44),
			Size = UDim2.new(1, 0, 0, 40),
			Parent = content,
		}
	)
end

local openContent: Frame? = nil
local shownCount = -1

function IndexPanel.open()
	local _, content = Ui.panel(screen, "Fish Index", function()
		openContent = nil
	end, Ui.colors.blue)
	openContent = content
	shownCount = if State.data
		then AnimalStats.count(State.data.index) + AnimalStats.count(State.data.shinyIndex)
		else -1
	render(content)
end

State.Changed:Connect(function(d)
	-- re-render only when the index grows: rebuilding every viewport on each coin sync is wasteful
	local n = AnimalStats.count(d.index) + AnimalStats.count(d.shinyIndex)
	if openContent and n ~= shownCount then
		render(openContent)
	end
	shownCount = n
end)

return IndexPanel
