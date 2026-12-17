--!strict
-- Daily playtime gifts. Pure (tiers passed in) so Lune can test it; Game/Progress wraps it with Economy.playtime.
-- record = { day, seconds, claimed = { [tostring(tier)] = true } }; a record from another day counts as empty.

local Playtime = {}

function Playtime.today(record: any, day: number): any
	if record == nil or record.day ~= day then
		return { day = day, seconds = 0, claimed = {} }
	end
	return record
end

-- Adds play seconds and returns the (possibly new) record, plus true if the day rolled or a tier was reached.
function Playtime.tick(record: any, day: number, seconds: number, tiers: { any }): (any, boolean)
	local p = Playtime.today(record, day)
	local before = p.seconds
	p.seconds = before + seconds
	for _, tier in tiers do
		if before < tier.at and p.seconds >= tier.at then
			return p, true
		end
	end
	return p, p ~= record
end

-- Tier indexes reached today and not yet claimed.
function Playtime.claimable(record: any, day: number, tiers: { any }): { number }
	local p = Playtime.today(record, day)
	local out = {}
	for i, tier in tiers do
		if p.seconds >= tier.at and not p.claimed[tostring(i)] then
			table.insert(out, i)
		end
	end
	return out
end

return Playtime
