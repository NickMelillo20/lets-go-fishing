local Board = require("../src/shared/Util/Board")

return function(test)
	test("board: sorted by gold, ties by userId, capped, ranked", function()
		local rows = {}
		for i = 1, 12 do
			table.insert(rows, { userId = i, name = `p{i}`, gold = i % 3 * 100 })
		end
		local top = Board.top(rows, 10)
		assert(#top == 10)
		assert(top[1].gold == 200 and top[1].userId == 2 and top[1].rank == 1)
		assert(top[2].userId == 5 and top[10].rank == 10)
		for i = 2, #top do
			assert(top[i - 1].gold >= top[i].gold)
		end
		assert(rows[1].rank == nil) -- input untouched
		assert(#Board.top({}, 10) == 0)
	end)
end
