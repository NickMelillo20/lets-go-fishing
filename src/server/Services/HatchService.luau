--!strict
-- Hatching. All rolls happen here; the client only gets results and plays the animation.
-- FishingService calls candidate and commit, then finish once the client's reveal has played.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Genetics = require(ReplicatedStorage.Shared.Util.Genetics)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Sizes = require(ReplicatedStorage.Shared.Config.Sizes)
local Shines = require(ReplicatedStorage.Shared.Config.Shines)
local Grades = require(ReplicatedStorage.Shared.Config.Grades)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local LureConfig = require(ReplicatedStorage.Shared.Config.Lures)
local Aquarium = require(ReplicatedStorage.Shared.Config.Aquarium)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Lures = require(ReplicatedStorage.Shared.Util.Lures)
local Christmas = require(ReplicatedStorage.Shared.Config.Christmas)
local ChristmasRules = require(ReplicatedStorage.Shared.Util.Christmas)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local DataService = require(script.Parent.DataService)
local Net = require(script.Parent.Parent.Net)

local rng = Random.new()

-- "1 in X" on the reveal = the odds of this exact fish AT X1 LUCK, as the numbers the hatch counts through
-- (Genetics.oddsClimb). No luck, cast grade, index boost, pity or starter boost: the same fish has the same number for
-- every player, like the chances in the Index. It is not the player's own chance, so no text may call it that.
-- A paid egg is the exception: it uses its own tables (c.entries, c.species, c.sizes, ...), without the lure roll.
local function oddsClimb(c: any, animal: any): { number }
	return Genetics.oddsClimb({
		tiers = c.entries or Genetics.rarityEntries(Rarities, c.egg.rarityWeights, 1, nil),
		speciesWeights = c.species or c.egg.species,
		speciesRarity = AnimalStats.speciesRarity,
		grades = c.grades or Grades,
		mutations = c.mutations or Mutations,
		sizes = c.sizes or Sizes,
		-- a paid egg: the variant is certain, so it adds nothing
		shine = if c.bonus then 1 else Genetics.shineOrRarer(Shines, animal.shine),
	}, animal)
end

local PRISMATIC_NEWS = 0.004 -- a Prismatic kind announces while Shiny Polish leaves it at most 1 in 250 (before luck)
local ANNOUNCE_SHARE = 0.05 -- a fish announces only if it is at most 1 in 20 of its region's catches

local HatchService = {}

local function nextNumber(): number
	return rng:NextNumber()
end

local function rollLures(data: any): { Lures.Rolled }
	local perks = {}
	for _, id in LureConfig.paid do -- bought in the shop (ShopService marks the perk in the save)
		perks[id] = data.receipts[`perk:{id}`]
	end
	return Lures.roll(LureConfig.types, Progress.lures(data, perks), nextNumber)
end

-- The egg's own quality roll (variant, size, mutation), made at hatch and hidden until the egg pops.
-- The player's lures are rolled first. Their total x the luck pieces of the catch is its luck: better odds
-- (Config/Lures.quality) and, from x10 on, something certain (Config/Lures.sure). prismatic = a Prismatic Egg:
-- the lures move the boosted tables of its shop card (Progress.prismaticQuality), which shows the odds over every roll.
-- shineMult multiplies the shine chances (event fish: they have no luck pieces, only the cast grade).
-- New players (no Shiny yet) get a sure Shiny by catch Economy.firstShiny.sure,
-- or on their first Super Lucky Cast (sure = true).
function HatchService.rollQuality(
	data: any,
	shineMult: number?,
	sure: boolean?,
	prismatic: boolean?,
	pieces: { Progress.LuckPiece }?
): {
	shine: string,
	size: string,
	mutation: string,
	grade: string,
	lures: { Lures.Rolled }?,
	sure: string?, -- Config/Lures.sure text
}
	local newbie = data and data.stats.shinyFinds == 0
	local lures = if data == nil then nil else rollLures(data)
	local total = Progress.luckTotal(lures, if prismatic then nil else pieces)
	local luck = if lures then Lures.quality(total, LureConfig.quality) else nil
	local sureOf = if lures and not prismatic then Lures.sure(LureConfig.sure, total) else nil
	local egg = if prismatic then Progress.prismaticQuality(luck or 1) else nil
	local q: any = Genetics.rollQuality(
		Shines,
		if egg then egg.mutations else Mutations,
		if egg then egg.sizes else Sizes,
		if egg then egg.grades else Grades,
		shineMult or 1,
		nextNumber,
		if egg then nil else luck, -- the egg's tables already have it
		if data then AnimalStats.prismaticMult(data) else 1,
		sureOf
	)
	q.lures = lures
	q.sure = if sureOf then sureOf.text else nil
	if newbie and q.shine == "None" and (sure or data.stats.hatches + 1 >= Economy.firstShiny.sure) then
		q.shine = "Shiny"
	end
	return q
end

-- Roll one swimmer's SPECIES (and so rarity) without saving it (many swim by; only the
-- tapped one is kept, via commit). usePity: this candidate honours pity / first-catch floors.
-- Quality is not rolled here: commit rolls it fresh, so seeing a swimmer tells nothing about its variant.
function HatchService.candidate(
	data: any,
	eggId: string,
	luck: number,
	shineMult: number?,
	usePity: boolean?,
	floorOrder: number?,
	entries: { Genetics.Entry }?,
	paidLuck: number? -- permanent luck charms (PassLuck), already in `luck` too
): any
	local egg = AnimalStats.egg[eggId]
	-- a Prismatic Egg rolls on the odds its shop card shows: no index boost there
	local found = if entries then nil else AnimalStats.foundIn(data, egg)
	local r = Genetics.rollHatch({
		speciesWeights = egg.species,
		speciesRarity = AnimalStats.speciesRarity,
		rarityWeights = egg.rarityWeights,
		luckyWeights = egg.luckyWeights,
		rarities = Rarities,
		mutations = Mutations,
		sizes = Sizes,
		luck = luck,
		paidLuck = paidLuck,
		pityRules = Economy.pity,
		pity = if usePity then data.pity else {},
		minOrder = math.max(floorOrder or 0, if usePity then AnimalStats.hatchMinOrder(data) or 0 else 0),
		rarityEntries = entries,
		found = found,
		perFound = Economy.fishing.indexBoost,
		nextNumber = nextNumber,
	})
	return {
		animal = { species = r.species, rarity = r.rarity },
		egg = egg,
		luck = luck,
		shineMult = shineMult or 1,
		entries = entries, -- nil for a normal catch
	}
end

-- Christmas event: now and then an event fish of this region, or the Christmas Tree, swims by instead (nil = no).
function HatchService.eventCandidate(data: any, eggId: string, luck: number, shineMult: number): any?
	local species, chance = ChristmasRules.roll(Christmas, eggId, data.christmas.found, os.time(), nextNumber)
	if species == nil or chance == nil then
		return nil
	end
	local rarity = AnimalStats.speciesRarity[species]
	local pool = { [species] = 1 } -- the fish of this region share the chance; the tree has its own
	for _, s in Christmas.species do
		if species ~= Christmas.tree and s.egg == eggId then
			pool[s.id] = 1
		end
	end
	return {
		animal = { species = species, rarity = rarity },
		egg = AnimalStats.egg[eggId],
		luck = luck,
		shineMult = shineMult,
		event = true, -- no `pieces`: luck does not change these chances, so no luck roll before the hatch
		species = pool,
		entries = { { id = rarity, weight = chance }, { id = "None", weight = 1 - chance } }, -- the "1 in X" shown
	}
end

-- Prismatic Egg (Economy.prismaticEgg): the species is rolled at luck x cfg.luck among the region's best tiers
-- only; commit makes it Prismatic with boosted size / tag odds and income x cfg.bonus.
-- luckBonus = Progress.luckBonus(...); the tier table is Progress.prismaticEggEntries, the one the shop card shows.
function HatchService.prismaticCandidate(data: any, luckBonus: number): any
	local cfg = Economy.prismaticEgg
	local egg, entries, boosted = Progress.prismaticEggEntries(data, luckBonus)
	local c = HatchService.candidate(data, egg.id, boosted, 1, false, nil, entries)
	c.prismatic = true
	c.bonus = cfg.bonus
	local plain = Progress.prismaticQuality(1) -- only for oddsClimb: commit rolls on the tables of the lure roll
	c.sizes, c.grades, c.mutations = plain.sizes, plain.grades, plain.mutations
	return c
end

-- Christmas Egg (Config/Christmas.egg): one of its animals at exactly the chances shown, always plain, so its income is
-- exactly the one shown. No lures and no luck. c.quality goes to commit.
function HatchService.christmasCandidate(data: any): any
	local entries = Progress.christmasEggEntries(data)
	local pick = ChristmasRules.rollEgg(entries, nextNumber)
	local chances = {}
	for _, e in entries do
		chances[e.species] = e.chance
	end
	local quality = { shine = "None", size = "Normal", mutation = "None", grade = "Good" }
	return {
		animal = { species = pick.species, rarity = Christmas.rarity.id },
		egg = (AnimalStats.eggAt(data.reach)), -- the scene only: these animals have no region
		bonus = pick.income,
		quality = quality,
		-- the tables of the "1 in X" shown: only the animal is random
		entries = { { id = Christmas.rarity.id, weight = 1 } },
		species = chances,
		grades = { AnimalStats.grade[quality.grade] },
		mutations = { AnimalStats.mutation[quality.mutation] },
		sizes = { AnimalStats.size[quality.size] },
	}
end

-- Save a hooked species: rolls its quality (unless given), new uid, pity, stats, index.
-- No yields: the caller's commit stays atomic.
function HatchService.commit(data: any, c: any, quality: any?): any
	local q = quality
		or HatchService.rollQuality(
			data,
			-- the pieces already hold the cast grade; Shiny Polish is not one of them
			if c.pieces then AnimalStats.shinyPolish(data.upgrades.polish) else c.shineMult,
			c.super,
			c.prismatic,
			c.pieces
		)
	local animal = {
		species = c.animal.species,
		rarity = c.animal.rarity,
		mutation = q.mutation,
		size = q.size,
		shine = q.shine,
		grade = q.grade,
		at = os.time(),
		bonus = c.bonus, -- paid eggs only
	}
	if c.prismatic then
		animal.shine = "Prismatic"
		q.shine = "Prismatic"
	end
	local climb = oddsClimb(c, animal)
	local odds = climb[#climb]
	local uid = HttpService:GenerateGUID(false)
	data.animals[uid] = animal
	AnimalStats.refreshEggs(data)
	local order = AnimalStats.rarity[animal.rarity].order
	if not c.bonus and not c.event then -- a bought egg or an event catch does not use up (or reset) your pity
		data.pity = Genetics.nextPity(Economy.pity, data.pity, order)
	end
	-- a Christmas Egg animal counts for no quest, achievement, starter help or leaderboard (its rarity outranks Mythic)
	if not AnimalStats.christmasEgg[animal.species] then
		data.stats.hatches += 1
		if odds > (data.stats.bestOdds or 0) then -- LUCKIEST ANIMAL board
			data.stats.bestOdds, data.stats.bestOddsSpecies = odds, animal.species
		end
		if order >= 3 then
			data.stats.rareHatches += 1
		end
		data.stats.epicHatches += if order >= 4 then 1 else 0
		data.stats.legendaryHatches += if order >= 5 then 1 else 0
		data.stats.mythicHatches += if order >= 6 then 1 else 0
		if AnimalStats.isTop(animal.rarity) then -- "Secret or better" quests
			data.stats.secretFinds += 1
		end
		if animal.shine ~= "None" then
			data.stats.shinyFinds += 1
		end
	end
	local christmasDone = false
	if c.event and animal.species ~= Christmas.tree then
		data.christmas.found[animal.species] = true
		local have, total = ChristmasRules.progress(Christmas, data.christmas.found)
		if have == total and not data.christmas.rewarded then
			data.christmas.rewarded = true
			christmasDone = true
		end
	end
	local region = c.egg -- the region of the catch; an event catch never changes its status
	local before = AnimalStats.regionStatus(data, region.id)
	local bonusBefore = AnimalStats.regionBonus(data)
	local new = AnimalStats.recordDiscovery(data, animal)
	local after = AnimalStats.regionStatus(data, region.id)
	local regionAward = nil
	if after ~= before then
		data.stats.regionsCompleted = AnimalStats.regionsCompleted(data)
		local bonus = AnimalStats.regionBonus(data)
		-- optional flat Reach for a region (Aquarium.regionBonus.completeReach / secretReach, m)
		local rb = Aquarium.regionBonus :: any
		local reach = Progress.rewardReach(data, {
			reach = (if before == "none" then rb.completeReach or 0 else 0)
				+ (if after == "secret" then rb.secretReach or 0 else 0),
			gap = rb.gap, -- so it still counts in deep regions
		})
		local unlocked = {}
		for _, egg in Progress.addReach(data, reach) do
			table.insert(unlocked, egg.name)
		end
		regionAward =
			{ egg = region.id, status = after, gain = bonus - bonusBefore, reach = reach, unlocked = unlocked }
	end
	return {
		uid = uid,
		animal = animal,
		oneIn = odds, -- odds at x1 luck (oddsClimb)
		climb = climb, -- the numbers the hatch counts through, the last one is oneIn
		lures = q.lures, -- { { id, mult } } in shown order: the roll behind this quality; nil for a Christmas Egg
		sure = q.sure, -- what that luck made certain, shown in the luck roll
		luck = c.pieces, -- Progress.luckPieces of the species roll; total shown = lures x these
		quality = { shine = q.shine, size = q.size, mutation = q.mutation, grade = q.grade },
		newShine = new,
		newDiscovery = new,
		regionAward = regionAward,
		christmasDone = christmasDone or nil,
	}
end

-- After the client's reveal has played: tell the player about new rewards and announce rare catches.
-- The player places new animals in their aquarium themselves (AquariumService PlaceFish).
function HatchService.finish(player: Player, results: { any }, delay: number)
	task.delay(delay, function()
		if player.Parent ~= Players then
			return
		end
		local data = DataService.get(player)
		if data and #AnimalStats.claimableMilestones(data) > 0 then
			Net.fire(
				player,
				"Notify",
				{ kind = "milestone", text = "🏆 New collection milestone! Claim it in Rewards." }
			)
		end
		for _, res in results do
			local award = res.regionAward
			if award then
				local name = AnimalStats.egg[award.egg].name
				local pct = math.floor(award.gain * 1000 + 0.5) / 10
				local extra = if award.reach > 0 then ` + {NumberFormat.meters(award.reach)} Reach` else ""
				for _, unlocked in award.unlocked do
					extra ..= ` + {unlocked} unlocked`
				end
				Net.fire(player, "Notify", {
					kind = "milestone",
					text = if award.status == "secret"
						then `🌌 {name} {AnimalStats.bonusTier(award.egg)} found! +{pct}% coins forever{extra}`
						else `🌊 {name} complete! +{pct}% coins forever{extra}`,
				})
			end
			if res.christmasDone then
				Net.fire(player, "Notify", {
					kind = "milestone",
					text = `🎄 ALL CHRISTMAS FISH! {Christmas.reward.luck}x Luck and {Christmas.reward.coins}x Gold FOREVER!`,
				})
			end
			local rarity = AnimalStats.rarity[res.animal.rarity]
			local shine = AnimalStats.shine[res.animal.shine]
			-- only the rarest animals of a region announce, by their own chance: deep down the tier alone says little
			local home = AnimalStats.speciesRegion[res.animal.species] -- nil: the Christmas Tree, always news
			local rareHere = if res.christmasEgg
				then 1 / res.oneIn <= ANNOUNCE_SHARE
				else home == nil or home.species[res.animal.species] / 100 <= ANNOUNCE_SHARE
			-- with a lot of Shiny Polish every tenth fish is Prismatic: only the kinds that are still rare are news
			local level = if data then data.upgrades.polish else 0
			local polished = AnimalStats.shinyPolish(level) * AnimalStats.prismaticPolish(level)
			local prismaticNews = shine.indexAs == "Prismatic" and polished / shine.oneIn <= PRISMATIC_NEWS
			if (rarity.announce ~= "none" and rareHere) or prismaticNews then
				-- shortcut: "global" announces only to this server; cross-server needs MessagingService (post-MVP)
				local news = {
					kind = "announce",
					color = shine.color or rarity.color,
					text = if AnimalStats.isTop(res.animal.rarity)
						then `🌌 {res.animal.rarity:upper()}! {player.DisplayName} caught the {AnimalStats.fullName(
							res.animal
						)}!`
						elseif
							res.christmasEgg
						then `{player.DisplayName} hatched a {AnimalStats.name(res.animal)} from a Christmas Egg!`
						else `{player.DisplayName} caught a {res.animal.rarity} {AnimalStats.fullName(res.animal)}!`,
				}
				for _, other in Players:GetPlayers() do
					if other ~= player then -- the catcher already has the result card
						Net.fire(other, "Notify", news)
					end
				end
			end
			-- banner + Visit button for everyone else (client)
			if rarity.order >= 4 and rareHere then
				for _, other in Players:GetPlayers() do
					if other ~= player then
						Net.fire(other, "Announce", {
							userId = player.UserId,
							name = player.DisplayName,
							species = res.animal.species,
							rarity = res.animal.rarity,
							shine = res.animal.shine,
							grade = res.animal.grade,
						})
					end
				end
			end
		end
	end)
end

return HatchService
