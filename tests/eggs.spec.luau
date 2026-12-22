-- Every animal has an egg of its own that EggKit can draw and that opens cleanly at the seam.
local Christmas = require("../src/shared/Config/Christmas")
local EggKit = require("../src/shared/Visual/Blocks/EggKit")
local EggLooks = require("../src/shared/Config/EggLooks")
local Species = require("../src/shared/Config/Species")

return function(test: (string, () -> ()) -> ())
	test("every animal has an egg look, and every look is of an animal", function()
		local ids = {}
		for _, list in { Species, Christmas.species } do
			for _, s in list do
				ids[s.id] = true
				assert(EggLooks[s.id], `{s.id} has no egg`)
			end
		end
		for id in EggLooks do
			assert(ids[id], `{id} is not an animal`)
		end
	end)

	test("egg looks use known words and real colors", function()
		for id, look in EggLooks do
			for i = 1, #look - 1 do
				assert(string.match(look[i], "^#%x%x%x%x%x%x!?$"), `{id} color {look[i]}`)
			end
			local words = 0
			for word in string.gmatch(look[#look], "%S+") do
				local name, n = string.match(word, "^(%a+):?(%d*)$")
				assert(name and EggKit.known(name), `{id} word {word}`)
				assert(n == "" or tonumber(n) <= #look - 1, `{id} {word}: no such color`)
				words += 1
			end
			assert(words >= 3, `{id} is too plain`)
		end
	end)

	test("eggs stay light and split at the seam", function()
		for id, look in EggLooks do
			local boxes = EggKit.build(look)
			assert(#boxes <= 200, `{id} has {#boxes} boxes`)
			for _, b in boxes do
				local low, high = b.y - b.h / 2, b.y + b.h / 2
				assert(if b.top then low >= EggKit.SEAM - 0.05 else high <= EggKit.SEAM + 0.05, `{id} crosses the seam`)
			end
		end
	end)
end
