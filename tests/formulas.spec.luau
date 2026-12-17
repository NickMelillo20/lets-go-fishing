local Formulas = require("../src/shared/Util/Formulas")
local Quests = require("../src/shared/Config/Quests")

return function(test)
	test("milestoneAt: every 5 to 20, then every 10", function()
		local m = { every = 5, upTo = 20, thenEvery = 10 }
		local got = {}
		for k = 1, 6 do
			got[k] = Formulas.milestoneAt(k, m)
		end
		assert(table.concat(got, ",") == "5,10,15,20,30,40", table.concat(got, ","))
	end)

	test("expCost", function()
		assert(Formulas.expCost(25, 2.2, 0) == 25)
		assert(Formulas.expCost(25, 2.2, 2) == 121) -- 25 * 4.84
	end)

	test("animal income averages bases", function()
		assert(Formulas.animalIncome({ 1, 1, 40 }, 5, 2, 1.5) == 14 * 5 * 2 * 1.5)
	end)

	test("accrued and offline never negative, offline capped", function()
		assert(Formulas.accrued(10, 100, 50) == 0)
		assert(Formulas.accrued(10, 0, 5) == 50)
		local cfg = { ratio = 0.5, capSeconds = 100 }
		assert(Formulas.offlineEarnings(10, 1000, 900, cfg) == 0)
		assert(Formulas.offlineEarnings(10, 0, 50, cfg) == 250)
		assert(Formulas.offlineEarnings(10, 0, 10_000, cfg) == 500)
	end)

	test("cast depth: power maps minPower..1 of max, clamped", function()
		assert(Formulas.castDepth(100, 0, 0.35) == 35)
		assert(Formulas.castDepth(100, 1, 0.35) == 100)
		assert(Formulas.castDepth(100, 5, 0.35) == 100)
	end)

	test("cast luck: zone depth x rod, clamped", function()
		assert(Formulas.castLuck(0, 1, 1, 15) == 1)
		assert(Formulas.castLuck(1, 1, 1, 15) == 2)
		assert(Formulas.castLuck(5, 1, 3, 15) == 6) -- zoneFrac clamped to 1
		assert(Formulas.castLuck(1, 1, 100, 15) == 15)
	end)

	test("sink time capped and reduced by reel", function()
		local f = { sinkBase = 1, sinkPerMeter = 1 / 60, sinkMax = 5 }
		assert(Formulas.sinkSeconds(0, f, 0, 0.9) == 1)
		assert(Formulas.sinkSeconds(10000, f, 0, 0.9) == 5)
		assert(math.abs(Formulas.sinkSeconds(10000, f, 1, 0.9) - 4.5) < 1e-9)
	end)

	test("seededPick: quest picks stable for a day, differ across days", function()
		local count = Quests.dailyCount or #Quests.daily
		local function ids(day)
			local out = {}
			for _, q in Formulas.seededPick(Quests.daily, count, day) do
				table.insert(out, q.id)
			end
			return table.concat(out, ",")
		end
		assert(#Formulas.seededPick(Quests.daily, count, 1) == math.min(count, #Quests.daily))
		assert(ids(20000) == ids(20000))
		local differs = false
		for day = 20001, 20010 do
			differs = differs or ids(day) ~= ids(20000)
		end
		assert(differs, "picks never change across days")
		local seen = {}
		for _, q in Formulas.seededPick(Quests.daily, nil, 7) do
			assert(not seen[q.id], "duplicate pick")
			seen[q.id] = true
		end
	end)

	test("regionRange: locked, mid, capped by reach, last region, unknown", function()
		local R = { { id = "A", minDepth = 0 }, { id = "B", minDepth = 50 }, { id = "C", minDepth = 300 } }
		local lo, hi = Formulas.regionRange(R, "A", 1000)
		assert(lo == 0 and hi == 49.9, "stops short of next region")
		lo, hi = Formulas.regionRange(R, "B", 120)
		assert(lo == 50 and hi == 120, "capped by reach")
		lo, hi = Formulas.regionRange(R, "C", 900)
		assert(lo == 300 and hi == 900, "last region ends at reach")
		assert(Formulas.regionRange(R, "C", 299) == nil, "locked")
		assert(Formulas.regionRange(R, "", 900) == nil, "auto/unknown")
		lo, hi = Formulas.regionRange(R, "B", 50)
		assert(lo == 50 and hi == 50, "just unlocked")
	end)
end
