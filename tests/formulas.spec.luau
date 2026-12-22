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
		assert(r2.luck == 0.01 and r2.coins == 1000 and r2.title == "T")
		assert(m.rewards[2].coins == 1234 and m.rewards[2].luck == nil, "config table untouched")
		local total = 0
		for k = 1, 30 do
			total += Formulas.milestoneReward(k, m).luck
		end
		assert(math.abs(total - 0.3) < 1e-9, "30 milestones = +30% luck")
	end)

	test("niceRound: last digit 0 or 5", function()
		local cases = { [0] = 0, [3.4] = 5, [12] = 10, [13] = 15, [47] = 45, [98] = 100, [123] = 100 }
		for n, want in cases do
			assert(Formulas.niceRound(n) == want, `{n} -> {Formulas.niceRound(n)}`)
		end
		assert(Formulas.niceRound(1234) == 1000 and Formulas.niceRound(13000) == 15000)
		assert(Formulas.niceRound(1_550_000) == 1_500_000)
		for n = 10, 100000, 7 do
			local r = Formulas.niceRound(n)
			assert(r % 5 == 0, `{n} -> {r}`)
		end
	end)

	test("expCost", function()
		assert(Formulas.expCost(25, 2.2, 0) == 25)
		assert(Formulas.expCost(25, 2.2, 2) == 100) -- 25 * 4.84 = 121, nice-rounded
		assert(Formulas.expCost(300, 1.9, 3) == 2000) -- 2057.7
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

	test("cast luck: zone depth x rod fit, no upper limit", function()
		assert(Formulas.castLuck(0, 1, 1) == 1)
		assert(Formulas.castLuck(1, 1, 1) == 2)
		assert(Formulas.castLuck(5, 1, 0.75) == 1.5) -- zoneFrac clamped to 1
		assert(Formulas.castLuck(1, 99, 1) == 100)
	end)

	test(
		"rodFit: 1 for the newest rod of the region or a later one, x step per rod behind, never under the floor",
		function()
			local rods = { { region = 1 }, { region = 2 }, { region = 2 }, { region = 3 }, { region = 5 } }
			local function fit(index: number, region: number): number
				return Formulas.rodFit(rods, index, region, 0.5, 0.2)
			end
			assert(fit(1, 1) == 1 and fit(3, 2) == 1 and fit(4, 3) == 1 and fit(4, 4) == 1, "matching")
			assert(fit(5, 1) == 1 and fit(4, 2) == 1, "better")
			assert(fit(2, 2) == 0.5 and fit(1, 2) == 0.25 and fit(4, 5) == 0.5, "behind")
			assert(fit(1, 3) == 0.2 and fit(1, 5) == 0.2, "floor")
		end
	)

	test("regionGap, tierPlace and catchReach: distance x share x tier x Hook x rod", function()
		local regions = { { minDepth = 0 }, { minDepth = 250 }, { minDepth = 1000 } }
		assert(Formulas.regionGap(regions, 1) == 250 and Formulas.regionGap(regions, 2) == 750)
		assert(Formulas.regionGap(regions, 3) == 1000, "last region: its own depth")

		local tiers = { { id = "A" }, { id = "B" }, { id = "C" }, { id = "D" } }
		local w = { A = 60, B = 0, C = 30, D = 10 }
		assert(Formulas.tierPlace(tiers, w, "A") == 0)
		assert(Formulas.tierPlace(tiers, w, "C") == 0.5, "a tier the region lacks is not a step")
		assert(Formulas.tierPlace(tiers, w, "D") == 1)
		assert(Formulas.tierPlace(tiers, w, "Christmas") == 1, "not in the region: like the best")
		assert(Formulas.tierPlace(tiers, { A = 100 }, "A") == 1, "one tier")

		local cfg = { share = 0.01, best = 5 }
		local function near(a: number, b: number): boolean
			return math.abs(a - b) < 1e-9
		end
		assert(near(Formulas.catchReach(cfg, 1000, 0, 1), 10))
		assert(near(Formulas.catchReach(cfg, 1000, 1, 1), 50))
		assert(near(Formulas.catchReach(cfg, 1000, 0.5, 0.5), 15))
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

	test("sellPrice: seconds of income, nice-rounded, at least min", function()
		local sell = { seconds = 60, min = 5 }
		assert(Formulas.sellPrice(0, sell) == 5, "min")
		assert(Formulas.sellPrice(1, sell) == 60)
		assert(Formulas.sellPrice(22, sell) == 1500, tostring(Formulas.sellPrice(22, sell))) -- 1320 -> 1500
	end)

	test("excess: weaker duplicates and fish below a full tank, never tank fish", function()
		local function f(uid, key, income, at, tank)
			return { uid = uid, key = key, income = income, at = at, tank = tank }
		end
		local fish = {
			f("t1", "A:None", 10, 1, true),
			f("t2", "B:None", 50, 1, true),
			f("b1", "A:None", 10, 2, false), -- tie with a tank copy: excess
			f("b2", "A:Shiny", 5, 3, false), -- own variant, only copy
			f("b3", "C:None", 30, 4, false),
			f("b4", "C:None", 40, 5, false), -- better copy wins: b3 excess
			f("b5", "D:None", 99, 6, false),
			f("b6", "D:None", 99, 7, false), -- tie, both in bag: the newer one goes
		}
		local open = Formulas.excess(fish, false)
		local function list(set)
			local out = {}
			for uid in set do
				table.insert(out, uid)
			end
			table.sort(out)
			return table.concat(out, ",")
		end
		assert(list(open) == "b1,b3,b6", list(open))
		local full = Formulas.excess(fish, true) -- weakest tank fish earns 10: b2 (5) goes too
		assert(list(full) == "b1,b2,b3,b6", list(full))
		assert(not full.t1 and not full.t2, "tank fish stay")
	end)

	test("sellAll: weaker than the weakest tank fish; free slots = only such duplicates", function()
		local function f(uid, key, income, tank)
			return { uid = uid, key = key, income = income, at = 0, tank = tank }
		end
		local fish = {
			f("t1", "A:None", 10, true),
			f("t2", "B:None", 50, true),
			f("b1", "A:None", 8, false), -- weaker duplicate
			f("b2", "C:None", 5, false), -- weak, only copy
			f("b3", "D:None", 20, false), -- strong enough for the tank
			f("b4", "D:None", 15, false), -- duplicate, but above the bar
		}
		local function list(set)
			local out = {}
			for uid in set do
				table.insert(out, uid)
			end
			table.sort(out)
			return table.concat(out, ",")
		end
		assert(list(Formulas.sellAll(fish, true)) == "b1,b2", list(Formulas.sellAll(fish, true)))
		assert(list(Formulas.sellAll(fish, false)) == "b1", list(Formulas.sellAll(fish, false)))
		assert(list(Formulas.sellAll({ f("b9", "A:None", 1, false) }, true)) == "", "empty tank sells nothing")
	end)

	test("unlockedBy: regions crossed by a Reach change", function()
		local R = { { minDepth = 0 }, { minDepth = 250 }, { minDepth = 1000 } }
		assert(#Formulas.unlockedBy(R, 0, 249) == 0)
		local got = Formulas.unlockedBy(R, 100, 1000)
		assert(#got == 2 and got[1] == R[2] and got[2] == R[3])
		assert(#Formulas.unlockedBy(R, 250, 900) == 0, "already open")
	end)
	test("rewardCoins: income-scaled, floored at minCoins, capped at maxCoins", function()
		local r = { coinSeconds = 300, minCoins = 250 }
		assert(Formulas.rewardCoins(0, r) == 250, "min")
		assert(Formulas.rewardCoins(100, r) == 30000, "300 s of income")
		assert(Formulas.rewardCoins(1e6, r) == Formulas.niceRound(3e8), "no cap")
		r.maxCoins = 40000
		assert(Formulas.rewardCoins(1e6, r) == 40000, "capped")
		assert(Formulas.rewardCoins(100, r) == 30000, "under the cap: unchanged")
		assert(Formulas.rewardCoins(1e6, { coins = 500 }) == 500, "flat only")
	end)

	test("bag limit: room, sell the catch, or sell the worst bag fish", function()
		local bag = {
			{ uid = "a", income = 5, order = 1 },
			{ uid = "b", income = 50, order = 3 },
			{ uid = "c", income = 1, order = 2 },
		}
		assert(#Formulas.bagOverflow(bag, { uid = "n", income = 9, order = 1 }, 4) == 0, "room left")
		local got = Formulas.bagOverflow(bag, { uid = "n", income = 0.5, order = 1 }, 3)
		assert(#got == 1 and got[1] == "n", "earns less than the worst: the catch is sold")
		got = Formulas.bagOverflow(bag, { uid = "n", income = 9, order = 1 }, 3)
		assert(#got == 1 and got[1] == "c", "earns more than the worst, even if less rare: the worst goes")
		got = Formulas.bagOverflow(bag, { uid = "n", income = 0.5, order = 4 }, 3)
		assert(#got == 1 and got[1] == "n", "rarer but earns less: the catch is sold")
		got = Formulas.bagOverflow(bag, { uid = "n", income = 1, order = 3 }, 3)
		assert(#got == 1 and got[1] == "c", "same income, rarer: the worst goes")
		got = Formulas.bagOverflow(bag, { uid = "n", income = 1, order = 2 }, 3)
		assert(#got == 1 and got[1] == "n", "same income and rarity: the catch is sold")
		local deep = { { uid = "r12", income = 100, order = 5 } }
		got = Formulas.bagOverflow(deep, { uid = "r16", income = 900, order = 5 }, 1)
		assert(#got == 1 and got[1] == "r12", "same rarity from a deeper region: the old one goes")
		got = Formulas.bagOverflow(bag, { uid = "n", income = 0, order = 1, newEntry = true }, 3)
		assert(#got == 1 and got[1] == "c", "new Index entry is kept")
		got = Formulas.bagOverflow(bag, { uid = "n", income = 9, order = 4 }, 2)
		assert(#got == 2 and got[1] == "c" and got[2] == "a", "already over: back to max")
		got = Formulas.bagTrim(bag, 1)
		assert(#got == 2 and got[1] == "c" and got[2] == "a", "trim keeps the best")
		assert(#Formulas.bagTrim(bag, 5) == 0, "under max: nothing")
	end)
end
