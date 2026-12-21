--!strict
-- Limited-time offers. Pure so Lune can test it.

local Offers = {}

-- Seconds of the offer window left: counted in play seconds (data.stats.playSeconds, all sessions),
-- 0 once the window is over or the one-time offer was already bought.
function Offers.secondsLeft(playSeconds: number, windowSeconds: number, bought: boolean): number
	if bought then
		return 0
	end
	return math.max(0, windowSeconds - playSeconds)
end

return Offers
