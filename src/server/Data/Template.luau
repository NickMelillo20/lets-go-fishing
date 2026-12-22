--!strict
-- Default player save. ProfileStore:Reconcile() fills keys missing from old saves.
-- Changing the shape of existing keys needs a migration in Migrations.luau, not an edit here alone.

return {
	schemaVersion = 12, -- = Migrations.CURRENT, so a new save skips every migration

	coins = 0,

	-- Every animal owned (placed or in the inventory). [uid] = { species, rarity, mutation, size, shine, at }
	animals = {},
	-- Animal uids placed in the aquarium (the rest are the inventory)
	pens = {},
	-- Where each placed animal swims: [uid] = { x, z } studs from the aquarium floor's center
	spots = {},

	reach = 0, -- max cast depth (m), raised at the fishing pond; = starts at 0. Unlocks regions.
	upgrades = { rod = 0, reel = 0, pens = 0, income = 0, train = 0, water = 0, plants = 0, polish = 0 }, -- rod = index into Economy.rods - 1; pens = capacity upgrades; water/plants = Config/Aquarium tier - 1
	rodEquipped = 1, -- index into Economy.rods of the rod in hand (EquipRod); 1..upgrades.rod + 1, buying a rod equips it
	discovered = {}, -- ["<species>:<None|Shiny|Prismatic>"] = true: the index; each entry is permanent luck
	milestones = {}, -- [tostring(k)] = true: collection milestones claimed (Economy.milestones)
	achievements = {}, -- [achievementId] = true: claimed
	pity = {}, -- [pityRuleId] = hatches since last hit

	titles = {}, -- [titleId] = true (Config/Cosmetics)
	decorations = {}, -- [decorationId] = true: shown in your aquarium
	hooks = {}, -- [hookId] = true: lure skins
	equipped = {}, -- { title = id?, hook = id? }

	boosts = { luck = 0, coins = 0, reach = 0, reach3 = 0 }, -- os.time() each boost runs until
	quests = { day = 0, base = {}, claimed = {} }, -- day = UTC day number; base = stats at day start
	weekly = { week = 0, base = {}, claimed = {} }, -- week = UTC week number
	daily = { day = 0, streak = 0 }, -- last claimed login-reward day and streak length
	playtime = { day = 0, seconds = 0, claimed = {} }, -- play seconds this UTC day; claimed[tostring(tier)]
	pickupAt = 0, -- os.time() the free item is back (Economy.pickup); 0 = there now
	superCasts = 0, -- Super Lucky Cast tokens (daily quests, streak, Robux)
	prismaticEggs = 0, -- Prismatic Eggs (Robux): hatched on demand (HatchPrismaticEgg), a Prismatic animal of your deepest region, x Economy.prismaticEgg.bonus income
	christmasEggs = 0, -- Christmas Eggs (Robux): hatched on demand (HatchChristmasEgg), also after the event (Config/Christmas.egg)
	christmas = { found = {}, rewarded = false }, -- event 2026: found[speciesId] = true once caught; rewarded = has the permanent 2x (Config/Christmas)
	feedbackAt = 0, -- os.time() of the last feedback sent (0 = never: the first one pays a Super Lucky Cast)
	ftue = { step = 0 },
	settings = { music = 0.5, sfx = 0.8, reducedMotion = false, skipHatch = false, screenShake = true, region = "" },
	stats = {
		casts = 0,
		hatches = 0, -- animals caught
		discoveries = 0, -- unique species x variant
		coinsEarned = 0,
		bestDepth = 0,
		rareHatches = 0,
		shinyFinds = 0, -- Shiny or Prismatic caught
		secretFinds = 0,
		capacityUpgrades = 0,
		aquariumUpgrades = 0, -- water + plants levels bought
		regionsCompleted = 0, -- regions with every Normal non-Secret species found
		epicHatches = 0, -- Epic or better caught
		legendaryHatches = 0,
		mythicHatches = 0,
		bestIncome = 0, -- highest coins/s
		trainSeconds = 0,
		playSeconds = 0,
		bestOdds = 0, -- rarest catch ever, its "1 in X" (LUCKIEST ANIMAL board)
		bestOddsSpecies = "",
	},

	lastCollect = 0, -- os.time() income was last accrued
	lastLogout = 0, -- os.time() at last session end, for offline income
	receipts = {}, -- [PurchaseId] = os.time(), for idempotent ProcessReceipt
	lost = {}, -- [uid] = animal of a species the server does not know: parked, never deleted, never sent to the client (Migrations.pruneSpecies puts it back when the species exists again)
}
