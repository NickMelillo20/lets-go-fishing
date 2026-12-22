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
	GoldenMantaRay = 7,
	SeaUnicorn = 6.8,
	Garibaldi = 5,
	Moofish = 5.4,
	MorayEel = 6.4,
	LeafySeaDragon = 5.8,
	Baaracuda = 6.4,
	GiantOctopus = 6.4,
	Kelpie = 6.2,
	SpiritStag = 7,
	Parrotfish = 5.4,
	Pupfish = 5,
	MoonJellyfish = 5.6,
	Catfish = 5.6,
	BunnyRay = 6,
	HammerheadShark = 6.8,
	PeacockFish = 6,
	AzureReefDragon = 7.8,
	Barracuda = 6.8,
	PollyParrot = 6,
	BilgeRat = 5.6,
	ElectricRay = 6.4,
	SeaGoat = 6.2,
	WalrusPirate = 6.4,
	KrakenSquid = 7,
	PhantomGalleonWhale = 8,
}

return function(k: any): { [string]: () -> () }
	local box = k.box
	local pair = k.pair
	local chunk = k.chunk
	local face = k.face
	local antlers = k.antlers
	local tail = k.tail
	local fluke = k.fluke
	local sideFins = k.sideFins
	local dorsal = k.dorsal
	local legs = k.legs
	local quad = k.quad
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
		chunk(0, 1.6, 0, 1.8, 2.1, 2.9, o)
		for _, z in { -0.72, 0.55 } do
			band(1.6, z, 1.8, 2.1, 0.62, INK, 0.05)
			band(1.6, z, 1.8, 2.1, 0.42, WHITE, 0.12)
		end
		face(0.46, 1.78, -1.47, { eye = 0.44, mouth = INK })
		tail(1.6, 1.65, 1.15, o, INK)
		box("Body", 0, 1.6, 1.72, 0.78, 0.9, 0.3, WHITE)
		sideFins(0.86, 1.15, -0.1, 1.15, o, INK)
		box("Fin", 0, 2.85, -0.05, 0.28, 0.5, 0.85, o)
		box("Fin", 0, 3.14, 0, 0.31, 0.18, 0.8, INK)
		box("Fin", 0, 2.75, 1.0, 0.28, 0.5, 0.5, o)
	end

	function MODELS.Piggyfin()
		local p, d, f = "#FFB3C6", "#FF8FAB", "#FF6F91"
		chunk(0, 1.75, 0, 2.3, 2.1, 2.6, p)
		box("Body", 0, 0.74, 0.05, 1.5, 0.3, 1.9, "#FFD9E3")
		face(0.62, 2.1, -1.32, { eye = 0.44 })
		box("Body", 0, 1.68, -1.5, 1.0, 0.66, 0.5, d)
		pair("Eye", 0.22, 1.7, -1.77, 0.2, 0.3, 0.1, "#B8456A")
		box("Eye", 0, 1.22, -1.33, 0.5, 0.13, 0.1, "#B8456A")
		pair("Body", 0.78, 2.86, -0.8, 0.62, 0.62, 0.28, d, 0, 0, -18)
		pair("Body", 0.95, 2.62, -1.02, 0.44, 0.4, 0.26, f, 0, 0, -18)
		legs(0.62, { -0.72, 0.72 }, 0.75, 0.6, p, f)
		sideFins(1.1, 1.6, 0.15, 1, f, d)
		dorsal(2.75, 0.45, 0.85, f)
		tail(1.85, 1.45, 1.15, f, d, p)
	end

	function MODELS.Pufferfish()
		local y, c, b = "#F2C23E", "#FFF4D0", "#8A6A2A"
		chunk(0, 1.9, 0, 2.9, 2.7, 2.7, y)
		box("Body", 0, 1.12, 0, 2.98, 0.72, 2.4, c)
		box("Body", 0, 1.1, 0, 2.46, 0.76, 2.78, c)
		box("Body", 0, 0.62, 0, 2.4, 0.3, 2.24, c)
		face(0.68, 2.2, -1.37, { eye = 0.54 })
		box("Eye", 0, 1.62, -1.5, 0.62, 0.5, 0.34, "#FF8F7A")
		box("Eye", 0, 1.62, -1.66, 0.3, 0.2, 0.1, INK)
		for _, q in { { 0.55, -0.6 }, { -0.55, -0.6 }, { 0, 0.05 }, { 0.6, 0.7 }, { -0.6, 0.7 } } do
			box("Fin", q[1], 3.38, q[2], 0.28, 0.42, 0.28, b)
		end
		for _, q in { { 2.35, -0.35 }, { 2.35, 0.75 }, { 1.0, 0.65 }, { 1.0, -0.65 } } do
			pair("Fin", 1.6, q[1], q[2], 0.4, 0.26, 0.26, b)
		end
		sideFins(1.45, 1.75, 0.15, 1.05, b, y)
		tail(1.9, 1.5, 0.95, b, y, y)
	end

	function MODELS.Cluckfish()
		local g, s = "#FFB21E", "#DDE6F2"
		chunk(0, 1.8, 0.15, 2.0, 1.7, 2.2, WHITE)
		chunk(0, 3.05, -0.6, 1.55, 1.45, 1.4, WHITE)
		face(0.4, 3.28, -1.32, { eye = 0.4 })
		box("Eye", 0, 2.95, -1.52, 0.5, 0.26, 0.6, g)
		box("Eye", 0, 2.76, -1.44, 0.38, 0.15, 0.42, "#E8901A")
		box("Eye", 0, 2.45, -1.36, 0.36, 0.42, 0.2, RED)
		for i = 0, 2 do
			box("Fin", 0, 3.98 - math.abs(i - 1) * 0.12, -1.0 + i * 0.4, 0.28, 0.6, 0.34, RED)
		end
		pair("Fin", 1.1, 1.95, 0.15, 0.26, 0.9, 1.3, s, 0, 0, 12)
		pair("Fin", 1.24, 1.5, 0.5, 0.24, 0.5, 1.0, "#C6D3E6", 0, 0, 12)
		pair("Fin", 0.46, 0.68, 0.05, 0.24, 0.8, 0.24, g)
		pair("Fin", 0.46, 0.13, -0.18, 0.6, 0.24, 0.9, g)
		tail(2.2, 1.45, 1.3, RED, g, WHITE)
	end

	function MODELS.Lionfish()
		local r, c, d = "#E0452A", "#FFF0E0", "#7A1A10"
		chunk(0, 1.7, 0, 1.6, 1.8, 2.8, r)
		band(1.7, -0.6, 1.6, 1.8, 0.24, c)
		band(1.7, 0.1, 1.6, 1.8, 0.24, c)
		band(1.7, 0.75, 1.6, 1.8, 0.24, c)
		face(0.42, 1.88, -1.42, { eye = 0.42, mouth = d })
		-- spines on the back
		box("Fin", 0, 2.8, 0.1, 0.12, 0.6, 2.0, d)
		for i = 0, 5 do
			local h = 1.5 - math.abs(i - 1.5) * 0.14
			box("Fin", 0, 2.55 + h / 2, -0.85 + i * 0.4, 0.2, h, 0.2, if i % 2 == 0 then c else r, i * 8 - 12)
		end
		-- fans of rays
		for i = 0, 3 do
			local a = 42 - i * 28
			local t = math.rad(a)
			local n = if i % 2 == 0 then c else r
			pair("Fin", 0.7 + math.cos(t) * 0.85, 1.5 + math.sin(t) * 0.85, 0.05 + i * 0.12, 1.7, 0.24, 0.3, n, 0, 0, a)
		end
		pair("Fin", 1.15, 1.52, 0.4, 0.8, 1.0, 0.1, d)
		tail(1.7, 1.6, 1.05, r, c)
	end

	function MODELS.MooShark()
		local p = "#FFB3C6"
		chunk(0, 1.75, 0.3, 2.0, 1.9, 3.8, WHITE)
		box("Body", 0, 0.82, 0.3, 1.3, 0.3, 3.0, p)
		face(0.52, 2.08, -1.62, { eye = 0.42 })
		box("Body", 0, 1.55, -1.85, 1.35, 0.6, 0.66, p)
		pair("Eye", 0.32, 1.62, -2.2, 0.22, 0.26, 0.1, "#B8456A")
		box("Eye", 0, 1.13, -1.66, 1.2, 0.26, 0.5, INK)
		for i = -1, 1 do
			box("Eye", i * 0.36, 1.17, -1.93, 0.22, 0.24, 0.1, WHITE)
		end
		pair("Body", 0.6, 2.9, -0.95, 0.26, 0.55, 0.26, "#F2DDB0", 0, 0, -14)
		pair("Fin", 1.2, 2.3, -0.8, 0.66, 0.34, 0.4, INK, 0, 0, -18)
		-- cow patches
		box("Body", 1.0, 1.85, 0.35, 0.1, 0.9, 1.0, INK)
		box("Body", 1.0, 1.4, 0.95, 0.12, 0.5, 0.8, INK)
		box("Body", -1.0, 1.7, -0.1, 0.1, 0.8, 0.7, INK)
		box("Body", -1.0, 2.0, 1.2, 0.1, 0.7, 0.9, INK)
		box("Body", 0.3, 2.7, -0.45, 0.8, 0.1, 0.7, INK)
		-- shark fins
		box("Fin", 0, 2.95, 0.6, 0.32, 0.7, 1.3, INK, 0)
		box("Fin", 0, 3.5, 0.88, 0.3, 0.6, 0.8, INK)
		box("Fin", 0, 3.95, 1.12, 0.28, 0.5, 0.4, INK)
		sideFins(0.95, 1.2, 0.1, 1.3, WHITE, INK)
		tail(1.8, 2.45, 1.35, WHITE, INK)
	end

	function MODELS.GoldenMantaRay()
		local g, l, d = "#FFC83D", "#FFF2B0", "#C98A12"
		chunk(0, 1.25, 0.2, 2.0, 1.0, 3.0, g)
		chunk(0, 1.6, -1.1, 2.4, 1.9, 1.6, g)
		face(0.66, 1.72, -1.92, { eye = 0.54, mouth = "#8A5A08" })
		pair("Fin", 1.2, 1.2, -2.05, 0.36, 0.6, 1.0, d, 0, 14)
		-- wings
		pair("Fin", 1.5, 1.3, 0.1, 1.4, 0.7, 2.4, g, 0, -8, 6)
		pair("Fin", 2.45, 1.46, 0.4, 1.0, 0.52, 1.6, "#FFB81F", 0, -14, 10)
		pair("Fin", 3.05, 1.68, 0.8, 0.7, 0.38, 0.95, d, 0, -20, 14)
		pair("Glow", 1.75, 1.7, 0.1, 0.9, 0.1, 0.24, l, 0, -20, 6)
		pair("Glow", 1.65, 1.69, 0.65, 0.7, 0.1, 0.22, l, 0, -20, 6)
		pair("Glow", 2.5, 1.76, 0.45, 0.6, 0.1, 0.22, l, 0, -24, 10)
		for i = 0, 2 do
			box("Glow", 0, 1.8, 0.1 + i * 0.55, 0.42 - i * 0.07, 0.16, 0.42 - i * 0.07, l, 0, 45)
		end
		box("Body", 0, 0.72, 0.1, 1.3, 0.2, 2.4, l)
		for i = 0, 3 do
			box(
				"Fin",
				0,
				1.25 + i * 0.09,
				1.85 + i * 0.5,
				0.44 - i * 0.07,
				0.4 - i * 0.06,
				0.66,
				if i % 2 == 0 then d else g
			)
		end
		box("Glow", 0, 1.6, 3.8, 0.4, 0.4, 0.4, l, 45)
	end

	function MODELS.SeaUnicorn()
		local p, c = "#FF80DF", "#80E0FF"
		chunk(0, 2.0, 0, 1.6, 1.5, 1.9, WHITE)
		pair("Fin", 0.45, 0.9, -0.5, 0.52, 1.5, 0.52, WHITE)
		pair("Fin", 0.45, 0.2, -0.53, 0.6, 0.4, 0.64, p)
		-- the back half is a fish tail
		box("Body", 0, 1.75, 1.1, 1.42, 1.3, 0.8, "#CFF3FF")
		box("Body", 0, 1.3, 1.7, 1.24, 1.15, 0.85, "#A6EAFF")
		box("Body", 0, 0.95, 2.35, 1.02, 0.95, 0.85, c)
		box("Body", 0, 1.05, 2.95, 0.8, 0.78, 0.7, "#5CCBF5")
		box("Body", 0, 1.5, 3.3, 0.62, 0.8, 0.6, c)
		pair("Glow", 0.5, 2.3, 3.55, 0.95, 0.3, 0.55, p, 0, -10, 38)
		pair("Glow", 0.98, 2.72, 3.62, 0.5, 0.28, 0.42, "#FFC2F0", 0, -10, 38)
		pair("Fin", 0.86, 1.5, 1.7, 0.6, 0.2, 0.6, p, 0, -25, -20)
		-- neck and head
		box("Body", 0, 2.95, -0.7, 0.9, 1.5, 0.9, WHITE, -14)
		chunk(0, 3.85, -1.1, 1.45, 1.35, 1.4, WHITE)
		box("Body", 0, 3.5, -1.95, 0.95, 0.6, 0.6, "#FFDDF3")
		pair("Eye", 0.22, 3.56, -2.26, 0.14, 0.18, 0.08, "#C65AA8")
		face(0.42, 4.05, -1.81, { eye = 0.42 })
		pair("Body", 0.5, 4.68, -0.8, 0.3, 0.5, 0.26, WHITE, 0, 0, -10)
		for i = 0, 3 do
			local s = 0.46 - i * 0.09
			box(
				"Glow",
				0,
				4.65 + i * 0.36,
				-1.45 - i * 0.14,
				s,
				0.4,
				s,
				if i % 2 == 0 then "#FFE27A" else p,
				-20,
				i * 20
			)
		end
		-- mane
		for i = 0, 4 do
			local n = if i % 2 == 0 then p else c
			box("Fin", 0, 4.6 - i * 0.52, -0.55 + i * 0.17, 0.44, 0.62, 0.62, n)
		end
		pair("Fin", 0.3, 4.55, -1.62, 0.4, 0.36, 0.3, p, 0, 0, -20)
	end

	-- 2 Kelpwood Forest
	function MODELS.Garibaldi()
		local o, a, d = "#FF6A00", "#FFB070", "#C94A00"
		chunk(0, 2.2, 0, 1.5, 2.8, 2.6, o)
		face(0.4, 2.5, -1.32, { eye = 0.42 })
		box("Eye", 0, 1.86, -1.42, 0.66, 0.2, 0.34, a)
		box("Eye", 0, 1.64, -1.38, 0.56, 0.18, 0.28, d)
		-- tall fins above and below
		box("Fin", 0, 3.75, 0.25, 0.3, 0.6, 1.9, d)
		box("Fin", 0, 4.2, 0.65, 0.27, 0.5, 1.2, o)
		box("Fin", 0, 4.55, 1.0, 0.24, 0.4, 0.6, a)
		box("Fin", 0, 0.68, 0.4, 0.3, 0.6, 1.5, d)
		box("Fin", 0, 0.3, 0.75, 0.27, 0.5, 0.9, o)
		pair("Fin", 0.4, 0.7, -0.7, 0.24, 0.7, 0.4, d, 18)
		-- heart tail
		box("Body", 0, 2.2, 1.45, 0.62, 0.95, 0.6, o)
		for _, s in { -1, 1 } do
			box("Fin", 0, 2.2 + s * 0.58, 2.1, 0.28, 1.1, 1.1, d)
			box("Fin", 0, 2.2 + s * 0.8, 2.65, 0.25, 0.8, 0.55, a)
		end
		sideFins(0.72, 1.75, 0, 1.15, d, a)
		pair("Body", 0.76, 2.7, 0.3, 0.08, 0.3, 0.3, a)
		pair("Body", 0.76, 2.2, 0.65, 0.08, 0.3, 0.3, a)
	end

	function MODELS.Moofish()
		local p = "#FFB3C6"
		local hy, hz, fz = quad({
			body = WHITE,
			belly = p,
			hoof = INK,
			muzzle = p,
			w = 1.9,
			h = 1.55,
			l = 2.5,
			leg = 0.75,
			head = 1.7,
			fin = p,
			tip = INK,
		})
		face(0.48, hy + 0.22, fz, { eye = 0.42 })
		pair("Eye", 0.28, hy - 0.3, fz - 0.37, 0.2, 0.24, 0.1, "#B8456A")
		pair("Body", 0.6, hy + 1.0, hz, 0.28, 0.5, 0.28, "#F2DDB0", 0, 0, -16)
		pair("Fin", 1.15, hy + 0.4, hz + 0.1, 0.66, 0.36, 0.34, INK, 0, 0, -16)
		box("Body", 0.42, hy + 0.72, hz - 0.1, 0.66, 0.26, 0.9, INK)
		box("Body", 0.94, 1.7, 0.5, 0.12, 0.75, 0.9, INK)
		box("Body", -0.94, 1.55, 0.1, 0.12, 0.8, 0.75, INK)
		box("Body", -0.94, 1.75, 0.95, 0.12, 0.45, 0.6, INK)
		box("Body", -0.2, 2.32, 0.55, 0.8, 0.1, 0.8, INK)
		box("Fin", 0, 0.7, 0.55, 0.7, 0.3, 0.6, "#FF8FAB")
	end

	function MODELS.MorayEel()
		local g, y, d = "#5F9130", "#D6E56A", "#2F4A14"
		for i = 0, 8 do
			local s = 1.25 - i * 0.075
			local x = math.sin(i * 0.85) * 0.75 * math.min(1, i / 2)
			local h = if i < 3 then 2.4 - i * 0.62 else 0.75
			box(
				"Body",
				x,
				h,
				-1.2 + i * 0.58,
				s * 0.85,
				s * 1.1,
				0.72 + i * 0.01,
				if i % 2 == 0 then g else "#547F2A",
				0,
				math.cos(i * 0.85) * 26
			)
			box("Fin", x, h + s * 0.7, -1.2 + i * 0.58, 0.2, 0.46, 0.6, d, 0, math.cos(i * 0.85) * 26)
			if i % 2 == 1 then
				box("Body", x, h + 0.1, -1.2 + i * 0.58, s * 0.85 + 0.12, 0.32, 0.32, y, 0, math.cos(i * 0.85) * 26)
			end
		end
		chunk(0, 3.0, -1.9, 1.55, 1.45, 1.7, g)
		face(0.42, 3.3, -2.77, { eye = 0.4, cheek = false })
		-- open jaws
		box("Body", 0, 2.88, -2.95, 1.12, 0.36, 0.8, g)
		box("Eye", 0, 2.52, -2.72, 0.86, 0.4, 0.7, "#C2374A")
		box("Body", 0, 2.22, -2.75, 1.08, 0.3, 1.1, y, -8)
		pair("Eye", 0.38, 2.62, -3.24, 0.18, 0.3, 0.16, WHITE)
		pair("Eye", 0.2, 2.45, -3.18, 0.16, 0.28, 0.16, WHITE)
		pair("Body", 0.79, 3.2, -1.7, 0.08, 0.3, 0.3, y)
		pair("Body", 0.79, 2.8, -1.35, 0.08, 0.26, 0.26, y)
	end

	function MODELS.LeafySeaDragon()
		local g, l, d = "#9ACD32", "#E3F59A", "#4E9A2A"
		local function leaf(x: number, y: number, z: number, a: number, s: number)
			pair("Fin", x, y, z, 0.7 * s, 0.16, 0.16, d, 0, 0, a)
			local t = math.rad(a)
			pair(
				"Fin",
				x + math.cos(t) * 0.6 * s,
				y + math.sin(t) * 0.6 * s,
				z,
				0.7 * s,
				0.55 * s,
				0.2,
				l,
				0,
				0,
				a + 14
			)
			pair("Fin", x + math.cos(t) * 0.35 * s, y + 0.22 * s, z + 0.12, 0.4 * s, 0.4 * s, 0.18, g, 0, 0, a + 40)
		end
		chunk(0, 4.4, -0.6, 1.5, 1.4, 1.4, g)
		face(0.42, 4.58, -1.32, { eye = 0.42 })
		box("Body", 0, 4.1, -1.65, 0.52, 0.46, 0.8, g)
		box("Body", 0, 4.1, -2.1, 0.68, 0.6, 0.3, d)
		box("Body", 0, 3.5, -0.15, 0.85, 0.7, 0.85, g)
		chunk(0, 2.55, 0.1, 1.5, 1.7, 1.6, g)
		for i = 0, 2 do
			box("Body", 0, 3.05 - i * 0.48, -0.7, 0.92, 0.26, 0.24, l)
		end
		box("Body", 0, 1.5, 0.35, 1.0, 0.75, 1.0, g)
		box("Body", 0, 0.9, 0.3, 0.8, 0.7, 0.85, d)
		box("Body", 0, 0.42, -0.1, 0.62, 0.5, 0.95, g)
		box("Body", 0, 0.72, -0.62, 0.5, 0.6, 0.42, d)
		-- the leaves
		leaf(0.6, 5.2, -0.4, 48, 1.1)
		leaf(1.05, 2.9, 0.35, 20, 1.2)
		leaf(0.75, 1.5, 0.5, -8, 0.95)
		box("Fin", 0, 3.1, 1.15, 0.2, 0.7, 0.8, d, -20)
		box("Fin", 0, 3.4, 1.55, 0.22, 0.7, 0.6, l, -20)
	end

	function MODELS.Baaracuda()
		local w, d, t = "#F5F5F0", "#565664", "#C9C9D2"
		-- a long dark fish in a fleece
		box("Body", 0, 1.5, 0.5, 1.2, 1.2, 3.8, d)
		chunk(0, 1.65, 0.35, 2.1, 2.0, 2.8, w)
		for _, q in { { 0.5, 2.65, -0.4 }, { -0.45, 2.7, 0.3 }, { 0.45, 2.62, 1.0 } } do
			box("Body", q[1], q[2], q[3], 0.8, 0.4, 0.75, WHITE)
		end
		pair("Body", 1.08, 1.95, -0.25, 0.3, 0.7, 0.7, WHITE)
		pair("Body", 1.08, 1.5, 0.75, 0.3, 0.7, 0.8, WHITE)
		-- head
		chunk(0, 1.8, -1.6, 1.5, 1.4, 1.4, d)
		box("Body", 0, 2.55, -1.55, 1.3, 0.42, 1.1, w)
		box("Body", 0, 2.36, -2.2, 0.8, 0.36, 0.42, WHITE)
		pair("Eye", 0.4, 1.95, -2.29, 0.52, 0.62, 0.1, WHITE)
		face(0.4, 1.95, -2.35, { eye = 0.36 })
		pair("Fin", 1.05, 2.0, -1.45, 0.72, 0.32, 0.4, d, 0, 0, -20)
		-- barracuda jaws
		box("Body", 0, 1.44, -2.55, 0.9, 0.3, 0.7, "#73738A")
		box("Body", 0, 0.96, -2.75, 0.96, 0.28, 1.3, "#73738A")
		for i = 0, 1 do
			pair("Eye", 0.34, 1.26, -3.24 + i * 0.42, 0.2, 0.4, 0.2, WHITE)
		end
		sideFins(0.95, 0.95, 0.1, 1.1, d, t)
		tail(1.5, 2.3, 1.3, d, t)
	end

	function MODELS.GiantOctopus()
		local r, l, d = "#D0402F", "#F9BDB4", "#8E2418"
		chunk(0, 3.1, 0.2, 2.8, 2.6, 2.7, r)
		box("Body", 0, 4.45, 0.4, 1.7, 0.3, 1.7, r)
		face(0.66, 2.95, -1.17, { eye = 0.56, mouth = d })
		for _, q in { { 0.6, 0.35 }, { -0.4, 0.8 }, { -0.3, 0 } } do
			box("Body", q[1], 4.62, q[2], 0.42, 0.12, 0.42, l)
		end
		pair("Body", 1.42, 3.4, 0.4, 0.1, 0.5, 0.5, l)
		box("Body", 0, 1.75, 0.2, 2.0, 0.6, 2.0, d)
		for i = 0, 7 do
			local a = (i + 0.5) / 8 * math.pi * 2
			local up = if i % 2 == 0 then 0.5 else 0.2
			spoke("Fin", a, 1.25, 1.3, 0.2, 0.78, 0.8, 1.0, r)
			spoke("Fin", a, 2.0, 0.55, 0.2, 0.68, 0.62, 1.2, r)
			spoke("Fin", a, 2.62, 0.62 + up, 0.2, 0.52, 0.8, 0.5, l)
		end
	end

	function MODELS.Kelpie()
		local g, l, y = "#2F8F3A", "#A5D6A7", "#FFD54F"
		local hy, hz, fz = quad({
			body = g,
			belly = l,
			hoof = y,
			muzzle = l,
			w = 1.4,
			h = 1.3,
			l = 2.3,
			leg = 1.15,
			head = 1.4,
			neck = 0.75,
			fin = "#57B85C",
			tip = y,
		})
		face(0.42, hy + 0.2, fz, { eye = 0.42 })
		box("Body", 0, hy - 0.28, fz - 0.42, 0.78, 0.5, 0.34, l)
		pair("Body", 0.45, hy + 0.85, hz + 0.2, 0.3, 0.55, 0.26, g, 0, 0, -10)
		-- kelp mane: long blades that hang on both sides
		for i = 0, 2 do
			local c = if i % 2 == 0 then "#1F6B2B" else "#74C96B"
			box("Fin", 0, hy + 0.75 - i * 0.5, hz + 0.55 + i * 0.22, 0.5, 0.7, 0.5, c)
			pair("Fin", 0.48 + i * 0.09, hy - 0.45 - i * 0.24, hz + 0.42 + i * 0.27, 0.22, 1.0 - i * 0.1, 0.32, c)
		end
		box("Fin", 0.1, hy + 0.75, fz + 0.2, 0.7, 0.3, 0.5, "#74C96B", 0, 0, -12)
		for _, q in { { 1.65, 0.55 }, { 2.05, 0.95 } } do
			pair("Glow", 0.72, q[1], q[2], 0.1, 0.24, 0.24, y, 45)
		end
	end

	function MODELS.SpiritStag()
		local b, m, y = "#DDFCEB", "#66FFCC", "#FFD54F"
		local hy, hz, fz = quad({
			body = b,
			belly = "#A8F0D2",
			hoof = y,
			muzzle = WHITE,
			w = 1.3,
			h = 1.2,
			l = 2.2,
			leg = 1.25,
			head = 1.3,
			neck = 0.75,
			fin = "#8DF5D4",
			tip = m,
		})
		face(0.38, hy + 0.18, fz, { eye = 0.38 })
		box("Eye", 0, hy - 0.12, fz - 0.4, 0.34, 0.24, 0.16, y)
		pair("Body", 0.85, hy + 0.35, hz + 0.15, 0.6, 0.28, 0.3, "#A8F0D2", 0, 0, 16)
		antlers(0.34, hy + 0.55, hz + 0.1, 1.5, m, true)
		box("Glow", 0, hy + 0.5, fz - 0.02, 0.26, 0.26, 0.14, y, 0, 0, 45)
		-- chest ruff
		box("Body", 0, 2.4, -1.15, 0.95, 0.6, 0.5, WHITE)
		box("Body", 0, 1.95, -1.12, 0.6, 0.5, 0.4, WHITE)
		for _, q in { { 2.05, 0 }, { 1.75, 0.6 } } do
			pair("Glow", 0.67, q[1], q[2], 0.1, 0.26, 0.26, m, 45)
		end
		-- wisps
		for _, q in { { 1.35, 3.3, 0.1 }, { -0.8, 3.2, 1.2 } } do
			box("Glow", q[1], q[2], q[3], 0.28, 0.28, 0.28, y, 45, 0, 45)
		end
	end

	-- 3 Sapphire Reef
	function MODELS.Parrotfish()
		local t, p, d = "#2EC4B6", "#FF8FC8", "#1A8A7E"
		chunk(0, 1.75, 0, 1.8, 2.1, 3.1, t)
		box("Body", 0, 2.75, -0.75, 1.3, 0.5, 1.2, t)
		face(0.47, 2.08, -1.57, { eye = 0.44, cheek = false })
		-- the beak
		box("Eye", 0, 1.5, -1.74, 0.95, 0.34, 0.5, "#FFF3D6")
		box("Eye", 0, 1.28, -1.66, 0.8, 0.12, 0.4, "#A8325F")
		box("Eye", 0, 1.08, -1.68, 0.84, 0.28, 0.42, "#FFE3B0")
		pair("Body", 0.92, 1.72, -0.75, 0.08, 0.22, 1.0, p)
		pair("Body", 0.92, 1.25, -0.6, 0.08, 0.22, 1.2, p)
		for i = 0, 2 do
			pair("Body", 0.92, 2.1 - (i % 2) * 0.5, 0.25 + i * 0.36, 0.08, 0.3, 0.3, if i == 1 then "#FFE066" else p)
		end
		box("Fin", 0, 2.95, 0.55, 0.28, 0.5, 1.6, p)
		box("Fin", 0, 3.24, 0.55, 0.3, 0.16, 1.5, "#FFE066")
		box("Fin", 0, 0.6, 0.6, 0.26, 0.4, 1.1, p)
		sideFins(0.88, 1.2, 0.05, 1.2, d, p)
		tail(1.75, 1.75, 1.25, d, p, t)
	end

	function MODELS.Pupfish()
		local b, d = "#D9A066", "#8D5A2B"
		-- sits like a puppy
		chunk(0, 1.65, 0.4, 1.7, 1.9, 1.6, b)
		box("Body", 0, 1.75, -0.4, 0.9, 1.3, 0.3, WHITE)
		pair("Fin", 0.45, 0.85, -0.5, 0.48, 1.4, 0.5, b)
		pair("Fin", 0.45, 0.2, -0.62, 0.56, 0.4, 0.74, WHITE)
		pair("Fin", 0.85, 0.65, 0.75, 0.6, 1.0, 1.1, b)
		pair("Fin", 0.9, 0.18, 0.2, 0.62, 0.36, 0.8, WHITE)
		chunk(0, 3.25, -0.35, 2.1, 1.75, 1.7, b)
		box("Body", 0, 3.65, -0.45, 0.42, 1.1, 1.62, WHITE)
		face(0.56, 3.45, -1.24, { eye = 0.46 })
		box("Body", 0, 2.92, -1.32, 1.05, 0.62, 0.5, WHITE)
		box("Eye", 0, 3.12, -1.6, 0.46, 0.3, 0.18, INK)
		box("Eye", 0, 2.55, -1.5, 0.38, 0.5, 0.16, "#FF7A9A")
		pair("Fin", 1.18, 3.3, -0.3, 0.34, 1.35, 0.95, d, 0, 0, 10)
		box("Fin", 0, 2.4, -0.05, 1.4, 0.26, 1.4, RED)
		box("Fin", 0, 2.16, -0.76, 0.34, 0.34, 0.14, GOLD)
		tail(1.25, 1.55, 1.15, d, WHITE, b)
	end

	function MODELS.MoonJellyfish()
		local b, p, f = "#CFE8FF", "#FFB6E1", "#8FC2FF"
		chunk(0, 3.5, 0, 3.0, 1.7, 3.0, b)
		box("Body", 0, 4.42, 0, 1.9, 0.3, 1.9, WHITE)
		box("Fin", 0, 2.78, 0, 3.25, 0.36, 3.25, f)
		-- the four moons
		for _, q in { { 0.42, 0.42 }, { -0.42, 0.42 }, { 0.42, -0.42 }, { -0.42, -0.42 } } do
			box("Glow", q[1], 4.6, q[2], 0.5, 0.14, 0.5, "#FF8FD2")
		end
		face(0.66, 3.6, -1.52, { eye = 0.54, mouth = "#5A7FB8" })
		for i = 0, 7 do
			local a = (i + 0.5) / 8 * math.pi * 2
			local x, z = math.cos(a) * 1.35, math.sin(a) * 1.35
			box("Fin", x, 2.0, z, 0.24, 1.3, 0.24, f)
			box("Glow", x * 1.08, 1.1 - (i % 2) * 0.25, z * 1.08, 0.26, 0.7, 0.26, "#D6F0FF")
		end
		for i = 0, 2 do
			local x = (i - 1) * 0.6
			box("Fin", x, 1.9, 0.1 * i, 0.46, 1.6, 0.4, p)
			box("Fin", x * 1.15, 0.8, 0.1 * i + 0.12, 0.4, 0.9, 0.36, "#FFD3EE")
		end
	end

	function MODELS.Catfish()
		local o, d = "#FFA726", "#E65100"
		chunk(0, 1.25, 0.7, 1.6, 1.5, 2.8, o)
		box("Body", 0, 0.52, 0.6, 1.1, 0.24, 2.2, WHITE)
		band(1.25, 0.55, 1.6, 1.5, 0.3, d)
		band(1.25, 1.2, 1.6, 1.5, 0.3, d)
		chunk(0, 2.0, -1.2, 2.2, 1.8, 1.7, o)
		face(0.6, 2.2, -2.08, { eye = 0.46 })
		pair("Body", 0.26, 1.62, -2.16, 0.54, 0.46, 0.34, WHITE)
		box("Eye", 0, 1.9, -2.24, 0.3, 0.2, 0.2, "#FF6F91")
		for _, q in { { 1.72, 8 }, { 1.45, -10 } } do
			pair("Eye", 1.05, q[1], -2.06, 1.0, 0.11, 0.11, WHITE, 0, 0, q[2])
		end
		pair("Body", 0.68, 3.0, -1.1, 0.74, 0.5, 0.5, o)
		pair("Body", 0.78, 3.36, -1.07, 0.42, 0.4, 0.32, d)
		pair("Fin", 0.68, 3.0, -1.38, 0.4, 0.36, 0.1, PINK)
		box("Body", 0, 2.92, -1.3, 0.3, 0.12, 1.0, d)
		pair("Fin", 0.62, 0.55, -0.85, 0.55, 0.9, 0.6, o)
		pair("Fin", 0.62, 0.22, -1.1, 0.6, 0.4, 0.8, WHITE)
		tail(1.35, 2.25, 1.3, d, WHITE, o)
	end

	function MODELS.BunnyRay()
		local w, p, g = "#F8F8FF", "#FFB3C6", "#C3CEDA"
		chunk(0, 1.1, 0.3, 2.0, 1.0, 2.7, w)
		pair("Fin", 1.55, 1.05, 0.25, 1.3, 0.46, 2.1, w, 0, -10, -5)
		pair("Fin", 2.45, 0.95, 0.6, 1.0, 0.36, 1.5, p, 0, -16, -8)
		pair("Fin", 3.1, 0.82, 1.0, 0.6, 0.28, 0.9, g, 0, -22, -10)
		chunk(0, 1.65, -1.05, 1.95, 1.65, 1.5, w)
		face(0.52, 1.85, -1.83, { eye = 0.46 })
		box("Eye", 0, 1.55, -1.88, 0.3, 0.22, 0.2, "#FF7A9A")
		box("Eye", 0, 1.12, -1.84, 0.4, 0.34, 0.14, WHITE)
		box("Eye", 0, 1.12, -1.92, 0.05, 0.34, 0.04, INK)
		pair("Body", 0.5, 3.2, -0.9, 0.6, 1.7, 0.36, w, 0, 0, -8)
		pair("Fin", 0.5, 3.15, -1.1, 0.34, 1.35, 0.1, p, 0, 0, -8)
		pair("Body", 0.72, 4.2, -0.98, 0.5, 0.5, 0.42, p, 0, 0, -30)
		chunk(0, 1.5, 1.95, 1.0, 1.0, 1.0, WHITE)
		pair("Body", 0.62, 1.62, 0.55, 0.4, 0.1, 0.4, p)
		box("Body", 0, 1.62, 1.0, 0.4, 0.1, 0.4, p)
	end

	function MODELS.HammerheadShark()
		local g, l, d = "#7D8C99", "#E8EEF2", "#3F4C5A"
		chunk(0, 1.8, 0.7, 1.9, 1.9, 4.0, g)
		box("Body", 0, 0.88, 0.6, 1.3, 0.3, 3.2, l)
		-- the hammer
		box("Body", 0, 2.0, -1.5, 4.2, 0.95, 1.1, g)
		box("Body", 0, 2.0, -1.55, 3.7, 1.08, 1.16, g)
		box("Body", 0, 1.5, -1.5, 3.4, 0.2, 0.9, l)
		pair("Body", 2.0, 2.0, -1.5, 0.5, 1.02, 1.0, d)
		face(1.4, 2.08, -2.15, { eye = 0.46 })
		box("Eye", 0, 1.98, -2.14, 0.9, 0.12, 0.1, d)
		box("Eye", 0, 1.24, -1.35, 1.25, 0.34, 0.5, "#7A2636")
		for i = -1, 1 do
			box("Eye", i * 0.38, 1.28, -1.63, 0.24, 0.26, 0.1, WHITE)
		end
		for i = 0, 2 do
			pair("Eye", 0.96, 1.85, -0.35 + i * 0.28, 0.08, 0.6, 0.12, d)
		end
		box("Fin", 0, 3.05, 0.7, 0.34, 0.7, 1.5, g)
		box("Fin", 0, 3.65, 1.0, 0.31, 0.65, 0.95, g)
		box("Fin", 0, 4.15, 1.3, 0.28, 0.5, 0.5, d)
		sideFins(0.9, 1.25, 0.4, 1.6, g, d)
		tail(1.9, 2.9, 1.5, g, d)
	end

	function MODELS.PeacockFish()
		local b, m, y = "#1F6FD6", "#00E5A0", "#FFD54F"
		chunk(0, 1.5, 0, 1.6, 1.6, 2.1, b)
		box("Body", 0, 2.55, -0.55, 0.9, 1.1, 0.9, b)
		chunk(0, 3.4, -0.75, 1.5, 1.35, 1.35, b)
		face(0.4, 3.55, -1.45, { eye = 0.4 })
		box("Eye", 0, 3.22, -1.62, 0.42, 0.3, 0.55, y)
		for i = -1, 1 do
			box("Glow", i * 0.34, 4.34 - math.abs(i) * 0.12, -0.75, 0.24, 0.66, 0.26, m, 0, 0, -i * 24)
		end
		-- the fan
		for i = 0, 6 do
			local a = (i - 3) * 27
			local t = math.rad(a)
			local z = 1.0 + (i % 2) * 0.12
			local function at(r: number): (number, number)
				return math.sin(t) * r, 1.9 + math.cos(t) * r
			end
			local x, h = at(1.55)
			box("Fin", x, h, z, 0.95, 2.5, 0.14, if i % 2 == 0 then "#12805F" else "#1AA37A", 0, 0, -a)
			x, h = at(2.45)
			box("Glow", x, h, z - 0.1, 0.72, 0.8, 0.12, m, 0, 0, -a)
			box("Fin", x, h, z - 0.18, 0.42, 0.46, 0.12, "#1546A0", 0, 0, -a)
		end
		pair("Fin", 0.95, 1.55, 0.1, 0.24, 0.8, 1.2, y, 0, 0, 14)
		box("Fin", 0, 0.55, 0.1, 0.26, 0.5, 1.0, y)
		tail(1.3, 1.5, 1.2, b, y)
	end

	function MODELS.AzureReefDragon()
		local b, m, y = "#1E90FF", "#7FFFD4", "#FFD23F"
		-- the body goes up and down in humps
		for i = 0, 7 do
			local s = 1.7 - i * 0.13
			local h = 1.75 + math.cos(i * 1.05) * 0.7
			local rx = math.sin(i * 1.05) * 30
			local z = -1.2 + i * 0.72
			box("Body", 0, h, z, s, s, 1.0, if i % 2 == 0 then b else "#46A8FF", rx)
			box("Body", 0, h - s * 0.45, z, s * 0.7, s * 0.24, 0.84, m, rx)
			if i > 0 then
				box(
					if i % 2 == 1 then "Glow" else "Fin",
					0,
					h + s * 0.66,
					z,
					0.28,
					0.6,
					0.5,
					if i % 2 == 1 then m else y,
					rx
				)
			end
		end
		-- head
		chunk(0, 3.4, -1.95, 2.2, 1.85, 1.9, b)
		face(0.58, 3.72, -2.92, { eye = 0.52 })
		box("Body", 0, 3.05, -3.15, 1.4, 0.66, 0.75, "#46A8FF")
		box("Body", 0, 2.66, -3.02, 1.2, 0.24, 0.7, m)
		pair("Eye", 0.36, 3.2, -3.55, 0.2, 0.2, 0.1, "#0D4A99")
		pair("Fin", 1.0, 2.95, -3.35, 0.9, 0.16, 0.16, y, 0, 20, -22)
		-- coral horns
		pair("Fin", 0.66, 4.65, -1.6, 0.34, 1.0, 0.34, y, 20)
		pair("Fin", 0.66, 5.25, -1.25, 0.3, 0.6, 0.3, y, 40)
		pair("Fin", 0.98, 4.75, -1.55, 0.55, 0.24, 0.24, y, 0, 0, 30)
		-- fin wings and tail fan
		pair("Fin", 1.4, 2.5, -0.5, 1.5, 0.24, 1.2, y, 0, -25, 28)
		pair("Glow", 2.25, 2.98, -0.05, 0.8, 0.2, 0.8, m, 0, -35, 28)
		pair("Fin", 0.45, 2.1, 4.35, 0.95, 0.24, 0.6, y, 0, -50, 0)
		pair("Glow", 0.85, 2.1, 4.85, 0.5, 0.26, 0.46, m, 0, -50, 0)
	end

	-- 4 Sunken Shipwreck
	function MODELS.Barracuda()
		local s, l, d = "#AEBECB", "#F0F4F6", "#4F5D69"
		chunk(0, 1.45, 0.5, 1.45, 1.45, 4.2, s)
		box("Body", 0, 2.2, 0.6, 0.8, 0.14, 3.2, d)
		box("Body", 0, 0.74, 0.5, 0.8, 0.14, 3.2, l)
		for i = 0, 3 do
			pair("Body", 0.72, 1.62, -0.35 + i * 0.68, 0.1, 0.55, 0.26, d, 12)
		end
		chunk(0, 1.7, -1.7, 1.8, 1.6, 1.6, s)
		face(0.47, 1.98, -2.52, { eye = 0.44, brow = d })
		-- underbite
		box("Body", 0, 1.38, -2.95, 0.95, 0.38, 1.1, s)
		box("Body", 0, 0.98, -2.95, 1.0, 0.28, 1.6, d)
		pair("Eye", 0.38, 1.2, -3.62, 0.18, 0.4, 0.18, WHITE)
		pair("Eye", 0.4, 1.17, -3.2, 0.24, 0.24, 0.16, WHITE)
		pair("Eye", 0.4, 1.17, -2.85, 0.24, 0.24, 0.16, WHITE)
		box("Fin", 0, 2.48, 0.2, 0.26, 0.6, 0.7, d, 16)
		box("Fin", 0, 2.48, 1.7, 0.26, 0.6, 0.7, d, 16)
		sideFins(0.6, 1.0, -0.4, 1, d, l)
		tail(1.45, 2.75, 1.4, d, l, s)
	end

	function MODELS.PollyParrot()
		local g, r, y = "#2ECC40", "#FF3B30", "#FFD700"
		chunk(0, 2.0, 0.1, 1.6, 1.8, 1.7, g)
		box("Body", 0, 1.9, -0.8, 1.0, 1.1, 0.24, y)
		chunk(0, 3.45, -0.3, 1.75, 1.55, 1.5, r)
		pair("Eye", 0.48, 3.6, -1.05, 0.62, 0.74, 0.14, WHITE)
		face(0.48, 3.62, -1.13, { eye = 0.42, cheek = false })
		-- hooked beak
		box("Eye", 0, 3.42, -1.42, 0.6, 0.42, 0.75, y)
		box("Eye", 0, 3.08, -1.62, 0.46, 0.4, 0.34, "#F2A900")
		box("Eye", 0, 3.05, -1.2, 0.44, 0.22, 0.4, INK)
		for i = 0, 2 do
			box("Fin", 0, 4.4 + i * 0.12, -0.55 + i * 0.4, 0.28, 0.7, 0.3, if i == 1 then y else r, 14 + i * 14)
		end
		-- wings wide open
		pair("Fin", 1.3, 2.5, 0.15, 1.2, 0.95, 0.34, g, 0, -10, 16)
		pair("Fin", 2.2, 2.85, 0.32, 0.95, 1.15, 0.3, y, 0, -10, 16)
		pair("Fin", 2.85, 3.05, 0.45, 0.6, 1.3, 0.26, r, 0, -10, 16)
		pair("Fin", 1.5, 1.95, 0.24, 1.0, 0.5, 0.24, r, 0, -10, 16)
		pair("Fin", 0.4, 0.95, -0.1, 0.3, 0.4, 0.3, y)
		pair("Fin", 0.4, 0.7, -0.25, 0.46, 0.2, 0.7, y)
		tail(1.5, 1.2, 1.35, r, y, g)
	end

	function MODELS.BilgeRat()
		local g, p, d = "#9A9AA3", "#FFB3C6", "#5E5E69"
		-- stands up and holds a doubloon
		chunk(0, 1.6, 0.3, 2.0, 2.0, 1.9, g)
		box("Body", 0, 1.5, -0.62, 1.2, 1.4, 0.3, "#D5D5DC")
		chunk(0, 3.15, -0.35, 1.75, 1.5, 1.6, g)
		face(0.46, 3.42, -1.18, { eye = 0.42 })
		box("Body", 0, 2.95, -1.4, 0.95, 0.62, 0.7, g)
		box("Eye", 0, 3.05, -1.84, 0.4, 0.34, 0.3, "#FF7A9A")
		box("Eye", 0, 2.55, -1.55, 0.42, 0.42, 0.18, WHITE)
		box("Eye", 0, 2.55, -1.65, 0.05, 0.42, 0.04, d)
		pair("Fin", 0.9, 2.95, -1.5, 0.9, 0.1, 0.1, d, 0, 0, 8)
		pair("Body", 1.0, 4.05, -0.1, 1.1, 1.1, 0.3, g, 0, 0, -10)
		pair("Fin", 1.0, 4.05, -0.27, 0.74, 0.74, 0.12, p, 0, 0, -10)
		pair("Fin", 0.88, 1.75, -0.7, 0.4, 0.4, 1.0, g, 0, 24)
		pair("Fin", 0.62, 1.75, -1.2, 0.36, 0.36, 0.34, p)
		box("Glow", 0, 1.8, -1.32, 0.8, 0.5, 0.18, GOLD)
		box("Glow", 0, 1.8, -1.32, 0.5, 0.8, 0.2, GOLD)
		pair("Fin", 0.68, 0.2, -0.45, 0.62, 0.38, 1.1, p)
		dorsal(2.55, 1.0, 1, d)
		-- long tail with a fish fin
		box("Fin", 0, 0.65, 1.5, 0.36, 0.36, 0.8, p)
		box("Fin", 0, 0.72, 2.2, 0.31, 0.31, 0.8, p)
		tail(0.95, 2.7, 0.95, d, p, p)
	end

	function MODELS.ElectricRay()
		local b, l, d = "#E0B93C", "#FFF59A", "#6A5A1A"
		-- round and flat
		box("Body", 0, 1.0, 0, 4.8, 0.62, 2.4, b)
		box("Body", 0, 1.0, 0, 4.1, 0.7, 3.5, b)
		box("Body", 0, 1.0, 0, 2.9, 0.78, 4.3, b)
		box("Body", 0, 0.62, 0, 2.7, 0.2, 3.4, "#FFF8D8")
		box("Body", 0, 1.48, 0.3, 1.9, 0.4, 2.4, b)
		chunk(0, 1.55, -1.5, 1.9, 1.35, 1.3, b)
		face(0.52, 1.68, -2.17, { eye = 0.44, mouth = d })
		-- lightning on both wings
		pair("Glow", 1.62, 1.4, -0.85, 0.34, 0.14, 1.0, l, 0, 28)
		pair("Glow", 1.5, 1.42, -0.2, 0.85, 0.14, 0.32, l)
		pair("Glow", 1.38, 1.4, 0.45, 0.34, 0.14, 1.1, l, 0, 28)
		pair("Body", 2.12, 1.33, 0.35, 0.44, 0.1, 0.44, d)
		pair("Body", 0.6, 1.7, 0.75, 0.46, 0.1, 0.46, d)
		box("Body", 0, 1.7, 0, 0.5, 0.1, 0.5, d)
		-- thick tail
		box("Body", 0, 1.1, 2.5, 0.9, 0.62, 1.1, b)
		box("Body", 0, 1.15, 3.3, 0.64, 0.5, 0.9, d)
		box("Fin", 0, 1.65, 2.6, 0.22, 0.6, 0.55, d, 14)
		tail(1.2, 3.8, 0.9, b, l, b)
		for _, q in { { 1.0, 2.5, -0.9 }, { -1.3, 2.2, 0.3 } } do
			box("Glow", q[1], q[2], q[3], 0.2, 0.6, 0.2, l, 0, 0, 30)
			box("Glow", q[1] + 0.16, q[2] - 0.42, q[3], 0.2, 0.5, 0.21, l, 0, 0, -14)
		end
	end

	function MODELS.SeaGoat()
		local b, d, f = "#D6C5A2", "#5D4037", "#3E9C94"
		chunk(0, 1.9, -0.1, 1.7, 1.55, 1.9, b)
		pair("Fin", 0.48, 0.85, -0.55, 0.52, 1.4, 0.54, b)
		pair("Fin", 0.48, 0.2, -0.58, 0.6, 0.4, 0.66, d)
		box("Body", 0, 1.45, -1.0, 1.0, 0.9, 0.3, WHITE)
		-- the back half is a fish tail that stands up
		box("Body", 0, 1.6, 1.0, 1.5, 1.35, 0.85, f)
		box("Body", 0, 1.15, 1.65, 1.32, 1.15, 0.85, "#58B8AE")
		box("Body", 0, 0.9, 2.35, 1.1, 1.0, 0.9, f)
		box("Body", 0, 1.4, 2.95, 0.88, 1.1, 0.75, "#58B8AE")
		box("Body", 0, 2.2, 3.1, 0.66, 0.9, 0.62, f)
		pair("Fin", 0.55, 2.95, 3.12, 1.1, 0.3, 0.62, d, 0, 0, 36)
		pair("Fin", 1.05, 3.35, 3.15, 0.5, 0.28, 0.5, GOLD, 0, 0, 36)
		pair("Fin", 0.9, 1.35, 1.6, 0.6, 0.2, 0.6, d, 0, -25, -20)
		-- head
		box("Body", 0, 2.75, -0.75, 1.0, 0.8, 0.9, b)
		chunk(0, 3.4, -1.1, 1.6, 1.45, 1.5, b)
		box("Body", 0, 3.08, -1.95, 0.95, 0.62, 0.5, WHITE)
		box("Eye", 0, 3.25, -2.22, 0.36, 0.2, 0.14, d)
		face(0.45, 3.62, -1.86, { eye = 0.42 })
		box("Fin", 0, 2.55, -1.95, 0.5, 0.6, 0.36, WHITE)
		box("Fin", 0, 2.15, -1.92, 0.28, 0.4, 0.28, WHITE)
		pair("Fin", 1.05, 3.35, -0.95, 0.64, 0.3, 0.34, b, 0, 0, -22)
		-- horns that curl back
		pair("Body", 0.42, 4.3, -1.05, 0.46, 0.7, 0.5, d)
		pair("Body", 0.5, 4.72, -0.55, 0.42, 0.46, 0.85, "#75564B")
		pair("Body", 0.6, 4.4, 0, 0.38, 0.75, 0.42, d)
		pair("Body", 0.72, 3.98, -0.18, 0.34, 0.36, 0.6, "#75564B")
	end

	function MODELS.WalrusPirate()
		local b, c, d = "#9A776B", "#FFF8E1", "#3E2723"
		chunk(0, 1.65, 0.6, 2.8, 2.6, 3.0, b)
		band(1.45, 0.3, 2.8, 2.2, 0.5, d)
		box("Fin", 0, 1.75, -0.98, 1.6, 1.0, 0.3, "#C9A79A")
		chunk(0, 3.3, -0.45, 2.4, 1.9, 1.9, b)
		-- one eye, one patch
		box("Eye", 0.58, 3.55, -1.42, 0.46, 0.6, 0.14, INK)
		box("Eye", 0.5, 3.7, -1.48, 0.2, 0.2, 0.1, WHITE)
		box("Eye", -0.58, 3.55, -1.44, 0.68, 0.66, 0.16, INK)
		box("Eye", 0, 3.82, -1.39, 2.0, 0.16, 0.12, INK, 0, 0, -8)
		pair("Eye", 0.84, 3.0, -1.4, 0.36, 0.2, 0.1, PINK)
		pair("Body", 0.4, 2.85, -1.6, 0.78, 0.62, 0.55, c)
		box("Eye", 0, 3.2, -1.72, 0.5, 0.32, 0.3, d)
		pair("Eye", 0.42, 2.1, -1.68, 0.3, 1.1, 0.3, WHITE)
		for i = 0, 1 do
			pair("Eye", 0.4, 2.98 - i * 0.24, -1.89, 0.4, 0.09, 0.06, "#B79A8C")
		end
		-- captain's hat
		box("Fin", 0, 4.3, -0.4, 2.9, 0.24, 2.1, INK)
		box("Fin", 0, 4.72, -0.3, 1.7, 0.8, 1.4, INK)
		box("Fin", 0, 4.72, -1.2, 2.2, 0.72, 0.26, INK, -12)
		box("Fin", 0, 5.1, -1.15, 2.3, 0.14, 0.32, GOLD, -12)
		pair("Fin", 1.35, 4.62, -0.35, 0.24, 0.6, 1.7, INK, 0, 0, -16)
		box("Eye", 0, 4.76, -1.36, 0.5, 0.42, 0.14, WHITE, -12)
		pair("Eye", 0.12, 4.78, -1.45, 0.13, 0.15, 0.06, INK, -12)
		box("Fin", 0, 1.35, -1.0, 0.7, 0.66, 0.4, GOLD)
		-- flipper, hook and tail
		box("Fin", 1.75, 1.1, -0.45, 0.9, 0.34, 1.3, b, 0, -20, -28)
		box("Fin", -1.65, 1.55, -0.5, 0.7, 0.7, 0.9, d)
		box("Eye", -1.65, 1.6, -1.15, 0.2, 0.2, 0.6, "#D5DEE6")
		box("Eye", -1.65, 1.86, -1.45, 0.22, 0.66, 0.22, "#D5DEE6")
		box("Eye", -1.65, 2.12, -1.24, 0.21, 0.2, 0.36, "#D5DEE6")
		fluke(0.7, 2.3, 1.2, b, d)
	end

	function MODELS.KrakenSquid()
		local r, l, d = "#C42D25", "#FF8A80", "#6E1510"
		-- pointed mantle with fins at the top
		chunk(0, 3.4, 0.1, 2.5, 2.3, 2.4, r)
		box("Body", 0, 4.75, 0.15, 1.9, 0.8, 1.8, r)
		box("Body", 0, 5.4, 0.2, 1.3, 0.7, 1.24, "#A8231C")
		box("Body", 0, 5.95, 0.25, 0.7, 0.6, 0.68, d)
		pair("Fin", 1.25, 5.1, 0.3, 1.0, 0.95, 0.3, d, 0, 0, -30)
		pair("Fin", 1.75, 4.8, 0.32, 0.55, 0.7, 0.26, l, 0, 0, -30)
		face(0.6, 3.15, -1.12, { eye = 0.52, cheek = false })
		pair("Eye", 0.62, 3.68, -1.15, 0.8, 0.2, 0.2, d, 0, 0, 18)
		box("Eye", 0, 2.6, -1.1, 0.5, 0.3, 0.3, GOLD)
		pair("Glow", 0.4, 4.8, -0.76, 0.3, 0.3, 0.1, l, 0, 0, 45)
		box("Body", 0, 2.15, 0.1, 1.9, 0.5, 1.8, d)
		for i = 0, 7 do
			local a = (i + 0.5) / 8 * math.pi * 2
			spoke("Fin", a, 0.95, 1.6, 0.1, 0.55, 1.0, 0.55, r)
			spoke("Fin", a, 1.4, 0.8, 0.1, 0.48, 0.8, 0.85, "#A8231C")
			spoke("Glow", a, 1.95, 0.65 + (i % 2) * 0.3, 0.1, 0.4, 0.5, 0.42, l)
		end
		-- two long hunting arms
		pair("Fin", 1.75, 1.9, -0.7, 1.5, 0.36, 0.36, r, 0, 25, 18)
		pair("Fin", 2.5, 2.6, -1.0, 0.36, 1.2, 0.36, r)
		pair("Fin", 2.5, 3.35, -1.02, 0.7, 0.8, 0.5, d)
		pair("Glow", 2.5, 3.35, -1.3, 0.36, 0.46, 0.12, l)
	end

	function MODELS.PhantomGalleonWhale()
		local b, d, s, g = "#9FE8FF", "#3A6A80", "#EAFBFF", "#7DFFE0"
		chunk(0, 1.9, 0, 3.3, 2.7, 5.4, b)
		box("Body", 0, 0.6, -0.2, 2.3, 0.36, 4.4, WHITE)
		face(0.98, 2.0, -2.74, { eye = 0.56 })
		box("Eye", 0, 1.35, -2.72, 1.9, 0.14, 0.12, d)
		for i = -2, 2 do
			box("Eye", i * 0.42, 0.95, -2.7, 0.12, 0.6, 0.12, "#C8F3FF")
		end
		-- the ship on its back
		box("Fin", 0, 3.35, 0.35, 2.5, 0.42, 3.7, d)
		pair("Fin", 1.28, 3.62, 0.35, 0.2, 0.5, 3.9, "#2C5266")
		box("Fin", 0, 3.95, 1.85, 2.3, 0.9, 1.0, d)
		pair("Glow", 0.55, 3.95, 2.38, 0.4, 0.4, 0.1, g)
		for i = 0, 2 do
			pair("Glow", 1.66, 2.2, -0.9 + i * 0.95, 0.12, 0.5, 0.5, "#FFE27A")
		end
		box("Fin", 0, 3.85, -2.4, 0.36, 0.36, 2.5, s, 24)
		for i, z in { -0.75, 0.75 } do
			local h = if i == 1 then 2.2 else 3.3
			box("Fin", 0, 3.5 + h / 2, z, 0.26, h, 0.26, "#2C5266")
			box("Fin", 0, 3.4 + h, z - 0.1, 2.3, 0.16, 0.2, d)
			box("Glow", 0, 2.85 + h, z - 0.16, 2.0, 1.0, 0.16, s)
			box("Glow", -0.5, 2.2 + h, z - 0.18, 0.8, 0.5, 0.14, s)
			box("Glow", 0.62, 2.28 + h, z - 0.14, 0.6, 0.34, 0.14, s)
		end
		box("Fin", 0.4, 6.98, 0.78, 0.8, 0.42, 0.12, d)
		box("Glow", 0, 4.7, 2.2, 0.36, 0.5, 0.36, "#FFE27A")
		sideFins(1.55, 1.2, -0.7, 1.8, b, d)
		fluke(1.95, 2.95, 1.5, b, s)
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
