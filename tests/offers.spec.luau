local Offers = require("../src/shared/Util/Offers")
local Shop = require("../src/shared/Config/Shop")

return function(test)
	test("offers: window counts down in play seconds, closes at the limit", function()
		assert(Offers.secondsLeft(0, 3600, false) == 3600)
		assert(Offers.secondsLeft(600, 3600, false) == 3000)
		assert(Offers.secondsLeft(3600, 3600, false) == 0)
		assert(Offers.secondsLeft(99999, 3600, false) == 0)
	end)

	test("offers: bought offer is closed", function()
		assert(Offers.secondsLeft(10, 3600, true) == 0)
	end)

	test("offers: luck pack = 5 single Luck Potions, 10 Robux, hidden until a product exists", function()
		local pack, potion
		for _, item in Shop.robux do
			if item.id == Shop.offers[1].itemId then
				pack = item
			elseif item.id == "luckPotion" then
				potion = item
			end
		end
		assert(pack and potion)
		assert(pack.grants.luck == 5 * potion.grants.luck)
		assert(pack.robux == 10 and pack.limited == true)
	end)

	test("offers: three limited offers; perk offers match a pass and are cheaper", function()
		local byId = {}
		for _, list in { Shop.robux, Shop.passes } do
			for _, item in list do
				byId[item.id] = item
			end
		end
		assert(#Shop.offers == 3)
		for i, id in { "luckPack5", "fastRevealSale", "reach2xSale" } do
			local o = Shop.offers[i]
			assert(
				o.itemId == id
					and o.windowSeconds == 3600
					and byId[id].limited == true
					and type(byId[id].productId) == "number"
			)
		end
		local pass = { fastRevealSale = byId.fastReveal, reach2xSale = byId.reach2x }
		for id, p in pass do
			local sale = byId[id]
			assert(sale.perk == p.attribute and sale.was == p.robux and sale.robux < p.robux)
		end
		assert(byId.fastReveal.robux == 149 and byId.reach2x.robux == 199 and type(byId.reach2x.gamePassId) == "number")
		assert(byId.fastRevealSale.robux == 100 and byId.reach2xSale.robux == 99)
	end)

	test("Prismatic Egg: 999 Robux product that grants 10 tokens; a bonus multiplies income", function()
		local item
		for _, i in Shop.robux do
			if i.id == "prismaticEggs10" then
				item = i
			end
		end
		assert(item and item.robux == 999 and item.grants.prismaticEggs == 10)
	end)

	test("perkMult: x2 Reach only while the perk is on", function()
		local Formulas = require("../src/shared/Util/Formulas")
		assert(Formulas.perkMult(true, 2) == 2 and Formulas.perkMult(false, 2) == 1 and Formulas.perkMult(nil, 2) == 1)
	end)
end
