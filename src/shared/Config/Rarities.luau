--!strict
-- Presentation + income per rarity. Drop weights live per egg in Eggs.luau.
-- Ordered low -> high; `order` is used by pity rules and sorting.
-- Colors are hex strings so this module stays pure (client: Color3.fromHex).

export type Rarity = {
	id: string,
	order: number,
	incomeMult: number,
	color: string,
	luckAffected: boolean, -- luck multiplies this tier's weight
	announce: "none" | "server" | "global",
}

local Rarities: { Rarity } = {
	{ id = "Common", order = 1, incomeMult = 1, color = "#B8C0C8", luckAffected = false, announce = "none" },
	{ id = "Uncommon", order = 2, incomeMult = 2, color = "#5BD15B", luckAffected = false, announce = "none" },
	{ id = "Rare", order = 3, incomeMult = 5, color = "#3D9BFF", luckAffected = true, announce = "none" },
	{ id = "Epic", order = 4, incomeMult = 12, color = "#B05CFF", luckAffected = true, announce = "server" },
	{ id = "Legendary", order = 5, incomeMult = 30, color = "#FFB020", luckAffected = true, announce = "server" },
	{ id = "Mythic", order = 6, incomeMult = 80, color = "#FF3D6E", luckAffected = true, announce = "global" },
	{ id = "Secret", order = 7, incomeMult = 500, color = "#E6E6FA", luckAffected = true, announce = "global" },
}

return Rarities
