--!strict
-- Hatching. All rolls happen here; the client only gets results and plays the animation.
-- Casts hatch their egg at once (FishingService -> HatchService.roll). Eggs left in old saves
-- hatch from the Eggs panel, highest luck first. Animals are saved immediately and placed in
-- pens when the client's reveal ends.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Genetics = require(ReplicatedStorage.Shared.Util.Genetics)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Sizes = require(ReplicatedStorage.Shared.Config.Sizes)
local Shines = require(ReplicatedStorage.Shared.Config.Shines)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Analytics = require(script.Parent.Parent.Analytics)
local DataService = require(script.Parent.DataService)
local ZooService = require(script.Parent.ZooService)
local Net = require(script.Parent.Parent.Net)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)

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

-- Rarest shine whose 1-in-(oneIn / mult) roll hits.
local function rollShine(mult: number): string
	for _, s in Shines do
		if s.oneIn <= 1 or rng:NextNumber() < mult / s.oneIn then
			return s.id
		end
	end
	return "None"
end

-- Roll one animal from an egg and save it. No yields: the caller's commit stays atomic.
-- shineMult (cast timing) multiplies the shine chances.
function HatchService.roll(data: any, eggId: string, luck: number, shineMult: number?): any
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
		pity = data.pity,
		minOrder = AnimalStats.hatchMinOrder(data),
		nextNumber = function()
			return rng:NextNumber()
		end,
	})
	local animal = {
		species = r.species,
		rarity = r.rarity,
		mutation = r.mutation,
		size = r.size,
		shine = rollShine(shineMult or 1),
		at = os.time(),
		locked = false,
		favorite = false,
	}
	local uid = HttpService:GenerateGUID(false)
	data.animals[uid] = animal
	data.pity = r.pity
	data.stats.hatches += 1
	if AnimalStats.rarity[r.rarity].order >= 3 then
		data.stats.rareHatches += 1
	end
	data.index[r.species] = true
	local newShine = AnimalStats.recordShine(data, animal)
	local odds = oneIn(egg, luck, r)
	local shine = AnimalStats.shine[animal.shine]
	if shine.oneIn > 1 then
		odds = math.floor(odds * shine.oneIn / (shineMult or 1) + 0.5)
	end
	return { uid = uid, animal = animal, oneIn = odds, newShine = newShine }
end

-- Pays every fish milestone reached (stats.hatches) but not yet claimed.
local function claimMilestones(player: Player)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	while data.stats.hatches >= AnimalStats.milestoneAt(data.milestones + 1) do
		local k = data.milestones + 1
		local coins = AnimalStats.milestoneCoins(k)
		ZooService.accrue(player)
		data.milestones = k
		data.coins += coins
		DataService.markDirty(player)
		Net.fire(player, "Notify", {
			kind = "milestone",
			text = `🏆 {AnimalStats.milestoneAt(k)} FISH! +{NumberFormat.short(coins)} coins, +{math.floor(
				Economy.milestones.luckEach * 100 + 0.5
			)}% luck forever`,
		})
	end
end

-- After the client's reveal has played: pay milestones and announce rare ones. The player places
-- new fish in their aquarium themselves (ZooService PlaceFish).
function HatchService.finish(player: Player, results: { any }, delay: number)
	task.delay(delay, function()
		if player.Parent ~= Players then
			return
		end
		claimMilestones(player)
		for _, res in results do
			local rarity = AnimalStats.rarity[res.animal.rarity]
			local shine = AnimalStats.shine[res.animal.shine]
			if rarity.announce ~= "none" or shine.id == "Prismatic" then
				-- shortcut: "global" announces only to this server; cross-server needs MessagingService (post-MVP)
				Net.fireAll("Notify", {
					kind = "announce",
					color = shine.color or rarity.color,
					text = `{player.DisplayName} hatched a {res.animal.rarity} {AnimalStats.fullName(res.animal)}!`,
				})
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
	busyUntil[player] = os.clock() + hatch
	Net.fire(player, "HatchResult", results, hatch, eggId)
	HatchService.finish(player, results, hatch)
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
