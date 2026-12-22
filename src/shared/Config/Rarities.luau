--!strict
-- Presentation per rarity. Drop weights live per region in Eggs.luau. Income comes from each species'
-- baseIncome (species are tied to one rarity), so incomeMult is 1 everywhere; kept as a tuning hook.
-- Ordered low -> high; `order` is used by pity rules and sorting. Luck moves a region's odds
-- from rarityWeights towards luckyWeights (Genetics.rarityEntries), with no cap on luck.
-- Colors are hex strings so this module stays pure (client: Color3.fromHex).

export type Rarity = {
	id: string,
	order: number,
	incomeMult: number,
	color: string,
	announce: "none" | "server" | "global",
}

local Rarities: { Rarity } = {
	{ id = "Common", order = 1, incomeMult = 1, color = "#B8C0C8", announce = "none" },
	{ id = "Uncommon", order = 2, incomeMult = 1, color = "#5BD15B", announce = "none" },
	{ id = "Rare", order = 3, incomeMult = 1, color = "#3D9BFF", announce = "none" },
	{ id = "Epic", order = 4, incomeMult = 1, color = "#B05CFF", announce = "server" },
	{ id = "Legendary", order = 5, incomeMult = 1, color = "#FFB020", announce = "server" },
	{ id = "Mythic", order = 6, incomeMult = 1, color = "#FF3D6E", announce = "global" },
	{ id = "Secret", order = 7, incomeMult = 1, color = "#E6E6FA", announce = "global" },
	{ id = "Divine", order = 8, incomeMult = 1, color = "#00F5D4", announce = "global" }, -- regions 17-20 only (user 2026-12-22)
}

return Rarities
