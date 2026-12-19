--!strict
-- Config lookups and derived numbers for animals, regions and players.
-- Server uses it as truth; client uses the same code for display, so the two never disagree.

local Shared = script.Parent.Parent
local Rarities = require(Shared.Config.Rarities)
local Mutations = require(Shared.Config.Mutations)
local Sizes = require(Shared.Config.Sizes)
local Shines = require(Shared.Config.Shines)
local Species = require(Shared.Config.Species)
local Eggs = require(Shared.Config.Eggs)
local Economy = require(Shared.Config.Economy)
local Quests = require(Shared.Config.Quests)
local Aquarium = require(Shared.Config.Aquarium)
local Formulas = require(Shared.Util.Formulas)
local Milestones = (Economy :: any).milestones -- { every, luckEach, rewards = { [k] = {coins?, title?, decoration?} } }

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
	shines = Shines,
	species = byId(Species),
	egg = byId(Eggs), -- ocean regions by id
	eggs = Eggs, -- shallow -> deep
	speciesRarity = {} :: { [string]: string }, -- species id -> Config/Species rarity
	speciesRegion = {} :: { [string]: any }, -- species id -> its region (Config/Eggs entry)
	achievement = byId(Quests.achievements),
}
for _, sp in Species do
	AnimalStats.speciesRarity[sp.id] = sp.rarity
end
for _, egg in Eggs do
	for id in egg.species do
		AnimalStats.speciesRegion[id] = egg
	end
end

function AnimalStats.income(a: any): number
	return Formulas.animalIncome(
		{ AnimalStats.species[a.species].baseIncome },
		AnimalStats.rarity[a.rarity].incomeMult,
		AnimalStats.mutation[a.mutation].incomeMult,
		AnimalStats.size[a.size].incomeMult
	) * AnimalStats.shine[a.shine or "None"].incomeMult // 1
end

-- Quality tier rank: 0 = Normal .. #Shines - 1 (the reveal bounces once per rank).
function AnimalStats.shineRank(id: string?): number
	for i, s in Shines do
		if s.id == (id or "None") then
			return #Shines - i
		end
	end
	return 0
end

function AnimalStats.speciesName(id: string): string
	return AnimalStats.species[id].name
end

function AnimalStats.name(a: any): string
	return AnimalStats.speciesName(a.species)
end

-- "Normal" | "Shiny" | "Prismatic"
function AnimalStats.variantName(shine: string?): string
	return if shine == nil or shine == "None" then "Normal" else shine
end

-- "Shiny Golden Clownfish": variant and mutation prefixes, for labels and announcements.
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

-- Index key of one species x variant ("Clownfish:None", "Clownfish:Shiny", ...).
function AnimalStats.discoveryKey(species: string, shine: string?): string
	local s = AnimalStats.shine and AnimalStats.shine[shine or "None"]
	return `{species}:{if s then s.indexAs else shine or "None"}`
end

-- Records a catch in the index; true if this species x variant is new (counts toward milestones).
function AnimalStats.recordDiscovery(data: any, a: any): boolean
	local key = AnimalStats.discoveryKey(a.species, a.shine)
	if data.discovered[key] then
		return false
	end
	data.discovered[key] = true
	data.stats.discoveries += 1
	return true
end

function AnimalStats.discoveries(data: any): number
	return AnimalStats.count(data.discovered)
end

-- Unique discoveries possible: every species in every variant.
function AnimalStats.indexTotal(): number
	return #Species * 3 -- index variants: Normal, Shiny, Prismatic (Shines indexAs)
end

function AnimalStats.milestoneAt(k: number): number
	return Formulas.milestoneAt(k, Milestones)
end

function AnimalStats.milestoneReward(k: number): any
	return Formulas.milestoneReward(k, Milestones)
end

-- Discoveries toward the next milestone: (have, need), e.g. 3, 5 -> "3/5 to +1% luck".
function AnimalStats.milestoneProgress(data: any): (number, number)
	return AnimalStats.discoveries(data) % Milestones.every, Milestones.every
end

function AnimalStats.milestoneLuck(): number
	return Milestones.luckEach
end

-- Milestones reached (by discoveries) but not claimed, lowest first. data.milestones keys are tostring(k).
function AnimalStats.claimableMilestones(data: any): { number }
	local out = {}
	local k = 1
	while AnimalStats.milestoneAt(k) <= AnimalStats.discoveries(data) do
		if not data.milestones[tostring(k)] then
			table.insert(out, k)
		end
		k += 1
	end
	return out
end

-- Normal discoveries in a region (or in all regions when egg is nil).
function AnimalStats.normalFound(data: any, egg: any?): number
	local n = 0
	for _, e in if egg then { egg } else Eggs do
		for id in e.species do
			n += if data.discovered[AnimalStats.discoveryKey(id, "None")] then 1 else 0
		end
	end
	return n
end

-- Progress of an achievement (lifetime): a stat, or normal discoveries in a region / everywhere.
function AnimalStats.achievementProgress(data: any, q: any): number
	local value = if q.kind == "region"
		then AnimalStats.normalFound(data, AnimalStats.egg[q.region])
		elseif q.kind == "collection" then AnimalStats.normalFound(data, nil)
		elseif q.stat == "reach" then data.reach
		else data.stats[q.stat] or 0
	return math.min(value, q.goal)
end

-- Permanent luck: claimed milestones + claimed achievements (discoveries alone give none).
function AnimalStats.collectionLuck(data: any): number
	local bonus = 0
	for k in data.milestones do
		bonus += AnimalStats.milestoneReward(tonumber(k) :: number).luck or 0
	end
	for id in data.achievements do
		local q = AnimalStats.achievement[id]
		bonus += if q then q.luck or 0 else 0
	end
	return 1 + bonus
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
	return sum * AnimalStats.coinMult(data)
end

-- Aquarium tiers for the bought levels (level 0 = first tier).
function AnimalStats.water(data: any): any
	return Aquarium.water[data.upgrades.water + 1]
end

function AnimalStats.plants(data: any): any
	return Aquarium.plants[data.upgrades.plants + 1]
end

-- "none" | "complete" (every Normal non-Secret species found) | "secret" (complete + its Secret in any variant).
function AnimalStats.regionStatus(data: any, eggId: string): string
	local egg = AnimalStats.egg[eggId]
	local secretFound = false
	for id in egg.species do
		if AnimalStats.speciesRarity[id] == "Secret" then
			for _, sh in Shines do
				secretFound = secretFound or data.discovered[AnimalStats.discoveryKey(id, sh.id)] == true
			end
		elseif not data.discovered[AnimalStats.discoveryKey(id, "None")] then
			return "none"
		end
	end
	return if secretFound then "secret" else "complete"
end

-- Permanent coin bonus (fraction) from completed regions.
function AnimalStats.regionBonus(data: any): number
	local bonus = 0
	for _, egg in Eggs do
		local status = AnimalStats.regionStatus(data, egg.id)
		if status ~= "none" then
			bonus += Aquarium.regionBonus.complete + (if status == "secret" then Aquarium.regionBonus.secret else 0)
		end
	end
	return bonus
end

function AnimalStats.coinMult(data: any): number
	return Formulas.incomeMultiplier(data.upgrades.income, Economy.upgrades.income.perLevel)
		* (1 + AnimalStats.water(data).coins + AnimalStats.regionBonus(data))
end

function AnimalStats.plantLuck(data: any): number
	return 1 + AnimalStats.plants(data).luck
end

function AnimalStats.regionsCompleted(data: any): number
	local n = 0
	for _, egg in Eggs do
		n += if AnimalStats.regionStatus(data, egg.id) ~= "none" then 1 else 0
	end
	return n
end

function AnimalStats.sellValue(a: any): number
	return math.floor(AnimalStats.income(a) * Economy.sellSeconds)
end

-- Best animals by income (ties: older first), capped to aquarium slots.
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

-- Placed uids that still exist, without repeats, capped to aquarium slots.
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

-- nil = max level reached
function AnimalStats.upgradeCost(id: string, level: number): number?
	local u = Economy.upgrades[id]
	if level >= u.maxLevel then
		return nil
	end
	if id == "rod" then
		return Economy.rods[level + 2].price
	end
	if u.prices then
		return u.prices[level + 1]
	end
	return Formulas.expCost(u.base, u.growth, level)
end

function AnimalStats.maxDepth(data: any): number
	return data.reach
end

function AnimalStats.rod(data: any): any
	return Economy.rods[data.upgrades.rod + 1]
end

-- Deepest region reachable at this depth, and its index in Eggs.
function AnimalStats.eggAt(depth: number): (any, number)
	local best = 1
	for i, egg in Eggs do
		if depth >= egg.minDepth then
			best = i
		end
	end
	return Eggs[best], best
end

-- Reach per second at the pond before timed boosts: rod x (1 + the Pond Training upgrade).
function AnimalStats.trainRate(data: any): number
	local rate = AnimalStats.rod(data).train * Economy.training.perSecond
	return math.floor(rate * (1 + Economy.upgrades.train.perLevel * (data.upgrades.train or 0)) + 0.5)
end

-- How far into its region a depth is, 0..1 (last region: 0 at its start, 1 at double its start).
function AnimalStats.zoneFrac(depth: number): number
	local egg, i = AnimalStats.eggAt(depth)
	local nextDepth = if Eggs[i + 1] then Eggs[i + 1].minDepth else egg.minDepth * 2
	return math.clamp((depth - egg.minDepth) / (nextDepth - egg.minDepth), 0, 1)
end

-- Depth range [lo, hi] a cast can reach inside one region, or nil if unknown or locked (Formulas.regionRange).
function AnimalStats.regionRange(data: any, eggId: string): (number?, number?)
	return Formulas.regionRange(Eggs, eggId, data.reach)
end

-- Ids of every region the player's Reach has unlocked, shallow -> deep.
function AnimalStats.unlockedRegions(data: any): { string }
	local out = {}
	for _, egg in Eggs do
		if egg.minDepth <= data.reach then
			table.insert(out, egg.id)
		end
	end
	return out
end

-- Cast depth for a timing-meter value 0..1: inside the chosen region (data.settings.region) when it
-- is valid, else the auto depth from Reach.
function AnimalStats.castDepth(data: any, value: number): number
	local lo, hi = AnimalStats.regionRange(data, data.settings and data.settings.region or "")
	local depth = if lo and hi
		then lo + (hi - lo) * math.clamp(value, 0, 1)
		else Formulas.castDepth(AnimalStats.maxDepth(data), value, Economy.fishing.minPower)
	return math.floor(depth * 10) / 10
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

-- First catch is guaranteed Uncommon+.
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

return AnimalStats
