--!strict
-- Every catchable animal. Each belongs to one ocean region (Config/Eggs `species`) and one rarity:
-- a catch rolls the rarity, then a species of that rarity (the per-region mix is in Config/Eggs; rarer always
-- earns more inside a region, rarities re-assigned by income rank 2026-12-21). baseIncome = coins/s before variant,
-- mutation and size: the one place to tune income. Income curve (user
-- 2026-12-21): regions 1-2 as set by the user, 3-12 rise smoothly to x5 of the older values in regions 13-16.
-- Edit in docs/FISH_INCOME.xlsx (tools/income_sheet.py import). tests/config.spec.luau checks that income climbs with rarity.
-- File order inside a region = income order (not 2 Common, then one per tier any more).
-- `look` drives Visual/AnimalBuilder (plan = body type; colors; flags). Roster v5 (2026-12-20): 32 kept,
-- 32 replaced, 64 new; `-- roster plan:` is the body plan art-rabbit builds, the look is a placeholder until then.

export type Look = {
	plan: string, -- fish | tang | puffer | seahorse | lionfish | shark | ray | eel | jelly | octopus | turtle | whale | squid | angler | serpent
	body: string,
	accent: string,
	fin: string,
	scale: number?,
	glow: boolean?, -- neon accents + light (Mythic / Secret look)
	ghost: boolean?, -- see-through body
	stripes: number?,
	spots: boolean?,
	dots: boolean?, -- glowing photophores
	long: boolean?,
	fat: boolean?,
	leafy: boolean?,
	hammer: boolean?,
}

export type Species = { id: string, name: string, rarity: string, baseIncome: number, look: Look }

local Species: { Species } = {
	-- Coral Cove
	{
		id = "Clownfish",
		name = "Clownfish",
		rarity = "Common",
		baseIncome = 2,
		look = { plan = "fish", body = "#FF7A1A", accent = "#FFFFFF", fin = "#1A1A1A", stripes = 3 },
	},
	{
		id = "Piggyfin",
		name = "Piggyfin",
		rarity = "Common",
		baseIncome = 3,
		look = { plan = "quadruped", body = "#FFB3C6", accent = "#FF8FAB", fin = "#FF6F91" }, -- roster plan: quadruped
	},
	{
		id = "Pufferfish",
		name = "Pufferfish",
		rarity = "Common",
		baseIncome = 5,
		look = { plan = "puffer", body = "#E8C55A", accent = "#FFF4D0", fin = "#8A6A2A" },
	},
	{
		id = "Cluckfish",
		name = "Cluckfish",
		rarity = "Uncommon",
		baseIncome = 15,
		look = { plan = "bird", body = "#FFFFFF", accent = "#FF3B30", fin = "#FFC107" }, -- roster plan: bird
	},
	{
		id = "Lionfish",
		name = "Lionfish",
		rarity = "Uncommon",
		baseIncome = 20,
		look = { plan = "lionfish", body = "#D9442B", accent = "#FFF0E0", fin = "#7A1A10", stripes = 4 },
	},
	{
		id = "MooShark",
		name = "Moo Shark",
		rarity = "Rare",
		baseIncome = 30,
		look = { plan = "fish", body = "#FFFFFF", accent = "#1A1A1A", fin = "#FFB3C6" }, -- roster plan: fish
	},
	{
		id = "GoldenMantaRay",
		name = "Golden Manta Ray",
		rarity = "Epic",
		baseIncome = 45,
		look = { plan = "ray", body = "#FFC83D", accent = "#FFF2B0", fin = "#B07A10", glow = true },
	},
	{
		id = "SeaUnicorn",
		name = "Sea Unicorn",
		rarity = "Legendary",
		baseIncome = 100,
		look = { plan = "quadruped", body = "#FFFFFF", accent = "#FF80DF", fin = "#80E0FF", glow = true }, -- roster plan: quadruped
	},
	-- Kelpwood Forest
	{
		id = "Garibaldi",
		name = "Garibaldi",
		rarity = "Common",
		baseIncome = 15,
		look = { plan = "fish", body = "#FF6A00", accent = "#FFB070", fin = "#C04A00" },
	},
	{
		id = "Moofish",
		name = "Moofish",
		rarity = "Common",
		baseIncome = 18,
		look = { plan = "quadruped", body = "#FFFFFF", accent = "#1A1A1A", fin = "#FFB3C6" }, -- roster plan: quadruped
	},
	{
		id = "MorayEel",
		name = "Moray Eel",
		rarity = "Uncommon",
		baseIncome = 25,
		look = { plan = "eel", body = "#4F7A2A", accent = "#C9D96A", fin = "#24380F" },
	},
	{
		id = "LeafySeaDragon",
		name = "Leafy Sea Dragon",
		rarity = "Uncommon",
		baseIncome = 35,
		look = { plan = "seahorse", body = "#9ACD32", accent = "#E3F59A", fin = "#4E7A1A", leafy = true },
	},
	{
		id = "Baaracuda",
		name = "Baa-racuda",
		rarity = "Rare",
		baseIncome = 40,
		look = { plan = "fish", body = "#F5F5F0", accent = "#2A2A2A", fin = "#BDBDBD" }, -- roster plan: fish
	},
	{
		id = "GiantOctopus",
		name = "Giant Octopus",
		rarity = "Rare",
		baseIncome = 60,
		look = { plan = "octopus", body = "#C0392B", accent = "#F5B7B1", fin = "#6E1A12" },
	},
	{
		id = "Kelpie",
		name = "Kelpie",
		rarity = "Epic",
		baseIncome = 120,
		look = { plan = "quadruped", body = "#2E7D32", accent = "#A5D6A7", fin = "#FFD54F", glow = true }, -- roster plan: quadruped
	},
	{
		id = "SpiritStag",
		name = "Spirit Stag",
		rarity = "Legendary",
		baseIncome = 300,
		look = { plan = "quadruped", body = "#E8FFF0", accent = "#66FFCC", fin = "#FFD54F", glow = true }, -- roster plan: quadruped
	},
	-- Sapphire Reef
	{
		id = "Parrotfish",
		name = "Parrotfish",
		rarity = "Common",
		baseIncome = 75,
		look = { plan = "fish", body = "#2EC4B6", accent = "#FF8FC8", fin = "#1A7A70" },
	},
	{
		id = "Pupfish",
		name = "Pupfish",
		rarity = "Uncommon",
		baseIncome = 80,
		look = { plan = "quadruped", body = "#D9A066", accent = "#FFFFFF", fin = "#8D5A2B" }, -- roster plan: quadruped
	},
	{
		id = "MoonJellyfish",
		name = "Moon Jellyfish",
		rarity = "Uncommon",
		baseIncome = 100,
		look = { plan = "jelly", body = "#CFE8FF", accent = "#FFB6E1", fin = "#9BC9FF" },
	},
	{
		id = "Catfish",
		name = "Kitty Catfish",
		rarity = "Rare",
		baseIncome = 150,
		look = { plan = "quadruped", body = "#FFA726", accent = "#FFFFFF", fin = "#E65100" }, -- roster plan: quadruped
	},
	{
		id = "BunnyRay",
		name = "Bunny Ray",
		rarity = "Rare",
		baseIncome = 200,
		look = { plan = "fish", body = "#F8F8FF", accent = "#FFB3C6", fin = "#B0BEC5" }, -- roster plan: fish
	},
	{
		id = "HammerheadShark",
		name = "Hammerhead Shark",
		rarity = "Epic",
		baseIncome = 300,
		look = { plan = "shark", body = "#7D8C99", accent = "#E8EEF2", fin = "#3A4550", hammer = true },
	},
	{
		id = "PeacockFish",
		name = "Peacock Fish",
		rarity = "Epic",
		baseIncome = 600,
		look = { plan = "bird", body = "#1565C0", accent = "#00E5A0", fin = "#FFD54F", glow = true }, -- roster plan: bird
	},
	{
		id = "AzureReefDragon",
		name = "Azure Reef Dragon",
		rarity = "Legendary",
		baseIncome = 1500,
		look = { plan = "serpent", body = "#1E90FF", accent = "#7FFFD4", fin = "#FFD23F", glow = true, scale = 1.6 },
	},
	-- Sunken Shipwreck
	{
		id = "Barracuda",
		name = "Barracuda",
		rarity = "Uncommon",
		baseIncome = 300,
		look = { plan = "fish", body = "#B8C4CC", accent = "#F0F4F6", fin = "#5A6670", long = true },
	},
	{
		id = "PollyParrot",
		name = "Polly Parrotfin",
		rarity = "Rare",
		baseIncome = 400,
		look = { plan = "bird", body = "#2ECC40", accent = "#FF3B30", fin = "#FFD700" }, -- roster plan: bird
	},
	{
		id = "BilgeRat",
		name = "Bilge Ratfish",
		rarity = "Rare",
		baseIncome = 600,
		look = { plan = "quadruped", body = "#8D8D8D", accent = "#FFB3C6", fin = "#5A5A5A" }, -- roster plan: quadruped
	},
	{
		id = "ElectricRay",
		name = "Electric Ray",
		rarity = "Epic",
		baseIncome = 750,
		look = { plan = "ray", body = "#D4B44A", accent = "#FFF59A", fin = "#6A5A1A" },
	},
	{
		id = "SeaGoat",
		name = "Sea Goat",
		rarity = "Epic",
		baseIncome = 1000,
		look = { plan = "quadruped", body = "#C8B89A", accent = "#FFFFFF", fin = "#5D4037" }, -- roster plan: quadruped
	},
	{
		id = "WalrusPirate",
		name = "Walrus Pirate",
		rarity = "Epic",
		baseIncome = 1500,
		look = { plan = "quadruped", body = "#8D6E63", accent = "#FFF8E1", fin = "#3E2723" }, -- roster plan: quadruped
	},
	{
		id = "KrakenSquid",
		name = "Kraken Squid",
		rarity = "Legendary",
		baseIncome = 2500,
		look = { plan = "squid", body = "#B3261E", accent = "#FF8A80", fin = "#4A0A06", glow = true },
	},
	{
		id = "PhantomGalleonWhale",
		name = "Phantom Galleon Whale",
		rarity = "Legendary",
		baseIncome = 6000,
		look = {
			plan = "whale",
			body = "#9FE8FF",
			accent = "#FFFFFF",
			fin = "#3A6A80",
			ghost = true,
			glow = true,
			scale = 1.4,
		},
	},
	-- Twilight Waters
	{
		id = "Lanternfish",
		name = "Lanternfish",
		rarity = "Uncommon",
		baseIncome = 1500,
		look = { plan = "fish", body = "#3A3F5A", accent = "#7CF3FF", fin = "#1A1D2E", dots = true },
	},
	{
		id = "GlowBat",
		name = "Glow Batfish",
		rarity = "Rare",
		baseIncome = 2000,
		look = { plan = "bird", body = "#3A2F5A", accent = "#B388FF", fin = "#1A1030" }, -- roster plan: bird
	},
	{
		id = "Owlfish",
		name = "Owlfish",
		rarity = "Epic",
		baseIncome = 2500,
		look = { plan = "bird", body = "#8D6E63", accent = "#FFE082", fin = "#4E342E" }, -- roster plan: bird
	},
	{
		id = "VampireSquid",
		name = "Vampire Squid",
		rarity = "Epic",
		baseIncome = 4000,
		look = { plan = "squid", body = "#7A0F1E", accent = "#FF4A6A", fin = "#2A0408" },
	},
	{
		id = "MoonWolf",
		name = "Moon Wolf",
		rarity = "Epic",
		baseIncome = 4500,
		look = { plan = "quadruped", body = "#90A4AE", accent = "#E3F2FD", fin = "#37474F" }, -- roster plan: quadruped
	},
	{
		id = "SpermWhale",
		name = "Sperm Whale",
		rarity = "Legendary",
		baseIncome = 6000,
		look = { plan = "whale", body = "#6E6E78", accent = "#B0B0BA", fin = "#2E2E36" },
	},
	{
		id = "NineTailFox",
		name = "Nine-Tail Fox",
		rarity = "Legendary",
		baseIncome = 15000,
		look = { plan = "quadruped", body = "#FF9800", accent = "#FFF3E0", fin = "#7C4DFF", glow = true }, -- roster plan: quadruped
	},
	{
		id = "EclipseSerpent",
		name = "Eclipse Serpent",
		rarity = "Mythic",
		baseIncome = 30000,
		look = { plan = "serpent", body = "#1A1A1A", accent = "#FFD23F", fin = "#FF6A00", glow = true, scale = 1.7 },
	},
	-- Midnight Trench
	{
		id = "Anglerfish",
		name = "Anglerfish",
		rarity = "Rare",
		baseIncome = 7500,
		look = { plan = "angler", body = "#3B2F2F", accent = "#7A5A50", fin = "#1A1212" },
	},
	{
		id = "ArmadilloFish",
		name = "Armadillo Fish",
		rarity = "Epic",
		baseIncome = 10000,
		look = { plan = "quadruped", body = "#A1887F", accent = "#D7CCC8", fin = "#5D4037" }, -- roster plan: quadruped
	},
	{
		id = "RhinoFish",
		name = "Rhino Fish",
		rarity = "Epic",
		baseIncome = 15000,
		look = { plan = "quadruped", body = "#78909C", accent = "#CFD8DC", fin = "#37474F" }, -- roster plan: quadruped
	},
	{
		id = "DumboOctopus",
		name = "Dumbo Octopus",
		rarity = "Epic",
		baseIncome = 20000,
		look = { plan = "octopus", body = "#FF9EC4", accent = "#FFE0EE", fin = "#B0507A" },
	},
	{
		id = "GoblinShark",
		name = "Goblin Shark",
		rarity = "Legendary",
		baseIncome = 25000,
		look = { plan = "shark", body = "#E8A0A8", accent = "#FFE0E4", fin = "#8A4A52", long = true },
	},
	{
		id = "ColossalSquid",
		name = "Colossal Squid",
		rarity = "Legendary",
		baseIncome = 30000,
		look = { plan = "squid", body = "#C2185B", accent = "#FF80AB", fin = "#5A0A28", scale = 1.3 },
	},
	{
		id = "ShadowPanther",
		name = "Shadow Panther",
		rarity = "Legendary",
		baseIncome = 60000,
		look = { plan = "quadruped", body = "#121212", accent = "#7C4DFF", fin = "#00E5FF", glow = true }, -- roster plan: quadruped
	},
	{
		id = "MedusaJelly",
		name = "Medusa Jelly",
		rarity = "Mythic",
		baseIncome = 150000,
		look = { plan = "tentacled", body = "#00C853", accent = "#FFD54F", fin = "#1B5E20", glow = true }, -- roster plan: tentacled
	},
	-- Abyssal Kingdom
	{
		id = "ElephantFish",
		name = "Elephant Fish",
		rarity = "Rare",
		baseIncome = 30000,
		look = { plan = "quadruped", body = "#9E9E9E", accent = "#F5F5F5", fin = "#616161" }, -- roster plan: quadruped
	},
	{
		id = "Fangtooth",
		name = "Fangtooth",
		rarity = "Epic",
		baseIncome = 40000,
		look = { plan = "angler", body = "#2A1A1A", accent = "#E0E0E0", fin = "#0A0505" },
	},
	{
		id = "SeaLion",
		name = "Sea Lion",
		rarity = "Epic",
		baseIncome = 60000,
		look = { plan = "quadruped", body = "#E0A050", accent = "#8D4A10", fin = "#FFD54F" }, -- roster plan: quadruped
	},
	{
		id = "GhostShark",
		name = "Ghost Shark",
		rarity = "Legendary",
		baseIncome = 75000,
		look = { plan = "shark", body = "#D8E0E8", accent = "#FFFFFF", fin = "#7A8898", ghost = true },
	},
	{
		id = "GorillaGrouper",
		name = "Gorilla Grouper",
		rarity = "Legendary",
		baseIncome = 100000,
		look = { plan = "humanoid", body = "#37474F", accent = "#90A4AE", fin = "#263238" }, -- roster plan: humanoid
	},
	{
		id = "BlueWhale",
		name = "Blue Whale",
		rarity = "Legendary",
		baseIncome = 150000,
		look = { plan = "whale", body = "#3A6EA5", accent = "#A8C8E8", fin = "#1A3A5A", scale = 1.3 },
	},
	{
		id = "CrystalKraken",
		name = "Crystal Kraken",
		rarity = "Legendary",
		baseIncome = 300000,
		look = {
			plan = "octopus",
			body = "#A0F0FF",
			accent = "#FFFFFF",
			fin = "#3AA0C0",
			ghost = true,
			glow = true,
			scale = 1.5,
		},
	},
	{
		id = "RoyalGriffin",
		name = "Royal Griffin",
		rarity = "Mythic",
		baseIncome = 750000,
		look = { plan = "bird", body = "#FFD54F", accent = "#FFFFFF", fin = "#8D6E63", glow = true }, -- roster plan: bird
	},
	-- The Forgotten Deep
	{
		id = "Bonefish",
		name = "Bonefish",
		rarity = "Epic",
		baseIncome = 150000,
		look = { plan = "fish", body = "#E8E4D8", accent = "#FFFFFF", fin = "#8A8678" },
	},
	{
		id = "MammothFish",
		name = "Mammoth Fish",
		rarity = "Epic",
		baseIncome = 200000,
		look = { plan = "quadruped", body = "#8D6E63", accent = "#FFF8E1", fin = "#4E342E" }, -- roster plan: quadruped
	},
	{
		id = "SabertoothFish",
		name = "Sabertooth Fish",
		rarity = "Legendary",
		baseIncome = 250000,
		look = { plan = "quadruped", body = "#D7A060", accent = "#FFFFFF", fin = "#6D4C41" }, -- roster plan: quadruped
	},
	{
		id = "DodoFish",
		name = "Dodo Fish",
		rarity = "Legendary",
		baseIncome = 400000,
		look = { plan = "bird", body = "#9E9E9E", accent = "#FFEB3B", fin = "#5D4037" }, -- roster plan: bird
	},
	{
		id = "Megalodon",
		name = "Megalodon",
		rarity = "Legendary",
		baseIncome = 450000,
		look = { plan = "shark", body = "#5A6470", accent = "#D0D6DC", fin = "#20262C", scale = 1.6 },
	},
	{
		id = "AncientWhale",
		name = "Ancient Whale",
		rarity = "Legendary",
		baseIncome = 600000,
		look = { plan = "whale", body = "#2A4A6A", accent = "#9FE8FF", fin = "#0A1A2A", glow = true, scale = 1.5 },
	},
	{
		id = "Plesiosaur",
		name = "Plesiosaur",
		rarity = "Mythic",
		baseIncome = 1500000,
		look = { plan = "serpent", body = "#4E7D5A", accent = "#C5E1A5", fin = "#1B3A20", glow = true }, -- roster plan: serpent
	},
	{
		id = "TheForgottenOne",
		name = "The Forgotten One",
		rarity = "Secret",
		baseIncome = 3000000,
		look = { plan = "serpent", body = "#FFFFFF", accent = "#B05CFF", fin = "#5CFFE0", glow = true, scale = 2 },
	},
	-- Magma Rift
	{
		id = "MagmaNewt",
		name = "Magma Newt",
		rarity = "Epic",
		baseIncome = 750000,
		look = { plan = "quadruped", body = "#FF7043", accent = "#FFD180", fin = "#3E2723" }, -- roster plan: quadruped
	},
	{
		id = "CinderHog",
		name = "Cinder Hog",
		rarity = "Legendary",
		baseIncome = 1000000,
		look = { plan = "quadruped", body = "#5D4037", accent = "#FF6D00", fin = "#FFAB40" }, -- roster plan: quadruped
	},
	{
		id = "ObsidianEel",
		name = "Obsidian Eel",
		rarity = "Legendary",
		baseIncome = 1500000,
		look = { plan = "serpent", body = "#212121", accent = "#FF3D00", fin = "#FF9100" }, -- roster plan: serpent
	},
	{
		id = "BlazeRooster",
		name = "Blaze Rooster",
		rarity = "Legendary",
		baseIncome = 2000000,
		look = { plan = "bird", body = "#FF5722", accent = "#FFEB3B", fin = "#B71C1C" }, -- roster plan: bird
	},
	{
		id = "MagmaGolem",
		name = "Magma Golem",
		rarity = "Legendary",
		baseIncome = 2500000,
		look = { plan = "humanoid", body = "#4E342E", accent = "#FF6D00", fin = "#FFD180" }, -- roster plan: humanoid
	},
	{
		id = "FireDrake",
		name = "Fire Drake",
		rarity = "Mythic",
		baseIncome = 3000000,
		look = { plan = "dragon", body = "#D84315", accent = "#FFCC80", fin = "#3E2723" }, -- roster plan: dragon
	},
	{
		id = "PhoenixKoi",
		name = "Phoenix Koi",
		rarity = "Mythic",
		baseIncome = 6000000,
		look = { plan = "bird", body = "#FF6F00", accent = "#FFEB3B", fin = "#FF1744", glow = true }, -- roster plan: bird
	},
	{
		id = "MoltenIfrit",
		name = "Molten Ifrit",
		rarity = "Secret",
		baseIncome = 15000000,
		look = { plan = "humanoid", body = "#FF3D00", accent = "#FFFF8D", fin = "#212121", glow = true }, -- roster plan: humanoid
	},
	-- Glacier Depths
	{
		id = "PenguinFish",
		name = "Penguin Fish",
		rarity = "Epic",
		baseIncome = 4000000,
		look = { plan = "bird", body = "#263238", accent = "#FFFFFF", fin = "#FFA000" }, -- roster plan: bird
	},
	{
		id = "Snowpup",
		name = "Snowpup",
		rarity = "Legendary",
		baseIncome = 4500000,
		look = { plan = "quadruped", body = "#FFFFFF", accent = "#B3E5FC", fin = "#90A4AE" }, -- roster plan: quadruped
	},
	{
		id = "IceNarwhal",
		name = "Ice Narwhal",
		rarity = "Legendary",
		baseIncome = 6000000,
		look = { plan = "fish", body = "#B3E5FC", accent = "#FFFFFF", fin = "#4FC3F7" }, -- roster plan: fish
	},
	{
		id = "Yetifin",
		name = "Yetifin",
		rarity = "Legendary",
		baseIncome = 7500000,
		look = { plan = "humanoid", body = "#FFFFFF", accent = "#81D4FA", fin = "#546E7A" }, -- roster plan: humanoid
	},
	{
		id = "FrostWolf",
		name = "Frost Wolf",
		rarity = "Mythic",
		baseIncome = 10000000,
		look = { plan = "quadruped", body = "#E3F2FD", accent = "#4FC3F7", fin = "#1565C0" }, -- roster plan: quadruped
	},
	{
		id = "IceWyvern",
		name = "Ice Wyvern",
		rarity = "Mythic",
		baseIncome = 15000000,
		look = { plan = "dragon", body = "#81D4FA", accent = "#FFFFFF", fin = "#01579B" }, -- roster plan: dragon
	},
	{
		id = "FrostSerpent",
		name = "Frost Serpent",
		rarity = "Mythic",
		baseIncome = 30000000,
		look = { plan = "serpent", body = "#E1F5FE", accent = "#00B0FF", fin = "#01579B", glow = true }, -- roster plan: serpent
	},
	{
		id = "Ymir",
		name = "Ymir the Frost Giant",
		rarity = "Secret",
		baseIncome = 75000000,
		look = { plan = "humanoid", body = "#B3E5FC", accent = "#FFFFFF", fin = "#0D47A1", glow = true }, -- roster plan: humanoid
	},
	-- Lost Atlantis
	{
		id = "HippocampusFoal",
		name = "Hippocampus Foal",
		rarity = "Epic",
		baseIncome = 15000000,
		look = { plan = "quadruped", body = "#4DD0E1", accent = "#FFFFFF", fin = "#00838F" }, -- roster plan: quadruped
	},
	{
		id = "AmphoraOctopus",
		name = "Amphora Octopus",
		rarity = "Legendary",
		baseIncome = 20000000,
		look = { plan = "tentacled", body = "#FF8A65", accent = "#FFF3E0", fin = "#BF360C" }, -- roster plan: tentacled
	},
	{
		id = "SirenBird",
		name = "Siren Bird",
		rarity = "Legendary",
		baseIncome = 30000000,
		look = { plan = "bird", body = "#F8BBD0", accent = "#FFD54F", fin = "#AD1457" }, -- roster plan: bird
	},
	{
		id = "CyclopsFish",
		name = "Cyclops Fish",
		rarity = "Mythic",
		baseIncome = 40000000,
		look = { plan = "fish", body = "#8BC34A", accent = "#FFFFFF", fin = "#33691E" }, -- roster plan: fish
	},
	{
		id = "MinotaurShark",
		name = "Minotaur Shark",
		rarity = "Mythic",
		baseIncome = 50000000,
		look = { plan = "humanoid", body = "#6D4C41", accent = "#FFD54F", fin = "#3E2723" }, -- roster plan: humanoid
	},
	{
		id = "Cerberus",
		name = "Cerberus",
		rarity = "Mythic",
		baseIncome = 75000000,
		look = { plan = "quadruped", body = "#212121", accent = "#FF1744", fin = "#FFD54F" }, -- roster plan: quadruped
	},
	{
		id = "Scylla",
		name = "Scylla",
		rarity = "Secret",
		baseIncome = 150000000,
		look = { plan = "tentacled", body = "#00897B", accent = "#FFD54F", fin = "#004D40", glow = true }, -- roster plan: tentacled
	},
	{
		id = "TritonKing",
		name = "Triton King",
		rarity = "Secret",
		baseIncome = 300000000,
		look = { plan = "humanoid", body = "#FFD54F", accent = "#4DD0E1", fin = "#FFFFFF", glow = true }, -- roster plan: humanoid
	},
	-- Boneyard Abyss
	{
		id = "Skelefish",
		name = "Skelefish",
		rarity = "Legendary",
		baseIncome = 75000000,
		look = { plan = "skeleton", body = "#F5F5DC", accent = "#76FF03", fin = "#9E9E80", ghost = true }, -- roster plan: skeleton
	},
	{
		id = "BonePiggy",
		name = "Bone Piggy",
		rarity = "Legendary",
		baseIncome = 100000000,
		look = { plan = "skeleton", body = "#F5F5DC", accent = "#FFB3C6", fin = "#9E9E80", ghost = true }, -- roster plan: skeleton
	},
	{
		id = "RibEel",
		name = "Rib Eel",
		rarity = "Mythic",
		baseIncome = 150000000,
		look = { plan = "skeleton", body = "#E0E0C8", accent = "#69F0AE", fin = "#757560", ghost = true }, -- roster plan: skeleton
	},
	{
		id = "SkeletonShark",
		name = "Skeleton Shark",
		rarity = "Mythic",
		baseIncome = 200000000,
		look = { plan = "skeleton", body = "#EEEED8", accent = "#00E676", fin = "#6D6D50", ghost = true }, -- roster plan: skeleton
	},
	{
		id = "SkeletonCaptain",
		name = "Skeleton Captain",
		rarity = "Mythic",
		baseIncome = 250000000,
		look = { plan = "skeleton", body = "#F5F5DC", accent = "#FFD54F", fin = "#3E2723", ghost = true }, -- roster plan: skeleton
	},
	{
		id = "BoneDragon",
		name = "Bone Dragon",
		rarity = "Mythic",
		baseIncome = 300000000,
		look = { plan = "skeleton", body = "#E8E8D0", accent = "#00E676", fin = "#424242", ghost = true }, -- roster plan: skeleton
	},
	{
		id = "NecroKraken",
		name = "Necro Kraken",
		rarity = "Secret",
		baseIncome = 600000000,
		look = { plan = "tentacled", body = "#5D5D4A", accent = "#76FF03", fin = "#1B1B10", glow = true }, -- roster plan: tentacled
	},
	{
		id = "ReaperOfTheDeep",
		name = "Reaper of the Deep",
		rarity = "Secret",
		baseIncome = 1500000000,
		look = { plan = "humanoid", body = "#1A1A1A", accent = "#76FF03", fin = "#E0E0C8", glow = true }, -- roster plan: humanoid
	},
	-- Dragon Trench
	{
		id = "DragonHatchling",
		name = "Dragon Hatchling",
		rarity = "Legendary",
		baseIncome = 400000000,
		look = { plan = "dragon", body = "#66BB6A", accent = "#FFF59D", fin = "#2E7D32" }, -- roster plan: dragon
	},
	{
		id = "WyrmlingKoi",
		name = "Wyrmling Koi",
		rarity = "Legendary",
		baseIncome = 450000000,
		look = { plan = "fish", body = "#FF7043", accent = "#FFFFFF", fin = "#FFD54F" }, -- roster plan: fish
	},
	{
		id = "Lindworm",
		name = "Lindworm",
		rarity = "Mythic",
		baseIncome = 600000000,
		look = { plan = "serpent", body = "#8D6E63", accent = "#FFD54F", fin = "#3E2723" }, -- roster plan: serpent
	},
	{
		id = "SeaWyvern",
		name = "Sea Wyvern",
		rarity = "Mythic",
		baseIncome = 750000000,
		look = { plan = "dragon", body = "#26A69A", accent = "#B2DFDB", fin = "#004D40" }, -- roster plan: dragon
	},
	{
		id = "Quetzalcoatl",
		name = "Quetzalcoatl",
		rarity = "Mythic",
		baseIncome = 1000000000,
		look = { plan = "serpent", body = "#00C853", accent = "#FFEB3B", fin = "#D50000" }, -- roster plan: serpent
	},
	{
		id = "Hydra",
		name = "Hydra",
		rarity = "Mythic",
		baseIncome = 1500000000,
		look = { plan = "serpent", body = "#2E7D32", accent = "#C6FF00", fin = "#1B5E20" }, -- roster plan: serpent
	},
	{
		id = "ElderSeaDragon",
		name = "Elder Sea Dragon",
		rarity = "Secret",
		baseIncome = 3000000000,
		look = { plan = "dragon", body = "#1565C0", accent = "#FFD54F", fin = "#0D47A1", glow = true }, -- roster plan: dragon
	},
	{
		id = "Bahamut",
		name = "Bahamut",
		rarity = "Secret",
		baseIncome = 7500000000,
		look = { plan = "dragon", body = "#FFD54F", accent = "#FFFFFF", fin = "#FF6F00", glow = true }, -- roster plan: dragon
	},
	-- Thunder Fjord
	{
		id = "StormPuffin",
		name = "Storm Puffin",
		rarity = "Legendary",
		baseIncome = 2000000000,
		look = { plan = "bird", body = "#263238", accent = "#FF7043", fin = "#FFFFFF" }, -- roster plan: bird
	},
	{
		id = "ThunderGoat",
		name = "Thunder Goat",
		rarity = "Mythic",
		baseIncome = 2500000000,
		look = { plan = "quadruped", body = "#9E9E9E", accent = "#64B5F6", fin = "#424242" }, -- roster plan: quadruped
	},
	{
		id = "RuneRaven",
		name = "Rune Raven",
		rarity = "Mythic",
		baseIncome = 3000000000,
		look = { plan = "bird", body = "#212121", accent = "#40C4FF", fin = "#424242" }, -- roster plan: bird
	},
	{
		id = "Sleipnir",
		name = "Sleipnir",
		rarity = "Mythic",
		baseIncome = 4000000000,
		look = { plan = "quadruped", body = "#ECEFF1", accent = "#64B5F6", fin = "#37474F" }, -- roster plan: quadruped
	},
	{
		id = "Valkyrie",
		name = "Valkyrie",
		rarity = "Mythic",
		baseIncome = 5000000000,
		look = { plan = "humanoid", body = "#CFD8DC", accent = "#FFD54F", fin = "#1565C0" }, -- roster plan: humanoid
	},
	{
		id = "Fenrir",
		name = "Fenrir",
		rarity = "Secret",
		baseIncome = 7500000000,
		look = { plan = "quadruped", body = "#37474F", accent = "#40C4FF", fin = "#212121" }, -- roster plan: quadruped
	},
	{
		id = "StormRoc",
		name = "Storm Roc",
		rarity = "Secret",
		baseIncome = 15000000000,
		look = { plan = "bird", body = "#455A64", accent = "#FFEB3B", fin = "#1565C0", glow = true }, -- roster plan: bird
	},
	{
		id = "Jormungandr",
		name = "Jormungandr",
		rarity = "Secret",
		baseIncome = 40000000000,
		look = { plan = "serpent", body = "#1B5E20", accent = "#40C4FF", fin = "#FFD54F", glow = true }, -- roster plan: serpent
	},
	-- Starfall Rift
	{
		id = "StarBunny",
		name = "Star Bunny",
		rarity = "Legendary",
		baseIncome = 7500000000,
		look = { plan = "quadruped", body = "#E1BEE7", accent = "#FFFFFF", fin = "#FFD54F" }, -- roster plan: quadruped
	},
	{
		id = "CometKoi",
		name = "Comet Koi",
		rarity = "Mythic",
		baseIncome = 10000000000,
		look = { plan = "fish", body = "#82B1FF", accent = "#FFFFFF", fin = "#FFD54F" }, -- roster plan: fish
	},
	{
		id = "NebulaJelly",
		name = "Nebula Jelly",
		rarity = "Mythic",
		baseIncome = 15000000000,
		look = { plan = "tentacled", body = "#E040FB", accent = "#00E5FF", fin = "#4A148C" }, -- roster plan: tentacled
	},
	{
		id = "LunarOwl",
		name = "Lunar Owl",
		rarity = "Mythic",
		baseIncome = 20000000000,
		look = { plan = "bird", body = "#CFD8DC", accent = "#FFF59D", fin = "#5C6BC0" }, -- roster plan: bird
	},
	{
		id = "Qilin",
		name = "Qilin",
		rarity = "Mythic",
		baseIncome = 25000000000,
		look = { plan = "quadruped", body = "#FFD54F", accent = "#4DD0E1", fin = "#D84315" }, -- roster plan: quadruped
	},
	{
		id = "StarPegasus",
		name = "Star Pegasus",
		rarity = "Secret",
		baseIncome = 30000000000,
		look = { plan = "quadruped", body = "#FFFFFF", accent = "#B388FF", fin = "#FFD54F" }, -- roster plan: quadruped
	},
	{
		id = "GalaxyWhale",
		name = "Galaxy Whale",
		rarity = "Secret",
		baseIncome = 60000000000,
		look = { plan = "fish", body = "#1A237E", accent = "#E040FB", fin = "#00E5FF", glow = true }, -- roster plan: fish
	},
	{
		id = "Ryujin",
		name = "Ryujin",
		rarity = "Secret",
		baseIncome = 150000000000,
		look = { plan = "dragon", body = "#FFFFFF", accent = "#E040FB", fin = "#FFD54F", glow = true }, -- roster plan: dragon
	},
	-- The Dreaming Void
	{
		id = "Eyefish",
		name = "Eyefish",
		rarity = "Mythic",
		baseIncome = 40000000000,
		look = { plan = "fish", body = "#311B92", accent = "#FFFFFF", fin = "#76FF03" }, -- roster plan: fish
	},
	{
		id = "VoidPiglet",
		name = "Void Piglet",
		rarity = "Mythic",
		baseIncome = 50000000000,
		look = { plan = "quadruped", body = "#4A148C", accent = "#76FF03", fin = "#1A0033" }, -- roster plan: quadruped
	},
	{
		id = "FacelessEel",
		name = "Faceless Eel",
		rarity = "Mythic",
		baseIncome = 60000000000,
		look = { plan = "serpent", body = "#1A1A1A", accent = "#9E9E9E", fin = "#4A148C" }, -- roster plan: serpent
	},
	{
		id = "BrainJelly",
		name = "Brain Jelly",
		rarity = "Mythic",
		baseIncome = 100000000000,
		look = { plan = "tentacled", body = "#F48FB1", accent = "#76FF03", fin = "#880E4F" }, -- roster plan: tentacled
	},
	{
		id = "VoidWatcher",
		name = "Void Watcher",
		rarity = "Secret",
		baseIncome = 150000000000,
		look = { plan = "humanoid", body = "#212121", accent = "#76FF03", fin = "#6A1B9A" }, -- roster plan: humanoid
	},
	{
		id = "ElderKraken",
		name = "Elder Kraken",
		rarity = "Secret",
		baseIncome = 200000000000,
		look = { plan = "tentacled", body = "#4A148C", accent = "#76FF03", fin = "#1A0033" }, -- roster plan: tentacled
	},
	{
		id = "Leviathan",
		name = "Leviathan",
		rarity = "Secret",
		baseIncome = 300000000000,
		look = { plan = "serpent", body = "#0D47A1", accent = "#76FF03", fin = "#000000", glow = true }, -- roster plan: serpent
	},
	{
		id = "TheDreamer",
		name = "The Dreamer Below",
		rarity = "Secret",
		baseIncome = 750000000000,
		look = { plan = "tentacled", body = "#1B5E20", accent = "#76FF03", fin = "#000000", glow = true }, -- roster plan: tentacled
	},
	-- Crystal Nebula (balance test: stand-in fish)
	{
		id = "CrystalCometKoi",
		name = "Crystal Comet Koi",
		rarity = "Mythic",
		baseIncome = 200000000000,
		look = { plan = "fish", body = "#82B1FF", accent = "#FFFFFF", fin = "#FFD54F" },
	},
	{
		id = "CrystalNebulaJelly",
		name = "Crystal Nebula Jelly",
		rarity = "Mythic",
		baseIncome = 250000000000,
		look = { plan = "tentacled", body = "#E040FB", accent = "#00E5FF", fin = "#4A148C" },
	},
	{
		id = "CrystalLunarOwl",
		name = "Crystal Lunar Owl",
		rarity = "Mythic",
		baseIncome = 300000000000,
		look = { plan = "bird", body = "#CFD8DC", accent = "#FFF59D", fin = "#5C6BC0" },
	},
	{
		id = "CrystalIceWyvern",
		name = "Crystal Ice Wyvern",
		rarity = "Mythic",
		baseIncome = 400000000000,
		look = { plan = "dragon", body = "#81D4FA", accent = "#FFFFFF", fin = "#01579B" },
	},
	{
		id = "CrystalStarPegasus",
		name = "Crystal Star Pegasus",
		rarity = "Secret",
		baseIncome = 500000000000,
		look = { plan = "quadruped", body = "#FFFFFF", accent = "#B388FF", fin = "#FFD54F" },
	},
	{
		id = "CrystalGalaxyWhale",
		name = "Crystal Galaxy Whale",
		rarity = "Secret",
		baseIncome = 750000000000,
		look = { plan = "fish", body = "#1A237E", accent = "#E040FB", fin = "#00E5FF", glow = true },
	},
	{
		id = "CrystalYmir",
		name = "Crystal Ymir the Frost Giant",
		rarity = "Secret",
		baseIncome = 1500000000000,
		look = { plan = "humanoid", body = "#B3E5FC", accent = "#FFFFFF", fin = "#0D47A1", glow = true },
	},
	{
		id = "CrystalRyujin",
		name = "Crystal Ryujin",
		rarity = "Secret",
		baseIncome = 4000000000000,
		look = { plan = "dragon", body = "#FFFFFF", accent = "#E040FB", fin = "#FFD54F", glow = true },
	},
	-- Clockwork Abyss (balance test: stand-in fish)
	{
		id = "ClockworkMinotaurShark",
		name = "Clockwork Minotaur Shark",
		rarity = "Mythic",
		baseIncome = 750000000000,
		look = { plan = "humanoid", body = "#6D4C41", accent = "#FFD54F", fin = "#3E2723" },
	},
	{
		id = "ClockworkSkeletonShark",
		name = "Clockwork Skeleton Shark",
		rarity = "Mythic",
		baseIncome = 1000000000000,
		look = { plan = "skeleton", body = "#EEEED8", accent = "#00E676", fin = "#6D6D50", ghost = true },
	},
	{
		id = "ClockworkCyclopsFish",
		name = "Clockwork Cyclops Fish",
		rarity = "Mythic",
		baseIncome = 1500000000000,
		look = { plan = "fish", body = "#8BC34A", accent = "#FFFFFF", fin = "#33691E" },
	},
	{
		id = "ClockworkLindworm",
		name = "Clockwork Lindworm",
		rarity = "Mythic",
		baseIncome = 2000000000000,
		look = { plan = "serpent", body = "#8D6E63", accent = "#FFD54F", fin = "#3E2723" },
	},
	{
		id = "ClockworkScylla",
		name = "Clockwork Scylla",
		rarity = "Secret",
		baseIncome = 2500000000000,
		look = { plan = "tentacled", body = "#00897B", accent = "#FFD54F", fin = "#004D40", glow = true },
	},
	{
		id = "ClockworkTheForgottenOne",
		name = "Clockwork Forgotten One",
		rarity = "Secret",
		baseIncome = 3000000000000,
		look = { plan = "serpent", body = "#FFFFFF", accent = "#B05CFF", fin = "#5CFFE0", glow = true, scale = 2 },
	},
	{
		id = "ClockworkElderSeaDragon",
		name = "Clockwork Elder Sea Dragon",
		rarity = "Secret",
		baseIncome = 7500000000000,
		look = { plan = "dragon", body = "#1565C0", accent = "#FFD54F", fin = "#0D47A1", glow = true },
	},
	{
		id = "ClockworkBahamut",
		name = "Clockwork Bahamut",
		rarity = "Secret",
		baseIncome = 15000000000000,
		look = { plan = "dragon", body = "#FFD54F", accent = "#FFFFFF", fin = "#FF6F00", glow = true },
	},
	-- Sunken Heaven (balance test: stand-in fish)
	{
		id = "AngelThunderGoat",
		name = "Angel Thunder Goat",
		rarity = "Mythic",
		baseIncome = 4000000000000,
		look = { plan = "quadruped", body = "#9E9E9E", accent = "#64B5F6", fin = "#424242" },
	},
	{
		id = "AngelRuneRaven",
		name = "Angel Rune Raven",
		rarity = "Mythic",
		baseIncome = 5000000000000,
		look = { plan = "bird", body = "#212121", accent = "#40C4FF", fin = "#424242" },
	},
	{
		id = "AngelValkyrie",
		name = "Angel Valkyrie",
		rarity = "Mythic",
		baseIncome = 6000000000000,
		look = { plan = "humanoid", body = "#CFD8DC", accent = "#FFD54F", fin = "#1565C0" },
	},
	{
		id = "AngelQilin",
		name = "Angel Qilin",
		rarity = "Mythic",
		baseIncome = 10000000000000,
		look = { plan = "quadruped", body = "#FFD54F", accent = "#4DD0E1", fin = "#D84315" },
	},
	{
		id = "AngelTritonKing",
		name = "Angel Triton King",
		rarity = "Secret",
		baseIncome = 15000000000000,
		look = { plan = "humanoid", body = "#FFD54F", accent = "#4DD0E1", fin = "#FFFFFF", glow = true },
	},
	{
		id = "AngelFenrir",
		name = "Angel Fenrir",
		rarity = "Secret",
		baseIncome = 20000000000000,
		look = { plan = "quadruped", body = "#37474F", accent = "#40C4FF", fin = "#212121" },
	},
	{
		id = "AngelStormRoc",
		name = "Angel Storm Roc",
		rarity = "Secret",
		baseIncome = 30000000000000,
		look = { plan = "bird", body = "#455A64", accent = "#FFEB3B", fin = "#1565C0", glow = true },
	},
	{
		id = "AngelJormungandr",
		name = "Angel Jormungandr",
		rarity = "Secret",
		baseIncome = 75000000000000,
		look = { plan = "serpent", body = "#1B5E20", accent = "#40C4FF", fin = "#FFD54F", glow = true },
	},
	-- Edge of the World (balance test: stand-in fish)
	{
		id = "DoomFireDrake",
		name = "Doom Fire Drake",
		rarity = "Mythic",
		baseIncome = 20000000000000,
		look = { plan = "dragon", body = "#D84315", accent = "#FFCC80", fin = "#3E2723" },
	},
	{
		id = "DoomCerberus",
		name = "Doom Cerberus",
		rarity = "Mythic",
		baseIncome = 25000000000000,
		look = { plan = "quadruped", body = "#212121", accent = "#FF1744", fin = "#FFD54F" },
	},
	{
		id = "DoomHydra",
		name = "Doom Hydra",
		rarity = "Mythic",
		baseIncome = 30000000000000,
		look = { plan = "serpent", body = "#2E7D32", accent = "#C6FF00", fin = "#1B5E20" },
	},
	{
		id = "DoomBoneDragon",
		name = "Doom Bone Dragon",
		rarity = "Mythic",
		baseIncome = 40000000000000,
		look = { plan = "skeleton", body = "#E8E8D0", accent = "#00E676", fin = "#424242", ghost = true },
	},
	{
		id = "DoomNecroKraken",
		name = "Doom Necro Kraken",
		rarity = "Secret",
		baseIncome = 50000000000000,
		look = { plan = "tentacled", body = "#5D5D4A", accent = "#76FF03", fin = "#1B1B10", glow = true },
	},
	{
		id = "DoomReaperOfTheDeep",
		name = "Doom Reaper of the Deep",
		rarity = "Secret",
		baseIncome = 75000000000000,
		look = { plan = "humanoid", body = "#1A1A1A", accent = "#76FF03", fin = "#E0E0C8", glow = true },
	},
	{
		id = "DoomElderKraken",
		name = "Doom Elder Kraken",
		rarity = "Secret",
		baseIncome = 150000000000000,
		look = { plan = "tentacled", body = "#4A148C", accent = "#76FF03", fin = "#1A0033" },
	},
	{
		id = "DoomTheDreamer",
		name = "Doom Dreamer Below",
		rarity = "Secret",
		baseIncome = 400000000000000,
		look = { plan = "tentacled", body = "#1B5E20", accent = "#76FF03", fin = "#000000", glow = true },
	},
}

return Species
