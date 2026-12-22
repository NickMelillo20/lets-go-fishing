--!strict
-- Christmas event panel: time left, the reward, and all event fish (a black shape until you catch it). Opens at the big
-- tree on the map and from the button over My Fish (Hud). The six animals of the paid Christmas Egg come after the fish,
-- under their own heading: they count for nothing here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Christmas = require(ReplicatedStorage.Shared.Config.Christmas)
local ChristmasRules = require(ReplicatedStorage.Shared.Util.Christmas)
local AnimalPreview = require(script.Parent.AnimalPreview)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local ICE = Color3.fromHex(Christmas.rarity.color)
local BLACK = Color3.new(0, 0, 0)

local screen = Ui.screen("ChristmasPanel", 5)
local openContent: Frame? = nil
local shown = -1 -- fish found when the grid was built
local onTick: (() -> ())? = nil

local ChristmasPanel = {}

function ChristmasPanel.active(): boolean
	return ChristmasRules.active(Christmas, Workspace:GetServerTimeNow())
end

function ChristmasPanel.progress(): (number, number)
	local d = State.data
	return ChristmasRules.progress(Christmas, if d and d.christmas then d.christmas.found else {})
end

local function timeLeft(): string
	local s = math.floor(Christmas.endsAt - Workspace:GetServerTimeNow())
	if s <= 0 then
		return "The event is over"
	end
	local days, hours, minutes = s // 86400, s % 86400 // 3600, s % 3600 // 60
	return if days > 0 then `Ends in {days}d {hours}h {minutes}m` else `Ends in {hours}h {minutes}m {s % 60}s`
end

local function hasTree(d: any): boolean
	for _, a in d.animals do
		if a.species == Christmas.tree then
			return true
		end
	end
	return false
end

local function render()
	local content, d = openContent, State.data
	if content == nil or d == nil then
		return
	end
	local have, total = ChristmasPanel.progress()
	shown = have
	content:ClearAllChildren()

	local clock = Ui.label("", {
		Size = UDim2.fromScale(0.42, 0.09),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.colors.accent,
		Parent = content,
	})
	onTick = function()
		clock.Text = "⏰ " .. timeLeft()
	end;
	(onTick :: () -> ())()
	local bar = Ui.make("Frame", {
		Position = UDim2.fromScale(0.45, 0),
		Size = UDim2.fromScale(0.55, 0.09),
		BackgroundColor3 = Ui.colors.ink,
		Parent = content,
	}, { Ui.corner(10), Ui.stroke() })
	if have > 0 then
		Ui.make("Frame", {
			Size = UDim2.fromScale(have / total, 1),
			BackgroundColor3 = Color3.fromHex("#E8313A"),
			Parent = bar,
		}, { Ui.corner(10) })
	end
	Ui.label(`{have} / {total} Christmas fish`, {
		Position = UDim2.fromScale(0.02, 0.1),
		Size = UDim2.fromScale(0.96, 0.8),
		ZIndex = 2,
		Parent = bar,
	})
	local r = Christmas.reward
	Ui.label(
		if d.christmas and d.christmas.rewarded
			then `✅ {r.luck}x Luck and {r.coins}x Gold are yours FOREVER!`
			else `🎁 Catch all {total} before the event ends: {r.luck}x Luck and {r.coins}x Gold FOREVER!`,
		{
			Position = UDim2.fromScale(0, 0.105),
			Size = UDim2.fromScale(1, 0.085),
			TextColor3 = Ui.colors.money,
			Parent = content,
		}
	)
	Ui.label(
		`Two swim in each of the first 16 regions, about 1 of {math.round(1 / Christmas.fishChance)} fish. The Christmas Tree can swim by anywhere.`,
		{
			Position = UDim2.fromScale(0, 0.195),
			Size = UDim2.fromScale(1, 0.065),
			TextColor3 = Ui.colors.muted,
			Parent = content,
		}
	)

	local holder = Ui.make("Frame", {
		Position = UDim2.fromScale(0, 0.275),
		Size = UDim2.fromScale(1, 0.725),
		BackgroundTransparency = 1,
		Parent = content,
	})
	local width = math.max(holder.AbsoluteSize.X, 240)
	local columns = math.clamp(width // 130, 3, 8)
	local cell = math.floor((width - 14) / columns) - 8
	local list = Ui.make("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		Parent = holder,
	}, {
		Ui.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		Ui.make(
			"UIPadding",
			{ PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingBottom = UDim.new(0, 6) }
		),
	})
	local function newGrid(order: number): Frame
		return Ui.make("Frame", {
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = order,
			Parent = list,
		}, {
			Ui.make("UIGridLayout", {
				CellSize = UDim2.fromOffset(cell, cell * 1.2),
				CellPadding = UDim2.fromOffset(8, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
	end
	local grid = newGrid(1)
	Ui.label("🎄 CHRISTMAS EGG ANIMALS (% of your best fish's coins)", {
		Size = UDim2.new(1, -14, 0, 28),
		TextColor3 = Ui.colors.accent,
		LayoutOrder = 2,
		Parent = list,
	})
	local eggGrid = newGrid(3)
	local percents: { [string]: number } = {}
	for _, e in Christmas.egg.animals do
		percents[e.species] = e.percent
	end
	local found = if d.christmas then d.christmas.found else {}
	local tree = hasTree(d)
	for i, sp in Christmas.species do
		local isTree = sp.id == Christmas.tree
		local percent = percents[sp.id] -- only the animals of the Christmas Egg have one
		local got = if isTree
			then tree
			elseif percent then d.discovered[AnimalStats.discoveryKey(sp.id, "None")] == true
			else found[sp.id] == true
		local color = if got then ICE else Ui.colors.muted
		local card = Ui.make("Frame", {
			LayoutOrder = if isTree then 0 else i,
			BackgroundColor3 = if got then ICE:Lerp(Ui.colors.ink, 0.65) else Ui.colors.panelLight,
			Parent = if percent then eggGrid else grid,
		}, { Ui.corner(12), Ui.stroke(color, 3) })
		local picture = AnimalPreview(
			card,
			{ species = sp.id, size = "Normal", mutation = "None" },
			{ Position = UDim2.fromScale(0.05, 0.02), Size = UDim2.fromScale(0.9, 0.62) }
		)
		if not got then
			picture.ImageColor3 = BLACK
		end
		Ui.label(if got or isTree then sp.name else "???", {
			Position = UDim2.fromScale(0.05, 0.64),
			Size = UDim2.fromScale(0.9, 0.17),
			TextColor3 = color,
			Parent = card,
		})
		Ui.label(
			if isTree
				then `{Christmas.treePrismatic}x Prismatic luck`
				elseif percent then `{percent}% coins`
				else AnimalStats.egg[sp.egg :: string].name,
			{ Position = UDim2.fromScale(0.05, 0.82), Size = UDim2.fromScale(0.9, 0.15), Parent = card }
		)
		if i % 4 == 0 then
			task.wait() -- a few pictures per frame: no hitch on phones
			if list.Parent == nil then
				return
			end
		end
	end
end

function ChristmasPanel.open()
	local _, content = Ui.panel(screen, "🎄 Christmas Event", function()
		openContent, onTick = nil, nil
	end, Color3.fromHex("#C8232E"))
	openContent = content
	task.spawn(render)
	task.spawn(function()
		while openContent == content do
			if onTick then
				onTick()
			end
			task.wait(1)
		end
	end)
end

State.Changed:Connect(function()
	if openContent and ChristmasPanel.progress() ~= shown then
		task.spawn(render)
	end
end)

return ChristmasPanel
