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

	test("a new save starts at the current version with 0 m of Reach", function()
		local Template = require("../src/server/Data/Template")
		local out = Migrations.run(Template)
		assert(Template.schemaVersion == Migrations.CURRENT and out and out.reach == 0)
	end)
end
