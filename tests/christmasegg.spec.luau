-- The paid Christmas Egg on the real AnimalStats, Progress and HatchService, loaded in Lune with their Roblox parts
-- (script paths, services, Net, saves) replaced.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local Template = require("../src/server/Data/Template")

local uids = 0
local random = 0 -- what the server's Random.new() rolls
local services = {
	HttpService = {
		GenerateGUID = function()
			uids += 1
			return `uid{uids}`
		end,
	},
	Players = {},
}

local loaded: { [string]: any } = {}
local function load(path: string): any
	if loaded[path] == nil then
		if path == "src/server/Net" or path == "src/server/Services/DataService" then
			loaded[path] = {}
		else
			local function node(at: string): any
				return setmetatable({ path = at }, {
					__index = function(_, key)
						return node(
							if key == "Parent" then string.match(at, "^(.*)/[^/]+$") :: string else `{at}/{key}`
						)
					end,
				})
			end
			loaded[path] = luau.load(luau.compile(fs.readFile(`{path}.luau`)), {
				debugName = path,
				environment = {
					script = node(path),
					require = function(target: any)
						return load(target.path)
					end,
					game = {
						GetService = function(_, name: string)
							return if name == "ReplicatedStorage"
								then { Shared = node("src/shared") }
								else services[name]
						end,
					},
					Random = {
						new = function()
							return {
								NextNumber = function()
									return random
								end,
							}
						end,
					},
				} :: any,
			})()
		end
	end
	return loaded[path]
end

local function copy(t: any): any
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in t do
		out[k] = copy(v)
	end
	return out
end

return function(test)
	local AnimalStats = load("src/shared/Game/AnimalStats")
	local Progress = load("src/shared/Game/Progress")
	local HatchService = load("src/server/Services/HatchService")
	local Christmas = load("src/shared/Config/Christmas")
	local Rules = load("src/shared/Util/Christmas")
	local Shop = load("src/shared/Config/Shop")
	local animals = Christmas.egg.animals

	local function fish(species: string, bonus: number?): any
		return {
			species = species,
			rarity = AnimalStats.speciesRarity[species],
			mutation = "None",
			size = "Normal",
			shine = "None",
			grade = "Good",
			at = 0,
			bonus = bonus,
		}
	end
	-- hatches the n-th animal of the egg
	local function hatch(data: any, n: number): any
		local below = 0
		for i = 1, n - 1 do
			below += animals[i].chance
		end
		random = below / 100 + 0.001
		local c = HatchService.christmasCandidate(data)
		return HatchService.commit(data, c, c.quality)
	end

	test("christmas egg: six animals, odds add up to 100, rolled at exactly those odds", function()
		local total = 0
		for _, e in animals do
			total += e.chance
			local sp = AnimalStats.species[e.species]
			assert(sp and sp.rarity == "Christmas" and sp.look.plan == "blocks" and sp.egg == nil, e.species)
		end
		assert(#animals == 6 and total == 100)
		local count = {}
		for i = 0, 9999 do
			local e = Rules.rollEgg(animals, function()
				return (i + 0.5) / 10000
			end)
			count[e.species] = (count[e.species] or 0) + 1
		end
		for _, e in animals do
			assert(count[e.species] == e.chance * 100, `{e.species}: {count[e.species]}`)
		end
	end)

	test("luckiest animal: a record on the old scale is set again from the animals owned", function()
		local data = copy(Template)
		AnimalStats.restoreRecord(data)
		assert(data.stats.bestOdds == 0, "no animals, no record")
		data.animals.plain = fish("SantaClownfish")
		data.animals.golden = fish("CandyCaneEel")
		data.animals.golden.mutation = "Golden"
		data.animals.egg = fish("EggHollyDragon", 9)
		data.animals.paid = fish("SantaClownfish", 5)
		data.animals.paid.shine = "Prismatic"
		AnimalStats.restoreRecord(data)
		assert(data.stats.bestOdds == 14 and data.stats.bestOddsSpecies == "CandyCaneEel", data.stats.bestOdds)
		data.stats.bestOdds = 0
		data.animals.rarest = fish("SeaUnicorn")
		AnimalStats.restoreRecord(data)
		assert(data.stats.bestOdds == 40 and data.stats.bestOddsSpecies == "SeaUnicorn", "2.5% of its region")
		data.stats.bestOdds = 500
		AnimalStats.restoreRecord(data)
		assert(data.stats.bestOdds == 500, "a record on the new scale stays")
	end)

	test("christmas egg: an animal keeps its share of your best fish, only ever up", function()
		local data = copy(Template)
		data.animals.best = fish("SantaClownfish") -- 150 coins/s
		local dragon, fox = hatch(data, 6).animal, hatch(data, 1).animal
		data.animals.paid = fish("SantaClownfish", 5) -- a Prismatic Egg animal: not the base, not changed
		data.animals.better = fish("CandyCaneEel") -- 650 coins/s
		AnimalStats.refreshEggs(data)
		assert(AnimalStats.income(dragon) == 6500 and AnimalStats.income(fox) == 650)
		assert(data.animals.paid.bonus == 5 and data.animals.better.bonus == nil)
		data.animals.better = nil
		AnimalStats.refreshEggs(data)
		assert(AnimalStats.income(dragon) == 6500, "selling the best fish takes nothing away")
	end)

	test("christmas egg: income is exactly the percent shown, eggs never compound", function()
		local data = copy(Template)
		data.animals.best = fish("SantaClownfish") -- 150 coins/s
		data.animals.paid = fish("SantaClownfish", 5) -- a Prismatic Egg animal: not the base
		assert(AnimalStats.bestPlainIncome(data) == 150)
		for i, income in { 150, 225, 300, 450, 750, 1500 } do
			local shown = Progress.christmasEggEntries(data)[i]
			local res = hatch(data, i)
			local a = res.animal
			assert(shown.income == income and shown.name == AnimalStats.name(a), shown.species)
			assert(a.species == animals[i].species and AnimalStats.income(a) == income, a.species)
			assert(a.shine == "None" and a.size == "Normal" and a.mutation == "None" and a.grade == "Good")
			assert(data.animals[res.uid] == a and res.lures == nil and res.luck == nil)
			-- the reveal counts to the odds of this animal in the egg, nothing else
			local oneIn = math.floor(100 / animals[i].chance + 0.5)
			assert(res.oneIn == oneIn and res.climb[1] == oneIn and res.climb[#res.climb] == oneIn)
		end
	end)

	test("christmas egg: without fish, or with weak ones, the percent is of the floor", function()
		local data = copy(Template)
		for i, e in animals do
			assert(Progress.christmasEggEntries(data)[i].income == e.percent * Christmas.egg.floor / 100)
		end
		data.animals.weak = fish("Clownfish")
		assert(AnimalStats.bestPlainIncome(data) < Christmas.egg.floor)
		assert(AnimalStats.income(hatch(data, 1).animal) == Christmas.egg.floor)
	end)

	test("christmas egg: its animals count for no collection reward", function()
		local data = copy(Template)
		for i = 1, #animals do
			assert(hatch(data, i).regionAward == nil)
		end
		assert(next(data.christmas.found) == nil and not data.christmas.rewarded)
		local all = {}
		for _, e in animals do
			all[e.species] = true
		end
		local have, total = Rules.progress(Christmas, all)
		assert(have == 0 and total == 32)
		assert(AnimalStats.discoveries(data) == 0 and data.stats.discoveries == 0)
		assert(#AnimalStats.claimableMilestones(data) == 0 and AnimalStats.normalFound(data, nil) == 0)
		assert(next(data.pity) == nil, "a paid egg does not touch pity")
		for _, stat in { "hatches", "rareHatches", "epicHatches", "legendaryHatches", "mythicHatches", "shinyFinds" } do
			assert(data.stats[stat] == 0, `a paid egg counts for {stat}`)
		end
		assert((data.stats.bestOdds or 0) == 0, "not on the LUCKIEST ANIMAL board")
		for uid in data.animals do
			data.animals.own = fish("Clownfish")
			assert(uid and AnimalStats.rarest(data) == "own", "RAREST FISH is one you caught")
			break
		end
	end)

	test("christmas egg: SELL ALL and the hatch SELL button never take its animals", function()
		local data = copy(Template)
		data.animals.strong = fish("FrostLeviathan")
		for i = 1, AnimalStats.penCap(data) do
			data.animals[`t{i}`] = fish("FrostLeviathan")
			table.insert(data.pens, `t{i}`)
		end
		data.animals.egg = fish("EggElfFox", 100)
		data.animals.egg2 = fish("EggElfFox", 90)
		data.animals.weak = fish("Clownfish")
		local sold = Progress.excessUids(data)
		assert(table.find(sold, "weak") and not table.find(sold, "egg") and not table.find(sold, "egg2"))
		assert(not Progress.isExcess(data, data.animals.egg2, "egg2"))
		assert(AnimalStats.keepsake("EggHollyDragon") and AnimalStats.keepsake(Christmas.tree))
		assert(not AnimalStats.keepsake("SantaClownfish"))
	end)

	test("christmas egg: shop items grant 1 / 3 / 10 / 50 and are on sale only during the event", function()
		local prices, n = { [1] = 99, [3] = 249, [10] = 799, [50] = 3499 }, 0
		for _, item in Shop.robux do
			if item.section == "christmasEgg" then
				n += 1
				local eggs = item.grants.christmasEggs
				assert(item.id == `christmasEggs{eggs}` and item.robux == prices[eggs] and item.paidRandom, item.id)
				local data = copy(Template)
				Progress.grant(data, item.grants, 0)
				Progress.grant(data, item.grants, 0)
				assert(data.christmasEggs == 2 * eggs and data.prismaticEggs == 0)
				assert(Progress.onSale(item, Christmas.endsAt - 1) and not Progress.onSale(item, Christmas.endsAt))
			else
				assert(Progress.onSale(item, Christmas.endsAt), item.id)
			end
		end
		assert(n == 4)
	end)

	test("prismatic egg: Prismatic, x5, rolls the lures, no pity", function()
		local data = copy(Template)
		random = 0.5
		local c = HatchService.prismaticCandidate(data, 1)
		local res = HatchService.commit(data, c, c.quality)
		assert(res.animal.shine == "Prismatic" and res.quality.shine == "Prismatic" and res.animal.bonus == 5)
		local own = Progress.prismaticQuality(1)
		assert(
			#c.sizes == #own.sizes and c.grades[2].weight == own.grades[2].weight,
			"1 in X uses the egg's own tables"
		)
		assert(res.lures ~= nil and next(data.pity) == nil and data.stats.discoveries == 1)
		local normal = HatchService.commit(data, HatchService.candidate(data, "CoralCove", 1))
		assert(normal.animal.bonus == nil and normal.lures ~= nil)
		local score, total = Progress.luckScore({
			oneIn = 400,
			lures = { { id = "Jig", mult = 25 } },
			luck = { { id = "cast", mult = 2 } },
		})
		assert(total == 50 and score == 20000, "1 in 400 at x50 luck scores 20,000")
		assert(Progress.luckScore({ lures = { { id = "Jig", mult = 25 } } }) == nil, "no odds, no score")
		assert(Progress.luckScore({ oneIn = 400 }) == nil, "no luck, no score")
		local boosted = copy(Template)
		assert(Progress.coinMult(boosted, 1000, true) == 1.25 and Progress.coinMult(boosted, 1000, false) == 1)
		boosted.boosts.coins = 2000
		assert(Progress.coinMult(boosted, 1000, true) == 2.5, "with the 2x Coins boost")
	end)
end
