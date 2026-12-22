--!strict
-- Coin purchases (upgrades, rods). Prices come from AnimalStats.upgradeCost (Config/Economy + Formulas).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local AnalyticsService = require(script.Parent.AnalyticsService)
local DataService = require(script.Parent.DataService)
local AquariumService = require(script.Parent.AquariumService)
local WorldService = require(script.Parent.WorldService)
local Net = require(script.Parent.Parent.Net)

local function onBuy(player: Player, id: string)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	local level = data.upgrades[id]
	local cost = AnimalStats.upgradeCost(id, level)
	if cost == nil then
		return
	end
	AquariumService.accrue(player)
	if data.coins < cost then
		AnalyticsService.count(player, "upgrade_refused", { a_upgrade = id })
		Net.fire(player, "Notify", { kind = "bad", text = `Need {NumberFormat.short(cost)} coins.` })
		return
	end
	data.coins -= cost
	data.upgrades[id] = level + 1
	if id == "rod" then
		data.rodEquipped = level + 2 -- a new rod goes straight into the hand
	end
	if id == "pens" then
		data.stats.capacityUpgrades += 1
		local plot = WorldService.plotOf(player)
		local burst = plot and plot.expandStand:FindFirstChild("Burst")
		if burst then
			(burst :: ParticleEmitter):Emit(40)
		end
	end
	local aquarium = id == "water" or id == "plants"
	if aquarium then
		data.stats.aquariumUpgrades += 1
	end
	if id == "pens" or id == "income" or aquarium then
		AquariumService.refresh(player) -- new slot / multiplier / tank look changes the rate or visuals
	end
	DataService.markDirty(player)
	local water, plants = AnimalStats.water(data), AnimalStats.plants(data)
	local text = if id == "rod"
		then `Equipped the {AnimalStats.rod(data).name}!`
		elseif id == "pens" then `🐟 Aquarium upgraded! {AnimalStats.penCap(data)} slots`
		elseif id == "water" then `💧 New water: {water.name}! +{math.floor(water.coins * 100 + 0.5)}% coins`
		elseif id == "plants" then `🌿 New plants: {plants.name}! +{math.floor(plants.luck * 100 + 0.5)}% luck`
		elseif id == "polish" then `Shiny Polish level {level + 1}!`
		else `Upgraded {id} to level {level + 1}!`
	-- routine: the client shows juice, not a banner, for "good"
	Net.fire(player, "Notify", { kind = "good", text = text })
	AnalyticsService.sink(player, id, cost, { level = level + 1 })
end

local EconomyService = {}

function EconomyService.start()
	Net.on("BuyUpgrade", 5, function(id)
		return type(id) == "string" and Economy.upgrades[id] ~= nil
	end, onBuy)
	Net.on("EquipRod", 5, function(index)
		return type(index) == "number" and index == math.floor(index) and index >= 1 and index <= #Economy.rods
	end, function(player, index)
		local data = DataService.get(player)
		if data == nil or index > data.upgrades.rod + 1 or index == data.rodEquipped then
			return -- only rods the player owns
		end
		data.rodEquipped = index
		AnalyticsService.count(player, "rod_equipped", { a_rod = Economy.rods[index].name })
		DataService.markDirty(player)
	end)
	-- The stand in front of each aquarium opens the client's Aquarium Upgrades panel, which buys
	-- through BuyUpgrade: onBuy only ever touches the caller's own data.
end

return EconomyService
