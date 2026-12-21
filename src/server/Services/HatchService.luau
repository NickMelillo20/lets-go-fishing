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
local Aquarium = require(ReplicatedStorage.Shared.Config.Aquarium)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local DataService = require(script.Parent.DataService)
local Net = require(script.Parent.Parent.Net)

local rng = Random.new()

local function chanceOf(entries: { Genetics.Entry }, id: string): number
	for _, c in Genetics.chances(entries) do
		if c.id == id then
			return c.chance
		end
	end
	return 1
end

-- Odds of this exact rarity + mutation + size + tag at the egg's luck, shown as "1 in X" on the reveal.
local function oneIn(egg: any, luck: number, r: any): number
	local p = chanceOf(Genetics.rarityEntries(Rarities, egg.rarityWeights, luck, nil), r.rarity)
		* chanceOf(Mutations, r.mutation)
		* chanceOf(Sizes, r.size)
		* chanceOf(Grades, r.grade)
	return math.max(1, math.floor(1 / p + 0.5))
end

local HatchService = {}

local function nextNumber(): number
	return rng:NextNumber()
end

-- The egg's own quality roll (variant, size, mutation), made at hatch and hidden until the egg pops.
-- shineMult (Super Lucky Cast) multiplies the shine chances.
-- New players (no Shiny yet) get a sure Shiny by catch Economy.firstShiny.sure,
-- or on their first Super Lucky Cast (sure = true).
function HatchService.rollQuality(
	data: any,
	shineMult: number?,
	sure: boolean?
): { shine: string, size: string, mutation: string, grade: string }
	local newbie = data and data.stats.shinyFinds == 0
	local q = Genetics.rollQuality(Shines, Mutations, Sizes, Grades, shineMult or 1, nextNumber)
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
	floorOrder: number?
): any
	local egg = AnimalStats.egg[eggId]
	local r = Genetics.rollHatch({
		speciesWeights = egg.species,
		speciesRarity = AnimalStats.speciesRarity,
		rarityWeights = egg.rarityWeights,
		rarities = Rarities,
		mutations = Mutations,
		sizes = Sizes,
		luck = luck,
		pityRules = Economy.pity,
		pity = if usePity then data.pity else {},
		minOrder = math.max(floorOrder or 0, if usePity then AnimalStats.hatchMinOrder(data) or 0 else 0),
		nextNumber = nextNumber,
	})
	return {
		animal = { species = r.species, rarity = r.rarity },
		egg = egg,
		luck = luck,
		shineMult = shineMult or 1,
	}
end

-- Save a hooked species: rolls its quality (unless given), new uid, pity, stats, index.
-- No yields: the caller's commit stays atomic.
function HatchService.commit(data: any, c: any, quality: any?): any
	local q = quality or HatchService.rollQuality(data, c.shineMult, c.super)
	local animal = {
		species = c.animal.species,
		rarity = c.animal.rarity,
		mutation = q.mutation,
		size = q.size,
		shine = q.shine,
		grade = q.grade,
		at = os.time(),
	}
	if c.prismatic then -- Prismatic Egg: the variant is certain, so it adds nothing to the "1 in X" shown
		animal.shine = "Prismatic"
		animal.bonus = Economy.prismaticEgg.bonus
		q.shine = "Prismatic"
	end
	local odds = oneIn(c.egg, c.luck, animal)
	local shine = AnimalStats.shine[animal.shine]
	if shine.oneIn > 1 and not c.prismatic then
		odds = math.floor(odds * shine.oneIn / c.shineMult + 0.5)
	end
	local uid = HttpService:GenerateGUID(false)
	data.animals[uid] = animal
	local order = AnimalStats.rarity[animal.rarity].order
	data.pity = Genetics.nextPity(Economy.pity, data.pity, order)
	data.stats.hatches += 1
	if order >= 3 then
		data.stats.rareHatches += 1
	end
	data.stats.epicHatches += if order >= 4 then 1 else 0
	data.stats.legendaryHatches += if order >= 5 then 1 else 0
	data.stats.mythicHatches += if order >= 6 then 1 else 0
	if animal.rarity == "Secret" then
		data.stats.secretFinds += 1
	end
	if animal.shine ~= "None" then
		data.stats.shinyFinds += 1
	end
	local region = AnimalStats.speciesRegion[animal.species]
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
		local reach = (if before == "none" then rb.completeReach or 0 else 0)
			+ (if after == "secret" then rb.secretReach or 0 else 0)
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
		oneIn = odds,
		quality = { shine = q.shine, size = q.size, mutation = q.mutation, grade = q.grade },
		newShine = new,
		newDiscovery = new,
		regionAward = regionAward,
	}
end

-- After the client's reveal has played: tell the player about new rewards and announce rare catches.
-- The player places new animals in their aquarium themselves (ZooService PlaceFish).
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
						then `🌌 {name} Secret found! +{pct}% coins forever{extra}`
						else `🌊 {name} complete! +{pct}% coins forever{extra}`,
				})
			end
			local rarity = AnimalStats.rarity[res.animal.rarity]
			local shine = AnimalStats.shine[res.animal.shine]
			if rarity.announce ~= "none" or shine.indexAs == "Prismatic" then
				-- shortcut: "global" announces only to this server; cross-server needs MessagingService (post-MVP)
				local news = {
					kind = "announce",
					color = shine.color or rarity.color,
					text = if res.animal.rarity == "Secret"
						then `🌌 SECRET! {player.DisplayName} caught the {AnimalStats.fullName(res.animal)}!`
						else `{player.DisplayName} caught a {res.animal.rarity} {AnimalStats.fullName(res.animal)}!`,
				}
				for _, other in Players:GetPlayers() do
					if other ~= player then -- the catcher already has the result card
						Net.fire(other, "Notify", news)
					end
				end
			end
			-- banner + Visit button for everyone else (client)
			if rarity.order >= 4 then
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
