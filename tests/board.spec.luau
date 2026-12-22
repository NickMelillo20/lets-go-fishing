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

	test("board: coins past 2^63 keep their order and come back right", function()
		local last = -1
		for _, v in { 0, 1, 12345, 8.9e18, 9e18, 9.1e18, 1e19, 1e21, 1.0001e21, 3e24, 1e40 } do
			local e = Board.encode(v)
			assert(e > last and e < 2 ^ 63 and e % 1 == 0, `{v} -> {e}`)
			assert(math.abs(Board.decode(e) - v) <= v * 1e-9, `{v} came back as {Board.decode(e)}`)
			last = e
		end
		assert(Board.encode(0 / 0) == 0 and Board.encode(nil) == 0 and Board.encode(math.huge) < 2 ^ 63)
	end)

	test("board: sorts by another field; missing counts as 0", function()
		local rows = {
			{ userId = 1, name = "a", gold = 900, odds = 50 },
			{ userId = 2, name = "b", gold = 1, odds = 2.5e6 },
			{ userId = 3, name = "c", gold = 5 },
		}
		local top = Board.top(rows :: any, 10, "odds")
		assert(top[1].userId == 2 and top[2].userId == 1 and top[3].userId == 3 and top[3].rank == 3)
	end)
end
