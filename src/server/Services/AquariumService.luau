--!strict
-- Pens and income. Income is timestamp-based: one 1 s loop for all players adds
-- rate * elapsed, and accrue() runs before any spend or rate change. No per-animal loops.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local AnimalBuilder = require(ReplicatedStorage.Shared.Visual.AnimalBuilder)
local Christmas = require(ReplicatedStorage.Shared.Config.Christmas)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Formulas = require(ReplicatedStorage.Shared.Util.Formulas)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local AnalyticsService = require(script.Parent.AnalyticsService)
local DataService = require(script.Parent.DataService)
local WorldService = require(script.Parent.WorldService)
local Net = require(script.Parent.Parent.Net)
local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)
local Decorations = require(ReplicatedStorage.Shared.Visual.Decorations)
local Plants = require(ReplicatedStorage.Shared.Visual.Plants)
local Aquarium = require(ReplicatedStorage.Shared.Config.Aquarium)

local rates: { [Player]: number } = {}

local AquariumService = {}

local function label(parent: Instance, text: string, color: Color3, pos: UDim2, size: UDim2)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = color
	l.Text = text
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromHex("#14161F")
	stroke.Parent = l
	l.Position = pos
	l.Size = size
	l.Parent = parent
end

-- Water tint and plants from the owner's aquarium upgrades (Config/Aquarium).
local function refreshTank(plot: WorldService.Plot, data: any)
	local upgrades = data.upgrades or {}
	local waterLevel = math.clamp(upgrades.water or 0, 0, #Aquarium.water - 1)
	local waterColor = Color3.fromHex(Aquarium.water[waterLevel + 1].color)
	local prevWater = plot.water:GetAttribute("Level")
	WorldService.tintWater(plot, waterColor)
	plot.water:SetAttribute("Level", waterLevel)
	if prevWater ~= nil and prevWater ~= waterLevel then -- nil = just loaded: no party on join
		WorldService.celebrate(plot, waterColor)
	end

	local level = math.clamp(upgrades.plants or 0, 0, #Aquarium.plants - 1)
	local prevPlants = plot.plants:GetAttribute("Level")
	if prevPlants == level then
		return -- unchanged: don't rebuild (refresh runs on every placement)
	end
	plot.plants:ClearAllChildren()
	plot.plants:SetAttribute("Level", level)
	if prevPlants ~= nil then
		WorldService.celebrate(plot, Color3.fromHex("#7CFF4F"))
	end
	local kinds = Aquarium.plants[level + 1].kinds
	if #kinds == 0 then
		return
	end
	local rng = Random.new(plot.index) -- same plants every rebuild of this plot
	local grow = 0.9 + level * 0.12 -- each tier's plants are bigger, not just more
	for i, spot in WorldService.plantSpots(plot, math.min(6 + level * 2, 14)) do
		-- newest kind first and most often, so each tier's new plant is what you notice
		local model = Plants.build(kinds[#kinds - (i - 1) % #kinds], rng)
		model:ScaleTo(model:GetScale() * grow)
		local h = model:GetExtentsSize().Y
		if h > 11 then -- stay under the water surface (water is 12.4 tall)
			model:ScaleTo(model:GetScale() * 11 / h)
		end
		model:PivotTo(plot.base.CFrame * spot)
		model.Parent = plot.plants
	end
end

local function refreshVisuals(player: Player, data: any)
	local plot = WorldService.plotOf(player)
	if plot == nil then
		return
	end
	-- only what changed: a rebuilt model would send every fish back to its start spot
	for _, model in plot.animals:GetChildren() do
		if not table.find(data.pens, model.Name) then
			model:Destroy()
		end
	end
	WorldService.setPlotIncome(player, AnimalStats.playerRate(data))
	local cap = AnimalStats.penCap(data)
	local cost = AnimalStats.upgradeCost("pens", data.upgrades.pens)
	plot.expandLabel.Text = `🐟 {#data.pens}/{cap} SLOTS USED\n`
		.. (if cost then `Next: {cap + 1} slots for 💰 {NumberFormat.short(cost)}` else "MAX CAPACITY")

	plot.decor:ClearAllChildren()
	local d = 0
	for _, dec in Cosmetics.decorations do
		if data.decorations[dec.id] then
			d += 1
			local model = Decorations.build(dec)
			model:PivotTo(plot.base.CFrame * WorldService.decorSpot(plot, d))
			model.Parent = plot.decor
		end
	end

	refreshTank(plot, data)

	local best: any, bestIncome = nil, 0
	for i, uid in data.pens do
		local a = data.animals[uid]
		if a == nil then
			continue
		end
		local income = AnimalStats.income(a)
		if best == nil or income > bestIncome then
			best, bestIncome = a, income
		end
		if plot.animals:FindFirstChild(uid) then
			continue
		end
		local model = AnimalBuilder.build(a.species, AnimalStats.size[a.size].scale, a.mutation)
		model.Name = uid
		AnimalBuilder.applyShine(model, a.shine)
		local spot = data.spots[uid] or WorldService.defaultSpot(plot, i)
		model:PivotTo(plot.base.CFrame * CFrame.new(spot.x, plot.base.Size.Y / 2, spot.z))
		local height = model:GetExtentsSize().Y

		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(8, 3.2)
		gui.StudsOffsetWorldSpace = Vector3.new(0, height + 1.8, 0)
		gui.MaxDistance = 120 -- readable from the plot road
		gui.Adornee = model.PrimaryPart
		gui.Parent = model
		local rarity = AnimalStats.rarity[a.rarity]
		local tags = AnimalStats.tags(a)
		table.insert(tags, a.rarity)
		local rarityColor = Color3.fromHex(rarity.color)
		label(gui, AnimalStats.name(a), rarityColor, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.3))
		label(gui, table.concat(tags, " • "), rarityColor, UDim2.fromScale(0, 0.3), UDim2.fromScale(1, 0.22))
		-- $/s is the line players compare across plots: biggest line
		label(
			gui,
			`+{NumberFormat.short(income)}/s`,
			Color3.fromHex("#7CFF4F"),
			UDim2.fromScale(0, 0.52),
			UDim2.fromScale(1, 0.48)
		)

		model.Parent = plot.animals
	end

	-- hero stand: a still copy of the top earner on the glowing pedestal at the tank front
	if best == nil then
		plot.heroModel:ClearAllChildren()
		plot.heroName.Text = "Place a fish!"
		plot.heroName.TextColor3 = Color3.new(1, 1, 1)
		plot.heroRate.Text = ""
		plot.heroTop.Color = Color3.fromHex("#B0B4C8")
		return
	end
	local color = Color3.fromHex(AnimalStats.rarity[best.rarity].color)
	plot.heroTop.Color = color
	plot.heroName.Text = AnimalStats.name(best)
	plot.heroName.TextColor3 = color
	plot.heroRate.Text = `+{NumberFormat.short(bestIncome)}/s`
	-- same look as the copy that stands there: keep it (refresh runs on every placement)
	local look = `{best.species}|{best.mutation}|{best.shine or "None"}`
	local old = plot.heroModel:FindFirstChildWhichIsA("Model")
	if old and old:GetAttribute("Look") == look then
		return
	end
	plot.heroModel:ClearAllChildren()
	local hero = AnimalBuilder.build(best.species, 1, best.mutation)
	hero:SetAttribute("Look", look)
	AnimalBuilder.applyShine(hero, best.shine)
	hero:ScaleTo(hero:GetScale() * 5.5 / math.max(hero:GetExtentsSize().Magnitude, 0.1)) -- every hero fits the pedestal
	-- side-on 3/4 view toward the road (heads point -Z), bottom resting on the pedestal top
	local top = plot.heroAnchor.Position - Vector3.new(0, 0.1, 0)
	hero:PivotTo(CFrame.new(top) * CFrame.Angles(0, math.rad(-60), 0))
	local box, size = hero:GetBoundingBox()
	hero:PivotTo(hero:GetPivot() + top - (box.Position - Vector3.new(0, size.Y / 2, 0)))
	hero.Parent = plot.heroModel
end

-- Credit income earned since lastCollect at the current rate. Call before spending or changing the rate.
function AquariumService.accrue(player: Player)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	local now = os.time()
	-- shortcut: the coin boost applies to the whole interval since lastCollect (at most ~1 s off at expiry)
	local earned = Formulas.accrued(rates[player] or 0, data.lastCollect, now)
		* Progress.coinMult(data, now, player:GetAttribute("WithFriend") == true)
	data.lastCollect = now
	if earned > 0 then
		data.coins += earned
		data.stats.coinsEarned += earned
		DataService.markLight(player) -- coins and stats only: no whole-save sync every second
	end
end

-- Recompute rate and visuals after pens, slots or multipliers change. bestFirst = "fill with best".
function AquariumService.refresh(player: Player, bestFirst: boolean?)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	AquariumService.accrue(player)
	data.pens = if bestFirst then AnimalStats.bestPens(data) else AnimalStats.cleanPens(data)
	rates[player] = AnimalStats.playerRate(data)
	refreshVisuals(player, data)
	DataService.markDirty(player)
end

local function notify(player: Player, kind: string, text: string)
	Net.fire(player, "Notify", { kind = kind, text = text })
end

-- The player drops an animal they own at (x, z) on their aquarium floor (studs from its center) while
-- standing in their own aquarium. Full: replaceUid (a placed animal) goes back to the inventory, else
-- the animal stays in the inventory. Nothing is ever deleted here.
local function onPlace(player: Player, uid: string, x: number, z: number, replaceUid: string?)
	local data = DataService.get(player)
	local plot = WorldService.plotOf(player)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if data == nil or plot == nil or hrp == nil or data.animals[uid] == nil or table.find(data.pens, uid) then
		return
	end
	if not WorldService.inPlot(plot, hrp.Position) then
		notify(player, "bad", "Walk into your aquarium to place it!")
		return
	end
	-- the spot must be on your floor, inside the glass, and near you
	local half = plot.base.Size / 2 - Vector3.new(2, 0, 2)
	local world = plot.base.CFrame:PointToWorldSpace(Vector3.new(x, 0, z))
	local flat = Vector3.new(world.X - hrp.Position.X, 0, world.Z - hrp.Position.Z)
	if math.abs(x) > half.X or math.abs(z) > half.Z or flat.Magnitude > 16 then
		notify(player, "bad", "Place it inside your aquarium, near you.")
		return
	end
	AquariumService.accrue(player)
	data.pens = AnimalStats.cleanPens(data)
	if #data.pens >= AnimalStats.penCap(data) then
		local i = replaceUid and table.find(data.pens, replaceUid)
		if not i then
			notify(player, "bad", "Aquarium full! Upgrade capacity, swap a fish, or keep it in your inventory.")
			return
		end
		if
			data.animals[uid].species ~= Christmas.tree -- the tree is placed for its Prismatic luck
			and AnimalStats.income(data.animals[uid]) <= AnimalStats.income(data.animals[replaceUid :: string])
		then
			notify(player, "info", "It earns less than every fish in your aquarium, so it stays in your bag.")
			return
		end
		data.pens[i] = uid
		AnalyticsService.count(player, "tank_change", { a_action = "swapped", b_rarity = data.animals[uid].rarity })
		data.spots[replaceUid :: string] = nil
		notify(player, "good", `{AnimalStats.name(data.animals[replaceUid :: string])} moved to your inventory.`)
	else
		table.insert(data.pens, uid)
		AnalyticsService.count(player, "tank_change", { a_action = "placed", b_rarity = data.animals[uid].rarity })
	end
	data.spots[uid] = { x = math.floor(x * 10) / 10, z = math.floor(z * 10) / 10 }
	local a = data.animals[uid]
	rates[player] = AnimalStats.playerRate(data)
	data.stats.bestIncome = math.max(data.stats.bestIncome, rates[player])
	refreshVisuals(player, data)
	DataService.markDirty(player)
	notify(player, "good", `Placed {AnimalStats.name(a)}! +{NumberFormat.short(AnimalStats.income(a))}/s`)
end

-- Move a placed animal back to the inventory.
local function onStore(player: Player, uid: string)
	local data = DataService.get(player)
	local i = data and table.find(data.pens, uid)
	if data == nil or i == nil then
		return
	end
	AquariumService.accrue(player)
	table.remove(data.pens, i)
	AnalyticsService.count(player, "tank_change", { a_action = "stored", b_rarity = data.animals[uid].rarity })
	data.spots[uid] = nil
	AquariumService.refresh(player)
end

-- Removes bag fish (never tank fish) and pays for them, in one step with no yield. Returns the coins paid.
local function sell(player: Player, data: any, uids: { string }): number
	local total = 0
	for _, uid in uids do
		local a = data.animals[uid]
		if a and not table.find(data.pens, uid) then
			total += Progress.sellPrice(a)
			data.animals[uid] = nil
			data.spots[uid] = nil
		end
	end
	if total > 0 then
		data.coins += total
		data.stats.coinsEarned += total
		AnalyticsService.source(player, "sell_fish", total)
		DataService.markDirty(player)
	end
	return total
end

-- Bag fish (not in the tank) for Formulas.bagOverflow / bagTrim, `skip` left out.
local function bagFish(data: any, skip: string?): { any }
	local out = {}
	for uid, a in data.animals do
		-- keepsakes take no bag room and are never sold by a full bag
		if uid ~= skip and not AnimalStats.keepsake(a.species) and not table.find(data.pens, uid) then
			table.insert(out, { uid = uid, income = AnimalStats.income(a), order = AnimalStats.rarity[a.rarity].order })
		end
	end
	return out
end

-- Economy.bag: a new catch (already in data.animals) over the limit sells the worst bag fish or itself. No yield.
-- Returns how many fish were sold, the coins, and whether the catch itself went.
function AquariumService.fitBag(player: Player, data: any, uid: string, newEntry: boolean): (number, number, boolean)
	local a = data.animals[uid]
	if a == nil or AnimalStats.keepsake(a.species) then
		return 0, 0, false
	end
	local catch =
		{ uid = uid, income = AnimalStats.income(a), order = AnimalStats.rarity[a.rarity].order, newEntry = newEntry }
	local uids = Formulas.bagOverflow(bagFish(data, uid), catch, Economy.bag.max)
	if #uids == 0 then
		return 0, 0, false
	end
	AnalyticsService.count(player, "fish_sold", { a_how = "bag_full" }, #uids)
	return #uids, sell(player, data, uids), uids[1] == uid
end

local function onSellFish(player: Player, uid: string)
	local data = DataService.get(player)
	local a = data and data.animals[uid]
	if data == nil or a == nil then
		return
	end
	local coins = sell(player, data, { uid })
	if coins > 0 then
		AnalyticsService.count(player, "fish_sold", { a_how = "one" })
		notify(player, "good", `Sold {AnimalStats.name(a)} for 💰 {NumberFormat.short(coins)}!`)
	end
end

local lastExcess: { [Player]: number } = {}
local function onSellExcess(player: Player)
	local data = DataService.get(player)
	if data == nil or os.clock() - (lastExcess[player] or -math.huge) < 1 then -- one bulk sale per second
		return
	end
	lastExcess[player] = os.clock()
	local uids = Progress.excessUids(data)
	local coins = sell(player, data, uids)
	if coins > 0 then
		AnalyticsService.count(player, "fish_sold", { a_how = "all_extra" }, #uids)
		Net.fire(player, "SoldFish", { count = #uids, coins = coins }) -- the client's big center popup
	else
		notify(player, "info", "No excess fish to sell.")
	end
end

function AquariumService.start()
	local function finite(n: any): boolean
		return type(n) == "number" and n == n and math.abs(n) < 1e6
	end
	Net.on("PlaceFish", 4, function(uid, x, z, replaceUid)
		return type(uid) == "string"
			and #uid <= 64
			and finite(x)
			and finite(z)
			and (replaceUid == nil or (type(replaceUid) == "string" and #replaceUid <= 64))
	end, onPlace)
	Net.on("StoreFish", 4, function(uid)
		return type(uid) == "string" and #uid <= 64
	end, onStore)
	Net.on("SellFish", 4, function(uid)
		return type(uid) == "string" and #uid <= 64
	end, onSellFish)
	Net.on("SellExcess", 2, function()
		return true
	end, onSellExcess)
	Net.on("PlaceBest", 1, function()
		return true
	end, function(player)
		local data = DataService.get(player)
		if data then
			for i, uid in AnimalStats.bestPens(data) do
				if not data.spots[uid] then
					local plot = WorldService.plotOf(player)
					data.spots[uid] = if plot then WorldService.defaultSpot(plot, i) else nil
				end
			end
		end
		AquariumService.refresh(player, true)
		AnalyticsService.count(player, "tank_change", { a_action = "fill_best" })
	end)

	DataService.onLoaded(function(player, data)
		local now = os.time()
		data.pens = AnimalStats.cleanPens(data)
		local over = Formulas.bagTrim(bagFish(data), Economy.bag.max) -- saves from before the bag limit
		if #over > 0 then
			local coins = sell(player, data, over)
			warn(`[AquariumService] {player.UserId}: bag over {Economy.bag.max}, auto-sold {#over} fish`)
			Net.fire(player, "SoldFish", { count = #over, coins = coins })
		end
		local rate = AnimalStats.playerRate(data)
		rates[player] = rate
		-- lastCollect too: a session that ended without PlayerRemoving (server crash, save opened on another server)
		-- never wrote lastLogout, so the old one paid offline income for time already earned online (QA 2026-12-21)
		local since = math.max(data.lastLogout, data.lastCollect)
		if since > 0 then
			local earned = Formulas.offlineEarnings(rate, since, now, Economy.offline)
			if earned >= 1 then
				data.coins += earned
				data.stats.coinsEarned += earned
				Net.fire(player, "Notify", {
					kind = "info",
					text = `While you were away your aquarium earned {NumberFormat.short(earned)} coins!`,
				})
			end
		end
		data.lastCollect = now
		refreshVisuals(player, data)
		DataService.markDirty(player)
	end)

	DataService.onRelease(function(player)
		AquariumService.accrue(player)
		rates[player] = nil
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastExcess[player] = nil
		task.defer(function() -- after DataService's release callback has accrued
			rates[player] = nil
		end)
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			for player in rates do
				local ok, err = pcall(function() -- one player's error must not stop everyone's income
					AquariumService.accrue(player)
					local data = DataService.get(player)
					if data then
						data.stats.playSeconds += 1 -- synced with the next change; gates the Robux shop
						if Progress.playtimeTick(data, os.time(), 1) then
							DataService.markDirty(player)
						end
					end
				end)
				if not ok then
					warn(`[AquariumService] income tick for {player.UserId}: {err}`)
				end
			end
		end
	end)
end

return AquariumService
