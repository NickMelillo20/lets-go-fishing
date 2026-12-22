--!strict
-- Config lookups and derived numbers for animals, regions and players.
-- Server uses it as truth; client uses the same code for display, so the two never disagree.

local Shared = script.Parent.Parent
local Rarities = require(Shared.Config.Rarities)
local Mutations = require(Shared.Config.Mutations)
local Sizes = require(Shared.Config.Sizes)
local Shines = require(Shared.Config.Shines)
local Grades = require(Shared.Config.Grades)
local Species = require(Shared.Config.Species)
local Eggs = require(Shared.Config.Eggs)
local Economy = require(Shared.Config.Economy)
local Quests = require(Shared.Config.Quests)
local Aquarium = require(Shared.Config.Aquarium)
local Christmas = require(Shared.Config.Christmas)
local ChristmasRules = require(Shared.Util.Christmas)
local Formulas = require(Shared.Util.Formulas)
local Genetics = require(Shared.Util.Genetics)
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
	grade = byId(Grades),
	grades = Grades,
	species = byId(Species),
	egg = byId(Eggs), -- ocean regions by id
	eggs = Eggs, -- shallow -> deep
	speciesRarity = {} :: { [string]: string }, -- species id -> Config/Species rarity
	speciesRegion = {} :: { [string]: any }, -- species id -> its region (Config/Eggs entry)
	achievement = byId(Quests.achievements),
	christmasEgg = {} :: { [string]: boolean }, -- species ids of the paid Christmas Egg
}
for _, sp in Species do
	AnimalStats.speciesRarity[sp.id] = sp.rarity
end
for _, egg in Eggs do
	for id in egg.species do
		AnimalStats.speciesRegion[id] = egg
	end
end
-- Christmas event (Config/Christmas): its animals work like any other, but its rarity is in no region's table and
-- its species are not part of a region, the index total or the milestones.
AnimalStats.rarity[Christmas.rarity.id] = Christmas.rarity
for _, sp in Christmas.species do
	AnimalStats.species[sp.id] = sp :: any
	AnimalStats.speciesRarity[sp.id] = sp.rarity
	if sp.egg then -- the tree swims by anywhere: no region
		AnimalStats.speciesRegion[sp.id] = AnimalStats.egg[sp.egg]
	end
end

for _, e in Christmas.egg.animals do
	AnimalStats.christmasEgg[e.species] = true
end

-- Never sold by the game or by SELL ALL, only one by one by the player: the Christmas Tree (its worth is the Prismatic
-- luck, not its coins) and Christmas Egg animals (paid for).
function AnimalStats.keepsake(species: string): boolean
	return species == Christmas.tree or AnimalStats.christmasEgg[species] == true
end

function AnimalStats.isEvent(species: string): boolean
	return AnimalStats.speciesRarity[species] == Christmas.rarity.id
end

-- The permanent reward for all Christmas fish: "luck" or "coins" multiplier, 1 without it.
function AnimalStats.christmasMult(data: any, id: string): number
	return if data.christmas and data.christmas.rewarded then (Christmas.reward :: any)[id] else 1
end

-- Prismatic chance multiplier: Shiny Polish x a Christmas Tree standing in the tank (several trees do not stack).
function AnimalStats.prismaticMult(data: any): number
	local polish = AnimalStats.prismaticPolish(data.upgrades.polish)
	for _, uid in data.pens do
		local a = data.animals[uid]
		if a and a.species == Christmas.tree then
			return polish * Christmas.treePrismatic
		end
	end
	return polish
end

-- Base share (0..1) of a rarity in a region at 1x luck. Deep regions are mostly Legendary, so "is this catch
-- rare here" reads this instead of the tier name (announcements).
function AnimalStats.tierShare(egg: any, rarity: string): number
	local total = 0
	for _, w in egg.rarityWeights do
		total += w
	end
	return if total > 0 then (egg.rarityWeights[rarity] or 0) / total else 0
end

function AnimalStats.income(a: any): number
	return Formulas.animalIncome(
		{ AnimalStats.species[a.species].baseIncome },
		AnimalStats.rarity[a.rarity].incomeMult,
		AnimalStats.mutation[a.mutation].incomeMult,
		AnimalStats.size[a.size].incomeMult * AnimalStats.grade[a.grade or "Good"].incomeMult
	) * AnimalStats.shine[a.shine or "None"].incomeMult * (a.bonus or 1) // 1 -- bonus: Prismatic Egg (Economy.prismaticEgg.bonus) or Christmas Egg (its whole income)
end

-- Coins/s of the best animal owned (tank or bag) that did not come from a paid egg (no `bonus`), 0 without one.
function AnimalStats.bestPlainIncome(data: any): number
	local best = 0
	for _, a in data.animals do
		if a.bonus == nil then
			best = math.max(best, AnimalStats.income(a))
		end
	end
	return best
end

-- Christmas Egg animals keep their share of the best plain fish (user 2026-12-22): call it when a fish came in and at load.
-- Only ever up, so selling that fish never takes away from a paid animal.
function AnimalStats.refreshEggs(data: any)
	local best = AnimalStats.bestPlainIncome(data)
	for _, a in data.animals do
		if a.bonus and AnimalStats.christmasEgg[a.species] then
			for _, e in Christmas.egg.animals do
				if e.species == a.species then
					a.bonus = math.max(a.bonus, ChristmasRules.eggIncome(Christmas.egg, best, e.percent))
				end
			end
		end
	end
end

-- A save without a record: the luckiest animal it owns becomes the record (LUCKIEST ANIMAL board). Counts tag, variant,
-- mutation, size and the chance of a region fish; the odds of an egg or event species are not in the save. The variant of a
-- paid egg is certain.
function AnimalStats.restoreRecord(data: any)
	if data.stats.bestOdds > 0 then
		return
	end
	local uids = {}
	for uid in data.animals do
		table.insert(uids, uid)
	end
	table.sort(uids)
	for _, uid in uids do
		local a = data.animals[uid]
		if not AnimalStats.christmasEgg[a.species] then
			local shine = a.shine or "None"
			local home = AnimalStats.speciesRegion[a.species]
			local wild = not a.bonus and home ~= nil and home.species[a.species] ~= nil
			local climb = Genetics.oddsClimb({
				tiers = if wild then Genetics.rarityEntries(Rarities, home.rarityWeights, 1, nil) else nil,
				speciesWeights = if wild then home.species else {},
				speciesRarity = AnimalStats.speciesRarity,
				grades = Grades :: any,
				mutations = Mutations :: any,
				sizes = Sizes :: any,
				shine = if a.bonus then 1 else Genetics.shineOrRarer(Shines, shine),
			}, { species = a.species, grade = a.grade or "Good", shine = shine, mutation = a.mutation, size = a.size })
			if climb[#climb] > data.stats.bestOdds then
				data.stats.bestOdds, data.stats.bestOddsSpecies = climb[#climb], a.species
			end
		end
	end
end

-- Variant rank: 0 = Normal .. #Shines - 1.
function AnimalStats.shineRank(id: string?): number
	for i, s in Shines do
		if s.id == (id or "None") then
			return #Shines - i
		end
	end
	return 0
end

-- Place of a tag in Config/Grades, 1 = lowest.
function AnimalStats.gradeRank(id: string?): number
	for i, g in Grades do
		if g.id == id then
			return i
		end
	end
	return 1
end

function AnimalStats.speciesName(id: string): string
	return AnimalStats.species[id].name
end

function AnimalStats.name(a: any): string
	return AnimalStats.speciesName(a.species)
end

-- What makes this one different, in the order it is said: tag, variant, mutation, size. Normal parts are left out.
function AnimalStats.tags(a: any): { string }
	local tags = { a.grade or "Good" }
	if a.shine and a.shine ~= "None" then
		table.insert(tags, a.shine)
	end
	if a.mutation ~= "None" then
		table.insert(tags, a.mutation)
	end
	if a.size ~= "Normal" then
		table.insert(tags, a.size)
	end
	return tags
end

-- "Super Shiny Golden Huge Clownfish", for announcements.
function AnimalStats.fullName(a: any): string
	return `{table.concat(AnimalStats.tags(a), " ")} {AnimalStats.name(a)}`
end

-- uid of the rarest animal owned, nil without animals: best rarity first, then the rarest tag, variant, mutation and size.
function AnimalStats.rarest(data: any): string?
	local best, bestOrder, bestOdds = nil, 0, 0
	for uid, a in data.animals do
		-- a bought Christmas Egg animal shows only when nothing else is owned
		local order = if AnimalStats.christmasEgg[a.species] then 0 else AnimalStats.rarity[a.rarity].order
		local odds = AnimalStats.shine[a.shine or "None"].oneIn
			/ AnimalStats.grade[a.grade or "Good"].weight
			/ AnimalStats.mutation[a.mutation].weight
			/ AnimalStats.size[a.size].weight
		if
			best == nil
			or order > bestOrder
			or (order == bestOrder and (odds > bestOdds or (odds == bestOdds and uid < best)))
		then
			best, bestOrder, bestOdds = uid, order, odds
		end
	end
	return best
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
	data.stats.discoveries += if AnimalStats.isEvent(a.species) then 0 else 1
	return true
end

-- Coins/s shown in the index: your best animal of this species x variant, size, quality and mutation
-- included, so it matches the tank. The plain value if you own none.
function AnimalStats.indexIncome(data: any, species: string, variant: string): number
	local key, best = AnimalStats.discoveryKey(species, variant), 0
	for _, a in data.animals do
		if a.species == species and AnimalStats.discoveryKey(species, a.shine) == key then
			best = math.max(best, AnimalStats.income(a))
		end
	end
	return if best > 0 then best else AnimalStats.species[species].baseIncome * AnimalStats.shine[variant].incomeMult
end

function AnimalStats.discoveries(data: any): number
	local n = 0
	for key in data.discovered do
		n += if AnimalStats.isEvent(string.match(key, "^[^:]+") or "") then 0 else 1
	end
	return n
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

-- The region's species already in the index (Normal variant, the n/8 the index shows): the rest get more common.
function AnimalStats.foundIn(data: any, egg: any): { [string]: boolean }
	local out = {}
	for id in egg.species do
		out[id] = data.discovered[AnimalStats.discoveryKey(id, "None")]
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

-- The tier that is a bonus for finishing a region: its best one, if that is Secret or Divine. nil = every animal is needed.
function AnimalStats.bonusTier(eggId: string): string?
	local best = 0
	for id in AnimalStats.egg[eggId].species do
		best = math.max(best, AnimalStats.rarity[AnimalStats.speciesRarity[id]].order)
	end
	return if AnimalStats.isTop(Rarities[best].id) then Rarities[best].id else nil
end

-- Secret and everything rarer: hidden until caught, always the big reveal.
function AnimalStats.isTop(rarity: string): boolean
	return rarity == "Secret" or rarity == "Divine"
end

-- "none" | "complete" (every Normal species under the bonus tier found) | "secret" (complete + one of the bonus tier in
-- any variant).
function AnimalStats.regionStatus(data: any, eggId: string): string
	local egg = AnimalStats.egg[eggId]
	local secretFound, bonus = false, AnimalStats.bonusTier(eggId)
	for id in egg.species do
		if AnimalStats.speciesRarity[id] == bonus then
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
	return Formulas.incomeMultiplier(data.upgrades.income, Economy.upgrades.income.totals)
		* (1 + AnimalStats.water(data).coins + AnimalStats.regionBonus(data))
		* AnimalStats.christmasMult(data, "coins")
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

-- Best animals by income (ties: older first), capped to aquarium slots. One Christmas Tree always gets a slot: it is
-- worth its Prismatic luck, not its coins.
function AnimalStats.bestPens(data: any): { string }
	local best = AnimalStats.bestFirst(data)
	for i, uid in best do
		if data.animals[uid].species == Christmas.tree then
			table.insert(best, 1, table.remove(best, i) :: string)
			break
		end
	end
	return table.move(best, 1, AnimalStats.penCap(data), 1, {})
end

-- Uids of owned animals that are not in the tank, best income first (the hotbar and "place best").
function AnimalStats.bag(data: any): { string }
	local out = {}
	for _, uid in AnimalStats.bestFirst(data) do
		if not table.find(data.pens, uid) then
			table.insert(out, uid)
		end
	end
	return out
end

function AnimalStats.bestFirst(data: any): { string }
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
	return uids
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
	elseif id == "train" then
		return Economy.pond[level + 2].price
	end
	if u.prices then
		return u.prices[level + 1]
	end
	return Formulas.expCost(u.base, u.growth, level)
end

function AnimalStats.maxDepth(data: any): number
	return data.reach
end

-- The rod in hand (data.rodEquipped), never past the newest owned one. Luck and the cast use it.
function AnimalStats.rodIndex(data: any): number
	local owned = data.upgrades.rod + 1
	return math.min(data.rodEquipped or owned, owned)
end

function AnimalStats.rod(data: any): any
	return Economy.rods[AnimalStats.rodIndex(data)]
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

-- Reach per second at the pond before timed boosts: the pond level (Economy.pond) x how well the rod suits
-- your deepest region.
-- reach2x: the 2x Reach perk (player attribute "Reach2x"), x2.
function AnimalStats.trainRate(data: any, reach2x: boolean?): number
	return Economy.pond[(data.upgrades.train or 0) + 1].reach
		* Formulas.perkMult(reach2x, 2)
		* AnimalStats.rodFit(data)
		* AnimalStats.reachMult(data)
end

-- Reach multiplier of the plants in the tank (Aquarium.plants) and of the Fishing Hook, at the pond and per catch.
function AnimalStats.reachMult(data: any): number
	return (1 + AnimalStats.plants(data).reach) * (1 + Economy.upgrades.reel.reach * data.upgrades.reel)
end

-- How well the rod in hand suits a region (default: the deepest one), Economy.rodFloor..1.
function AnimalStats.rodFit(data: any, region: number?): number
	local at = region or select(2, AnimalStats.eggAt(data.reach))
	return Formulas.rodFit(Economy.rods, AnimalStats.rodIndex(data), at, Economy.rodStep, Economy.rodFloor)
end

-- Reach (m) a catch pays before timed boosts (Economy.catchReach): its region, how rare it is there, Hook and rod.
function AnimalStats.catchReach(data: any, eggId: string, rarity: string): number
	local egg = AnimalStats.egg[eggId]
	local i = table.find(Eggs, egg) or 1
	return Formulas.catchReach(
		Economy.catchReach,
		Formulas.regionGap(Eggs, i),
		Formulas.tierPlace(Rarities, egg.rarityWeights, rarity),
		AnimalStats.rodFit(data, i)
	) * AnimalStats.reachMult(data)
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

-- The region you fish when you cast: the chosen one (data.settings.region) while it is unlocked, else the deepest.
function AnimalStats.fishingRegion(data: any): any
	local id = data.settings.region or ""
	return if AnimalStats.regionRange(data, id) then AnimalStats.egg[id] else (AnimalStats.eggAt(data.reach))
end

-- How deep you fish inside a region: as deep as your Reach and the region allow.
function AnimalStats.fishingDepth(data: any, eggId: string): number
	local _, hi = AnimalStats.regionRange(data, eggId)
	return math.floor((hi or 0) * 10) / 10
end

function AnimalStats.castLuck(data: any, depth: number): number
	return Formulas.castLuck(
		AnimalStats.zoneFrac(depth),
		Economy.fishing.depthLuck,
		AnimalStats.rodFit(data, select(2, AnimalStats.eggAt(depth)))
	)
end

-- Seconds between two fish swimming by; the Reel upgrade shortens it.
function AnimalStats.fishGap(data: any): number
	return Economy.fishing.swim.gap * Economy.upgrades.reel.perLevel ^ data.upgrades.reel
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

-- Shiny Polish upgrade: x Shiny and Prismatic chance at this level
function AnimalStats.shinyPolish(level: number): number
	return 1 + Economy.upgrades.polish.perLevel * level
end

-- ... and the extra multiplier it gives the Prismatic kinds on top of that
function AnimalStats.prismaticPolish(level: number): number
	return 1 + Economy.upgrades.polish.prismatic * level
end

return AnimalStats
