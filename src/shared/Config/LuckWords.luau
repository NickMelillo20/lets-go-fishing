--!strict
-- The hype word slammed after the odds finish counting, sized to how rare that fish is (its "1 in N", odds at x1 luck).
-- It speaks of luck, never rarity, and its words and colors are separate from the grade tags in Config/Grades.
-- Lowest first: the last entry whose `from` the odds reach wins. Below the first `from`, no word. A new word is one line.

export type LuckWord = { from: number, text: string, color: string }

local list: { LuckWord } = {
	{ from = 15, text = "NICE!", color = "#C9D6E8" },
	{ from = 120, text = "LUCKY!", color = "#FF9F43" },
	{ from = 700, text = "WOW!", color = "#C6F135" },
	{ from = 2500, text = "JACKPOT!", color = "#00D1FF" },
	{ from = 30000, text = "MYTHICAL LUCK!", color = "#D9A5FF" },
	{ from = 350000, text = "MIRACLE!", color = "#FF5A1F" },
	{ from = 3500000, text = "ONCE IN A LIFETIME!", color = "#FFFFFF" },
}

-- the word for these real odds, or nil when the roll was not lucky enough
local function pick(oneIn: number): LuckWord?
	local found: LuckWord? = nil
	for _, w in list do
		if oneIn >= w.from then
			found = w
		end
	end
	return found
end

return { list = list, pick = pick }
