--!strict
-- Pond pop-up state for one player (2x Reach). Pure so Lune can test it; FishingService ticks it once a second.

export type State = { gap: number, offerUntil: number?, ticks: number }
type Config = { mult: number, seconds: number, window: number }

local GRACE = 0.5 -- s of network delay allowed on a claim

local PondBoost = {}

function PondBoost.new(gap: number): State
	return { gap = gap, offerUntil = nil, ticks = 0 }
end

-- One second passed. Returns this second's Reach multiplier, plus "open" / "close" when the offer changed.
-- nextGap = seconds on the pond until the following offer, used when one closes.
function PondBoost.tick(s: State, onPond: boolean, now: number, cfg: Config, nextGap: number): (number, string?)
	local mult = 1
	if s.ticks > 0 then
		s.ticks -= 1
		mult = cfg.mult
	end
	if s.offerUntil then
		if not onPond or now > s.offerUntil + GRACE then
			s.offerUntil = nil
			s.gap = nextGap
			return mult, "close"
		end
	elseif onPond then
		s.gap -= 1
		if s.gap <= 0 then
			s.offerUntil = now + cfg.window
			return mult, "open"
		end
	end
	return mult, nil
end

-- Takes the open offer and starts the boost. False (nothing changes) when there is none to take.
function PondBoost.claim(s: State, onPond: boolean, now: number, cfg: Config, nextGap: number): boolean
	if s.offerUntil == nil or not onPond or now > s.offerUntil + GRACE then
		return false
	end
	s.offerUntil = nil
	s.gap = nextGap
	s.ticks = cfg.seconds
	return true
end

return PondBoost
