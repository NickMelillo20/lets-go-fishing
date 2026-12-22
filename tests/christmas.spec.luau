local Christmas = require("../src/shared/Config/Christmas")
local Rules = require("../src/shared/Util/Christmas")
local Eggs = require("../src/shared/Config/Eggs")
local Species = require("../src/shared/Config/Species")
local Shines = require("../src/shared/Config/Shines")
local Mutations = require("../src/shared/Config/Mutations")
local Sizes = require("../src/shared/Config/Sizes")
local Grades = require("../src/shared/Config/Grades")
local Genetics = require("../src/shared/Util/Genetics")
local Economy = require("../src/shared/Config/Economy")
local Kit = require("../src/shared/Visual/Blocks/Kit")

local groups = {}
for _, group in
	{
		require("../src/shared/Visual/Blocks/Regions01to04"),
		require("../src/shared/Visual/Blocks/Regions05to08"),
		require("../src/shared/Visual/Blocks/Regions09to12"),
		require("../src/shared/Visual/Blocks/Regions13to16"),
		require("../src/shared/Visual/Blocks/Regions17to20"),
		require("../src/shared/Visual/Blocks/Christmas"),
	}
do
	table.insert(groups, group(Kit))
end

local function sequence(values: { number }): () -> number
	local i = 0
	return function()
		i += 1
		return values[math.min(i, #values)]
	end
end

return function(test)
	test("blocks: every rod has its own hook, on the line and inside the frame", function()
		local hooks = require("../src/shared/Visual/Blocks/Hooks")(Kit)
		local n = 0
		for _ in hooks do
			n += 1
		end
		assert(n == #Economy.rods, "one hook per rod")
		for _, rod in Economy.rods do
			assert(hooks[rod.id], rod.id)
			local boxes, rings = Kit.build(hooks[rod.id]), 0
			for _, b in boxes do
				rings += if b.name == "Ring" then 1 else 0
				local r = math.max(b.w, b.h) / 2 -- HookModel shows y -1.5..2.1 and x -1.8..1.8
				assert(b.x - r > -1.8 and b.x + r < 1.9 and b.y - r > -1.75 and b.y + r < 2.1, `{rod.id}: out of view`)
				assert(string.match(b.color, "^#%x%x%x%x%x%x$"), `{rod.id}: {b.color}`)
			end
			assert(rings == 4 and #boxes <= 60, `{rod.id}: {#boxes} boxes`)
		end
	end)

	test("blocks: every species has exactly one model, on the ground, for phones", function()
		local ids = {}
		for _, list in { Species :: any, Christmas.species } do
			for _, s in list do
				ids[s.id] = 0
			end
		end
		for _, group in groups do
			for id, model in group do
				assert(ids[id], `{id}: no such species`)
				ids[id] += 1
				local boxes = Kit.build(model)
				assert(#boxes >= 10 and #boxes <= 70, `{id}: {#boxes} boxes`)
				local low = math.huge
				for _, b in boxes do
					assert(b.w > 0 and b.h > 0 and b.l > 0, `{id}: empty box`)
					assert(string.match(b.color, "^#%x%x%x%x%x%x$"), `{id}: color {b.color}`)
					low = math.min(low, b.y - b.h / 2)
				end
				assert(math.abs(low) < 1.3, `{id}: lowest box at {low}`)
			end
		end
		for id, n in ids do
			assert(n == 1, `{id}: {n} models`)
		end
	end)

	test("christmas: two fish per region, stronger as the user asked", function()
		local info = {}
		for _, s in Species do
			info[s.id] = s
		end
		for i, egg in Eggs do
			if i > 16 then
				break -- balance test: no event fish in regions 17-20
			end
			local best = {}
			for id in egg.species do
				local s = info[id]
				best[s.rarity] = math.max(best[s.rarity] or 0, s.baseIncome)
			end
			local n = 0
			for _, s in Christmas.species do
				if s.egg == egg.id then
					n += 1
					assert(s.rarity == "Christmas" and info[s.id] == nil)
					assert(s.baseIncome > (best.Legendary or 0), `{s.id}: not above Legendary`)
					if best.Secret then
						assert(s.baseIncome > best.Secret, `{s.id}: not above Secret`)
					elseif best.Mythic then
						assert(s.baseIncome <= best.Mythic, `{s.id}: above Mythic`)
					end
				end
			end
			assert(n == 2, `{egg.id}: {n} event fish`)
		end
	end)

	test("christmas: rolls only inside the window, missing fish first", function()
		local now = Christmas.startsAt + 5
		local fishRoll = Christmas.treeChance + 0.001
		assert(Rules.roll(Christmas, "CoralCove", {}, Christmas.startsAt - 1, sequence({ 0 })) == nil)
		assert(Rules.roll(Christmas, "CoralCove", {}, Christmas.endsAt, sequence({ 0 })) == nil)
		assert(Rules.roll(Christmas, "CoralCove", {}, now, sequence({ 0 })) == Christmas.tree)
		assert(Rules.roll(Christmas, "CoralCove", {}, now, sequence({ 0.5 })) == nil)
		local id, chance = Rules.roll(Christmas, "CoralCove", {}, now, sequence({ fishRoll, 0 }))
		assert(id == "SantaClownfish" and chance == Christmas.fishChance)
		-- Santa found: weights 1 and 4, so a roll of 0.21 already gives the other one
		id = Rules.roll(Christmas, "CoralCove", { SantaClownfish = true }, now, sequence({ fishRoll, 0.21 }))
		assert(id == "GingerbreadCrab")
	end)

	test("christmas: all 32 fish finish the set, the tree does not count", function()
		local found: { [string]: boolean } = { [Christmas.tree] = true }
		local have, total = Rules.progress(Christmas, found)
		assert(have == 0 and total == 32)
		for _, s in Christmas.species do
			found[s.id] = true
		end
		have, total = Rules.progress(Christmas, found)
		assert(have == total)
	end)

	test("christmas: the tree doubles Prismatic kinds only", function()
		local seed = 7
		local function rng(): number
			seed = (seed * 16807) % 2147483647
			return seed / 2147483647
		end
		local function count(mult: number): (number, number)
			local prismatic, other = 0, 0
			for _ = 1, 60000 do
				local q = Genetics.rollQuality(Shines, Mutations, Sizes, Grades, 1, rng, nil, mult)
				for _, s in Shines do
					if s.id == q.shine then
						if s.indexAs == "Prismatic" then
							prismatic += 1
						elseif s.id ~= "None" then
							other += 1
						end
					end
				end
			end
			return prismatic, other
		end
		local p1, o1 = count(1)
		local p2, o2 = count(2)
		assert(p2 > p1 * 1.7 and p2 < p1 * 2.3, `prismatic {p1} -> {p2}`)
		assert(o2 > o1 * 0.9 and o2 < o1 * 1.1, `other {o1} -> {o2}`)
	end)
end
