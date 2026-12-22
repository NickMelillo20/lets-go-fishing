--!strict
-- Every RemoteEvent name. The server creates them (server/Net.luau); argument
-- validation and rate limits live with each server handler.

return {
	DataSync = "DataSync", -- server -> client: player data snapshot (no receipts, no lost); or { partial = true, coins, reach, stats, playtime, offers }: top-level keys to swap into the last snapshot (1 s ticks)
	Notify = "Notify", -- server -> client: { kind: string, text: string, color: string? }
	FishStart = "FishStart", -- client -> server: () cast from the dock
	FishDive = "FishDive", -- server -> client: { egg, newZone, super } the cast was accepted, fish follow
	FishSwim = "FishSwim", -- server -> client: { id, egg, species, tier, super, k? } one fish swims through the view (k 0..1: already that far across when the view opens)
	FishCast = "FishCast", -- client -> server: (elapsed) seconds on the timing meter when the player stopped it
	FishZone = "FishZone", -- client -> server: (eggId) look at another unlocked region
	FishPick = "FishPick", -- client -> server: (fish id, 0 = stop fishing)
	HatchPrismaticEgg = "HatchPrismaticEgg", -- client -> server: () on the dock, at most one per Economy.prismaticEgg.gap s, spends one data.prismaticEggs -> FishResult { egg, luck, result, prismaticEgg = true, left }, or FishResult { refused = true, reason = "session" | "busy" | "noEggs" | "notOnDock", left } (always answered)
	PrismaticEggs = "PrismaticEggs", -- server -> client: { count } Prismatic Eggs were just bought: go to the dock and hatch them in a row (CastGame)
	HatchChristmasEgg = "HatchChristmasEgg", -- client -> server: () like HatchPrismaticEgg (same rules, gap and refusals), spends one data.christmasEggs -> FishResult { egg, result, christmasEgg = true, left }; refused answers also carry christmasEgg = true
	ChristmasEggs = "ChristmasEggs", -- server -> client: { count } Christmas Eggs were just bought (count = all owned now)
	UseSuperCast = "UseSuperCast", -- client -> server: (on: boolean) arm/disarm a Super Lucky Cast for the next cast
	FishResult = "FishResult", -- server -> client: { egg, luck, tier, result = { uid, animal, oneIn, climb = { number }, luck = { { id, mult } } }? } no result = that fish got away
	PondBoost = "PondBoost", -- server -> client: (window s) a 2x Reach pop-up opened at the pond, 0 = it closed
	ClaimPondBoost = "ClaimPondBoost", -- client -> server: () claim the open pond pop-up
	ClaimPickup = "ClaimPickup", -- client -> server: () take the free item (next to it on the lake floor)
	PickupEgg = "PickupEgg", -- server -> client: { egg, luck, result } the free item was an egg: hatch it
	BuyUpgrade = "BuyUpgrade", -- client -> server: (upgradeId)
	EquipRod = "EquipRod", -- client -> server: (index) hold an owned rod, integer 1..upgrades.rod + 1; sets rodEquipped, DataSync
	PlaceFish = "PlaceFish", -- client -> server: (uid, x, z, replaceUid?) place an animal at a floor spot in your aquarium
	StoreFish = "StoreFish", -- client -> server: (uid) move a placed animal back to the inventory
	PlaceBest = "PlaceBest", -- client -> server: () fill the tank with your best fish
	SellFish = "SellFish", -- client -> server: (uid) sell one bag fish (not in the tank); DataSync + Notify
	SellExcess = "SellExcess", -- client -> server: () sell every Progress.excessUids fish; DataSync + SoldFish (none: Notify)
	SoldFish = "SoldFish", -- server -> client: { count, coins } a sell-all (My Fish or the stand) sold fish
	BuyItem = "BuyItem", -- client -> server: (shopItemId) Studio test grant of an item without a product
	ClaimQuest = "ClaimQuest", -- client -> server: (questId)
	ClaimDaily = "ClaimDaily", -- client -> server: () today's login reward
	ClaimAchievement = "ClaimAchievement", -- client -> server: (achievementId)
	ClaimPlaytime = "ClaimPlaytime", -- client -> server: (index) playtime gift tier (Economy.playtime)
	ClaimMilestone = "ClaimMilestone", -- client -> server: (k) collection milestone k, 0 = all reached
	Equip = "Equip", -- client -> server: ("title" | "hook", id) "" unequips a title
	Announce = "Announce", -- server -> other clients: { userId, name, species, rarity, shine } on an Epic+ catch
	SendFeedback = "SendFeedback", -- client -> server: (text) message for the game's owner; the first one pays a Super Lucky Cast
	FeedbackList = "FeedbackList", -- owner only. client -> server: (page) 0 = the newest week; server -> client: { page, items = { { at, name, text } } }
	Track = "Track", -- client -> server: (kind, name) analytics only: ("panel", ScreenGui name in Funnel.PANELS) opened, ("item", shopItemId) odds opened
	VisitPlot = "VisitPlot", -- client -> server: (userId) teleport to just outside that player's tank entrance
	SetSetting = "SetSetting", -- client -> server: (key, value) music, sfx, reducedMotion, screenShake, skipHatch, region ("" = auto or an unlocked Eggs id)
}
