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

	test("3 -> 4 parks species no longer in Config/Species; their tank slots, spots and index entries go", function()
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
		assert(out.lost.b.species == "Gone" and out.lost.a == nil, "parked, not deleted")
		assert(#out.pens == 1 and out.pens[1] == "a", "pens")
		assert(out.spots.a and out.spots.b == nil, "spots")
		assert(out.discovered["Clownfish:None"] and out.discovered["Gone:None"] == nil, "index")
		assert(out.stats.discoveries == 1, "discovery count")
		-- a fresh-shaped save with nothing in it still loads
		assert(Migrations.run({ schemaVersion = 3 }, known))
		-- and the load-time prune returns what it parked and dropped
		local data = { animals = { x = { species = "Gone" } }, discovered = { ["Gone:None"] = true } }
		local lostA, lostE = Migrations.pruneSpecies(data, known)
		assert(lostA == 1 and lostE == 1 and next(data.animals) == nil and data.lost.x.species == "Gone")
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

	test("6 -> 7: rarest catch starts empty, other stats kept", function()
		local out = Migrations.run({ schemaVersion = 6, stats = { hatches = 9 } })
		assert(out and out.schemaVersion == Migrations.CURRENT)
		assert(out.stats.bestOdds == 0 and out.stats.bestOddsSpecies == "" and out.stats.hatches == 9)
		local bare = Migrations.run({ schemaVersion = 6 })
		assert(bare and bare.stats.bestOdds == 0)
	end)

	test("7 -> 8: a bought first-hour offer stays bought under its new id", function()
		local out = Migrations.run({ schemaVersion = 7, receipts = { ["offer:luckPack5"] = 5, ["123"] = 9 } })
		assert(out and out.schemaVersion == Migrations.CURRENT)
		assert(out.receipts["offer:superCast5Sale"] == 5 and out.receipts["offer:luckPack5"] == nil)
		assert(out.receipts["123"] == 9)
		local bare = Migrations.run({ schemaVersion = 7 })
		assert(bare and bare.schemaVersion == Migrations.CURRENT and bare.receipts == nil)
	end)

	test("8 -> 9: adds the empty lost list and keeps every animal", function()
		local out = Migrations.run({ schemaVersion = 8, animals = { a = { species = "Clownfish" } }, pens = { "a" } })
		assert(out and out.schemaVersion == Migrations.CURRENT and next(out.lost) == nil)
		assert(out.animals.a.species == "Clownfish" and out.pens[1] == "a")
		local kept = Migrations.run({ schemaVersion = 8, lost = { z = { species = "Gone" } } })
		assert(kept and kept.lost.z.species == "Gone", "an existing lost list is not reset")
	end)

	test("unknown species are parked in lost, with every field, and leave the tank", function()
		local prismatic = { species = "Gone", shine = "Prismatic", bonus = 3, grade = "Godly", at = 5 }
		local data = {
			animals = { a = { species = "Clownfish" }, b = prismatic, c = { species = "Gone" } },
			pens = { "b", "a" },
			spots = { a = { x = 1, z = 2 }, b = { x = 0, z = 0 } },
			lost = {},
		}
		local parked, _, restored = Migrations.pruneSpecies(data, { Clownfish = true })
		assert(parked == 2 and restored == 0)
		assert(data.lost.b == prismatic and data.lost.b.bonus == 3 and data.lost.c, "kept whole")
		assert(data.animals.a and data.animals.b == nil and data.animals.c == nil)
		assert(#data.pens == 1 and data.pens[1] == "a" and data.spots.b == nil and data.spots.a)
	end)

	test("a parked animal comes back into the bag when its species exists again", function()
		local data = {
			animals = { a = { species = "Clownfish" } },
			pens = { "a" },
			spots = { a = { x = 1, z = 2 } },
			lost = { b = { species = "Gone", shine = "Prismatic" }, c = { species = "StillGone" } },
		}
		local parked, _, restored = Migrations.pruneSpecies(data, { Clownfish = true, Gone = true })
		assert(parked == 0 and restored == 1)
		assert(data.animals.b.shine == "Prismatic" and data.lost.b == nil, "restored")
		assert(data.lost.c.species == "StillGone" and data.animals.c == nil, "still unknown: stays parked")
		assert(#data.pens == 1 and data.spots.b == nil, "back in the bag, not in the tank")
		-- a save with no animals table, and a uid that is taken: nothing is overwritten, nothing is dropped
		local bare = { lost = { b = { species = "Gone" } } }
		assert(select(3, Migrations.pruneSpecies(bare, { Gone = true })) == 1 and bare.animals.b)
		local taken = { animals = { b = { species = "Clownfish" } }, lost = { b = { species = "Gone" } } }
		assert(select(3, Migrations.pruneSpecies(taken, { Clownfish = true, Gone = true })) == 0)
		assert(taken.animals.b.species == "Clownfish" and taken.lost.b.species == "Gone")
	end)

	test("park and restore change nothing more on repeat loads, and a round trip loses no animal", function()
		local function count(t)
			local n = 0
			for _ in t do
				n += 1
			end
			return n
		end
		local data = { animals = {}, pens = {}, spots = {}, lost = {} }
		for i = 1, 600 do -- more than the bag limit: restore never drops
			data.animals[`u{i}`] = { species = if i % 2 == 0 then "Gone" else "Clownfish", at = i }
		end
		local now, later = { Clownfish = true }, { Clownfish = true, Gone = true }
		assert(Migrations.pruneSpecies(data, now) == 300)
		for _ = 1, 3 do
			local parked, _, restored = Migrations.pruneSpecies(data, now)
			assert(parked == 0 and restored == 0 and count(data.animals) == 300 and count(data.lost) == 300)
		end
		assert(select(3, Migrations.pruneSpecies(data, later)) == 300)
		for _ = 1, 3 do
			local parked, _, restored = Migrations.pruneSpecies(data, later)
			assert(parked == 0 and restored == 0 and count(data.animals) == 600 and next(data.lost) == nil)
		end
		assert(data.animals.u2.at == 2 and data.animals.u599.at == 599)
	end)

	test("9 -> 10: old Aquarium Ads levels keep at least their bonus", function()
		-- the totals when this migration was written; the gains were raised on 2026-12-22 and are never lower
		-- stylua: ignore
		local totals = { 0.05, 0.1, 0.15, 0.2, 0.25, 0.3, 0.35, 0.4, 0.5, 0.6, 0.75, 1, 1.35, 1.45, 1.5, 1.6, 1.7, 1.9, 2.15, 2.25, 2.5, 2.7, 2.75, 2.9, 3.15, 3.3, 3.35, 3.45, 3.6, 3.75, 3.95, 4, 4.05, 4.1, 4.15, 4.2, 4.25, 4.35, 4.45, 4.5, 4.6, 4.65, 4.75, 4.8, 4.85, 4.9, 5 }
		for level, total in require("../src/shared/Config/Economy").upgrades.income.totals do
			assert(total >= totals[level], `level {level} pays less than before`)
		end
		for old = 0, 100 do
			local out = assert(Migrations.run({ schemaVersion = 9, upgrades = { income = old } }))
			local new = out.upgrades.income
			assert((totals[new] or 0) >= old * 0.05 - 1e-9, `level {old} lost income`)
			assert(new == 0 or (totals[new - 1] or 0) < old * 0.05 - 1e-9, `level {old} got a free level`)
		end
	end)

	test("10 -> 11: Christmas Egg tokens start at 0, nothing else changes", function()
		local animal = { species = "SantaClownfish", bonus = 5 }
		local save = { schemaVersion = 10, prismaticEggs = 3, coins = 7, animals = { a = animal } }
		local out = assert(Migrations.run(save))
		assert(out.schemaVersion == Migrations.CURRENT and out.christmasEggs == 0)
		assert(out.prismaticEggs == 3 and out.coins == 7 and out.animals.a.bonus == 5)
		assert(assert(Migrations.run({ schemaVersion = 10, christmasEggs = 4 })).christmasEggs == 4)
	end)

	test("11 -> 12: only the record on the old odds scale goes", function()
		local save = {
			schemaVersion = 11,
			coins = 7,
			animals = { a = { species = "Clownfish" } },
			stats = { bestOdds = 123456, bestOddsSpecies = "Clownfish", hatches = 9 },
		}
		local out = assert(Migrations.run(save))
		assert(out.stats.bestOdds == 0 and out.stats.bestOddsSpecies == "" and out.stats.hatches == 9)
		assert(out.coins == 7 and out.animals.a.species == "Clownfish" and save.stats.bestOdds == 123456)
		assert(Migrations.run({ schemaVersion = 11 }))
	end)

	test("a new save starts at the current version with 0 m of Reach", function()
		local Template = require("../src/server/Data/Template")
		local out = Migrations.run(Template)
		assert(Template.schemaVersion == Migrations.CURRENT and out and out.reach == 0)
		assert(type(Template.lost) == "table" and next(Template.lost) == nil, "the lost list starts empty")
	end)
end
