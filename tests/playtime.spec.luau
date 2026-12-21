local Playtime = require("../src/shared/Util/Playtime")
local Economy = require("../src/shared/Config/Economy")

return function(test)
	local tiers = { { at = 120 }, { at = 300 } }

	test("playtime: tick reports a reached tier, not every second", function()
		local p, changed = Playtime.tick({ day = 5, seconds = 118, claimed = {} }, 5, 1, tiers)
		assert(p.seconds == 119 and not changed)
		p, changed = Playtime.tick(p, 5, 1, tiers)
		assert(p.seconds == 120 and changed)
		assert(#Playtime.claimable(p, 5, tiers) == 1)
	end)

	test("playtime: new UTC day resets seconds and claims", function()
		local old = { day = 5, seconds = 400, claimed = { ["1"] = true } }
		assert(#Playtime.claimable(old, 5, tiers) == 1) -- tier 2 left
		assert(#Playtime.claimable(old, 6, tiers) == 0) -- stale day counts as empty
		local p, changed = Playtime.tick(old, 6, 1, tiers)
		assert(changed and p.day == 6 and p.seconds == 1 and next(p.claimed) == nil)
		local _, c2 = Playtime.tick(nil, 6, 1, tiers)
		assert(c2) -- missing record counts as a roll
	end)

	test("playtime: claimed tiers drop out", function()
		local p = { day = 1, seconds = 3600, claimed = { ["2"] = true } }
		local c = Playtime.claimable(p, 1, tiers)
		assert(#c == 1 and c[1] == 1)
	end)

	test("playtime config: 7 rising tiers, the first ready within 30 s, each grants a boost", function()
		local last = 0
		assert(#Economy.playtime == 7)
		assert(Economy.playtime[1].at <= 30) -- first gift at 30 s (user call 2026-12-20)
		for _, t in Economy.playtime do
			assert(t.at > last and t.boost and (t.boost.luck or t.boost.coins or t.boost.reach or t.boost.reach3))
			last = t.at
		end
	end)
end
