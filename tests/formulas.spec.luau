local Formulas = require("../src/shared/Util/Formulas")
local Quests = require("../src/shared/Config/Quests")

return function(test)
	test("milestoneAt: every 5, forever", function()
		local m = { every = 5 }
		local got = {}
		for k = 1, 6 do
			got[k] = Formulas.milestoneAt(k, m)
		end
		assert(table.concat(got, ",") == "5,10,15,20,25,30", table.concat(got, ","))
	end)

	test("milestoneReward: always +luckEach, plus the extra reward, coins rounded", function()
		local m = { every = 5, luckEach = 0.01, rewards = { [2] = { coins = 1234, title = "T" } } }
		local r1, r2 = Formulas.milestoneReward(1, m), Formulas.milestoneReward(2, m)
		assert(r1.luck == 0.01 and r1.coins == nil)
		assert(r2.luck == 0.01 and r2.coins == 1200 and r2.title == "T")
		assert(m.rewards[2].coins == 1234 and m.rewards[2].luck == nil, "config table untouched")
		local total = 0
		for k = 1, 30 do
			total += Formulas.milestoneReward(k, m).luck
		end
		assert(math.abs(total - 0.3) < 1e-9, "30 milestones = +30% luck")
	end)

	test("niceRound: last digit 0 or 5", function()
		local cases = { [3.4] = 3, [7.6] = 8, [12] = 10, [13] = 15, [47] = 45, [98] = 100, [123] = 120 }
		for n, want in cases do
			assert(Formulas.niceRound(n) == want, `{n} -> {Formulas.niceRound(n)}`)
		end
		assert(Formulas.niceRound(1234) == 1200 and Formulas.niceRound(98765) == 99000)
		assert(Formulas.niceRound(1_550_000) == 1_600_000)
		for n = 10, 100000, 7 do
			local r = Formulas.niceRound(n)
			assert(r % 5 == 0, `{n} -> {r}`)
		end
	end)

	test("expCost", function()
		assert(Formulas.expCost(25, 2.2, 0) == 25)
		assert(Formulas.expCost(25, 2.2, 2) == 120) -- 25 * 4.84 = 121, nice-rounded
		assert(Formulas.expCost(300, 1.9, 3) == 2100) -- 2057.7
	end)

	test("slotCost: x1.4 for 3 steps, then the step ramps +0.15 up to x4", function()
		local p = { base = 300, early = 3, earlyGrowth = 1.4, ramp = 0.15, maxGrowth = 4 }
		local want = { 300, 420, 590, 820, 1300, 2200, 4000, 8000, 17000, 40000, 97000, 250000, 700000, 2000000 }
		for i, w in want do
			assert(Formulas.slotCost(i - 1, p) == w, `slot {i}: {Formulas.slotCost(i - 1, p)} want {w}`)
		end
		local prev = 0
		for level = 0, 40 do
			local c = Formulas.slotCost(level, p)
			assert(c > prev and (prev == 0 or c / prev <= 4.5), `slot {level + 1} step`)
			prev = c
		end
	end)

	test("animal income averages bases", function()
		assert(Formulas.animalIncome({ 1, 1, 40 }, 5, 2, 1.5) == 14 * 5 * 2 * 1.5)
	end)

	test("animal income is whole and at least 1", function()
		assert(Formulas.animalIncome({ 1 }, 1, 1, 0.75) == 1) -- Tiny Common
		assert(Formulas.animalIncome({ 3 }, 1, 1, 0.75) == 2) -- 2.25
		assert(Formulas.animalIncome({ 3 }, 1, 1, 1.5) == 5) -- 4.5 rounds up
		assert(Formulas.animalIncome({ 0.1 }, 1, 1, 1) == 1)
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

	test("eventWindow: first duration s of every period", function()
		local a, u, n = Formulas.eventWindow(1200, 600, 120)
		assert(a and u == 1320 and n == 1800, "starts on the boundary")
		a, u, n = Formulas.eventWindow(1319, 600, 120)
		assert(a and u == 1320 and n == 1800)
		a, u, n = Formulas.eventWindow(1320, 600, 120)
		assert(not a and u == 1320 and n == 1800, "ends after duration")
	end)
end
