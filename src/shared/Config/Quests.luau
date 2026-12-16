--!strict
-- Daily quests: progress = a stat's growth since the day started (UTC days). Rewards: coins as
-- seconds of current income (at least minCoins) and/or boost seconds.
-- Login streak: day n of the streak gets streak[min(n, #streak)]; missing a day resets to day 1.

return {
	daily = {
		{ id = "cast", text = "Cast 25 times", stat = "casts", goal = 25, coinSeconds = 300, minCoins = 300 },
		{
			id = "rare",
			text = "Hatch 3 Rare+ animals",
			stat = "rareHatches",
			goal = 3,
			coinSeconds = 600,
			minCoins = 500,
		},
		{ id = "train", text = "Train for 3 minutes", stat = "trainSeconds", goal = 180, boost = { luck = 900 } },
	},
	streak = {
		{ coinSeconds = 120, minCoins = 150 },
		{ coinSeconds = 240, minCoins = 300 },
		{ boost = { luck = 900 } },
		{ coinSeconds = 480, minCoins = 600 },
		{ boost = { coins = 900 } },
		{ coinSeconds = 900, minCoins = 1000 },
		{ boost = { luck = 1800, coins = 1800 } },
	},
}
