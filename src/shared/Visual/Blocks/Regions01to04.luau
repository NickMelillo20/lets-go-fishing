--!strict
-- Block models of the animals of these ocean regions (Config/Eggs order). Kit: Blocks/Kit.

-- longest side in studs: every model below is drawn at any handy size, then scaled to this and set on y = 0
local SIZE = {
	Clownfish = 5,
	Piggyfin = 5,
	Pufferfish = 5,
	Cluckfish = 5,
	Lionfish = 5.4,
	MooShark = 6.2,
	GoldenMantaRay = 8,
	SeaUnicorn = 6.8,
	Garibaldi = 5,
	Moofish = 5.4,
	MorayEel = 5.8,
	LeafySeaDragon = 5.8,
	Baaracuda = 7.2,
	GiantOctopus = 6.4,
	Kelpie = 6.2,
	SpiritStag = 7.8,
	Parrotfish = 5.4,
	Pupfish = 5,
	MoonJellyfish = 5.6,
	Catfish = 5.6,
	BunnyRay = 6,
	HammerheadShark = 6.8,
	PeacockFish = 7,
	AzureReefDragon = 8.6,
	Barracuda = 7.6,
	PollyParrot = 6,
	BilgeRat = 5.6,
	ElectricRay = 7.4,
	SeaGoat = 6.2,
	WalrusPirate = 6.4,
	KrakenSquid = 8,
	PhantomGalleonWhale = 8,
}

return function(k: any): { [string]: () -> () }
	local box = k.box
	local pair = k.pair
	local chunk = k.chunk
	local face = k.face
	local tail = k.tail
	local fluke = k.fluke
	local sideFins = k.sideFins
	local dorsal = k.dorsal
	local legs = k.legs
	local quad = k.quad
	local star = k.star
	local featherWings = k.featherWings
	local tiltedWings = k.tiltedWings
	local tube = k.tube
	local bell = k.bell
	local WHITE = k.WHITE
	local INK = k.INK
	local RED = k.RED
	local GOLD = k.GOLD
	local PINK = k.PINK

	local MODELS: { [string]: () -> () } = {}

	-- stripe that follows the steps of a chunk of the same center y, w and h
	local function band(y: number, z: number, w: number, h: number, l: number, color: string, grow: number?)
		local g = grow or 0.07
		box("Body", 0, y, z, w + g, h * 0.72 + g, l, color)
		box("Body", 0, y, z, w * 0.8 + g, h + g, l - 0.03, color)
	end

	-- horizontal box that points away from the center at angle a (radians)
	local function spoke(
		name: string,
		a: number,
		r: number,
		y: number,
		z: number,
		w: number,
		h: number,
		l: number,
		c: string
	)
		local x, dz = math.cos(a) * r, math.sin(a) * r
		box(name, x, y, z + dz, w, h, l, c, 0, math.deg(math.atan2(math.cos(a), math.sin(a))))
	end

	-- 1 Coral Cove
	function MODELS.Clownfish()
		local o = "#FF7A1A"
		chunk(0, 1.75, 0.1, 2.0, 2.2, 3.4, o)
		band(1.75, 0.85, 2.0, 2.2, 0.62, INK, 0.05)
		band(1.75, 0.85, 2.0, 2.2, 0.42, WHITE, 0.12)
		-- the white stripe is a circus ruff
		for i = 0, 11 do
			local a = i * 30 + 15
			local c, s = math.cos(math.rad(a)), math.sin(math.rad(a))
			local odd = i % 2
			box("Fin", c * 1.45, 1.75 + s * 1.45, -0.55 + odd * 0.16, 1.2, 0.74, 0.34, WHITE, 0, 0, a)
			box(
				"Fin",
				c * 2.05,
				1.75 + s * 2.05,
				-0.55 + odd * 0.16,
				0.2,
				0.8,
				0.38,
				if odd == 1 then INK else o,
				0,
				0,
				a
			)
		end
		face(0.54, 2.0, -1.63, { eye = 0.46 })
		box("Eye", 0, 1.62, -1.8, 0.56, 0.56, 0.5, RED)
		box("Eye", -0.12, 1.76, -2.06, 0.16, 0.16, 0.06, WHITE)
		box("Eye", 0, 1.13, -1.63, 0.9, 0.16, 0.12, INK)
		pair("Eye", 0.5, 1.24, -1.63, 0.16, 0.22, 0.12, INK)
		-- party hat
		box("Fin", 0.3, 3.1, -0.95, 1.15, 0.4, 1.15, WHITE, 0, 0, -12)
		box("Fin", 0.38, 3.45, -0.95, 0.88, 0.42, 0.88, o, 0, 0, -12)
		box("Fin", 0.46, 3.83, -0.95, 0.62, 0.42, 0.62, WHITE, 0, 0, -12)
		box("Fin", 0.54, 4.2, -0.95, 0.38, 0.4, 0.38, o, 0, 0, -12)
		box("Glow", 0.61, 4.54, -0.95, 0.44, 0.44, 0.44, "#FFE27A")
		tail(1.75, 2.0, 1.3, o, INK)
		sideFins(0.95, 1.2, 0.45, 1.3, o, INK)
	end

	function MODELS.Piggyfin()
		local p, d, f = "#FFB3C6", "#FF8FAB", "#FF6F91"
		chunk(0, 1.5, 0.1, 1.9, 1.9, 1.9, p)
		-- floats in a donut
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2 + math.pi / 2
			spoke("Fin", a, 1.6, 0.72, 0.1, 1.3, 0.7, 1.2, "#E8B06A")
			spoke("Fin", a, 1.6, 1.18, 0.1, 1.24, 0.5, 1.1, f)
		end
		for i = 0, 8 do
			local a = i / 9 * math.pi * 2 + 1.9
			local c = ({ "#FFE066", WHITE, "#7FE3FF" })[i % 3 + 1]
			box(
				"Fin",
				math.cos(a) * (1.5 + i % 2 * 0.3),
				1.45,
				0.1 + math.sin(a) * (1.5 + i % 2 * 0.3),
				0.4,
				0.14,
				0.15,
				c,
				0,
				i * 53
			)
		end
		pair("Fin", 0.72, 1.68, -1.3, 0.56, 0.5, 0.9, p)
		pair("Fin", 0.72, 1.6, -1.8, 0.6, 0.46, 0.3, f)
		-- head
		chunk(0, 3.05, -0.3, 2.3, 1.9, 1.9, p)
		face(0.66, 3.3, -1.28, { eye = 0.48 })
		box("Body", 0, 2.8, -1.45, 1.05, 0.72, 0.5, d)
		pair("Eye", 0.24, 2.84, -1.73, 0.2, 0.34, 0.1, "#B8456A")
		box("Eye", 0, 2.32, -1.28, 0.5, 0.13, 0.1, "#B8456A")
		pair("Body", 0.8, 4.1, -0.35, 0.72, 0.66, 0.34, d, 0, 0, -18)
		pair("Body", 1.05, 3.85, -0.62, 0.55, 0.5, 0.3, f, 0, 0, -18)
		dorsal(3.95, 0.1, 0.75, f)
		tail(2.0, 1.4, 1.35, f, d, p)
	end

	function MODELS.Pufferfish()
		local y, c, b = "#F2C23E", "#FFF4D0", "#8A6A2A"
		-- blown up as far as it goes
		chunk(0, 2.2, 0, 3.2, 3.1, 3.0, y)
		box("Body", 0, 1.3, 0, 3.28, 0.8, 2.66, c)
		box("Body", 0, 1.28, 0, 2.72, 0.84, 3.08, c)
		box("Body", 0, 0.7, 0, 2.6, 0.3, 2.44, c)
		face(0.8, 2.6, -1.52, { eye = 0.6 })
		pair("Body", 1.05, 1.75, -1.55, 0.8, 0.66, 0.4, "#FFD66B")
		box("Eye", 0, 1.78, -1.62, 0.66, 0.62, 0.4, "#FF8F7A")
		box("Eye", 0, 1.78, -1.82, 0.32, 0.3, 0.1, INK)
		-- spikes point out all around
		for row, z in { -0.95, 0.05, 1.05 } do
			for _, a in { 0, 32, 62 } do
				local r = math.rad(a)
				local out = if row == 2 then 1.92 else 1.76
				if a > 0 then
					pair(
						"Fin",
						math.sin(r) * out,
						2.2 + math.cos(r) * out,
						z,
						0.38,
						1.1,
						0.38,
						b,
						(row - 2) * 14,
						0,
						-a
					)
				elseif row ~= 1 then
					box("Fin", 0, 2.2 + out, z, 0.38, 1.1, 0.38, b, (row - 2) * 14)
				end
			end
			pair("Fin", 1.7, 1.15, z, 0.8, 0.34, 0.34, "#C79A3E", 0, 0, -18)
		end
		box("Fin", 0, 4.05, -0.9, 0.38, 1.1, 0.38, b, -14)
		pair("Fin", 0.7, 0.45, -0.8, 0.32, 0.6, 0.32, "#C79A3E", 0, 0, 14)
		sideFins(1.6, 2.0, 0.55, 1.35, b, y)
		tail(2.3, 1.65, 1.1, b, y, y)
	end

	function MODELS.Cluckfish()
		local r, y, o, blue = "#E8313A", "#FFC93C", "#FF9A2B", "#2E8BE6"
		chunk(0, 1.75, 0.1, 2.0, 1.9, 2.1, WHITE)
		-- a hen dressed for a dive: mask, snorkel, air tanks, flippers
		chunk(0, 3.4, -0.35, 1.8, 1.5, 1.5, WHITE)
		box("Fin", 0, 3.6, -0.4, 1.9, 0.3, 1.56, blue)
		box("Fin", 0, 3.6, -1.14, 1.84, 0.98, 0.26, blue)
		box("Fin", 0, 3.6, -1.24, 1.54, 0.72, 0.16, "#C9F0FF")
		face(0.42, 3.6, -1.34, { eye = 0.42, cheek = false })
		box("Fin", 1.12, 3.75, -0.75, 0.3, 1.7, 0.3, o)
		box("Fin", 1.12, 4.6, -0.75, 0.36, 0.3, 0.36, r)
		box("Fin", 0.75, 2.92, -1.0, 0.95, 0.26, 0.28, o)
		box("Eye", 0, 3.0, -1.4, 0.7, 0.32, 0.7, y)
		box("Eye", 0, 2.78, -1.32, 0.56, 0.18, 0.5, o)
		box("Eye", 0, 2.48, -1.14, 0.36, 0.5, 0.26, r)
		for i = 0, 2 do
			box("Fin", 0, 4.35 + (i % 2) * 0.12, -0.85 + i * 0.42, 0.36, 0.66, 0.42, r)
		end
		pair("Fin", 0.44, 2.35, 1.35, 0.76, 1.6, 0.76, y)
		pair("Fin", 0.44, 3.2, 1.35, 0.44, 0.3, 0.44, "#8A929C")
		box("Fin", 0, 3.2, 1.35, 0.7, 0.18, 0.2, "#8A929C")
		pair("Fin", 0.62, 1.95, 0.1, 0.24, 1.98, 2.18, blue)
		box("Fin", 0, 1.5, 1.35, 1.7, 0.24, 0.84, blue)
		-- wings wave
		pair("Fin", 1.35, 2.1, 0.0, 1.0, 0.36, 0.95, WHITE, 0, -12, 24)
		pair("Fin", 1.95, 2.42, 0.1, 0.5, 0.32, 0.8, "#DCE6F2", 0, -12, 24)
		pair("Fin", 0.5, 0.6, -0.05, 0.28, 0.7, 0.28, o)
		pair("Fin", 0.62, 0.14, -0.35, 0.74, 0.24, 0.9, blue, 0, 12)
		pair("Fin", 0.8, 0.13, -1.1, 1.05, 0.2, 0.8, blue, 0, 12)
		tail(1.3, 1.55, 1.05, r, y, WHITE)
	end

	function MODELS.Lionfish()
		local r, c, d = "#E0452A", "#FFF0E0", "#7A1A10"
		chunk(0, 2.6, 0.5, 1.8, 1.9, 2.9, r)
		band(2.6, 0.55, 1.8, 1.9, 0.3, c)
		band(2.6, 1.2, 1.8, 1.9, 0.3, c)
		-- the mane is a wheel of striped spines
		for i = 0, 11 do
			local a = i * 30 + 15
			local x, y = math.cos(math.rad(a)), math.sin(math.rad(a))
			local z = -0.45 + (i % 2) * 0.22
			box("Fin", x * 1.25, 2.6 + y * 1.25, z, 0.9, 0.62, 0.3, d, 0, 0, a)
			box("Fin", x * 1.8, 2.6 + y * 1.8, z, 0.5, 0.52, 0.28, c, 0, 0, a)
			box("Fin", x * 2.25, 2.6 + y * 2.25, z, 0.55, 0.42, 0.26, r, 0, 0, a)
		end
		-- lion face
		chunk(0, 2.6, -0.9, 1.9, 1.7, 1.3, r)
		face(0.52, 2.85, -1.58, { eye = 0.44 })
		box("Body", 0, 2.2, -1.65, 0.95, 0.56, 0.4, c)
		box("Eye", 0, 2.44, -1.86, 0.42, 0.26, 0.2, d)
		box("Eye", 0, 2.13, -1.86, 0.1, 0.3, 0.06, d)
		box("Body", 0, 3.3, -1.5, 0.3, 0.34, 0.2, c)
		tail(2.6, 2.15, 1.3, r, c)
	end

	function MODELS.MooShark()
		local p, horn = "#FFB3C6", "#F2DDB0"
		chunk(0, 2.0, 0.8, 2.3, 2.1, 3.6, WHITE)
		-- wide open jaws
		chunk(0, 2.75, -1.35, 2.4, 1.5, 2.1, WHITE)
		box("Body", 0, 2.42, -2.55, 1.9, 0.8, 0.8, p)
		pair("Eye", 0.45, 2.52, -2.97, 0.28, 0.32, 0.1, "#B8456A")
		face(0.66, 3.12, -2.43, { eye = 0.46, cheek = false })
		box("Eye", 0, 1.6, -1.4, 1.7, 1.0, 1.5, "#8E2444")
		box("Body", 0, 0.98, -1.7, 1.9, 0.42, 2.1, WHITE, -8)
		box("Eye", 0, 1.22, -1.95, 0.9, 0.2, 1.4, "#FF7A9A", -8)
		for i = -1, 1 do
			box("Eye", i * 0.62, 1.86, -2.72, 0.3, 0.4, 0.26, WHITE)
		end
		pair("Eye", 0.7, 1.36, -2.5, 0.28, 0.36, 0.28, WHITE)
		-- horns and ears
		pair("Body", 0.85, 3.65, -1.1, 0.4, 0.5, 0.4, horn, 0, 0, -20)
		pair("Body", 1.05, 4.05, -1.12, 0.3, 0.5, 0.3, horn, 0, 0, 8)
		pair("Fin", 1.5, 3.05, -0.95, 0.8, 0.42, 0.45, INK, 0, 0, -18)
		-- collar with a bell, udder
		band(2.0, -0.25, 2.3, 2.1, 0.36, RED, 0.14)
		bell(0, 0.62, -0.25, 0.95)
		box("Body", 0, 0.85, 1.35, 1.2, 0.5, 1.2, p)
		pair("Body", 0.34, 0.5, 1.05, 0.24, 0.4, 0.24, "#FF8FAE")
		pair("Body", 0.34, 0.5, 1.65, 0.24, 0.4, 0.24, "#FF8FAE")
		-- cow patches
		pair("Body", 1.14, 2.2, 0.7, 0.12, 0.9, 0.9, INK)
		pair("Body", 1.14, 1.85, 1.25, 0.14, 0.7, 0.8, INK)
		box("Body", 0.72, 3.46, -1.5, 0.9, 0.14, 0.9, INK)
		-- shark fins
		box("Fin", 0, 3.3, 1.0, 0.42, 0.8, 1.6, INK)
		box("Fin", 0, 3.95, 1.3, 0.38, 0.7, 1.05, INK)
		box("Fin", 0, 4.5, 1.6, 0.34, 0.6, 0.55, INK)
		sideFins(1.05, 1.3, 0.35, 1.7, WHITE, INK)
		tail(2.1, 2.8, 1.6, WHITE, INK)
	end

	function MODELS.GoldenMantaRay()
		local g, l, d = "#FFC83D", "#FFF2B0", "#C98A12"
		chunk(0, 1.5, 0.5, 2.1, 1.1, 3.2, g)
		box("Body", 0, 0.98, 0.4, 1.4, 0.24, 2.6, l)
		chunk(0, 1.9, -1.2, 2.5, 1.9, 1.7, g)
		face(0.7, 2.05, -2.07, { eye = 0.54, mouth = "#8A5A08" })
		pair("Fin", 1.18, 1.35, -2.2, 0.42, 0.7, 1.1, d, 0, 14)
		pair("Fin", 0.98, 1.35, -2.85, 0.36, 0.5, 0.5, l, 0, 34)
		-- wings in mid beat, edged and striped with light
		tiltedWings(0.7, 1.6, 0.45, 40, 40, {
			{ 0.8, 0, 1.6, 3.2, 0.52, g },
			{ 1.95, 0.2, 1.1, 2.7, 0.46, "#FFB81F" },
			{ 2.85, 0.5, 1.0, 1.9, 0.4, g },
			{ 3.6, 0.85, 0.75, 1.15, 0.36, d },
			{ 4.1, 1.15, 0.5, 0.62, 0.34, l, "Glow" },
			{ 1.0, 0.05, 0.24, 2.2, 0.62, l, "Glow" },
			{ 1.95, 0.25, 0.24, 1.7, 0.56, l, "Glow" },
			{ 2.85, 0.55, 0.22, 1.1, 0.5, l, "Glow" },
		})
		-- crown
		box("Fin", 0, 3.0, -1.15, 1.5, 0.36, 1.2, d)
		for i = -1, 1 do
			box("Fin", i * 0.55, 3.4, -1.6, 0.32, if i == 0 then 0.8 else 0.55, 0.3, "#FFD95E")
		end
		pair("Fin", 0.55, 3.4, -0.7, 0.32, 0.55, 0.3, "#FFD95E")
		box("Glow", 0, 3.1, -1.78, 0.36, 0.36, 0.14, "#FF6A8A", 0, 0, 45)
		-- whip tail with a sun at the tip
		local ty, tz = 1.5, 2.0
		for i = 0, 5 do
			local s, a = 0.66 - i * 0.05, math.rad(i * 14)
			ty, tz = ty + math.sin(a) * 0.56, tz + math.cos(a) * 0.56
			box("Fin", 0, ty, tz, s, s, 0.76, if i % 2 == 0 then d else g, -i * 14)
		end
		star(0, ty + 0.75, tz + 0.15, 1.05, l)
	end

	function MODELS.SeaUnicorn()
		local p, c, v = "#FF80DF", "#80E0FF", "#B79BFF"
		-- rears up on a curled fish tail
		chunk(0, 3.1, -0.1, 1.7, 1.7, 1.6, WHITE)
		box("Body", 0, 2.15, 0.25, 1.5, 0.95, 1.4, "#CFF3FF", 16)
		box("Body", 0, 1.4, 0.55, 1.34, 0.95, 1.3, "#A6EAFF", 30)
		box("Body", 0, 0.75, 1.15, 1.18, 1.0, 1.2, c)
		box("Body", 0, 0.72, 2.0, 1.0, 0.86, 0.95, "#5CCBF5", -14)
		box("Body", 0, 1.15, 2.7, 0.82, 0.74, 0.9, c, -48)
		box("Body", 0, 1.8, 2.95, 0.64, 0.8, 0.6, "#5CCBF5")
		pair("Glow", 0.62, 2.65, 3.0, 1.3, 0.5, 0.26, p, 0, 0, 42)
		pair("Glow", 1.2, 3.25, 3.0, 0.6, 0.62, 0.3, "#FFC2F0", 0, 0, 42)
		for i = 0, 2 do
			box("Glow", 0, 2.35 - i * 0.62, -0.62 + i * 0.3, 0.72, 0.2, 0.3, p, 24)
		end
		-- front legs, one higher
		for _, q in { { -0.52, 3.05, 0 }, { 0.52, 2.75, 0 } } do
			box("Fin", q[1], q[2], -1.15, 0.5, 0.5, 1.0, WHITE, 16)
			box("Fin", q[1], q[2] - 0.22, -1.62, 0.46, 0.8, 0.46, WHITE)
			box("Fin", q[1], q[2] - 0.72, -1.64, 0.58, 0.4, 0.6, p)
		end
		-- neck and head
		box("Body", 0, 4.05, -0.4, 0.95, 1.3, 0.95, WHITE, -14)
		chunk(0, 5.0, -0.8, 1.6, 1.45, 1.5, WHITE)
		box("Body", 0, 4.65, -1.7, 1.05, 0.66, 0.6, "#FFDDF3")
		pair("Eye", 0.25, 4.72, -2.01, 0.15, 0.19, 0.08, "#C65AA8")
		face(0.48, 5.2, -1.56, { eye = 0.44 })
		pair("Body", 0.58, 5.9, -0.5, 0.34, 0.6, 0.28, WHITE, 0, 0, -12)
		for i = 0, 4 do
			local s = 0.5 - i * 0.08
			box(
				"Glow",
				0,
				5.85 + i * 0.4,
				-1.15 - i * 0.16,
				s,
				0.44,
				s,
				if i % 2 == 0 then "#FFE27A" else p,
				-20,
				i * 20
			)
		end
		-- mane flows back
		for i = 0, 5 do
			local n = ({ p, v, c })[i % 3 + 1]
			box("Fin", 0, 5.75 - i * 0.5, 0.0 + i * 0.1, 0.62, 0.6, 0.8 + (i % 2) * 0.45, n, -18)
		end
		box("Fin", 0.12, 5.72, -1.3, 0.8, 0.34, 0.4, p, 0, 0, -10)
		featherWings(0.75, 3.1, 0.35, 1.25, "#F3E9FF", c, { 62, 34, 6 })
	end

	-- 2 Kelpwood Forest
	function MODELS.Garibaldi()
		local o, a, d, blue = "#FF6A00", "#FFB070", "#C94A00", "#4FD8FF"
		chunk(0, 1.9, -0.3, 2.0, 2.3, 2.4, o)
		face(0.52, 2.2, -1.52, { eye = 0.48 })
		-- pout
		box("Eye", 0, 1.56, -1.66, 0.82, 0.28, 0.4, a)
		box("Eye", 0, 1.26, -1.62, 0.66, 0.24, 0.34, a)
		box("Eye", 0, 1.41, -1.62, 0.6, 0.1, 0.36, d)
		-- the tail is a big heart
		box("Body", 0, 2.1, 1.05, 0.8, 1.0, 0.7, d)
		for _, h in { { 1, 1.3, 0.34, d }, { 0.74, 1.2, 0.3, a }, { 0.46, 1.1, 0.26, "#FF8A3D" } } do
			local s, z, l, c = h[1] :: number, h[2] :: number, h[3] :: number, h[4] :: string
			box("Fin", 0, 3.3, z, 3.3 * s, 3.3 * s, l, c, 0, 0, 45)
			pair("Fin", 1.15 * s, 3.3 + 1.15 * s, z + 0.01, 2.3 * s, 3.3 * s, l, c, 0, 0, 45)
			pair("Fin", 1.17 * s, 3.3 + 1.17 * s, z + 0.02, 3.3 * s, 2.3 * s, l, c, 0, 0, 45)
		end
		box("Fin", 0, 3.2, -0.55, 0.32, 0.6, 1.2, d, 12)
		box("Fin", 0, 3.6, -0.2, 0.28, 0.5, 0.7, a, 12)
		sideFins(0.95, 1.5, -0.2, 1.5, d, a)
		pair("Fin", 0.5, 0.6, -0.5, 0.3, 0.7, 0.6, d, 18)
		-- blue spots of a young garibaldi
		for _, q in { { 2.55, -0.75 }, { 2.3, 0.1 }, { 1.75, 0.45 }, { 1.35, -0.85 } } do
			pair("Glow", 1.0, q[1], q[2], 0.1, 0.26, 0.26, blue)
		end
		pair("Glow", 0.5, 3.02, -1.1, 0.26, 0.1, 0.26, blue)
	end

	function MODELS.Moofish()
		local p, r = "#FFB3C6", "#FF5C7A"
		local hy, hz, fz = quad({
			body = WHITE,
			belly = p,
			hoof = INK,
			muzzle = p,
			w = 2.0,
			h = 1.5,
			l = 2.7,
			leg = 0.75,
			head = 1.8,
			fin = p,
			tip = INK,
		})
		face(0.56, hy + 0.24, fz, { eye = 0.44 })
		pair("Eye", 0.32, hy - 0.28, fz - 0.37, 0.2, 0.26, 0.1, "#B8456A")
		pair("Body", 0.72, hy + 1.05, hz, 0.32, 0.6, 0.32, "#F2DDB0", 0, 0, -16)
		pair("Fin", 1.25, hy + 0.4, hz + 0.1, 0.75, 0.4, 0.38, INK, 0, 0, -16)
		box("Body", 0.98, 1.5, 0.75, 0.14, 0.8, 0.9, INK)
		box("Body", -0.98, 1.55, 0.1, 0.14, 0.8, 0.75, INK)
		box("Body", 0.55, hy + 0.7, hz - 0.1, 0.62, 0.46, 0.95, INK)
		-- sips milk from the bottle on its back
		box("Fin", 0, 2.35, 0.55, 1.7, 0.24, 1.7, "#8A5A34")
		pair("Fin", 1.02, 1.6, 0.4, 0.1, 1.6, 0.26, "#8A5A34")
		box("Fin", 0, 3.25, 0.55, 1.45, 1.6, 1.45, WHITE)
		box("Fin", 0, 3.25, 0.55, 1.51, 0.75, 1.51, "#5AB8FF")
		box("Fin", 0, 3.25, -0.22, 0.5, 0.5, 0.06, WHITE, 0, 0, 45)
		box("Fin", 0, 4.2, 0.55, 1.1, 0.34, 1.1, "#D8F1FF")
		box("Fin", 0, 4.55, 0.55, 0.75, 0.5, 0.75, "#D8F1FF")
		box("Fin", 0, 4.85, 0.55, 0.92, 0.2, 0.92, r)
		local pts = {
			{ 5.2, 0.5 },
			{ 5.45, 0.0 },
			{ 5.45, -0.55 },
			{ 5.45, -1.1 },
			{ 5.45, -1.65 },
			{ 5.45, -2.2 },
			{ 5.1, -2.75 },
		}
		for i, q in pts do
			local up = i == 1 or i == 7
			box(
				"Fin",
				0.16 * (i - 1),
				q[1],
				q[2],
				0.26,
				if up then 0.7 else 0.26,
				if up then 0.26 else 0.58,
				if i % 2 == 0 then WHITE else r
			)
		end
		for i = 0, 4 do
			box("Fin", 0.96, 4.5 - i * 0.6, -2.76, 0.26, 0.62, 0.26, if i % 2 == 0 then WHITE else r)
		end
		box("Fin", 0.62, 1.8, -2.75, 0.7, 0.26, 0.28, r)
	end

	function MODELS.MorayEel()
		local g, y, d = "#5F9130", "#D6E56A", "#2F4A14"
		-- coiled like a spring, ready to strike
		for i = 0, 11 do
			local a = math.rad(100 + i * 38)
			local s = 1.2 - i * 0.055
			local h, c = 1.45 - i * 0.085, if i % 3 == 1 then y else g
			local x, z, ry = math.sin(a) * 1.4, -0.3 + math.cos(a) * 1.4, math.deg(a) + 90
			box("Body", x, h, z, s, s, 1.25, c, 0, ry)
			if i < 9 then
				box("Fin", x, h + s * 0.62, z, 0.24, 0.42, 0.62, d, 0, ry)
			end
		end
		for i = 0, 3 do
			local s = 1.34 - i * 0.05
			local x, h, z = math.sin(i * 1.05) * 0.4, 3.7 - i * 0.68, -0.55 + i * 0.4
			box("Body", x, h, z, s, 0.95, s, if i == 2 then y else g, -22)
			box("Body", x, h - 0.1, z - s * 0.46, s * 0.66, 0.8, 0.24, y, -22)
			box("Fin", x, h + 0.1, z + s * 0.62, 0.26, 0.7, 0.5, d, -22)
		end
		chunk(0, 4.3, -1.1, 1.9, 1.6, 1.9, g)
		face(0.55, 4.62, -2.06, { eye = 0.46, cheek = false, brow = d })
		-- gaping jaws
		box("Body", 0, 4.05, -2.35, 1.4, 0.44, 1.1, g)
		pair("Eye", 0.36, 4.2, -2.92, 0.16, 0.14, 0.08, d)
		box("Eye", 0, 3.5, -1.95, 1.15, 0.9, 0.8, "#A82A44")
		box("Body", 0, 2.98, -2.35, 1.35, 0.34, 1.7, y, -14)
		box("Eye", 0, 3.2, -2.35, 0.6, 0.16, 1.2, "#FF7A8E", -14)
		pair("Eye", 0.5, 3.7, -2.74, 0.24, 0.42, 0.22, WHITE)
		pair("Eye", 0.5, 3.7, -2.25, 0.2, 0.3, 0.2, WHITE)
		pair("Eye", 0.48, 3.14, -2.95, 0.24, 0.4, 0.22, WHITE)
		box("Fin", 0, 5.3, -1.0, 0.26, 0.6, 1.2, d, 12)
		pair("Fin", 1.1, 4.1, -0.7, 0.7, 0.3, 0.7, y, 0, -24, -14)
		pair("Body", 0.95, 4.7, -0.9, 0.1, 0.3, 0.3, y)
	end

	function MODELS.LeafySeaDragon()
		local g, l, d = "#9ACD32", "#E3F59A", "#4E9A2A"
		local function leaf(x: number, y: number, z: number, a: number, s: number)
			local cx, cy = math.cos(math.rad(a)), math.sin(math.rad(a))
			pair("Fin", x + cx * 0.4 * s, y + cy * 0.4 * s, z, 1.0 * s, 0.22, 0.22, d, 0, 0, a)
			pair("Fin", x + cx * 1.15 * s, y + cy * 1.15 * s, z, 1.1 * s, 0.75 * s, 0.24, g, 0, 0, a)
			pair("Fin", x + cx * 1.75 * s, y + cy * 1.75 * s, z + 0.02, 0.62 * s, 0.62 * s, 0.26, l, 0, 0, a + 45)
		end
		chunk(0, 4.6, -0.5, 1.8, 1.6, 1.6, g)
		face(0.52, 4.85, -1.33, { eye = 0.46 })
		-- blows a bubble through its long snout
		box("Body", 0, 4.4, -1.75, 0.6, 0.5, 1.0, g)
		box("Body", 0, 4.42, -2.35, 0.8, 0.7, 0.34, d)
		box("Glow", 0, 4.45, -3.05, 1.1, 0.8, 0.8, "#DFFBFF")
		box("Glow", 0, 4.45, -3.05, 0.8, 1.1, 0.84, "#DFFBFF")
		box("Glow", 0.5, 5.35, -2.95, 0.32, 0.32, 0.32, "#DFFBFF")
		box("Body", 0, 3.65, -0.05, 1.0, 0.8, 1.0, g)
		chunk(0, 2.65, 0.1, 1.8, 1.8, 1.8, g)
		for i = 0, 2 do
			box("Body", 0, 3.2 - i * 0.5, -0.8, 1.1, 0.28, 0.26, l)
		end
		-- curled tail
		box("Body", 0, 1.55, 0.4, 1.2, 0.8, 1.2, d)
		box("Body", 0, 0.95, 0.35, 1.0, 0.8, 1.05, g)
		box("Body", 0, 0.45, -0.15, 0.8, 0.6, 1.15, d)
		box("Body", 0, 0.85, -0.8, 0.62, 0.8, 0.5, g)
		box("Body", 0, 1.25, -0.5, 0.5, 0.4, 0.5, l)
		leaf(0.55, 5.2, -0.3, 58, 1.0)
		leaf(0.95, 4.2, 0.0, 22, 0.85)
		leaf(0.85, 2.95, 0.4, 8, 1.2)
		leaf(0.6, 1.5, 0.5, -14, 0.9)
		box("Fin", 0, 5.6, -0.1, 0.36, 0.8, 0.8, l, -20)
		for i = 0, 2 do
			box("Fin", 0, 3.75 - i * 0.7, 1.15, 0.28, 0.6, 0.7, if i % 2 == 0 then l else d, -24)
		end
	end

	function MODELS.Baaracuda()
		local w, d, t, j = "#F5F5F0", "#565664", "#C9C9D2", "#73738A"
		-- a predator in a fleece
		chunk(0, 2.45, 0.9, 2.7, 2.3, 3.0, w)
		for _, q in { { 0.6, 3.6, 0.1 }, { -0.55, 3.65, 0.7 }, { 0.5, 3.62, 1.5 } } do
			box("Body", q[1], q[2], q[3], 1.05, 0.5, 0.95, WHITE)
		end
		pair("Body", 1.38, 2.9, 0.2, 0.42, 0.9, 0.9, WHITE)
		pair("Body", 1.4, 2.1, 0.85, 0.42, 0.9, 0.95, WHITE)
		pair("Body", 1.36, 2.85, 1.6, 0.42, 0.85, 0.85, WHITE)
		legs(0.75, { -0.05, 1.75 }, 1.4, 0.56, d, INK)
		-- head
		chunk(0, 2.9, -1.25, 1.75, 1.5, 1.6, d)
		chunk(0, 3.75, -1.1, 1.5, 0.7, 1.3, WHITE)
		face(0.48, 3.15, -2.08, { eye = 0.42, color = "#FFD23F", cheek = false, brow = WHITE })
		pair("Eye", 0.46, 3.1, -2.15, 0.16, 0.36, 0.06, INK)
		pair("Fin", 1.25, 3.2, -0.95, 0.9, 0.4, 0.5, d, 0, 0, -26)
		-- long jaws wide open
		box("Body", 0, 2.66, -2.85, 1.15, 0.46, 1.7, j, 6)
		pair("Eye", 0.3, 2.98, -3.55, 0.16, 0.1, 0.16, INK)
		box("Eye", 0, 2.25, -2.1, 0.95, 0.6, 0.8, "#A82A44")
		box("Body", 0, 1.72, -2.75, 1.1, 0.34, 1.9, j, -14)
		for i = 0, 2 do
			pair("Eye", 0.42, 2.38 + i * 0.03, -3.5 + i * 0.52, 0.2, if i == 0 then 0.56 else 0.36, 0.22, WHITE)
		end
		pair("Eye", 0.4, 1.76, -3.42, 0.2, 0.5, 0.22, WHITE)
		pair("Eye", 0.4, 1.95, -2.85, 0.2, 0.36, 0.22, WHITE)
		tail(2.5, 2.75, 1.6, d, t)
	end

	function MODELS.GiantOctopus()
		local r, l, d = "#D0402F", "#F9BDB4", "#8E2418"
		local navy, wood = "#2F3F7A", "#C98B4B"
		chunk(0, 3.1, 0.2, 2.8, 2.5, 2.6, r)
		face(0.68, 3.1, -1.12, { eye = 0.56 })
		box("Eye", 0, 2.42, -1.12, 0.62, 0.2, 0.12, d)
		box("Glow", 1.02, 3.95, -1.04, 0.5, 0.3, 0.1, "#4FC3FF")
		-- beret
		box("Fin", 0, 4.42, 0.15, 2.5, 0.24, 2.3, INK)
		box("Fin", -0.3, 4.72, 0.2, 3.0, 0.44, 2.7, navy, 0, 0, 9)
		box("Fin", -0.45, 5.02, 0.25, 2.1, 0.34, 1.9, navy, 0, 0, 9)
		box("Fin", -0.5, 5.35, 0.25, 0.24, 0.44, 0.24, navy)
		box("Body", 0, 1.75, 0.2, 2.0, 0.6, 2.0, d)
		-- six arms to stand on
		for i = 0, 5 do
			local a = math.rad(-8 + i * 39.2)
			spoke("Fin", a, 1.25, 1.25, 0.2, 0.86, 0.85, 1.1, r)
			spoke("Fin", a, 2.05, 0.5, 0.2, 0.74, 0.66, 1.2, r)
			spoke("Fin", a, 2.65, 0.75, 0.2, 0.58, 0.8, 0.5, l)
		end
		-- one arm paints, one holds the palette
		for _, sx in { -1, 1 } do
			box("Fin", sx * 1.35, 1.75, -1.1, 1.2, 0.62, 0.66, r, 0, sx * 28, sx * 20)
			box("Fin", sx * 2.05, 2.4, -1.45, 0.56, 1.1, 0.56, r)
			box("Fin", sx * 2.05, 2.95, -1.45, 0.64, 0.4, 0.64, l)
		end
		box("Fin", 2.05, 3.5, -1.62, 0.2, 2.0, 0.2, wood, 14)
		box("Fin", 2.05, 4.6, -1.35, 0.34, 0.34, 0.34, "#D5DEE6", 14)
		box("Glow", 2.05, 5.0, -1.25, 0.46, 0.6, 0.46, "#4FC3FF", 14)
		box("Fin", -2.75, 2.35, -1.95, 1.9, 1.2, 0.2, wood)
		box("Fin", -2.75, 2.35, -1.95, 1.4, 1.6, 0.18, wood)
		for _, q in
			{
				{ -3.4, 2.45, "#FFD23F" },
				{ -3.0, 2.85, "#4FC3FF" },
				{ -2.4, 2.8, "#5BD66A" },
				{ -3.15, 1.95, "#FF7BE5" },
			}
		do
			box("Glow", q[1] :: number, q[2] :: number, -2.08, 0.42, 0.36, 0.12, q[3] :: string)
		end
	end

	function MODELS.Kelpie()
		local g, l, y = "#2F8F3A", "#A5D6A7", "#FFD54F"
		local dark, fresh = "#1F6B2B", "#74C96B"
		chunk(0, 2.35, 0.4, 1.6, 1.5, 2.6, g)
		box("Body", 0, 1.62, 0.4, 1.1, 0.24, 1.9, l)
		-- prancing legs
		pair("Fin", 0.5, 1.0, 1.25, 0.52, 1.5, 0.52, g)
		pair("Fin", 0.5, 0.24, 1.22, 0.68, 0.44, 0.7, y)
		box("Fin", -0.5, 1.0, -0.5, 0.52, 1.5, 0.52, g)
		box("Fin", -0.5, 0.24, -0.53, 0.68, 0.44, 0.7, y)
		box("Fin", 0.5, 1.95, -1.05, 0.52, 0.52, 1.1, g, 14)
		box("Fin", 0.5, 1.6, -1.5, 0.48, 0.8, 0.48, g)
		box("Fin", 0.5, 1.12, -1.52, 0.64, 0.42, 0.66, y)
		-- arched neck and head
		box("Body", 0, 3.35, -0.75, 0.95, 1.6, 1.05, g, -18)
		chunk(0, 4.4, -1.2, 1.6, 1.4, 1.5, g)
		box("Body", 0, 4.05, -2.15, 1.05, 0.72, 0.75, l)
		pair("Eye", 0.26, 4.15, -2.54, 0.16, 0.2, 0.08, dark)
		face(0.5, 4.62, -1.96, { eye = 0.44 })
		pair("Body", 0.55, 5.3, -0.9, 0.34, 0.6, 0.28, g, 0, 0, -12)
		box("Fin", 0.1, 5.12, -1.7, 0.85, 0.36, 0.6, fresh, 0, 0, -10)
		-- kelp mane: long wavy blades in the current, with floats that glow
		for i = 0, 4 do
			local c = if i % 2 == 0 then dark else fresh
			local y0, z0 = 5.15 - i * 0.5, -0.55 + i * 0.16
			local sx = if i % 2 == 0 then 0.3 else -0.3
			box("Fin", sx, y0, z0, 0.72, 0.62, 0.95, c, 14)
			box("Fin", sx * 1.8, y0 + 0.12, z0 + 0.85, 0.58, 0.46, 0.95, c, -16)
			if i < 4 then
				box("Fin", sx * 2.2, y0 + 0.14, z0 + 1.65, 0.4, 0.32, 0.8, c, 18)
				box("Glow", sx * 2.4, y0 - 0.02, z0 + 2.1, 0.3, 0.3, 0.3, y)
			end
		end
		tail(2.6, 1.9, 1.5, fresh, y, g)
		for _, q in { { 2.7, 0.0 }, { 2.3, 0.5 }, { 2.75, 0.95 } } do
			pair("Glow", 0.8, q[1], q[2], 0.1, 0.26, 0.26, y, 45)
		end
	end

	function MODELS.SpiritStag()
		local b, m, y, pale = "#DDFCEB", "#66FFCC", "#FFD54F", "#A8F0D2"
		-- leaps; the legs fade into light
		chunk(0, 2.9, 0.3, 1.5, 1.4, 2.5, b)
		box("Body", 0, 2.22, 0.3, 1.0, 0.26, 1.9, pale)
		pair("Fin", 0.45, 2.45, -1.2, 0.5, 0.5, 1.0, b, 24)
		pair("Fin", 0.45, 2.4, -1.75, 0.42, 0.9, 0.42, pale)
		pair("Glow", 0.45, 1.8, -1.8, 0.34, 0.6, 0.34, m)
		pair("Fin", 0.45, 2.0, 1.45, 0.52, 1.1, 0.56, b, -34)
		pair("Fin", 0.45, 1.35, 1.95, 0.42, 0.9, 0.42, pale, -50)
		pair("Glow", 0.45, 1.0, 2.45, 0.34, 0.34, 0.6, m, 28)
		-- a trail of mist under it
		for i = 0, 3 do
			box(
				"Glow",
				(i % 2 - 0.5) * 0.7,
				0.3 + (i % 2) * 0.22,
				-1.5 + i * 1.15,
				1.5 - i * 0.12,
				0.34,
				1.2,
				if i % 2 == 0 then m else "#C9FFEE"
			)
		end
		-- chest ruff, neck, head
		box("Body", 0, 3.0, -1.0, 1.1, 0.9, 0.5, WHITE)
		box("Body", 0, 3.8, -0.95, 0.95, 1.4, 0.95, b, -16)
		chunk(0, 4.75, -1.4, 1.6, 1.4, 1.5, b)
		box("Body", 0, 4.4, -2.25, 0.95, 0.62, 0.6, WHITE)
		box("Eye", 0, 4.6, -2.56, 0.36, 0.26, 0.16, y)
		face(0.5, 4.95, -2.16, { eye = 0.44 })
		pair("Body", 1.05, 5.0, -1.1, 0.75, 0.36, 0.34, pale, 0, 0, 18)
		-- antlers grow into a ring that holds a small moon
		for i = 0, 4 do
			local a = math.rad(-58 + i * 32)
			pair("Glow", math.cos(a) * 1.35, 7.0 + math.sin(a) * 1.35, -1.2, 0.36, 0.86, 0.36, m, 0, 0, -58 + i * 32)
		end
		pair("Glow", 1.75, 6.75, -1.2, 0.8, 0.26, 0.28, m, 0, 0, 30)
		pair("Glow", 1.5, 7.95, -1.2, 0.8, 0.26, 0.28, m, 0, 0, 48)
		box("Glow", 0, 7.0, -1.2, 1.2, 0.86, 0.6, "#FFF3B8")
		box("Glow", 0, 7.0, -1.2, 0.86, 1.2, 0.64, "#FFF3B8")
		pair("Glow", 0.78, 3.15, 0.1, 0.1, 0.3, 0.3, y, 45)
		pair("Glow", 0.78, 2.85, 0.75, 0.1, 0.3, 0.3, m, 45)
		tail(3.2, 1.75, 1.15, "#8DF5D4", m, b)
	end

	-- 3 Sapphire Reef
	function MODELS.Parrotfish()
		local t, p, d, y = "#2EC4B6", "#FF8FC8", "#1A8A7E", "#FFE066"
		chunk(0, 2.0, 0.2, 2.1, 2.3, 2.9, t)
		box("Body", 0, 0.92, 0.1, 1.4, 0.3, 2.0, y)
		-- round eye patches
		pair("Eye", 0.58, 2.42, -1.27, 0.84, 0.9, 0.12, WHITE)
		face(0.56, 2.4, -1.36, { eye = 0.46, cheek = false })
		-- hooked beak that crunches a coral
		box("Eye", 0, 1.95, -1.65, 1.1, 0.5, 0.95, "#FFF3D6")
		box("Eye", 0, 1.68, -2.12, 0.8, 0.62, 0.36, "#FFE3B0")
		box("Eye", 0, 1.22, -1.5, 0.9, 0.36, 0.75, "#FFE3B0")
		box("Fin", 0.15, 1.5, -1.72, 2.2, 0.3, 0.3, "#FF5C7A", 0, 0, 6)
		box("Fin", 1.12, 1.92, -1.72, 0.28, 0.65, 0.28, "#FF5C7A", 0, 0, -14)
		box("Fin", 0.86, 1.3, -1.72, 0.26, 0.5, 0.26, "#FF5C7A", 0, 0, 24)
		box("Fin", -0.95, 1.7, -1.72, 0.28, 0.6, 0.28, "#FF5C7A", 0, 0, 16)
		-- crest of feathers
		for i = 0, 3 do
			local c = ({ p, y, p, d })[i + 1]
			box("Fin", 0, 3.65 - i * 0.12, -0.75 + i * 0.42, 0.36, 1.15 - i * 0.1, 0.4, c, 14 + i * 15)
		end
		-- feathered fins as wings
		featherWings(0.95, 1.9, 0.0, 1.35, d, p, { 44, 18, -8 })
		pair("Fin", 1.35, 2.15, -0.22, 0.9, 0.5, 0.2, y, 0, 0, 24)
		pair("Body", 1.05, 1.7, 0.65, 0.1, 0.36, 0.36, p)
		pair("Body", 1.05, 2.25, 0.95, 0.1, 0.36, 0.36, y)
		-- long tail feathers
		box("Body", 0, 2.1, 1.8, 0.95, 1.05, 0.6, d)
		for i, c in { p, y, t } do
			local a = -52 + i * 26
			local r = math.rad(a)
			box("Fin", 0, 2.1 - math.sin(r) * 1.1, 1.95 + math.cos(r) * 1.1, 0.4, 0.5, 2.0, c, a)
			box(
				"Fin",
				0,
				2.1 - math.sin(r) * 2.1,
				1.95 + math.cos(r) * 2.1,
				0.46,
				0.62,
				0.5,
				if c == t then p else t,
				a
			)
		end
	end

	function MODELS.Pupfish()
		local b, d, wood = "#D9A066", "#8D5A2B", "#A8703C"
		-- bath day in a wooden tub
		box("Body", 0, 0.95, 0.2, 3.5, 1.6, 2.4, wood)
		box("Body", 0, 0.95, 0.2, 2.6, 1.6, 3.3, wood)
		box("Fin", 0, 0.5, 0.2, 3.6, 0.22, 2.5, "#9AA5B1")
		box("Fin", 0, 0.5, 0.2, 2.7, 0.22, 3.4, "#9AA5B1")
		box("Fin", 0, 1.3, 0.2, 3.6, 0.22, 2.5, "#9AA5B1")
		box("Fin", 0, 1.3, 0.2, 2.7, 0.22, 3.4, "#9AA5B1")
		for i, q in
			{
				{ 1.35, -0.85 },
				{ 1.6, 0.1 },
				{ 1.2, 1.15 },
				{ 0, 1.55 },
				{ -1.3, 1.1 },
				{ -1.6, 0.2 },
				{ -1.3, -0.8 },
				{ 0.05, -1.2 },
			}
		do
			box("Fin", q[1], 1.85 + (i % 2) * 0.12, q[2], 1.05, 0.62, 0.95, if i % 2 == 0 then "#EAF7FF" else WHITE)
		end
		chunk(0, 2.0, 0.2, 1.8, 1.4, 1.7, b)
		pair("Fin", 0.78, 2.0, -1.4, 0.56, 0.46, 0.8, WHITE)
		-- head with a foam wig
		chunk(0, 3.5, -0.3, 2.2, 1.8, 1.8, b)
		box("Body", 0, 3.75, -0.4, 0.46, 1.3, 1.72, WHITE)
		face(0.62, 3.75, -1.24, { eye = 0.5 })
		box("Body", 0, 3.12, -1.35, 1.1, 0.66, 0.52, WHITE)
		box("Eye", 0, 3.34, -1.64, 0.48, 0.32, 0.18, INK)
		box("Eye", 0.14, 2.7, -1.5, 0.4, 0.56, 0.16, "#FF7A9A")
		pair("Fin", 1.25, 3.4, -0.2, 0.36, 1.45, 1.0, d, 0, 0, 14)
		box("Fin", 0, 4.6, -0.3, 1.5, 0.5, 1.4, WHITE)
		box("Fin", 0.15, 5.0, -0.25, 0.95, 0.5, 0.95, "#EAF7FF")
		box("Fin", 0.3, 5.35, -0.2, 0.5, 0.4, 0.5, WHITE)
		-- soap bubbles
		for _, q in
			{ { 1.95, 2.9, -0.7, 0.42 }, { 2.2, 3.7, 0.3, 0.3 }, { -1.9, 3.1, 0.2, 0.46 }, { -1.75, 4.6, -0.2, 0.3 } }
		do
			box("Glow", q[1], q[2], q[3], q[4], q[4], q[4], "#BFF1FF", 0, 30, 30)
		end
		tail(2.5, 1.55, 1.5, d, WHITE, b)
	end

	function MODELS.MoonJellyfish()
		local b, p, f = "#CFE8FF", "#FFB6E1", "#8FC2FF"
		local cap, glow = "#5B6FD8", "#FFF3B8"
		chunk(0, 3.6, 0, 3.2, 2.0, 3.0, b)
		box("Fin", 0, 2.72, 0, 3.4, 0.34, 3.2, f)
		-- fast asleep
		for _, sx in { -1, 1 } do
			box("Eye", sx * 0.72, 3.55, -1.53, 0.76, 0.16, 0.12, INK)
			box("Eye", sx * 1.06, 3.66, -1.53, 0.16, 0.2, 0.12, INK)
			box("Eye", sx * 0.38, 3.66, -1.53, 0.16, 0.2, 0.12, INK)
			box("Eye", sx * 1.05, 3.2, -1.52, 0.5, 0.26, 0.1, PINK)
		end
		box("Eye", 0, 3.18, -1.53, 0.3, 0.3, 0.12, "#5A7FB8")
		for _, q in { { 3.95, -0.5, 0.6 }, { 3.35, 0.35, 0.45 }, { 4.05, 0.75, 0.36 } } do
			pair("Body", 1.6, q[1], q[2], 0.1, q[3], q[3], "#A9D0F7")
		end
		-- nightcap that flops to one side
		box("Fin", 0.1, 4.72, 0, 2.3, 0.44, 2.2, WHITE)
		box("Fin", 0, 5.1, 0, 1.9, 0.6, 1.8, cap)
		box("Fin", -0.25, 5.6, 0, 1.4, 0.6, 1.35, "#7387EE")
		box("Fin", -0.8, 5.95, 0, 1.2, 0.6, 0.95, cap, 0, 0, 20)
		box("Fin", -1.6, 5.6, 0, 1.0, 0.5, 0.7, "#7387EE", 0, 0, 58)
		star(-2.05, 4.85, -0.2, 0.75, glow)
		-- Z Z
		for _, q in { { 1.75, 5.2, 0.8 }, { 2.4, 6.3, 0.55 } } do
			local s = q[3]
			box("Glow", q[1], q[2] + s * 0.5, -0.6, s, s * 0.24, 0.2, WHITE)
			box("Glow", q[1], q[2], -0.58, s * 1.1, s * 0.24, 0.2, WHITE, 0, 0, 45)
			box("Glow", q[1], q[2] - s * 0.5, -0.6, s, s * 0.24, 0.2, WHITE)
		end
		for i = 0, 5 do
			local a = (i + 0.5) / 6 * math.pi * 2
			local x, z = math.cos(a) * 1.3, math.sin(a) * 1.2
			box("Fin", x, 1.95, z, 0.34, 1.4, 0.34, f)
			box("Glow", x * 1.1, 1.0 - (i % 2) * 0.25, z * 1.1, 0.4, 0.8, 0.4, "#D6F0FF")
		end
		for i = -1, 1 do
			box("Fin", i * 0.6, 1.8, i * 0.1, 0.56, 1.7, 0.5, p)
			box("Fin", i * 0.72, 0.75, i * 0.1 + 0.1, 0.5, 0.9, 0.44, "#FFD3EE")
		end
	end

	function MODELS.Catfish()
		local o, d, y1, y2 = "#FFA726", "#E65100", "#4FA8E8", "#8FD0FF"
		-- balances on a ball of yarn
		box("Body", 0, 1.5, 0.1, 3.0, 2.0, 2.0, y1)
		box("Body", 0, 1.5, 0.1, 2.0, 3.0, 2.0, y1)
		box("Body", 0, 1.5, 0.1, 2.0, 2.0, 3.0, y1)
		box("Body", 0, 1.5, 0.1, 2.6, 2.6, 1.7, "#3D93D6")
		box("Body", 0, 1.5, 0.1, 1.7, 2.6, 2.6, "#3D93D6")
		box("Body", 0, 1.5, 0.1, 2.6, 1.7, 2.6, "#3D93D6")
		for i = -1, 1 do
			local c = math.sqrt(0.5) * i * 0.6
			box("Fin", -c, 1.5 + c, -1.4, 2.0 - math.abs(i) * 0.5, 0.24, 0.14, y2, 0, 0, 45)
			pair("Fin", 1.5, 1.5 + c, 0.1 + c, 0.14, 0.24, 2.0 - math.abs(i) * 0.5, y2, 45)
		end
		box("Fin", 1.75, 0.14, -0.7, 1.2, 0.24, 0.24, y2, 0, 30)
		box("Fin", 2.35, 0.14, -1.25, 0.24, 0.24, 0.9, y2)
		box("Fin", 1.95, 0.14, -1.7, 0.95, 0.24, 0.24, y2, 0, -14)
		-- the cat
		chunk(0, 3.75, 0.6, 1.6, 1.4, 2.2, o)
		band(3.75, 0.55, 1.6, 1.4, 0.3, d)
		band(3.75, 1.15, 1.6, 1.4, 0.3, d)
		pair("Fin", 0.62, 3.05, -0.55, 0.5, 0.9, 0.6, o)
		pair("Fin", 0.62, 2.85, -1.05, 0.58, 0.42, 0.8, WHITE)
		pair("Fin", 0.68, 3.05, 1.2, 0.56, 0.6, 0.8, o)
		chunk(0, 4.75, -0.8, 2.3, 1.8, 1.7, o)
		face(0.62, 5.0, -1.68, { eye = 0.5 })
		pair("Body", 0.28, 4.36, -1.75, 0.58, 0.48, 0.34, WHITE)
		box("Eye", 0, 4.66, -1.82, 0.32, 0.22, 0.2, "#FF6F91")
		for _, q in { { 4.48, 8 }, { 4.18, -10 } } do
			pair("Eye", 1.15, q[1], -1.66, 1.1, 0.12, 0.12, WHITE, 0, 0, q[2])
		end
		pair("Body", 0.75, 5.8, -0.65, 0.76, 0.6, 0.5, o)
		pair("Body", 0.86, 6.2, -0.62, 0.42, 0.42, 0.34, d)
		pair("Fin", 0.75, 5.8, -0.93, 0.4, 0.4, 0.1, PINK)
		box("Body", 0, 5.65, -0.9, 0.36, 0.14, 1.1, d)
		tail(4.2, 1.95, 1.35, d, WHITE, o)
	end

	function MODELS.BunnyRay()
		local w, p, g = "#F8F8FF", "#FFB3C6", "#C3CEDA"
		chunk(0, 1.55, 0.35, 1.9, 1.7, 2.0, w)
		-- ray wings, spread in a leap
		tiltedWings(0.6, 1.75, 0.55, 24, 52, {
			{ 0.9, 0, 1.5, 2.7, 0.42, w },
			{ 1.9, 0.25, 0.9, 2.1, 0.36, "#FFD3DF" },
			{ 2.6, 0.55, 0.75, 1.45, 0.32, p },
			{ 3.1, 0.85, 0.5, 0.8, 0.3, g },
			{ 1.15, -0.2, 0.55, 0.55, 0.52, p },
			{ 1.2, 0.65, 0.4, 0.4, 0.52, p },
		})
		-- head with huge ears, one folded
		chunk(0, 3.0, -0.6, 2.2, 1.7, 1.8, w)
		face(0.6, 3.2, -1.53, { eye = 0.5 })
		box("Eye", 0, 2.88, -1.58, 0.34, 0.26, 0.22, "#FF7A9A")
		box("Eye", 0, 2.4, -1.54, 0.46, 0.38, 0.16, WHITE)
		box("Eye", 0, 2.4, -1.64, 0.06, 0.38, 0.04, INK)
		box("Body", 0.6, 4.85, -0.4, 0.72, 2.3, 0.42, w, 0, 0, -8)
		box("Fin", 0.6, 4.85, -0.64, 0.4, 1.8, 0.1, p, 0, 0, -8)
		box("Body", -0.6, 4.4, -0.4, 0.72, 1.3, 0.42, w, 0, 0, 10)
		box("Fin", -0.6, 4.4, -0.64, 0.4, 0.95, 0.1, p, 0, 0, 10)
		box("Body", -1.15, 4.85, -0.42, 1.3, 0.66, 0.44, w, 0, 0, 24)
		box("Fin", -1.2, 4.83, -0.67, 0.95, 0.36, 0.1, p, 0, 0, 24)
		-- carrot
		box("Fin", 0.1, 1.72, -1.2, 1.1, 0.62, 0.6, "#FF8A2B", 0, 0, 28)
		box("Fin", -0.52, 1.38, -1.2, 0.5, 0.42, 0.42, "#FF8A2B", 0, 0, 28)
		box("Fin", 0.75, 2.12, -1.2, 0.5, 0.26, 0.26, "#4CC25A", 0, 0, 58)
		box("Fin", 0.88, 1.98, -1.2, 0.5, 0.26, 0.28, "#4CC25A", 0, 0, 10)
		pair("Fin", 0.62, 1.6, -1.05, 0.5, 0.5, 0.75, w, 0, 18)
		-- big feet show their pads
		pair("Fin", 0.72, 0.62, -0.85, 0.85, 1.0, 0.5, w, 0, -10)
		pair("Fin", 0.72, 0.48, -1.12, 0.46, 0.42, 0.08, p, 0, -10)
		chunk(0, 1.5, 1.55, 0.95, 0.95, 0.9, WHITE)
		for i = 0, 3 do
			box("Fin", 0, 1.1 + i * i * 0.12, 1.9 + i * 0.55, 0.36, 0.36, 0.7, if i == 3 then p else g, -i * 14)
		end
	end

	function MODELS.HammerheadShark()
		local g, l, d, y = "#7D8C99", "#E8EEF2", "#3F4C5A", "#FFC93C"
		chunk(0, 2.1, 0.9, 2.1, 2.1, 3.6, g)
		box("Body", 0, 1.08, 0.8, 1.4, 0.3, 2.8, l)
		-- the hammer
		box("Body", 0, 2.5, -1.35, 4.2, 1.25, 1.3, g)
		box("Body", 0, 2.5, -1.35, 3.5, 1.4, 1.4, g)
		pair("Body", 2.2, 2.5, -1.35, 0.8, 1.6, 1.6, d)
		pair("Body", 2.62, 2.5, -1.35, 0.14, 1.2, 1.2, "#5A6977")
		face(1.25, 2.6, -2.08, { eye = 0.5 })
		box("Eye", 0, 2.42, -2.1, 0.26, 0.16, 0.1, d)
		-- a plank with nails between the teeth
		box("Eye", 0, 1.6, -1.35, 1.7, 0.7, 1.1, "#7A2636")
		box("Body", 0, 1.12, -1.4, 1.7, 0.36, 1.3, l)
		box("Fin", 0, 1.5, -1.95, 3.0, 0.42, 0.36, "#C98B4B", 0, 0, 5)
		box("Fin", 0, 1.52, -2.14, 2.7, 0.08, 0.06, "#8A5A34", 0, 0, 5)
		for i = -1, 1 do
			box("Eye", i * 0.5, 1.78, -2.12, 0.3, 0.36, 0.16, WHITE)
		end
		pair("Eye", 0.36, 1.32, -2.14, 0.28, 0.3, 0.16, WHITE)
		-- hard hat
		box("Fin", 0, 3.28, -1.4, 2.0, 0.2, 1.9, y)
		chunk(0, 3.62, -1.25, 1.6, 0.9, 1.45, y)
		box("Fin", 0, 3.75, -1.25, 0.36, 0.95, 1.55, "#FFE27A")
		box("Glow", 0, 3.62, -2.02, 0.44, 0.44, 0.2, "#FFFBE0")
		-- tool belt
		band(2.1, 1.0, 2.1, 2.1, 0.46, "#8A5A34", 0.12)
		pair("Fin", 1.18, 1.75, 1.0, 0.3, 0.7, 0.75, "#A86E3E")
		pair("Fin", 1.24, 2.3, 0.88, 0.16, 0.75, 0.16, RED)
		pair("Fin", 1.24, 2.7, 0.88, 0.2, 0.26, 0.6, l)
		box("Fin", 0, 3.4, 1.55, 0.38, 0.75, 1.4, g)
		box("Fin", 0, 4.0, 1.85, 0.34, 0.65, 0.95, g)
		box("Fin", 0, 4.5, 2.1, 0.3, 0.5, 0.5, d)
		sideFins(1.0, 1.4, 0.35, 1.7, g, d)
		tail(2.2, 2.9, 1.6, g, d)
	end

	function MODELS.PeacockFish()
		local b, m, y = "#1F6FD6", "#00E5A0", "#FFD54F"
		chunk(0, 1.75, 0, 1.6, 1.7, 1.9, b)
		box("Body", 0, 2.8, -0.5, 0.9, 1.1, 0.9, b)
		chunk(0, 3.7, -0.7, 1.7, 1.5, 1.5, b)
		pair("Eye", 0.46, 3.86, -1.46, 0.66, 0.76, 0.12, WHITE)
		face(0.45, 3.86, -1.54, { eye = 0.42, cheek = false })
		box("Eye", 0, 3.42, -1.68, 0.5, 0.36, 0.6, y)
		for i = -1, 1 do
			box("Fin", i * 0.3, 4.65, -0.7, 0.14, 0.7, 0.14, b, 0, 0, -i * 20)
			box("Glow", i * 0.46, 5.08 - math.abs(i) * 0.06, -0.7, 0.36, 0.36, 0.3, m, 0, 0, 45)
		end
		-- two rows of feathers, each with an eye
		for i = 0, 8 do
			local a = (i - 4) * 25
			local t = math.rad(a)
			local z = 1.0 + (i % 2) * 0.12
			local sx, sy = math.sin(t), math.cos(t)
			box(
				"Fin",
				sx * 1.9,
				2.0 + sy * 1.9,
				z,
				0.95,
				3.0,
				0.14,
				if i % 2 == 0 then "#12805F" else "#1AA37A",
				0,
				0,
				-a
			)
			box("Glow", sx * 3.35, 2.0 + sy * 3.35, z - 0.04, 1.05, 1.05, 0.2, m, 0, 0, -a + 45)
			box("Fin", sx * 3.35, 2.0 + sy * 3.35, z - 0.12, 0.62, 0.62, 0.2, "#1546A0", 0, 0, -a + 45)
			box("Glow", sx * 3.35, 2.0 + sy * 3.35, z - 0.2, 0.28, 0.28, 0.2, y, 0, 0, -a + 45)
		end
		for i = 0, 3 do
			local a = (i - 1.5) * 44
			local t = math.rad(a)
			box("Fin", math.sin(t) * 1.95, 2.0 + math.cos(t) * 1.95, 0.72, 0.62, 0.62, 0.14, y, 0, 0, -a + 45)
		end
		pair("Fin", 0.95, 1.75, 0.1, 0.26, 0.9, 1.3, y, 0, 0, 14)
		pair("Fin", 0.4, 0.6, -0.1, 0.26, 0.8, 0.26, y)
		pair("Fin", 0.4, 0.14, -0.3, 0.6, 0.24, 0.8, y)
	end

	function MODELS.AzureReefDragon()
		local b, m, y, sky = "#1E90FF", "#7FFFD4", "#FFD23F", "#46A8FF"
		-- rises out of its own loop
		tube(11, 1.45, 0.7, function(t)
			return math.sin(t * 6.6) * 0.75, 3.9 - 7.6 * t + 6.4 * t * t + math.max(0, t - 0.55) * 2.6, -0.6 + 4.2 * t
		end, b, { belly = m, crest = y, crestH = 0.75, every = 3, alt = sky })
		-- head
		chunk(0, 4.9, -1.15, 2.2, 1.7, 1.9, b)
		face(0.62, 5.2, -2.11, { eye = 0.52, brow = y })
		box("Body", 0, 4.55, -2.35, 1.5, 0.66, 0.85, sky)
		box("Body", 0, 4.12, -2.2, 1.25, 0.26, 0.7, m)
		pair("Eye", 0.38, 4.7, -2.8, 0.2, 0.2, 0.1, "#0D4A99")
		pair("Fin", 1.15, 4.35, -2.6, 1.1, 0.18, 0.18, y, 0, 24, -24)
		pair("Fin", 0.62, 6.0, -0.7, 0.36, 1.1, 0.36, y, 18, 0, -10)
		pair("Fin", 0.8, 6.8, -0.4, 0.3, 0.9, 0.3, y, 34, 0, -14)
		pair("Fin", 1.1, 6.25, -0.75, 0.8, 0.28, 0.28, y, 0, 0, 34)
		pair("Fin", 1.4, 6.65, -0.75, 0.26, 0.5, 0.26, y)
		-- frills
		for i, a in { 34, 4, -26 } do
			local r = math.rad(a)
			pair("Fin", 1.0 + math.cos(r) * 0.6, 4.85 + math.sin(r) * 0.6, -0.55 + i * 0.05, 1.2, 0.42, 0.2, m, 0, 0, a)
		end
		-- a pearl in its claws
		pair("Fin", 0.7, 2.75, -1.35, 0.44, 0.44, 1.3, sky, -8, 22)
		pair("Fin", 0.5, 2.6, -1.95, 0.5, 0.36, 0.4, y)
		box("Glow", 0, 2.85, -2.05, 0.9, 0.62, 0.9, "#E4FFF6")
		box("Glow", 0, 2.85, -2.05, 0.62, 0.92, 0.94, "#E4FFF6")
		-- tail fan
		for _, a in { -50, -10, 30 } do
			local r = math.rad(a)
			box(
				"Glow",
				0,
				3.75 - math.sin(r) * 0.6,
				3.8 + math.cos(r) * 0.6,
				0.26,
				0.5,
				1.2,
				if a == -10 then y else m,
				a
			)
		end
	end

	-- 4 Sunken Shipwreck
	function MODELS.Barracuda()
		local s, l, d = "#AEBECB", "#F0F4F6", "#4F5D69"
		chunk(0, 1.9, 0.6, 1.8, 1.8, 3.2, s)
		box("Body", 0, 1.06, 0.7, 1.0, 0.18, 2.8, l)
		for i = 0, 3 do
			pair("Body", 0.91, 2.1, -0.35 + i * 0.56, 0.1, 0.8, 0.3, d, 14)
		end
		chunk(0, 2.3, -1.4, 2.0, 1.7, 1.8, s)
		face(0.54, 2.45, -2.32, { eye = 0.48, cheek = false, brow = d })
		-- underbite
		box("Body", 0, 1.85, -2.75, 1.3, 0.44, 1.1, s)
		box("Body", 0, 1.16, -2.7, 1.4, 0.36, 1.6, d)
		box("Eye", 0, 1.5, -2.45, 1.1, 0.5, 1.0, "#7A2636")
		pair("Eye", 0.52, 1.5, -3.32, 0.24, 0.6, 0.22, WHITE)
		box("Eye", 0.18, 1.44, -3.34, 0.24, 0.42, 0.22, GOLD)
		box("Eye", -0.18, 1.44, -3.34, 0.24, 0.42, 0.22, WHITE)
		-- cutlass between the jaws
		box("Fin", 0.35, 1.62, -2.95, 2.5, 0.42, 0.16, "#DDEBF5", 0, 0, 3)
		box("Fin", 1.75, 1.8, -2.95, 0.75, 0.36, 0.15, "#DDEBF5", 0, 0, 24)
		box("Glow", 0.55, 1.42, -2.95, 2.0, 0.1, 0.2, "#FFFFFF", 0, 0, 3)
		box("Fin", -0.98, 1.55, -2.95, 0.22, 0.95, 0.5, GOLD)
		box("Fin", -1.4, 1.53, -2.95, 0.75, 0.26, 0.28, "#8A5A34")
		box("Fin", -1.82, 1.51, -2.95, 0.3, 0.42, 0.42, GOLD)
		-- bandana
		box("Fin", 0, 3.06, -1.45, 2.12, 0.42, 1.9, RED)
		box("Fin", 0, 3.34, -1.4, 1.7, 0.36, 1.5, RED)
		for _, q in { { -0.65, -2.41 }, { 0, -2.41 }, { 0.65, -2.41 } } do
			box("Fin", q[1], 3.06, q[2], 0.22, 0.22, 0.06, WHITE)
		end
		pair("Fin", 1.07, 3.06, -1.2, 0.06, 0.22, 0.22, WHITE)
		box("Fin", 0.85, 3.0, -0.4, 0.5, 0.42, 0.42, "#B81F2B")
		box("Fin", 1.0, 2.75, 0.15, 0.2, 0.42, 1.0, RED, 24, 18)
		box("Fin", 1.0, 3.12, 0.15, 0.2, 0.4, 0.9, RED, -10, 18)
		-- swept fins
		box("Fin", 0, 3.0, 0.5, 0.32, 1.0, 0.8, d, 28)
		box("Fin", 0, 2.95, 1.45, 0.3, 0.8, 0.65, d, 28)
		sideFins(0.8, 1.35, 0.1, 1.4, d, l)
		tail(1.9, 2.4, 1.6, d, l, s)
	end

	function MODELS.PollyParrot()
		local g, r, y = "#2ECC40", "#FF3B30", "#FFD700"
		local wood, wood2, gold = "#8A5A34", "#6B4226", "#E0A92E"
		-- its own treasure chest
		box("Body", 0, 0.7, 0.1, 2.9, 1.3, 1.9, wood)
		box("Body", 0, 0.7, 0.1, 2.98, 0.14, 1.98, wood2)
		pair("Body", 1.05, 0.72, 0.1, 0.34, 1.42, 2.06, gold)
		box("Fin", 0, 1.05, -0.92, 0.6, 0.6, 0.16, gold)
		box("Eye", 0, 1.0, -1.02, 0.16, 0.26, 0.06, INK)
		box("Body", 0, 1.85, 1.35, 2.9, 1.5, 0.5, wood, 16)
		pair("Body", 1.05, 1.85, 1.33, 0.34, 1.6, 0.62, gold, 16)
		box("Glow", 0, 1.42, 0.05, 2.5, 0.3, 1.5, y)
		pair("Glow", 0.95, 1.65, -0.3, 0.5, 0.3, 0.5, "#FFE97A", 0, 30)
		box("Glow", 0.75, 1.68, 0.4, 0.4, 0.4, 0.4, "#FF5A8A", 45, 0, 45)
		box("Glow", 1.6, 0.14, -0.95, 0.5, 0.16, 0.5, y, 0, 20)
		box("Glow", -1.35, 0.14, -1.2, 0.5, 0.16, 0.5, y, 0, 50)
		-- the parrot
		chunk(0, 2.75, -0.1, 1.5, 1.6, 1.4, g)
		box("Body", 0, 2.7, -0.82, 0.95, 1.0, 0.2, y)
		pair("Fin", 0.4, 1.72, -0.55, 0.42, 0.3, 0.6, "#F2A900")
		chunk(0, 4.1, -0.35, 1.8, 1.5, 1.5, r)
		pair("Eye", 0.5, 4.25, -1.1, 0.68, 0.8, 0.14, WHITE)
		face(0.5, 4.27, -1.18, { eye = 0.44, cheek = false })
		box("Eye", 0, 4.05, -1.45, 0.66, 0.46, 0.8, y)
		box("Eye", 0, 3.7, -1.68, 0.5, 0.44, 0.36, "#F2A900")
		box("Eye", 0, 3.66, -1.25, 0.46, 0.24, 0.42, INK)
		for i = 0, 2 do
			box("Fin", 0, 5.1 - i * 0.05, -0.5 + i * 0.4, 0.34, 0.9, 0.36, if i == 1 then y else r, 14 + i * 18)
		end
		-- wings thrown open, one row of feathers per color
		featherWings(0.65, 2.75, 0.1, 1.5, r, y, { 52, 28, 4 })
		pair("Fin", 1.25, 3.0, -0.1, 1.2, 0.55, 0.24, g, 0, 0, 32)
		tail(3.0, 0.95, 1.1, r, y, g)
	end

	function MODELS.BilgeRat()
		local g, p, d, wood, steel = "#9A9AA3", "#FFB3C6", "#5E5E69", "#8A5A34", "#4B5563"
		-- pops out of a barrel with stolen cheese
		box("Body", 0, 1.35, 0.2, 2.5, 2.7, 1.9, wood)
		box("Body", 0, 1.35, 0.2, 1.9, 2.7, 2.5, wood)
		box("Body", 0, 1.35, 0.2, 2.8, 1.4, 2.1, "#A06A3F")
		box("Body", 0, 1.35, 0.2, 2.1, 1.4, 2.8, "#A06A3F")
		for _, y in { 0.45, 2.3 } do
			box("Fin", 0, y, 0.2, 2.66, 0.28, 2.06, steel)
			box("Fin", 0, y, 0.2, 2.06, 0.28, 2.66, steel)
		end
		box("Fin", 0, 1.35, -1.24, 0.6, 0.6, 0.12, INK)
		box("Eye", 0, 1.35, -1.34, 0.3, 0.3, 0.1, "#FFD23F")
		chunk(0, 3.0, 0.2, 1.6, 1.2, 1.5, g)
		-- head
		chunk(0, 4.3, -0.1, 2.0, 1.65, 1.7, g)
		face(0.55, 4.6, -0.98, { eye = 0.46 })
		box("Body", 0, 4.05, -1.2, 1.05, 0.66, 0.75, "#B4B4BE")
		box("Eye", 0, 4.25, -1.66, 0.46, 0.4, 0.32, "#FF7A9A")
		box("Eye", 0, 3.66, -1.4, 0.44, 0.46, 0.18, WHITE)
		box("Eye", 0, 3.66, -1.5, 0.06, 0.46, 0.04, d)
		pair("Fin", 1.0, 4.05, -1.35, 0.95, 0.11, 0.11, d, 0, 0, 8)
		pair("Body", 1.15, 5.35, 0.1, 1.3, 1.3, 0.34, g, 0, 0, -10)
		pair("Fin", 1.15, 5.35, -0.1, 0.88, 0.88, 0.12, p, 0, 0, -10)
		-- cheese held high, a paw on the rim
		box("Fin", 1.35, 3.2, -0.4, 1.0, 0.46, 0.5, g, 0, 0, 24)
		box("Fin", 1.9, 3.65, -0.45, 0.46, 0.8, 0.5, g)
		box("Fin", 1.9, 4.1, -0.5, 0.52, 0.34, 0.56, p)
		box("Fin", 2.1, 4.6, -0.5, 1.7, 0.7, 0.8, "#FFD23F")
		box("Fin", 2.35, 5.1, -0.5, 1.2, 0.5, 0.8, "#FFD23F")
		box("Fin", 2.65, 5.45, -0.5, 0.6, 0.4, 0.8, "#FFD23F")
		box("Fin", 1.7, 4.65, -0.92, 0.3, 0.3, 0.08, "#D9981E")
		box("Fin", 2.45, 4.95, -0.92, 0.4, 0.4, 0.08, "#D9981E")
		box("Fin", 2.6, 4.45, -0.92, 0.22, 0.22, 0.08, "#D9981E")
		box("Fin", -0.95, 2.85, -0.8, 0.5, 0.46, 0.7, g)
		box("Fin", -0.95, 2.72, -1.12, 0.56, 0.42, 0.3, p)
		-- tail through the bung hole
		box("Fin", 0, 1.3, 1.95, 0.4, 0.4, 0.9, p)
		tail(1.6, 2.5, 1.15, d, p, p)
	end

	function MODELS.ElectricRay()
		local b, l, d, cream = "#E0B93C", "#FFF59A", "#6A5A1A", "#FFF8D8"
		chunk(0, 1.6, 0.4, 2.1, 1.1, 3.0, b)
		box("Body", 0, 1.08, 0.3, 1.4, 0.24, 2.4, cream)
		chunk(0, 1.95, -1.2, 2.3, 1.7, 1.5, b)
		face(0.64, 2.1, -1.97, { eye = 0.52, mouth = d })
		-- jagged wings with a bolt on each
		tiltedWings(0.7, 1.6, 0.4, 24, 42, {
			{ 0.8, -0.1, 1.5, 2.8, 0.46, b },
			{ 1.85, 0.35, 0.95, 2.3, 0.42, "#D1A62C" },
			{ 2.55, -0.05, 0.7, 1.8, 0.38, b },
			{ 3.1, 0.45, 0.65, 1.3, 0.36, d },
			{ 3.55, 0.1, 0.5, 0.75, 0.34, d },
			{ 1.0, -0.55, 0.9, 0.3, 0.6, l, "Glow" },
			{ 1.4, -0.2, 0.3, 0.9, 0.6, l, "Glow" },
			{ 1.8, 0.2, 1.0, 0.3, 0.6, l, "Glow" },
			{ 2.25, 0.5, 0.3, 0.8, 0.6, l, "Glow" },
		})
		-- coils on its back with an arc between them
		for i = 0, 2 do
			pair("Fin", 0.85, 2.75 + i * 0.36, -0.35, 0.72 - i * 0.1, 0.2, 0.72 - i * 0.1, "#C9712E")
		end
		pair("Fin", 0.85, 3.1, -0.35, 0.34, 1.2, 0.34, d)
		pair("Glow", 0.85, 3.95, -0.35, 0.58, 0.58, 0.58, l)
		for i, q in { { -0.48, 4.12, 34 }, { -0.16, 4.12, -34 }, { 0.16, 4.12, 34 }, { 0.48, 4.12, -34 } } do
			box("Glow", q[1], q[2], -0.35 + (i % 2) * 0.02, 0.46, 0.15, 0.16, WHITE, 0, 0, q[3])
		end
		-- the tail is a cord with a plug
		local ty, tz = 1.6, 1.7
		for i = 0, 5 do
			local a = math.rad(i * 17)
			ty, tz = ty + math.sin(a) * 0.5, tz + math.cos(a) * 0.5
			box("Fin", 0, ty, tz, 0.44, 0.44, 0.68, if i % 2 == 0 then d else b, -i * 17)
		end
		box("Fin", 0, ty + 0.6, tz, 1.1, 0.9, 0.8, d)
		box("Fin", 0, ty + 1.1, tz, 1.3, 0.2, 0.95, b)
		pair("Glow", 0.32, ty + 1.5, tz, 0.22, 0.65, 0.3, l)
	end

	function MODELS.SeaGoat()
		local b, d, f, f2 = "#D6C5A2", "#5D4037", "#3E9C94", "#58B8AE"
		chunk(0, 2.0, -0.1, 1.9, 1.7, 1.9, b)
		pair("Fin", 0.55, 0.85, -0.55, 0.56, 1.4, 0.58, b)
		pair("Fin", 0.55, 0.22, -0.58, 0.68, 0.44, 0.72, d)
		-- fish tail that stands up
		box("Body", 0, 1.65, 1.0, 1.6, 1.4, 0.9, f)
		box("Body", 0, 1.15, 1.7, 1.4, 1.2, 0.9, f2)
		box("Body", 0, 0.95, 2.45, 1.2, 1.05, 0.95, f)
		box("Body", 0, 1.5, 3.05, 0.98, 1.2, 0.8, f2)
		box("Body", 0, 2.4, 3.2, 0.76, 1.0, 0.66, f)
		pair("Fin", 0.75, 3.3, 3.22, 1.5, 0.5, 0.4, f2, 0, 0, 40)
		pair("Fin", 1.4, 3.95, 3.24, 0.66, 0.6, 0.44, GOLD, 0, 0, 40)
		pair("Fin", 1.0, 1.4, 1.6, 0.8, 0.26, 0.8, f, 0, -25, -20)
		-- head
		box("Body", 0, 2.95, -0.75, 1.1, 0.9, 1.0, b)
		chunk(0, 3.8, -1.1, 1.8, 1.6, 1.6, b)
		box("Body", 0, 3.42, -2.05, 1.1, 0.7, 0.55, WHITE)
		box("Eye", 0, 3.62, -2.34, 0.4, 0.22, 0.14, d)
		face(0.52, 4.05, -1.92, { eye = 0.46 })
		-- braided beard
		box("Fin", 0, 2.85, -2.0, 0.66, 0.6, 0.42, WHITE)
		box("Fin", 0, 2.5, -2.0, 0.46, 0.16, 0.46, GOLD)
		box("Fin", 0, 2.2, -2.0, 0.5, 0.5, 0.38, WHITE)
		box("Fin", 0, 1.9, -2.0, 0.34, 0.16, 0.42, GOLD)
		box("Fin", 0, 1.65, -2.0, 0.32, 0.4, 0.32, WHITE)
		-- the horns are two big sea shells
		for _, h in
			{
				{ 1.9, 0.6, 1.15, d },
				{ 1.35, 0.72, 1.18, "#E9D3A8" },
				{ 0.85, 0.84, 1.21, "#8A6350" },
				{ 0.4, 0.98, 1.24, GOLD },
			}
		do
			local s, w, x, c = h[1] :: number, h[2] :: number, h[3] :: number, h[4] :: string
			pair("Body", x, 4.55, -0.55, w, s, s, c)
			pair("Body", x + 0.01, 4.55, -0.55, w - 0.04, s, s, c, 45)
		end
		pair("Body", 0.6, 4.75, -0.8, 0.7, 0.55, 0.7, d)
		pair("Body", 1.15, 3.65, -1.15, 0.56, 0.6, 0.9, "#8A6350", 24)
		pair("Body", 1.15, 3.6, -1.75, 0.7, 0.8, 0.34, "#E9D3A8", 24)
	end

	function MODELS.WalrusPirate()
		local b, c, d, wood = "#9A776B", "#FFF8E1", "#3E2723", "#A8683A"
		chunk(0, 1.75, 0.7, 2.9, 2.7, 2.9, b)
		band(1.75, 0.6, 2.9, 2.7, 0.5, d, 0.05)
		chunk(0, 3.95, -0.3, 2.6, 2.0, 2.0, b)
		-- one eye, one patch
		box("Eye", 0.62, 4.2, -1.33, 0.5, 0.64, 0.14, INK)
		box("Eye", 0.53, 4.36, -1.39, 0.2, 0.2, 0.1, WHITE)
		box("Eye", -0.62, 4.2, -1.35, 0.74, 0.72, 0.16, INK)
		box("Eye", 0, 4.5, -1.3, 2.2, 0.17, 0.12, INK, 0, 0, -8)
		pair("Body", 0.44, 3.45, -1.55, 0.86, 0.68, 0.6, c)
		box("Eye", 0, 3.84, -1.66, 0.54, 0.34, 0.34, d)
		pair("Eye", 0.46, 2.75, -1.7, 0.36, 0.9, 0.34, WHITE)
		box("Eye", -0.46, 2.36, -1.7, 0.4, 0.3, 0.38, GOLD)
		-- captain's hat with a plume
		box("Fin", 0, 5.0, -0.3, 3.3, 0.26, 2.3, INK)
		box("Fin", 0, 5.45, -0.2, 2.0, 0.9, 1.6, INK)
		box("Fin", 0, 5.55, -1.25, 2.6, 0.95, 0.28, INK, -12)
		box("Fin", 0, 6.05, -1.15, 2.7, 0.16, 0.36, GOLD, -12)
		pair("Fin", 1.55, 5.4, -0.3, 0.26, 0.75, 1.9, INK, 0, 0, -16)
		box("Eye", 0, 5.58, -1.44, 0.6, 0.5, 0.14, WHITE, -12)
		pair("Eye", 0.14, 5.6, -1.54, 0.15, 0.18, 0.06, INK, -12)
		box("Fin", 1.0, 6.4, 0.0, 0.4, 1.2, 0.6, RED, 18, 0, -12)
		box("Fin", 1.2, 6.85, 0.5, 0.36, 0.6, 1.0, "#FF6A6A", 24, 0, -12)
		-- steers a ship's wheel
		for i = 0, 7 do
			local a = i * 45
			local r = math.rad(a)
			box("Fin", math.cos(r) * 1.05, 1.45 + math.sin(r) * 1.05, -2.0, 0.34, 0.9, 0.34, wood, 0, 0, a)
		end
		for i = 0, 3 do
			box("Fin", 0, 1.45, -2.0 + i * 0.012, 3.1, 0.2, 0.2, d, 0, 0, i * 45 + 22.5)
		end
		box("Fin", 0, 1.45, -2.08, 0.62, 0.62, 0.4, GOLD, 0, 0, 45)
		box("Fin", 0, 0.7, -1.45, 0.6, 1.4, 0.6, wood)
		-- flipper and hook hold the wheel
		box("Fin", 1.6, 2.15, -1.0, 0.7, 0.5, 1.8, b, -10, 14)
		box("Fin", -1.6, 2.15, -0.75, 0.75, 0.75, 1.1, d, 0, -10)
		box("Eye", -1.5, 2.2, -1.55, 0.22, 0.22, 0.7, "#D5DEE6")
		box("Eye", -1.5, 2.45, -1.95, 0.24, 0.7, 0.24, "#D5DEE6")
		box("Eye", -1.5, 2.75, -1.7, 0.23, 0.22, 0.4, "#D5DEE6")
		fluke(0.75, 2.3, 1.4, b, d)
	end

	function MODELS.KrakenSquid()
		local r, l, d = "#C42D25", "#FF8A80", "#6E1510"
		local wood, wood2 = "#8A5A34", "#5E3B22"
		chunk(0, 3.4, 0.1, 2.6, 2.3, 2.4, r)
		box("Body", 0, 4.8, 0.15, 2.0, 0.8, 1.9, r)
		box("Body", 0, 5.5, 0.2, 1.4, 0.8, 1.3, "#A8231C")
		box("Body", 0, 6.1, 0.25, 0.8, 0.6, 0.72, d)
		pair("Fin", 1.35, 5.3, 0.3, 1.2, 1.1, 0.34, d, 0, 0, -30)
		face(0.64, 3.2, -1.12, { eye = 0.56, cheek = false, brow = d })
		box("Eye", 0, 2.55, -1.1, 0.9, 0.36, 0.24, d)
		pair("Eye", 0.22, 2.62, -1.24, 0.24, 0.24, 0.1, WHITE)
		pair("Glow", 0.42, 4.85, -0.82, 0.34, 0.34, 0.1, l, 0, 0, 45)
		box("Body", 0, 2.1, 0.1, 2.0, 0.6, 1.9, d)
		for i = 0, 5 do
			local a = (i + 0.5) / 6 * math.pi * 2
			spoke("Fin", a, 1.05, 1.5, 0.1, 0.72, 1.1, 0.72, r)
			spoke("Fin", a, 1.65, 0.6, 0.1, 0.62, 0.7, 1.1, "#A8231C")
			spoke("Glow", a, 2.3, 0.7, 0.1, 0.5, 0.7, 0.42, l)
		end
		-- the hunting arms hold a ship snapped in two
		pair("Fin", 1.75, 2.2, -0.6, 1.5, 0.5, 0.5, r, 0, 18, 24)
		pair("Fin", 2.5, 3.1, -0.85, 0.5, 1.5, 0.5, r)
		pair("Fin", 2.5, 4.1, -0.85, 1.0, 0.34, 1.25, l)
		for _, sx in { -1, 1 } do
			box("Fin", sx * 2.6, 4.15, -0.85, 1.5, 0.7, 0.9, wood2, 0, 0, sx * 24)
			box("Fin", sx * 2.55, 4.55, -0.85, 1.75, 0.45, 1.15, wood, 0, 0, sx * 24)
			box("Fin", sx * 3.45, 5.15, -0.85, 0.6, 0.6, 0.9, wood, 0, 0, sx * 24)
		end
		box("Fin", 2.2, 5.6, -0.85, 0.24, 2.2, 0.24, wood2, 0, 0, 24)
		box("Fin", 2.15, 5.85, -1.0, 1.5, 1.2, 0.14, WHITE, 0, 0, 24)
		box("Fin", 2.13, 5.88, -1.1, 0.5, 0.5, 0.08, INK, 0, 0, 69)
		box("Fin", -2.3, 5.2, -0.85, 0.24, 1.1, 0.24, wood2, 0, 0, -24)
	end

	function MODELS.PhantomGalleonWhale()
		local b, d, s, g = "#9FE8FF", "#3A6A80", "#EAFBFF", "#7DFFE0"
		local dark = "#2C5266"
		chunk(0, 2.0, -0.2, 3.5, 2.6, 5.0, b)
		box("Body", 0, 0.75, -0.4, 2.5, 0.36, 4.0, WHITE)
		-- ghost light in the eyes and the mouth
		face(1.05, 2.45, -2.74, { eye = 0.62, color = dark, cheek = false })
		pair("Glow", 1.05, 2.4, -2.82, 0.26, 0.42, 0.06, g)
		box("Glow", 0, 1.35, -2.7, 2.5, 0.75, 0.16, g)
		for i = -2, 2 do
			box("Eye", i * 0.5, 1.52, -2.78, 0.22, 0.5, 0.16, WHITE)
		end
		-- the ship on its back: hull, rails, cabin, bowsprit
		box("Fin", 0, 3.4, 0.4, 2.9, 0.6, 4.4, d)
		pair("Fin", 1.5, 3.8, 0.4, 0.24, 0.6, 4.6, dark)
		box("Fin", 0, 4.3, 2.2, 2.7, 1.3, 1.1, d)
		box("Fin", 0, 5.0, 2.2, 3.0, 0.22, 1.35, dark)
		pair("Glow", 1.4, 4.4, 2.2, 0.12, 0.5, 0.5, "#FFE27A")
		box("Fin", 0, 4.1, -2.5, 0.4, 0.4, 2.2, dark, 24)
		box("Glow", 0, 4.05, -3.45, 0.42, 0.56, 0.42, "#FFE27A")
		-- cannons run out through the flanks
		for i = 0, 2 do
			pair("Fin", 1.85, 2.6, -1.1 + i * 1.05, 0.9, 0.5, 0.5, dark)
			pair("Glow", 2.32, 2.6, -1.1 + i * 1.05, 0.12, 0.3, 0.3, g)
		end
		-- masts with torn sails
		for i, z in { -0.95, 0.65 } do
			local h = if i == 1 then 3.0 else 4.2
			box("Fin", 0, 3.6 + h / 2, z, 0.3, h, 0.3, dark)
			box("Fin", 0, 3.45 + h, z - 0.1, 3.0, 0.2, 0.24, d)
			box("Glow", 0, 2.8 + h, z - 0.2, 2.7, 1.15, 0.16, s)
			box("Glow", -0.85, 1.95 + h, z - 0.24, 0.85, 0.7, 0.16, s)
			box("Glow", 0.1, 2.08 + h, z - 0.24, 0.6, 0.4, 0.16, s)
			box("Glow", 1.0, 1.85 + h, z - 0.24, 0.6, 0.9, 0.16, s)
		end
		-- skull on the main sail
		box("Eye", 0, 7.12, 0.32, 0.9, 0.66, 0.12, dark)
		box("Eye", 0, 6.72, 0.32, 0.5, 0.26, 0.12, dark)
		pair("Glow", 0.22, 7.1, 0.25, 0.22, 0.26, 0.08, g)
		box("Fin", 0.5, 8.0, 0.68, 1.0, 0.5, 0.14, dark, 0, 0, -6)
		sideFins(1.65, 1.2, -0.9, 1.9, b, d)
		fluke(2.2, 2.5, 1.7, b, s)
	end

	-- Two boxes of different colors with a shared face plane would flicker: grow the later one until its faces stand clear.
	local AXES = { { "x", "w" }, { "y", "h" }, { "z", "l" } }
	local function flat(b: any): boolean
		return b.rx == 0 and b.ry == 0 and b.rz == 0
	end
	local function shares(a: any, b: any, axis: { string }): boolean
		for _, o in AXES do
			if math.abs(a[o[1]] - b[o[1]]) >= (a[o[2]] + b[o[2]]) / 2 then
				return false -- they do not touch
			end
		end
		local d, half = a[axis[1]] - b[axis[1]], (a[axis[2]] - b[axis[2]]) / 2
		return math.abs(d - half) < 0.028 or math.abs(d + half) < 0.028
	end
	local function clearPlanes(boxes: { any })
		for i, b in boxes do
			for _, axis in if flat(b) then AXES else {} do
				for _ = 1, 6 do
					local hit = false
					for j = 1, i - 1 do
						local a = boxes[j]
						hit = hit or (flat(a) and a.color ~= b.color and shares(a, b, axis))
					end
					if not hit then
						break
					end
					b[axis[2]] += 0.03
				end
			end
		end
	end

	for id, size in SIZE do
		local draw = MODELS[id]
		MODELS[id] = function()
			-- k.build returns the list the outer k.build also returns, so its boxes are changed in place
			local boxes = k.build(draw)
			local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
			for _, b in boxes do
				local cx, sx = math.cos(math.rad(b.rx)), math.sin(math.rad(b.rx))
				local cy, sy = math.cos(math.rad(b.ry)), math.sin(math.rad(b.ry))
				local cz, sz = math.cos(math.rad(b.rz)), math.sin(math.rad(b.rz))
				-- rows of CFrame.Angles(rx, ry, rz)
				local rows = {
					{ cy * cz, cy * sz, sy },
					{ cx * sz + sx * sy * cz, cx * cz - sx * sy * sz, sx * cy },
					{ sx * sz - cx * sy * cz, sx * cz + cx * sy * sz, cx * cy },
				}
				for i, at in { b.x, b.y, b.z } do
					local r = rows[i]
					local half = (math.abs(r[1]) * b.w + math.abs(r[2]) * b.h + math.abs(r[3]) * b.l) / 2
					lo[i] = math.min(lo[i], at - half)
					hi[i] = math.max(hi[i], at + half)
				end
			end
			local s = size / math.max(hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3])
			local midZ = (lo[3] + hi[3]) / 2
			for _, b in boxes do
				b.x, b.y, b.z = b.x * s, (b.y - lo[2]) * s, (b.z - midZ) * s
				b.w, b.h, b.l = b.w * s, b.h * s, b.l * s
			end
			clearPlanes(boxes)
		end
	end
	return MODELS
end
