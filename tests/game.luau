-- The real src/shared/Game and server modules, loaded in Lune with their Roblox parts (script paths, services, Net,
-- saves) replaced.
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local uids = 0
local game = { random = 0 } -- random: what the server's Random.new() rolls
local services = {
	HttpService = {
		GenerateGUID = function()
			uids += 1
			return `uid{uids}`
		end,
	},
	Players = {},
}

local loaded: { [string]: any } = {}
function game.load(path: string): any
	if loaded[path] == nil then
		if path == "src/server/Net" or path == "src/server/Services/DataService" then
			loaded[path] = {}
		else
			local function node(at: string): any
				return setmetatable({ path = at }, {
					__index = function(_, key)
						return node(
							if key == "Parent" then string.match(at, "^(.*)/[^/]+$") :: string else `{at}/{key}`
						)
					end,
				})
			end
			loaded[path] = luau.load(luau.compile(fs.readFile(`{path}.luau`)), {
				debugName = path,
				environment = {
					script = node(path),
					require = function(target: any)
						return game.load(target.path)
					end,
					game = {
						GetService = function(_, name: string)
							return if name == "ReplicatedStorage"
								then { Shared = node("src/shared") }
								else services[name]
						end,
					},
					Random = {
						new = function()
							return {
								NextNumber = function()
									return game.random
								end,
							}
						end,
					},
				} :: any,
			})()
		end
	end
	return loaded[path]
end

function game.copy(t: any): any
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in t do
		out[k] = game.copy(v)
	end
	return out
end

return game
