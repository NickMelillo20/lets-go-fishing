--!strict
-- Inventory: every animal you own, best income first. Animals in the aquarium can be moved back to the
-- bag (Store); animals in the bag can be carried home and placed (Hold). Nothing is deleted here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local HoldFish = require(script.Parent.HoldFish)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local storeRemote = remotes:WaitForChild("StoreFish") :: RemoteEvent
local bestRemote = remotes:WaitForChild("PlaceBest") :: RemoteEvent

local MAX_ROWS = 80 -- shortcut: long bags show the best 80; add paging if players hoard more

local screen = Ui.screen("ZooPanel", 5)
local openContent: Frame? = nil
local closePanel: (() -> ())? = nil
local lastSig = ""

local function render(force: boolean?)
	local content = openContent
	local data = State.data
	if content == nil or data == nil then
		return
	end
	local placed = {}
	for _, uid in data.pens do
		placed[uid] = true
	end
	local uids = {}
	for uid in data.animals do
		table.insert(uids, uid)
	end
	table.sort(uids, function(a, b)
		local ia, ib = AnimalStats.income(data.animals[a]), AnimalStats.income(data.animals[b])
		if ia ~= ib then
			return ia > ib
		end
		return a < b
	end)
	local sig = table.concat(data.pens, ",") .. "|" .. table.concat(uids, ",")
	if not force and sig == lastSig then
		return
	end
	lastSig = sig
	content:ClearAllChildren()
	local list = Ui.list(content, 8)

	local cap = AnimalStats.penCap(data)
	Ui.label(
		`🐠 Aquarium {#data.pens}/{cap}  •  🎒 Bag {#uids - #data.pens}  •  +{NumberFormat.short(
			AnimalStats.playerRate(data)
		)}/s`,
		{
			Size = UDim2.new(1, -10, 0, 32),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.colors.accent,
			LayoutOrder = 0,
			Parent = list,
		}
	)
	Ui.button("⭐ Fill the aquarium with my best animals", Ui.colors.good, function()
		bestRemote:FireServer()
	end, { Size = UDim2.new(1, -10, 0, 50), LayoutOrder = 1, Parent = list })

	for i, uid in uids do
		if i > MAX_ROWS then
			break
		end
		local a = data.animals[uid]
		local rarity = AnimalStats.rarity[a.rarity]
		local inTank = placed[uid] == true
		local row = Ui.make("Frame", {
			BackgroundColor3 = Ui.colors.panelLight,
			Size = UDim2.new(1, -10, 0, 64),
			LayoutOrder = 1 + i,
			Parent = list,
		}, { Ui.corner(12), Ui.stroke(Color3.fromHex(rarity.color), 3) })
		local tags = { a.rarity }
		if a.shine ~= "None" then
			table.insert(tags, 1, a.shine)
		end
		Ui.label(AnimalStats.name(a), {
			Position = UDim2.fromOffset(12, 4),
			Size = UDim2.new(0.6, 0, 0, 30),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})
		Ui.label(
			`{table.concat(tags, " ")}  •  +{NumberFormat.short(AnimalStats.income(a))}/s  •  {if inTank
				then "🐠 in aquarium"
				else "🎒 in bag"}`,
			{
				Position = UDim2.fromOffset(12, 34),
				Size = UDim2.new(0.62, 0, 0, 24),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = if a.shine ~= "None"
					then Color3.fromHex(AnimalStats.shine[a.shine].color :: string)
					else Color3.fromHex(rarity.color),
				Parent = row,
			}
		)
		Ui.button(
			if inTank then "🎒 STORE" else "🐟 PLACE",
			if inTank then Ui.colors.blue else Ui.colors.good,
			function()
				if inTank then
					storeRemote:FireServer(uid)
				else
					if closePanel then
						closePanel()
					end
					HoldFish.hold(uid, true)
				end
			end,
			{
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.new(0.3, 0, 0, 46),
				Parent = row,
			}
		)
	end
end

local ZooPanel = {}

function ZooPanel.open()
	local _, content, close = Ui.panel(screen, "🎒 INVENTORY", function()
		openContent = nil
		closePanel = nil
	end, Ui.colors.blue)
	openContent = content
	closePanel = close
	render(true)
end

State.Changed:Connect(function()
	render(false)
end)

return ZooPanel
