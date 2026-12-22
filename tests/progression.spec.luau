-- Rods, catch Reach, gap rewards and the paid egg on the real AnimalStats, Progress and HatchService (tests/game.luau).
local Template = require("../src/server/Data/Template")
local game = require("./game")

return function(test)
	local AnimalStats = game.load("src/shared/Game/AnimalStats")
	local Progress = game.load("src/shared/Game/Progress")
	local HatchService = game.load("src/server/Services/HatchService")
	local Eggs = game.load("src/shared/Config/Eggs")
	local Economy = game.load("src/shared/Config/Economy")
	local Quests = game.load("src/shared/Config/Quests")
	local Rarities = game.load("src/shared/Config/Rarities")
	local Aquarium = game.load("src/shared/Config/Aquarium")
	local Genetics = game.load("src/shared/Util/Genetics")

	local function player(reach: number, rod: number): any
		local data = game.copy(Template)
		data.reach, data.upgrades.rod, data.rodEquipped = reach, rod - 1, rod
		return data
	end
	local function near(a: number, b: number): boolean
		return math.abs(a / b - 1) < 1e-9
	end

	test("rods: pond Reach, luck and catch Reach drop x0.75 per rod behind, never under x0.2", function()
		assert(Economy.rodStep == 0.75 and Economy.rodFloor == 0.2)
		for i, egg in Eggs do
			local match = 1 -- the newest rod made for this region
			for n, rod in Economy.rods do
				match = if rod.region <= i then n else match
			end
			local common
			for _, r in Rarities do
				common = common or (if (egg.rarityWeights[r.id] or 0) > 0 then r.id else nil)
			end
			local function rates(rod: number): { number }
				local data = player(egg.minDepth, rod)
				return {
					AnimalStats.trainRate(data),
					AnimalStats.castLuck(data, egg.minDepth),
					AnimalStats.catchReach(data, egg.id, common),
				}
			end
			local full = rates(match)
			for rod = 1, #Economy.rods do
				local want = math.max(0.2, 0.75 ^ math.max(0, match - rod))
				for k, rate in rates(rod) do
					assert(near(rate / full[k], want), `{egg.id} rod {rod}, rate {k}: x{rate / full[k]}, not x{want}`)
				end
			end
		end
	end)

	test("catch Reach: a rarer fish pays more, and even maxed one catch pays at most 5% of the region", function()
		for i, egg in Eggs do
			local data = player(egg.minDepth, #Economy.rods)
			data.upgrades.reel = Economy.upgrades.reel.maxLevel
			data.upgrades.plants = #Aquarium.plants - 1
			data.boosts.reach, data.boosts.reach3 = 100, 100
			local gap = if Eggs[i + 1] then Eggs[i + 1].minDepth - egg.minDepth else egg.minDepth
			local last = 0
			for _, r in Rarities do
				if (egg.rarityWeights[r.id] or 0) > 0 then
					-- as FishingService.onPick: x the 2x Reach pass x the timed boost
					local reach = AnimalStats.catchReach(data, egg.id, r.id) * 2 * Progress.boostMult(data, "reach", 0)
					assert(reach > last, `{egg.id}: {r.id} pays no more than the tier below`)
					last = reach
				end
			end
			assert(last <= gap * 0.05, `{egg.id}: one maxed catch pays {last / gap * 100}% of the region`)
		end
	end)

	test(
		"gap rewards: a share of the way to the next region, at least the flat Reach, never past a whole region",
		function()
			assert(Progress.rewardReach(player(0, 1), { reach = 100 }) == 100, "flat Reach stays flat")
			assert(Progress.rewardReach(player(0, 1), { boost = { luck = 60 } }) == 0)
			assert(Progress.rewardReach(player(2500, 1), { reach = 100, gap = 0.1 }) == 750)
			assert(Progress.rewardReach(player(0, 1), { reach = 100, gap = 0.1 }) == 100, "at least the flat Reach")
			for _, list in { Quests.daily, Quests.weekly } do
				for _, q in list do
					if q.gap then
						for i = 1, #Eggs - 1 do -- worst case: claimed just before the next region opens
							local data = player(Eggs[i + 1].minDepth - 1, 1)
							local opened = Progress.addReach(data, Progress.rewardReach(data, q))
							assert(#opened <= 1, `{q.id} in {Eggs[i].id}: opens {#opened} regions at once`)
						end
					end
				end
			end
		end
	)

	test("prismatic egg: the odds on the shop card are the odds the server rolls", function()
		for i, egg in Eggs do
			local data = player(egg.minDepth, 1)
			local _, entries = Progress.prismaticEggEntries(data, 3)
			local counts, n = {}, 1000
			for k = 0, n - 1 do
				game.random = (k + 0.5) / n
				local rarity = HatchService.prismaticCandidate(data, 3).animal.rarity
				counts[rarity] = (counts[rarity] or 0) + 1
			end
			for _, c in Genetics.chances(entries) do
				local rolled = (counts[c.id] or 0) / n
				assert(math.abs(rolled - c.chance) <= 1.01 / n, `region {i} {c.id}: shown {c.chance}, rolled {rolled}`)
				counts[c.id] = nil
			end
			assert(next(counts) == nil, `region {i}: rolled a tier the card does not show`)
		end
	end)
end
