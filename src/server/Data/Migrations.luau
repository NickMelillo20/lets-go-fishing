--!strict
-- steps[v] upgrades a save from schema v to v+1, in place on a copy. Append only; never edit old steps.
-- Pure (no Roblox APIs) so tests/migrations.spec.luau can run it under Lune.

local CURRENT = 5

local steps: { [number]: (data: any) -> () } = {
	-- 1 -> 2: splice prototype -> egg fishing. DNA has no egg equivalent and is dropped;
	-- hybrids keep their head species; splice-only upgrades and stats are reset.
	[1] = function(data)
		data.dna = nil
		data.unlockedBiomes = nil
		data.eggs = data.eggs or {}
		data.index = {}
		for _, a in data.animals or {} do
			if a.species == nil then
				a.species = a.head
				a.head, a.body, a.legs = nil, nil, nil
			end
			data.index[a.species] = true
		end
		local u = data.upgrades or {}
		data.upgrades = { line = 0, rodLuck = 0, reel = 0, pens = u.pens or 0, income = u.income or 0 }
		local s = data.stats or {}
		data.stats = { casts = 0, hatches = s.splices or 0, coinsEarned = s.coinsEarned or 0, bestDepth = 0 }
	end,
	-- 2 -> 3: line upgrade -> trained reach (keeps the depth the line gave); Rod Luck levels -> rods
	-- (every 4 levels = one rod, capped below the last two).
	[2] = function(data)
		local u = data.upgrades or {}
		data.reach = 20 * 1.25 ^ (u.line or 0)
		data.upgrades = {
			rod = math.min(4, (u.rodLuck or 0) // 4),
			reel = u.reel or 0,
			pens = u.pens or 0,
			income = u.income or 0,
		}
	end,
	-- 3 -> 4: shiny animals, timed boosts, daily quests and login streak.
	[3] = function(data)
		for _, a in data.animals or {} do
			a.shine = a.shine or "None"
		end
		data.boosts = { luck = 0, coins = 0 }
		data.quests = { day = 0, base = {}, claimed = {} }
		data.daily = { day = 0, streak = 0 }
		data.stats = data.stats or {}
		data.stats.rareHatches = data.stats.rareHatches or 0
		data.stats.trainSeconds = data.stats.trainSeconds or 0
		data.stats.playSeconds = data.stats.playSeconds or 0
	end,
	-- 4 -> 5: shiny index (best shine per species, from animals owned) and fish milestones.
	[4] = function(data)
		data.shinyIndex = {}
		for _, a in data.animals or {} do
			local best = data.shinyIndex[a.species]
			if a.shine == "Prismatic" or (a.shine == "Shiny" and best == nil) then
				data.shinyIndex[a.species] = a.shine
			end
		end
		data.milestones = 0
	end,
}

local function deepCopy(t: any): any
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in t do
		out[k] = deepCopy(v)
	end
	return out
end

local Migrations = { CURRENT = CURRENT }

-- Returns a migrated copy, or nil + reason. The original is untouched, so a failed
-- migration can never be saved half-done.
function Migrations.run(data: any): (any?, string?)
	local version = data.schemaVersion or 1
	if version > CURRENT then
		return nil, `save is schema {version}, server knows {CURRENT}`
	end
	local copy = deepCopy(data)
	while version < CURRENT do
		local step = steps[version]
		if step == nil then
			return nil, `no migration from schema {version}`
		end
		local ok, err = pcall(step, copy)
		if not ok then
			return nil, `migration {version} failed: {err}`
		end
		version += 1
		copy.schemaVersion = version
	end
	copy.schemaVersion = version
	return copy, nil
end

return Migrations
