-- Writes docs/GOLD_PRICES.csv: everything that costs coins, level by level. Run: lune run tools/gold_sheet.luau
local fs = require("@lune/fs")
local Economy = require("../src/shared/Config/Economy")
local LureConfig = require("../src/shared/Config/Lures")
local Lures = require("../src/shared/Util/Lures")
local NumberFormat = require("../src/shared/Util/NumberFormat")

local rows = {
	"Item,Where to edit (src/shared/Config/Economy.luau),From level,To level,Price,Price (short),What the level gives",
}
local function add(item: string, where: string, from: number, to: number, price: number, gives: string)
	table.insert(rows, `{item},{where},{from},{to},{string.format("%.0f", price)},{NumberFormat.short(price)},{gives}`)
end

local up = Economy.upgrades
for i, price in up.income.prices do
	add(
		"Aquarium Ads (income)",
		"upgrades.income.prices",
		i - 1,
		i,
		price,
		`+{math.round(up.income.totals[i] * 100)}% income total`
	)
end
for i, price in up.reel.prices do
	add("Fishing Hook", "upgrades.reel.prices", i - 1, i, price, "-5% time between fish")
end
for i, price in up.pens.prices do
	add("Tank slot", "upgrades.pens.prices", i - 1, i, price, `{3 + i} slots`)
end
for i, level in Economy.pond do
	if i > 1 then
		add("Pond training", "pond[n].price", i - 2, i - 1, level.price, `{level.reach} m Reach per second`)
	end
end
for i, rod in Economy.rods do
	if i > 1 then
		local set = LureConfig.sets[rod.id]
		local typical = NumberFormat.short(Lures.typical(LureConfig.types, set))
		local gives = `{#set} lure{if #set == 1 then "" else "s"}: usually x{typical} (made for region {rod.region})`
		add("Rod: " .. rod.name, "rods[n].price", i - 2, i - 1, rod.price, gives)
	end
end
for i, price in up.water.prices do
	add("Tank water", "upgrades.water.prices", i - 1, i, price, "new water look")
end
for i, price in up.plants.prices do
	add("Tank plants", "upgrades.plants.prices", i - 1, i, price, "new plants look")
end
fs.writeFile("docs/GOLD_PRICES.csv", table.concat(rows, "\n") .. "\n")
print(`{#rows - 1} rows`)
