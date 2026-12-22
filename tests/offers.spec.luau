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

	test("offers: three limited offers; perk offers match a pass and are cheaper", function()
		local byId = {}
		for _, list in { Shop.robux, Shop.passes } do
			for _, item in list do
				byId[item.id] = item
			end
		end
		assert(#Shop.offers == 3)
		for i, id in { "superCast5Sale", "fastRevealSale", "reach2xSale" } do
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
		assert(byId.fastReveal.robux == 149 and byId.reach2x.robux == 99 and type(byId.reach2x.gamePassId) == "number")
		assert(byId.fastRevealSale.robux == 100 and byId.reach2xSale.robux == 49)
		-- the HUD card: 5 Super Lucky Casts at 10 Robux, the normal pack's price struck through
		local sale, normal = byId.superCast5Sale, byId.superCast5
		assert(sale.robux == 10 and sale.was == normal.robux and normal.robux == 99)
		assert(sale.grants.superCast == 5 and sale.image == normal.image and sale.productId == 3749200396)
		assert(byId.luckPack5 == nil)
	end)

	test("boost prices: 3 h packs 99, both for 3 h 149, both for 6 h 249; bundles lead the list", function()
		local byId, at = {}, {}
		for i, item in Shop.robux do
			byId[item.id], at[item.id] = item, i
		end
		local H = 3600
		assert(byId.coins3.robux == 99 and byId.luck3.robux == 99)
		assert(byId.bundle3.robux == 149 and byId.bundle3.grants.luck == 3 * H and byId.bundle3.grants.coins == 3 * H)
		assert(byId.bundle6.robux == 249 and byId.bundle6.grants.luck == 6 * H)
		assert(byId.bundle1.featured == true)
		for id, i in at do
			if not byId[id].limited and id:sub(1, 6) ~= "bundle" then
				assert(i > at.bundle6, `{id} is listed before the bundles`)
			end
		end
		assert(at.bundle1 < at.bundle3 and at.bundle3 < at.bundle6)
		local ids = {}
		for _, item in Shop.robux do -- one product per item, except products not created yet (0)
			if item.productId ~= 0 then
				assert(not ids[item.productId], `{item.id} shares a product id`)
				ids[item.productId] = true
			end
		end
	end)

	test("Prismatic Egg: 999 Robux product that grants 10 eggs", function()
		local item
		for _, i in Shop.robux do
			if i.id == "prismaticEggs10" then
				item = i
			end
		end
		assert(item and item.robux == 999 and item.grants.prismaticEggs == 10)
	end)

	test("Lucky Boost: 5 Robux, 5 minutes of luck, a regular boost product", function()
		local item
		for _, i in Shop.robux do
			if i.id == "luckyBoost" then
				item = i
			end
		end
		assert(item and item.robux == 5 and item.grants.luck == 300 and not item.limited and not item.perk)
		assert(type(item.productId) == "number" and type(item.image) == "string" and type(item.desc) == "string")
	end)

	test("perkMult: x2 Reach only while the perk is on", function()
		local Formulas = require("../src/shared/Util/Formulas")
		assert(Formulas.perkMult(true, 2) == 2 and Formulas.perkMult(false, 2) == 1 and Formulas.perkMult(nil, 2) == 1)
	end)
end
