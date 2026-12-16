--!strict
-- Coin purchases (upgrades, rods) and selling spare animals. Prices come from AnimalStats.upgradeCost (Config/Economy + Formulas).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Analytics = require(script.Parent.Parent.Analytics)
local DataService = require(script.Parent.DataService)
local ZooService = require(script.Parent.ZooService)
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
	ZooService.accrue(player)
	if data.coins < cost then
		Net.fire(player, "Notify", { kind = "bad", text = `Need {NumberFormat.short(cost)} coins.` })
		return
	end
	local total = 0
	for _, lvl in data.upgrades do
		total += lvl
	end
	local firstUpgrade = total == 0
	data.coins -= cost
	data.upgrades[id] = level + 1
	if id == "pens" or id == "income" then
		ZooService.refresh(player) -- new slot / new multiplier changes the rate
	end
	DataService.markDirty(player)
	local text = if id == "rod"
		then `Equipped the {AnimalStats.rod(data).name}!`
		else `Upgraded {id} to level {level + 1}!`
	Net.fire(player, "Notify", { kind = "good", text = text })
	if firstUpgrade then
		Analytics.onboarding(player, 4, "FirstUpgrade")
	end
end

-- Sells every animal that is not in a pen and not locked, for Economy.sellSeconds of its income.
local function onSell(player: Player)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	local placed = {}
	for _, uid in data.pens do
		placed[uid] = true
	end
	local total, n = 0, 0
	for uid, a in data.animals do
		if not placed[uid] and not a.locked then
			total += AnimalStats.sellValue(a)
			n += 1
			data.animals[uid] = nil
		end
	end
	if n == 0 then
		Net.fire(player, "Notify", { kind = "bad", text = "Nothing to sell: every animal is in a pen." })
		return
	end
	ZooService.accrue(player)
	data.coins += total
	data.stats.coinsEarned += total
	DataService.markDirty(player)
	Net.fire(player, "Notify", {
		kind = "good",
		text = `Sold {n} {if n == 1 then "animal" else "animals"} for {NumberFormat.short(total)} coins.`,
	})
end

local EconomyService = {}

function EconomyService.start()
	Net.on("BuyUpgrade", 5, function(id)
		return type(id) == "string" and Economy.upgrades[id] ~= nil
	end, onBuy)
	Net.on("SellExtras", 1, function()
		return true
	end, onSell)
	-- Expand Tank stand in front of each aquarium: only its owner can buy
	for _, plot in WorldService.allPlots() do
		plot.expandPrompt.Triggered:Connect(function(player)
			if plot.owner == player then
				onBuy(player, "pens")
			end
		end)
	end
end

return EconomyService
