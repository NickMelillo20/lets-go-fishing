--!strict
-- Block models of the animals of these ocean regions (Config/Eggs order). Kit: Blocks/Kit.

return function(k: any): { [string]: () -> () }
	local box = k.box
	local pair = k.pair
	local chunk = k.chunk
	local face = k.face
	local antlers = k.antlers
	local star = k.star
	local tail = k.tail
	local fluke = k.fluke
	local sideFins = k.sideFins
	local legs = k.legs
	local quad = k.quad
	local WHITE = k.WHITE
	local INK = k.INK
	local GOLD = k.GOLD
	local PINK = k.PINK
	local LIME = "#76FF03"

	local MODELS: { [string]: () -> () } = {}

	type Path = (t: number) -> (number, number, number)
	type Tube = { belly: string?, crest: string?, crestName: string?, crestH: number?, every: number?, alt: string? }

	-- serpent body: n boxes along a path (t 0 = head end), each turned to follow it, thickness s0 to s1
	local function tube(n: number, s0: number, s1: number, path: Path, color: string, opts: Tube?)
		local o: Tube = opts or {}
		for i = 0, n - 1 do
			local t = i / (n - 1)
			local half = 0.5 / (n - 1)
			local x, y, z = path(t)
			local ax, ay, az = path(t - half)
			local bx, by, bz = path(t + half)
			local dx, dy, dz = bx - ax, by - ay, bz - az
			local len = math.sqrt(dx * dx + dy * dy + dz * dz)
			local rx, ry = math.deg(math.atan2(-dy, dz)), math.deg(math.asin(dx / len))
			local uy, uz = math.cos(math.rad(rx)), math.sin(math.rad(rx)) -- the box's own up direction
			if uy < -0.5 then -- the body turns back toward -Z: keep the crest on top
				uy, uz = -uy, -uz
			end
			local s = (s0 + (s1 - s0) * t) * (1 + (i % 2) * 0.07)
			local c = if o.alt and i % 3 == 2 then o.alt else color
			box("Body", x, y, z, s, s, len * 1.18, c, rx, ry)
			if o.belly then
				box("Body", x, y - uy * s * 0.42, z - uz * s * 0.42, s * 0.72, s * 0.26, len * 1.22, o.belly, rx, ry)
			end
			if o.crest and i % (o.every or 1) == 0 then
				local h = (o.crestH or 0.5) * (1 - t * 0.4)
				local up = s * 0.5 + h * 0.4
				box(o.crestName or "Fin", x, y + uy * up, z + uz * up, 0.22, h, len * 0.6, o.crest, rx + 14, ry)
			end
		end
	end

	-- upright bat wings
	local function batWings(x: number, y: number, z: number, s: number, bone: string, skin: string, skin2: string)
		pair("Fin", x + 0.42 * s, y + 0.6 * s, z, 1.35 * s, 0.24 * s, 0.26 * s, bone, 0, -14, 48)
		pair("Fin", x + 1.35 * s, y + 0.92 * s, z + 0.24 * s, 1.35 * s, 0.22 * s, 0.24 * s, bone, 0, -14, -14)
		pair("Fin", x + 0.42 * s, y + 0.2 * s, z + 0.08 * s, 0.6 * s, 1.0 * s, 0.13 * s, skin, 0, -14)
		pair("Fin", x + 0.98 * s, y + 0.25 * s, z + 0.24 * s, 0.6 * s, 1.5 * s, 0.13 * s, skin2, 0, -14)
		pair("Fin", x + 1.54 * s, y + 0.38 * s, z + 0.38 * s, 0.6 * s, 0.98 * s, 0.13 * s, skin, 0, -14)
	end

	-- flying wings made of slabs, tilted so their upper side faces forward. Slab: span, chord, width, length, height,
	-- color, box name
	type Slab = { any }
	local function tiltedWings(x: number, y: number, z: number, up: number, pitch: number, slabs: { Slab })
		local cu, su = math.cos(math.rad(up)), math.sin(math.rad(up))
		local cp, sp = math.cos(math.rad(pitch)), math.sin(math.rad(pitch))
		for _, s in slabs do
			local ly = s[1] * su
			pair(
				s[7] or "Fin",
				x + s[1] * cu,
				y + ly * cp - s[2] * sp,
				z + ly * sp + s[2] * cp,
				s[3],
				s[5],
				s[4],
				s[6],
				pitch,
				0,
				up
			)
		end
	end

	-- raised feather wings: one long feather with a colored tip per angle (degrees above level)
	local function featherWings(
		x: number,
		y: number,
		z: number,
		s: number,
		color: string,
		tip: string,
		angles: { number }
	)
		pair("Fin", x + 0.3 * s, y + 0.2 * s, z - 0.06, 0.8 * s, 0.7 * s, 0.32 * s, color, 0, 0, 40)
		for i, a in angles do
			local cx, cy = math.cos(math.rad(a)), math.sin(math.rad(a))
			local len = (1.75 - i * 0.16) * s
			local at = 0.3 * s + len / 2
			local dz = z + i * 0.09 * s
			pair("Fin", x + cx * at, y + cy * at, dz, len, 0.46 * s, 0.16 * s, color, 0, 0, a)
			local far = 0.3 * s + len
			pair("Fin", x + cx * far, y + cy * far, dz + 0.01, 0.5 * s, 0.38 * s, 0.25 * s, tip, 0, 0, a)
		end
	end

	-- lightning on both flanks
	local function sideBolt(x: number, y: number, z: number, s: number, color: string)
		pair("Glow", x, y + 0.34 * s, z + 0.08 * s, 0.1, 0.62 * s, 0.24 * s, color, 24)
		pair("Glow", x + 0.01, y, z, 0.1, 0.22 * s, 0.56 * s, color)
		pair("Glow", x, y - 0.34 * s, z - 0.08 * s, 0.1, 0.62 * s, 0.24 * s, color, 24)
	end

	-- two square eyes with a glint around cx (face() is only for a face at x = 0)
	local function eyesAt(cx: number, x: number, y: number, z: number, s: number, color: string?)
		for _, sx in { -1, 1 } do
			box("Eye", cx + sx * x, y, z, s, s * 1.3, 0.14, color or INK)
			box("Eye", cx + sx * x - s * 0.18, y + s * 0.32, z - 0.05, s * 0.42, s * 0.42, 0.1, WHITE)
		end
	end

	-- one round monster eye that looks toward -Z
	local function monsterEye(x: number, y: number, z: number, s: number, iris: string)
		box("Eye", x, y, z, s, s * 0.82, 0.2, WHITE)
		box("Eye", x, y, z - 0.01, s * 0.8, s, 0.2, WHITE)
		box("Glow", x, y, z - 0.08, s * 0.6, s * 0.64, 0.2, iris)
		box("Eye", x, y, z - 0.14, s * 0.26, s * 0.46, 0.2, INK)
		box("Eye", x - s * 0.17, y + s * 0.2, z - 0.19, s * 0.2, s * 0.2, 0.2, WHITE)
	end

	-- 13 Dragon Trench
	function MODELS.DragonHatchling()
		local b, y, f, shell = "#66BB6A", "#FFF59D", "#2E7D32", "#FFF6DA"
		-- still sitting in its egg
		chunk(0, 0.95, 0.1, 2.5, 1.7, 2.3, shell)
		for _, x in { 0.28, 0.82 } do
			pair("Body", x, 1.78, -0.86, 0.46, 0.46, 0.2, shell, 0, 0, 45)
		end
		for _, z in { -0.3, 0.4 } do
			pair("Body", 1.02, 1.78, z, 0.2, 0.46, 0.46, shell, 45)
		end
		box("Body", 0.55, 0.95, -1.05, 0.42, 0.42, 0.14, b)
		box("Body", -0.5, 0.65, -1.05, 0.34, 0.34, 0.14, b)

		box("Body", 0, 2.0, 0.1, 1.5, 1.2, 1.2, b)
		pair("Eye", 0.26, 3.0, -1.64, 0.14, 0.14, 0.08, INK)
		pair("Body", 0.78, 2.12, -0.85, 0.4, 0.36, 0.7, b)
		chunk(0, 3.25, -0.4, 2.1, 1.65, 1.8, b)
		box("Body", 0, 2.88, -1.38, 1.1, 0.55, 0.5, "#8EDB92")

		face(0.6, 3.38, -1.31, { eye = 0.46 })
		pair("Fin", 1.2, 3.35, 0.0, 0.7, 0.75, 0.2, f, 0, -20, 24)

		-- a piece of shell for a hat
		box("Body", 0, 4.2, -0.45, 1.05, 0.42, 1.05, shell, 0, 0, 8)

		batWings(0.75, 2.2, 0.75, 0.72, f, y, y)
		tail(0.98, 1.6, 0.85, f, y, b)
	end

	function MODELS.WyrmlingKoi()
		local o, y = "#FF6A35", "#FFD54F"
		chunk(0, 1.75, 0, 1.7, 1.9, 2.7, WHITE)
		box("Body", 0, 2.0, -0.78, 1.76, 1.46, 0.85, o)
		box("Body", 0, 2.13, 0.62, 1.74, 1.2, 0.7, o)
		box("Body", 0.2, 2.72, 0.02, 0.8, 0.12, 0.6, o)
		face(0.44, 1.95, -1.38, { eye = 0.42 })
		box("Body", 0, 1.35, -1.45, 0.95, 0.45, 0.42, "#FFE6D6")
		box("Eye", 0, 1.3, -1.68, 0.4, 0.14, 0.08, INK)
		-- dragon whiskers and horns
		pair("Fin", 0.75, 1.3, -1.72, 0.85, 0.16, 0.18, y, 0, 22, -14)
		pair("Fin", 1.2, 1.02, -1.62, 0.16, 0.5, 0.18, y)
		pair("Fin", 0.42, 2.95, -0.62, 0.26, 0.7, 0.28, y, 30)
		pair("Fin", 0.55, 3.2, -0.24, 0.24, 0.26, 0.5, y, 10)
		-- scales
		for i = 0, 2 do
			pair("Fin", 0.9, 1.75 - (i % 2) * 0.4, -0.05 + i * 0.36, 0.1, 0.3, 0.3, y, 45)
		end
		for i = 0, 3 do
			box("Fin", 0, 2.85 - i * 0.07, -0.25 + i * 0.4, 0.24, 0.75 - i * 0.1, 0.34, y, 16)
		end
		-- long flowing fins
		pair("Fin", 1.25, 1.0, -0.3, 1.1, 0.2, 0.75, y, 0, -24, -24)
		pair("Fin", 1.75, 0.68, 0.05, 0.6, 0.22, 0.6, WHITE, 0, -24, -24)
		box("Body", 0, 1.75, 1.55, 0.8, 1.0, 0.8, o)
		for _, sy in { -1, 0, 1 } do
			box("Fin", 0, 1.8 + sy * 0.62, 2.5 - math.abs(sy) * 0.1, 0.24, 0.56, 1.5, y, -sy * 26)
			box("Fin", 0, 1.8 + sy * 1.05, 3.3 - math.abs(sy) * 0.22, 0.32, 0.5, 0.55, WHITE, -sy * 26)
		end
	end

	function MODELS.Lindworm()
		local b, y, d = "#8D6E63", "#FFD54F", "#3E2723"
		-- a humped worm that pulls itself along on two arms
		tube(8, 1.45, 0.5, function(t)
			return math.sin(t * 5) * 0.35, 1.05 + math.abs(math.sin(t * 6.6)) * 1.35 * (1 - t * 0.45), -0.5 + t * 4.4
		end, b, { belly = y, crest = d, crestH = 0.6 })
		box("Body", 0, 1.95, -0.75, 1.3, 1.9, 1.1, b, 14)
		for i = 0, 2 do
			box("Body", 0, 1.35 + i * 0.5, -1.36 + i * -0.05, 0.95, 0.4, 0.24, y, 14)
		end
		chunk(0, 3.2, -1.4, 1.75, 1.35, 1.6, b)
		box("Body", 0, 2.9, -2.35, 1.15, 0.6, 0.7, "#A98A7D")

		box("Eye", 0.3, 2.52, -2.5, 0.2, 0.34, 0.2, WHITE)
		face(0.48, 3.37, -2.21, { eye = 0.4, brow = y })
		pair("Fin", 1.1, 3.2, -1.05, 0.7, 1.1, 0.2, y, 0, -30, 12)

		pair("Fin", 0.5, 4.05, -1.0, 0.28, 0.75, 0.3, d, 36)
		pair("Body", 1.0, 1.55, -0.95, 0.65, 0.7, 0.7, b)
		pair("Body", 1.35, 0.8, -1.25, 0.5, 1.2, 0.55, b, -10)
		pair("Body", 1.4, 0.2, -1.65, 0.75, 0.38, 0.9, d)
		pair("Eye", 0.28, 3.06, -2.71, 0.16, 0.16, 0.08, INK)
		pair("Eye", 1.4, 0.15, -2.15, 0.5, 0.24, 0.3, y)
	end

	function MODELS.SeaWyvern()
		local b, l, d = "#26A69A", "#B2DFDB", "#00695C"
		chunk(0, 2.0, 0.4, 1.6, 1.5, 2.3, b)
		box("Body", 0, 1.3, 0.35, 1.1, 0.4, 1.8, l)
		box("Body", 0, 2.55, -0.85, 1.05, 1.2, 0.9, b, 34)
		box("Body", 0, 2.2, -1.15, 0.75, 1.0, 0.3, l, 34)
		chunk(0, 3.35, -1.55, 1.65, 1.3, 1.5, b)
		box("Body", 0, 3.05, -2.5, 1.0, 0.55, 0.85, l)

		face(0.5, 3.5, -2.31, { eye = 0.4, brow = d })
		-- fin crown and gills
		for i = -1, 1 do
			box("Fin", i * 0.42, 4.2 - math.abs(i) * 0.1, -1.3, 0.22, 0.85 - math.abs(i) * 0.2, 0.6, d, 22, 0, -i * 14)
		end
		pair("Fin", 1.05, 3.35, -1.2, 0.6, 0.8, 0.18, d, 0, -28, 14)
		pair("Eye", 0.25, 3.2, -2.94, 0.15, 0.15, 0.08, INK)
		for i = 0, 1 do
			pair("Glow", 0.83, 2.2, -0.4 + i * 0.3, 0.1, 0.55 - i * 0.08, 0.13, "#7CFFE9", 14)
		end
		tiltedWings(0.6, 2.5, 0.25, 24, -38, {
			{ 1.35, -0.15, 2.7, 0.34, 0.34, d },
			{ 0.55, 0.75, 0.9, 1.7, 0.16, l },
			{ 1.4, 0.65, 0.86, 1.45, 0.2, "#5CC9BE" },
			{ 2.2, 0.45, 0.8, 1.05, 0.16, l },
			{ 2.75, -0.35, 0.34, 0.6, 0.4, "#FFE45C" },
		})
		-- hanging legs with talons
		pair("Body", 0.62, 1.15, 0.95, 0.55, 0.9, 0.65, b, 20)
		pair("Body", 0.62, 0.5, 0.95, 0.36, 0.7, 0.36, d, -16)
		pair("Fin", 0.62, 0.17, 0.7, 0.56, 0.24, 0.75, "#FFE45C")
		tube(4, 0.85, 0.4, function(t)
			return 0, 2.0 - math.sin(t * 2.6) * 0.45, 1.65 + t * 1.7
		end, b, { crest = d, crestH = 0.5 })
		box("Fin", 0, 2.35, 3.75, 0.24, 1.0, 0.8, d, 28)
		box("Fin", 0, 1.45, 3.75, 0.24, 1.0, 0.8, d, -28)
	end

	function MODELS.Quetzalcoatl()
		local g, y, r = "#00C853", "#FFEB3B", "#E5202A"
		tube(7, 1.5, 0.8, function(t)
			return math.sin(t * 4.5) * 0.3, 1.85 + math.cos(t * 9) * 0.65, -0.7 + t * 3.7
		end, g, { belly = y, alt = "#00A846" })
		box("Body", 0, 2.75, -0.95, 1.1, 1.0, 0.95, g, 16)
		-- feather collar behind the head
		for i, a in { 90, 52, 14, -24 } do
			local cx, cy = math.cos(math.rad(a)), math.sin(math.rad(a))
			local c = if i % 2 == 0 then y else r
			if i == 1 then
				box("Fin", 0, 3.4 + 1.3, -1.0, 0.55, 1.1, 0.22, c, 12)
				box("Glow", 0, 5.3, -0.86, 0.4, 0.4, 0.26, "#19E3FF", 12)
			else
				pair("Fin", cx * 1.25, 3.4 + cy * 1.25, -0.98 + i * 0.05, 1.1, 0.55, 0.2, c, 0, 0, a)
				pair("Glow", cx * 1.85, 3.4 + cy * 1.85, -0.96 + i * 0.05, 0.36, 0.38, 0.24, "#19E3FF", 0, 0, a)
			end
		end
		chunk(0, 3.4, -1.55, 1.75, 1.4, 1.6, g)
		box("Body", 0, 3.08, -2.5, 1.15, 0.6, 0.75, y)

		pair("Eye", 0.28, 3.24, -2.89, 0.16, 0.16, 0.08, INK)
		face(0.54, 3.57, -2.36, { eye = 0.4, brow = r })
		featherWings(0.55, 2.0, 0.1, 1.15, r, y, { 50, 18 })
		for i = -1, 1 do
			box("Fin", i * 0.35, 2.0, 3.65, 0.4, 0.18, 1.3, if i == 0 then y else r, -8, i * 22)
		end
	end

	function MODELS.Hydra()
		local b, l, d = "#2E7D32", "#C6FF00", "#1B5E20"
		chunk(0, 1.65, 0.7, 2.5, 1.7, 2.6, b)
		box("Body", 0, 0.85, 0.6, 1.8, 0.35, 2.0, l)
		legs(0.85, { -0.1, 1.5 }, 0.9, 0.66, b, d)
		-- three necks, three heads
		for i = -1, 1 do
			local side = math.abs(i)
			local x, y, z = i * 1.75, 4.45 - side * 1.05, -1.05 - side * 0.25
			tube(2, 0.85, 0.95, function(t)
				return x * (1 - t * 0.8), y - 0.5 - t * (y - 2.6), z + 0.35 + t * 0.55
			end, if i == 0 then b else "#3A9440", { belly = l })
			box("Body", x, y, z, 1.35, 1.05, 1.3, b)
			box("Body", x, y + 0.04, z - 0.03, 1.12, 1.22, 1.14, b)
			box("Body", x, y - 0.24, z - 0.8, 0.95, 0.5, 0.6, "#5DB862")
			eyesAt(x, 0.38, y + 0.16, z - 0.66, 0.32)
			box("Glow", x, y + 0.82, z + 0.1, 0.24, 0.6, 0.8, l, 18)
		end
		for i = 0, 2 do
			box("Glow", 0, 2.6 - i * 0.05, 0.5 + i * 0.55, 0.24, 0.5, 0.36, l, 20)
		end
		tube(3, 1.1, 0.5, function(t)
			return 0, 1.5 - t * 0.5, 2.1 + t * 1.2
		end, b)
		box("Fin", 0, 1.25, 3.85, 0.26, 1.2, 0.8, d, 20)
	end

	function MODELS.ElderSeaDragon()
		local b, l, d = "#1565C0", "#90CAF9", "#0D47A1"
		chunk(0, 1.75, 0.6, 2.2, 1.8, 3.0, b)
		box("Body", 0, 0.88, 0.5, 1.6, 0.4, 2.4, l)
		tube(2, 1.2, 1.4, function(t)
			return 0, 3.5 - t * 1.4, -1.35 + t * 0.7
		end, b, { belly = l })
		chunk(0, 4.0, -1.75, 2.0, 1.5, 1.7, b)
		box("Body", 0, 3.65, -2.75, 1.3, 0.7, 0.75, l)

		face(0.62, 4.2, -2.61, { eye = 0.44, cheek = false, brow = WHITE })
		-- the old one: beard, long whiskers, golden antlers
		for i = -1, 1 do
			box(
				"Fin",
				i * 0.36,
				2.95 - (1 - math.abs(i)) * 0.18,
				-2.75,
				0.34,
				0.9 + (1 - math.abs(i)) * 0.35,
				0.34,
				WHITE
			)
		end
		pair("Fin", 1.05, 3.55, -2.95, 1.0, 0.18, 0.2, GOLD, 0, 16, 16)
		pair("Fin", 1.6, 3.35, -2.8, 0.18, 0.75, 0.2, GOLD, 0, 0, 10)
		antlers(0.5, 4.65, -1.45, 0.85, GOLD)

		-- four flippers
		pair("Fin", 1.55, 0.95, -0.25, 1.5, 0.28, 0.9, d, 0, -24, -24)
		pair("Eye", 0.32, 3.84, -3.14, 0.18, 0.16, 0.08, INK)
		pair("Fin", 1.35, 0.9, 1.7, 1.0, 0.26, 0.7, d, 0, -30, -20)
		for i = 0, 2 do
			box(
				"Fin",
				0,
				2.95 - i * 0.06,
				-0.2 + i * 0.6,
				0.24,
				0.95 - i * 0.14,
				0.46,
				if i % 2 == 0 then GOLD else "#4FC3F7",
				20
			)
			pair("Glow", 1.12, 1.95 - (i % 2) * 0.35, -0.3 + i * 0.55, 0.1, 0.24, 0.24, "#8CF3FF", 45)
		end

		fluke(1.65, 2.6, 1.35, b, GOLD)
	end

	function MODELS.Bahamut()
		local g, o, l = "#FFD54F", "#FF7A00", "#FFF3C4"
		-- sits upright like a king
		chunk(0, 2.1, 0.2, 2.0, 2.3, 1.7, g)
		box("Body", 0, 2.2, -0.62, 1.35, 1.7, 0.3, WHITE)

		box("Glow", 0, 2.55, -0.8, 0.4, 0.4, 0.16, "#19E3FF", 0, 0, 45)
		pair("Body", 1.0, 0.85, 0.1, 0.85, 1.25, 1.35, g)
		pair("Body", 1.02, 0.26, -0.6, 0.9, 0.46, 1.1, o)
		pair("Eye", 1.02, 0.18, -1.2, 0.5, 0.24, 0.24, WHITE)
		pair("Body", 1.15, 2.35, -0.35, 0.42, 1.0, 0.5, g, 34)
		pair("Body", 1.0, 1.9, -0.85, 0.46, 0.4, 0.5, o)
		chunk(0, 3.95, -0.4, 2.0, 1.55, 1.75, g)
		box("Body", 0, 3.58, -1.42, 1.25, 0.65, 0.75, WHITE)
		pair("Eye", 0.3, 3.75, -1.81, 0.17, 0.16, 0.08, INK)
		face(0.56, 4.15, -1.29, { eye = 0.44, brow = o })
		pair("Fin", 0.85, 4.75, 0.15, 0.36, 0.95, 0.4, WHITE, 34, 0, -16)
		pair("Fin", 1.0, 5.2, 0.7, 0.3, 0.36, 0.8, WHITE, 18, 0, -16)

		-- halo
		for i = 0, 7 do
			local a = i * math.pi / 4
			box("Glow", math.cos(a) * 0.8, 5.65, -0.3 + math.sin(a) * 0.8, 0.2, 0.18, 0.7, "#FFF27A", 0, -i * 45)
		end
		batWings(0.75, 2.7, 0.95, 1.4, o, WHITE, l)
		tube(3, 0.9, 0.5, function(t)
			return math.sin(t * 2.4) * 0.5, 0.7 - t * 0.2, 1.1 + t * 1.7
		end, g)
		box("Fin", 0.2, 0.75, 3.2, 1.1, 0.28, 0.6, o, 0, 45)
	end

	-- 14 Thunder Fjord
	function MODELS.StormPuffin()
		local b, o, y = "#2F3E47", "#FF7043", "#FFEB3B"
		-- rides its own thunder cloud
		chunk(0, 0.95, 0.1, 2.6, 0.9, 2.0, "#90A4AE")
		pair("Body", 1.35, 0.85, 0.25, 0.9, 0.62, 1.1, "#B0BEC5")

		pair("Glow", 0.75, 0.38, 0.0, 0.22, 0.5, 0.2, y, 0, 0, 24)
		pair("Glow", 0.62, 0.12, 0.0, 0.2, 0.4, 0.2, y, 0, 0, -24)
		pair("Fin", 0.45, 1.5, -0.65, 0.6, 0.2, 0.75, o)
		chunk(0, 2.5, 0.1, 1.8, 2.0, 1.7, b)
		box("Body", 0, 2.35, -0.7, 1.3, 1.5, 0.3, WHITE)
		chunk(0, 3.95, -0.1, 1.9, 1.4, 1.6, b)
		pair("Body", 0.56, 3.93, -0.88, 0.76, 1.1, 0.14, WHITE)
		face(0.58, 4.08, -0.98, { eye = 0.4 })
		-- striped beak
		box("Eye", 0, 3.85, -1.15, 0.5, 0.8, 0.4, "#455A64")
		box("Eye", 0, 3.84, -1.42, 0.44, 0.7, 0.24, y)
		box("Eye", 0, 3.8, -1.7, 0.4, 0.58, 0.4, o)

		-- crest of lightning
		box("Glow", 0.08, 4.85, 0.0, 0.26, 0.55, 0.22, y, 0, 0, -24)
		box("Glow", 0.0, 5.12, 0.01, 0.56, 0.2, 0.22, y)
		box("Glow", -0.02, 5.4, 0.0, 0.26, 0.55, 0.2, y, 0, 0, -24)
		pair("Fin", 1.12, 2.65, 0.15, 0.32, 1.5, 1.1, "#455A64", 0, 0, 20)

		sideBolt(1.34, 2.7, 0.1, 0.8, y)
		tail(2.0, 1.15, 0.8, o, y, b)
	end

	function MODELS.ThunderGoat()
		local b, s = "#A7ADB3", "#64B5F6"
		local hy, hz, fz = quad({
			body = b,
			belly = "#ECEFF1",
			hoof = "#424242",
			muzzle = "#ECEFF1",
			fin = s,
			tip = "#FFE45C",
			w = 1.7,
			h = 1.5,
			l = 2.5,
			leg = 0.95,
			neck = 0.35,
			head = 1.5,
		})
		face(0.46, hy + 0.2, fz, { eye = 0.38 })
		box("Eye", 0, hy - 0.16, fz - 0.37, 0.4, 0.2, 0.12, INK)
		box("Fin", 0, hy - 0.85, fz - 0.1, 0.42, 0.75, 0.32, WHITE, -8)
		box("Fin", 0, hy - 1.25, fz - 0.05, 0.24, 0.3, 0.24, "#FFE45C")
		-- curled horns, charged at the tips
		pair("Fin", 0.62, hy + 0.85, hz + 0.05, 0.5, 0.5, 0.55, s, 0, 0, 20)
		pair("Fin", 1.02, hy + 0.85, hz + 0.45, 0.46, 0.5, 0.7, s)
		pair("Fin", 1.2, hy + 0.35, hz + 0.62, 0.44, 0.8, 0.46, "#4A97DD")
		pair("Fin", 1.28, hy - 0.02, hz + 0.25, 0.4, 0.42, 0.6, s)
		pair("Glow", 1.34, hy + 0.05, hz - 0.18, 0.36, 0.38, 0.36, "#FFE45C")
		-- wool
		box("Body", 0, hy + 0.78, hz + 0.0, 0.75, 0.4, 0.8, WHITE)
		box("Body", 0, 2.5, 0.22, 1.28, 0.3, 1.88, WHITE)
		pair("Body", 0.72, 2.32, 0.25, 0.4, 0.4, 1.6, "#ECEFF1")
		sideBolt(0.9, 1.65, 0.2, 1.0, "#FFE45C")
	end

	function MODELS.RuneRaven()
		local b, c, d = "#262A33", "#40C4FF", "#3A4150"
		chunk(0, 1.9, 0.4, 1.6, 1.5, 2.3, b)
		box("Body", 0, 1.75, -0.65, 1.15, 1.1, 0.4, d)
		chunk(0, 3.0, -0.95, 1.65, 1.4, 1.5, b)
		face(0.44, 3.15, -1.72, { eye = 0.4, color = c })
		-- big hooked beak
		box("Eye", 0, 2.85, -2.05, 0.6, 0.55, 0.75, "#78848C")
		box("Eye", 0, 2.75, -2.5, 0.44, 0.5, 0.4, "#5C666E")
		box("Eye", 0, 2.5, -2.62, 0.3, 0.3, 0.26, "#5C666E")
		for i = 0, 2 do
			box("Fin", 0, 3.85 - i * 0.12, -1.15 + i * 0.42, 0.26, 0.6, 0.4, if i == 1 then c else d, 30)
		end
		featherWings(0.6, 2.2, 0.2, 1.35, b, d, { 62, 38, 14 })
		-- runes on the wings and the chest
		for i, a in { 62, 38, 14 } do
			local cx, cy = math.cos(math.rad(a)), math.sin(math.rad(a))
			pair("Glow", 0.6 + cx * 1.55, 2.2 + cy * 1.55, 0.07 + i * 0.12, 0.5, 0.16, 0.2, c, 0, 0, a + 45)
		end
		box("Glow", 0, 1.85, -0.87, 0.16, 0.75, 0.1, c)
		box("Glow", 0.14, 2.0, -0.88, 0.42, 0.14, 0.1, c, 0, 0, 40)
		box("Glow", 0.14, 1.72, -0.89, 0.42, 0.14, 0.1, c, 0, 0, 40)
		for i = -1, 1 do
			box("Fin", i * 0.42, 1.95 - math.abs(i) * 0.05, 2.1, 0.46, 0.2, 1.6, if i == 0 then d else b, -10, i * 18)
			box("Glow", i * 0.68, 2.08 - math.abs(i) * 0.05, 2.95, 0.36, 0.16, 0.3, c, -10, i * 18)
		end
		pair("Fin", 0.42, 0.75, 0.35, 0.26, 1.0, 0.26, "#78848C")
		pair("Fin", 0.42, 0.16, 0.1, 0.56, 0.24, 0.8, "#78848C")
	end

	function MODELS.Sleipnir()
		local b, c = "#ECEFF1", "#64B5F6"
		local hy, hz, fz = quad({
			body = b,
			belly = WHITE,
			hoof = "#37474F",
			fin = c,
			tip = "#40E0FF",
			w = 1.6,
			h = 1.4,
			l = 3.0,
			leg = 1.25,
			neck = 0.95,
			head = 1.4,
		})
		-- eight legs
		legs(0.72, { -0.22, 0.42 }, 1.35, 0.46, "#9DB4CC", "#37474F")
		box("Body", 0, hy - 0.22, fz - 0.3, 0.95, 0.75, 0.75, "#CFD8DC")
		pair("Eye", 0.24, hy - 0.2, fz - 0.7, 0.16, 0.2, 0.1, INK)
		face(0.45, hy + 0.24, fz, { eye = 0.38, cheek = false })
		pair("Eye", 0.6, hy - 0.2, fz - 0.02, 0.28, 0.16, 0.1, PINK)
		pair("Body", 0.42, hy + 0.85, hz + 0.1, 0.3, 0.55, 0.26, b, 0, 0, -10)
		-- storm mane
		box("Glow", 0, hy + 0.72, hz - 0.35, 0.42, 0.4, 0.6, "#40E0FF", -14)
		for i = 0, 4 do
			box(
				if i % 2 == 0 then "Glow" else "Fin",
				0,
				hy + 0.72 - i * 0.42,
				hz + 0.42 + i * 0.16,
				0.4,
				0.66,
				0.62,
				if i % 2 == 0 then "#40E0FF" else c,
				34
			)
		end
		box("Fin", 0, 2.72, 0.35, 1.3, 0.14, 1.2, "#1565C0")
		pair("Fin", 0.84, 2.25, 0.35, 0.12, 0.85, 1.2, "#1565C0")
		sideBolt(0.92, 2.25, 0.35, 0.8, "#FFE45C")
	end

	function MODELS.Valkyrie()
		local steel, y, blue, skin = "#CFD8DC", GOLD, "#1565C0", "#FFD9B8"
		-- mermaid tail
		tube(4, 1.15, 0.6, function(t)
			return 0, 1.9 - math.sin(t * 1.6) * 1.45, 0.05 + t * t * 1.7
		end, steel, { alt = "#90A4AE" })
		fluke(0.5, 2.1, 1.0, "#90A4AE", y)
		box("Fin", 0, 2.1, 0.02, 1.35, 0.3, 1.05, y)
		-- armor
		box("Body", 0, 2.7, 0.02, 1.3, 1.1, 0.95, steel)
		box("Fin", 0, 2.75, -0.48, 0.85, 0.75, 0.16, blue)
		box("Glow", 0, 2.8, -0.58, 0.28, 0.28, 0.1, y, 0, 0, 45)
		pair("Fin", 0.85, 3.05, 0.02, 0.6, 0.45, 0.75, y)
		chunk(0, 4.05, -0.1, 1.75, 1.45, 1.5, skin)
		face(0.45, 4.0, -0.87, { eye = 0.4, mouth = "#D9705F" })
		-- hair and winged helmet
		box("Fin", 0, 3.75, 0.62, 1.8, 2.0, 0.42, y)
		pair("Fin", 0.86, 3.35, -0.5, 0.36, 1.5, 0.42, y)
		pair("Fin", 0.86, 2.5, -0.55, 0.42, 0.26, 0.46, blue)
		box("Fin", 0, 4.72, -0.05, 1.88, 0.5, 1.64, "#90A4AE")
		box("Fin", 0, 5.02, -0.03, 1.4, 0.36, 1.2, steel)
		box("Fin", 0, 4.6, -0.86, 0.32, 0.6, 0.14, y)
		pair("Fin", 1.12, 5.1, 0.0, 0.3, 1.0, 0.55, WHITE, 0, 0, -20)
		pair("Fin", 1.36, 5.2, 0.4, 0.28, 0.75, 0.45, WHITE, 0, 0, -20)
		featherWings(0.5, 2.8, 0.85, 1.05, WHITE, y, { 30, 0 })
		-- spear and shield
		pair("Body", 1.1, 2.6, -0.35, 0.36, 0.4, 0.95, skin, -14)
		box("Fin", 1.2, 2.55, -0.85, 0.16, 4.3, 0.16, "#8A5A34")
		box("Glow", 1.2, 4.95, -0.85, 0.42, 0.42, 0.18, "#40E0FF", 0, 0, 45)
		box("Glow", 1.2, 5.22, -0.85, 0.2, 0.5, 0.16, "#40E0FF")
		box("Fin", -1.2, 2.4, -0.95, 1.2, 0.9, 0.18, blue)
		box("Fin", -1.2, 2.4, -0.94, 0.9, 1.2, 0.18, blue)
		box("Fin", -1.2, 2.4, -1.06, 0.4, 0.4, 0.2, y)
	end

	function MODELS.Fenrir()
		local b, l, c = "#3B4B55", "#78909C", "#40C4FF"
		chunk(0, 1.95, 0.9, 1.8, 1.6, 2.6, b)
		-- shoulder mane
		chunk(0, 2.35, -0.45, 2.5, 2.2, 1.3, "#4C606C")
		box("Body", 0, 1.35, -0.75, 1.5, 0.9, 0.9, l)
		pair("Body", 0.85, 0.85, -0.55, 0.72, 1.5, 0.75, b)
		pair("Body", 0.85, 0.24, -0.8, 0.82, 0.42, 1.0, "#212B30")
		pair("Body", 0.75, 0.95, 1.65, 0.7, 1.3, 0.85, b, -10)
		pair("Body", 0.75, 0.22, 1.5, 0.78, 0.38, 0.95, "#212B30")
		chunk(0, 3.05, -1.55, 1.9, 1.55, 1.6, b)
		pair("Body", 0.98, 2.75, -1.45, 0.4, 0.8, 0.8, l, 0, 0, 14)
		-- open jaws
		box("Body", 0, 2.92, -2.65, 1.1, 0.55, 0.95, l)
		box("Eye", 0, 3.18, -3.08, 0.44, 0.3, 0.24, INK)
		box("Body", 0, 2.3, -2.5, 0.95, 0.26, 0.85, l, -14)
		box("Eye", 0, 2.45, -2.5, 0.7, 0.12, 0.75, "#E05263", -14)
		pair("Eye", 0.4, 2.58, -2.98, 0.18, 0.34, 0.18, WHITE)
		pair("Eye", 0.32, 2.5, -2.86, 0.14, 0.24, 0.14, WHITE)
		face(0.58, 3.4, -2.37, { eye = 0.42, color = c, cheek = false, brow = "#212B30" })
		pair("Body", 0.68, 4.1, -1.3, 0.55, 0.8, 0.36, b, 0, 0, -8)
		pair("Fin", 0.7, 4.08, -1.5, 0.28, 0.5, 0.1, c, 0, 0, -8)
		-- frost spikes and the broken chain
		for i = 0, 3 do
			box("Glow", 0, 3.6 - i * 0.25, -0.35 + i * 0.6, 0.28, 0.8 - i * 0.1, 0.32, c, 28)
		end
		for i = -2, 2 do
			box(
				"Fin",
				i * 0.52,
				1.85 + math.abs(i) * 0.2,
				-1.26,
				0.42,
				0.34,
				0.24,
				if i % 2 == 0 then "#B8C6CE" else "#8C9BA4"
			)
		end
		box("Fin", 0.1, 1.45, -1.36, 0.28, 0.44, 0.2, "#8C9BA4")
		box("Fin", 0.1, 1.05, -1.4, 0.36, 0.42, 0.24, "#B8C6CE")
		box("Body", 0, 2.45, 2.4, 0.75, 0.75, 1.0, b, 24)
		box("Body", 0, 3.05, 3.0, 0.95, 0.95, 1.0, "#4C606C", 34)
		box("Glow", 0, 3.6, 3.5, 0.55, 0.55, 0.6, c, 40)
	end

	function MODELS.StormRoc()
		local b, l, d, y = "#4E6470", "#90A4AE", "#1565C0", "#FFEB3B"
		chunk(0, 2.0, 0.4, 2.0, 1.7, 2.8, b)
		box("Body", 0, 1.75, -0.65, 1.5, 1.3, 0.8, l)
		box("Body", 0, 2.7, -0.95, 1.5, 1.1, 0.9, WHITE, 24)
		chunk(0, 3.4, -1.5, 1.8, 1.45, 1.6, b)
		face(0.55, 3.6, -2.32, { eye = 0.42, cheek = false, brow = y })
		box("Eye", 0, 3.3, -2.6, 0.75, 0.6, 0.75, y)
		box("Eye", 0, 3.15, -3.1, 0.55, 0.6, 0.45, y)
		box("Eye", 0, 2.8, -3.26, 0.34, 0.4, 0.28, "#F9A825")
		for i = 0, 2 do
			box("Fin", 0, 4.3 - i * 0.12, -1.7 + i * 0.5, 0.3, 0.75, 0.46, if i == 1 then y else d, 36)
		end
		-- huge wings, long finger feathers, lightning on top
		tiltedWings(0.7, 2.35, 0.2, 26, -40, {
			{ 1.0, 0.3, 2.0, 1.9, 0.4, b },
			{ 2.5, 0.3, 1.4, 1.5, 0.32, d },
			{ 1.55, -0.68, 3.1, 0.46, 0.46, l },
			{ 3.45, -0.25, 1.1, 0.36, 0.24, l },
			{ 3.35, 0.22, 1.0, 0.36, 0.26, d },
			{ 3.25, 0.7, 0.9, 0.36, 0.24, b },
			{ 1.2, 0.0, 0.24, 0.75, 0.5, y, "Glow" },
			{ 1.45, 0.3, 0.7, 0.24, 0.52, y, "Glow" },
			{ 1.7, 0.62, 0.24, 0.75, 0.5, y, "Glow" },
		})
		for i = -1, 1 do
			box("Fin", i * 0.55, 2.05, 2.35, 0.56, 0.24, 1.7, if i == 0 then b else d, -6, i * 18)
		end
		-- talons
		pair("Body", 0.6, 1.0, 0.6, 0.55, 0.8, 0.6, b)
		pair("Fin", 0.6, 0.45, 0.45, 0.32, 0.6, 0.32, y, 14)
		pair("Fin", 0.42, 0.16, 0.05, 0.22, 0.3, 0.65, y)
		pair("Fin", 0.8, 0.16, 0.05, 0.22, 0.3, 0.65, y)
	end

	function MODELS.Jormungandr()
		local g, l, c = "#1F7A2A", "#9CCC65", "#40C4FF"
		-- the world serpent, wrapped round the world
		chunk(0, 2.1, 0.1, 2.9, 2.9, 2.9, "#1E88E5")
		box("Body", -0.6, 2.7, -1.34, 0.9, 0.6, 0.2, l)
		box("Body", 0.65, 2.15, -1.35, 0.7, 0.8, 0.2, l)
		pair("Body", 1.44, 2.6, 0.3, 0.16, 0.7, 1.1, l)
		tube(15, 0.6, 1.1, function(t)
			local a = -math.pi * 0.42 + t * math.pi * 2.92
			return math.cos(a) * (2.0 + t * 0.15), 0.42 + t * 2.0, 0.1 + math.sin(a) * (2.0 + t * 0.15)
		end, g, { alt = "#2E9A3C", crest = c, crestName = "Glow", crestH = 0.45, every = 2 })
		box("Body", 0, 3.35, 1.95, 1.2, 1.7, 1.1, g, -16)
		box("Body", 0, 4.1, 1.35, 1.25, 1.1, 1.3, g, 0)
		-- the head looks over the top
		chunk(0, 4.6, 0.15, 2.2, 1.6, 2.0, g)
		box("Body", 0, 4.25, -1.1, 1.45, 0.75, 0.95, l)
		pair("Eye", 0.34, 4.45, -1.59, 0.2, 0.18, 0.08, INK)
		pair("Eye", 0.55, 3.8, -1.3, 0.24, 0.46, 0.24, WHITE)
		face(0.62, 4.88, -0.87, { eye = 0.48, cheek = false, brow = "#FFD54F", color = INK })
		pair("Fin", 0.72, 5.65, 0.5, 0.36, 1.0, 0.4, "#FFD54F", 34, 0, -14)
		pair("Fin", 1.4, 4.6, 0.55, 0.8, 1.3, 0.24, l, 0, -30, 14)
		pair("Glow", 1.75, 4.75, 0.78, 0.4, 0.9, 0.22, c, 0, -30, 14)
		box("Glow", 0, 5.65, 0.1, 0.28, 0.7, 0.8, c, 20)
	end

	-- 15 Starfall Rift
	function MODELS.StarBunny()
		local b, y, pink = "#D9A7E6", "#FFE27A", "#FFB3DA"
		chunk(0, 1.35, 0.3, 1.8, 1.8, 1.8, b)
		box("Body", 0, 1.35, -0.55, 1.2, 1.35, 0.3, WHITE)
		pair("Body", 0.68, 0.25, -0.55, 0.62, 0.44, 1.2, WHITE)
		pair("Eye", 0.68, 0.27, -1.16, 0.34, 0.24, 0.08, pink)
		chunk(0, 2.95, -0.15, 2.1, 1.65, 1.8, b)
		box("Body", 0, 2.58, -1.08, 0.85, 0.5, 0.26, WHITE)
		box("Eye", 0, 2.76, -1.24, 0.28, 0.2, 0.12, "#FF7BAC")
		face(0.56, 3.05, -1.06, { eye = 0.46 })
		-- ears, one bent
		pair("Body", 0.5, 4.35, 0.0, 0.56, 1.4, 0.38, b, 0, 0, -8)
		pair("Fin", 0.5, 4.35, -0.17, 0.3, 1.1, 0.1, pink, 0, 0, -8)
		box("Body", 0.65, 5.3, 0.0, 0.52, 0.75, 0.36, b, 0, 0, -8)
		box("Body", -0.9, 5.05, 0.0, 0.8, 0.5, 0.36, b, 0, 0, 14)
		-- holds a fallen star
		box("Glow", 0, 1.68, -1.3, 0.92, 0.92, 0.24, y)
		box("Glow", 0, 1.68, -1.3, 0.95, 0.95, 0.3, "#FFD23F", 0, 0, 45)
		pair("Body", 0.6, 1.28, -1.0, 0.42, 0.4, 0.85, b, 0, 24)
		pair("Glow", 0.93, 1.7, 0.5, 0.1, 0.24, 0.24, y, 45)
		pair("Glow", 0.93, 1.15, 0.85, 0.1, 0.18, 0.18, y, 45)
		pair("Glow", 1.07, 3.3, 0.3, 0.1, 0.22, 0.22, y, 45)
		box("Glow", 0, 3.85, -0.65, 0.3, 0.12, 0.3, y, 0, 45)
		tail(1.1, 1.45, 0.95, WHITE, y, WHITE)
	end

	function MODELS.CometKoi()
		local b, y, c = "#5E9BFF", "#FFD54F", "#B9E6FF"
		chunk(0, 1.95, -0.6, 2.0, 2.1, 2.5, b)
		box("Body", 0, 1.05, -0.65, 1.4, 0.46, 2.0, WHITE)
		box("Body", 0.35, 2.82, -0.75, 1.0, 0.44, 0.9, WHITE)
		pair("Body", 1.0, 1.9, -0.25, 0.12, 0.85, 0.75, WHITE)
		face(0.55, 2.1, -1.87, { eye = 0.46, mouth = "#2C4B9E" })
		-- a burning brow
		box("Glow", 0, 2.75, -1.75, 0.95, 0.36, 0.42, y)
		box("Glow", 0, 3.05, -1.5, 0.6, 0.4, 0.42, "#FFF3B0", 20)
		pair("Fin", 0.85, 1.4, -2.0, 0.6, 0.15, 0.17, y, 0, 20, -20)
		-- comet tail streaming behind
		box("Body", 0, 1.95, 0.85, 1.35, 1.4, 0.8, b)
		box("Glow", 0, 1.95, 2.2, 0.85, 0.85, 2.5, y)
		box("Glow", 0, 1.95, 3.6, 0.45, 0.45, 1.5, "#FFF3B0")
		box("Fin", 0, 2.75, 1.95, 0.42, 0.42, 2.2, c, -13)
		box("Fin", 0, 1.15, 1.95, 0.42, 0.42, 2.2, c, 13)
		pair("Fin", 0.8, 1.95, 1.85, 0.42, 0.42, 2.1, "#8FC1FF", 0, 13)
		pair("Glow", 0.62, 2.62, 2.2, 0.26, 0.26, 1.5, "#FF9F43", -10, 10)
		pair("Glow", 0.62, 1.28, 2.2, 0.26, 0.26, 1.5, "#FF9F43", 10, 10)

		-- fins
		for i = 0, 2 do
			box("Fin", 0, 3.2 - i * 0.12, -0.5 + i * 0.55, 0.26, 0.9 - i * 0.18, 0.5, if i == 1 then c else WHITE, 34)
		end
		sideFins(0.95, 1.45, -0.6, 1.35, WHITE, y)
		pair("Glow", 1.03, 2.45, -0.9, 0.1, 0.24, 0.24, y, 45)
	end

	function MODELS.NebulaJelly()
		local m, c, d = "#D633F0", "#00E5FF", "#6A1FC2"
		chunk(0, 4.0, 0, 3.2, 1.8, 3.0, m)
		box("Body", 0, 5.0, 0, 1.9, 0.4, 1.8, "#F07BFF")
		box("Body", 0, 3.15, 0, 2.7, 0.35, 2.5, d)
		face(0.66, 3.95, -1.52, { eye = 0.48, mouth = "#5B0F70" })
		-- glowing skirt
		for i = -1, 1 do
			box("Glow", i * 0.98, 3.1, -1.44, 0.6, 0.42, 0.3, c)
			pair("Glow", 1.5, 3.22, i * 0.92, 0.3, 0.42, 0.56, c)
		end
		-- swirl of stars on the bell
		box("Glow", 0, 5.24, 0, 0.7, 0.14, 0.7, WHITE, 0, 45)
		for i = 0, 5 do
			local a, r = i * 1.05, 0.55 + (i % 2) * 0.3
			box(
				"Glow",
				math.cos(a) * r,
				5.23,
				math.sin(a) * r,
				0.3,
				0.13,
				0.3,
				if i % 2 == 0 then c else "#FFD6FF",
				0,
				i * 30
			)
		end
		pair("Glow", 1.62, 4.2, -0.2, 0.1, 0.34, 0.34, "#FFF3B0", 45)
		-- tentacles
		for i = 0, 5 do
			local a = (i + 0.5) * math.pi / 3
			local x, z = math.cos(a) * 0.95, math.sin(a) * 0.9
			for j = 0, 2 do
				local sway = math.sin(i * 2 + j * 1.6) * 0.2
				box(
					if j == 2 then "Glow" else "Fin",
					x * (1 + j * 0.12) + sway,
					2.6 - j * 0.95,
					z * (1 + j * 0.12),
					0.44 - j * 0.07,
					1.05,
					0.44 - j * 0.07,
					if j == 2 then c elseif (i + j) % 2 == 0 then m else d,
					0,
					0,
					sway * 60
				)
			end
		end
		box("Fin", 0, 2.3, 0, 0.8, 1.6, 0.8, "#F07BFF")
	end

	function MODELS.LunarOwl()
		local b, y, f = "#CFD8DC", "#FFF2A0", "#5C6BC0"
		-- perched in a crescent moon
		for i = -4, 4 do
			local a = math.rad(i * 25)
			local thick = 0.95 - math.abs(i) * 0.15
			box(
				"Glow",
				math.sin(a) * 2.35,
				2.75 - math.cos(a) * 2.25,
				0.2,
				1.1,
				thick,
				0.75 - math.abs(i) * 0.06,
				y,
				0,
				0,
				i * 25
			)
		end
		chunk(0, 1.85, 0.05, 1.9, 1.9, 1.7, b)
		box("Body", 0, 1.75, -0.76, 1.3, 1.45, 0.24, WHITE)
		for i = 0, 2 do
			box("Fin", (i - 1) * 0.36, 1.95 - (i % 2) * 0.4, -0.89, 0.26, 0.2, 0.08, f)
		end
		chunk(0, 3.4, -0.1, 2.3, 1.6, 1.7, b)
		-- face discs
		pair("Body", 0.54, 3.4, -0.97, 1.0, 1.2, 0.16, WHITE)
		pair("Eye", 0.54, 3.45, -1.04, 0.72, 0.78, 0.1, f)
		pair("Eye", 0.54, 3.45, -1.1, 0.42, 0.52, 0.1, INK)
		for _, sx in { -1, 1 } do
			box("Eye", sx * 0.54 - 0.1, 3.6, -1.15, 0.2, 0.2, 0.1, WHITE)
		end
		pair("Eye", 0.78, 2.93, -1.04, 0.32, 0.16, 0.1, PINK)
		box("Eye", 0, 3.12, -1.15, 0.3, 0.46, 0.36, "#FFC93C")
		pair("Fin", 0.86, 4.35, -0.15, 0.42, 0.75, 0.46, f, 0, 0, -24)
		-- crescent on the brow
		box("Glow", 0, 4.05, -0.9, 0.55, 0.18, 0.16, y)
		pair("Glow", 0.3, 4.2, -0.89, 0.17, 0.32, 0.16, y, 0, 0, -14)
		pair("Fin", 1.1, 1.9, 0.15, 0.34, 1.5, 1.2, f, 0, 0, 10)
		pair("Fin", 1.24, 1.2, 0.35, 0.3, 0.7, 0.8, "#7F8CDB", 0, 0, 10)
		pair("Fin", 0.42, 0.88, -0.6, 0.46, 0.24, 0.6, "#FFC93C")
		tail(1.35, 1.05, 0.8, f, y, b)
	end

	function MODELS.Qilin()
		local g, o, c = "#FFD54F", "#E64A19", "#4DD0E1"
		local hy, hz, fz = quad({
			body = g,
			belly = "#FFF3C4",
			hoof = c,
			muzzle = "#FFF3C4",
			fin = o,
			tip = "#FF9E40",
			w = 1.65,
			h = 1.45,
			l = 2.6,
			leg = 1.15,
			neck = 0.7,
			head = 1.55,
		})
		face(0.47, hy + 0.22, fz, { eye = 0.4 })

		pair("Eye", 0.24, hy - 0.16, fz - 0.37, 0.16, 0.14, 0.1, INK)
		antlers(0.36, hy + 0.62, hz + 0.1, 0.85, c, true)
		pair("Body", 0.95, hy + 0.35, hz + 0.2, 0.5, 0.28, 0.24, g, 0, -20, 18)
		-- fire mane
		for i = 0, 2 do
			box(
				"Fin",
				0,
				hy + 0.55 - i * 0.42,
				hz + 0.72 + i * 0.16,
				0.7 - (i % 2) * 0.12,
				0.6,
				0.66,
				if i % 2 == 0 then o else "#FF9E40",
				30
			)
		end
		pair("Fin", 0.86, hy - 0.2, hz + 0.45, 0.24, 0.9, 0.55, o, 14, 0, 10)

		-- jade scales
		for i = 0, 1 do
			pair("Fin", 0.86, 2.1 - (i % 2) * 0.4, -0.2 + i * 0.42, 0.1, 0.32, 0.32, "#FFB300", 45)
		end
		-- flames at the feet
		for _, z in { -0.55, 1.05 } do
			pair("Glow", 0.8, 0.5, z + 0.2, 0.14, 0.6, 0.34, c, 20)
		end
	end

	function MODELS.StarPegasus()
		local b, m, y = "#FFFFFF", "#B388FF", "#FFE27A"
		-- in full gallop through the sky
		chunk(0, 2.3, 0.4, 1.6, 1.5, 2.7, b)
		box("Body", 0, 1.6, 0.4, 1.1, 0.3, 1.9, "#EDE7FF")
		box("Body", 0, 3.1, -0.85, 0.9, 1.5, 0.95, b, -24)
		chunk(0, 4.0, -1.35, 1.45, 1.35, 1.35, b)
		box("Body", 0, 3.72, -2.2, 0.95, 0.75, 0.75, "#EDE7FF")

		face(0.46, 4.18, -2.04, { eye = 0.4, cheek = false })
		pair("Eye", 0.6, 3.72, -2.02, 0.28, 0.18, 0.1, PINK)
		pair("Body", 0.42, 4.85, -1.2, 0.28, 0.5, 0.26, b, 0, 0, -8)
		box("Glow", 0, 5.05, -1.75, 0.3, 0.7, 0.3, y, -20)

		-- mane
		box("Fin", 0, 4.75, -1.45, 0.46, 0.4, 0.8, m)
		for i = 0, 2 do
			box(
				"Fin",
				0,
				4.55 - i * 0.48,
				-0.62 + i * 0.12,
				0.46 - (i % 2) * 0.08,
				0.7,
				0.55,
				if i % 2 == 0 then m else "#8C5CF0",
				24
			)
		end
		-- legs
		pair("Body", 0.5, 1.75, -0.95, 0.44, 0.46, 1.1, b, 14)
		pair("Body", 0.5, 1.4, -1.4, 0.4, 0.9, 0.4, b, -10)
		pair("Fin", 0.5, 0.92, -1.32, 0.48, 0.34, 0.5, y, -10)
		pair("Body", 0.5, 1.4, 1.7, 0.46, 1.1, 0.5, b, -38)
		pair("Body", 0.5, 0.75, 2.25, 0.38, 0.8, 0.38, b, -50)
		pair("Fin", 0.5, 0.42, 2.62, 0.46, 0.36, 0.46, y, -50)
		featherWings(0.55, 2.75, 0.3, 1.35, b, m, { 56, 32, 8 })
		pair("Eye", 0.24, 3.76, -2.6, 0.15, 0.18, 0.08, INK)

		tail(2.55, 1.95, 1.0, m, y, m)
	end

	function MODELS.GalaxyWhale()
		local b, p, m, c = "#232E9C", "#7E57C2", "#E040FB", "#00E5FF"
		chunk(0, 1.75, -0.3, 3.2, 2.7, 4.3, b)
		box("Body", 0, 0.55, -0.6, 2.4, 0.5, 3.4, p)
		for i = -2, 2 do
			box("Body", i * 0.46, 0.72, -2.38, 0.24, 0.55, 0.24, "#A98AE0")
		end
		face(1.0, 1.85, -2.47, { eye = 0.5, mouth = "#A98AE0" })
		-- a turning galaxy above the back
		box("Glow", 0, 3.75, -0.1, 0.85, 0.6, 0.85, "#FFF7D6", -26, 45)
		box("Glow", 0, 3.75, -0.1, 1.2, 0.3, 1.2, "#FFB8FF", -26)
		box("Fin", 0, 3.2, -0.1, 0.5, 0.8, 0.5, "#7E57C2")
		for arm = 0, 1 do
			for i = 0, 4 do
				local a = arm * math.pi + i * 0.66
				local r = 0.85 + i * 0.3
				box(
					"Glow",
					math.cos(a) * r,
					3.75 + math.sin(a) * r * 0.44,
					-0.1 + math.sin(a) * r * 0.9,
					0.92 - i * 0.1,
					0.24,
					0.72 - i * 0.08,
					if i % 2 == 0 then m else c,
					-26,
					-math.deg(a)
				)
			end
		end
		-- stars on the sides
		for i, q in { { 2.3, -1.2 }, { 1.7, -0.5 }, { 2.4, 0.2 }, { 1.6, 0.8 } } do
			pair("Glow", 1.62, q[1], q[2], 0.1, 0.26, 0.26, if i % 2 == 0 then WHITE else c, 45)
		end
		sideFins(1.55, 0.95, -0.7, 1.6, b, m)
		box("Body", 0, 1.85, 2.0, 2.0, 1.7, 1.0, b)
		box("Body", 0, 2.1, 2.7, 1.3, 1.1, 1.0, b, -14)
		fluke(2.35, 3.35, 1.5, b, m)
	end

	function MODELS.Ryujin()
		local w, y, m = "#FFFFFF", "#FFC93C", "#E040FB"
		-- rises in a great S
		tube(11, 1.05, 0.55, function(t)
			local s = t

			return math.sin(s * 7) * 1.75 * math.min(1, s * 3), 3.9 - s * 3.4, -0.35 + s * 1.7
		end, w, { alt = "#E3B8F5", crest = m, crestH = 0.55, every = 2 })
		box("Body", 0, 4.0, -0.55, 1.15, 1.0, 1.0, w)
		chunk(0, 4.75, -1.05, 2.0, 1.5, 1.7, w)
		box("Body", 0, 4.42, -2.1, 1.3, 0.65, 0.85, "#FFE9A8")
		box("Eye", 0, 4.72, -2.45, 0.7, 0.26, 0.24, PINK)
		face(0.62, 4.95, -1.91, { eye = 0.44, brow = y })
		-- mane, antlers, whiskers
		for i = -1, 1 do
			box(
				"Fin",
				i * 0.6,
				4.95 - math.abs(i) * 0.15,
				0.0,
				0.62,
				1.3,
				0.6,
				if i == 0 then m else "#B026D6",
				14,
				0,
				-i * 14
			)
		end

		antlers(0.45, 5.4, -0.95, 0.8, y)
		pair("Fin", 1.05, 4.35, -2.3, 1.0, 0.17, 0.19, y, 0, 18, 18)
		pair("Fin", 1.6, 4.2, -2.1, 0.17, 0.85, 0.19, y, 0, 0, 12)

		-- arms, one holds the dragon pearl
		pair("Body", 0.95, 3.35, -0.75, 0.42, 0.42, 1.0, w, -10, -20)
		pair("Fin", 1.12, 3.2, -1.35, 0.5, 0.36, 0.4, y)
		box("Glow", -1.12, 3.65, -1.5, 0.8, 0.8, 0.8, "#8CF3FF", 0, 20)
		box("Glow", -1.12, 3.65, -1.5, 0.6, 0.98, 0.6, "#D6FCFF", 0, 20)
		box("Fin", 1.15, 0.5, 1.45, 0.75, 0.75, 0.4, m, 0, 0, 45)
	end

	-- 16 The Dreaming Void
	function MODELS.Eyefish()
		local b, f = "#4527A0", "#7E57C2"
		chunk(0, 1.9, 0, 2.5, 2.6, 2.6, b)
		box("Body", 0, 0.72, -0.1, 1.7, 0.36, 1.8, "#D8CBFF")
		-- the one that never blinks
		box("Fin", 0, 2.1, -1.28, 1.95, 1.8, 0.16, "#2A1470")
		monsterEye(0, 2.1, -1.36, 1.6, LIME)
		box("Fin", 0, 3.0, -1.36, 1.7, 0.3, 0.4, f)
		box("Eye", 0, 0.98, -1.34, 0.8, 0.24, 0.12, INK)
		pair("Eye", 0.2, 1.03, -1.4, 0.16, 0.16, 0.1, WHITE)
		pair("Eye", 0.85, 1.1, -1.29, 0.32, 0.2, 0.1, PINK)
		-- small eyes all over
		for _, e in { { 2.5, -0.35, 0.6 }, { 1.5, 0.3, 0.5 }, { 2.45, 0.7, 0.42 } } do
			pair("Eye", 1.26, e[1], e[2], 0.12, e[3], e[3], WHITE)
			pair("Glow", 1.31, e[1], e[2], 0.12, e[3] * 0.62, e[3] * 0.62, LIME)
			pair("Eye", 1.35, e[1], e[2], 0.12, e[3] * 0.4, e[3] * 0.24, INK)
		end
		-- eye stalk on top
		box("Fin", 0, 3.45, -0.1, 0.3, 0.7, 0.3, f, -12)
		box("Eye", 0, 3.95, -0.25, 0.7, 0.62, 0.6, WHITE)
		box("Glow", 0, 3.95, -0.52, 0.42, 0.42, 0.14, LIME)
		box("Eye", 0, 3.95, -0.57, 0.18, 0.3, 0.12, INK)
		box("Fin", 0, 3.35, 0.75, 0.28, 0.7, 0.9, f, 24)
		sideFins(1.25, 1.1, 0.15, 1.2, f, LIME)
		tail(1.9, 1.6, 1.3, f, LIME, b)
	end

	function MODELS.VoidPiglet()
		local b, d = "#6A22B8", "#2A0A52"
		chunk(0, 1.55, 0.5, 2.1, 1.8, 2.5, b)
		box("Body", 0, 0.75, 0.5, 1.5, 0.3, 1.8, LIME)
		legs(0.62, { -0.16, 1.2 }, 0.65, 0.58, b, LIME)
		chunk(0, 2.35, -1.05, 2.3, 1.8, 1.7, b)
		-- snout
		box("Eye", 0, 2.02, -2.05, 0.95, 0.66, 0.4, "#A8FF5A")
		pair("Eye", 0.22, 2.02, -2.26, 0.2, 0.32, 0.08, d)
		face(0.69, 2.5, -1.92, { eye = 0.42, color = LIME })
		pair("Eye", 0.69, 2.45, -1.99, 0.18, 0.34, 0.1, INK)
		-- third eye
		monsterEye(0, 3.0, -1.86, 0.62, "#C46BFF")
		-- flop ears
		pair("Body", 0.85, 3.4, -1.05, 0.75, 0.32, 0.65, d, 0, 0, 18)
		pair("Body", 1.25, 3.05, -1.2, 0.36, 0.75, 0.6, d, 0, 0, 10)
		-- small horns, holes into the void
		pair("Fin", 0.42, 3.55, -0.85, 0.26, 0.55, 0.26, LIME, 20)
		pair("Fin", 1.05, 1.72, 0.55, 0.1, 0.84, 0.9, d)
		pair("Glow", 1.08, 1.75, 0.55, 0.1, 0.55, 0.55, "#C46BFF", 45)
		pair("Fin", 1.12, 1.75, 0.55, 0.1, 0.3, 0.3, INK, 45)
		for i = 0, 2 do
			box("Glow", 0, 2.55 - i * 0.06, 0.1 + i * 0.55, 0.3, 0.3, 0.3, LIME, 45)
		end
		-- curly tail that ends as a fin
		box("Body", 0, 1.9, 1.95, 0.34, 0.34, 0.6, b)
		box("Body", 0.22, 2.2, 2.2, 0.6, 0.32, 0.3, b)
		tail(1.75, 2.5, 0.85, d, LIME, b)
	end

	function MODELS.FacelessEel()
		local b, g, f = "#24222C", "#B4B0BC", "#6A1FC2"
		-- stands up out of its own coil
		tube(13, 1.2, 0.4, function(t)
			if t < 0.42 then
				local u = t / 0.42
				return math.sin(u * 3.1) * 0.45, 3.5 - u * 2.95, -0.2 + math.sin(u * 3.1) * 0.75
			end
			local u = (t - 0.42) / 0.58
			local a = u * 5.6
			return math.sin(a) * 1.75, 0.5 - u * 0.15, 1.35 - math.cos(a) * 1.55 + u * 0.2
		end, b, { alt = "#35313F", crest = f, crestH = 0.75 })
		chunk(0, 4.25, -0.65, 1.9, 1.9, 1.8, b)
		-- the blank mask
		box("Eye", 0, 4.2, -1.58, 1.4, 1.5, 0.16, g)
		box("Eye", 0, 4.2, -1.57, 1.6, 1.2, 0.16, g)
		pair("Eye", 0.42, 4.42, -1.67, 0.44, 0.3, 0.06, "#9690A3")
		pair("Eye", 0.55, 3.9, -1.68, 0.3, 0.16, 0.06, PINK)
		box("Glow", 0.12, 4.75, -1.69, 0.12, 0.42, 0.06, "#C46BFF", 0, 0, 24)
		box("Glow", 0.0, 4.48, -1.7, 0.12, 0.3, 0.06, "#C46BFF", 0, 0, -30)
		-- fin frill round the head
		pair("Fin", 1.15, 4.35, -0.35, 0.75, 1.35, 0.2, f, 0, -30, 0)
		pair("Glow", 1.5, 4.4, -0.12, 0.2, 1.0, 0.22, "#C46BFF", 0, -30, 0)
		box("Fin", 0, 5.4, -0.4, 0.26, 0.8, 1.2, f, 16)
		pair("Fin", 0.8, 2.9, -0.1, 0.7, 0.22, 0.5, f, 0, -20, -24)
		for i = 0, 2 do
			pair("Glow", 0.62, 3.3 - i * 0.65, 0.25 + i * 0.3 - i * i * 0.1, 0.4, 0.2, 0.2, "#C46BFF")
		end
	end

	function MODELS.BrainJelly()
		local p, l, d = "#F48FB1", "#FFB3CF", "#C2185B"
		-- two halves of a brain
		for _, sx in { -1, 1 } do
			chunk(sx * 0.86, 4.1, 0.1, 1.55, 2.0, 3.0, p)
			-- folds
			box("Fin", sx * 0.92, 5.13, -0.55, 0.9, 0.2, 0.3, l)
			box("Fin", sx * 0.92, 5.13, 0.1, 1.0, 0.2, 0.3, l)
			box("Fin", sx * 0.92, 5.13, 0.75, 0.9, 0.2, 0.3, l)
			box("Fin", sx * 1.64, 4.5, -0.1, 0.2, 0.28, 1.9, l)
			box("Fin", sx * 1.64, 3.85, 0.3, 0.2, 0.28, 1.5, l)
			box("Fin", sx * 0.85, 4.78, -1.32, 0.9, 0.26, 0.24, l)
		end
		box("Glow", 0, 4.2, 0.1, 0.24, 2.1, 2.7, LIME)
		face(0.75, 4.05, -1.44, { eye = 0.5 })
		box("Eye", 0, 3.55, -1.44, 0.5, 0.18, 0.14, "#880E4F")
		box("Body", 0, 3.0, 0.1, 2.5, 0.4, 2.3, d)
		for i = -1, 1 do
			box("Glow", i * 0.85, 2.88, -1.05, 0.36, 0.42, 0.24, LIME)
		end
		box("Body", 0, 2.1, 0.3, 0.8, 1.6, 0.8, p)
		box("Body", 0, 1.1, 0.35, 0.55, 0.8, 0.55, l)
		for i = 0, 5 do
			local a = (i + 0.5) * math.pi / 3
			local x, z = math.cos(a), math.sin(a)
			box("Fin", x * 0.95, 2.3, 0.1 + z * 0.85, 0.36, 1.2, 0.36, d, 0, 0, x * 10)
			box("Fin", x * 1.2, 1.3, 0.1 + z * 1.05, 0.32, 1.1, 0.32, p, 0, 0, x * 14)
			box("Glow", x * 1.38, 0.5, 0.1 + z * 1.15, 0.36, 0.75, 0.36, LIME, 0, 0, -x * 14)
		end
	end

	function MODELS.VoidWatcher()
		local b, f, g = "#26222E", "#6A1B9A", LIME
		-- a floating robe with one huge eye under the hood
		box("Body", 0, 3.0, 0.1, 1.9, 1.3, 1.4, b)
		box("Fin", 0, 2.1, 0.15, 2.3, 1.1, 1.7, f)
		box("Fin", 0, 1.25, 0.2, 2.8, 0.9, 2.1, "#571585")
		for i = -1, 1 do
			box("Fin", i * 0.95, 0.6 - math.abs(i) * 0.12, -0.6, 0.72, 0.8, 0.4, f)
			box("Fin", i * 0.95, 0.55 - math.abs(i) * 0.1, 1.1, 0.72, 0.8, 0.4, f)
		end
		pair("Fin", 1.22, 0.65, 0.25, 0.4, 0.7, 0.7, f)
		box("Glow", 0, 1.72, 0.18, 2.42, 0.14, 1.84, g)
		box("Glow", 0, 2.5, -0.74, 0.2, 0.9, 0.12, g)
		box("Glow", 0, 2.85, -0.75, 0.42, 0.42, 0.12, g, 0, 0, 45)
		-- hood
		chunk(0, 4.3, 0.1, 2.5, 2.0, 2.0, f)
		box("Fin", 0, 5.45, 0.3, 1.4, 0.6, 1.3, f, 12)
		box("Fin", 0, 5.85, 0.7, 0.75, 0.55, 0.9, "#571585", 24)
		box("Body", 0, 4.2, -0.86, 1.9, 1.5, 0.26, b)
		monsterEye(0, 4.25, -1.02, 1.35, g)
		pair("Eye", 0.72, 3.68, -1.02, 0.3, 0.17, 0.1, PINK)
		-- shoulders, sleeves and hands
		pair("Fin", 1.25, 3.15, 0.1, 0.85, 0.6, 1.1, "#571585", 0, 0, -18)
		pair("Fin", 1.62, 2.65, -0.35, 0.66, 0.75, 1.0, f, 24)
		pair("Body", 1.62, 2.55, -1.0, 0.5, 0.5, 0.45, b)
		pair("Glow", 1.62, 3.35, -1.15, 0.5, 0.5, 0.5, g, 45, 0, 45)
		pair("Eye", 1.62, 3.35, -1.5, 0.16, 0.36, 0.12, INK)
		-- eyes that circle it
		pair("Glow", 1.7, 4.9, 0.3, 0.32, 0.32, 0.32, "#C46BFF", 45, 0, 45)
		-- cloak behind
		box("Fin", 0, 2.4, 1.15, 2.3, 2.6, 0.24, "#3A0F5C", -10)
		tail(0.75, 1.45, 0.8, "#571585", g, f)
	end

	function MODELS.ElderKraken()
		local b, l, d = "#5A1FA8", "#9B5DE0", "#220840"
		-- tall mantle
		chunk(0, 4.1, 0.6, 2.4, 2.6, 2.2, b)
		box("Body", 0, 5.55, 0.85, 1.5, 0.7, 1.4, b, 14)
		pair("Fin", 1.45, 4.6, 0.8, 0.9, 1.3, 0.26, l, 0, -16, -18)
		chunk(0, 2.3, 0, 2.8, 1.9, 2.6, b)
		face(0.85, 2.7, -1.32, { eye = 0.52, color = LIME, cheek = false, brow = d })
		pair("Eye", 0.85, 2.64, -1.4, 0.2, 0.46, 0.1, INK)
		-- maw
		box("Eye", 0, 1.88, -1.32, 1.3, 0.55, 0.14, d)
		for i = -1, 1 do
			box("Eye", i * 0.4, 2.02, -1.4, 0.22, 0.26, 0.12, WHITE)
		end
		pair("Eye", 0.2, 1.72, -1.41, 0.2, 0.22, 0.12, WHITE)
		-- crown of horns and runes
		pair("Fin", 0.95, 3.7, -0.65, 0.3, 0.85, 0.32, d, -14, 0, -20)
		box("Fin", 0, 3.75, -0.8, 0.32, 1.0, 0.34, d, -14)
		box("Glow", 0, 5.0, -0.54, 0.42, 0.42, 0.12, LIME, 0, 0, 45)
		box("Glow", 0, 4.6, -0.55, 0.16, 0.85, 0.12, LIME)
		pair("Glow", 0.55, 4.35, -0.53, 0.16, 0.6, 0.12, LIME, 0, 0, 24)
		-- eight arms that curl up at the ends
		for i = 0, 7 do
			local a = math.rad(i * 45 + 22.5)
			local x, z = math.cos(a), math.sin(a)
			local c = if i % 2 == 0 then b else "#6E30C4"
			box("Body", x * 1.6, 0.95, z * 1.45, 1.35, 0.62, 0.6, c, 0, -math.deg(a), 0)
			box("Body", x * 2.4, 0.42, z * 2.2, 1.1, 0.5, 0.48, c, 0, -math.deg(a), 0)
			box("Glow", x * 2.88, 0.95, z * 2.65, 0.34, 0.85, 0.36, LIME, 0, -math.deg(a), 0)
		end
	end

	function MODELS.Leviathan()
		local b, l, d = "#1557B8", "#42A5F5", "#0B1430"
		tube(6, 2.3, 0.95, function(t)
			return math.sin(t * 5.2) * 0.75 * math.min(1, t * 3), 2.0 + math.sin(t * 6) * 0.35, -0.7 + t * 3.6
		end, b, { belly = l, crest = d, crestH = 1.0, alt = "#0F479A" })
		chunk(0, 2.75, -1.65, 2.5, 1.7, 2.0, b)
		-- jaws that swallow ships
		box("Body", 0, 2.6, -3.0, 1.75, 0.7, 1.3, b)

		box("Body", 0, 1.35, -2.65, 1.65, 0.42, 1.7, l, -12)
		box("Eye", 0, 1.95, -2.45, 1.4, 0.75, 1.1, "#7A1230")
		for _, z in { -3.4, -2.75 } do
			pair("Eye", 0.7, 2.18, z, 0.2, 0.4, 0.22, WHITE)
		end
		box("Eye", 0, 2.16, -3.5, 0.24, 0.32, 0.2, WHITE)
		pair("Eye", 0.6, 1.62, -3.3, 0.2, 0.42, 0.22, WHITE)
		face(0.85, 3.2, -2.66, { eye = 0.46, color = LIME, cheek = false, brow = d })
		pair("Eye", 0.85, 3.16, -2.74, 0.18, 0.4, 0.1, INK)
		-- horns and frill
		pair("Fin", 0.95, 3.85, -1.2, 0.4, 0.9, 0.42, d, 40)
		box("Fin", 0, 3.95, -1.6, 0.28, 0.9, 1.0, d, 22)
		pair("Fin", 1.6, 2.8, -1.0, 0.9, 1.4, 0.24, d, 0, -30, 12)
		pair("Glow", 1.95, 2.9, -0.78, 0.26, 1.0, 0.26, LIME, 0, -30, 12)
		-- lights along the head

		pair("Fin", 1.75, 1.2, -0.2, 1.4, 0.28, 1.0, d, 0, -26, -26)
		pair("Glow", 2.3, 0.86, 0.2, 0.3, 0.3, 0.75, LIME, 0, -26, -26)
		fluke(1.85, 3.2, 1.3, b, LIME)
	end

	function MODELS.TheDreamer()
		local g, l, d = "#23803A", "#58B85C", "#0B2A14"
		-- asleep on the sea floor, dreaming
		chunk(0, 2.1, 0.4, 2.6, 2.5, 2.1, g)
		box("Body", 0, 1.95, -0.66, 1.8, 1.8, 0.3, l)
		pair("Body", 1.15, 0.65, -0.55, 0.95, 0.95, 1.7, g, 0, 14)
		pair("Body", 1.35, 0.3, -1.55, 1.05, 0.56, 0.75, d)
		pair("Body", 1.6, 2.35, 0.1, 0.75, 1.3, 0.85, g, -20, 0, 14)
		pair("Body", 1.5, 1.5, -0.75, 0.62, 0.6, 1.1, g, 0, 16)
		pair("Fin", 1.35, 1.42, -1.38, 0.66, 0.4, 0.4, d)
		chunk(0, 4.25, -0.1, 2.7, 2.1, 2.2, g)
		box("Body", 0, 5.4, 0.1, 1.7, 0.42, 1.5, g)
		-- closed eyes that still glow
		pair("Eye", 0.72, 4.45, -1.22, 0.85, 0.5, 0.14, d)
		pair("Glow", 0.72, 4.32, -1.28, 0.7, 0.16, 0.12, LIME)
		pair("Body", 0.72, 4.62, -1.27, 0.95, 0.3, 0.2, l, 0, 0, -8)
		pair("Eye", 1.02, 3.98, -1.23, 0.36, 0.2, 0.1, PINK)
		box("Glow", 0, 5.0, -1.24, 0.4, 0.4, 0.14, LIME, 0, 0, 45)
		-- beard of tentacles
		for i = -2, 2 do
			local long = 2 - math.abs(i)
			box("Fin", i * 0.42, 3.4 - long * 0.12, -1.25, 0.38, 1.0 + long * 0.24, 0.42, if i % 2 == 0 then l else g)
			box("Fin", i * 0.5, 2.72 - long * 0.24, -1.42, 0.32, 0.42, 0.5, if i % 2 == 0 then g else l)
		end
		-- horns and wings
		pair("Fin", 1.1, 5.4, 0.1, 0.36, 0.8, 0.4, d, 18, 0, -18)
		pair("Glow", 1.26, 5.85, 0.25, 0.24, 0.36, 0.26, LIME, 18, 0, -18)
		batWings(0.9, 3.0, 1.35, 1.35, d, "#2F9E49", l)
		for i = 0, 2 do
			box("Glow", (i - 1) * 0.5, 1.6 - (i % 2) * 0.3, -0.84, 0.26, 0.26, 0.1, LIME, 0, 0, 45)
		end
	end

	return MODELS
end
