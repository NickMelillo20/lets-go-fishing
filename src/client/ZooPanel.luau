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
	local function gradient(frame: GuiObject)
		Ui.make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)),
			Parent = frame,
		})
	end
	local cards: { GuiObject } = {}

	-- header: tank icon, slot pips (filled = animal placed), bag count, income
	local tall = Ui.portrait()
	local head = Ui.make("Frame", {
		BackgroundColor3 = Ui.colors.blue,
		Size = UDim2.new(1, -10, 0, if tall then 108 else 96),
		LayoutOrder = 0,
		Parent = list,
	}, { Ui.corner(16), Ui.stroke(Ui.colors.ink, 3) })
	gradient(head)
	local tankIcon = Ui.icon("tank", 64)
	tankIcon.Position = UDim2.fromOffset(46, 48)
	tankIcon.Parent = head
	Ui.label(`Aquarium {#data.pens}/{cap}`, {
		Position = UDim2.fromOffset(88, 6),
		Size = UDim2.new(0.5, -88, 0, 30),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = head,
	})
	local pips = Ui.make("Frame", {
		Position = UDim2.fromOffset(88, 42),
		Size = if tall then UDim2.new(0.6, -92, 0, 36) else UDim2.new(0.5, -88, 0, 28),
		BackgroundTransparency = 1,
		Parent = head,
	}, {
		-- up to 20 slots: wrap to a second row instead of running into the income
		-- (upright phone, 322 px header: 10 px pips, 8 per row, 3 rows for 20)
		Ui.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Wraps = true,
			Padding = UDim.new(0, if tall then 2 else 3),
		}),
	})
	for k = 1, cap do
		Ui.make("Frame", {
			Size = if tall then UDim2.fromOffset(10, 10) else UDim2.fromOffset(12, 12),
			BackgroundColor3 = if k <= #data.pens then Ui.colors.accent else Ui.colors.ink,
			Parent = pips,
		}, { Ui.corner(4) })
	end
	Ui.label(`Bag {#uids - #data.pens}`, {
		Position = UDim2.fromOffset(88, if tall then 82 else 72),
		Size = UDim2.new(0.5, -88, 0, 22),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromHex("#FFF6C8"),
		Parent = head,
	})
	local coinIcon = Ui.icon("coin", 36)
	coinIcon.Position = UDim2.new(0.62, 0, 0, 30)
	coinIcon.Parent = head
	Ui.label(`+{NumberFormat.short(AnimalStats.playerRate(data))}/s`, {
		Position = UDim2.new(0.62, 24, 0, 8),
		Size = UDim2.new(0.38, -34, 0, 44),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.colors.money,
		Parent = head,
	})
	Ui.label("income", {
		Position = UDim2.new(0.62, 24, 0, 54),
		Size = UDim2.new(0.38, -34, 0, 22),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromHex("#FFF6C8"),
		Parent = head,
	})
	table.insert(cards, head)

	local best = Ui.button("Fill the aquarium with my best animals", Ui.colors.good, function()
		bestRemote:FireServer()
	end, { Size = UDim2.new(1, -10, 0, 56), LayoutOrder = 1, Parent = list })
	if #data.pens < math.min(cap, #uids) then -- free slots and spare animals: nudge
		Ui.pulse(best, "wiggle", 0)
		Ui.shineSweep(best, 3, 0, 12)
	end
	table.insert(cards, best)

	for i, uid in uids do
		if i > MAX_ROWS then
			break
		end
		local a = data.animals[uid]
		local rarity = AnimalStats.rarity[a.rarity]
		local rarityColor = Color3.fromHex(rarity.color)
		local inTank = placed[uid] == true
		local row = Ui.make("Frame", {
			BackgroundColor3 = if inTank then rarityColor else rarityColor:Lerp(Ui.colors.panel, 0.55),
			Size = UDim2.new(1, -10, 0, 78),
			LayoutOrder = 1 + i,
			Parent = list,
		}, { Ui.corner(16), Ui.stroke(Ui.colors.ink, 3) })
		gradient(row)
		local disc = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 8, 0.5, 0),
			Size = UDim2.fromOffset(58, 58),
			BackgroundColor3 = Ui.colors.ink,
			BackgroundTransparency = 0.45,
			Parent = row,
		}, { Ui.corner(999) })
		local icon = Ui.icon(if inTank then "tank" else "inventory", 42)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Parent = disc
		local tags = AnimalStats.tags(a)
		table.insert(tags, a.rarity)
		local nameLabel = Ui.label(AnimalStats.name(a), {
			Position = UDim2.fromOffset(76, 6),
			Size = UDim2.new(0.6, -76, 0, 30),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		});
		(nameLabel:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 12
		local sub = Ui.label(`{table.concat(tags, " ")}  +{NumberFormat.short(AnimalStats.income(a))}/s`, {
			Position = UDim2.fromOffset(76, 38),
			Size = UDim2.new(0.6, -76, 0, 24),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = if a.shine ~= "None"
				then Color3.fromHex(AnimalStats.shine[a.shine].color :: string)
				else Color3.fromHex("#FFF6C8"),
			Parent = row,
		});
		(sub:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 12
		local btn = Ui.button(
			if inTank then "STORE" else "PLACE",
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
				Size = UDim2.new(0.3, 0, 0, 50),
				Parent = row,
			}
		)
		if not inTank and #data.pens < cap then -- room in the tank: invite
			Ui.pulse(btn, "wiggle", i)
		end
		if i <= 12 then
			table.insert(cards, row)
		end
	end
	if force then
		Ui.stagger(cards)
	end
end

local ZooPanel = {}

function ZooPanel.open()
	local _, content, close = Ui.panel(screen, "MY AQUARIUM", function()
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
