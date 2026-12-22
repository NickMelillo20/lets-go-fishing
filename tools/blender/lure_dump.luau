-- Prints the lure part data as JSON for lure_sheet.py. Run: lune run tools/blender/lure_dump.luau
local serde = require("@lune/serde")
local LureBuilder = require("../../src/shared/Visual/LureBuilder")

print(serde.encode("json", { order = LureBuilder.order, pieces = LureBuilder.pieces, colors = LureBuilder.colors }))
