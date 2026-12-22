-- Christmas block models plus the Christmas Egg as JSON for xmas_thumbs.py.
-- Run: lune run tools/blender/xmas_dump.luau out/xmas_thumbs/models.json
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Kit = require("../../src/shared/Visual/Blocks/Kit")
local models = {}
for id, model in require("../../src/shared/Visual/Blocks/Christmas")(Kit) do
	models[id] = Kit.build(model)
end
-- The egg module needs `script`, so only its draw() is taken from the source.
local source = fs.readFile("src/shared/Visual/ChristmasEgg.luau")
local from = assert(source:find("local box, pair", 1, true), "egg source changed")
local to = assert(source:find("local ChristmasEgg = {}", 1, true), "egg source changed")
local chunk = "local Kit = ...\n" .. source:sub(from, to - 1) .. "\nreturn draw"
models.ChristmasEgg = Kit.build(luau.load(chunk)(Kit))
fs.writeFile(process.args[1], serde.encode("json", models))
local n = 0
for _ in models do
	n += 1
end
print(n, "models")
