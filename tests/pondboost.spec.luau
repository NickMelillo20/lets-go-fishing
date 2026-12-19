local PondBoost = require("../src/shared/Util/PondBoost")
local Economy = require("../src/shared/Config/Economy")

return function(test)
	local cfg = Economy.training.boost

	local function opened()
		local s = PondBoost.new(2)
		assert(select(2, PondBoost.tick(s, false, 0, cfg, 9)) == nil and s.gap == 2, "off the pond does not count")
		assert(select(2, PondBoost.tick(s, true, 1, cfg, 9)) == nil)
		assert(select(2, PondBoost.tick(s, true, 2, cfg, 9)) == "open")
		return s
	end

	test("pond boost: one claim gives exactly `seconds` boosted ticks", function()
		local s = opened()
		assert(PondBoost.claim(s, true, 3, cfg, 99))
		assert(not PondBoost.claim(s, true, 3, cfg, 99), "one claim per offer")
		local boosted = 0
		for i = 1, 10 do
			if PondBoost.tick(s, true, 3 + i, cfg, 99) == cfg.mult then
				boosted += 1
			end
		end
		assert(boosted == cfg.seconds)
	end)

	test("pond boost: no claim without an offer, off the pond or late", function()
		assert(not PondBoost.claim(PondBoost.new(5), true, 0, cfg, 9))
		local s = opened()
		assert(not PondBoost.claim(s, false, 3, cfg, 9))
		assert(not PondBoost.claim(s, true, 2 + cfg.window + 1, cfg, 9))
		assert(select(2, PondBoost.tick(s, false, 3, cfg, 9)) == "close", "leaving drops the offer")
		assert(not PondBoost.claim(s, true, 3, cfg, 9) and s.gap == 9)
	end)
end
