--!strict
-- Species id -> boxes of its block model (Visual/Blocks). AnimalBuilder draws them as Parts.

local Kit = require(script.Parent.Blocks.Kit)
local StandIns = require(script.Parent.Blocks.StandIns)

local models: { [string]: () -> () } = {}
for _, group in
	{
		require(script.Parent.Blocks.Regions01to04)(Kit),
		require(script.Parent.Blocks.Regions05to08)(Kit),
		require(script.Parent.Blocks.Regions09to12)(Kit),
		require(script.Parent.Blocks.Regions13to16)(Kit),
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
	local standIn = StandIns[id]
	if cache[id] == nil and standIn then
		local tint = Color3.fromHex(standIn.tint)
		local boxes = Kit.build(models[standIn.from])
		for _, box in boxes do
			if box.name ~= "Eye" then
				box.color = "#" .. Color3.fromHex(box.color):Lerp(tint, 0.45):ToHex()
			end
		end
		cache[id] = boxes
	end
	if cache[id] == nil and models[id] then
		cache[id] = Kit.build(models[id])
	end
	return cache[id]
end

return BlockModels
