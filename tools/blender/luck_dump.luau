-- Prints the luck model part data as JSON for luck_sheet.py. Run: lune run tools/blender/luck_dump.luau
local serde = require("@lune/serde")
local LuckModels = require("../../src/shared/Visual/LuckModels")

print(serde.encode("json", { order = LuckModels.order, pieces = LuckModels.pieces, colors = LuckModels.colors }))
