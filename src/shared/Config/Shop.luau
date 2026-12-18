--!strict
-- Shop items. Boosts are timed multipliers (seconds); buying more of the same boost adds time.
-- Robux items are developer products: set productId after creating each product on the
-- Creator Dashboard. productId = 0 grants for free in Studio only (for testing).
-- Coin items cost `incomeSeconds` of the buyer's current income, but never less than `minCoins`.

export type Grant = { luck: number?, coins: number? } -- boost id -> seconds
export type Item = {
	id: string,
	name: string,
	icon: string,
	color: string,
	grants: Grant,
	robux: number?,
	productId: number?,
	incomeSeconds: number?,
	minCoins: number?,
	tag: string?, -- ribbon text ("BEST VALUE")
	luckMult: number?, -- game passes: permanent luck multiplier (owning several multiplies)
	gamePassId: number?,
	attribute: string?, -- game passes: player attribute set to true while owned (perk passes)
	desc: string?, -- card text when the item has no luckMult or grants
}

local HOUR = 3600

-- Game passes are permanent. gamePassId = 0 until the pass is created; Studio grants it for the session.
local Shop: { coin: { Item }, robux: { Item }, passes: { Item } } = {
	passes = {
		{
			id = "luckCharm",
			name = "Lucky Charm",
			icon = "🧿",
			color = "#2F9BFF",
			grants = {},
			luckMult = 1.5,
			robux = 199,
			gamePassId = 0,
			tag = "FOREVER",
		},
		{
			id = "goldenCharm",
			name = "Golden Charm",
			icon = "👑",
			color = "#FFB020",
			grants = {},
			luckMult = 2,
			robux = 449,
			gamePassId = 0,
			tag = "BEST LUCK",
		},
		{
			id = "fastReveal",
			name = "Fast Reveal",
			icon = "⏩",
			color = "#B36BFF",
			grants = {},
			attribute = "FastReveal",
			desc = "Skip the catch reveal",
			robux = 99,
			gamePassId = 0,
			tag = "FOREVER",
		},
	},
	coin = {
		{
			id = "luckPotion",
			name = "Luck Potion",
			icon = "🍀",
			color = "#3ED34A",
			grants = { luck = 600 },
			incomeSeconds = 600,
			minCoins = 400,
		},
		{
			id = "coinPotion",
			name = "Coin Potion",
			icon = "💰",
			color = "#FFD23F",
			grants = { coins = 600 },
			incomeSeconds = 300,
			minCoins = 400,
		},
	},
	robux = {
		{
			id = "superCast1",
			name = "Super Lucky Cast",
			icon = "🌟",
			color = "#FFC233",
			grants = { superCast = 1 },
			desc = "Next cast: x5 luck, x3 Shiny/Prismatic chance",
			robux = 25,
			productId = 0,
		},
		{
			id = "superCast5",
			name = "5 Super Lucky Casts",
			icon = "🌟",
			color = "#FFA51F",
			grants = { superCast = 5 },
			desc = "Five casts at x5 luck, x3 Shiny/Prismatic chance",
			robux = 99,
			productId = 0,
		},
		{
			id = "luck1",
			name = "Lucky Clover",
			icon = "🍀",
			color = "#3ED34A",
			grants = { luck = HOUR },
			robux = 49,
			productId = 0,
		},
		{
			id = "luck3",
			name = "Clover Pile",
			icon = "🍀",
			color = "#2BB33A",
			grants = { luck = 3 * HOUR },
			robux = 129,
			productId = 0,
		},
		{
			id = "coins1",
			name = "Coin Bag",
			icon = "💰",
			color = "#FFB020",
			grants = { coins = HOUR },
			robux = 49,
			productId = 0,
		},
		{
			id = "coins3",
			name = "Coin Chest",
			icon = "💰",
			color = "#FF9F1C",
			grants = { coins = 3 * HOUR },
			robux = 129,
			productId = 0,
		},
		{
			id = "bundle1",
			name = "Starter Bundle",
			icon = "🎁",
			color = "#2F9BFF",
			grants = { luck = HOUR, coins = HOUR },
			robux = 79,
			productId = 0,
			tag = "BUNDLE",
		},
		{
			id = "bundle6",
			name = "Mega Bundle",
			icon = "💎",
			color = "#A35CFF",
			grants = { luck = 6 * HOUR, coins = 6 * HOUR },
			robux = 349,
			productId = 0,
			tag = "BEST VALUE",
		},
	},
}

return Shop
