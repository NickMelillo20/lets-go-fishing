--!strict
-- Christmas event animals and the Christmas Tree (Config/Christmas). Kit: Blocks/Kit.

return function(k: any): { [string]: () -> () }
	local batWings = k.batWings
	local crystal = k.crystal
	local sideBolt = k.sideBolt
	local tube = k.tube
	local box = k.box
	local pair = k.pair
	local chunk = k.chunk
	local face = k.face
	local santaHat = k.santaHat
	local gift = k.gift
	local bell = k.bell
	local star = k.star
	local tail = k.tail
	local fluke = k.fluke
	local sideFins = k.sideFins
	local dorsal = k.dorsal
	local legs = k.legs
	local quad = k.quad
	local featherWings = k.featherWings
	local WHITE = k.WHITE
	local SNOW = k.SNOW
	local INK = k.INK
	local RED = k.RED
	local GREEN = k.GREEN
	local GOLD = k.GOLD
	local PINK = k.PINK
	local BROWN = k.BROWN
	local DARK_RED = k.DARK_RED
	local DARK_GREEN = k.DARK_GREEN
	local BULBS = k.BULBS

	local MODELS: { [string]: () -> () } = {}

	-- pole of n striped pieces, y is its foot
	local function pole(x: number, y: number, z: number, s: number, h: number, n: number, c1: string, c2: string)
		for i = 1, n do
			local t = if i % 2 == 0 then 0.96 else 1
			box("Body", x, y + (i - 0.5) * h / n, z, s * t, h / n, s * t, if i % 2 == 0 then c2 else c1)
		end
	end

	-- present that stays put wherever it sits (the kit's gift is made of Fin boxes, which flap far out to a side)
	local function parcel(x: number, y: number, z: number, s: number, color: string, ribbon: string)
		box("Body", x, y + s * 0.45, z, s, s * 0.9, s, color)
		box("Body", x, y + s * 0.46, z, s * 0.24, s * 0.96, s * 1.06, ribbon)
		box("Body", x, y + s * 0.46, z, s * 1.06, s * 0.94, s * 0.24, ribbon)
		box("Body", x + s * 0.2, y + s * 1.06, z, s * 0.42, s * 0.24, s * 0.26, ribbon, 0, 0, 28)
		box("Body", x - s * 0.2, y + s * 1.06, z, s * 0.42, s * 0.24, s * 0.26, ribbon, 0, 0, -28)
	end

	-- whole model times s. k.build starts a new box list and leaves it as the current one, so the build around this
	-- function returns the resized boxes.
	local function resized(s: number, model: () -> ()): () -> ()
		return function()
			for _, b in k.build(model) do
				b.x, b.y, b.z = b.x * s, b.y * s, b.z * s
				b.w, b.h, b.l = b.w * s, b.h * s, b.l * s
			end
		end
	end

	-- 1 Coral Cove
	function MODELS.SantaClownfish()
		-- stuck in the chimney: his tail comes out through the back
		local o, brick = "#FF7A1A", "#D9584F"
		box("Body", 0, 0.65, 0.1, 2.3, 1.3, 2.1, DARK_RED)
		for i, y in { 0.3, 0.75 } do
			local d = if i == 1 then 0.2 else -0.2
			box("Body", -0.6 + d, y, -0.97, 0.9, 0.3, 0.1, brick)
			box("Body", 0.6 + d, y, -0.97, 0.9, 0.3, 0.1, brick)
			pair("Body", 1.17, y, -0.35 + d, 0.1, 0.3, 0.8, brick)
			pair("Body", 1.17, y, 0.6 + d, 0.1, 0.3, 0.8, brick)
		end
		box("Body", 0, 1.2, 0.1, 2.6, 0.3, 2.4, RED)
		box("Body", 0, 1.44, 0.1, 2.72, 0.26, 2.52, WHITE)
		pair("Body", 0.7, 1.22, -1.14, 0.4, 0.3, 0.14, WHITE)
		chunk(0, 2.5, 0.05, 1.9, 2.1, 1.8, o)
		box("Body", 0, 1.82, 0.05, 1.98, 0.42, 1.88, WHITE)
		face(0.45, 2.75, -0.88, { eye = 0.42 })
		-- moustache and beard
		pair("Eye", 0.26, 2.22, -0.98, 0.56, 0.24, 0.24, WHITE, 0, 0, -14)
		box("Eye", 0, 1.98, -0.94, 1.1, 0.36, 0.26, WHITE)
		box("Eye", 0, 1.7, -0.98, 0.7, 0.34, 0.26, WHITE)
		-- both fins up: hooray
		pair("Fin", 1.4, 2.7, -0.1, 1.5, 0.7, 0.32, o, 0, 0, 40)
		pair("Fin", 2.0, 3.2, -0.1, 0.42, 0.8, 0.38, WHITE, 0, 0, 40)
		box("Fin", 0, 2.7, 1.1, 0.28, 1.2, 0.5, o)
		box("Fin", 0, 3.14, 1.2, 0.32, 0.4, 0.54, WHITE)
		santaHat(0, 3.4, 0, 1.2)
		tail(1.0, 1.4, 1.1, o, WHITE)
	end

	function MODELS.GingerbreadCrab()
		-- hermit crab in a gingerbread house
		local g, d, wall, window = "#C47A3C", "#9C5A26", "#E0A05E", "#FFE27A"
		chunk(0, 0.95, -0.15, 2.5, 1.0, 2.0, g)
		face(0.5, 1.06, -1.17, { eye = 0.38, mouth = d })
		for i = 0, 2 do
			local z = -0.35 + i * 0.5
			pair("Fin", 1.5, 0.72, z, 0.75, 0.28, 0.3, d, 0, 0, 14)
			pair("Fin", 1.92, 0.36, z, 0.28, 0.7, 0.32, g)
			pair("Fin", 1.92, 0.12, z, 0.32, 0.24, 0.36, WHITE)
		end
		-- raised claws with an icing line
		pair("Fin", 1.45, 1.15, -1.1, 0.36, 0.8, 0.4, d, 0, 0, -28)
		pair("Fin", 1.72, 1.85, -1.2, 0.8, 0.6, 0.56, g)
		pair("Fin", 1.45, 2.34, -1.2, 0.28, 0.56, 0.5, g)
		pair("Fin", 1.98, 2.28, -1.2, 0.28, 0.42, 0.5, g)
		pair("Fin", 1.72, 1.85, -1.5, 0.56, 0.16, 0.08, WHITE)
		-- the house: gable, icing roof with sweets, door, lit windows, candy cane chimney
		box("Body", 0, 1.95, 0.35, 1.8, 1.1, 1.6, wall)
		box("Body", 0, 2.5, 0.35, 1.24, 1.24, 1.56, wall, 0, 0, 45)
		pair("Body", 0.62, 2.88, 0.35, 1.6, 0.26, 2.0, WHITE, 0, 0, -42)
		pair("Body", 1.16, 2.24, 0.0, 0.18, 0.4, 0.3, WHITE)
		pair("Body", 1.16, 2.18, 0.8, 0.18, 0.5, 0.3, WHITE)
		for i, z in { -0.3, 0.35, 1.0 } do
			pair("Glow", 0.72, 3.0, z, 0.28, 0.24, 0.28, BULBS[i], 0, 0, -42)
			box("Body", 0, 3.5, z, 0.3, 0.26, 0.3, if i == 2 then GREEN else RED)
		end
		box("Body", 0, 1.8, -0.48, 0.5, 0.7, 0.1, d)
		box("Glow", 0, 2.55, -0.46, 0.36, 0.36, 0.08, window)
		pair("Glow", 0.92, 1.95, 0.35, 0.08, 0.46, 0.5, window)
		pole(-0.62, 2.85, 0.75, 0.36, 1.05, 4, RED, WHITE)
	end

	-- 2 Kelpwood Forest
	function MODELS.Reinfish()
		-- mid gallop, a string of lights between the antlers
		local b, cream, horn = "#9A6236", "#E9CFA8", "#E2C08A"
		chunk(0, 1.75, 0.55, 1.7, 1.7, 2.7, b)
		box("Body", 0, 1.0, 0.4, 1.2, 0.3, 2.0, cream)
		for _, p in { { 0.35, 2.3 }, { 0.9, 1.95 }, { 1.35, 2.3 } } do
			pair("Body", 0.84, p[2] - 0.1, p[1], 0.1, 0.24, 0.24, cream)
		end
		chunk(0, 2.35, -1.15, 1.8, 1.55, 1.5, b)
		box("Body", 0, 1.98, -1.98, 1.1, 0.72, 0.5, cream)
		box("Glow", 0, 2.14, -2.34, 0.62, 0.56, 0.4, "#FF2E3A")
		face(0.5, 2.6, -1.92, { eye = 0.4 })
		pair("Fin", 1.05, 2.8, -0.9, 0.6, 0.34, 0.3, b, 0, 0, 24)
		-- antlers
		pair("Body", 0.62, 3.45, -0.9, 0.26, 1.1, 0.26, horn, 0, 0, -30)
		pair("Body", 1.2, 3.85, -0.9, 0.95, 0.24, 0.24, horn, 0, 0, 12)
		pair("Body", 1.6, 4.3, -0.9, 0.24, 0.85, 0.24, horn, 0, 0, -8)
		pair("Body", 0.8, 4.35, -0.9, 0.22, 0.8, 0.22, horn, 0, 0, 8)
		pair("Body", 0.52, 3.4, -1.3, 0.2, 0.2, 0.7, horn, 24)
		pair("Body", 1.0, 4.08, -1.08, 0.7, 0.08, 0.08, DARK_GREEN, 0, 0, 32)
		box("Body", 0, 3.88, -1.08, 1.4, 0.08, 0.08, DARK_GREEN)
		for i, p in { { -1.3, 4.1 }, { -0.75, 3.8 }, { 0, 3.72 }, { 0.75, 3.8 }, { 1.3, 4.1 } } do
			box("Glow", p[1], p[2], -1.1, 0.3, 0.34, 0.3, BULBS[i])
		end
		-- harness with a bell, galloping hooves
		box("Body", 0, 1.8, -0.2, 1.78, 1.78, 0.32, RED)
		bell(0, 1.0, -0.75, 0.8)
		for _, l in { { 0.55, 1.05, -0.95, -52 }, { 0.6, 0.6, 0.55, 40 } } do
			local a = math.rad(l[4])
			local dy, dz = math.cos(a) * 0.55, math.sin(a) * 0.55
			pair("Fin", l[1], l[2], l[3], 0.42, 1.0, 0.42, b, l[4])
			pair("Fin", l[1], l[2] - dy, l[3] - dz, 0.5, 0.28, 0.5, "#4A2E1C", l[4])
		end
		dorsal(2.55, 0.9, 0.9, cream)
		tail(1.9, 2.1, 1.3, b, cream)
	end
	MODELS.Reinfish = resized(0.96, MODELS.Reinfish)

	function MODELS.ElfOtter()
		-- toymaker with a big mallet and a toy boat
		local b, cream, shoe = "#7A4E31", "#E8CDA5", "#14743A"
		pair("Body", 0.42, 0.3, -0.1, 0.62, 0.5, 0.95, GREEN)
		pair("Body", 0.42, 0.55, -0.68, 0.4, 0.4, 0.32, GREEN, 28)
		pair("Body", 0.42, 0.88, -0.84, 0.26, 0.26, 0.26, GOLD)
		pair("Body", 0.42, 0.75, 0.05, 0.56, 0.5, 0.6, "#E8313A")
		chunk(0, 1.7, 0.1, 1.6, 1.6, 1.35, b)
		box("Body", 0, 1.65, 0.1, 1.68, 1.1, 1.24, GREEN)
		box("Body", 0, 1.2, 0.1, 1.74, 0.3, 1.42, INK)
		box("Body", 0, 1.2, -0.62, 0.46, 0.42, 0.12, GOLD)
		-- jagged collar
		for i = -1, 1 do
			box("Body", i * 0.5, 2.2, -0.56, 0.4, 0.4, 0.2, RED, 0, 0, 45)
		end
		chunk(0, 3.05, -0.05, 1.8, 1.45, 1.5, b)
		box("Body", 0, 2.8, -0.86, 1.05, 0.55, 0.36, cream)
		box("Eye", 0, 2.98, -1.08, 0.4, 0.26, 0.16, INK)
		face(0.52, 3.2, -0.82, { eye = 0.4 })
		pair("Body", 1.1, 3.2, 0, 0.62, 0.36, 0.26, cream, 0, 0, 24)
		-- long hat that falls to the back
		box("Body", 0, 3.78, 0, 1.7, 0.34, 1.5, RED)
		box("Body", 0, 4.12, 0.05, 1.35, 0.5, 1.2, GREEN)
		box("Body", 0, 4.5, 0.2, 1.0, 0.45, 0.95, shoe)
		box("Body", 0, 4.72, 0.7, 0.68, 0.5, 0.9, GREEN, -14)
		box("Body", 0, 4.42, 1.25, 0.44, 0.44, 0.7, shoe, 42)
		box("Body", 0, 4.05, 1.5, 0.42, 0.42, 0.42, GOLD)
		-- mallet
		pair("Body", 1.0, 1.9, -0.25, 0.42, 0.4, 0.95, b, 24)
		pair("Body", 1.02, 2.1, -0.78, 0.46, 0.44, 0.42, WHITE)
		box("Body", 1.05, 2.7, -0.85, 0.2, 2.2, 0.2, "#C98A4B")
		box("Body", 1.05, 3.9, -0.85, 0.85, 0.8, 1.0, RED)
		box("Body", 1.05, 3.9, -1.42, 0.95, 0.9, 0.24, WHITE)
		box("Body", 1.05, 3.9, -0.28, 0.95, 0.9, 0.24, WHITE)
		-- toy boat
		box("Body", -1.2, 2.30, -0.95, 0.6, 0.3, 1.1, "#4FA3FF")
		box("Body", -1.2, 2.52, -0.95, 0.72, 0.16, 1.3, WHITE)
		box("Body", -1.2, 2.93, -0.95, 0.1, 0.8, 0.1, "#C98A4B")
		box("Body", -1.2, 3.00, -0.72, 0.08, 0.6, 0.5, RED)
		-- swimming tail
		box("Body", 0, 0.95, 0.95, 0.8, 0.6, 0.9, b, 20)
		box("Fin", 0, 0.62, 1.7, 0.95, 0.4, 0.9, b, 12)
		box("Fin", 0, 0.5, 2.4, 1.15, 0.28, 0.75, "#5E3A22")
	end

	-- 3 Sapphire Reef
	function MODELS.CandyCaneEel()
		-- the eel is the candy cane: coil on the floor, hook on top
		for i = 0, 8 do
			local a = math.rad(90 - i * 36)
			local s = 0.92 - math.max(0, i - 4) * 0.08
			local color = if i % 2 == 0 then RED else WHITE
			box("Body", math.cos(a) * 1.15, 0.5, 0.35 + math.sin(a) * 1.15, s, s, 0.86, color, 0, -math.deg(a))
		end
		box("Body", 0, 0.62, 0.9, 1.0, 0.9, 1.0, WHITE)
		for i = 0, 4 do
			local s = if i % 2 == 0 then 1.02 else 0.98
			box("Body", 0, 1.2 + i * 0.52, 1.0, s, 0.54, s, if i % 2 == 0 then RED else WHITE)
		end
		for i = 0, 4 do
			local a = math.rad(8 + i * 36)
			local s = if i % 2 == 0 then 0.98 else 1.02
			local color = if i % 2 == 0 then WHITE else RED
			box("Body", 0, 3.6 + math.sin(a) * 1.05, -0.05 + math.cos(a) * 1.05, s, 0.72, s, color, -math.deg(a))
		end
		-- head
		chunk(0, 3.15, -1.45, 1.65, 1.4, 1.5, WHITE)
		box("Body", 0, 3.15, -0.94, 1.74, 1.48, 0.3, RED)
		box("Body", 0, 2.75, -2.14, 1.0, 0.4, 0.3, RED)
		face(0.46, 3.35, -2.22, { eye = 0.4 })
		pair("Fin", 1.08, 3.3, -0.95, 0.6, 0.7, 0.16, GREEN, 0, 30, 20)
		-- holly on the forehead, big bow on the stick
		pair("Body", 0.42, 4.0, -1.55, 0.72, 0.18, 0.44, GREEN, 0, 0, 22)
		box("Glow", 0, 4.02, -1.6, 0.36, 0.34, 0.36, "#FF4B55")
		pair("Body", 0.62, 2.1, 0.3, 1.0, 0.72, 0.3, GREEN, 0, 0, 18)
		pair("Body", 0.4, 1.45, 0.28, 0.32, 0.95, 0.2, DARK_GREEN, 0, 0, 22)
		box("Body", 0, 2.05, 0.28, 0.46, 0.5, 0.42, GOLD)
		-- crest along the hook
		for i, p in { { 4.65, 1.25, 40 }, { 5.35, 0.35, 10 }, { 5.3, -0.5, -20 } } do
			box("Fin", 0, p[1], p[2], 0.24, 0.5, 0.7, if i == 2 then DARK_GREEN else GREEN, p[3])
		end
		tail(0.8, 1.9, 1.0, GREEN, "#3DDC6B", RED)
	end

	function MODELS.SnowmanPuffer()
		-- two snowballs, the lower one puffed up with ice spikes
		local ice, tip = "#BFE3FF", "#E3F7FF"
		chunk(0, 1.4, 0.25, 2.9, 2.6, 2.7, SNOW)
		chunk(0, 3.25, 0, 2.1, 1.7, 1.9, WHITE)
		for _, p in { { 0.65, 0.95, -18 }, { 1.45, 1.2, 0 }, { 2.05, 0.85, 22 } } do
			pair("Body", 1.52, p[1], p[2], 0.5, 0.34, 0.34, ice, 0, 0, p[3])
			pair("Body", 1.8, p[1] + math.tan(math.rad(p[3])) * 0.28, p[2], 0.34, 0.2, 0.2, tip, 0, 0, p[3])
		end
		for _, x in { -0.65, 0, 0.65 } do
			box("Body", x, 2.65, 1.2, 0.34, 0.5, 0.34, ice, 40)
			box("Body", x, 2.9, 1.41, 0.2, 0.32, 0.2, tip, 40)
		end
		face(0.5, 3.42, -0.96, { eye = 0.44 })
		box("Eye", 0, 3.15, -1.3, 0.34, 0.34, 0.7, "#FF8A1E")
		box("Eye", 0, 3.15, -1.8, 0.2, 0.2, 0.4, "#FF8A1E")
		for i = -2, 2 do
			box("Eye", i * 0.22, 2.72 + math.abs(i) * 0.07, -0.98, 0.16, 0.16, 0.1, INK)
		end
		for _, y in { 1.85, 1.3, 0.8 } do
			box("Eye", 0, y, -1.13, 0.28, 0.28, 0.16, INK)
		end
		-- scarf
		box("Body", 0, 2.42, 0, 2.05, 0.42, 1.9, RED)
		box("Body", -0.6, 1.9, -1.16, 0.46, 0.8, 0.2, RED, 6)
		box("Body", -0.6, 1.5, -1.2, 0.5, 0.24, 0.24, GREEN, 6)
		-- top hat
		box("Body", 0, 4.12, 0.05, 1.9, 0.18, 1.8, INK)
		box("Body", 0, 4.7, 0.05, 1.3, 1.0, 1.2, INK)
		box("Body", 0, 4.36, 0.05, 1.36, 0.3, 1.26, RED)
		pair("Body", 0.24, 4.42, -0.64, 0.42, 0.24, 0.16, GREEN, 0, 0, 24)
		-- stick arms: a broom and a wave
		box("Body", 1.75, 2.1, -0.5, 1.0, 0.18, 0.18, BROWN, 0, 25, 12)
		box("Body", 2.15, 2.3, -0.75, 0.16, 3.6, 0.16, "#C98A4B")
		box("Body", 2.15, 4.3, -0.75, 0.34, 0.2, 0.34, RED)
		box("Body", 2.15, 4.7, -0.75, 0.62, 0.7, 0.4, GOLD)
		box("Body", -1.75, 2.35, -0.1, 1.1, 0.18, 0.18, BROWN, 0, 0, -36)
		box("Body", -2.1, 2.9, -0.1, 0.14, 0.5, 0.14, BROWN, 0, 0, -8)
		tail(1.4, 1.8, 1.0, ice, WHITE, SNOW)
	end

	-- 4 Sunken Shipwreck
	function MODELS.NutcrackerShark()
		-- a whole walnut between the wooden jaws
		local g, mouth = "#6F86A6", "#8E1F2A"
		chunk(0, 1.85, 0.8, 1.9, 1.9, 3.4, g)
		box("Body", 0, 0.98, 0.9, 1.3, 0.3, 2.6, WHITE)
		-- red uniform with gold braid
		box("Body", 0, 1.86, 0.55, 1.98, 1.96, 1.5, RED)
		for i = 0, 2 do
			pair("Body", 1.0, 1.95, 0.1 + i * 0.45, 0.08, 0.8, 0.16, GOLD)
		end
		pair("Body", 1.02, 2.75, 0.55, 0.6, 0.2, 1.1, GOLD)
		pair("Body", 1.24, 2.5, 0.55, 0.12, 0.4, 1.0, GOLD)
		-- head with the jaw wide open
		chunk(0, 2.65, -1.35, 2.05, 1.3, 1.9, g)
		box("Body", 0, 1.6, -0.95, 1.6, 1.0, 0.7, mouth)
		box("Body", 0, 0.78, -1.5, 1.8, 0.5, 1.9, g)
		pair("Body", 0.95, 1.25, -0.75, 0.2, 1.1, 0.5, g)
		pair("Body", 1.07, 0.85, -0.75, 0.12, 0.4, 0.4, GOLD, 45)
		box("Eye", 0, 1.98, -2.16, 1.6, 0.36, 0.2, WHITE)
		box("Eye", 0, 1.16, -2.3, 1.6, 0.34, 0.2, WHITE)
		for i = -1, 1 do
			box("Eye", i * 0.4, 1.98, -2.27, 0.07, 0.36, 0.05, INK)
			box("Eye", i * 0.4, 1.16, -2.41, 0.07, 0.34, 0.05, INK)
		end
		box("Body", 0, 1.56, -1.8, 0.8, 0.62, 0.8, "#A8703A")
		box("Body", 0, 1.56, -1.8, 0.14, 0.7, 0.88, "#7A4B22")
		pair("Eye", 0.42, 2.3, -2.4, 0.7, 0.22, 0.2, INK, 0, 0, 12)
		face(0.56, 2.8, -2.32, { eye = 0.4, brow = INK })
		box("Body", 0, 0.45, -2.2, 0.9, 0.6, 0.4, WHITE)
		-- tall shako
		box("Body", 0, 3.4, -1.3, 1.7, 0.24, 1.7, INK)
		box("Body", 0, 4.05, -1.25, 1.4, 1.15, 1.4, RED)
		box("Body", 0, 4.66, -1.25, 1.54, 0.2, 1.54, GOLD)
		box("Body", 0, 4.05, -1.98, 0.5, 0.5, 0.12, GOLD, 0, 0, 45)
		box("Body", 0, 4.95, -1.75, 0.36, 0.9, 0.36, WHITE)
		dorsal(2.75, 1.9, 1.2, g)
		sideFins(0.95, 1.1, 0.1, 1.3, g, WHITE)
		tail(1.9, 2.75, 1.25, g, WHITE)
	end

	function MODELS.GiftTurtle()
		-- the present on its back is open and full of toys
		local g, d, bear = "#6CC24A", "#4E9A33", "#9A6236"
		box("Body", 0, 0.62, 0.3, 2.3, 0.4, 2.4, "#F3E3B0")
		box("Body", 0, 1.6, 0.45, 2.5, 1.7, 2.4, RED)
		box("Body", 0, 1.6, 0.45, 0.5, 1.76, 2.48, GOLD)
		box("Body", 0, 1.6, 0.45, 2.58, 1.74, 0.5, GOLD)
		pair("Body", 1.2, 2.42, 0.45, 0.24, 0.26, 2.6, DARK_RED)
		box("Body", 0, 2.42, -0.72, 2.6, 0.24, 0.24, DARK_RED)
		-- lid thrown open
		box("Body", 0, 3.35, 1.95, 2.7, 0.3, 2.0, DARK_RED, 70)
		box("Body", 0, 3.35, 1.93, 0.5, 0.36, 2.06, GOLD, 70)
		pair("Body", 0.45, 4.42, 2.05, 0.85, 0.5, 0.36, GOLD, 0, 0, 26)
		-- toys: teddy, candy cane, star, ball
		chunk(0.05, 2.95, 0.5, 1.15, 1.0, 1.0, bear)
		box("Body", 0.05, 2.78, -0.03, 0.55, 0.36, 0.2, "#E9CFA8")
		box("Eye", 0.05, 2.86, -0.15, 0.2, 0.14, 0.08, INK)
		for _, x in { -1, 1 } do
			box("Eye", 0.05 + x * 0.28, 3.1, -0.04, 0.16, 0.2, 0.08, INK)
			box("Body", 0.05 + x * 0.45, 3.5, 0.55, 0.38, 0.38, 0.26, bear)
		end
		pole(0.9, 2.4, 0.1, 0.26, 1.35, 5, WHITE, RED)
		box("Body", 0.74, 3.85, 0.1, 0.64, 0.3, 0.3, RED)
		star(-0.85, 3.25, 0.2, 0.85, "#FFE27A")
		box("Body", -0.75, 2.6, -0.2, 0.6, 0.55, 0.6, "#4FA3FF")
		-- turtle
		chunk(0, 1.1, -1.5, 1.6, 1.35, 1.5, g)
		face(0.45, 1.25, -2.27, { eye = 0.42, mouth = d })
		santaHat(0, 1.75, -1.45, 0.9)
		pair("Fin", 1.5, 0.45, -0.65, 1.3, 0.28, 0.8, g, 0, -24, -12)
		pair("Fin", 2.1, 0.3, -0.4, 0.5, 0.3, 0.66, d, 0, -24, -12)
		pair("Fin", 1.35, 0.35, 1.5, 0.9, 0.26, 0.6, g, 0, -34, -12)
		box("Fin", 0, 0.6, 1.95, 0.4, 0.3, 0.7, d)
	end

	-- 5 Twilight Waters
	function MODELS.JingleJelly()
		-- a golden bell with candy ribbon arms, each with a jingle bell
		local dark = "#E0A21E"
		box("Body", 0, 3.95, 0, 1.5, 0.6, 1.5, GOLD)
		box("Body", 0, 3.45, 0, 2.2, 0.7, 2.2, GOLD)
		box("Body", 0, 2.75, 0, 2.6, 0.95, 2.6, GOLD)
		box("Body", 0, 3.3, 0, 2.66, 0.2, 2.66, RED)
		box("Body", 0, 2.2, 0, 3.1, 0.4, 3.1, GOLD)
		box("Body", 0, 2.0, 0, 3.4, 0.24, 3.4, dark)
		face(0.55, 2.78, -1.32, { eye = 0.48, mouth = INK })
		for i = 0, 4 do
			box("Glow", -1.24 + i * 0.62, 2.22, -1.58, 0.24, 0.24, 0.12, BULBS[i + 1])
			pair("Glow", 1.58, 2.22, -1.0 + i * 0.52, 0.12, 0.24, 0.24, BULBS[i + 1])
		end
		-- bow with holly on top
		pair("Body", 0.62, 4.5, 0, 1.0, 0.66, 0.42, RED, 0, 0, 24)
		pair("Body", 0.5, 4.28, -0.62, 0.36, 0.8, 0.2, DARK_RED, -30, 0, 26)
		box("Body", 0, 4.42, 0, 0.5, 0.52, 0.52, GREEN)
		-- arms that curl outward
		for i = 0, 5 do
			local a = math.rad(30 + i * 60)
			local cx, cz, turn = math.cos(a), math.sin(a), -math.deg(a)
			for q = 0, 2 do
				local r = 0.85 + q * q * 0.1
				local color = if (q + i) % 2 == 0 then RED else WHITE
				box("Body", cx * r, 1.62 - q * 0.48, cz * r, 0.5, 0.52, 0.5, color, 0, turn)
			end
			box("Body", cx * 1.5, 0.32, cz * 1.5, 0.66, 0.5, 0.66, if i % 2 == 0 then GOLD else GREEN)
		end
		box("Glow", 0, 1.45, 0, 0.8, 0.8, 0.8, "#FFE27A")
	end
	MODELS.JingleJelly = resized(0.95, MODELS.JingleJelly)

	function MODELS.CarolPenguin()
		-- sings from a book under a street lamp
		local n, orange, post = "#27356B", "#FF9F1C", "#1F4A38"
		pair("Body", 0.52, 0.2, -0.35, 0.8, 0.34, 1.2, orange)
		chunk(0, 1.65, 0.15, 2.2, 2.6, 1.9, n)
		box("Body", 0, 1.45, -0.72, 1.4, 1.8, 0.24, WHITE)
		chunk(0, 3.4, 0.05, 2.1, 1.6, 1.8, n)
		pair("Body", 0.45, 3.45, -0.86, 0.8, 1.0, 0.12, WHITE)
		face(0.48, 3.6, -0.95, { eye = 0.42 })
		-- open beak
		box("Eye", 0, 3.24, -1.18, 0.8, 0.22, 0.6, orange, 14)
		box("Eye", 0, 3.0, -0.96, 0.6, 0.36, 0.16, "#8E1F2A")
		box("Eye", 0, 2.78, -1.1, 0.7, 0.18, 0.46, orange, -14)
		-- earmuffs and a long striped scarf
		box("Body", 0, 4.28, 0.05, 2.2, 0.2, 0.4, WHITE)
		pair("Body", 1.1, 3.95, 0.05, 0.2, 0.8, 0.4, WHITE)
		pair("Body", 1.2, 3.4, 0.05, 0.36, 0.9, 0.9, RED)
		box("Body", 0, 2.6, 0.08, 2.1, 0.44, 1.9, RED)
		for i = 0, 2 do
			box("Body", -0.62, 2.22 - i * 0.36, -0.96, 0.5, 0.37, 0.2, if i == 1 then WHITE else RED)
		end
		-- song book
		pair("Body", 0.42, 1.62, -1.45, 0.85, 0.12, 0.9, GREEN, 28, 0, 14)
		pair("Body", 0.4, 1.74, -1.45, 0.72, 0.1, 0.76, WHITE, 28, 0, 14)
		pair("Body", 1.1, 1.75, -0.75, 0.32, 0.5, 1.2, n, 12, 18)
		-- lamp with snow on it
		box("Body", 1.95, 0.15, 0.2, 0.7, 0.3, 0.7, post)
		box("Body", 1.95, 1.9, 0.2, 0.24, 3.4, 0.24, post)
		box("Body", 1.95, 3.62, 0.2, 0.6, 0.16, 0.6, post)
		box("Glow", 1.95, 4.05, 0.2, 0.56, 0.74, 0.56, "#FFE27A")
		box("Body", 1.95, 4.5, 0.2, 0.86, 0.2, 0.86, post)
		box("Body", 1.95, 4.68, 0.2, 0.7, 0.2, 0.7, WHITE)
		pair("Fin", 0.42, 0.5, 1.2, 0.5, 0.26, 0.8, n, 14, 18)
		-- music notes
		for _, p in { { -1.75, 3.7, -0.5, "#FFE27A" }, { -1.4, 4.7, -0.1, "#FF7BE5" } } :: { { any } } do
			box("Glow", p[1], p[2], p[3], 0.36, 0.28, 0.2, p[4])
			box("Glow", p[1] - 0.14, p[2] + 0.38, p[3], 0.1, 0.62, 0.14, p[4])
			box("Glow", p[1] - 0.3, p[2] + 0.62, p[3], 0.36, 0.16, 0.14, p[4])
		end
	end
	MODELS.CarolPenguin = resized(0.86, MODELS.CarolPenguin)

	-- 6 Midnight Trench
	function MODELS.LanternAngler()
		-- its body is an iron lantern, the light shines out of the belly
		local p, deep, fin, light = "#3B2A66", "#241843", "#7A5BD0", "#FFD873"
		box("Body", 0, 0.75, 0.75, 2.6, 0.4, 2.4, deep)
		box("Glow", 0, 1.95, 0.75, 1.9, 2.1, 1.8, light)
		box("Glow", 0, 1.8, 0.75, 1.96, 0.9, 0.7, "#FF9F3C")
		for _, z in { -0.2, 1.7 } do
			pair("Body", 1.05, 1.95, z, 0.34, 2.1, 0.34, p)
		end
		pair("Body", 1.04, 1.95, 0.75, 0.16, 2.1, 0.18, p)
		pair("Body", 1.05, 1.95, 0.75, 0.16, 0.18, 1.7, p)
		box("Body", 0, 3.1, 0.75, 2.7, 0.34, 2.5, p)
		box("Body", 0, 3.42, 0.75, 2.0, 0.36, 1.8, fin)
		box("Body", 0, 3.75, 0.75, 1.2, 0.34, 1.1, p)
		pair("Body", 0.36, 4.15, 0.75, 0.16, 0.5, 0.2, GOLD)
		box("Body", 0, 4.42, 0.75, 0.88, 0.16, 0.2, GOLD)
		pair("Body", 0.9, 3.34, -0.42, 0.7, 0.16, 0.3, WHITE)
		-- head and a huge jaw
		chunk(0, 2.15, -1.05, 2.5, 1.7, 1.7, p)
		box("Body", 0, 0.95, -1.35, 2.5, 0.7, 2.1, p)
		box("Body", 0, 1.35, -1.3, 2.1, 0.4, 1.4, "#8E1F2A")
		for i = -2, 2 do
			box("Eye", i * 0.48, 1.5, -2.24, 0.28, if i % 2 == 0 then 0.6 else 0.4, 0.24, WHITE)
		end
		pair("Eye", 0.72, 1.28, -1.92, 0.24, 0.4, 0.2, WHITE)
		face(0.62, 2.35, -1.92, { eye = 0.5, brow = fin })
		-- the lure is a small red lantern on a hook
		box("Body", 0, 3.7, -1.35, 0.24, 1.8, 0.24, INK, -14)
		box("Body", 0, 4.55, -2.05, 0.24, 0.24, 1.3, INK)
		box("Body", 0, 4.3, -2.6, 0.14, 0.4, 0.14, INK)
		box("Body", 0, 4.08, -2.6, 0.8, 0.18, 0.8, RED)
		box("Glow", 0, 3.7, -2.6, 0.58, 0.6, 0.58, "#FFE27A")
		box("Body", 0, 3.34, -2.6, 0.74, 0.18, 0.74, RED)
		pair("Body", 0.26, 4.68, -2.6, 0.5, 0.16, 0.32, GREEN, 0, 0, 22)
		sideFins(1.25, 1.0, -0.2, 1.3, fin, "#B79BFF")
		tail(1.7, 2.3, 1.3, fin, "#B79BFF", p)
	end
	MODELS.LanternAngler = resized(0.85, MODELS.LanternAngler)

	function MODELS.SnowOwlfish()
		-- wings wide open on a snowy branch
		local grey, pale, blue = "#9FB4CC", "#CFE4F7", "#4FA3FF"
		box("Body", 0, 0.35, 0.1, 3.6, 0.55, 0.6, BROWN)
		pair("Body", 1.86, 0.35, 0.1, 0.1, 0.4, 0.44, "#D9A76A")
		box("Body", 0.95, 0.68, 0.1, 1.3, 0.16, 0.66, WHITE)
		for i = 0, 2 do
			box("Body", -1.35, 0.5 + i * 0.05, -0.25 + i * 0.3, 0.8, 0.16, 0.26, GREEN, 0, -40 + i * 40, 14)
		end
		box("Glow", -1.15, 0.72, -0.15, 0.3, 0.3, 0.3, "#FF4B55")
		pair("Eye", 0.42, 0.66, -0.25, 0.5, 0.3, 0.34, "#FF9F1C")
		chunk(0, 1.75, 0.1, 2.0, 2.0, 1.7, WHITE)
		for r = 0, 2 do
			for q = 0, 1 do
				pair("Body", 0.24 + q * 0.42 - (r % 2) * 0.1, 1.1 + r * 0.36, -0.78, 0.22, 0.16, 0.08, grey)
			end
		end
		chunk(0, 3.1, -0.1, 2.3, 1.7, 1.8, WHITE)
		pair("Eye", 0.52, 3.2, -1.02, 0.96, 1.0, 0.12, GOLD)
		pair("Eye", 0.52, 3.2, -1.08, 0.6, 0.7, 0.12, INK)
		for _, x in { -0.52, 0.52 } do
			box("Eye", x - 0.12, 3.36, -1.15, 0.22, 0.24, 0.08, WHITE)
		end
		box("Eye", 0, 2.8, -1.16, 0.36, 0.5, 0.4, "#FF9F1C")
		pair("Body", 0.62, 3.78, -1.02, 0.95, 0.2, 0.3, grey, 0, 0, 20)
		pair("Body", 1.0, 4.05, -0.4, 0.4, 0.7, 0.4, pale, 0, 0, -24)
		santaHat(0, 3.86, 0, 0.95, blue)
		featherWings(0.85, 2.0, 0.25, 1.35, WHITE, blue, { 58, 32, 6 })
		tail(1.3, 1.3, 1.2, pale, blue, WHITE)
	end
	MODELS.SnowOwlfish = resized(0.92, MODELS.SnowOwlfish)

	-- 7 Abyssal Kingdom
	function MODELS.WreathRay()
		-- a standing wreath with the ray flying through it
		local lime = "#2FBF5E"
		local cy, z0 = 2.55, 0.35
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			local x, y = math.cos(a) * 1.85, cy + math.sin(a) * 1.85
			local even = i % 2 == 0
			local s = if even then 0.86 else 0.72
			local color, lean = if even then GREEN else DARK_GREEN, if even then 10 else -10
			box("Body", x, y, z0, s, 1.12, s, color, 0, 0, math.deg(a) + lean)
			if i % 3 ~= 0 then
				box("Glow", x, y, z0 - 0.46, 0.3, 0.3, 0.24, BULBS[i % 5 + 1])
			end
		end
		-- the ray
		chunk(0, 2.45, -0.45, 2.1, 1.4, 1.9, lime)
		box("Body", 0, 1.95, -0.4, 1.4, 0.3, 1.4, WHITE)
		face(0.52, 2.55, -1.42, { eye = 0.44, mouth = INK })
		pair("Body", 0.72, 3.1, -1.15, 0.3, 0.5, 0.5, lime, -24)
		pair("Fin", 2.6, 2.7, 0.25, 1.2, 0.3, 1.5, lime, 0, -14, 12)
		pair("Fin", 3.3, 2.88, 0.5, 0.8, 0.28, 1.0, GREEN, 0, -18, 16)
		pair("Fin", 3.75, 3.05, 0.72, 0.42, 0.3, 0.6, WHITE, 0, -18, 16)
		-- four advent candles, bow
		for i, x in { -0.95, -0.32, 0.32, 0.95 } do
			local y = 4.95 - math.abs(x) * 0.42
			box("Body", x, y, z0, 0.32, 0.8, 0.32, if i % 2 == 0 then WHITE else RED)
			box("Glow", x, y + 0.56, z0, 0.22, 0.36, 0.22, "#FFD23F")
		end
		pair("Body", 0.55, 0.95, -0.3, 1.0, 0.72, 0.3, RED, 0, 0, 18)
		pair("Body", 0.36, 0.42, -0.3, 0.34, 0.8, 0.2, DARK_RED, 0, 0, 20)
		box("Body", 0, 0.9, -0.36, 0.42, 0.46, 0.4, GOLD)
		-- candy cane tail with a star
		for i = 0, 4 do
			box("Body", 0, 2.4 + i * 0.12, 0.9 + i * 0.46, 0.4, 0.4, 0.5, if i % 2 == 0 then RED else WHITE, -14)
		end
		star(0, 3.15, 3.3, 0.9, "#FFE27A")
	end
	MODELS.WreathRay = resized(0.98, MODELS.WreathRay)

	function MODELS.KrampusGoatfish()
		-- on its hind legs, basket on the back, chain in the fist
		local b, fur, horn, bone = "#3A3140", "#574A60", "#B09B6C", "#D9C9A3"
		pair("Body", 0.52, 1.0, 0.25, 0.75, 0.9, 0.85, b, -14)
		pair("Body", 0.52, 0.5, 0.35, 0.46, 0.7, 0.46, b, 16)
		pair("Body", 0.52, 0.16, 0.2, 0.62, 0.32, 0.74, INK)
		chunk(0, 2.2, 0.2, 2.0, 1.8, 1.5, b)
		box("Body", 0, 2.4, -0.55, 1.2, 1.1, 0.24, fur)
		box("Body", 0, 1.75, -0.6, 0.8, 0.5, 0.2, fur, 0, 0, 45)
		box("Body", 0, 1.42, 0.2, 2.06, 0.26, 1.56, DARK_RED)
		-- head, long tongue
		chunk(0, 3.65, -0.3, 1.7, 1.4, 1.5, b)
		box("Body", 0, 3.35, -1.2, 1.0, 0.7, 0.6, fur)
		pair("Eye", 0.36, 3.02, -1.44, 0.16, 0.3, 0.14, WHITE)
		box("Body", 0, 2.65, -1.52, 0.42, 1.0, 0.14, "#FF4B55")
		box("Body", 0, 2.12, -1.66, 0.42, 0.18, 0.36, "#FF4B55", 20)
		face(0.46, 3.9, -1.06, { eye = 0.42, color = "#FF2E3A", cheek = false, brow = bone })
		pair("Fin", 1.1, 3.6, -0.2, 0.7, 0.28, 0.3, b, 0, 0, -20)
		-- horns that sweep out and up
		pair("Body", 0.72, 4.45, -0.35, 0.5, 0.75, 0.5, horn, 0, 0, -38)
		pair("Body", 1.22, 4.85, -0.3, 0.8, 0.44, 0.46, bone, 0, 0, 14)
		pair("Body", 1.62, 5.25, -0.3, 0.38, 0.75, 0.4, horn, 0, 0, 12)
		pair("Body", 1.45, 5.75, -0.3, 0.26, 0.5, 0.28, bone, 0, 0, 30)
		-- basket with coal and a present
		box("Body", 0, 2.35, 1.45, 1.8, 1.7, 1.2, "#8A5A34")
		box("Body", 0, 2.35, 1.45, 1.88, 0.2, 1.28, "#5E3A22")
		box("Body", 0, 3.2, 1.45, 2.0, 0.24, 1.4, "#5E3A22")
		parcel(-0.45, 3.2, 1.45, 0.85, RED, GOLD)
		box("Body", 0.5, 3.45, 1.5, 0.75, 0.6, 0.75, INK, 0, 24, 14)
		-- arms: chain with a bell, birch twigs
		pair("Body", 1.2, 2.5, -0.35, 0.5, 0.55, 1.1, b, 10)
		pair("Body", 1.2, 2.5, -1.0, 0.56, 0.5, 0.44, fur)
		for i = 0, 2 do
			box("Body", 1.2, 2.1 - i * 0.36, -1.05, if i % 2 == 0 then 0.34 else 0.14, 0.4, 0.14, GOLD)
		end
		bell(1.2, 0.95, -1.05, 0.85)
		for i = -1, 1 do
			box("Body", -1.45 + i * 0.2, 3.2, -1.1, 0.14, 1.5, 0.14, "#A8703A", 0, 0, 16 - i * 9)
		end
		-- fish tail
		box("Body", 0, 1.1, 1.0, 0.7, 0.6, 0.9, b)
		tail(1.0, 1.9, 1.05, RED, GOLD, b)
	end

	-- 8 The Forgotten Deep
	function MODELS.MistletoeKraken()
		-- four arms up, each with something it stole from the tree
		local g, mint, dark = "#1B7F5A", "#58D6A0", "#0E4A34"
		chunk(0, 2.5, 0.3, 2.8, 2.4, 2.5, g)
		chunk(0, 3.85, 0.5, 2.3, 1.7, 2.1, g)
		face(0.62, 2.45, -0.97, { eye = 0.52, brow = dark })
		box("Eye", 0, 1.78, -0.96, 0.7, 0.16, 0.12, dark)
		for _, p in { { 0.45, 3.65 }, { 0.75, 4.2 } } do
			pair("Body", p[1], p[2], -0.58, 0.26, 0.26, 0.14, mint, 0, 0, 45)
		end
		-- mistletoe crown with pearls
		pair("Body", 0.95, 4.95, 0.5, 1.6, 0.26, 0.6, mint, 0, 0, 22)
		pair("Body", 0.5, 4.95, -0.2, 0.55, 0.26, 1.2, "#8FE36B", -20, 26)
		box("Glow", 0, 5.0, 0.1, 0.5, 0.5, 0.5, "#FFF3F3")
		pair("Glow", 0.4, 4.9, 0.45, 0.42, 0.42, 0.42, "#FFF3F3")
		-- arms on the floor
		for _, p in { { 0.8, -1.15, -24 }, { 1.35, 1.1, 35 } } do
			pair("Body", p[1], 0.85, p[2] * 0.7, 0.7, 1.1, 0.8, g, 0, p[3])
			pair("Body", p[1] * 1.25, 0.35, p[2] * 1.35, 0.66, 0.6, 1.1, g, 0, p[3])
			pair("Body", p[1] * 1.5, 0.55, p[2] * 1.85, 0.46, 0.8, 0.42, mint, 0, p[3])
		end
		-- raised arms
		for _, z in { -0.55, 1.3 } do
			local out = if z < 0 then 0 else -0.15
			pair("Body", 1.6 + out, 1.45, z, 1.2, 0.66, 0.68, g, 0, 0, 20)
			pair("Body", 2.25 + out, 2.15, z, 0.62, 1.2, 0.62, g, 0, 0, -10)
			pair("Body", 2.1 + out, 3.0, z, 0.5, 0.9, 0.5, mint, 0, 0, 20)
		end
		parcel(2.0, 3.35, -0.55, 0.85, RED, GOLD)
		pole(-2.2, 2.9, -0.95, 0.3, 1.9, 5, WHITE, RED)
		box("Body", -1.98, 4.93, -0.95, 0.8, 0.34, 0.34, RED)
		star(1.9, 4.1, 1.3, 1.1, "#FFE27A")
		box("Glow", -1.9, 3.85, 1.3, 0.85, 0.85, 0.85, "#FF4B55")
		box("Body", -1.9, 4.36, 1.3, 0.34, 0.24, 0.34, GOLD)
	end

	function MODELS.PolarBearwhale()
		-- carries its own igloo
		local ice, line, blue = "#BFE3FF", "#7FB4E0", "#CFE4F7"
		chunk(0, 1.5, 1.2, 2.8, 2.2, 4.0, WHITE)
		box("Body", 0, 0.56, 1.0, 2.0, 0.4, 3.2, blue)
		chunk(0, 2.0, -1.6, 2.4, 2.0, 1.8, WHITE)
		pair("Body", 0.85, 3.05, -1.4, 0.6, 0.56, 0.4, WHITE)
		pair("Body", 0.85, 3.02, -1.62, 0.34, 0.32, 0.1, PINK)
		box("Body", 0, 1.65, -2.6, 1.2, 0.75, 0.5, blue)
		box("Eye", 0, 1.9, -2.9, 0.5, 0.34, 0.2, INK)
		box("Eye", 0, 1.45, -2.88, 0.12, 0.3, 0.08, INK)
		face(0.62, 2.3, -2.52, { eye = 0.44 })
		-- scarf
		box("Body", 0, 1.75, -0.62, 2.7, 2.1, 0.44, RED)
		box("Body", 0, 1.75, -0.62, 2.76, 2.16, 0.16, GREEN)
		box("Body", -1.42, 1.0, -0.75, 0.2, 1.1, 0.5, RED, 8)
		-- igloo with a lit door
		box("Body", 0, 2.85, 1.4, 2.4, 0.7, 2.4, ice)
		box("Body", 0, 3.4, 1.4, 2.0, 0.6, 2.0, WHITE)
		box("Body", 0, 3.85, 1.4, 1.4, 0.5, 1.4, ice)
		box("Body", 0, 3.18, 1.4, 2.44, 0.08, 2.44, line)
		box("Body", 0, 3.68, 1.4, 2.04, 0.08, 2.04, line)
		for _, z in { 0.8, 1.6, 2.2 } do
			pair("Body", 1.2, 2.88, z, 0.08, 0.5, 0.08, line)
		end
		pair("Body", 1.0, 3.42, 1.2, 0.08, 0.4, 0.08, line)
		box("Body", 0, 2.97, 0.05, 1.2, 0.9, 0.7, WHITE)
		box("Glow", 0, 2.9, -0.32, 0.7, 0.66, 0.1, "#FFD873")
		-- striped flag pole
		pole(0, 4.0, 1.6, 0.2, 1.4, 5, RED, WHITE)
		box("Fin", 0, 5.1, 2.15, 0.12, 0.6, 0.95, RED)
		box("Body", 0, 5.48, 1.6, 0.32, 0.32, 0.32, GOLD)
		-- paws, claws, whale tail
		pair("Fin", 1.75, 0.8, -0.6, 1.2, 0.5, 1.0, WHITE, 0, -20, -14)
		pair("Fin", 2.3, 0.6, -0.8, 0.4, 0.5, 0.9, blue, 0, -20, -14)
		box("Body", 0, 1.7, 3.3, 1.5, 1.2, 1.0, WHITE, 14)
		fluke(2.0, 3.9, 1.35, WHITE, blue)
	end

	-- 9 Magma Rift
	function MODELS.YuleLogSalamander()
		local bark, dark, wood, skin, light = "#6B4226", "#4A2C17", "#D9A066", "#E8542A", "#FFB36B"
		-- the log it lives in, embers in the cracks
		chunk(0, 1.4, 0.5, 2.1, 1.8, 2.9, bark)
		box("Body", 0, 1.4, -0.98, 1.55, 1.4, 0.2, wood)
		box("Body", 0, 1.4, 1.96, 1.5, 1.2, 0.2, wood)
		for i = 0, 2 do
			pair("Body", 1.04, 1.0 + (i % 2) * 0.62, -0.4 + i * 0.85, 0.14, 0.24, 0.8, dark)
			pair("Glow", 1.05, 1.62 - (i % 2) * 0.62, -0.3 + i * 0.85, 0.12, 0.16, 0.5, "#FF7A1E", 12)
		end
		box("Body", -1.3, 1.95, 1.25, 0.8, 0.42, 0.42, bark, 0, 0, -30)
		box("Body", -1.6, 2.12, 1.25, 0.14, 0.3, 0.3, wood, 0, 0, -30)
		-- snow and holly
		box("Body", 0, 2.32, 0.35, 1.5, 0.22, 2.2, WHITE)
		pair("Body", 0.85, 2.1, 0.1, 0.42, 0.5, 0.9, WHITE)
		pair("Body", 0.36, 2.52, -0.25, 0.7, 0.14, 0.4, GREEN, 0, 26, 14)
		box("Eye", 0, 2.6, -0.3, 0.32, 0.3, 0.32, RED)
		-- head pokes out of the front end
		chunk(0, 1.6, -1.8, 2.1, 1.6, 1.6, skin)
		box("Body", 0, 1.1, -2.6, 1.55, 0.5, 0.3, light)
		face(0.62, 1.8, -2.61, { eye = 0.46 })
		box("Eye", 0, 1.3, -2.76, 0.5, 0.12, 0.08, INK)
		pair("Fin", 1.2, 1.75, -1.45, 0.75, 0.26, 0.3, light, 0, -20, 32)
		pair("Fin", 1.2, 1.3, -1.45, 0.7, 0.26, 0.3, light, 0, -20, -8)
		for i = -1, 1 do
			box("Eye", i * 0.5, 2.42, -1.75 + math.abs(i) * 0.25, 0.34, 0.12, 0.34, "#FFD23F", 0, 45)
		end
		for _, z in { -0.45, 1.45 } do
			pair("Fin", 1.1, 0.55, z, 0.7, 0.42, 0.5, skin, 0, 0, -32)
			pair("Fin", 1.38, 0.16, z - 0.14, 0.62, 0.28, 0.76, light)
		end
		-- tail curls up like a torch
		tube(6, 0.95, 0.56, function(t: number)
			return 0, 1.3 + 2.1 * math.max(t, 0) ^ 1.4, 2.1 + 1.25 * math.sin(t * 2.5)
		end, skin, { alt = light })
		box("Glow", 0, 3.75, 2.75, 0.95, 0.7, 0.95, "#FF6A1E")
		box("Glow", 0, 4.0, 2.75, 0.66, 1.1, 0.66, "#FFA61E", 0, 45)
		box("Glow", 0.1, 4.45, 2.8, 0.36, 0.9, 0.36, "#FFE36B", 0, 0, -8)
		pair("Glow", 0.52, 3.95, 2.75, 0.28, 0.6, 0.3, "#FF6A1E", 0, 0, -14)
		-- a marshmallow on a stick, toasting
		box("Body", 0, 3.05, 1.2, 0.14, 1.7, 0.14, dark, 32)
		box("Body", 0, 3.75, 1.64, 0.55, 0.62, 0.55, SNOW, 32)
		box("Body", 0, 3.98, 1.78, 0.58, 0.2, 0.58, wood, 32)
	end

	function MODELS.CocoaHippo()
		local b, light, cocoa = "#8C5A44", "#A8745B", "#5B301C"
		-- the mug
		box("Body", 0, 1.65, 0.4, 2.46, 2.4, 2.46, RED)
		box("Body", 0, 1.65, 0.4, 2.9, 2.2, 2.0, RED)
		box("Body", 0, 1.65, 0.4, 2.0, 2.2, 2.9, RED)
		box("Body", 0, 0.62, 0.4, 2.62, 0.3, 2.62, DARK_RED)
		box("Body", 0, 1.35, 0.4, 2.96, 0.72, 2.06, WHITE)
		box("Body", 0, 1.35, 0.4, 2.06, 0.72, 2.96, WHITE)
		box("Body", 0, 1.35, 0.4, 2.56, 0.72, 2.56, WHITE)
		for i = -1, 1 do
			pair("Body", 1.49, 1.35, 0.4 + i * 0.66, 0.1, 0.36, 0.36, if i == 0 then RED else GREEN, 45)
			box("Body", i * 0.66, 1.35, -1.09, 0.36, 0.36, 0.1, if i == 0 then RED else GREEN, 0, 0, 45)
		end
		-- rim and cocoa
		pair("Body", 1.32, 2.85, 0.4, 0.4, 0.34, 2.5, WHITE)
		box("Body", 0, 2.85, 1.66, 2.5, 0.34, 0.4, WHITE)
		box("Body", 0, 2.85, -0.86, 2.5, 0.34, 0.4, WHITE)
		box("Body", 0, 2.84, 0.4, 2.4, 0.14, 2.3, cocoa)
		-- handle that ends in a fish tail
		box("Body", 0, 2.3, 2.15, 0.44, 0.42, 0.9, RED)
		box("Body", 0, 1.1, 2.15, 0.44, 0.42, 0.9, RED)
		box("Body", 0, 1.7, 2.55, 0.46, 1.5, 0.42, RED)
		box("Fin", 0, 2.45, 3.0, 0.3, 0.5, 1.0, b, -38)
		box("Fin", 0, 1.0, 3.0, 0.3, 0.5, 1.0, b, 38)
		-- hippo in the bath
		chunk(0, 3.4, -0.3, 1.95, 1.55, 1.5, b)
		chunk(0, 3.1, -1.25, 2.1, 1.0, 1.1, light)
		pair("Eye", 0.4, 3.38, -1.82, 0.26, 0.2, 0.1, INK)
		pair("Eye", 0.78, 3.05, -1.8, 0.28, 0.2, 0.1, PINK)
		pair("Eye", 0.42, 2.56, -1.55, 0.3, 0.34, 0.24, WHITE)
		face(0.55, 3.82, -1.06, { eye = 0.4, cheek = false })
		pair("Body", 0.92, 4.02, 0.0, 0.46, 0.5, 0.3, b, 0, 0, -20)
		pair("Body", 1.2, 2.72, -0.98, 0.6, 0.85, 0.6, b, 0, 0, 10)
		pair("Body", 1.2, 2.3, -1.2, 0.5, 0.24, 0.3, cocoa)
		-- whipped cream with a cherry
		box("Body", 0, 4.22, -0.25, 1.2, 0.32, 1.16, WHITE)
		box("Body", 0, 4.5, -0.2, 0.75, 0.34, 0.7, SNOW, 0, 30)
		box("Eye", 0, 4.8, -0.2, 0.36, 0.34, 0.36, RED)
		-- marshmallows and a candy cane
		box("Body", -0.72, 3.06, 1.0, 0.6, 0.44, 0.6, WHITE, 0, 24)
		box("Body", 0.6, 3.08, 1.1, 0.62, 0.46, 0.62, PINK, 0, 50)
		for i = 0, 3 do
			box(
				"Body",
				-1.0 - i * 0.07,
				3.15 + i * 0.4,
				0.45,
				0.28,
				0.42,
				0.28,
				if i % 2 == 0 then RED else WHITE,
				0,
				0,
				10
			)
		end
		box("Body", -1.42, 4.62, 0.45, 0.7, 0.28, 0.3, RED, 0, 0, 10)
		box("Body", -1.7, 4.4, 0.45, 0.28, 0.4, 0.28, WHITE, 0, 0, 10)
		pair("Fin", 0.72, 0.28, -0.75, 0.85, 0.55, 1.1, b)
		pair("Fin", 0.72, 0.2, -1.28, 0.7, 0.3, 0.2, cocoa)
	end

	-- 10 Glacier Depths
	function MODELS.Moosewhal()
		local b, light, belly, horn = "#5C7FA8", "#8FB2D6", "#DCEBFA", "#D7B98A"
		chunk(0, 1.45, 0.8, 2.3, 2.0, 3.4, b)
		box("Body", 0, 0.55, 0.7, 1.6, 0.4, 2.8, belly)
		chunk(0, 1.85, -1.1, 2.1, 1.8, 1.6, b)
		-- long moose nose and a beard
		chunk(0, 1.35, -2.15, 1.65, 1.2, 1.3, light)
		pair("Eye", 0.42, 1.62, -2.82, 0.28, 0.24, 0.1, INK)
		box("Eye", 0, 1.05, -2.82, 0.7, 0.12, 0.08, INK)
		box("Body", 0, 0.55, -1.75, 0.6, 0.7, 0.5, "#46658A")
		face(0.68, 2.15, -1.92, { eye = 0.44 })
		pair("Fin", 1.2, 2.2, -0.75, 0.75, 0.36, 0.3, b, 0, -20, -14)
		-- candy cane tusk
		for i = 0, 6 do
			local s = 0.5 - i * 0.045
			box("Body", 0, 2.7 + i * 0.17, -1.85 - i * 0.32, s, s, 0.4, if i % 2 == 0 then RED else WHITE, 28)
		end
		-- antlers: broad palms with points
		pair("Body", 0.95, 2.95, -0.75, 0.95, 0.34, 0.36, horn, 0, 0, 34)
		pair("Body", 1.95, 3.5, -0.7, 1.5, 0.85, 0.34, horn, 0, 0, 22)
		pair("Body", 1.3, 3.95, -0.7, 0.32, 0.85, 0.3, horn, 0, 0, 6)
		pair("Body", 1.9, 4.2, -0.7, 0.32, 0.85, 0.3, horn, 0, 0, -8)
		pair("Body", 2.5, 4.3, -0.7, 0.32, 0.75, 0.3, horn, 0, 0, -22)
		pair("Body", 2.85, 3.8, -0.7, 0.7, 0.3, 0.3, horn, 0, 0, 20)
		-- light chain from antler to antler
		pair("Body", 0.9, 3.95, -0.72, 0.8, 0.08, 0.1, DARK_GREEN, 0, 0, 28)
		box("Body", 0, 3.76, -0.72, 1.1, 0.08, 0.1, DARK_GREEN)
		for i, p in { { -1.05, 3.92 }, { -0.55, 3.66 }, { 0, 3.6 }, { 0.55, 3.66 }, { 1.05, 3.92 } } do
			box("Glow", p[1], p[2], -0.74, 0.3, 0.36, 0.3, BULBS[i])
		end
		for i, x in { -2.35, 2.35 } do
			box("Body", x, 3.05, -0.75, 0.2, 0.3, 0.2, GOLD)
			box("Glow", x, 2.65, -0.75, 0.6, 0.6, 0.6, if i == 1 then RED else "#3DDC6B")
		end
		-- snow on the back
		box("Body", 0, 2.45, 0.95, 1.6, 0.26, 2.2, WHITE)
		pair("Body", 0.95, 2.25, 0.6, 0.46, 0.5, 0.7, WHITE)
		sideFins(1.1, 0.85, 0.5, 1.4, b, belly)
		fluke(1.6, 2.9, 1.25, b, belly)
	end

	function MODELS.ArcticFoxfin()
		local ice, pale, glow = "#9CC9EE", "#CFE4F7", "#8CF3FF"
		-- a giant snowflake for a tail
		local cy, cz = 2.75, 1.45
		for i = 0, 5 do
			local a = i * 60
			local function at(r: number, turn: number, r2: number): (number, number)
				local p, q = math.rad(a), math.rad(a + turn)
				return -math.sin(p) * r - math.sin(q) * r2, cy + math.cos(p) * r + math.cos(q) * r2
			end
			local x, y = at(1.1, 0, 0)
			box("Glow", x, y, cz, 0.28, 2.0, 0.26, glow, 0, 0, a)
			for _, turn in { -52, 52 } do
				x, y = at(1.3, turn, 0.36)
				box("Fin", x, y, cz, 0.24, 0.8, 0.2, ice, 0, 0, a + turn)
			end
			x, y = at(2.15, 0, 0)
			box("Fin", x, y, cz, 0.4, 0.4, 0.3, WHITE, 0, 0, a + 45)
		end
		box("Body", 0, cy - 0.6, cz - 0.3, 0.5, 0.5, 0.8, WHITE)
		-- sitting fox
		chunk(0, 0.95, 0.35, 1.8, 1.6, 1.7, WHITE)
		box("Body", 0, 1.45, -0.25, 1.35, 1.6, 0.95, WHITE, -10)
		box("Body", 0, 1.2, -0.72, 0.85, 1.0, 0.3, pale, -10)
		pair("Body", 0.42, 0.65, -0.7, 0.5, 1.1, 0.5, WHITE)
		pair("Body", 0.42, 0.16, -0.82, 0.56, 0.32, 0.72, ice)
		pair("Body", 0.98, 0.5, 0.15, 0.4, 0.95, 1.1, SNOW)
		pair("Body", 0.95, 0.15, -0.4, 0.5, 0.3, 0.6, ice)
		-- head
		chunk(0, 2.8, -0.55, 1.95, 1.55, 1.5, WHITE)
		box("Body", 0, 2.45, -1.4, 0.95, 0.6, 0.6, SNOW)
		box("Eye", 0, 2.68, -1.74, 0.38, 0.26, 0.14, INK)
		face(0.55, 2.95, -1.31, { eye = 0.46 })
		pair("Body", 0.62, 3.8, -0.4, 0.62, 0.85, 0.36, WHITE, 0, 0, -10)
		pair("Eye", 0.61, 3.72, -0.59, 0.32, 0.5, 0.08, PINK, 0, 0, -10)
		pair("Fin", 1.15, 2.6, -0.4, 0.8, 0.4, 0.22, ice, 0, -24, 20)
		pair("Fin", 1.1, 2.25, -0.4, 0.65, 0.36, 0.22, pale, 0, -24, -14)
		-- scarf
		box("Body", 0, 2.0, -0.35, 1.55, 0.42, 1.3, "#2F7BE0", -6)
		box("Body", -0.4, 1.55, -0.98, 0.42, 0.85, 0.2, "#2F7BE0", 8, 0, -6)
		box("Body", -0.45, 1.16, -0.96, 0.46, 0.2, 0.24, WHITE, 8, 0, -6)
	end

	-- 11 Lost Atlantis
	function MODELS.GoldenBellTurtle()
		local t, d, belly, dark = "#2BA6A0", "#E5A512", "#BFEDE6", "#9A6B12"
		-- a tipped bell for a shell: s = along the bell from its mouth, u = up across it
		local tilt = -32
		local c, s = math.cos(math.rad(tilt)), math.sin(math.rad(tilt))
		local function part(
			name: string,
			x: number,
			u: number,
			a: number,
			w: number,
			h: number,
			l: number,
			color: string
		)
			box(name, x, 1.75 + u * c - a * s, -0.75 + u * s + a * c, w, h, l, color, tilt)
		end
		part("Body", 0, 0, 0, 3.5, 2.9, 0.42, d)
		part("Body", 0, 0, 0, 2.9, 3.5, 0.44, d)
		part("Body", 0, 0, -0.02, 2.7, 2.7, 0.46, dark)
		part("Body", 0, 0, 0.5, 2.9, 2.9, 0.7, GOLD)
		part("Body", 0, 0, 1.2, 2.5, 2.5, 1.1, GOLD)
		part("Body", 0, 0, 1.05, 2.6, 2.6, 0.26, "#FFF2B0")
		part("Body", 0, 0, 1.9, 1.9, 1.9, 0.7, GOLD)
		part("Body", 0, 0, 2.3, 1.2, 1.2, 0.4, d)
		for i, p in { { -1.4, 0.7 }, { -1.4, -0.7 }, { 1.4, 0.7 }, { 1.4, -0.7 }, { 0.7, 1.4 }, { -0.7, 1.4 } } do
			part("Glow", p[1], p[2], -0.12, 0.34, 0.34, 0.4, if i % 2 == 0 then "#8CF3FF" else "#FF7BE5")
		end
		-- bow where the bell hangs
		part("Body", 0, 0, 2.62, 0.55, 0.55, 0.5, DARK_RED)
		pair("Body", 0.68, 3.3, 1.45, 1.05, 0.7, 0.46, RED, 0, 0, 24)
		pair("Body", 0.5, 2.55, 1.75, 0.36, 0.95, 0.22, RED, -14, 0, 16)
		-- head
		box("Body", 0, 1.3, -1.0, 1.0, 0.9, 1.2, t)
		chunk(0, 1.55, -1.95, 1.75, 1.5, 1.5, t)
		box("Body", 0, 1.12, -2.68, 1.15, 0.42, 0.2, belly)
		face(0.5, 1.72, -2.71, { eye = 0.46 })
		box("Eye", 0, 1.22, -2.8, 0.44, 0.12, 0.08, "#14635E")
		for i = -1, 1 do
			box("Body", i * 0.42, 2.32, -1.95 + math.abs(i) * 0.2, 0.32, 0.12, 0.4, belly)
		end
		box("Body", 0, 0.55, 0.4, 1.9, 0.5, 2.0, belly)
		pair("Fin", 1.75, 0.6, -0.65, 1.7, 0.32, 0.95, t, 0, 28, -16)
		pair("Fin", 2.45, 0.38, -0.25, 0.55, 0.36, 0.7, GOLD, 0, 28, -16)
		pair("Fin", 1.3, 0.45, 1.35, 1.1, 0.3, 0.7, t, 0, -32, -14)
		box("Fin", 0, 0.6, 1.65, 0.4, 0.3, 0.9, t, 14)
	end

	function MODELS.OrnamentSeal()
		local b, light = "#8FA3BD", "#DCE6F2"
		-- the bauble it stands on
		box("Body", 0, 1.15, 0.15, 1.5, 2.3, 1.5, RED)
		box("Body", 0, 1.15, 0.15, 2.1, 1.9, 2.1, RED)
		box("Body", 0, 1.15, 0.15, 2.7, 1.2, 1.9, RED)
		box("Body", 0, 1.15, 0.15, 1.9, 1.2, 2.7, RED)
		box("Body", 0, 1.15, 0.15, 2.4, 1.5, 2.4, RED)
		box("Body", 0, 1.15, 0.15, 2.76, 0.5, 1.96, GOLD)
		box("Body", 0, 1.15, 0.15, 1.96, 0.5, 2.76, GOLD)
		box("Body", 0, 1.15, 0.15, 2.46, 0.5, 2.46, GOLD)
		for i = -1, 1 do
			pair("Body", 1.38, 1.15, 0.15 + i * 0.62, 0.12, 0.34, 0.34, if i == 0 then WHITE else GREEN, 45)
			box("Body", i * 0.62, 1.15, -1.23, 0.34, 0.34, 0.12, if i == 0 then WHITE else GREEN, 0, 0, 45)
		end
		pair("Eye", 0.6, 1.58, -1.05, 0.42, 0.26, 0.1, "#FF8A90")
		-- seal bent like a banana
		chunk(0, 2.75, 0.5, 1.7, 1.25, 2.1, b)
		box("Body", 0, 3.1, -0.45, 1.35, 1.5, 1.05, b, -20)
		box("Body", 0, 2.95, -0.9, 0.95, 1.2, 0.36, light, -20)
		box("Body", 0, 3.05, 1.55, 1.1, 0.85, 1.0, b, -40)
		box("Body", 0, 3.6, 2.05, 0.75, 0.6, 0.95, b, -62)
		pair("Fin", 0.5, 4.2, 2.2, 1.05, 0.7, 0.28, b, -20, 0, 34)
		pair("Fin", 0.92, 4.55, 2.08, 0.42, 0.55, 0.34, light, -20, 0, 34)
		pair("Fin", 1.2, 2.75, -0.35, 1.2, 0.28, 0.75, b, 0, -18, 24)
		pair("Fin", 1.72, 2.98, -0.18, 0.36, 0.34, 0.6, light, 0, -18, 24)
		for _, p in { { 0.2, 0.3 }, { 0.8, 0.22 }, { 0.45, -0.1 } } do
			pair("Body", 0.84, 2.85 + p[2], p[1], 0.1, 0.24, 0.24, "#6F839E")
		end
		-- head
		chunk(0, 4.0, -0.95, 1.7, 1.35, 1.45, b)
		box("Body", 0, 3.75, -1.72, 1.05, 0.55, 0.4, light)
		box("Eye", 0, 4.02, -1.92, 0.36, 0.26, 0.14, INK)
		face(0.52, 4.18, -1.69, { eye = 0.42 })
		box("Body", 0, 3.35, -0.62, 1.55, 0.36, 1.35, GREEN, -16)
		box("Body", -0.45, 2.95, -1.3, 0.4, 0.7, 0.2, GREEN, 0, 0, -8)
		box("Body", -0.49, 2.62, -1.3, 0.44, 0.18, 0.24, RED, 0, 0, -8)
		-- star bauble balanced on top
		box("Body", 0, 4.76, -0.95, 0.55, 0.2, 0.55, GOLD)
		box("Glow", 0, 5.4, -0.95, 0.72, 0.72, 0.36, "#FFD23F")
		box("Glow", 0, 5.4, -0.95, 0.72, 0.72, 0.38, "#FFD23F", 0, 0, 45)
		box("Glow", 0, 5.4, -0.95, 0.3, 1.45, 0.3, "#FFD23F")
		box("Glow", 0, 5.4, -0.95, 1.45, 0.3, 0.28, "#FFD23F")
	end

	-- 12 Boneyard Abyss
	function MODELS.SkeleReindeer()
		local b, shade, d, g = "#EDE6D2", "#CFC4A6", "#2B2733", "#6BFFB0"
		-- open rib cage with a ghost gift inside
		box("Body", 0, 2.55, 0.2, 0.42, 0.36, 2.6, b)
		for i = 0, 3 do
			local z = -0.75 + i * 0.6
			pair("Body", 0.5, 2.58, z, 0.8, 0.24, 0.26, b)
			pair("Body", 0.88, 2.0, z, 0.24, 1.15, 0.27, b)
		end
		box("Body", 0, 1.42, 0.15, 1.6, 0.2, 2.2, shade)
		box("Glow", 0, 1.92, 0.15, 1.74, 0.8, 1.9, g)
		box("Body", 0, 1.92, 0.15, 1.8, 0.84, 0.2, RED)
		for _, z in { -0.75, 1.05 } do
			pair("Fin", 0.62, 0.85, z, 0.32, 1.15, 0.32, b)
			pair("Fin", 0.62, 0.18, z - 0.08, 0.42, 0.36, 0.6, d)
		end
		-- fishbone tail
		box("Body", 0, 2.75, 1.85, 0.3, 0.3, 1.0, b, -20)
		box("Fin", 0, 2.75, 1.75, 0.2, 1.0, 0.22, b, -20)
		box("Fin", 0, 2.95, 2.15, 0.2, 0.7, 0.22, b, -20)
		for _, sy in { -1, 1 } do
			box("Fin", 0, 3.08 + sy * 0.45, 2.7, 0.24, 0.34, 1.15, b, -20 - sy * 38)
		end
		-- skull
		box("Body", 0, 2.85, -1.1, 0.42, 1.0, 0.42, shade, 30)
		chunk(0, 3.4, -1.6, 1.8, 1.45, 1.35, b)
		box("Body", 0, 3.0, -2.45, 1.05, 0.62, 0.75, b)
		box("Body", 0, 2.55, -2.35, 0.9, 0.22, 0.75, shade)
		for _, sx in { -1, 1 } do
			box("Eye", sx * 0.5, 3.52, -2.26, 0.62, 0.66, 0.14, d)
			box("Glow", sx * 0.5, 3.52, -2.34, 0.3, 0.34, 0.1, g)
		end
		box("Glow", 0, 3.22, -2.9, 0.46, 0.42, 0.36, "#FF2E3A")
		for i = -1, 1 do
			box("Eye", i * 0.28, 2.72, -2.8, 0.1, 0.26, 0.1, d)
		end
		-- antlers that carry ghost candles
		pair("Body", 0.72, 4.3, -1.5, 0.28, 0.9, 0.28, b, 0, 0, -30)
		pair("Body", 1.4, 4.72, -1.5, 1.4, 0.26, 0.27, b, 0, 0, 8)
		for i, p in { { 0.8, 4.65 }, { 1.4, 4.8 }, { 2.0, 4.9 } } do
			local h = if i == 2 then 0.7 else 0.5
			pair("Body", p[1], p[2] + h / 2, -1.5, 0.34, h, 0.34, if i == 2 then RED else "#FFF6E0")
			pair("Glow", p[1], p[2] + h + 0.22, -1.5, 0.24, 0.42, 0.24, g)
		end
		box("Body", 0, 2.42, -1.12, 1.35, 0.5, 0.85, RED, 20)
		box("Body", -0.42, 1.85, -1.5, 0.46, 0.9, 0.22, RED, 8)
		box("Body", -0.42, 1.45, -1.52, 0.5, 0.2, 0.26, GREEN, 8)
	end

	function MODELS.CoalCroc()
		local c, d, belly, ember, hot = "#2C2E38", "#1A1B22", "#4A4D5C", "#FF6A1E", "#FFC93C"
		chunk(0, 1.15, 0.6, 2.4, 1.4, 3.4, c)
		box("Body", 0, 0.5, 0.6, 1.8, 0.4, 3.0, belly)
		-- a furnace for a mouth
		chunk(0, 1.5, -1.35, 2.1, 1.5, 1.3, c)
		box("Body", 0, 0.8, -2.65, 1.7, 0.4, 2.1, belly)
		box("Glow", 0, 1.35, -2.02, 1.4, 0.7, 0.2, hot)
		box("Glow", 0, 1.04, -2.6, 1.3, 0.2, 1.6, ember)
		box("Body", 0, 2.1, -2.65, 1.6, 0.5, 2.1, c, 18)
		box("Glow", 0, 2.62, -3.4, 0.8, 0.16, 0.24, ember, 18)
		for i = 0, 2 do
			pair("Eye", 0.7, 1.17, -2.35 - i * 0.55, 0.24, 0.4, 0.24, WHITE)
			pair("Eye", 0.66, 1.72 + i * 0.18, -2.5 - i * 0.5, 0.24, 0.36, 0.24, WHITE, 18)
		end
		for _, sx in { -1, 1 } do
			box("Body", sx * 0.7, 2.45, -1.4, 0.72, 0.75, 0.75, c)
			box("Eye", sx * 0.7, 2.5, -1.8, 0.5, 0.52, 0.1, hot)
			box("Eye", sx * 0.7, 2.5, -1.87, 0.2, 0.46, 0.08, INK)
		end
		box("Eye", 0, 2.86, -1.72, 2.1, 0.2, 0.3, d)
		-- burning coal heaped on the back
		box("Glow", 0, 1.85, 0.65, 1.6, 0.3, 2.6, ember)
		for i = 0, 3 do
			pair("Body", 0.62, 2.02, -0.35 + i * 0.7, 0.66, 0.6, 0.6, if i % 2 == 0 then d else c, 20, i * 25, 12)
		end
		for i = 0, 2 do
			box("Body", 0, 2.35, i * 0.7, 0.75, 0.75, 0.7, if i % 2 == 0 then c else d, 30, 30 + i * 20)
		end
		for i, h in { 0.9, 1.3, 1.0 } do
			local z = -0.35 + i * 0.7 - 0.35
			box("Glow", (i % 2) * 0.3 - 0.15, 2.7, z, 0.42, h, 0.42, if i == 2 then hot else ember, 14, 45)
		end
		pair("Glow", 1.2, 1.2, 0.3, 0.1, 0.2, 0.9, ember, 34)
		pair("Glow", 1.2, 1.15, 1.2, 0.1, 0.2, 0.8, ember, -34)
		for _, z in { -0.5, 1.7 } do
			pair("Fin", 1.3, 0.55, z, 0.7, 0.8, 0.75, c)
			pair("Fin", 1.36, 0.16, z - 0.18, 0.78, 0.32, 0.95, d)
		end
		-- tail stuck in a Christmas stocking
		box("Body", 0, 1.35, 2.65, 1.6, 1.05, 1.1, c, -14)
		box("Body", 0, 1.8, 3.4, 1.15, 0.85, 1.0, d, -34)
		box("Body", 0, 2.35, 3.85, 0.9, 0.9, 0.8, c, -20)
		box("Body", 0, 2.85, 3.95, 1.75, 0.6, 1.6, WHITE)
		box("Body", 0, 3.6, 3.95, 1.35, 1.0, 1.25, RED)
		box("Body", 0, 3.65, 3.95, 1.4, 0.28, 1.3, WHITE)
		box("Body", -0.45, 4.4, 3.95, 2.1, 0.95, 1.29, RED)
		box("Body", -1.5, 4.4, 3.95, 0.7, 1.0, 1.35, GREEN)
	end

	-- 13 Dragon Trench

	function MODELS.TinselDragon()
		-- sits upright, its body is a Christmas tree: three snowy pine tiers wound with tinsel
		local g, light = "#1F8F4D", "#2FBF5E"
		for i, q in { { 0.95, 2.7 }, { 1.85, 2.15 }, { 2.65, 1.6 } } do
			local y, w = q[1], q[2]
			box("Body", 0, y, 0.4, w, 0.62, w, g)
			box("Body", 0, y - 0.04, 0.4, w * 0.96, 0.58, w * 0.96, "#23A058", 0, 45)
			box("Body", 0, y + 0.38, 0.4, w * 0.78, 0.36, w * 0.78, light, 0, 22)
			-- snow on the branch ends, tinsel, baubles
			pair("Body", w * 0.36, y + 0.27, 0.4 - w * 0.38, w * 0.26, 0.2, w * 0.28, WHITE)
			box("Glow", 0, y - 0.1, 0.4, w + 0.1, 0.16, w + 0.1, "#FFE27A", 0, 0, if i == 2 then -6 else 6)
			pair("Eye", w * 0.42, y - 0.38, 0.4 - w * 0.46, 0.4, 0.42, 0.34, if i == 2 then "#4FA3FF" else RED)
		end
		box("Eye", 0, 0.75, -1.3, 0.44, 0.46, 0.36, "#FF7BE5")
		pair("Fin", 0.75, 0.24, -1.05, 0.8, 0.46, 0.9, GOLD)
		box("Body", 0, 3.3, 0.1, 0.95, 0.9, 0.95, g, -12)
		chunk(0, 4.1, -0.3, 1.75, 1.45, 1.6, g)
		box("Body", 0, 3.82, -1.3, 1.15, 0.62, 0.7, light)
		pair("Eye", 0.27, 3.95, -1.66, 0.17, 0.15, 0.08, INK)
		face(0.52, 4.35, -1.11, { eye = 0.42, brow = GOLD })
		-- gold horns, and the tree star between them
		pair("Fin", 0.72, 4.98, 0.1, 0.34, 0.8, 0.34, GOLD, 24, 0, -24)
		pair("Fin", 0.98, 5.5, 0.36, 0.24, 0.5, 0.24, "#FFE27A", 24, 0, -8)
		star(0, 5.3, -0.35, 0.95, "#FFE27A")
		batWings(0.75, 2.75, 1.15, 1.15, GOLD, RED, DARK_RED)
		box("Body", 0, 0.75, 2.2, 1.0, 0.9, 1.3, g)
		tail(1.3, 2.95, 1.2, GOLD, RED, light)
	end

	function MODELS.CandyWyvern()
		-- its neck is a giant candy cane, its wings are peppermint pinwheels
		chunk(0, 1.75, 0.75, 1.9, 1.5, 2.2, WHITE)
		box("Body", 0, 1.75, 0.35, 1.96, 1.4, 0.36, RED)
		box("Body", 0, 1.75, 1.15, 1.96, 1.4, 0.36, RED)
		for i = 0, 10 do
			local u = i / 10
			local y, z, rx = 2.2 + u * 4, 0.1, 0
			if u > 0.5 then
				local a = (u - 0.5) * 2 * math.rad(150)
				y, z, rx = 4.2 + math.sin(a) * 1.05, 0.1 - (1 - math.cos(a)) * 1.05, -math.deg(a)
			end
			local s = if i % 2 == 0 then 0.95 else 0.88
			box("Body", 0, y, z, s, 0.56, s, if i % 2 == 0 then RED else WHITE, rx)
		end
		-- the head hangs from the hook
		chunk(0, 3.75, -1.95, 1.85, 1.5, 1.6, WHITE)
		box("Body", 0, 3.42, -2.9, 1.2, 0.62, 0.6, "#FFC2CB")
		pair("Eye", 0.28, 3.56, -3.22, 0.17, 0.16, 0.08, DARK_RED)
		face(0.55, 4.0, -2.77, { eye = 0.42, brow = DARK_RED })
		-- holly bow on the cane
		pair("Fin", 0.62, 3.0, -0.42, 0.85, 0.46, 0.24, GREEN, 0, 0, 20)
		box("Glow", 0, 2.95, -0.5, 0.42, 0.42, 0.34, "#FF4B55")
		for i = 0, 4 do
			local a = 82 - i * 27
			local ux, uy = math.cos(math.rad(a)), math.sin(math.rad(a))
			local c = if i % 2 == 0 then RED else WHITE
			local z = 0.85 + i * 0.07
			pair("Fin", 0.8 + ux * 1.05, 2.35 + uy * 1.05, z, 1.9, 0.66, 0.16, c, 0, 0, a)
			pair("Fin", 0.8 + ux * 2.0, 2.35 + uy * 2.0, z, 0.34, 0.86, 0.26, GREEN, 0, 0, a)
		end
		pair("Fin", 0.62, 0.7, 0.6, 0.52, 0.9, 0.56, RED)
		pair("Fin", 0.62, 0.18, 0.42, 0.7, 0.34, 0.95, GREEN)
		for i = 0, 3 do
			local s = 1.2 - i * 0.16
			box("Body", 0, 1.7 + i * 0.12, 2.0 + i * 0.42, s, s, 0.46, if i % 2 == 0 then RED else WHITE)
		end
		tail(2.1, 3.65, 1.05, GREEN, RED, RED)
	end

	-- 14 Thunder Fjord
	function MODELS.SleighWalrus()
		-- drives a gold trimmed sleigh, pulled by a tiny red-nosed reindeer fish
		local b, fish = "#9C6B52", "#B5793F"
		chunk(0, 2.1, 0.55, 2.2, 2.0, 1.8, b)
		box("Body", 0, 2.1, -0.36, 1.3, 1.3, 0.2, "#D3A98D")
		chunk(0, 3.35, 0.2, 2.15, 1.6, 1.6, b)
		pair("Body", 0.42, 2.98, -0.75, 0.84, 0.7, 0.5, "#E7C7B0")
		box("Eye", 0, 3.36, -0.92, 0.5, 0.3, 0.3, INK)
		pair("Eye", 0.45, 2.2, -0.82, 0.32, 1.1, 0.32, WHITE)
		face(0.62, 3.68, -0.61, { eye = 0.42 })
		santaHat(0, 4.05, 0.25, 1.3)
		pair("Body", 1.15, 2.2, -0.45, 0.5, 0.55, 1.3, b, -8, 12)
		-- sleigh: low at the front, a high back
		box("Body", 0, 0.8, 0.8, 2.8, 0.36, 3.3, DARK_RED)
		pair("Body", 1.36, 1.25, 0.1, 0.26, 0.9, 2.0, RED)
		pair("Body", 1.36, 1.55, 1.75, 0.26, 1.5, 1.4, RED)
		pair("Body", 1.36, 1.76, 0.05, 0.36, 0.18, 2.0, GOLD)
		pair("Body", 1.36, 2.36, 1.8, 0.36, 0.18, 1.5, GOLD)
		box("Body", 0, 1.8, 2.45, 2.7, 2.1, 0.26, RED)
		box("Body", 0, 2.9, 2.45, 2.9, 0.2, 0.36, GOLD)
		box("Body", 0, 1.2, -0.95, 2.5, 0.8, 0.26, RED)
		pair("Body", 1.1, 0.14, 0.4, 0.26, 0.26, 4.0, GOLD)
		pair("Body", 1.1, 0.46, -1.75, 0.26, 0.9, 0.26, GOLD, 24)
		pair("Glow", 1.1, 1.0, -1.6, 0.42, 0.42, 0.42, "#FFE27A")
		pair("Body", 1.1, 0.42, 0.7, 0.2, 0.46, 1.9, GOLD)
		gift(0.7, 2.35, 1.85, 1.0, GREEN, GOLD)
		pair("Body", 0.72, 1.85, -1.9, 0.1, 0.1, 1.9, INK, -20, -16)
		-- the puller
		chunk(0, 1.3, -3.1, 1.05, 0.95, 1.3, fish)
		face(0.27, 1.45, -3.77, { eye = 0.24, cheek = false })
		box("Glow", 0, 1.15, -3.84, 0.34, 0.32, 0.28, "#FF4B55")
		pair("Fin", 0.32, 2.05, -3.1, 0.14, 0.7, 0.14, "#F2DDB0", 0, 0, -22)
		pair("Fin", 0.62, 2.12, -3.1, 0.42, 0.14, 0.14, "#F2DDB0", 0, 0, 22)
		box("Fin", 0, 1.4, -2.3, 0.2, 0.95, 0.5, "#F2DDB0", 0)
	end

	function MODELS.BlizzardYak()
		-- a walking mountain: snowy peak, pines and a lit cabin on its back
		local b, d, rock, horn = "#DDEBFA", "#A9C6E6", "#5F7FA6", "#31486B"
		chunk(0, 1.9, 0.5, 2.5, 1.9, 3.0, b)
		for i = 0, 2 do
			local c = if i % 2 == 0 then d else WHITE
			pair("Body", 1.22, 1.05 - (i % 2) * 0.16, -0.45 + i * 0.94, 0.28, 1.1, 0.92, c)
		end
		legs(0.75, { -0.5, 1.5 }, 0.7, 0.66, rock, horn)
		box("Body", 0, 3.0, 0.6, 2.3, 0.6, 2.7, rock)
		box("Body", 0, 3.6, 0.95, 1.7, 0.7, 1.8, "#7F9CC4")
		box("Body", 0, 4.2, 1.0, 1.25, 0.6, 1.3, WHITE, 0, 12)
		box("Body", 0, 4.75, 1.05, 0.8, 0.6, 0.8, WHITE, 0, 28)
		box("Glow", 0, 5.2, 1.05, 0.4, 0.5, 0.4, "#8CF3FF", 0, 45)
		-- cabin above the forehead
		box("Body", 0, 3.6, -0.3, 0.85, 0.76, 0.8, "#8A5A34")
		box("Glow", 0, 3.6, -0.72, 0.36, 0.36, 0.08, "#FFD75E")
		pair("Body", 0.28, 4.05, -0.3, 0.76, 0.18, 1.0, RED, 0, 0, -38)
		-- pines
		pair("Body", 0.82, 3.6, 0.45, 0.62, 0.55, 0.62, "#1E9E4A")
		pair("Body", 0.82, 4.05, 0.45, 0.38, 0.45, 0.38, "#3DDC6B")
		chunk(0, 2.1, -1.65, 1.9, 1.6, 1.4, b)
		box("Body", 0, 1.68, -2.45, 1.25, 0.76, 0.5, rock)
		pair("Eye", 0.32, 1.78, -2.72, 0.22, 0.2, 0.08, INK)
		face(0.55, 2.3, -2.37, { eye = 0.4 })
		for i = -1, 1 do
			box("Body", i * 0.52, 2.86 - math.abs(i) * 0.05, -2.3, 0.54, 0.46, 0.4, if i == 0 then WHITE else d)
		end
		pair("Fin", 1.25, 2.6, -1.6, 0.9, 0.48, 0.48, horn, 0, 0, 10)
		pair("Fin", 1.8, 3.1, -1.7, 0.42, 1.0, 0.42, horn, -10, 0, -12)
		pair("Glow", 1.86, 3.75, -1.84, 0.3, 0.5, 0.3, "#8CF3FF", -10, 0, 8)
		sideBolt(1.4, 2.0, 0.5, 0.8, "#FFE45C")
		bell(0, 0.95, -1.95, 0.8)
		tail(2.0, 2.3, 1.15, "#8CF3FF", WHITE, b)
	end

	-- 15 Starfall Rift
	function MODELS.NorthStarWhale()
		-- blows the northern lights: a glowing curtain over its back, led by the north star
		local b, pale = "#25307A", "#C8D4FF"
		chunk(0, 1.6, 0.2, 2.9, 2.3, 4.2, b)
		box("Body", 0, 0.55, -0.1, 2.2, 0.5, 3.4, pale)
		for i = -1, 2 do
			box("Body", i * 0.52 - 0.26, 0.72, -1.88, 0.26, 0.5, 0.2, "#93A6F0")
		end
		face(0.92, 1.7, -1.93, { eye = 0.48, mouth = pale })
		-- zigzag curtain, green at the hem and violet at the top
		for i = 0, 6 do
			local side = if i % 2 == 0 then 1 else -1
			local h, z = 2.3 - i * 0.14 + side * 0.2, -0.6 + i * 0.5
			local y, turn = 2.6, side * 52
			box("Glow", 0, y + h * 0.25, z, 0.2, h * 0.5, 0.95, if side > 0 then "#1FD67A" else "#19B8B0", 0, turn)
			box("Glow", 0, y + h * 0.72, z, 0.17, h * 0.46, 0.92, if side > 0 then "#7A4DFF" else "#C24DFF", 0, turn)
		end
		star(0, 3.85, -1.45, 1.05, "#FFE27A")
		box("Glow", 0, 3.85, -1.45, 0.24, 2.4, 0.2, "#FFF1B8")
		box("Glow", 0, 3.85, -1.45, 2.1, 0.24, 0.2, "#FFF1B8")
		box("Fin", 0, 2.8, -1.45, 0.5, 0.36, 0.5, GOLD)
		-- the Dipper that points to it
		local pts = { { 1.15, 1.75 }, { 1.7, 1.0 }, { 1.3, 0.2 }, { 1.8, -0.5 }, { 2.2, 0.3 } }
		for i, p in pts do
			pair("Glow", 1.47, p[1], p[2], 0.1, 0.27, 0.27, if i % 2 == 0 then WHITE else "#FFE27A", 45)
			local q = pts[i + 1]
			if q then
				local dy, dz = q[1] - p[1], q[2] - p[2]
				local rx = math.deg(math.atan2(-dy, dz))
				pair("Body", 1.44, p[1] + dy / 2, p[2] + dz / 2, 0.08, 0.08, math.sqrt(dy * dy + dz * dz), pale, rx)
			end
		end
		sideFins(1.4, 0.9, -0.3, 1.6, b, "#93A6F0")
		fluke(1.75, 2.65, 1.6, b, "#FFE27A")
	end

	function MODELS.StarlightStag()
		-- antlers of light that carry the crescent moon
		local b, y, ice = "#4B3FA8", "#FFE27A", "#8CF3FF"
		local hy, hz, fz = quad({
			body = b,
			belly = "#C9B8FF",
			hoof = y,
			muzzle = "#C9B8FF",
			fin = "#8E7BFF",
			tip = y,
			w = 1.5,
			h = 1.35,
			l = 2.5,
			leg = 1.25,
			neck = 0.7,
			head = 1.55,
		})
		face(0.46, hy + 0.2, fz, { eye = 0.42 })
		box("Glow", 0, hy - 0.16, fz - 0.4, 0.38, 0.3, 0.2, y)
		pair("Body", 0.98, hy + 0.3, hz + 0.2, 0.62, 0.28, 0.34, b, 0, 0, 22)
		local function beam(x1: number, y1: number, x2: number, y2: number, s: number)
			local dx, dy = x2 - x1, y2 - y1
			local len, rz = math.sqrt(dx * dx + dy * dy), -math.deg(math.atan2(dx, dy))
			pair("Glow", (x1 + x2) / 2, hy + (y1 + y2) / 2, hz + 0.15, s, len, s, "#FFF1B8", 0, 0, rz)
		end
		beam(0.35, 0.6, 1.15, 1.25, 0.3)
		beam(1.1, 1.15, 1.75, 2.1, 0.26)
		beam(1.72, 2.0, 1.45, 3.15, 0.22)
		beam(1.2, 1.35, 1.05, 2.05, 0.2)
		beam(1.7, 1.95, 2.3, 2.45, 0.2)
		pair("Glow", 1.45, hy + 3.2, hz + 0.15, 0.4, 0.4, 0.36, ice, 0, 0, 45)
		pair("Glow", 2.35, hy + 2.5, hz + 0.15, 0.36, 0.36, 0.34, ice, 0, 0, 45)
		-- moon: an arc open to the upper side
		for i = -3, 3 do
			local a = math.rad(200 + i * 36)
			local th = 0.5 - math.abs(i) * 0.1
			box(
				"Glow",
				math.cos(a) * 0.68,
				hy + 1.95 + math.sin(a) * 0.68,
				hz + 0.15,
				th,
				0.5,
				0.34,
				y,
				0,
				0,
				math.deg(a)
			)
		end
		for i = 0, 2 do
			pair("Glow", 0.77, 1.65 + (i % 2) * 0.3, 0.45 + i * 0.32 - 0.3, 0.07, 0.17, 0.17, WHITE, 45)
		end
		box("Body", 0, 2.66, 0.35, 1.58, 0.16, 1.2, RED)
		pair("Body", 0.8, 2.38, 0.35, 0.1, 0.5, 1.2, RED)
		pair("Body", 0.82, 2.1, 0.35, 0.1, 0.14, 1.24, GOLD)
		box("Body", 0, 2.75, -0.86, 1.1, 0.28, 1.0, GREEN, 12)
	end

	-- 16 The Dreaming Void
	function MODELS.SugarplumUnicorn()
		-- a carousel unicorn, caught in mid gallop on its golden pole
		local b, pink, plum, ice = "#F6D9FF", "#FF8AD8", "#B05CFF", "#8CF3FF"
		box("Body", 0, 0.2, 0.3, 2.9, 0.4, 2.9, plum)
		box("Body", 0, 0.42, 0.3, 2.4, 0.3, 2.4, WHITE)
		for _, x in { -1, 0, 1 } do
			box("Glow", x, 0.2, -1.17, 0.26, 0.26, 0.1, if x == 0 then ice else "#FFE27A", 0, 0, 45)
		end
		box("Body", 0, 3.0, 0.5, 0.26, 5.0, 0.26, GOLD)
		chunk(0, 2.35, 0.3, 1.55, 1.35, 2.5, b)
		pair("Fin", 0.5, 1.75, -1.15, 0.46, 0.46, 1.1, b, -12)
		pair("Fin", 0.5, 1.35, -1.6, 0.42, 0.75, 0.42, b)
		pair("Fin", 0.5, 0.98, -1.6, 0.52, 0.34, 0.52, plum)
		pair("Fin", 0.5, 1.5, 1.5, 0.46, 1.15, 0.46, b, -42)
		pair("Fin", 0.5, 1.05, 1.95, 0.52, 0.36, 0.52, plum, -42)
		-- saddle with a sugar plum
		box("Body", 0, 3.0, 0.5, 1.2, 0.22, 1.15, plum)
		pair("Body", 0.8, 2.6, 0.5, 0.12, 0.8, 0.95, plum)
		pair("Glow", 0.86, 2.55, 0.5, 0.1, 0.42, 0.42, "#FFE27A", 45)
		box("Body", 0, 3.05, -0.95, 0.85, 1.3, 0.8, b, 14)
		chunk(0, 3.75, -1.4, 1.55, 1.4, 1.45, b)
		box("Body", 0, 3.45, -2.25, 0.95, 0.6, 0.5, WHITE)
		pair("Eye", 0.22, 3.52, -2.52, 0.13, 0.13, 0.08, plum)
		face(0.47, 3.95, -2.14, { eye = 0.44 })
		pair("Body", 0.55, 4.6, -1.15, 0.34, 0.5, 0.26, b)
		for i = 0, 3 do
			local s = 0.46 - i * 0.09
			box("Glow", 0, 4.6 + i * 0.32, -1.7 - i * 0.13, s, 0.34, s, if i % 2 == 0 then "#FF5CC8" else WHITE, 22)
		end
		for i, c in { pink, ice, plum } do
			box("Fin", 0, 4.75 - i * 0.55, -0.85 + i * 0.16, 0.93 - i * 0.08, 0.62, 0.6, c)
		end
		-- striped canopy
		for i = -2, 2 do
			box("Body", i * 0.48, 5.35, 0.5, 0.48, 0.34, 2.4, if i % 2 == 0 then pink else WHITE)
		end
		box("Body", 0, 5.65, 0.5, 1.5, 0.3, 1.5, WHITE)
		box("Body", 0, 5.9, 0.5, 0.85, 0.3, 0.85, pink)
		star(0, 6.4, 0.5, 0.6, "#FFE27A")
		tail(2.6, 1.85, 1.1, pink, ice, b)
	end

	function MODELS.FrostLeviathan()
		-- Father Frost of the deep: its coils break through the ice, a snowflake is its tail
		local b, d, ice = "#3D8FD9", "#CFEFFF", "#8CF3FF"
		box("Body", 0, 0.2, 1.9, 2.9, 0.4, 7.6, "#E8F7FF")
		box("Body", -0.3, 0.19, 1.4, 4.1, 0.34, 3.6, d)
		tube(5, 1.45, 1.25, function(t: number)
			return 0, 3.3 - t * 3.0, -1.35 + math.sin(t * 3.4) * 0.6 + t * 0.7
		end, b, { belly = d, crest = ice, crestName = "Glow", every = 2, crestH = 0.6 })
		tube(7, 1.05, 0.9, function(t: number)
			return 0.2, 0.3 + math.sin(t * math.pi) * 1.9, 0.9 + (1 - math.cos(t * math.pi)) * 1.25
		end, b, { alt = "#2F6FB8", crest = ice, crestName = "Glow", every = 2, crestH = 0.7 })
		tube(5, 0.85, 0.55, function(t: number)
			return -0.2 + t * 0.2, 0.3 + t * 2.2, 4.6 + math.sin(t * 3) * 0.35 + t * 0.3
		end, b, { alt = "#2F6FB8" })
		for a = 0, 120, 60 do
			box("Glow", 0, 3.5, 4.95, 0.24 + a / 2000, 2.3, 0.3, if a == 0 then WHITE else ice, a)
		end
		-- head
		chunk(0, 3.9, -1.9, 2.15, 1.7, 1.9, b)
		box("Body", 0, 3.6, -3.0, 1.4, 0.72, 0.75, d)
		pair("Eye", 0.34, 3.8, -3.39, 0.2, 0.18, 0.08, INK)
		face(0.66, 4.2, -2.87, { eye = 0.46, cheek = false, brow = WHITE })
		pair("Fin", 1.3, 3.9, -1.5, 0.8, 0.9, 0.2, ice, 0, -30)
		for i = -2, 2 do
			local mid = 2 - math.abs(i)
			box(
				"Body",
				i * 0.38,
				2.95 - mid * 0.24,
				-2.9,
				0.4,
				1.0 + mid * 0.42,
				0.5,
				if i % 2 == 0 then WHITE else SNOW
			)
		end
		pair("Body", 0.48, 3.32, -3.42, 0.9, 0.28, 0.26, WHITE, 0, 0, -12)
		-- crown of ice on a fur brim
		box("Body", 0, 4.75, -1.85, 1.95, 0.36, 1.75, WHITE)
		crystal(0, 4.85, -2.1, 0.8, "#6FD0FF", WHITE)
		for _, sx in { -1, 1 } do
			crystal(sx * 0.55, 4.85, -1.95, 0.6, "#4FA3FF", ice, 0, -sx * 18)
		end
	end

	-- Christmas Egg exclusives (paid egg), in rising splendour. Swim flaps every
	-- Fin that sits far out to a side: what must stay on the body or hat is a Body, what rides on a wing is a Fin.
	function MODELS.EggElfFox()
		local o, d = "#FF8A2B", "#7A3B1E"
		local hy, hz, fz = quad({
			body = o,
			belly = o,
			hoof = GREEN,
			muzzle = WHITE,
			fin = GREEN,
			tip = GOLD,
			w = 1.35,
			h = 1.2,
			l = 2.1,
			head = 1.7,
		})
		face(0.48, hy + 0.12, fz, { eye = 0.4 })
		box("Eye", 0, hy - 0.16, fz - 0.4, 0.36, 0.26, 0.14, INK)
		pair("Body", 0.86, hy - 0.42, hz - 0.1, 0.34, 0.5, 0.7, WHITE)
		-- big ears left and right of the hat
		pair("Body", 0.98, hy + 0.85, hz + 0.16, 0.6, 0.95, 0.36, o, 0, 0, -28)
		pair("Body", 1.2, hy + 1.3, hz + 0.17, 0.46, 0.4, 0.42, d, 0, 0, -28)
		-- elf hat: red brim with points, long green tip that flops over, gold bell
		box("Fin", 0, hy + 0.88, hz, 1.46, 0.3, 1.5, RED)
		for i = -1, 1 do
			box("Body", i * 0.46, hy + 0.72, hz - 0.78, 0.33, 0.33, 0.12, RED, 0, 0, 45)
		end
		box("Fin", 0, hy + 1.24, hz + 0.04, 1.2, 0.5, 1.2, GREEN)
		box("Fin", 0, hy + 1.66, hz + 0.12, 0.92, 0.46, 0.92, "#25B457")
		box("Fin", -0.08, hy + 2.06, hz + 0.2, 0.66, 0.5, 0.66, GREEN, 0, 0, 12)
		box("Body", -0.42, hy + 2.36, hz + 0.24, 0.78, 0.4, 0.44, "#25B457", 0, 0, 26)
		box("Body", -0.94, hy + 2.02, hz + 0.24, 0.3, 0.3, 0.3, GOLD)
		box("Body", -0.94, hy + 1.78, hz + 0.24, 0.52, 0.3, 0.52, GOLD)
		box("Eye", -0.94, hy + 1.6, hz + 0.24, 0.2, 0.16, 0.2, INK)
		-- green tunic collar
		box("Fin", 0, 1.32, -0.52, 1.44, 1.2, 0.5, GREEN)
		box("Fin", 0, 1.32, -0.24, 1.5, 1.28, 0.16, RED)
		-- candy cane brush, bigger than the body
		local y, z, w =
			{ 1.95, 2.45, 2.95, 3.45, 3.93, 4.33 },
			{ 1.3, 1.62, 1.8, 1.8, 1.62, 1.36 },
			{ 0.6, 0.95, 1.25, 1.3, 1.0, 0.6 }
		for i = 1, 6 do
			box("Body", 0, y[i], z[i], w[i], 0.56, w[i], if i % 2 == 0 then WHITE else RED, (i - 3) * -9)
		end
	end

	function MODELS.EggSantaBear()
		local b, m = "#8B5733", "#E9C79C"
		-- boots, coat with fur trim, belt
		pair("Fin", 0.62, 0.32, -0.12, 0.92, 0.64, 1.3, INK)
		pair("Fin", 0.62, 0.76, 0, 0.98, 0.3, 1.1, WHITE)
		chunk(0, 1.95, 0, 2.5, 2.2, 2.0, RED)
		box("Fin", 0, 0.98, 0, 2.3, 0.34, 2.12, WHITE)
		box("Fin", 0, 1.95, -0.98, 0.42, 1.7, 0.14, WHITE)
		box("Fin", 0, 1.62, 0, 2.56, 0.36, 2.06, INK)
		box("Eye", 0, 1.62, -1.06, 0.72, 0.6, 0.14, GOLD)
		box("Eye", 0, 1.62, -1.1, 0.36, 0.26, 0.14, INK)
		-- head, round ears, beard, hat
		chunk(0, 3.55, -0.3, 2.1, 1.6, 1.7, b)
		pair("Body", 1.02, 4.32, -0.1, 0.62, 0.62, 0.4, b)
		pair("Body", 1.02, 4.32, -0.26, 0.34, 0.34, 0.16, m)
		face(0.52, 3.72, -1.15, { eye = 0.42, brow = WHITE })
		box("Body", 0, 3.34, -1.3, 0.92, 0.5, 0.44, m)
		box("Eye", 0, 3.52, -1.54, 0.4, 0.26, 0.16, INK)
		pair("Fin", 0.34, 3.1, -1.5, 0.72, 0.26, 0.24, WHITE, 0, 0, -14)
		box("Fin", 0, 2.82, -1.16, 1.86, 0.5, 0.5, WHITE)
		box("Fin", 0, 2.42, -1.21, 1.36, 0.44, 0.44, SNOW)
		box("Fin", 0, 2.06, -1.2, 0.76, 0.4, 0.5, WHITE)
		santaHat(0, 4.2, -0.22, 1.32)
		-- one paw waves, the other one holds the sack over the shoulder
		box("Fin", 1.42, 2.75, -0.2, 0.66, 1.1, 0.7, RED, 0, 0, -38)
		box("Fin", 1.82, 3.26, -0.2, 0.78, 0.3, 0.8, WHITE, 0, 0, -38)
		box("Fin", 2.02, 3.52, -0.2, 0.62, 0.5, 0.66, b, 0, 0, -38)
		box("Body", -1.42, 2.5, -0.35, 0.66, 1.2, 0.7, RED, 38, 0, -20)
		box("Body", -1.6, 2.98, -0.78, 0.78, 0.28, 0.8, WHITE, 38, 0, -20)
		box("Body", -1.62, 3.2, -0.98, 0.6, 0.5, 0.62, b, 38, 0, -20)
		local s = "#B98246"
		box("Body", -1.5, 3.42, -0.3, 0.42, 0.42, 1.2, s, -10)
		chunk(-1.1, 2.75, 1.45, 2.1, 2.2, 1.7, s)
		box("Body", -1.35, 3.72, 0.95, 0.9, 0.34, 0.9, GOLD)
		box("Body", -1.35, 4.02, 0.98, 0.72, 0.5, 0.72, s, 0, 20)
		box("Body", -2.17, 2.8, 1.45, 0.1, 0.8, 0.7, GREEN)
		tail(0.95, 1.25, 0.9, b, m)
	end

	function MODELS.EggNutcrackerLion()
		local c, g, f = "#2457D6", "#FFD23F", "#F7CF8A"
		local mane, mane2 = "#E0840F", "#FFB92E"
		-- boots, white trousers, soldier's coat
		pair("Fin", 0.48, 0.42, -0.08, 0.76, 0.84, 1.0, INK)
		pair("Fin", 0.48, 0.92, -0.04, 0.82, 0.24, 0.98, g)
		pair("Body", 0.46, 1.25, 0, 0.7, 0.6, 0.76, WHITE)
		box("Body", 0, 2.35, 0, 1.8, 1.8, 1.26, c)
		box("Body", 0, 1.66, 0.04, 2.0, 0.54, 1.5, c)
		box("Fin", 0, 2.0, 0, 1.94, 0.3, 1.46, WHITE)
		box("Eye", 0, 1.98, -0.72, 0.46, 0.42, 0.12, g)
		box("Fin", 0, 2.68, -0.65, 0.6, 1.0, 0.08, RED)
		for i = 0, 2 do
			box("Eye", 0, 2.36 + i * 0.26, -0.7, 1.24, 0.11, 0.08, g)
		end
		-- epaulettes with a fringe, arms, white gloves; one paw holds a candy cane like a sabre
		pair("Fin", 1.16, 3.1, -0.02, 0.94, 0.28, 1.16, g, 0, 0, -8)
		pair("Fin", 1.5, 2.86, 0, 0.26, 0.4, 0.98, "#E8A400")
		box("Fin", -1.24, 2.35, -0.1, 0.56, 1.3, 0.64, c, 0, 0, -10)
		box("Fin", -1.36, 1.66, -0.1, 0.64, 0.24, 0.72, g, 0, 0, -10)
		box("Fin", -1.4, 1.4, -0.1, 0.52, 0.4, 0.58, WHITE, 0, 0, -10)
		box("Fin", 1.24, 2.5, -0.4, 0.56, 0.64, 1.1, c, 12)
		box("Fin", 1.24, 2.4, -0.94, 0.64, 0.72, 0.24, g, 12)
		box("Fin", 1.24, 2.36, -1.22, 0.56, 0.56, 0.46, WHITE, 12)
		for i = 0, 4 do
			box("Fin", 1.24, 1.5 + i * 0.66, -1.24, 0.3, 0.66, 0.3, if i % 2 == 0 then RED else WHITE)
		end
		box("Fin", 1.62, 4.62, -1.24, 1.06, 0.3, 0.32, RED)
		box("Fin", 2.0, 4.3, -1.24, 0.26, 0.4, 0.28, WHITE)
		-- the mane: a big golden sunburst around the face
		box("Body", 0, 4.1, -0.36, 2.9, 2.7, 0.62, mane)
		box("Body", 0, 4.1, -0.26, 2.6, 2.6, 0.56, mane2, 0, 0, 45)
		box("Body", 0, 4.0, 0.28, 1.9, 1.9, 0.8, mane)
		box("Body", 0, 4.05, -0.52, 2.2, 2.2, 0.5, mane2)
		chunk(0, 4.05, -0.8, 1.6, 1.5, 1.0, f)
		face(0.44, 4.22, -1.3, { eye = 0.38, brow = "#A85F0C" })
		box("Eye", 0, 3.98, -1.42, 0.38, 0.26, 0.26, "#7A3B1E")
		pair("Fin", 0.36, 3.76, -1.4, 0.7, 0.24, 0.22, WHITE, 0, 0, 10)
		box("Eye", 0, 3.48, -1.32, 0.76, 0.34, 0.12, WHITE)
		box("Eye", 0, 3.48, -1.35, 0.8, 0.07, 0.12, INK)
		-- crown
		box("Fin", 0, 5.32, -0.35, 1.3, 0.5, 1.1, RED)
		box("Glow", 0, 5.2, -0.35, 1.5, 0.32, 1.3, "#FFE27A")
		for i = -1, 1 do
			box(
				"Glow",
				i * 0.6,
				5.55 + (1 - math.abs(i)) * 0.16,
				-0.94,
				0.3,
				0.6 + (1 - math.abs(i)) * 0.3,
				0.2,
				"#FFE27A"
			)
		end
		box("Eye", 0, 5.24, -1.02, 0.3, 0.3, 0.1, "#4FA3FF", 0, 0, 45)
		tail(1.55, 1.1, 1.05, mane2, RED, f)
	end

	function MODELS.EggGingerbreadGriffin()
		local b, d = "#D08A45", "#A35C26"
		local gum = { "#FF4B6B", "#3DDC6B", "#B05CFF", "#FFD23F" }
		local hy, hz, fz = quad({
			body = b,
			belly = d,
			hoof = WHITE,
			fin = b,
			tip = WHITE,
			w = 1.6,
			h = 1.4,
			l = 2.6,
			leg = 1.0,
			head = 1.7,
			neck = 0.8,
		})
		-- head: beak, dripping icing cap with a gumdrop, icing collar and a red bow
		face(0.46, hy + 0.14, fz, { eye = 0.4 })
		box("Eye", 0, hy - 0.16, fz - 0.28, 0.66, 0.46, 0.7, "#FFB52E")
		box("Eye", 0, hy - 0.46, fz - 0.5, 0.44, 0.4, 0.3, "#F08A12")
		box("Fin", 0, hy + 0.82, hz, 1.5, 0.26, 1.5, WHITE)
		pair("Fin", 0.4, hy + 0.66, hz - 0.72, 0.34, 0.5, 0.26, WHITE)
		pair("Fin", 0.76, hy + 0.6, hz + 0.1, 0.24, 0.56, 0.4, WHITE)
		box("Eye", 0, hy + 1.1, hz, 0.44, 0.42, 0.44, gum[1])
		box("Fin", 0, hy - 0.94, hz + 0.24, 1.44, 0.32, 1.3, WHITE, 8)
		pair("Fin", 0.4, hy - 1.22, fz + 0.34, 0.62, 0.46, 0.26, RED, 0, 0, 14)
		box("Fin", 0, hy - 1.22, fz + 0.3, 0.32, 0.34, 0.3, DARK_RED)
		-- gumdrops on the chest and the back
		box("Eye", 0, 1.72, -1.16, 0.36, 0.34, 0.24, gum[3])
		for i = 0, 1 do
			box("Eye", 0, 2.5, -0.1 + i * 0.52, 0.4, 0.34, 0.36, gum[i + 1])
		end
		-- icing lines on the sides
		for i = 0, 2 do
			pair("Eye", 0.81, 1.62, -0.35 + i * 0.5, 0.08, 0.16, 0.62, WHITE, if i % 2 == 0 then 34 else -34)
		end
		-- raised cookie wings: every feather has an icing tip
		for i = 0, 3 do
			local x, y, z, h = 1.2 + i * 0.6, 3.15 + i * 0.34, 0.45 + i * 0.13, 2.3 - i * 0.2
			pair("Fin", x, y, z, 0.68, h, 0.36, if i % 2 == 0 then b else d, 14, 0, -20)
			pair("Fin", x + h * 0.19, y + h * 0.5, z + h * 0.14, 0.76, 0.42, 0.52, WHITE, 14, 0, -20)
		end
		pair("Fin", 1.45, 3.3, 0.22, 0.4, 0.4, 0.26, gum[1], 14, 0, -20)
		pair("Fin", 2.1, 3.7, 0.3, 0.4, 0.4, 0.26, gum[2], 14, 0, -20)
	end

	function MODELS.EggFrostPanther()
		local b, l, ice = "#1B2878", "#3E5BD6", "#8CF3FF"
		local hy, hz, fz = quad({
			body = b,
			belly = l,
			hoof = ice,
			muzzle = l,
			fin = ice,
			tip = "#B98CFF",
			w = 1.5,
			h = 1.25,
			l = 3.2,
			leg = 0.95,
			head = 1.6,
			neck = 0.25,
		})
		-- glowing eyes, cat ears, ice fangs, forehead crystal
		face(0.44, hy + 0.12, fz, { eye = 0.4, cheek = false, color = "#4DFFD2", brow = "#10194F" })
		box("Eye", 0, hy - 0.14, fz - 0.4, 0.36, 0.24, 0.14, INK)
		pair("Eye", 0.3, hy - 0.62, fz - 0.22, 0.16, 0.36, 0.16, WHITE)
		pair("Body", 0.58, hy + 0.92, hz + 0.1, 0.56, 0.62, 0.36, b, 0, 0, -10)
		pair("Eye", 0.58, hy + 0.9, hz - 0.1, 0.3, 0.38, 0.08, "#B98CFF", 0, 0, -10)
		box("Glow", 0, hy + 0.72, fz + 0.06, 0.34, 0.34, 0.22, ice, 0, 0, 45)
		pair("Body", 0.88, hy - 0.36, hz + 0.05, 0.3, 0.6, 0.6, l)
		-- ice spikes: a ridge on the back, a crest on each shoulder
		for i = 0, 3 do
			local h = 1.5 - math.abs(i - 1) * 0.3
			box("Fin", 0, 2.1 + h * 0.36, -0.7 + i * 0.7, 0.42, h * 0.7, 0.42, "#4FB8FF", 30, 45)
			box("Glow", 0, 2.1 + h * 0.78, -0.46 + i * 0.7, 0.24, h * 0.7, 0.24, ice, 30, 45)
		end
		pair("Body", 0.92, 2.25, -0.6, 0.36, 1.1, 0.36, "#4FB8FF", 20, 0, -42)
		pair("Glow", 1.3, 2.62, -0.5, 0.22, 0.7, 0.22, ice, 20, 0, -42)
		-- stars on the coat
		for i, p in
			{ { 1.85, -0.75, 0.24 }, { 1.4, -0.2, 0.16 }, { 1.8, 0.35, 0.2 }, { 1.35, 0.8, 0.24 }, { 1.85, 1.3, 0.16 } }
		do
			pair("Glow", 0.75, p[1], p[2], 0.08, p[3], p[3], if i % 2 == 0 then WHITE else "#FFF1A8", 45)
		end
		-- aurora tail that sweeps up over the back
		local y, z = { 2.0, 2.6, 3.3, 4.0, 4.55 }, { 2.05, 2.5, 2.62, 2.4, 1.95 }
		for i, c in { "#4F6BFF", "#8A5CFF", "#D95CE8", "#35B8F0", "#2FE39A" } do
			box("Glow", 0, y[i], z[i], 0.44 + (i % 4) * 0.08, 0.9, 0.7 - math.abs(i - 3) * 0.06, c, 62 - i * 23)
		end
	end

	function MODELS.EggHollyDragon()
		local r, d, g = "#E8222F", "#C01824", "#FFC021"
		local leaf, leaf2, berry = "#27B457", "#15803C", "#FF4B55"
		-- sits upright: haunches, chest, long neck
		chunk(0, 1.35, 1.0, 2.1, 1.8, 2.1, r)
		box("Body", 0, 2.35, 0.2, 1.7, 2.3, 1.5, r, 16)
		box("Body", 0, 3.75, -0.35, 1.1, 1.6, 1.0, r, 14)
		for i = 0, 1 do
			box("Body", 0, 1.7 + i * 0.74, -0.6, 1.2 - i * 0.12, 0.64, 0.5, if i == 1 then WHITE else SNOW, 16)
		end
		-- white mane down the neck and a ruff with a glowing star
		box("Fin", 0, 3.28, -0.4, 1.9, 0.7, 1.6, WHITE, 10)
		box("Fin", 0, 4.15, 0.36, 0.7, 1.7, 0.6, WHITE, 20)
		box("Fin", 0, 5.3, 0.16, 0.6, 1.3, 0.62, SNOW, 6)
		star(0, 3.1, -1.34, 0.72, "#FFD84A")
		-- legs with gold claws
		pair("Body", 1.0, 0.95, 0.72, 0.66, 1.4, 1.3, d)
		pair("Fin", 1.02, 0.2, -0.05, 0.8, 0.4, 1.0, g)
		pair("Body", 0.62, 1.2, -0.72, 0.6, 1.8, 0.62, r)
		pair("Fin", 0.62, 0.18, -0.84, 0.72, 0.36, 0.9, g)
		-- head: long snout, white beard, great golden horns, holly ears
		chunk(0, 5.1, -1.05, 2.1, 1.6, 1.8, r)
		box("Body", 0, 4.76, -2.1, 1.4, 0.72, 0.9, WHITE)
		box("Body", 0, 5.16, -2.12, 1.06, 0.24, 0.9, r)
		pair("Eye", 0.32, 5.14, -2.58, 0.2, 0.18, 0.08, INK)
		face(0.59, 5.4, -1.95, { eye = 0.46, cheek = false, brow = g })
		box("Fin", 0, 4.24, -1.8, 0.8, 0.5, 0.6, SNOW)
		pair("Fin", 0.66, 6.05, -0.85, 0.5, 0.8, 0.5, g, 20, 0, -34)
		pair("Fin", 1.06, 6.62, -0.6, 0.4, 0.8, 0.4, g, 24, 0, -22)
		pair("Glow", 1.16, 7.22, -0.3, 0.28, 0.7, 0.28, "#FFE27A", 28, 0, 8)
		pair("Body", 1.36, 5.1, -0.6, 0.9, 0.5, 0.22, leaf, 0, 28, 20)
		-- wings: a holly leaf hangs from each golden arm, spiny points below, berries on the wrist
		pair("Fin", 2.5, 4.98, 0.7, 3.6, 0.32, 0.5, g, 0, 0, 38)
		for i = 0, 3 do
			local x, y, h = 1.65 + i * 0.7, 3.6 + i * 0.52, 2.5 - math.abs(i - 1) * 0.3
			local c = if i % 2 == 0 then leaf else leaf2
			pair("Fin", x, y, 0.7 + (i % 2) * 0.06, if i == 0 then 1.1 else 0.84, h, 0.24, c, 0, 0, -12)
			pair("Fin", x - h * 0.1, y - h * 0.5, 0.69 + (i % 2) * 0.06, 0.74, 0.74, 0.2, c, 0, 0, 33)
		end
		pair("Fin", 3.95, 6.15, 0.7, 0.52, 0.52, 0.6, berry)
		-- candy striped tail that curls forward round the haunch, with a holly fluke
		for i, p in
			{
				{ -0.1, 0.72, 2.35, 1.2, 0 },
				{ -0.85, 0.62, 2.85, 1.08, 50 },
				{ -1.75, 0.56, 2.85, 0.96, 105 },
				{ -2.4, 0.5, 2.25, 0.84, 150 },
			}
		do
			box("Body", p[1], p[2], p[3], p[4], p[4], 0.85, if i % 2 == 0 then r else WHITE, 0, -p[5])
		end
		box("Body", -3.1, 0.66, 1.45, 0.8, 0.3, 1.5, leaf, 0, 42)
		box("Body", -2.22, 0.7, 1.3, 0.8, 0.32, 1.5, leaf2, 0, -18)
		box("Glow", -2.52, 0.92, 1.8, 0.56, 0.56, 0.56, berry)
	end

	-- The catch that swims by in any region and stands on the tank floor.
	function MODELS.ChristmasTree()
		box("Body", 0, 0.45, 0, 0.7, 0.9, 0.7, BROWN)
		box("Fin", 0, 0.3, 0, 1.3, 0.6, 1.3, RED)
		box("Fin", 0, 0.62, 0, 1.4, 0.16, 1.4, GOLD)
		local tiers = { { 1.15, 3.2 }, { 1.85, 2.7 }, { 2.55, 2.1 }, { 3.2, 1.5 }, { 3.8, 0.9 } }
		local n = 0
		for i, t in tiers do
			local y, w = t[1], t[2]
			local c = if i % 2 == 0 then "#1A8A41" else GREEN
			box("Body", 0, y, 0, w, 0.5, w, c)
			box("Body", 0, y, 0, w * 0.88, 0.46, w * 0.88, c, 0, 45)
			box("Body", 0, y + 0.4, 0, w * 0.72, 0.42, w * 0.72, c)
			pair("Fin", w * 0.32, y + 0.26, -w * 0.32, w * 0.24, 0.1, w * 0.24, WHITE)
			box("Fin", w * 0.2, y + 0.26, w * 0.36, w * 0.4, 0.1, w * 0.2, WHITE)
			for j = 0, 3 do -- one light per corner and one ornament per side
				local a = j * math.pi / 2
				local cx, cz = math.cos(a), math.sin(a)
				n += 1
				box("Glow", (cx - cz) * w * 0.5, y - 0.2, (cx + cz) * w * 0.5, 0.26, 0.3, 0.26, BULBS[n % #BULBS + 1])
				if i <= 3 then
					box(
						"Eye",
						cx * w * 0.6,
						y - 0.24,
						cz * w * 0.6,
						0.34,
						0.36,
						0.34,
						if (i + j) % 2 == 0 then RED else GOLD
					)
				end
			end
		end
		star(0, 4.75, 0, 1.05, "#FFE27A")
		box("Glow", 0, 4.75, 0, 0.26, 0.42, 1.1, "#FFE27A")
	end

	return MODELS
end
