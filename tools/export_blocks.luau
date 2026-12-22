-- Run: lune run tools/export_blocks.luau <out.json> [Regions01to04 | ... | Christmas | Hooks]
-- Block models (Visual/Blocks) as JSON for tools/blender/block_sheet.py; prints each model's box count and size.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Kit = require("../src/shared/Visual/Blocks/Kit")
local GROUPS = {
	Regions01to04 = require("../src/shared/Visual/Blocks/Regions01to04"),
	Regions05to08 = require("../src/shared/Visual/Blocks/Regions05to08"),
	Regions09to12 = require("../src/shared/Visual/Blocks/Regions09to12"),
	Regions13to16 = require("../src/shared/Visual/Blocks/Regions13to16"),
	Regions17to20 = require("../src/shared/Visual/Blocks/Regions17to20"),
	Christmas = require("../src/shared/Visual/Blocks/Christmas"),
	Hooks = require("../src/shared/Visual/Blocks/Hooks"),
}

local list = {}
for name, group in GROUPS do
	if process.args[2] == nil or process.args[2] == name then
		for id, model in group(Kit) do
			local boxes = Kit.build(model)
			local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
			for _, b in boxes do -- rotation ignored: close enough for a size check
				for i, axis in { { b.x, b.w }, { b.y, b.h }, { b.z, b.l } } do
					lo[i] = math.min(lo[i], axis[1] - axis[2] / 2)
					hi[i] = math.max(hi[i], axis[1] + axis[2] / 2)
				end
			end
			local w, h, l = hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3]
			table.insert(list, { id = id, boxes = boxes })
			print(string.format("%s boxes=%d w=%.1f h=%.1f l=%.1f low=%.1f", id, #boxes, w, h, l, lo[2]))
		end
	end
end
table.sort(list, function(a, b)
	return a.id < b.id
end)
fs.writeFile(process.args[1], serde.encode("json", list))
