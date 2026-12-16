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
	FishResult = "FishResult", -- server -> client: { egg, luck, tier, result = { uid, animal, oneIn } }
	HatchRequest = "HatchRequest", -- client -> server: (eggId, count)
	HatchResult = "HatchResult", -- server -> client: ({ { uid, animal, oneIn } }, hatchSeconds, eggId)
	BuyUpgrade = "BuyUpgrade", -- client -> server: (upgradeId)
	PlaceFish = "PlaceFish", -- client -> server: (animal uid) drop a fish into your tank while standing in it
	PlaceBest = "PlaceBest", -- client -> server: () fill the tank with your best fish
	SellExtras = "SellExtras", -- client -> server: () sell every animal not in a pen and not locked
	BuyItem = "BuyItem", -- client -> server: (shopItemId) coin items; Robux items only in Studio test mode
	ClaimQuest = "ClaimQuest", -- client -> server: (questId)
	ClaimDaily = "ClaimDaily", -- client -> server: () today's login reward
}
