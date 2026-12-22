-- Run: lune run tools/export_eggs.luau <out.json>
-- Every egg (Config/EggLooks) as JSON for tools/blender/block_sheet.py; prints box counts.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local EggKit = require("../src/shared/Visual/Blocks/EggKit")
local EggLooks = require("../src/shared/Config/EggLooks")

local list = {}
local total, most = 0, 0
for id, look in EggLooks do
	local boxes = {}
	for _, b in EggKit.build(look) do
		table.insert(boxes, {
			name = if b.glow then "Glow" else "Body",
			color = b.color,
			x = b.x,
			y = b.y,
			z = b.z,
			w = b.w,
			h = b.h,
			l = b.l,
			rx = 0,
			ry = 0,
			rz = 0,
		})
	end
	total += #boxes
	most = math.max(most, #boxes)
	table.insert(list, { id = id, boxes = boxes })
end
table.sort(list, function(a, b)
	return a.id < b.id
end)
print(string.format("%d eggs, %.0f boxes on average, at most %d", #list, total / #list, most))
fs.writeFile(process.args[1], serde.encode("json", list))
