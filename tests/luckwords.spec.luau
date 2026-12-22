local LuckWords = require("../src/shared/Config/LuckWords")
local Grades = require("../src/shared/Config/Grades")

return function(test)
	test("luck words: thresholds go up, no duplicate colors or words", function()
		local colors, texts = {}, {}
		local last = 0
		for _, w in LuckWords.list do
			assert(w.from > last, `{w.text} threshold does not go up`)
			last = w.from
			assert(not colors[w.color], `color twice: {w.color}`)
			assert(not texts[w.text], `word twice: {w.text}`)
			colors[w.color], texts[w.text] = true, true
		end
		for _, g in Grades do
			assert(not colors[g.color], `color shared with grade {g.id}`)
			assert(not texts[g.id:upper() .. "!"], `word clashes with grade {g.id}`)
		end
	end)

	test("luck words: pick", function()
		assert(LuckWords.pick(14) == nil, "no word below 1 in 15")
		assert(LuckWords.pick(15).text == "NICE!")
		assert(LuckWords.pick(2499).text == "WOW!")
		assert(LuckWords.pick(1e9).text == LuckWords.list[#LuckWords.list].text)
	end)
end
