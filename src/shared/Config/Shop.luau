--!strict
-- Shop items. Boosts are timed multipliers (seconds); buying more of the same boost adds time.
-- Robux items are developer products: set productId after creating each product on the
-- Creator Dashboard. productId = 0 grants for free in Studio only (for testing).
-- Nothing here is sold for coins (user call 2026-12-20).

export type Grant = { luck: number?, coins: number?, superCast: number?, prismaticEggs: number?, christmasEggs: number? } -- boost id -> seconds; superCast / prismaticEggs / christmasEggs -> count
export type Item = {
	id: string,
	name: string,
	icon: string, -- emoji fallback
	image: string?, -- rbxassetid of the item art (assets/robux), shown instead of icon
	color: string,
	grants: Grant,
	robux: number?,
	productId: number?,
	tag: string?, -- ribbon text ("BEST VALUE")
	luckMult: number?, -- game passes: permanent luck multiplier (owning several multiplies)
	gamePassId: number?,
	attribute: string?, -- game passes: player attribute set to true while owned (perk passes)
	desc: string?, -- card text when the item has no luckMult or grants
	limited: boolean?, -- limited-time offer (see Shop.offers): shown only while DataSync offers[id] > 0
	was: number?, -- crossed-out normal price of a discounted limited offer
	featured: boolean?, -- the shop shows it first and larger (the list below is already in display order)
	paidRandom: boolean?, -- a paid random item: offered only where PolicyService allows it (player attribute PaidRandomRestricted == false), with its odds on the card
	reach: { share: number, floor: number }?, -- Reach pack: gives `share` of the current Reach, at least `floor` m (Progress.reachPack; show that number)
	section: string?, -- "christmasEgg": the UI draws these together; sold only during the event (Progress.onSale)
	perk: string?, -- a permanent perk (a limited offer, or a lure of Config/Lures.paid with that id): its receipt sets player attribute <perk> (and data.receipts["perk:<perk>"])
}

local HOUR = 3600

-- Game passes are permanent. gamePassId = 0 until the pass is created; Studio grants it for the session.
local Shop: { robux: { Item }, passes: { Item }, offers: { { itemId: string, windowSeconds: number } } } = {
	-- One-time per account, buyable only in the first hour of play (data.stats.playSeconds).
	offers = {
		{ itemId = "superCast5Sale", windowSeconds = HOUR },
		{ itemId = "fastRevealSale", windowSeconds = HOUR },
		{ itemId = "reach2xSale", windowSeconds = HOUR },
	},
	passes = {
		{
			id = "luckCharm",
			name = "Lucky Charm",
			icon = "🧿",
			image = "rbxassetid://127381013590461",
			color = "#2F9BFF",
			grants = {},
			luckMult = 1.5,
			robux = 199,
			gamePassId = 2132776321,
			tag = "FOREVER",
		},
		{
			id = "goldenCharm",
			name = "Golden Charm",
			icon = "👑",
			image = "rbxassetid://74867972130707",
			color = "#FFB020",
			grants = {},
			luckMult = 2,
			robux = 449,
			gamePassId = 2130748617,
			tag = "BEST LUCK",
		},
		{
			id = "fastReveal",
			name = "Fast Reveal",
			icon = "⏩",
			image = "rbxassetid://110654166559112",
			color = "#B36BFF",
			grants = {},
			attribute = "FastReveal",
			desc = "Skip the catch reveal",
			robux = 149, -- the real price is set on the Creator Hub
			gamePassId = 2130436488,
			tag = "FOREVER",
		},
		{
			id = "reach2x",
			image = "rbxassetid://133547426914565",
			name = "2x Reach",
			icon = "🚀",
			color = "#FF6B3D",
			grants = {},
			attribute = "Reach2x",
			desc = "Double your Reach per second at the pond, forever",
			robux = 99, -- user call 2026-12-21 (was 199)
			gamePassId = 2130599699,
			tag = "FOREVER",
		},
	},
	robux = {
		{
			-- limited 10 Robux developer product: the HUD's top-right card (was luckPack5 "5 Lucky Boosts" until
			-- 2026-12-21, same product id; Migrations 7 -> 8 moves its one-time flag)
			id = "superCast5Sale",
			image = "rbxassetid://75154669493605",
			name = "5 Super Lucky Casts",
			icon = "🌟",
			color = "#FFA51F",
			grants = { superCast = 5 },
			desc = "Your next 5 casts: every fish gets x5 luck, x3 Shiny/Prismatic chance. First hour only!",
			robux = 10,
			was = 99, -- superCast5
			productId = 3749200396,
			limited = true,
			tag = "FIRST HOUR",
		},
		{
			-- limited discount of the Fast Reveal pass (a pass cannot be discounted): the receipt grants the same perk
			id = "fastRevealSale",
			name = "Fast Reveal",
			icon = "⏩",
			image = "rbxassetid://110654166559112",
			color = "#B36BFF",
			grants = {},
			desc = "Skip the catch reveal, forever. First hour only!",
			robux = 100,
			was = 149,
			productId = 3749200626,
			limited = true,
			perk = "FastReveal",
			tag = "FIRST HOUR",
		},
		{
			id = "reach2xSale",
			image = "rbxassetid://133547426914565",
			name = "2x Reach",
			icon = "🚀",
			color = "#FF6B3D",
			grants = {},
			desc = "Double your Reach per second at the pond, forever. First hour only!",
			robux = 49, -- first-hour price, struck-through 99 beside it (user call 2026-12-21)
			was = 99,
			productId = 3749200768,
			limited = true,
			perk = "Reach2x",
			tag = "FIRST HOUR",
		},
		-- bundles first: the shop lists items in this order (user call 2026-12-21)
		{
			id = "bundle1",
			name = "Starter Bundle",
			icon = "🎁",
			image = "rbxassetid://80945085926497",
			color = "#2F9BFF",
			grants = { luck = HOUR, coins = HOUR },
			robux = 79,
			productId = 3748569264,
			tag = "BUNDLE",
			featured = true,
		},
		{
			id = "bundle3",
			name = "Big Bundle",
			icon = "🎁",
			image = "rbxassetid://71876259011866",
			color = "#19B8A6",
			grants = { luck = 3 * HOUR, coins = 3 * HOUR },
			robux = 149, -- user call 2026-12-21: 99 + 99 apart
			productId = 3749770891, -- created 2026-12-21, 149 Robux
			tag = "BUNDLE",
		},
		{
			id = "bundle6",
			name = "Mega Bundle",
			icon = "💎",
			image = "rbxassetid://86761256370658",
			color = "#A35CFF",
			grants = { luck = 6 * HOUR, coins = 6 * HOUR },
			robux = 249, -- user call 2026-12-21 (was 349)
			productId = 3748569273,
			tag = "BEST VALUE",
		},
		{
			-- its own egg, hatched on demand (remote HatchPrismaticEgg): a Prismatic animal of your deepest region.
			-- The species is a boosted luck roll in that region (Economy.prismaticEgg): a paid random item, the user's
			-- explicit call 2026-12-21. Bought = you go to the dock and hatch them one by one (server PrismaticEggs).
			-- Its shop tile has a SEE THE ODDS button in place of desc (ShopPanel oddsPopup: every tier, size, tag
			-- and mutation chance, readable on a phone), so desc shows only if it is ever a hero or offer tile.
			id = "prismaticEggs10",
			paidRandom = true,
			image = "rbxassetid://133996764365853", -- galaxy egg (assets/robux/prismaticEgg.png)
			name = "10 Prismatic Eggs",
			icon = "🥚",
			color = "#FF5CF0",
			grants = { prismaticEggs = 10 },
			desc = "Each hatches a Prismatic animal from your best zone: x5 income, x10 luck, only its rarest tiers",
			robux = 999,
			productId = 3749200926,
			tag = "BEST DEAL",
		},
		{
			-- 5-Robux developer product (created 2026-12-21); the HUD's top-right card is superCast5Sale now
			id = "luckyBoost",
			name = "Lucky Boost",
			icon = "🍀",
			image = "rbxassetid://128426668433355",
			color = "#3ED34A",
			grants = { luck = 300 },
			desc = "x2 luck for 5 minutes",
			robux = 5,
			productId = 3749710824,
		},
		{
			id = "luckPotion",
			name = "Luck Potion",
			icon = "🧪",
			image = "rbxassetid://132928161952814",
			color = "#3ED34A",
			grants = { luck = 600 },
			robux = 15,
			productId = 3748904146,
		},
		{
			id = "coinPotion",
			name = "Coin Potion",
			icon = "🧪",
			image = "rbxassetid://73123657541393",
			color = "#FFD23F",
			grants = { coins = 600 },
			robux = 15,
			productId = 3748904155,
		},
		{
			id = "superCast1",
			name = "Super Lucky Cast",
			icon = "🌟",
			image = "rbxassetid://80665565924562",
			color = "#FFC233",
			grants = { superCast = 1 },
			desc = "Your next cast: every fish gets x5 luck, x3 Shiny/Prismatic chance",
			robux = 25,
			productId = 3748569162,
		},
		{
			id = "superCast5",
			name = "5 Super Lucky Casts",
			icon = "🌟",
			image = "rbxassetid://75154669493605",
			color = "#FFA51F",
			grants = { superCast = 5 },
			desc = "Your next 5 casts: every fish gets x5 luck, x3 Shiny/Prismatic chance",
			robux = 99,
			productId = 3748569244,
		},
		{
			id = "luck1",
			name = "Lucky Clover",
			icon = "🍀",
			image = "rbxassetid://100078692781000",
			color = "#3ED34A",
			grants = { luck = HOUR },
			robux = 49,
			productId = 3748569247,
		},
		{
			id = "luck3",
			name = "Clover Pile",
			icon = "🍀",
			image = "rbxassetid://110418645012689",
			color = "#2BB33A",
			grants = { luck = 3 * HOUR },
			robux = 99, -- user call 2026-12-21 (was 129)
			productId = 3748569251,
		},
		{
			id = "coins1",
			name = "Coin Bag",
			icon = "💰",
			image = "rbxassetid://120433752101934",
			color = "#FFB020",
			grants = { coins = HOUR },
			robux = 49,
			productId = 3748569255,
		},
		{
			id = "coins3",
			name = "Coin Chest",
			icon = "💰",
			image = "rbxassetid://76159947678336",
			color = "#FF9F1C",
			grants = { coins = 3 * HOUR },
			robux = 99, -- user call 2026-12-21 (was 129)
			productId = 3748569260,
		},
		-- Reach packs. productId 0 until the product exists: hidden on a live server
		{
			id = "reachPack1",
			name = "Reach Pack",
			icon = "🎯",
			color = "#FF5A4D",
			grants = {},
			reach = { share = 0.12, floor = 100 },
			desc = "Reach right away",
			robux = 39,
			productId = 3750107571,
		},
		{
			id = "reachPack2",
			name = "Reach Bag",
			icon = "🎯",
			color = "#FF5A4D",
			grants = {},
			reach = { share = 0.4, floor = 300 },
			desc = "Reach right away",
			robux = 99,
			productId = 3750108224,
			tag = "GOOD VALUE",
		},
		{
			id = "reachPack3",
			name = "Reach Chest",
			icon = "🎯",
			color = "#FF5A4D",
			grants = {},
			reach = { share = 0.9, floor = 750 },
			desc = "Reach right away",
			robux = 179,
			productId = 3750108226,
			tag = "MOST VALUE",
		},
		-- Christmas Egg (Config/Christmas.egg): a paid random item, its odds are shown before buying. Hidden after the event
		{
			id = "christmasEggs1",
			section = "christmasEgg",
			paidRandom = true,
			name = "Christmas Egg",
			icon = "🎄",
			color = "#E8313A",
			grants = { christmasEggs = 1 },
			desc = "Hatches one of 6 exclusive Christmas animals",
			robux = 99,
			productId = 3750109370,
		},
		{
			id = "christmasEggs3",
			section = "christmasEgg",
			paidRandom = true,
			name = "3 Christmas Eggs",
			icon = "🎄",
			color = "#E8313A",
			grants = { christmasEggs = 3 },
			desc = "Hatches one of 6 exclusive Christmas animals",
			robux = 249,
			productId = 3750109371,
		},
		{
			id = "christmasEggs10",
			section = "christmasEgg",
			paidRandom = true,
			name = "10 Christmas Eggs",
			icon = "🎄",
			color = "#E8313A",
			grants = { christmasEggs = 10 },
			desc = "Hatches one of 6 exclusive Christmas animals",
			robux = 799,
			productId = 3750109372,
		},
		{
			id = "christmasEggs50",
			section = "christmasEgg",
			paidRandom = true,
			name = "50 Christmas Eggs",
			icon = "🎄",
			color = "#E8313A",
			grants = { christmasEggs = 50 },
			desc = "Hatches one of 6 exclusive Christmas animals",
			robux = 3499,
			productId = 3750109388,
			tag = "BEST VALUE",
		},
		-- lure upgrades: permanent, one extra lure on every rod (Config/Lures.paid). Rolled on each catch, so they are paid
		-- random items: hidden where restricted, and the card needs an ODDS button (Lures.chances of the perk id)
		{
			id = "rainbowLure",
			paidRandom = true,
			perk = "RainbowLure",
			name = "Rainbow Lure",
			icon = "🌈",
			color = "#FF5CF0",
			grants = {},
			desc = "One more lure on every catch, on every rod, forever",
			robux = 69,
			productId = 3750107146,
			tag = "FOREVER",
		},
		{
			id = "voidLure",
			paidRandom = true,
			perk = "VoidLure",
			name = "Void Lure",
			icon = "🌌",
			color = "#7B2FFF",
			grants = {},
			desc = "One more lure on every catch, on every rod, forever",
			robux = 299,
			productId = 3750107566,
			tag = "FOREVER",
		},
		{
			id = "glitchLure",
			paidRandom = true,
			perk = "GlitchLure",
			name = "Glitch Lure",
			icon = "👾",
			color = "#00FFEE",
			grants = {},
			desc = "One more lure on every catch, on every rod, forever",
			robux = 499,
			productId = 3750107570,
			tag = "FOREVER",
		},
	},
}

return Shop
