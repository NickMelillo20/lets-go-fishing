--!strict
-- Config lookups and derived numbers for animals, eggs and players.
-- Server uses it as truth; client uses the same code for display, so the two never disagree.

local Shared = script.Parent.Parent
local Rarities = require(Shared.Config.Rarities)
local Mutations = require(Shared.Config.Mutations)
local Sizes = require(Shared.Config.Sizes)
local Shines = require(Shared.Config.Shines)
local Species = require(Shared.Config.Species)
local FishTypes = require(Shared.Config.FishTypes)
local Eggs = require(Shared.Config.Eggs)
local Economy = require(Shared.Config.Economy)
local Formulas = require(Shared.Util.Formulas)

local function byId<T>(list: { T }): { [string]: T }
	local map = {}
	for _, e in list do
		map[(e :: any).id] = e
	end
	return map
end

local AnimalStats = {
	rarity = byId(Rarities),
	mutation = byId(Mutations),
	size = byId(Sizes),
	shine = byId(Shines),
	species = byId(Species),
	fish = byId(FishTypes),
	egg = byId(Eggs),
	eggs = Eggs, -- shallow -> deep
	speciesRarity = {} :: { [string]: string }, -- species id -> Config/Species rarity
}
for _, sp in Species do
	AnimalStats.speciesRarity[sp.id] = sp.rarity
end

function AnimalStats.income(a: any): number
	return Formulas.animalIncome(
		{ AnimalStats.species[a.species].baseIncome },
		AnimalStats.rarity[a.rarity].incomeMult,
		AnimalStats.mutation[a.mutation].incomeMult,
		AnimalStats.size[a.size].incomeMult
	)
end

-- "Moolini Shark": species name + its fish type.
function AnimalStats.speciesName(id: string): string
	local sp = AnimalStats.species[id]
	return `{sp.name} {AnimalStats.fish[sp.fish].name}`
end

function AnimalStats.name(a: any): string
	return AnimalStats.speciesName(a.species)
end

-- "Shiny Golden Oinkello": shine and mutation prefixes, for labels and announcements.
function AnimalStats.fullName(a: any): string
	local parts = {}
	if a.shine and a.shine ~= "None" then
		table.insert(parts, a.shine)
	end
	if a.mutation ~= "None" then
		table.insert(parts, a.mutation)
	end
	table.insert(parts, AnimalStats.name(a))
	return table.concat(parts, " ")
end

-- Permanent luck from the collection: each species' best shine in the index + fish milestones claimed.
function AnimalStats.collectionLuck(data: any): number
	local bonus = 0
	for _, shine in data.shinyIndex do
		bonus += AnimalStats.shine[shine].luckBonus
	end
	return 1 + bonus + math.min(Economy.milestones.luckCap, data.milestones * Economy.milestones.luckEach)
end

-- Records a hatched shine in the index; true if it was a new best for that species.
function AnimalStats.recordShine(data: any, a: any): boolean
	local new = AnimalStats.shine[a.shine or "None"]
	local old = data.shinyIndex[a.species]
	if new.luckBonus <= 0 or (old and AnimalStats.shine[old].luckBonus >= new.luckBonus) then
		return false
	end
	data.shinyIndex[a.species] = new.id
	return true
end

-- Fish caught needed for milestone k: every Economy.milestones.every up to `upTo`, then every `thenEvery`.
function AnimalStats.milestoneAt(k: number): number
	return Formulas.milestoneAt(k, Economy.milestones)
end

function AnimalStats.milestoneCoins(k: number): number
	return math.floor(Economy.milestones.coins * Economy.milestones.growth ^ (k - 1))
end

-- Pen uids that still exist, without repeats, capped to pen slots (players place fish themselves).
function AnimalStats.cleanPens(data: any): { string }
	local out, seen = {}, {}
	for _, uid in data.pens do
		if data.animals[uid] and not seen[uid] and #out < AnimalStats.penCap(data) then
			seen[uid] = true
			table.insert(out, uid)
		end
	end
	return out
end

function AnimalStats.penCap(data: any): number
	return Economy.startingPens + data.upgrades.pens
end

function AnimalStats.playerRate(data: any): number
	local sum = 0
	for _, uid in data.pens do
		local a = data.animals[uid]
		if a then
			sum += AnimalStats.income(a)
		end
	end
	return sum
		* Formulas.incomeMultiplier(data.upgrades.income, Economy.upgrades.income.perLevel)
		* (1 + Economy.zoneBonus * AnimalStats.zonesComplete(data))
end

-- Egg zones whose every species is in the index (each gives Economy.zoneBonus income).
function AnimalStats.zonesComplete(data: any): number
	local n = 0
	for _, egg in Eggs do
		local all = true
		for id in egg.species do
			all = all and data.index[id] == true
		end
		n += if all then 1 else 0
	end
	return n
end

function AnimalStats.sellValue(a: any): number
	return math.floor(AnimalStats.income(a) * Economy.sellSeconds)
end

-- Best animals by income (ties: older first), capped to pen slots.
function AnimalStats.bestPens(data: any): { string }
	local uids = {}
	local income = {}
	for uid, a in data.animals do
		table.insert(uids, uid)
		income[uid] = AnimalStats.income(a)
	end
	table.sort(uids, function(x, y)
		if income[x] ~= income[y] then
			return income[x] > income[y]
		end
		return data.animals[x].at < data.animals[y].at
	end)
	local out = {}
	for i = 1, math.min(AnimalStats.penCap(data), #uids) do
		out[i] = uids[i]
	end
	return out
end

-- nil = max level reached
function AnimalStats.upgradeCost(id: string, level: number): number?
	local u = Economy.upgrades[id]
	if level >= u.maxLevel then
		return nil
	end
	if id == "rod" then
		return Economy.rods[level + 2].price
	end
	return Formulas.expCost(u.base, u.growth, level)
end

function AnimalStats.maxDepth(data: any): number
	return data.reach
end

function AnimalStats.rod(data: any): any
	return Economy.rods[data.upgrades.rod + 1]
end

-- Deepest egg reachable at this depth, and its index in Eggs.
function AnimalStats.eggAt(depth: number): (any, number)
	local best = 1
	for i, egg in Eggs do
		if depth >= egg.minDepth then
			best = i
		end
	end
	return Eggs[best], best
end

-- How far into its zone a depth is, 0..1 (last zone: 0 at its start, 1 at double its start).
function AnimalStats.zoneFrac(depth: number): number
	local egg, i = AnimalStats.eggAt(depth)
	local nextDepth = if Eggs[i + 1] then Eggs[i + 1].minDepth else egg.minDepth * 2
	return math.clamp((depth - egg.minDepth) / (nextDepth - egg.minDepth), 0, 1)
end

function AnimalStats.castLuck(data: any, depth: number): number
	return Formulas.castLuck(
		AnimalStats.zoneFrac(depth),
		Economy.fishing.depthLuck,
		AnimalStats.rod(data).luck,
		Economy.luck.cap
	)
end

function AnimalStats.sinkSeconds(data: any, depth: number): number
	return Formulas.sinkSeconds(depth, Economy.fishing, data.upgrades.reel, Economy.upgrades.reel.perLevel)
end

-- First hatch is guaranteed Uncommon+.
function AnimalStats.hatchMinOrder(data: any): number?
	return if data.stats.hatches == 0 then 2 else nil
end

function AnimalStats.count(map: { [any]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

function AnimalStats.indexTotal(): number
	return #Species
end

return AnimalStats
