--!strict
-- Default player save. ProfileStore:Reconcile() fills keys missing from old saves.
-- Changing the shape of existing keys needs a migration in Migrations.luau, not an edit here alone.

return {
	schemaVersion = 5,

	coins = 0,
	level = 1,
	xp = 0,

	-- Fished, unhatched eggs. [uid] = { egg, luck, depth, at }
	eggs = {},
	-- Hatched animals. [uid] = { species, rarity, mutation, size, shine, at, locked, favorite }
	animals = {},
	-- Animal uids placed in pens, in slot order
	pens = {},

	reach = 20, -- max cast depth (m), raised at training posts; = Economy.training.startReach
	upgrades = { rod = 0, reel = 0, pens = 0, income = 0 }, -- rod = index into Economy.rods - 1
	index = {}, -- [speciesId] = true
	shinyIndex = {}, -- [speciesId] = best shine hatched ("Shiny" | "Prismatic"); each adds permanent luck
	milestones = 0, -- fish milestones claimed (AnimalStats.milestoneAt)
	pity = {}, -- [pityRuleId] = hatches since last hit

	boosts = { luck = 0, coins = 0 }, -- os.time() each boost runs until
	quests = { day = 0, base = {}, claimed = {} }, -- day = UTC day number; base = stats at day start
	daily = { day = 0, streak = 0 }, -- last claimed login-reward day and streak length
	ftue = { step = 0 },
	settings = { music = 0.5, sfx = 0.8, reducedMotion = false, skipHatch = false },
	stats = {
		casts = 0,
		hatches = 0,
		coinsEarned = 0,
		bestDepth = 0,
		rareHatches = 0,
		trainSeconds = 0,
		playSeconds = 0,
	},

	lastCollect = 0, -- os.time() income was last accrued
	lastLogout = 0, -- os.time() at last session end, for offline income
	receipts = {}, -- [PurchaseId] = os.time(), for idempotent ProcessReceipt
}
