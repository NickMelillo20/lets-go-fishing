--!strict
-- Hatching. All rolls happen here; the client only gets results and plays the animation.
-- Casts hatch their egg at once (FishingService -> HatchService.roll). Eggs left in old saves
-- hatch from the Eggs panel, highest luck first. Animals are saved immediately and placed in
-- pens when the client's reveal ends.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Genetics = require(ReplicatedStorage.Shared.Util.Genetics)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Sizes = require(ReplicatedStorage.Shared.Config.Sizes)
local Shines = require(ReplicatedStorage.Shared.Config.Shines)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Analytics = require(script.Parent.Parent.Analytics)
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

-- Odds of this exact rarity + mutation + size at the egg's luck, shown as "1 in X" on the reveal.
local function oneIn(egg: any, luck: number, r: any): number
	local p = chanceOf(Genetics.rarityEntries(Rarities, egg.rarityWeights, luck, nil), r.rarity)
		* chanceOf(Mutations, r.mutation)
		* chanceOf(Sizes, r.size)
	return math.max(1, math.floor(1 / p + 0.5))
end
local busyUntil: { [Player]: number } = {}

local HatchService = {}

local function nextNumber(): number
	return rng:NextNumber()
end

-- The egg's own quality roll (variant, size, mutation), made at hatch and hidden until the egg pops.
-- shineMult (cast timing) multiplies the shine chances.
-- New players (no Shiny yet) get a big shine boost and a sure Shiny by catch Economy.firstShiny.sure,
-- or on their first Super Lucky Cast (sure = true).
function HatchService.rollQuality(
	data: any,
	shineMult: number?,
	sure: boolean?
): { shine: string, size: string, mutation: string }
	local first = Economy.firstShiny
	local newbie = data and data.stats.shinyFinds == 0
	local mult = (shineMult or 1) * (if newbie then first.boost else 1)
	local q = Genetics.rollQuality(Shines, Mutations, Sizes, mult, nextNumber)
	if newbie and q.shine == "None" and (sure or data.stats.hatches + 1 >= first.sure) then
		q.shine = "Shiny"
	end
	return q
end

-- Roll one swimmer's SPECIES (and so rarity) without saving it (the dive shows several; only the
-- hooked one is kept, via commit). usePity: this candidate honours pity / first-catch floors.
-- Quality is not rolled here: commit rolls it fresh, so seeing a swimmer tells nothing about its variant.
function HatchService.candidate(data: any, eggId: string, luck: number, shineMult: number?, usePity: boolean?): any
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
		minOrder = if usePity then AnimalStats.hatchMinOrder(data) else nil,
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
		at = os.time(),
		locked = false,
		favorite = false,
	}
	local odds = oneIn(c.egg, c.luck, animal)
	local shine = AnimalStats.shine[animal.shine]
	if shine.oneIn > 1 then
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
		regionAward = { egg = region.id, status = after, gain = bonus - bonusBefore }
	end
	return {
		uid = uid,
		animal = animal,
		oneIn = odds,
		quality = { shine = q.shine, size = q.size, mutation = q.mutation },
		newShine = new,
		newDiscovery = new,
		regionAward = regionAward,
	}
end

-- Roll and save in one step (eggs left in old saves).
function HatchService.roll(data: any, eggId: string, luck: number, shineMult: number?): any
	return HatchService.commit(data, HatchService.candidate(data, eggId, luck, shineMult, true))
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
				Net.fire(player, "Notify", {
					kind = "milestone",
					text = if award.status == "secret"
						then `🌌 {name} Secret found! +{pct}% coins forever`
						else `🌊 {name} complete! +{pct}% coins forever`,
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
						})
					end
				end
			end
		end
	end)
end

-- Hatching eggs still in the bag (saves from before casts hatched instantly).
local function onHatch(player: Player, eggId: string, count: number)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	if busyUntil[player] and os.clock() < busyUntil[player] then
		return
	end

	local uids = {}
	for uid, e in data.eggs do
		if e.egg == eggId then
			table.insert(uids, uid)
		end
	end
	if #uids == 0 then
		return
	end
	table.sort(uids, function(a, b)
		return data.eggs[a].luck > data.eggs[b].luck
	end)

	local firstHatch = data.stats.hatches == 0
	local results = {}
	for i = 1, math.min(count, #uids) do
		local eggUid = uids[i]
		table.insert(results, HatchService.roll(data, eggId, data.eggs[eggUid].luck))
		data.eggs[eggUid] = nil
	end
	DataService.markDirty(player)

	local hatch = Economy.hatchSeconds
	-- one egg plays the HatchStage timeline; a batch runs 0.7 + 0.45 * qRank s longer for its best quality (Reveal)
	local qRank = 0
	for _, r in results do
		qRank = math.max(qRank, AnimalStats.shineRank(r.quality.shine))
	end
	local reveal = hatch + 0.7 + 0.45 * qRank
	if #results == 1 then
		local a = results[1].animal
		reveal = Progress.revealSeconds(qRank, a.size ~= "Normal" or a.mutation ~= "None")
	end
	busyUntil[player] = os.clock() + reveal
	Net.fire(player, "HatchResult", results, hatch, eggId)
	HatchService.finish(player, results, reveal)
	if firstHatch then
		Analytics.onboarding(player, 3, "FirstHatch")
	end
end

function HatchService.start()
	Net.on("HatchRequest", 3, function(eggId, count)
		return type(eggId) == "string"
			and AnimalStats.egg[eggId] ~= nil
			and type(count) == "number"
			and count == math.floor(count)
			and count >= 1
			and count <= Economy.fishing.hatchBatch
	end, onHatch)
	Players.PlayerRemoving:Connect(function(player)
		busyUntil[player] = nil
	end)
end

return HatchService
