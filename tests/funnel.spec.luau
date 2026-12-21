local Funnel = require("../src/shared/Util/Funnel")

return function(test)
	test("funnel: step index is the list position, unknown is nil", function()
		assert(Funnel.stepIndex("joined") == 1)
		assert(Funnel.stepIndex("one_hour_played") == #Funnel.STEPS)
		assert(Funnel.stepIndex("nope") == nil)
		local seen = {}
		for _, n in Funnel.STEPS do
			assert(not seen[n], n)
			seen[n] = true
		end
	end)

	test("funnel: regionIndex counts unlocked depths", function()
		local depths = { 0, 250, 1000, 2500 }
		assert(Funnel.regionIndex(0, depths) == 1)
		assert(Funnel.regionIndex(1000, depths) == 3)
		assert(Funnel.regionIndex(9e9, depths) == 4)
	end)

	test("funnel: fields sorted, at most 3, strings", function()
		local f = Funnel.fields({ b = 2, a = "x", c = 3, d = 4 })
		assert(#f == 3 and f[1] == "x" and f[2] == "2" and f[3] == "3")
		assert(#Funnel.fields(nil) == 0)
	end)

	test("funnel: limiter allows the burst, then refills", function()
		local s = { tokens = 2, at = 0 }
		assert(Funnel.allow(s, 0, 6, 2))
		assert(Funnel.allow(s, 0, 6, 2))
		assert(not Funnel.allow(s, 0, 6, 2))
		assert(Funnel.allow(s, 10, 6, 2)) -- 6/min = 1 token per 10 s
	end)
end
