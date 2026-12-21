local Economy = require("../src/shared/Config/Economy")

return function(test)
	test("invariants: pond has 16 levels, prices and reach strictly rising", function()
		local pond = Economy.pond
		assert(#pond == 16)
		for i = 2, #pond do
			assert(pond[i].reach > pond[i - 1].reach, `pond reach not rising at {i}`)
			if i > 2 then
				assert(pond[i].price > pond[i - 1].price, `pond price not rising at {i}`)
			end
		end
		assert(pond[2].price > pond[1].price)
	end)

	test("invariants: rods never lose luck, real <= luck, prices rise", function()
		local rods = Economy.rods
		for i, rod in rods do
			assert(rod.real >= 1 and rod.real <= rod.luck, `{rod.id}: real outside 1..luck`)
			if i > 1 then
				assert(rod.luck >= rods[i - 1].luck, `{rod.id}: luck below previous rod`)
			end
			if i > 2 then
				assert(rod.price > rods[i - 1].price, `{rod.id}: price not rising`)
			end
		end
	end)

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
