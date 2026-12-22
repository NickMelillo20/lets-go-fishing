--!strict
-- Pure leaderboard logic: best first, ties by userId, at most n rows, rank filled in.

export type Row = {
	userId: number,
	name: string,
	gold: number, -- lifetime coins earned (TOP MONEY)
	caught: number?, -- animals caught, stats.hatches (MOST ANIMALS)
	odds: number?, -- best "1 in X" ever caught, stats.bestOdds (LUCKIEST ANIMAL)
	oddsSpecies: string?, -- species id of that catch
}

local Board = {}

-- `key` = the Row field to sort by (default "gold").
function Board.top(rows: { Row }, n: number, key: string?): { any }
	local k = key or "gold"
	local sorted = table.clone(rows)
	table.sort(sorted, function(a: any, b: any)
		local av, bv = a[k] or 0, b[k] or 0
		if av ~= bv then
			return av > bv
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
