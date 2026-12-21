local Migrations = require("../src/server/Data/Migrations")

return function(test)
	test("newer save is refused", function()
		local out, err = Migrations.run({ schemaVersion = Migrations.CURRENT + 1 })
		assert(out == nil and err ~= nil)
	end)

	test("a save with no upgrade path is refused; a current one is deep copied", function()
		local none, err = Migrations.run({ schemaVersion = 0 })
		assert(none == nil and err ~= nil)
		local original = { coins = 5, nested = { a = 1 } }
		local out = Migrations.run(original)
		assert(out and out.schemaVersion == Migrations.CURRENT and out.coins == 5)
		assert(original.schemaVersion == nil and out.nested ~= original.nested, "original untouched")
	end)

	test("1 -> 2 adds the free item timer and keeps the rest", function()
		local out = Migrations.run({ schemaVersion = 1, coins = 7, reach = 300 })
		assert(
			out
				and out.schemaVersion == Migrations.CURRENT
				and out.pickupAt == 0
				and out.coins == 7
				and out.reach == 300
		)
	end)

	test("2 -> 3 moves tags out of shine and renames Colossal", function()
		local out = Migrations.run({
			schemaVersion = 2,
			animals = {
				a = { shine = "Great", size = "Colossal" },
				b = { shine = "Shiny", size = "Huge" },
				c = { shine = "None", size = "Normal" },
			},
		})
		local a, b, c = out.animals.a, out.animals.b, out.animals.c
		assert(a.grade == "Great" and a.shine == "None" and a.size == "Gigantic")
		assert(b.grade == "Good" and b.shine == "Shiny" and b.size == "Huge")
		assert(c.grade == "Good" and c.shine == "None")
	end)

	test("3 -> 4 drops species no longer in Config/Species, their tank slots, spots and index entries", function()
		local known = { Clownfish = true }
		local out = Migrations.run({
			schemaVersion = 3,
			animals = { a = { species = "Clownfish" }, b = { species = "Gone" } },
			pens = { "a", "b" },
			spots = { a = { x = 1, z = 2 }, b = { x = 0, z = 0 } },
			discovered = { ["Clownfish:None"] = true, ["Gone:None"] = true, ["Gone:Shiny"] = true },
			stats = { discoveries = 3 },
		}, known)
		assert(out and out.schemaVersion == Migrations.CURRENT)
		assert(out.animals.a and out.animals.b == nil, "animals")
		assert(#out.pens == 1 and out.pens[1] == "a", "pens")
		assert(out.spots.a and out.spots.b == nil, "spots")
		assert(out.discovered["Clownfish:None"] and out.discovered["Gone:None"] == nil, "index")
		assert(out.stats.discoveries == 1, "discovery count")
		-- a fresh-shaped save with nothing in it still loads
		assert(Migrations.run({ schemaVersion = 3 }, known))
		-- and the load-time prune returns what it dropped
		local data = { animals = { x = { species = "Gone" } }, discovered = { ["Gone:None"] = true } }
		local lostA, lostE = Migrations.pruneSpecies(data, known)
		assert(lostA == 1 and lostE == 1 and next(data.animals) == nil)
	end)

	test("4 -> 5 starts the equipped rod on the newest owned rod", function()
		local out = Migrations.run({ schemaVersion = 4, upgrades = { rod = 2 } }, {})
		assert(out and out.schemaVersion == Migrations.CURRENT and out.rodEquipped == 3, "owned rod + 1")
		local bare = Migrations.run({ schemaVersion = 4 }, {})
		assert(bare and bare.rodEquipped == 1, "no upgrades -> first rod")
	end)

	test("every species and region in Config loads through the prune untouched", function()
		local Species = require("../src/shared/Config/Species")
		local known, animals, discovered = {}, {}, {}
		for i, s in Species do
			known[s.id] = s
			animals[tostring(i)] = { species = s.id }
			discovered[`{s.id}:None`] = true
		end
		local lostA, lostE = Migrations.pruneSpecies({ animals = animals, discovered = discovered }, known)
		assert(lostA == 0 and lostE == 0)
	end)

	test("4 -> 5: the equipped rod starts on the newest owned rod", function()
		local out = Migrations.run({ schemaVersion = 4, upgrades = { rod = 6 } })
		assert(out and out.rodEquipped == 7)
		local bare = Migrations.run({ schemaVersion = 4 })
		assert(bare and bare.rodEquipped == 1)
	end)

	test("5 -> 6: Prismatic Egg tokens start at 0", function()
		local out = Migrations.run({ schemaVersion = 5 })
		assert(out and out.schemaVersion == Migrations.CURRENT and out.prismaticEggs == 0)
	end)

	test("a new save starts at the current version with 0 m of Reach", function()
		local Template = require("../src/server/Data/Template")
		local out = Migrations.run(Template)
		assert(Template.schemaVersion == Migrations.CURRENT and out and out.reach == 0)
	end)
end
