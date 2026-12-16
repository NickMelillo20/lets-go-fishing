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
		assert(out.animals.u1.species == "Pig" and out.animals.u1.head == nil)
		assert(out.index.Pig == true)
		assert(
			out.upgrades.pens == 2 and out.upgrades.income == 4 and out.upgrades.rod == 0 and out.upgrades.net == nil
		)
		assert(out.stats.hatches == 7 and out.stats.coinsEarned == 99 and out.stats.casts == 0)
		assert(out.reach == 20 and out.schemaVersion == 5)
	end)

	test("2 -> 3: line level becomes reach, Rod Luck becomes a rod", function()
		local out = Migrations.run({
			schemaVersion = 2,
			upgrades = { line = 2, rodLuck = 9, reel = 1, pens = 3, income = 4 },
		})
		assert(out and math.abs(out.reach - 31.25) < 1e-9)
		assert(out.upgrades.rod == 2 and out.upgrades.reel == 1 and out.upgrades.line == nil)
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

	test("4 -> 5: shiny index keeps each species' best shine", function()
		local out = Migrations.run({
			schemaVersion = 4,
			animals = {
				a = { species = "Cow", shine = "Shiny" },
				b = { species = "Cow", shine = "Prismatic" },
				c = { species = "Cow", shine = "Shiny" },
				d = { species = "Pig", shine = "None" },
			},
		})
		assert(out and out.shinyIndex.Cow == "Prismatic" and out.shinyIndex.Pig == nil)
		assert(out.milestones == 0 and out.schemaVersion == 5)
	end)
end
