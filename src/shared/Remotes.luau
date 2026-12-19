--!strict
-- Every RemoteEvent name. The server creates them (server/Net.luau); argument
-- validation and rate limits live with each server handler.

return {
	DataSync = "DataSync", -- server -> client: player data snapshot (no receipts)
	Notify = "Notify", -- server -> client: { kind: string, text: string, color: string? }
	FishStart = "FishStart", -- client -> server: () timing meter started (on the dock)
	FishCast = "FishCast", -- client -> server: (elapsed s since FishStart) meter stopped
	FishDive = "FishDive", -- server -> client: { egg, depth, luck, diveSeconds, grade, targets = { { tier, species } } }
	FishPick = "FishPick", -- client -> server: (target index, 0 = none caught) during the dive
	UseSuperCast = "UseSuperCast", -- client -> server: (on: boolean) arm/disarm a Super Lucky Cast for the next cast
	FishResult = "FishResult", -- server -> client: { egg, luck, tier, result = { uid, animal, oneIn } }
	PondBoost = "PondBoost", -- server -> client: (window s) a 2x Reach pop-up opened at the pond, 0 = it closed
	ClaimPondBoost = "ClaimPondBoost", -- client -> server: () claim the open pond pop-up
	HatchRequest = "HatchRequest", -- client -> server: (eggId, count)
	HatchResult = "HatchResult", -- server -> client: ({ { uid, animal, oneIn } }, hatchSeconds, eggId)
	BuyUpgrade = "BuyUpgrade", -- client -> server: (upgradeId)
	PlaceFish = "PlaceFish", -- client -> server: (uid, x, z, replaceUid?) place an animal at a floor spot in your aquarium
	StoreFish = "StoreFish", -- client -> server: (uid) move a placed animal back to the inventory
	PlaceBest = "PlaceBest", -- client -> server: () fill the tank with your best fish
	SellExtras = "SellExtras", -- client -> server: () sell every animal not in a pen and not locked
	BuyItem = "BuyItem", -- client -> server: (shopItemId) coin items; Robux items only in Studio test mode
	ClaimQuest = "ClaimQuest", -- client -> server: (questId)
	ClaimDaily = "ClaimDaily", -- client -> server: () today's login reward
	ClaimAchievement = "ClaimAchievement", -- client -> server: (achievementId)
	ClaimPlaytime = "ClaimPlaytime", -- client -> server: (index) playtime gift tier (Economy.playtime)
	ClaimMilestone = "ClaimMilestone", -- client -> server: (k) collection milestone k, 0 = all reached
	Equip = "Equip", -- client -> server: ("title" | "hook", id) "" unequips a title
	Announce = "Announce", -- server -> other clients: { userId, name, species, rarity, shine } on an Epic+ catch
	VisitPlot = "VisitPlot", -- client -> server: (userId) teleport to just outside that player's tank entrance
	SetSetting = "SetSetting", -- client -> server: (key, value) music, sfx, reducedMotion, screenShake, skipHatch, region ("" = auto or an unlocked Eggs id)
}
