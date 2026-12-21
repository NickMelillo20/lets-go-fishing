local Starter = require("../src/shared/Util/Starter")

return function(test)
	test("starter: the first dive is never boosted, later dives boost a share of swimmers", function()
		assert(Starter.forcedOrder(0, 0, 0) == nil)
		assert(
			Starter.forcedOrder(1, 0, 0) == Starter.MIN_ORDER and Starter.forcedOrder(5, 0, 0.2) == Starter.MIN_ORDER
		)
		assert(Starter.forcedOrder(1, 0, 0.9) == nil)
	end)

	test("starter: after a Mythic+ catch nothing is forced", function()
		assert(Starter.forcedOrder(1, 1, 0) == nil and Starter.forcedOrder(40, 2, 0) == nil)
	end)
end
