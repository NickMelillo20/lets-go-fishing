--!strict
-- Christmas event 2026 (user 2026-12-22): two event fish per region plus a Christmas Tree that can swim by in any
-- region, a snowy map, and a permanent reward for catching all 32 fish while the event runs. Outside the window
-- nothing spawns and the map is normal; caught fish, the tree and the reward stay for good.
-- Pure data. Rules: Util/Christmas. Models: Visual/Blocks/Christmas. Map: Services/ChristmasWorld.

export type EventSpecies = { id: string, name: string, rarity: string, baseIncome: number, look: any, egg: string? }

local RARITY = "Christmas"

-- Strength (user): between the region's best Legendary and its Mythic while it has no Secret (regions 1-4 have no
-- Mythic: above the Legendary), then above its best Secret. egg = the region it swims in (Config/Eggs id).
local function fish(egg: string, id: string, name: string, baseIncome: number): EventSpecies
	return {
		id = id,
		name = name,
		rarity = RARITY,
		baseIncome = baseIncome,
		egg = egg,
		look = { plan = "blocks", body = "#E8313A", accent = "#FFFFFF", fin = "#1E9E4A" },
	}
end

-- An animal of the paid Christmas Egg (Christmas.egg): no region, so it never swims by and counts for no reward.
-- baseIncome 1: its income is all in the animal's `bonus`, set when the egg hatches.
local function eggAnimal(id: string, name: string): EventSpecies
	return {
		id = id,
		name = name,
		rarity = RARITY,
		baseIncome = 1,
		look = { plan = "blocks", body = "#E8313A", accent = "#FFFFFF", fin = "#1E9E4A" },
	}
end

local Christmas = {
	startsAt = 1797897600, -- 2026-12-22 00:00 UTC
	endsAt = 1798286400, -- 2026-12-26 12:00 UTC: December 25 is over everywhere on Earth
	-- Its own tier: never in a region's rarityWeights, so region odds, luck and pity do not change.
	rarity = { id = RARITY, order = 8, incomeMult = 1, color = "#8CF3FF", announce = "global" },
	fishChance = 0.025, -- each fish that swims by, any region; flat (luck does not change it)
	missingWeight = 4, -- of a region's two, the one you do not have yet is this much more likely
	treeChance = 0.004, -- the Christmas Tree instead, any region
	tree = "ChristmasTree",
	treePrismatic = 2, -- x Prismatic (and Celestial / Cosmic) chance while a tree stands in your tank; no stacking
	reward = { luck = 2, coins = 2 }, -- forever, for all 32 fish (the tree is not needed)
	-- Christmas Egg (Robux, user 2026-12-22; Shop section "christmasEgg", sold until endsAt, hatched any time).
	-- chance = % of the eggs (adds up to 100; no luck, no lures). percent = its income, in % of your best fish without a
	-- `bonus`, growing with it forever (AnimalStats.refreshEggs, Util/Christmas.eggIncome); that best fish counts as at least `floor` coins/s.
	egg = {
		animals = {
			{ species = "EggElfFox", chance = 40, percent = 100 },
			{ species = "EggSantaBear", chance = 27, percent = 150 },
			{ species = "EggNutcrackerLion", chance = 18, percent = 200 },
			{ species = "EggGingerbreadGriffin", chance = 10, percent = 300 },
			{ species = "EggFrostPanther", chance = 4, percent = 500 },
			{ species = "EggHollyDragon", chance = 1, percent = 1000 },
		},
		floor = 100,
	},
	species = {
		fish("CoralCove", "SantaClownfish", "Santa Clownfish", 150),
		fish("CoralCove", "GingerbreadCrab", "Gingerbread Crab", 200),
		fish("KelpwoodForest", "Reinfish", "Reinfish", 400),
		fish("KelpwoodForest", "ElfOtter", "Elf Otter", 500),
		fish("SapphireReef", "CandyCaneEel", "Candy Cane Eel", 1_500),
		fish("SapphireReef", "SnowmanPuffer", "Snowman Puffer", 2_000),
		fish("SunkenShipwreck", "NutcrackerShark", "Nutcracker Shark", 6_000),
		fish("SunkenShipwreck", "GiftTurtle", "Gift Turtle", 7_500),
		fish("TwilightWaters", "JingleJelly", "Jingle Jelly", 12_000),
		fish("TwilightWaters", "CarolPenguin", "Carol Penguin", 18_000),
		fish("MidnightTrench", "LanternAngler", "Lantern Angler", 55_000),
		fish("MidnightTrench", "SnowOwlfish", "Snow Owlfish", 90_000),
		fish("AbyssalKingdom", "WreathRay", "Wreath Ray", 200_000),
		fish("AbyssalKingdom", "KrampusGoatfish", "Krampus Goatfish", 250_000),
		fish("ForgottenDeep", "MistletoeKraken", "Mistletoe Kraken", 2_000_000),
		fish("ForgottenDeep", "PolarBearwhale", "Polar Bearwhale", 2_000_000),
		fish("MagmaRift", "YuleLogSalamander", "Yule Log Salamander", 9_000_000),
		fish("MagmaRift", "CocoaHippo", "Hot Cocoa Hippo", 12_000_000),
		fish("GlacierDepths", "Moosewhal", "Moosewhal", 30_000_000),
		fish("GlacierDepths", "ArcticFoxfin", "Arctic Foxfin", 35_000_000),
		fish("LostAtlantis", "GoldenBellTurtle", "Golden Bell Turtle", 150_000_000),
		fish("LostAtlantis", "OrnamentSeal", "Ornament Seal", 180_000_000),
		fish("BoneyardAbyss", "SkeleReindeer", "Skele Reindeer", 650_000_000),
		fish("BoneyardAbyss", "CoalCroc", "Coal Croc", 850_000_000),
		fish("DragonTrench", "TinselDragon", "Tinsel Dragon", 2_000_000_000),
		fish("DragonTrench", "CandyWyvern", "Candy Wyvern", 2_500_000_000),
		fish("ThunderFjord", "SleighWalrus", "Sleigh Walrus", 9_500_000_000),
		fish("ThunderFjord", "BlizzardYak", "Blizzard Yak", 10_000_000_000),
		fish("StarfallRift", "NorthStarWhale", "North Star Whale", 50_000_000_000),
		fish("StarfallRift", "StarlightStag", "Starlight Stag", 60_000_000_000),
		fish("DreamingVoid", "SugarplumUnicorn", "Sugarplum Unicorn", 180_000_000_000),
		fish("DreamingVoid", "FrostLeviathan", "Father Frost Leviathan", 200_000_000_000),
		{
			id = "ChristmasTree",
			name = "Christmas Tree",
			rarity = RARITY,
			baseIncome = 100, -- it is for the Prismatic luck, not the coins
			look = { plan = "tree", body = "#1E9E4A", accent = "#FFD23F", fin = "#E8313A", glow = true },
		},
		eggAnimal("EggElfFox", "Elf Fox"),
		eggAnimal("EggSantaBear", "Santa Bear"),
		eggAnimal("EggNutcrackerLion", "Nutcracker Lion"),
		eggAnimal("EggGingerbreadGriffin", "Gingerbread Griffin"),
		eggAnimal("EggFrostPanther", "Frost Panther"),
		eggAnimal("EggHollyDragon", "Holly Dragon"),
	} :: { EventSpecies },
}

return Christmas
