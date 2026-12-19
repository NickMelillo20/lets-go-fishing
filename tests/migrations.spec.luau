local Migrations = require("../src/server/Data/Migrations")

return function(test)
	test("newer save is refused", function()
		local out, err = Migrations.run({ schemaVersion = Migrations.CURRENT + 1 })
		assert(out == nil and err ~= nil)
	end)

	test("missing version treated as 1; original untouched", function()
		local original = { coins = 5, nested = { a = 1 } }
		local out = Migrations.run(original)
		assert(out and out.schemaVersion == Migrations.CURRENT)
		assert(original.schemaVersion == nil)
		assert(out.nested ~= original.nested, "must be a deep copy")
	end)

	test("1 -> 2 converts splice saves", function()
		local out = Migrations.run({
			schemaVersion = 1,
			coins = 10,
			dna = { x = { species = "Cow", stars = 2 } },
			animals = {
				u1 = {
					head = "Pig",
					body = "Cow",
					legs = "Chicken",
					rarity = "Rare",
					mutation = "None",
					size = "Normal",
					at = 1,
				},
			},
			upgrades = { net = 3, pens = 2, podSpeed = 1, income = 4 },
			stats = { captures = 5, splices = 7, coinsEarned = 99 },
		})
		assert(out and out.dna == nil and out.coins == 10)
		assert(out.animals.u1.species == "Pufferfish" and out.animals.u1.head == nil)
		assert(out.discovered["Pufferfish:None"] == true and out.index == nil)
		assert(
			out.upgrades.pens == 2 and out.upgrades.income == 4 and out.upgrades.rod == 0 and out.upgrades.net == nil
		)
		assert(out.stats.hatches == 7 and out.stats.coinsEarned == 99 and out.stats.casts == 0)
		assert(out.reach == 5 and out.schemaVersion == Migrations.CURRENT)
	end)

	test("2 -> 3: line level becomes reach, Rod Luck becomes a rod", function()
		local out = Migrations.run({
			schemaVersion = 2,
			upgrades = { line = 10, rodLuck = 9, reel = 1, pens = 3, income = 4 },
		})
		assert(out and math.abs(out.reach - 5 * 1.25 ^ 10) < 1e-6) -- halved by step 10, doubled by step 11, /4 by step 12
		assert(out.upgrades.rod == 2 and out.upgrades.reel == 1 and out.upgrades.line == nil)
	end)

	test("10 -> 12: Reach and deepest cast keep their region when the depths change", function()
		for old, new in { [20] = 5, [1000] = 250, [6000] = 375, [15000000] = 25000, [50000000] = 50000, [9e9] = 100000 } do
			local out = Migrations.run({
				schemaVersion = 10,
				reach = old,
				stats = { bestDepth = old },
				boosts = { luck = 5, coins = 0 },
			})
			assert(out and math.abs(out.reach - new) < 1e-6, `{old} -> {out and out.reach}`)
			assert(old == 20 or out.stats.bestDepth == out.reach)
			assert(out.boosts.reach == 0 and out.boosts.luck == 5)
		end
	end)

	test("3 -> 4: animals get a shine; boosts, quests, daily added", function()
		local out = Migrations.run({
			schemaVersion = 3,
			animals = { a = { species = "x", rarity = "Common" } },
			stats = { casts = 5 },
		})
		assert(out and out.animals.a.shine == "None")
		assert(out.boosts.luck == 0 and out.quests.day == 0 and out.daily.streak == 0)
		assert(out.stats.casts == 5 and out.stats.rareHatches == 0 and out.stats.trainSeconds == 0)
		assert(out.stats.playSeconds == 0)
	end)

	test("4 -> 6: owned shines become index entries", function()
		local out = Migrations.run({
			schemaVersion = 4,
			animals = {
				a = { species = "Cow", shine = "Shiny" },
				b = { species = "Cow", shine = "Prismatic" },
				c = { species = "Cow", shine = "Shiny" },
				d = { species = "Pig", shine = "None" },
			},
		})
		assert(out and out.shinyIndex == nil and out.schemaVersion == Migrations.CURRENT)
		assert(out.discovered["Clownfish:Shiny"] and out.discovered["Clownfish:Prismatic"])
		assert(out.discovered["Pufferfish:None"] and not out.discovered["Pufferfish:Shiny"])
		assert(out.animals.a.species == "Clownfish")
	end)

	test("5 -> 6: hybrids become ocean animals, index becomes discoveries, nothing lost", function()
		local out = Migrations.run({
			schemaVersion = 5,
			coins = 1234,
			animals = {
				a = { species = "Neptunio", rarity = "Secret", shine = "None" },
				b = { species = "Cow", rarity = "Common", shine = "Shiny" },
			},
			pens = { "a" },
			eggs = { e = { egg = "ReefEgg", luck = 1, depth = 5, at = 1 } },
			index = { Cow = true, Pig = true },
			shinyIndex = { Cow = "Shiny" },
			milestones = 2,
			upgrades = { rod = 1, reel = 0, pens = 3, income = 0 },
			stats = { hatches = 12, coinsEarned = 50 },
			settings = { music = 0.5 },
		})
		assert(out and out.schemaVersion == Migrations.CURRENT and out.coins == 1234)
		assert(out.animals.a.species == "CelestialLeviathan" and out.animals.b.species == "Clownfish")
		assert(out.pens[1] == "a" and out.eggs.e.egg == "SapphireReef")
		assert(out.discovered["Clownfish:None"] and out.discovered["Pufferfish:None"])
		assert(out.discovered["Clownfish:Shiny"] and out.discovered["CelestialLeviathan:None"])
		assert(out.index == nil and out.shinyIndex == nil and next(out.milestones) == nil)
		assert(out.stats.discoveries == 4 and out.stats.shinyFinds == 1 and out.stats.secretFinds == 1)
		assert(out.stats.capacityUpgrades == 3 and out.settings.screenShake == true)
		assert(out.weekly.week == 0 and next(out.achievements) == nil)
	end)

	test("migration is idempotent on a current save", function()
		local once = Migrations.run({ schemaVersion = 5, animals = {}, index = {}, stats = {} })
		local twice = Migrations.run(once)
		assert(twice and twice.schemaVersion == Migrations.CURRENT)
	end)

	test("6 -> 7 adds aquarium upgrades and counts completed regions", function()
		local discovered = { ["CelestialLeviathan:Shiny"] = true, ["Garibaldi:None"] = true }
		for _, id in { "BlueTang", "Clownfish", "GoldenMantaRay", "Lionfish", "Pufferfish", "ReefShark", "Seahorse" } do
			discovered[`{id}:None`] = true
		end
		local out = Migrations.run({
			schemaVersion = 6,
			discovered = discovered,
			upgrades = { rod = 2, reel = 0, pens = 1, income = 3 },
			animals = { a = { rarity = "Legendary" }, b = { rarity = "Common" }, c = { rarity = "Secret" } },
			stats = { hatches = 3 },
		})
		assert(out and out.schemaVersion == Migrations.CURRENT)
		assert(out.upgrades.water == 0 and out.upgrades.plants == 0 and out.upgrades.rod == 2)
		assert(out.stats.regionsCompleted == 1 and out.stats.aquariumUpgrades == 0)
		assert(out.stats.epicHatches == 2 and out.stats.legendaryHatches == 2 and out.stats.mythicHatches == 1)
	end)

	test("7 -> 8 adds settings.region and keeps other settings", function()
		local out = Migrations.run({ schemaVersion = 7, settings = { music = 0.2 } })
		assert(out and out.schemaVersion == Migrations.CURRENT)
		assert(out.settings.region == "" and out.settings.music == 0.2)
		local kept = Migrations.run({ schemaVersion = 7, settings = { region = "CoralCove" } })
		assert(kept and kept.settings.region == "CoralCove")
	end)

	test("8 -> 9 adds an empty playtime record", function()
		local out = Migrations.run({ schemaVersion = 8, coins = 5 })
		assert(out and out.schemaVersion == Migrations.CURRENT and out.coins == 5)
		assert(out.playtime.day == 0 and out.playtime.seconds == 0 and next(out.playtime.claimed) == nil)
	end)

	test("9 -> 10 adds zero Super Lucky Casts", function()
		local out = Migrations.run({ schemaVersion = 9, coins = 5 })
		assert(out and out.schemaVersion == Migrations.CURRENT and out.superCasts == 0)
	end)

	test("11 -> 12 adds the 3x Reach timer and keeps running boosts", function()
		local out = Migrations.run({ schemaVersion = 11, boosts = { luck = 7, coins = 0, reach = 9 } })
		assert(out and out.schemaVersion == Migrations.CURRENT)
		assert(out.boosts.reach3 == 0 and out.boosts.luck == 7 and out.boosts.reach == 9)
	end)

	test("11 -> 12 keeps the region and the rod, and caps the slots", function()
		for _, level in { 0, 7, 16 } do
			local out =
				Migrations.run({ schemaVersion = 11, reach = 28000, upgrades = { rod = level, pens = 20, reel = 3 } })
			assert(out and out.reach == 25000 and out.upgrades.rod == level, `rod {level}`)
			assert(out.upgrades.pens == 11 and out.upgrades.reel == 3 and out.upgrades.train == 0)
		end
	end)

	test("a new save starts at the current version with 0 m of Reach", function()
		local Template = require("../src/server/Data/Template")
		local out = Migrations.run(Template)
		assert(Template.schemaVersion == Migrations.CURRENT and out and out.reach == 0)
	end)
end
