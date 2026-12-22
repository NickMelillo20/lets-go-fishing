--!strict
-- Rules of the Christmas event (Config/Christmas is `cfg`). Pure: no Roblox APIs, no requires.

local Christmas = {}

function Christmas.active(cfg: any, now: number): boolean
	return now >= cfg.startsAt and now < cfg.endsAt
end

-- The event catch that swims by instead of a normal fish: species id and the chance it had, or nil (most of the
-- time). found = set of event fish the player already has.
function Christmas.roll(
	cfg: any,
	eggId: string,
	found: { [string]: any },
	now: number,
	rng: () -> number
): (string?, number?)
	if not Christmas.active(cfg, now) then
		return nil, nil
	end
	local r = rng()
	if r < cfg.treeChance then
		return cfg.tree, cfg.treeChance
	elseif r >= cfg.treeChance + cfg.fishChance then
		return nil, nil
	end
	local pool, total = {}, 0
	for _, s in cfg.species do
		if s.egg == eggId then
			local weight = if found[s.id] then 1 else cfg.missingWeight
			total += weight
			table.insert(pool, { id = s.id, weight = weight })
		end
	end
	local at = rng() * total
	for _, s in pool do
		at -= s.weight
		if at < 0 then
			return s.id, cfg.fishChance
		end
	end
	return nil, nil
end

-- Event fish caught (any variant) and how many there are; the tree does not count.
function Christmas.progress(cfg: any, found: { [string]: any }): (number, number)
	local have, total = 0, 0
	for _, s in cfg.species do
		if s.egg then
			total += 1
			have += if found[s.id] then 1 else 0
		end
	end
	return have, total
end

return Christmas
