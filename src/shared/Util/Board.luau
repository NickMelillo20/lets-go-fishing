--!strict
-- Pure leaderboard logic: best first, ties by userId, at most n rows, rank filled in.

export type Row = { userId: number, name: string, gold: number, species: string?, variant: string?, income: number? }

local Board = {}

function Board.top(rows: { Row }, n: number): { any }
	local sorted = table.clone(rows)
	table.sort(sorted, function(a, b)
		if a.gold ~= b.gold then
			return a.gold > b.gold
		end
		return a.userId < b.userId
	end)
	local out = {}
	for i = 1, math.min(n, #sorted) do
		local r = table.clone(sorted[i]) :: any
		r.rank = i
		out[i] = r
	end
	return out
end

return Board
