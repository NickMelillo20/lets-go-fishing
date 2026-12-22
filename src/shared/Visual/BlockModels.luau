--!strict
-- Species id -> boxes of its block model (Visual/Blocks). AnimalBuilder draws them as Parts.

local Kit = require(script.Parent.Blocks.Kit)

local models: { [string]: () -> () } = {}
for _, group in
	{
		require(script.Parent.Blocks.Regions01to04)(Kit),
		require(script.Parent.Blocks.Regions05to08)(Kit),
		require(script.Parent.Blocks.Regions09to12)(Kit),
		require(script.Parent.Blocks.Regions13to16)(Kit),
		require(script.Parent.Blocks.Regions17to20)(Kit),
		require(script.Parent.Blocks.Christmas)(Kit),
	}
do
	for id, model in group do
		models[id] = model
	end
end

local cache: { [string]: { Kit.Box } } = {}
local BlockModels = {}

-- nil = this species has no block model
function BlockModels.boxes(id: string): { Kit.Box }?
	if cache[id] == nil and models[id] then
		cache[id] = Kit.build(models[id])
	end
	return cache[id]
end

return BlockModels
