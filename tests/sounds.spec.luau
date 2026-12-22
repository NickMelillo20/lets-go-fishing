local fs = require("@lune/fs")
local Sounds = require("../src/shared/Config/Sounds")

return function(test)
	test("every sound has a file, an id slot and a built-in stand-in", function()
		for name, def in Sounds.list do
			assert(fs.isFile(`assets/sounds/{name}.wav`), `{name}: no file`)
			assert(Sounds.ids[name], `{name}: no id slot`)
			assert(Sounds.builtIn[def.like], `{name}: no stand-in "{def.like}"`)
			assert(def.group == "UI" or def.group == "Catch" or def.group == "Reward", name)
		end
		for name in Sounds.ids do
			assert(Sounds.list[name], `id for unknown sound {name}`)
		end
	end)

	test("every Sfx.play in the client names a real sound", function()
		for _, file in fs.readDir("src/client") do
			for name in fs.readFile(`src/client/{file}`):gmatch('Sfx%.play%("([%w_]+)"') do
				assert(Sounds.list[name] or Sounds.builtIn[name], `{file}: unknown sound "{name}"`)
			end
		end
	end)
end
