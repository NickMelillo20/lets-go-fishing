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

	test("funnel: steps are in the order players reach them", function()
		local order = {
			"first_coins_earned",
			"first_playtime_gift_claimed",
			"first_quest_claimed",
			"first_upgrade_bought",
			"first_rod_bought",
			"first_pond_upgrade",
			"reached_region_2",
			"reached_region_3",
			"ten_minutes_played",
			"reached_region_5",
			"thirty_minutes_played",
			"reached_region_8",
			"one_hour_played",
		}
		for i = 2, #order do
			assert(Funnel.stepIndex(order[i]) == Funnel.stepIndex(order[i - 1]) + 1, order[i])
		end
		assert(#Funnel.STEPS == 19)
	end)

	test("funnel: timeBand edges", function()
		assert(Funnel.timeBand(0) == "0-1m" and Funnel.timeBand(59) == "0-1m")
		assert(Funnel.timeBand(60) == "1-5m" and Funnel.timeBand(300) == "5-15m")
		assert(Funnel.timeBand(900) == "15-60m" and Funnel.timeBand(3599) == "15-60m")
		assert(Funnel.timeBand(3600) == "1h+")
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
