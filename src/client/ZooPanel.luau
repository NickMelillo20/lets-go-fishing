--!strict
-- Every animal you own, best first. Pens auto-fill with the best ("equip best" is automatic in the demo).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local MAX_ROWS = 100

local sellRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SellExtras") :: RemoteEvent
local placeBestRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PlaceBest") :: RemoteEvent

local screen = Ui.screen("ZooPanel", 5)
local openContent: Frame? = nil

local lastSig = ""

local function render(force: boolean?)
	local content = openContent
	local data = State.data
	if content == nil or data == nil then
		return
	end
	local sig = `{AnimalStats.count(data.animals)}|{#data.pens}|{data.upgrades.income}|{AnimalStats.count(data.index)}`
	if not force and sig == lastSig then
		return
	end
	lastSig = sig
	content:ClearAllChildren()
	local list = Ui.list(content, 4)

	local placed = {}
	for _, uid in data.pens do
		placed[uid] = true
	end
	local uids = {}
	local income = {}
	for uid, a in data.animals do
		table.insert(uids, uid)
		income[uid] = AnimalStats.income(a)
	end
	table.sort(uids, function(x, y)
		return income[x] > income[y]
	end)

	Ui.label(
		`{#uids} animals  •  Index {AnimalStats.count(data.index)}/{AnimalStats.indexTotal()}  •  Pens {#data.pens}/{AnimalStats.penCap(
			data
		)}`,
		{
			Size = UDim2.new(1, -10, 0, 26),
			TextColor3 = Ui.colors.accent,
			LayoutOrder = -3,
			Parent = list,
		}
	)
	local zones = AnimalStats.zonesComplete(data)
	Ui.label(`Zones complete {zones}/{#AnimalStats.eggs}  (+{math.floor(zones * Economy.zoneBonus * 100)}% coins)`, {
		Size = UDim2.new(1, -10, 0, 22),
		TextColor3 = Ui.colors.muted,
		LayoutOrder = -3,
		Parent = list,
	})
	local extras, value = 0, 0
	for _, uid in uids do
		local a = data.animals[uid]
		if not placed[uid] and not a.locked then
			extras += 1
			value += AnimalStats.sellValue(a)
		end
	end
	if extras > 0 then
		Ui.button("🐟 Fill tank with my best fish", Ui.colors.blue, function()
			placeBestRemote:FireServer()
		end, { Size = UDim2.new(1, -10, 0, 40), LayoutOrder = -2, Parent = list })
		Ui.button(`Sell {extras} not in tank: +{NumberFormat.short(value)}`, Ui.colors.accent, function()
			sellRemote:FireServer()
		end, { Size = UDim2.new(1, -10, 0, 40), LayoutOrder = -1, Parent = list })
	end
	if #uids == 0 then
		Ui.label(
			"No animals yet. Fish up an egg and hatch it!",
			{ Size = UDim2.new(1, -10, 0, 40), TextColor3 = Ui.colors.muted, LayoutOrder = 1, Parent = list }
		)
	end
	for i = 1, math.min(#uids, MAX_ROWS) do
		local uid = uids[i]
		local a = data.animals[uid]
		local row = Ui.make(
			"Frame",
			{ BackgroundColor3 = Ui.colors.panelLight, Size = UDim2.new(1, -10, 0, 48), LayoutOrder = i, Parent = list },
			{ Ui.corner(8) }
		)
		local tags = { a.rarity }
		if a.mutation ~= "None" then
			table.insert(tags, a.mutation)
		end
		if a.size ~= "Normal" then
			table.insert(tags, a.size)
		end
		Ui.label(AnimalStats.name(a), {
			Position = UDim2.fromOffset(10, 2),
			Size = UDim2.new(0.6, 0, 0, 24),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})
		Ui.label(table.concat(tags, " • "), {
			Position = UDim2.fromOffset(10, 26),
			Size = UDim2.new(0.6, 0, 0, 18),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromHex(AnimalStats.rarity[a.rarity].color),
			Parent = row,
		})
		Ui.label(`+{NumberFormat.short(income[uid])}/s{if placed[uid] then "  (in pen)" else ""}`, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0.38, 0, 0, 24),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = if placed[uid] then Ui.colors.good else Ui.colors.muted,
			Parent = row,
		})
	end
end

local ZooPanel = {}

function ZooPanel.open()
	local _, content = Ui.panel(screen, "🐠 My Aquarium", function()
		openContent = nil
	end, Ui.colors.blue)
	openContent = content
	render(true)
end

State.Changed:Connect(function()
	render(false)
end)

return ZooPanel
