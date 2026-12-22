-- Every rod has valid effect data within the caps, and the effects climb with the price.
local Economy = require("../src/shared/Config/Economy")
local RodFx = require("../src/shared/Config/RodFx")

local RodMotion = require("../src/shared/Util/RodMotion")

local LAYERS = { "tip", "shaft", "body", "glow", "light", "trail", "beam", "orbit", "steps", "ground", "strike" }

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
				assert(key == "flourish" or table.find(LAYERS, key), `{rod.id} unknown layer {key}`)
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
			assert(fx.strike == nil or (fx.strike.every >= 1 and fx.strike.width > 0), `{rod.id} strike`)
			local show = fx.flourish or 1
			assert(show == 1 or show == 2 or show == 3, `{rod.id} flourish`)
			assert(fx.beam == nil or fx.beam.kind == "helix" or fx.beam.kind == "arc", `{rod.id} beam`)
			local orbit = fx.orbit
			if orbit then
				assert(orbit.count >= 1 and orbit.count <= RodFx.CAP.parts, `{rod.id} orbit count`)
				assert(table.find({ "tip", "body", "shaft" }, orbit.around), `{rod.id} orbit around`)
				assert(
					orbit.shape == "Ball" or orbit.shape == "Block" or orbit.shape == "Wedge",
					`{rod.id} orbit shape`
				)
				assert(#orbit.size == 3, `{rod.id} orbit size`)
				assert(RodMotion[orbit.motion], `{rod.id} orbit motion`)
			end
		end
	end)

	test("rod effects climb with the price", function()
		for i, rod in Economy.rods do
			local layers = 0
			for key in RodFx.rods[rod.id] :: any do
				layers += if key == "flourish" then 0 else 1
			end
			local least = if i >= 22 then 9 elseif i >= 14 then 6 elseif i >= 8 then 5 else 3
			local most = if i >= 14 then #LAYERS elseif i >= 8 then 7 else 3
			local before = i > 1 and (RodFx.rods[Economy.rods[i - 1].id] :: any).glow.width or 0
			assert((RodFx.rods[rod.id] :: any).glow.width > before, `{rod.id} glow grows`)
			assert(layers >= least and layers <= most, `{rod.id} has {layers} layers`)
		end
	end)

	test("no two rods move alike", function()
		local seen: { [string]: string } = {}
		for _, rod in Economy.rods do
			local motion = (RodFx.rods[rod.id] :: any).orbit.motion
			assert(seen[motion] == nil, `{rod.id} moves like {seen[motion]}`)
			seen[motion] = rod.id
		end
	end)

	test("orbiting pieces stay near the player and never jump while visible", function()
		for name, motion in RodMotion do
			for n = 2, RodFx.CAP.parts do
				for i = 1, n do
					local px, py, pz, pfade
					for step = 0, 1200 do
						local x, y, z, rx, ry, rz, fade = motion.place(i, n, step / 60, 3, 2, step % 2)
						for _, v in { x, y, z, rx, ry, rz, fade } do
							assert(v == v and math.abs(v) < 1e4, `{name} not a number`)
						end
						assert(math.abs(x) <= 3.6 and math.abs(z) <= 4.8 and y >= -3 and y <= 5, `{name} {x} {y} {z}`)
						assert(fade >= 0 and fade <= 1, `{name} fade {fade}`)
						if px and name ~= "wings" and math.min(fade, pfade) < 0.8 then
							local moved = math.sqrt((x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2)
							assert(moved < 1.2, `{name} jumps {moved}`)
						end
						px, py, pz, pfade = x, y, z, fade
					end
				end
			end
		end
	end)
end
