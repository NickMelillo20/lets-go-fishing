--!strict
-- "My Fish": drawer on the right. Top: the fish in your aquarium, best income first; PICK UP moves one to the bag.
-- Under it: your bag, each fish with SELL <price> (fish that are not excess ask "SURE?" first: tap again within 3 s).
-- Bottom: EQUIP BEST fills the aquarium with your best fish; SELL EXCESS sells every duplicate / not-worth-a-slot fish
-- (Progress.excessUids, the server's own rule); with no excess it sells your worst bag fish instead (asks "SURE?").
-- The whole collection is in the Inventory (InventoryPanel).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local AnimalPreview = require(script.Parent.AnimalPreview)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local storeRemote = remotes:WaitForChild("StoreFish") :: RemoteEvent
local bestRemote = remotes:WaitForChild("PlaceBest") :: RemoteEvent
local sellRemote = remotes:WaitForChild("SellFish") :: RemoteEvent
local sellExcessRemote = remotes:WaitForChild("SellExcess") :: RemoteEvent

local BAG_ROWS = 40 -- shortcut: the bag list stops at 40 rows; the rest are the worst fish, which SELL EXCESS covers
local screen = Ui.screen("FishPanel", 5)
local openList: ScrollingFrame? = nil
local openCount: TextLabel? = nil
local openSellAll: TextButton? = nil
local lastSig = ""

type Row = { frame: Frame, picture: Frame, animal: any, disarm: (() -> ())? }
local rows: { [string]: Row } = {} -- the rows in the open list, kept while their fish and button stay the same

-- Short screens (Ui.small, e.g. iPhone SE): 56 px rows, two text lines, 44 px buttons, so 2.5+ rows show.
local compact = false

local function fishRow(list: Instance, a: any, order: number): Row
	local rarityColor = Color3.fromHex(AnimalStats.rarity[a.rarity].color)
	local rowH = if compact then 56 else 112
	local row = Ui.make("Frame", {
		BackgroundColor3 = Ui.colors.ink,
		Size = UDim2.new(1, -14, 0, rowH),
		LayoutOrder = order,
		Parent = list,
	}, { Ui.corner(14), Ui.stroke(Color3.new(1, 1, 1), 3) })
	local picture = Ui.make("Frame", {
		Position = UDim2.fromOffset(if compact then 5 else 9, if compact then 5 else 9),
		Size = UDim2.fromOffset(rowH - (if compact then 10 else 18), rowH - (if compact then 10 else 18)),
		BackgroundColor3 = rarityColor:Lerp(Ui.colors.ink, 0.55),
		Parent = row,
	}, { Ui.corner(14), Ui.stroke() })
	local made: Row = { frame = row, picture = picture, animal = a } -- watchPictures draws the fish

	local lines = Ui.make("Frame", {
		Position = UDim2.fromOffset(rowH + 2, if compact then 2 else 6),
		Size = UDim2.new(1, -(rowH + 2) - (if compact then 112 else 122), 1, if compact then -4 else -12),
		BackgroundTransparency = 1,
		Parent = row,
	}, {
		Ui.make("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})
	local function line(text: string, height: number, color: Color3, place: number)
		Ui.label(text, {
			Size = UDim2.new(1, 0, 0, height),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = color,
			LayoutOrder = place,
			Parent = lines,
		})
	end
	local tags = AnimalStats.tags(a)
	if compact then
		line(AnimalStats.name(a), 26, rarityColor, 1)
		line(
			`+{NumberFormat.short(AnimalStats.income(a))}/s  {table.concat(tags, " "):upper()}`,
			22,
			Ui.colors.money,
			2
		)
		return made
	end
	if a.size ~= "Normal" then
		table.remove(tags) -- the size is last and has its own line
		line(a.size:upper(), 22, Ui.colors.text, 3)
	end
	local special = AnimalStats.shine[a.shine or "None"].color or AnimalStats.grade[a.grade or "Good"].color
	line(table.concat(tags, " "):upper(), 22, Color3.fromHex(special), 1)
	line(AnimalStats.name(a), 28, rarityColor, 2)
	line(`+{NumberFormat.short(AnimalStats.income(a))}/s`, 26, Ui.colors.money, 4)
	return made
end

-- Each picture is a live ViewportFrame with a block model: only rows near the view have one, two built per frame,
-- and they go again a full list height away.
local function watchPictures(list: ScrollingFrame)
	task.wait() -- the first layout pass
	while openList == list do
		local top, height = list.AbsolutePosition.Y, list.AbsoluteSize.Y
		local left = 2
		for _, r in rows do
			local y, h = r.picture.AbsolutePosition.Y, r.picture.AbsoluteSize.Y
			local away = math.max(top - (y + h), y - (top + height)) -- px outside the view, negative = in it
			local view = r.picture:FindFirstChildOfClass("ViewportFrame")
			if view then
				if away > height then
					view:Destroy()
				end
			elseif left > 0 and h > 0 and away < h then
				left -= 1
				local big = table.clone(r.animal)
				big.size = "Huge" -- every picture fills its frame; the real size is in the text
				AnimalPreview(r.picture, big, { Size = UDim2.fromScale(1, 1) })
			end
		end
		task.wait()
	end
end

-- the button on the right of a row
local function action(row: Frame): { [string]: any }
	return {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, if compact then -6 else -10, 0.5, 0),
		Size = if compact then UDim2.fromOffset(100, 44) else UDim2.fromOffset(104, 50),
		Parent = row,
	}
end

-- SELL <price>. A fish that is not excess (best copy, good enough for the tank, or a keepsake: Progress never calls the
-- tree or a Christmas Egg animal excess) needs a second tap within 3 s. Returns what takes an open "SURE?" back.
local function sellButton(row: Frame, uid: string, a: any, excess: boolean): () -> ()
	local text = `SELL {NumberFormat.short(Progress.sellPrice(a))}`
	local color = if excess then Ui.colors.good else Ui.colors.orange
	local armedUntil = 0
	local props = action(row)
	local b: TextButton
	b = Ui.button(text, color, function()
		if not excess and os.clock() > armedUntil then
			armedUntil = os.clock() + 3
			b.Text, b.BackgroundColor3 = "SURE?", Ui.colors.bad
			task.delay(3, function()
				if os.clock() >= armedUntil then
					b.Text, b.BackgroundColor3 = text, color
				end
			end)
			return
		end
		armedUntil = 0
		sellRemote:FireServer(uid) -- coins fly from this button (Hud.coinPop uses Ui.pressedAt)
	end, props)
	return function()
		armedUntil = 0
		b.Text, b.BackgroundColor3 = text, color
	end
end

-- Bottom-right button: SELL n EXTRA while there is excess; else SELL <worst bag fish> (lowest income, not in
-- the tank, never a keepsake: those only from their own row); else grey. Returns the uid a tap sells (nil = excess or nothing).
local function showSellAll(b: TextButton, data: any): string?
	local excess, total = Progress.excessUids(data), 0
	for _, uid in excess do
		total += Progress.sellPrice(data.animals[uid])
	end
	local bag = AnimalStats.bag(data) -- best first
	local worst: string? = nil
	for i = #bag, 1, -1 do
		if not AnimalStats.keepsake(data.animals[bag[i]].species) then
			worst = bag[i]
			break
		end
	end
	if #excess > 0 then
		b.Text, b.BackgroundColor3 = `SELL {#excess} EXTRA  {NumberFormat.short(total)}`, Ui.colors.orange
	elseif worst then
		local a = data.animals[worst]
		b.Text = `SELL {AnimalStats.name(a)} +{NumberFormat.short(Progress.sellPrice(a))}`
		b.BackgroundColor3 = Ui.colors.orange
	else
		b.Text, b.BackgroundColor3 = if #bag == 0 then "BAG EMPTY" else "NOTHING EXTRA", Ui.colors.panelLight
	end
	b:SetAttribute("BaseColor", b.BackgroundColor3)
	return if #excess > 0 then nil else worst
end

local function render(force: boolean?)
	local list, count, sellAll, data = openList, openCount, openSellAll, State.data
	if list == nil or count == nil or sellAll == nil or data == nil then
		return
	end
	local cap = AnimalStats.penCap(data)
	local bag = AnimalStats.bag(data)
	local sig = `{table.concat(data.pens, ",")}|{cap}|{table.concat(bag, ",")}`
	if not force and sig == lastSig then
		return
	end
	lastSig = sig
	count.Text = `IN YOUR AQUARIUM  {#data.pens}/{cap}`
	for _, child in list:GetChildren() do
		if child:IsA("TextLabel") then -- the captions; the fish rows are Frames
			child:Destroy()
		end
	end
	local old = rows
	rows = {}
	-- the row of before when it shows the same (an animal never changes after its hatch), else a new one
	local function place(key: string, uid: string, order: number, addButton: (Frame) -> (() -> ())?)
		local r = old[key]
		if r then
			old[key] = nil
			r.frame.LayoutOrder = order
			if r.disarm then
				r.disarm() -- the list moved under the finger: "SURE?" starts over
			end
		else
			r = fishRow(list, data.animals[uid], order)
			r.disarm = addButton(r.frame)
		end
		rows[key] = r
	end
	local uids = table.clone(data.pens)
	table.sort(uids, function(a, b)
		local ia, ib = AnimalStats.income(data.animals[a]), AnimalStats.income(data.animals[b])
		return if ia == ib then a < b else ia > ib
	end)
	for i, uid in uids do
		place(`tank {uid}`, uid, i, function(row)
			Ui.button("PICK UP", Ui.colors.blue, function()
				storeRemote:FireServer(uid)
			end, action(row))
			return nil
		end)
	end
	if #uids == 0 then
		Ui.label("No fish yet. Catch one and place it!", { Size = UDim2.new(1, -14, 0, 60), Parent = list })
	end

	-- the bag: everything not in the tank, best first (same order as the hotbar)
	local excess = {}
	for _, uid in Progress.excessUids(data) do
		excess[uid] = true
	end
	local order = #uids + 1
	if #bag > 0 then
		Ui.label(`IN YOUR BAG  {#bag}`, {
			Size = UDim2.new(1, -14, 0, 30),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.colors.accent,
			LayoutOrder = order,
			Parent = list,
		})
	end
	for i = 1, math.min(#bag, BAG_ROWS) do
		local uid = bag[i]
		local extra = excess[uid] == true
		place(`{if extra then "extra" else "bag"} {uid}`, uid, order + i, function(row)
			return sellButton(row, uid, data.animals[uid], extra)
		end)
	end
	for _, r in old do
		r.frame:Destroy()
	end
	if #bag > BAG_ROWS then
		Ui.label(`+{#bag - BAG_ROWS} more in your Inventory`, {
			Size = UDim2.new(1, -14, 0, 30),
			TextColor3 = Ui.colors.muted,
			LayoutOrder = order + BAG_ROWS + 1,
			Parent = list,
		})
	end

	showSellAll(sellAll, data)
end

local FishPanel = {}

function FishPanel.open()
	local frame, content, close = Ui.panel(screen, "My Fish", function()
		openList, openCount, openSellAll = nil, nil, nil
		table.clear(rows)
	end, Ui.colors.orange)
	-- the centered panel becomes a drawer on the right, closed by the arrow at its left edge
	frame.AnchorPoint = Vector2.new(1, 0.5)
	frame.Position = UDim2.new(1, -10, 0.5, 0)
	compact = Ui.small()
	frame.Size = UDim2.new(0, 440, if compact then 0.96 else 0.8, 0)
	if compact then -- slim header (44 px, was 60) so the list gets the room
		local header = frame:FindFirstChild("Header") :: Frame
		header.Size = UDim2.new(1, 0, 0, 44)
		local title = header:FindFirstChildOfClass("TextLabel") :: TextLabel
		title.Position, title.Size = UDim2.fromOffset(18, 6), UDim2.new(1, -90, 0, 32)
		content.Position, content.Size = UDim2.fromOffset(14, 52), UDim2.new(1, -28, 1, -60)
	end
	local top = if compact then 28 else 34 -- list starts under the count line
	local bottom = if compact then 44 else 58 -- EQUIP BEST / SELL EXTRA height
	local x = frame:FindFirstChildOfClass("TextButton") :: TextButton
	x:Destroy()
	Ui.button(">", Ui.colors.bad, close, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(0, -8, 0.5, 0),
		Size = UDim2.fromOffset(56, 56),
		Parent = frame,
	})
	openCount = Ui.label("", {
		Size = UDim2.new(1, 0, 0, top - 6),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.colors.money,
		Parent = content,
	})
	local list = Ui.list(content, if compact then 6 else 12)
	list.Position = UDim2.fromOffset(0, top)
	list.Size = UDim2.new(1, 0, 1, -top - bottom - 10)
	Ui.make("UIPadding", { -- room for the row outlines
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
		PaddingLeft = UDim.new(0, 4),
		Parent = list,
	})
	openList = list
	Ui.button("EQUIP BEST", Ui.colors.good, function()
		bestRemote:FireServer()
	end, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(0.5, -5, 0, bottom),
		Parent = content,
	})
	local sellAll: TextButton
	local armedUntil, armedUid = 0, nil :: string?
	sellAll = Ui.button("", Ui.colors.orange, function()
		local data = State.data
		if data == nil then
			return
		end
		if #Progress.excessUids(data) > 0 then
			sellExcessRemote:FireServer()
			return
		end
		local worst = showSellAll(sellAll, data)
		if worst == nil then
			Ui.deny(sellAll)
			return
		end
		-- not excess, so like a bag row it asks "SURE?" first: tap again within 3 s, on the same fish
		-- (a catch or sale in between re-renders the button and may change the worst fish)
		if os.clock() > armedUntil or worst ~= armedUid then
			armedUntil, armedUid = os.clock() + 3, worst
			sellAll.Text, sellAll.BackgroundColor3 = "SURE?", Ui.colors.bad
			task.delay(3, function()
				if os.clock() >= armedUntil and sellAll.Parent and State.data then
					showSellAll(sellAll, State.data)
				end
			end)
			return
		end
		armedUntil = 0
		sellRemote:FireServer(worst) -- server checks the uid and prices it
	end, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.new(0.5, -5, 0, bottom),
		Parent = content,
	})
	openSellAll = sellAll
	render(true)
	task.spawn(watchPictures, list)
end

State.Changed:Connect(function()
	render(false)
end)

return FishPanel
