--!strict
-- steps[v] upgrades a save from schema v to v+1, in place on a copy. Append only; never edit old steps.
-- Pure (no Roblox APIs) so tests/migrations.spec.luau can run it under Lune.

local CURRENT = 13

-- Schema 7 snapshot: Normal non-Secret species per region (Config/Eggs at the time), to count completed regions.
local REGIONS_V7: { { string } } = {
	{ "BlueTang", "Clownfish", "GoldenMantaRay", "Lionfish", "Pufferfish", "ReefShark", "Seahorse" },
	{ "EmeraldSeaTurtle", "Garibaldi", "GiantOctopus", "KelpBass", "LeafySeaDragon", "LeopardShark", "MorayEel" },
	{
		"BlueRingedOctopus",
		"HammerheadShark",
		"HawksbillTurtle",
		"MoonJellyfish",
		"Parrotfish",
		"SapphireManta",
		"YellowTang",
	},
	{ "Barracuda", "BullShark", "ElectricRay", "Grouper", "KrakenSquid", "TreasureEel", "WolfEel" },
	{ "CombJelly", "FrilledShark", "GlowingMoonRay", "Hatchetfish", "Lanternfish", "SpermWhale", "VampireSquid" },
	{ "AbyssalJellyQueen", "Anglerfish", "ColossalSquid", "DumboOctopus", "GoblinShark", "GulperEel", "Viperfish" },
	{ "AbyssalTurtleKing", "Barreleye", "BlueWhale", "CrownJellyfish", "CrystalKraken", "Fangtooth", "GhostShark" },
	{ "AncientWhale", "Bonefish", "FossilTurtle", "GhostEel", "Megalodon", "PrimordialSquid", "VoidJelly" },
}

-- Schema 5 hybrid species (6 zones x 8) -> v2 ocean animals in the same region and rarity slot.
local SPECIES_V6: { [string]: string } = {
	Cow = "Clownfish",
	Chicken = "BlueTang",
	Pig = "Pufferfish",
	MooloClucky = "Seahorse",
	Splashmoo = "Lionfish",
	BarnacleOinker = "ReefShark",
	Tidecluck = "GoldenMantaRay",
	Neptunio = "CelestialLeviathan",
	CluckoMoolini = "Garibaldi",
	OinkoClucky = "KelpBass",
	MooloPorkello = "MorayEel",
	CluckoPorkello = "LeafySeaDragon",
	Porkfin = "LeopardShark",
	Cluckalagoon = "GiantOctopus",
	Moorlock = "EmeraldSeaTurtle",
	DeepBlueHog = "KelpKraken",
	MooPorkchop = "YellowTang",
	Chickaboom = "Parrotfish",
	Featherfoot = "MoonJellyfish",
	Hamhock = "HawksbillTurtle",
	Coralmoo = "BlueRingedOctopus",
	ReefcluckRoyale = "HammerheadShark",
	PorkoralPrime = "SapphireManta",
	KrakenMoo = "AzureReefDragon",
	BessieTrotters = "Barracuda",
	Moocluck = "Grouper",
	Cluckington = "WolfEel",
	PigmooRoyale = "ElectricRay",
	KelpieOinkster = "TreasureEel",
	SeaweedSultan = "BullShark",
	MookelpTitan = "KrakenSquid",
	Leviacluck = "PhantomGalleonWhale",
	OinkoMoolini = "Lanternfish",
	Tralalero = "Hatchetfish",
	Porkus = "CombJelly",
	Cluckus = "VampireSquid",
	Gloomhoof = "FrilledShark",
	Lanterncluck = "SpermWhale",
	Voidporker = "GlowingMoonRay",
	AbyssalOverlord = "EclipseSerpent",
	Moolinator = "Anglerfish",
	BovinusRex = "Viperfish",
	Galliformus = "GulperEel",
	PorcusProfundus = "DumboOctopus",
	PressurePig = "GoblinShark",
	TrenchmooEternal = "ColossalSquid",
	BathycluckOmega = "AbyssalJellyQueen",
	Moonfish = "MidnightSovereign",
}
local EGG_V6: { [string]: string } = {
	GrassEgg = "CoralCove",
	MurkyEgg = "KelpwoodForest",
	ReefEgg = "SapphireReef",
	KelpEgg = "SunkenShipwreck",
	AbyssEgg = "TwilightWaters",
	TrenchEgg = "MidnightTrench",
}

-- Region depths moved from `old` to `new`: Reach and the deepest cast keep their place in the same region.
local function rescaleReach(data: any, old: { number }, new: { number })
	local function convert(m: number): number
		for i = #old - 1, 1, -1 do
			if m >= old[i] then
				return new[i] + math.min(1, (m - old[i]) / (old[i + 1] - old[i])) * (new[i + 1] - new[i])
			end
		end
		return m
	end
	data.reach = convert(data.reach or 0)
	data.stats = data.stats or {}
	data.stats.bestDepth = convert(data.stats.bestDepth or 0)
end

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
	-- 5 -> 6: v2 ocean aquarium. Hybrids become the ocean animal of the same region + rarity slot;
	-- the per-variant index replaces index/shinyIndex (old index entries count as Normal discoveries);
	-- milestones become a claimed set; placement spots, cosmetics, weekly quests and achievements added.
	[5] = function(data)
		for _, a in data.animals or {} do
			a.species = SPECIES_V6[a.species] or a.species
		end
		for _, e in data.eggs or {} do
			e.egg = EGG_V6[e.egg] or e.egg
		end
		data.discovered = {}
		for id in data.index or {} do
			local new = SPECIES_V6[id]
			if new then
				data.discovered[`{new}:None`] = true
			end
		end
		for _, a in data.animals or {} do
			data.discovered[`{a.species}:{a.shine or "None"}`] = true
		end
		data.index = nil
		data.shinyIndex = nil
		data.milestones = {}
		data.spots = {}
		data.titles = {}
		data.decorations = {}
		data.hooks = {}
		data.equipped = {}
		data.achievements = {}
		data.weekly = { week = 0, base = {}, claimed = {} }
		data.settings = data.settings or {}
		data.settings.screenShake = true
		data.stats = data.stats or {}
		local n = 0
		for _ in data.discovered do
			n += 1
		end
		data.stats.discoveries = n
		-- best guess for lifetime finds: the ones still owned
		local shiny, secret = 0, 0
		for _, a in data.animals or {} do
			shiny += if (a.shine or "None") ~= "None" then 1 else 0
			secret += if a.rarity == "Secret" then 1 else 0
		end
		data.stats.shinyFinds = data.stats.shinyFinds or shiny
		data.stats.secretFinds = data.stats.secretFinds or secret
		data.stats.capacityUpgrades = (data.upgrades and data.upgrades.pens) or 0
		data.stats.bestIncome = data.stats.bestIncome or 0
	end,

	-- 6 -> 7: aquarium water/plants upgrades, region completion and rare-catch stats.
	[6] = function(data)
		data.upgrades = data.upgrades or {}
		data.upgrades.water = data.upgrades.water or 0
		data.upgrades.plants = data.upgrades.plants or 0
		data.stats = data.stats or {}
		local discovered = data.discovered or {}
		local done = 0
		for _, region in REGIONS_V7 do
			local all = true
			for _, id in region do
				all = all and discovered[`{id}:None`] == true
			end
			done += if all then 1 else 0
		end
		data.stats.regionsCompleted = done
		data.stats.aquariumUpgrades = data.stats.aquariumUpgrades or 0
		-- best guess for lifetime rare catches: the ones still owned
		local order = { Epic = 4, Legendary = 5, Mythic = 6, Secret = 7 }
		local epic, legendary, mythic = 0, 0, 0
		for _, a in data.animals or {} do
			local o = order[a.rarity] or 0
			epic += if o >= 4 then 1 else 0
			legendary += if o >= 5 then 1 else 0
			mythic += if o >= 6 then 1 else 0
		end
		data.stats.epicHatches = data.stats.epicHatches or epic
		data.stats.legendaryHatches = data.stats.legendaryHatches or legendary
		data.stats.mythicHatches = data.stats.mythicHatches or mythic
	end,

	-- 7 -> 8: player-chosen fishing region ("" = auto, by cast depth).
	[7] = function(data)
		data.settings = data.settings or {}
		data.settings.region = data.settings.region or ""
	end,

	-- 8 -> 9: daily playtime gifts.
	[8] = function(data)
		data.playtime = data.playtime or { day = 0, seconds = 0, claimed = {} }
	end,
	[9] = function(data)
		data.superCasts = data.superCasts or 0
	end,

	-- 10 -> 11: shallower ocean (region 8 from 50,000,000 m to 50,000 m). Reach and deepest cast keep their region
	-- and how far into it they were. 2x Reach boost added.
	[10] = function(data)
		local old = { 0, 1000, 11000, 60000, 550000, 3000000, 15000000, 50000000, 100000000 }
		local new = { 0, 500, 1750, 4000, 7500, 15000, 28000, 50000, 100000 }
		local function convert(m: number): number
			for i = #old - 1, 1, -1 do
				if m >= old[i] then
					return new[i] + math.min(1, (m - old[i]) / (old[i + 1] - old[i])) * (new[i + 1] - new[i])
				end
			end
			return m
		end
		data.reach = convert(data.reach or 0)
		data.stats = data.stats or {}
		data.stats.bestDepth = convert(data.stats.bestDepth or 0)
		data.boosts = data.boosts or {}
		data.boosts.reach = data.boosts.reach or 0
	end,
	-- 11 -> 12: 3x Reach boost timer; deeper ocean (region 8 at 400,000 m), Reach keeps its region; tank slots
	-- capped at 14 (animals already placed stay).
	[11] = function(data)
		local old = { 0, 500, 1750, 4000, 7500, 15000, 28000, 50000, 100000 }
		local new = { 0, 1000, 4500, 13000, 35000, 90000, 200000, 400000, 800000 }
		rescaleReach(data, old, new)
		data.upgrades = data.upgrades or {}
		data.upgrades.pens = math.min(11, data.upgrades.pens or 0)
		data.boosts = data.boosts or {}
		data.boosts.reach3 = data.boosts.reach3 or 0
	end,
	-- 12 -> 13: region depths 250 .. 50,000 m and the Pond Training upgrade.
	[12] = function(data)
		rescaleReach(
			data,
			{ 0, 1000, 4500, 13000, 35000, 90000, 200000, 400000, 800000 },
			{ 0, 250, 500, 1000, 2500, 10000, 25000, 50000, 100000 }
		)
		data.upgrades = data.upgrades or {}
		data.upgrades.train = data.upgrades.train or 0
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
