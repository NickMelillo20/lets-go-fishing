--!strict
-- Versioned save upgrades. steps[n] turns a schema n save into n + 1, in place on a copy.
-- A save shape change: append a step, bump CURRENT and Template.schemaVersion, add a test.

local CURRENT = 6

-- Drops every trace of species not in `known` (set of Config/Species ids): animals, their tank slots and spots,
-- index entries. Returns how many animals and index entries went. Pure; DataService also runs it on every load.
local function pruneSpecies(data: any, known: { [string]: any }): (number, number)
	local animals, entries = 0, 0
	for uid, a in data.animals or {} do
		if type(a) ~= "table" or not known[a.species] then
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
	return animals, entries
end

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
	-- 3 -> 4: 16 regions / 128 animals; 32 old species were replaced, so their animals and index entries go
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
