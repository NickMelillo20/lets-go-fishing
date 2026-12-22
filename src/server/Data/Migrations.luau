--!strict
-- Versioned save upgrades. steps[n] turns a schema n save into n + 1, in place on a copy.
-- A save shape change: append a step, bump CURRENT and Template.schemaVersion, add a test.
-- A step that changes the shape of an animal must walk data.lost as well as data.animals.

local CURRENT = 13

-- Takes species not in `known` (set of Config/Species ids) out of play. Their animals are parked, never deleted:
-- they move to data.lost ([uid] = animal, server-only) and leave the tank (slot and spot). A parked animal whose
-- species is known again comes back into the bag. Index entries of unknown species are dropped.
-- Returns animals parked, index entries dropped, animals restored. Pure and safe to repeat; DataService also runs
-- it on every load.
local function pruneSpecies(data: any, known: { [string]: any }): (number, number, number)
	local animals, entries, restored = 0, 0, 0
	local lost = data.lost or {}
	data.lost = lost
	for uid, a in lost do
		if type(a) == "table" and known[a.species] then
			data.animals = data.animals or {}
			if data.animals[uid] == nil then -- a taken uid stays parked: never overwrite a live animal
				data.animals[uid] = a
				lost[uid] = nil
				restored += 1
			end
		end
	end
	for uid, a in data.animals or {} do
		if type(a) ~= "table" or not known[a.species] then
			lost[uid] = a
			data.animals[uid] = nil
			animals += 1
		end
	end
	if data.pens then
		local kept = {}
		for _, uid in data.pens do
			if data.animals[uid] then
				table.insert(kept, uid)
			end
		end
		data.pens = kept
	end
	for uid in data.spots or {} do
		if not (data.animals and data.animals[uid]) then
			data.spots[uid] = nil
		end
	end
	for key in data.discovered or {} do
		if not known[(string.match(key, "^(.*):[^:]*$") or key)] then
			data.discovered[key] = nil
			entries += 1
		end
	end
	if entries > 0 and data.stats then
		local n = 0
		for _ in data.discovered do
			n += 1
		end
		data.stats.discoveries = n
	end
	return animals, entries, restored
end

-- For 12 -> 13: total income bonus of each Aquarium Ads level before and after update 1.2. Frozen: do not edit when the
-- balance changes again.
-- stylua: ignore
local ADS_12 = { 0.05, 0.1, 0.15, 0.2, 0.25, 0.3, 0.45, 0.55, 0.7, 0.85, 1, 1.2, 1.45, 1.55, 1.7, 1.85, 2.15, 2.35, 2.5, 2.65, 2.85, 3.2, 3.3, 3.45, 3.6, 3.7, 3.8, 3.9, 4, 4.1, 4.2, 4.25, 4.3, 4.35, 4.4, 4.45, 4.5, 4.55, 4.6, 4.65, 4.7, 4.75, 4.8, 4.85, 4.9, 4.95, 5 }
-- stylua: ignore
local ADS_13 = { 0.05, 0.1, 0.15, 0.2, 0.3, 0.35, 0.4, 0.5, 0.55, 0.65, 0.7, 0.8, 0.9, 1, 1.1, 1.2, 1.3, 1.4, 1.55, 1.65, 1.8, 1.95, 2.05, 2.25, 2.4, 2.55, 2.75, 2.9, 3.1, 3.3, 3.55, 3.75, 4, 4.25, 4.5, 4.8, 5.1, 5.4, 5.7, 6.05, 6.4, 6.75, 7.15, 7.55, 8, 8.45, 8.9, 9.4, 9.9, 10.45, 11.05, 11.65, 12.25, 12.95, 13.65, 14.35, 15.15, 15.95, 16.8, 17.7 }

local steps: { [number]: (data: any, known: { [string]: any }?) -> () } = {
	-- 1 -> 2: the hourly free item (Economy.pickup)
	[1] = function(data)
		data.pickupAt = 0
	end,
	-- 2 -> 3: the tag (Config/Grades) is its own field, no longer a kind of Shiny; Colossal is now Gigantic
	[2] = function(data)
		local tags = { Good = true, Great = true, Super = true, Unreal = true, Insane = true }
		for _, a in data.animals or {} do
			a.grade = "Good"
			if tags[a.shine] then
				a.grade, a.shine = a.shine, "None"
			end
			if a.size == "Colossal" then
				a.size = "Gigantic"
			end
		end
	end,
	-- 3 -> 4: 16 regions / 128 animals; 32 old species were replaced: their index entries go, their animals are parked
	[3] = function(data, known)
		if known then
			pruneSpecies(data, known)
		end
	end,
	-- 4 -> 5: the equipped rod (Rod Shop EQUIP) is its own field; it starts on the newest owned rod
	[4] = function(data)
		data.rodEquipped = (if data.upgrades then data.upgrades.rod else 0) + 1
	end,
	-- 5 -> 6: Prismatic Egg tokens (Robux)
	[5] = function(data)
		data.prismaticEggs = data.prismaticEggs or 0
	end,
	-- 6 -> 7: rarest catch ever (LUCKIEST ANIMAL leaderboard): its "1 in X" and species
	[6] = function(data)
		data.stats = data.stats or {}
		data.stats.bestOdds = data.stats.bestOdds or 0
		data.stats.bestOddsSpecies = data.stats.bestOddsSpecies or ""
	end,
	-- 7 -> 8: the first-hour 10-Robux offer became 5 Super Lucky Casts (same product): its one-time flag follows
	[7] = function(data)
		local receipts = data.receipts
		if type(receipts) == "table" and receipts["offer:luckPack5"] ~= nil then
			receipts["offer:superCast5Sale"] = receipts["offer:superCast5Sale"] or receipts["offer:luckPack5"]
			receipts["offer:luckPack5"] = nil
		end
	end,
	-- 8 -> 9: animals of a species the server does not know are parked in `lost`, no longer deleted (pruneSpecies)
	[8] = function(data)
		data.lost = data.lost or {}
	end,
	-- 9 -> 10: Aquarium Ads went from 100 levels of +5% to 47 bigger ones (user price sheet 2026-12-21). An old level
	-- (its bonus / 5%) becomes the first new level with at least that bonus, so nobody loses income.
	[9] = function(data)
		local upgrades = data.upgrades
		if type(upgrades) ~= "table" then
			return
		end
		local oldLevels = {
			1,
			2,
			3,
			4,
			5,
			6,
			7,
			8,
			10,
			12,
			15,
			20,
			27,
			29,
			30,
			32,
			34,
			38,
			43,
			45,
			50,
			54,
			55,
			58,
			63,
			66,
			67,
			69,
			72,
			75,
			79,
			80,
			81,
			82,
			83,
			84,
			85,
			87,
			89,
			90,
			92,
			93,
			95,
			96,
			97,
			98,
			100,
		}
		local old, new = tonumber(upgrades.income) or 0, 0
		while new < #oldLevels and (oldLevels[new] or 0) < old do
			new += 1
		end
		upgrades.income = new
	end,
	-- 10 -> 11: Christmas Egg tokens (Robux)
	[10] = function(data)
		data.christmasEggs = data.christmasEggs or 0
	end,
	-- 11 -> 12: "1 in X" counts only the lucky parts now (Genetics.oddsClimb), so a record on the old scale could never be
	-- beaten. DataService sets it again from the animals the player owns (AnimalStats.restoreRecord). User 2026-12-22.
	[11] = function(data)
		if data.stats then
			data.stats.bestOdds, data.stats.bestOddsSpecies = 0, ""
		end
	end,
	-- 12 -> 13: update 1.2 (new balance, regions 17-20, Shiny Polish)
	[12] = function(data, known)
		local upgrades = data.upgrades or {}
		data.upgrades = upgrades
		upgrades.polish = upgrades.polish or 0
		-- Aquarium Ads: some levels pay less than they did. The first level that pays at least the old bonus, never lower.
		local level = math.clamp(math.floor(tonumber(upgrades.income) or 0), 0, #ADS_12)
		local old = ADS_12[level] or 0
		while (ADS_13[level] or 0) < old do
			level += 1
		end
		upgrades.income = level
		-- "Cast down to The Dreaming Void" now pays Reach: also to those who claimed it before
		local achievements = data.achievements or {}
		data.achievements = achievements
		if achievements.depth50000000 then
			data.reach = (data.reach or 0) + 5000000
		end
		-- "Discover every animal" grew from 128 to 160: whoever had all 128 keeps the award, claimed or not
		if not achievements.all then
			local found = 0
			for key in data.discovered or {} do
				local id = string.match(key, "^(.*):None$")
				local s = id and known and known[id]
				if type(s) == "table" and s.rarity ~= "Christmas" then
					found += 1
				end
			end
			if found >= 128 then
				achievements.all = true
				data.titles = data.titles or {}
				data.titles.Completionist = true
			end
		end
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

local Migrations = { CURRENT = CURRENT, pruneSpecies = pruneSpecies }

-- Returns a migrated copy, or nil + reason. The original is untouched, so a failed
-- migration can never be saved half-done. `known` = set of Config/Species ids (steps that drop old species need it).
function Migrations.run(data: any, known: { [string]: any }?): (any?, string?)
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
		local ok, err = pcall(step, copy, known)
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
