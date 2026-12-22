local Economy = require("../src/shared/Config/Economy")
local Eggs = require("../src/shared/Config/Eggs")
local LureConfig = require("../src/shared/Config/Lures")
local Formulas = require("../src/shared/Util/Formulas")
local Lures = require("../src/shared/Util/Lures")

local TYPES = LureConfig.types

return function(test)
	test("invariants: pond has 20 levels, prices and reach strictly rising", function()
		local pond = Economy.pond
		assert(#pond == 20)
		for i = 2, #pond do
			assert(pond[i].reach > pond[i - 1].reach, `pond reach not rising at {i}`)
			if i > 2 then
				assert(pond[i].price > pond[i - 1].price, `pond price not rising at {i}`)
			end
		end
		assert(pond[2].price > pond[1].price)
	end)

	test(
		"invariants: a newer rod never suits a region worse, typical and best lure totals never drop, prices rise",
		function()
			local rods = Economy.rods
			for i, rod in rods do
				if i > 1 then
					local set, before = LureConfig.sets[rod.id], LureConfig.sets[rods[i - 1].id]
					for region = 1, #Eggs do
						local fit = Formulas.rodFit(rods, i, region, Economy.rodStep, Economy.rodFloor)
						local old = Formulas.rodFit(rods, i - 1, region, Economy.rodStep, Economy.rodFloor)
						assert(fit >= old, `{rod.id}: worse than the previous rod in region {region}`)
					end
					assert(
						Lures.typical(TYPES, set) > Lures.typical(TYPES, before),
						`{rod.id}: usual total below previous rod`
					)
					assert(
						Lures.best(TYPES, set) >= Lures.best(TYPES, before),
						`{rod.id}: best total below previous rod`
					)
				end
				if i > 2 then
					assert(rod.price > rods[i - 1].price, `{rod.id}: price not rising`)
				end
			end
		end
	)

	test("invariants: pen prices strictly rising", function()
		local prices = Economy.upgrades.pens.prices
		for i = 2, #prices do
			assert(prices[i] > prices[i - 1], `pens price not rising at {i}`)
		end
	end)

	test("invariants: pond prices rise and the first one is no dearer than the first tank slot", function()
		assert(Economy.pond[2].price <= Economy.upgrades.pens.prices[1], "first pond level is an early buy")
		for i = 3, #Economy.pond do
			assert(Economy.pond[i].price > Economy.pond[i - 1].price, `pond price not rising at {i}`)
		end
	end)
end
