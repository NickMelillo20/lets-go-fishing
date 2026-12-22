-- Every rod has valid effect data within the caps, and the effects climb with the price.
local Economy = require("../src/shared/Config/Economy")
local RodFx = require("../src/shared/Config/RodFx")

local LAYERS = { "tip", "shaft", "body", "light", "trail", "beam", "orbit", "steps", "ground" }

return function(test: (string, () -> ()) -> ())
	local function hex(id: string, value: any)
		if type(value) == "table" then
			for _, v in value do
				hex(id, v)
			end
		elseif type(value) == "string" and string.sub(value, 1, 1) == "#" then
			assert(string.match(value, "^#%x%x%x%x%x%x$"), `{id} color {value}`)
		end
	end

	test("every rod has valid effects within the caps", function()
		local count = 0
		for id in RodFx.rods do
			count += 1
		end
		assert(count == #Economy.rods, "one entry per rod, none left over")
		for _, rod in Economy.rods do
			local fx: any = RodFx.rods[rod.id]
			assert(fx, `{rod.id} has no effects entry`)
			for key in fx do
				assert(table.find(LAYERS, key), `{rod.id} unknown layer {key}`)
			end
			hex(rod.id, fx)
			for _, layer in { "tip", "shaft", "body" } do
				local p = fx[layer]
				assert(p == nil or (RodFx.KINDS[p.kind] and p.rate > 0 and p.color), `{rod.id} {layer}`)
			end
			assert(RodFx.alive(fx) <= RodFx.CAP.particles, `{rod.id} {RodFx.alive(fx)} particles`)
			assert((fx.light or 0) <= RodFx.CAP.light, `{rod.id} light`)
			assert(fx.trail == nil or (fx.trail.life > 0 and fx.trail.life <= 0.7), `{rod.id} trail`)
			assert(fx.steps == nil or RodFx.STEPS[fx.steps.kind], `{rod.id} steps`)
			assert(fx.beam == nil or fx.beam.kind == "helix" or fx.beam.kind == "arc", `{rod.id} beam`)
			local orbit = fx.orbit
			if orbit then
				assert(orbit.count >= 1 and orbit.count <= RodFx.CAP.parts, `{rod.id} orbit count`)
				assert(orbit.around == "tip" or orbit.around == "body", `{rod.id} orbit around`)
				assert(orbit.shape == "Ball" or orbit.shape == "Block", `{rod.id} orbit shape`)
				assert(#orbit.size == 3, `{rod.id} orbit size`)
			end
		end
	end)

	test("rod effects climb with the price", function()
		for i, rod in Economy.rods do
			local layers = 0
			for _ in RodFx.rods[rod.id] :: any do
				layers += 1
			end
			local least = if i >= 22 then #LAYERS elseif i >= 14 then 5 elseif i >= 8 then 3 elseif i >= 2 then 1 else 0
			local most = if i >= 14 then #LAYERS elseif i >= 8 then 4 elseif i >= 2 then 1 else 0
			assert(layers >= least and layers <= most, `{rod.id} has {layers} layers`)
		end
	end)
end
