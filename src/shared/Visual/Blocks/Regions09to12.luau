--!strict
-- Block models of the animals of these ocean regions (Config/Eggs order). Kit: Blocks/Kit.

type Point = { number }

return function(k: any): { [string]: () -> () }
	local box = k.box
	local pair = k.pair
	local chunk = k.chunk
	local face = k.face
	local tail = k.tail
	local fluke = k.fluke
	local sideFins = k.sideFins
	local quad = k.quad
	local WHITE = k.WHITE
	local INK = k.INK
	local GOLD = k.GOLD
	local PINK = k.PINK
	local IVORY = "#FFF1CC"

	local MODELS: { [string]: () -> () } = {}

	-- a box from point a to point b that never rolls: h = its thickness up, d = its thickness sideways
	local function bar(name: string, a: Point, b: Point, h: number, d: number, color: string, extra: number?)
		local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
		local len = math.sqrt(dx * dx + dy * dy + dz * dz)
		local ry = if math.abs(dx) + math.abs(dz) < 1e-6 then 0 else math.deg(math.atan2(-dz, dx))
		box(
			name,
			(a[1] + b[1]) / 2,
			(a[2] + b[2]) / 2,
			(a[3] + b[3]) / 2,
			len + (extra or 0),
			h,
			d,
			color,
			0,
			ry,
			math.deg(math.asin(dy / len))
		)
	end

	-- the same bar on both sides
	local function bars(name: string, a: Point, b: Point, h: number, d: number, color: string, extra: number?)
		bar(name, a, b, h, d, color, extra)
		bar(name, { -a[1], a[2], a[3] }, { -b[1], b[2], b[3] }, h, d, color, extra)
	end

	-- bars along a path, from size s1 at the first point to s2 at the last
	local function chain(name: string, pts: { Point }, s1: number, s2: number, c1: string, c2: string)
		local n = #pts - 1
		for i = 1, n do
			local s = s1 + (s2 - s1) * (if n > 1 then (i - 1) / (n - 1) else 0)
			bar(name, pts[i], pts[i + 1], s, s * 0.96, if i % 2 == 1 then c1 else c2, s * 0.45)
		end
	end

	-- arms round a center: path = { radius, height } from the body out, first arm at `turn` of a step
	local function tentacles(
		n: number,
		turn: number,
		z: number,
		path: { Point },
		s1: number,
		s2: number,
		c: string,
		c2: string
	)
		for i = 0, n - 1 do
			local a = (i + turn) / n * math.pi * 2
			local pts: { Point } = {}
			for _, p in path do
				table.insert(pts, { math.cos(a) * p[1], p[2], z + math.sin(a) * p[1] })
			end
			chain("Fin", pts, s1, s2, c, c2)
		end
	end

	-- bright eyes for dark faces
	local function litEyes(x: number, y: number, z: number, s: number, color: string, brow: string?)
		face(x, y, z, { eye = s, color = color, cheek = false, brow = brow })
		pair("Eye", x, y - s * 0.12, z - 0.045, s * 0.44, s * 0.78, 0.08, INK)
	end

	-- dark sockets with a glowing pupil, nose hole
	local function sockets(x: number, y: number, z: number, s: number, glow: string)
		pair("Eye", x, y, z, s, s * 1.1, 0.14, "#22221E")
		pair("Glow", x, y, z - 0.06, s * 0.5, s * 0.55, 0.12, glow)
		box("Eye", 0, y - s * 0.95, z, s * 0.42, s * 0.42, 0.12, "#22221E")
	end

	-- raised wings: two bones a side and three hanging skins
	local function wings(
		x: number,
		y: number,
		z: number,
		s: number,
		bone: string,
		skin: string,
		skin2: string,
		glow: boolean?
	)
		local n = if glow then "Glow" else "Fin"
		bars("Fin", { x, y, z }, { x + 1.05 * s, y + 1.15 * s, z + 0.3 * s }, 0.26, 0.28, bone, 0.1)
		bars(
			"Fin",
			{ x + 1.05 * s, y + 1.15 * s, z + 0.3 * s },
			{ x + 2.2 * s, y + 0.75 * s, z + 0.85 * s },
			0.22,
			0.24,
			bone,
			0.1
		)
		for i = 0, 2 do
			local top = ({ 0.6, 1.02, 0.86 })[i + 1]
			local h = ({ 1.15, 1.35, 0.95 })[i + 1] * s
			pair(
				n,
				x + (0.42 + i * 0.66) * s,
				y + top * s - h / 2,
				z + (0.2 + i * 0.2) * s,
				0.76 * s,
				h,
				0.18,
				if i % 2 == 0 then skin else skin2,
				0,
				-26
			)
		end
	end

	-- one dog head turned by ry (Cerberus, Scylla)
	local function dogHead(
		x: number,
		y: number,
		z: number,
		s: number,
		ry: number,
		c: string,
		muzzle: string,
		eye: string,
		ear: string,
		collar: string?
	)
		local cos, sin = math.cos(math.rad(ry)), math.sin(math.rad(ry))
		local function at(
			name: string,
			dx: number,
			dy: number,
			dz: number,
			w: number,
			h: number,
			l: number,
			color: string,
			rz: number?
		)
			box(
				name,
				x + (dx * cos + dz * sin) * s,
				y + dy * s,
				z + (dz * cos - dx * sin) * s,
				w * s,
				h * s,
				l * s,
				color,
				0,
				ry,
				rz
			)
		end
		at("Body", 0, 0, 0, 1.2, 1.1, 1.1, c)
		at("Body", 0, -0.22, -0.75, 0.74, 0.5, 0.56, muzzle)
		at("Eye", 0, -0.06, -1.04, 0.34, 0.24, 0.14, INK)
		if collar then
			at("Fin", 0, -0.62, 0.12, 1.0, 0.26, 1.0, collar)
		end
		for _, sx in { -1, 1 } do
			at("Glow", sx * 0.34, 0.2, -0.56, 0.32, 0.36, 0.12, eye)
			if collar then
				at("Eye", sx * 0.34 - 0.06, 0.28, -0.61, 0.13, 0.14, 0.1, WHITE)
			end
			at("Body", sx * 0.42, 0.76, 0.05, 0.34, 0.6, 0.26, ear, -sx * 10)
		end
	end

	-- 9 Magma Rift
	function MODELS.MagmaNewt()
		local b, c, d, g = "#FF7043", "#FFD180", "#3E2723", "#FFB300"
		chunk(0, 0.95, 0.5, 1.7, 1.1, 2.6, b)
		box("Body", 0, 0.45, 0.4, 1.2, 0.3, 2.1, c)
		chunk(0, 1.25, -1.5, 2.15, 1.3, 1.5, b)
		box("Body", 0, 0.74, -1.6, 1.6, 0.34, 1.36, c)
		face(0.62, 1.4, -2.27, { eye = 0.44, mouth = d })
		-- feathery gills with ember tips
		for i = 0, 2 do
			bars("Fin", { 0.95, 1.1 + i * 0.28, -1.35 }, { 1.65, 0.95 + i * 0.55, -1.2 }, 0.22, 0.28, d)
			pair("Glow", 1.68, 0.95 + i * 0.55, -1.19, 0.3, 0.32, 0.34, g)
		end
		for _, z in { -0.35, 1.45 } do
			bars("Fin", { 0.7, 0.8, z }, { 1.4, 0.35, z - 0.1 }, 0.42, 0.44, b)
			pair("Fin", 1.45, 0.15, z - 0.25, 0.62, 0.3, 0.72, d)
		end
		for i = 0, 2 do
			box(
				"Glow",
				if i % 2 == 0 then 0.28 else -0.28,
				1.5,
				-0.2 + i * 0.6,
				0.6,
				0.12,
				0.2,
				g,
				0,
				if i % 2 == 0 then 30 else -30
			)
		end
		chain("Fin", { { 0, 0.95, 1.7 }, { 0.15, 0.9, 2.4 }, { 0, 0.85, 3.2 } }, 0.8, 0.55, b, c)
		box("Fin", 0.06, 1.05, 2.75, 0.2, 1.4, 1.2, d)
		box("Glow", 0.04, 1.05, 3.4, 0.24, 0.95, 0.4, g)
	end

	function MODELS.CinderHog()
		local d, f = "#2B1C17", "#FF6D00"
		local hy, hz, fz = quad({
			body = "#6B4A3F",
			belly = "#A1705A",
			hoof = d,
			muzzle = "#D08B6E",
			fin = f,
			tip = "#FFAB40",
			w = 1.9,
			h = 1.6,
			l = 2.5,
			leg = 0.55,
			head = 1.75,
		})
		face(0.5, hy + 0.28, fz, { eye = 0.42 })
		pair("Eye", 0.24, hy - 0.32, fz - 0.36, 0.2, 0.26, 0.08, d)
		bars("Eye", { 0.6, hy - 0.62, fz - 0.05 }, { 0.82, hy - 0.05, fz - 0.4 }, 0.22, 0.22, IVORY)
		pair("Body", 0.95, hy + 0.7, hz + 0.1, 0.7, 0.26, 0.55, "#A1705A", 0, 0, -28)
		-- burning mane
		for i = 0, 4 do
			local z = hz + 0.05 + i * 0.6
			local y = if i < 2 then hy + 0.85 - i * 0.1 else 2.25
			box("Glow", 0, y + 0.15, z, 0.36, 0.7 - i * 0.05, 0.42, if i % 2 == 0 then f else "#FFC02E", -22)
		end
		for i = 0, 1 do
			pair("Glow", 0.95, 1.35 + i * 0.3, 0.1 + i * 0.5, 0.08, 0.5, 0.16, f, 35 - i * 70)
		end
	end

	function MODELS.ObsidianEel()
		local b, b2, r, o = "#24242C", "#3A3A46", "#FF3D00", "#FF9100"
		local pts: { Point } = {
			{ 0, 2.4, -1.0 },
			{ -0.15, 1.4, -0.7 },
			{ -0.75, 0.65, 0 },
			{ -0.7, 0.5, 0.85 },
			{ 0.2, 0.48, 1.45 },
			{ 0.95, 0.46, 2.1 },
			{ 0.7, 0.44, 2.95 },
			{ -0.1, 0.5, 3.4 },
		}
		chain("Body", pts, 1.05, 0.55, b, b2)
		-- lava spines over the joints
		for i = 2, #pts - 1 do
			local p = pts[i]
			box(
				"Glow",
				p[1],
				p[2] + (if i == 2 then 0.35 else 0.55),
				p[3] + (if i == 2 then 0.55 else 0),
				0.26,
				0.5,
				0.5,
				if i % 2 == 0 then r else o,
				-24
			)
		end
		box("Glow", -0.4, 0.75, 3.5, 0.7, 0.8, 0.22, r, 0, 20)
		box("Glow", -0.75, 0.95, 3.55, 0.4, 1.2, 0.26, o, 0, 20)
		chunk(0, 3.05, -1.35, 1.7, 1.3, 1.6, b)
		box("Body", 0, 2.52, -1.55, 1.15, 0.36, 1.35, b2)
		litEyes(0.44, 3.2, -2.17, 0.42, o)
		box("Glow", 0, 2.76, -2.17, 1.0, 0.12, 0.12, r)
		pair("Eye", 0.36, 2.6, -2.22, 0.16, 0.28, 0.14, WHITE)
		-- shard crest and fin frills
		for i = -1, 1 do
			box(
				"Glow",
				i * 0.42,
				3.8 - math.abs(i) * 0.1,
				-1.1,
				0.28,
				0.75,
				0.34,
				if i == 0 then r else o,
				-24,
				0,
				-i * 14
			)
		end
		pair("Fin", 1.1, 2.95, -0.95, 0.75, 1.0, 0.18, r, 0, -30)
		pair("Fin", 1.4, 3.1, -0.78, 0.36, 0.7, 0.24, o, 0, -30)
	end

	function MODELS.BlazeRooster()
		local b, y, r, o = "#FF5722", "#FFEB3B", "#B71C1C", "#FFB300"
		chunk(0, 1.85, 0.25, 1.9, 1.8, 2.2, b)
		box("Body", 0, 1.7, -0.78, 1.15, 1.2, 0.34, y)
		box("Fin", 0, 2.62, -0.45, 1.6, 0.42, 1.5, y)
		chunk(0, 3.3, -0.7, 1.55, 1.5, 1.4, b)
		face(0.44, 3.5, -1.42, { eye = 0.42 })
		box("Body", 0, 3.18, -1.68, 0.5, 0.32, 0.62, o)
		box("Body", 0, 2.95, -1.6, 0.38, 0.18, 0.44, "#E08600")
		box("Fin", 0, 2.6, -1.5, 0.34, 0.5, 0.26, r)
		for i = 0, 2 do
			box(
				"Glow",
				0,
				4.2 + (i % 2) * 0.16,
				-1.2 + i * 0.45,
				0.3,
				0.6 + (i % 2) * 0.3,
				0.4,
				if i % 2 == 0 then "#FF2A2A" else o,
				-12
			)
		end
		pair("Fin", 1.06, 1.95, 0.4, 0.3, 1.1, 1.5, r, -16)
		pair("Fin", 1.18, 1.62, 0.95, 0.26, 0.6, 1.1, y, -16)
		pair("Fin", 0.45, 0.65, 0.25, 0.28, 0.9, 0.28, o)
		pair("Fin", 0.45, 0.14, 0, 0.66, 0.28, 0.95, "#E08600")
		-- flame tail fan
		for i = -2, 2 do
			local tipY, tipZ = 4.0 - math.abs(i) * 0.45, 2.35 - math.abs(i) * 0.05
			bar(
				"Fin",
				{ i * 0.16, 2.0, 1.05 },
				{ i * 0.66, tipY - 0.1, tipZ - 0.05 },
				0.34,
				0.44,
				if i % 2 == 0 then r else b
			)
			box("Glow", i * 0.68, tipY, tipZ, 0.42, 0.6, 0.4, if i % 2 == 0 then o else y, 20, 0, -i * 12)
		end
	end

	function MODELS.MagmaGolem()
		local b, c, f, g = "#4E342E", "#775548", "#FF6D00", "#FFD180"
		chunk(0, 2.75, 0, 3.0, 2.2, 1.9, b)
		box("Body", 0, 1.5, 0.02, 1.8, 0.7, 1.3, c)
		box("Glow", 0, 2.6, -0.98, 0.62, 0.62, 0.22, g, 0, 0, 45)
		pair("Glow", 0.75, 3.02, -0.95, 0.85, 0.15, 0.12, f, 0, 0, 34)
		pair("Glow", 0.72, 2.2, -0.95, 0.75, 0.15, 0.12, f, 0, 0, -34)
		pair("Body", 0.62, 0.9, 0.05, 0.85, 0.95, 0.95, b)
		pair("Body", 0.66, 0.26, -0.1, 1.08, 0.52, 1.35, c)
		pair("Body", 1.72, 3.45, 0, 1.2, 1.05, 1.3, c, 0, 0, -12)
		bars("Body", { 1.95, 3.1, 0 }, { 2.2, 2.0, -0.25 }, 0.75, 0.75, b)
		pair("Glow", 2.2, 1.98, -0.25, 0.9, 0.2, 0.9, f)
		pair("Body", 2.22, 1.35, -0.4, 1.2, 1.1, 1.25, c)
		pair("Glow", 2.22, 1.4, -1.03, 0.75, 0.16, 0.12, f, 0, 0, 20)
		chunk(0, 4.1, -0.5, 1.75, 1.3, 1.45, b)
		litEyes(0.44, 4.2, -1.24, 0.42, "#FFC94D", "#2E1F1B")
		box("Glow", 0, 3.72, -1.23, 0.85, 0.16, 0.12, f)
		for i = -1, 1 do
			box(
				"Glow",
				i * 0.42,
				4.95 - math.abs(i) * 0.12,
				-0.45,
				0.34,
				0.75,
				0.4,
				if i == 0 then g else f,
				-10,
				0,
				-i * 14
			)
		end
		-- lava fin down the back
		box("Glow", 0, 3.2, 1.1, 0.28, 1.0, 0.7, f, -24)
		box("Glow", 0, 2.4, 1.1, 0.24, 0.7, 0.5, g, -24)
	end

	function MODELS.FireDrake()
		local b, d, o = "#E04A18", "#3E2723", "#FFAB40"
		local hy, hz, fz = quad({
			body = b,
			belly = "#FFCC80",
			hoof = d,
			fin = d,
			tip = "#FF6A1E",
			w = 1.6,
			h = 1.4,
			l = 2.5,
			neck = 0.6,
			head = 1.5,
		})
		face(0.5, hy + 0.12, fz, { eye = 0.4, cheek = false, brow = d })
		-- long snout, fire between the jaws
		box("Body", 0, hy - 0.22, fz - 0.42, 0.95, 0.46, 1.0, "#F0703A")
		box("Body", 0, hy - 0.62, fz - 0.3, 0.8, 0.2, 0.9, "#FFCC80")
		box("Glow", 0, hy - 0.5, fz - 0.32, 0.66, 0.2, 0.8, "#FFC02E")
		pair("Fin", 0.28, hy + 0.04, fz - 0.76, 0.22, 0.18, 0.26, d)
		pair("Eye", 0.36, hy - 0.48, fz - 0.78, 0.16, 0.22, 0.16, WHITE)
		bars("Fin", { 0.5, hy + 0.5, hz + 0.1 }, { 0.8, hy + 0.85, hz + 0.75 }, 0.34, 0.34, d, 0.1)
		bars("Fin", { 0.8, hy + 0.85, hz + 0.75 }, { 0.85, hy + 1.45, hz + 1.1 }, 0.24, 0.24, d, 0.1)
		pair("Fin", 0.95, hy - 0.05, hz + 0.3, 0.5, 0.7, 0.18, "#FF7A2E", 0, -34)
		wings(0.6, 2.1, 0.1, 1.05, d, o, "#FF7A2E")
		for i = 0, 2 do
			box("Glow", 0, 2.35 - i * 0.05, -0.1 + i * 0.6, 0.26, 0.5, 0.4, "#FFC02E", -24)
		end
		box("Glow", 0, 2.45, 2.75, 0.3, 0.5, 0.4, "#FFC02E", -20)
	end

	function MODELS.PhoenixKoi()
		local b, y, r = "#FF6F00", "#FFEB3B", "#FF1744"
		chunk(0, 2.0, 0, 1.6, 1.8, 2.7, b)
		box("Body", 0, 1.22, -0.1, 1.05, 0.4, 2.1, y)
		box("Body", 0, 2.05, 0.55, 1.65, 1.6, 0.5, "#FFF3D6")
		box("Body", 0.3, 2.86, -0.2, 0.6, 0.16, 0.7, "#FFF3D6")
		face(0.44, 2.22, -1.37, { eye = 0.42 })
		box("Body", 0, 1.9, -1.55, 0.42, 0.3, 0.5, "#FFC107")
		box("Body", 0, 2.88, -0.95, 0.8, 0.14, 0.7, r)
		-- crest of fire
		for i = 0, 2 do
			box(
				"Glow",
				0,
				3.05 + i * 0.04,
				-0.8 + i * 0.45,
				0.28,
				0.9 - i * 0.1,
				0.36,
				({ r, "#FFB300", y })[i + 1],
				-34
			)
		end
		-- wings of flame
		bars("Fin", { 0.7, 2.3, -0.1 }, { 2.45, 3.5, 0.35 }, 0.48, 0.42, "#E0143A")
		for i = 0, 3 do
			pair(
				"Glow",
				1.0 + i * 0.5,
				1.95 + i * 0.36,
				0.28 + i * 0.13,
				0.5,
				1.35 + (i % 2) * 0.35 - i * 0.12,
				0.3,
				({ "#FF9100", y, "#FF5A1F", y })[i + 1],
				0,
				-14
			)
		end
		-- three trailing streamers
		for i = -1, 1 do
			chain("Fin", {
				{ i * 0.2, 1.95, 1.2 },
				{ i * 0.65, 2.35 + (1 - math.abs(i)) * 0.4, 1.95 },
				{ i * 1.3, 2.3 + (1 - math.abs(i)) * 1.2, 2.7 },
			}, 0.5, 0.4, r, b)
			box("Glow", i * 1.5, 2.25 + (1 - math.abs(i)) * 1.5, 2.95, 0.46, 0.5, 0.6, y, 0, i * 24)
		end
		bars("Fin", { 0.5, 1.3, -0.3 }, { 1.0, 0.7, 0.2 }, 0.4, 0.18, r)
	end

	function MODELS.MoltenIfrit()
		local b, d, y, o = "#FF3D00", "#262229", "#FFFF8D", "#FFAB40"
		-- a genie tail of cooling lava
		chain("Glow", {
			{ 0, 2.0, 0.1 },
			{ 0.3, 1.35, 0.2 },
			{ -0.25, 0.85, 0.4 },
			{ 0.35, 0.45, 0.8 },
			{ 0.9, 0.35, 1.5 },
		}, 1.25, 0.45, "#FF6A1E", "#FF9A2E")
		box("Glow", 1.0, 0.5, 1.65, 0.5, 0.7, 0.24, y, 0, 35)
		box("Fin", 0, 2.15, 0.05, 1.75, 0.42, 1.3, d)
		box("Glow", 0, 2.16, -0.64, 0.5, 0.36, 0.14, y)
		chunk(0, 3.0, 0, 2.3, 1.6, 1.5, b)
		box("Glow", 0, 2.95, -0.76, 0.2, 0.9, 0.1, o)
		pair("Glow", 0.42, 3.2, -0.76, 0.6, 0.14, 0.1, o, 0, 0, 20)
		pair("Glow", 0.38, 2.75, -0.76, 0.5, 0.14, 0.1, o, 0, 0, -20)
		pair("Fin", 1.4, 3.55, 0, 0.95, 0.75, 1.05, d, 0, 0, -14)
		-- flexed arms with fire in both hands
		bars("Body", { 1.45, 3.3, 0 }, { 2.2, 2.7, -0.2 }, 0.62, 0.62, b, 0.3)
		bars("Body", { 2.2, 2.7, -0.2 }, { 2.35, 3.5, -0.6 }, 0.58, 0.58, b, 0.2)
		pair("Fin", 2.34, 3.45, -0.58, 0.74, 0.28, 0.74, GOLD)
		pair("Body", 2.38, 3.85, -0.7, 0.7, 0.55, 0.7, b)
		pair("Glow", 2.38, 4.35, -0.7, 0.55, 0.55, 0.5, o, 0, 30)
		pair("Glow", 2.38, 4.8, -0.7, 0.3, 0.5, 0.3, y, 0, 30)
		chunk(0, 4.3, -0.35, 1.7, 1.4, 1.4, "#FF5A1F")
		face(0.44, 4.45, -1.07, { eye = 0.42, cheek = false, brow = d })
		box("Eye", 0, 3.95, -1.07, 0.8, 0.24, 0.12, d)
		pair("Eye", 0.24, 4.0, -1.12, 0.14, 0.18, 0.1, WHITE)
		bars("Fin", { 0.6, 4.75, -0.3 }, { 1.15, 5.15, -0.4 }, 0.34, 0.34, d, 0.1)
		bars("Fin", { 1.15, 5.15, -0.4 }, { 1.1, 5.75, -0.5 }, 0.26, 0.26, d, 0.1)
		for i = -1, 1 do
			box(
				"Glow",
				i * 0.4,
				5.3 - math.abs(i) * 0.12,
				-0.3,
				0.38,
				0.85 - math.abs(i) * 0.2,
				0.5,
				if i == 0 then y else o,
				0,
				0,
				-i * 12
			)
		end
	end

	-- 10 Glacier Depths
	function MODELS.PenguinFish()
		local b, o = "#37474F", "#FFA000"
		chunk(0, 1.62, 0.1, 2.15, 2.56, 1.9, b)
		box("Body", 0, 1.5, -0.82, 1.45, 1.75, 0.3, WHITE)
		chunk(0, 3.2, -0.1, 1.9, 1.5, 1.6, b)
		box("Body", 0, 3.1, -0.9, 1.4, 0.92, 0.14, WHITE)
		face(0.42, 3.22, -0.98, { eye = 0.42 })
		box("Body", 0, 2.95, -1.2, 0.56, 0.3, 0.56, o)
		box("Fin", 0, 4.05, -0.15, 0.26, 0.42, 0.8, o, -16)
		pair("Fin", 1.24, 1.85, 0.1, 0.28, 1.5, 0.85, b, 0, 0, 20)
		pair("Fin", 1.52, 1.1, 0.1, 0.36, 0.34, 0.7, "#5C7480", 0, 0, 20)
		pair("Fin", 0.55, 0.2, -0.5, 0.82, 0.4, 1.05, o)
		box("Fin", 0, 2.2, 1.2, 0.26, 1.0, 0.7, o, -20)
		tail(0.95, 1.2, 0.95, o, "#FFD180", b)
	end

	function MODELS.Snowpup()
		local b, i1, g = "#F4FAFF", "#B3E5FC", "#90A4AE"
		-- sitting puppy
		chunk(0, 1.3, 0.45, 1.8, 1.7, 1.8, b)
		box("Body", 0, 1.45, -0.5, 1.15, 0.9, 0.42, WHITE)
		pair("Body", 0.42, 0.6, -0.5, 0.52, 0.95, 0.54, b)
		pair("Fin", 0.42, 0.16, -0.65, 0.6, 0.32, 0.74, i1)
		pair("Body", 0.92, 0.65, 0.75, 0.62, 1.0, 1.15, b)
		pair("Fin", 0.98, 0.15, 0.2, 0.58, 0.3, 0.86, i1)
		chunk(0, 2.95, -0.45, 2.3, 1.85, 1.8, b)
		box("Body", 0, 2.5, -1.48, 1.0, 0.6, 0.44, WHITE)
		box("Eye", 0, 2.72, -1.74, 0.42, 0.28, 0.16, INK)
		box("Eye", 0, 2.16, -1.6, 0.36, 0.4, 0.14, "#FF7E97")
		box("Body", 0.6, 3.12, -1.36, 0.72, 0.86, 0.08, i1)
		face(0.6, 3.1, -1.41, { eye = 0.48 })
		pair("Body", 1.22, 3.05, -0.3, 0.36, 1.2, 0.85, g, 0, 0, 9)
		-- a little heap of snow on the head
		box("Fin", 0, 3.95, -0.4, 1.0, 0.26, 0.9, WHITE)
		box("Fin", 0.1, 4.15, -0.35, 0.55, 0.3, 0.5, i1, 0, 20)
		tail(1.0, 1.6, 1, i1, WHITE, b)
	end

	function MODELS.IceNarwhal()
		local b, f = "#A6DDF7", "#4FC3F7"
		chunk(0, 1.65, 0.3, 2.9, 2.4, 3.4, b)
		box("Body", 0, 0.62, 0.1, 2.1, 0.46, 2.8, WHITE)
		face(0.85, 1.7, -1.42, { eye = 0.5, mouth = "#1C6FA8" })
		-- twisted ice tusk
		for i = 0, 5 do
			local size = 0.66 - i * 0.09
			box(
				"Glow",
				0,
				2.6 + i * 0.32,
				-1.2 - i * 0.32,
				size,
				size,
				0.56,
				if i % 2 == 0 then "#E8FBFF" else "#5CD6FF",
				45,
				0,
				i * 30
			)
		end
		sideFins(1.35, 0.95, -0.2, 1.4, f, WHITE)
		-- raised fluke
		bar("Body", { 0, 1.7, 1.8 }, { 0, 2.3, 2.6 }, 0.95, 1.1, b)
		fluke(2.5, 2.7, 1.2, f, WHITE)
		for i = 0, 2 do
			box("Glow", (i - 1) * 0.12, 3.0 - i * 0.12, 0.1 + i * 0.55, 0.34, 0.8 - i * 0.14, 0.34, "#C6F4FF", -18, 45)
		end
		for _, p in { { 0.6, -0.55 }, { -0.7, -0.2 }, { 0.72, 1.0 } } do
			box("Body", p[1], 2.84, p[2], 0.42, 0.12, 0.42, f)
		end
	end

	function MODELS.Yetifin()
		local w, s, f, h = "#F7FCFF", "#CDEBFA", "#81D4FA", "#546E7A"
		-- a fish tail under the fur
		chain("Body", { { 0, 1.4, 0.2 }, { 0, 0.65, 0.5 }, { 0, 0.5, 1.4 }, { 0, 0.85, 2.0 } }, 1.2, 0.7, f, "#5DBCEB")
		tail(1.1, 2.3, 1.1, "#4AB3E8", w, f)
		chunk(0, 2.35, 0, 2.7, 2.2, 1.9, w)
		for i = -1, 1 do
			box("Body", i * 0.75, 1.3 - (1 - math.abs(i)) * 0.12, -0.45, 0.66, 0.7, 0.7, s)
		end
		pair("Body", 0.42, 2.45, -0.95, 0.7, 0.5, 0.14, s)
		chunk(0, 3.75, -0.25, 2.2, 1.6, 1.7, w)
		box("Body", 0, 3.65, -1.1, 1.55, 0.98, 0.2, f)
		face(0.44, 3.8, -1.21, { eye = 0.42 })
		box("Eye", 0, 3.32, -1.2, 0.76, 0.18, 0.14, h)
		pair("Eye", 0.26, 3.44, -1.25, 0.16, 0.24, 0.12, WHITE)
		box("Body", 0, 4.6, -0.5, 0.9, 0.4, 0.8, w, 0, 20)
		bars("Fin", { 0.8, 4.3, -0.2 }, { 1.4, 4.65, -0.25 }, 0.36, 0.36, h, 0.1)
		bars("Fin", { 1.4, 4.65, -0.25 }, { 1.45, 5.15, -0.3 }, 0.28, 0.28, h, 0.1)
		-- one arm up, one arm down
		bar("Body", { 1.25, 2.9, 0 }, { 2.1, 3.6, -0.3 }, 0.9, 0.9, w, 0.4)
		box("Body", 2.4, 4.15, -0.45, 1.0, 0.95, 0.9, f)
		bar("Body", { -1.25, 2.9, 0 }, { -2.0, 1.9, -0.3 }, 0.9, 0.9, w, 0.4)
		box("Body", -2.15, 1.35, -0.45, 1.0, 0.95, 0.95, f)
	end

	function MODELS.FrostWolf()
		local b, f, d = "#D3EAFB", "#4FC3F7", "#1565C0"
		local hy, hz, fz = quad({
			body = b,
			belly = WHITE,
			hoof = d,
			muzzle = WHITE,
			fin = f,
			tip = d,
			w = 1.35,
			h = 1.4,
			l = 2.7,
			leg = 1.15,
			head = 1.45,
			neck = 0.45,
		})
		face(0.42, hy + 0.13, fz, { eye = 0.38, cheek = false, brow = d })
		box("Body", 0, hy - 0.33, fz - 0.5, 0.7, 0.42, 0.5, WHITE)
		box("Eye", 0, hy - 0.14, fz - 0.76, 0.34, 0.26, 0.16, INK)
		pair("Eye", 0.24, hy - 0.56, fz - 0.6, 0.12, 0.2, 0.14, "#E8FBFF")
		pair("Body", 0.48, hy + 0.95, hz + 0.15, 0.42, 0.85, 0.3, b, 0, 0, -6)
		pair("Fin", 0.48, hy + 0.9, hz - 0.02, 0.22, 0.5, 0.1, d, 0, 0, -6)
		-- a mane of icicles
		for i = 0, 2 do
			bars(
				"Glow",
				{ 0.45, hy - 0.45 + i * 0.4, hz + 0.6 },
				{ 1.15 - i * 0.2, hy - 0.6 + i * 0.8, hz + 1.1 },
				0.34,
				0.36,
				if i % 2 == 0 then f else "#BDF3FF"
			)
		end
		box("Glow", 0, hy + 0.95, hz + 0.75, 0.34, 0.95, 0.36, "#BDF3FF", 30)
		for i = 0, 2 do
			box(
				"Glow",
				0,
				2.75 - i * 0.06,
				0.2 + i * 0.5,
				0.3,
				0.75 - i * 0.12,
				0.32,
				if i % 2 == 0 then f else "#BDF3FF",
				24
			)
		end
	end

	function MODELS.IceWyvern()
		local b, w, d = "#81D4FA", "#EAF9FF", "#01579B"
		-- two legs and wings for arms
		chunk(0, 2.0, 0.3, 1.7, 1.7, 2.1, b)
		box("Body", 0, 1.85, -0.68, 1.1, 1.3, 0.34, w)
		pair("Body", 0.7, 0.95, 0.5, 0.65, 1.3, 0.85, b)
		pair("Fin", 0.72, 0.17, 0.15, 0.72, 0.34, 1.15, d)
		bar("Body", { 0, 2.4, -0.35 }, { 0, 3.5, -0.9 }, 0.85, 0.9, b, 0.4)
		chunk(0, 3.95, -1.15, 1.6, 1.3, 1.4, b)
		box("Body", 0, 3.72, -2.25, 0.95, 0.46, 1.0, "#A8E4FF")
		box("Body", 0, 3.38, -2.1, 0.8, 0.24, 0.9, w)
		pair("Fin", 0.28, 3.98, -2.55, 0.22, 0.18, 0.28, d)
		pair("Eye", 0.36, 3.46, -2.6, 0.14, 0.24, 0.16, WHITE)
		face(0.5, 4.2, -1.87, { eye = 0.4, cheek = false })
		bars("Glow", { 0.5, 4.4, -0.95 }, { 0.95, 4.95, 0.2 }, 0.36, 0.36, "#C6F4FF")
		for i = 0, 2 do
			box("Glow", 0, 4.7 - i * 0.75, -0.75 + i * 0.35, 0.26, 0.55, 0.45, "#C6F4FF", -30)
		end
		wings(0.7, 2.5, 0.1, 1.3, d, w, "#B3E9FF")
		chain("Fin", { { 0, 1.7, 1.2 }, { 0, 1.3, 1.9 }, { 0, 1.1, 2.6 }, { 0, 1.35, 3.2 } }, 0.85, 0.5, b, "#9ADFFC")
		box("Glow", 0, 1.55, 3.55, 0.3, 0.8, 0.8, "#C6F4FF", 45)
		for i = 0, 1 do
			box("Fin", 0, 2.0 - i * 0.35, 1.5 + i * 0.7, 0.24, 0.5, 0.42, d, -24)
		end
	end

	function MODELS.FrostSerpent()
		local b, b2, f, d = "#E1F5FE", "#B8E4F8", "#00B0FF", "#01579B"
		local pts: { Point } = {
			{ 0, 2.4, -1.35 },
			{ 0, 1.2, -1.1 },
			{ 0.1, 0.55, -0.4 },
			{ 0.25, 1.1, 0.35 },
			{ 0.2, 1.95, 1.0 },
			{ 0.05, 1.5, 1.75 },
			{ -0.15, 0.6, 2.2 },
			{ -0.2, 0.7, 2.8 },
			{ 0, 1.5, 3.2 },
		}
		chain("Body", pts, 1.1, 0.6, b, b2)
		for _, at in { { 0.25, 1.75, 0.05 }, { 0.22, 2.65, 0.95 }, { 0.08, 2.25, 1.75 }, { -0.2, 1.2, 2.6 } } do
			box("Glow", at[1], at[2], at[3], 0.28, 0.65, 0.65, f, 45)
		end
		pair("Glow", 0.5, 1.85, 3.4, 0.95, 0.24, 0.7, f, 0, -30, 20)
		pair("Fin", 0.95, 2.05, 3.65, 0.4, 0.34, 0.6, d, 0, -30, 20)
		-- dragon head with frills
		chunk(0, 3.2, -1.75, 1.8, 1.4, 1.7, b)
		box("Body", 0, 2.94, -2.95, 1.1, 0.44, 1.0, "#CDEBFA")
		box("Body", 0, 2.6, -2.8, 0.92, 0.24, 0.95, b2)
		pair("Fin", 0.32, 3.2, -3.25, 0.24, 0.18, 0.28, d)
		pair("Eye", 0.42, 2.68, -3.3, 0.16, 0.26, 0.16, WHITE)
		face(0.56, 3.3, -2.62, { eye = 0.42, cheek = false, brow = f })
		pair("Glow", 1.2, 3.35, -1.35, 0.8, 1.2, 0.18, f, 0, -30)
		pair("Fin", 1.62, 3.5, -1.12, 0.36, 0.85, 0.26, d, 0, -30)
		bars("Fin", { 0.45, 3.75, -1.6 }, { 0.75, 4.5, -0.9 }, 0.32, 0.32, d)
		for i = 0, 2 do
			box("Glow", 0, 4.05 - i * 0.55, -1.6 + i * 0.45 + (if i == 2 then 0.05 else 0), 0.26, 0.7, 0.5, f, -30)
		end
		-- ice dots along the neck
		for i = 0, 1 do
			box("Glow", 0, 1.45 + i * 0.6, -1.72 - i * 0.14, 0.34, 0.3, 0.12, f)
		end
		bars("Fin", { 0.5, 2.9, -3.2 }, { 1.2, 2.45, -2.9 }, 0.14, 0.14, f)
	end

	function MODELS.Ymir()
		local b, b2, d, g = "#8FD3F2", "#B3E5FC", "#0D47A1", "#7DF0FF"
		-- tail
		chain(
			"Body",
			{ { 0, 2.0, 0.1 }, { 0, 0.95, 0.3 }, { 0.2, 0.6, 1.3 }, { 0, 0.75, 2.2 } },
			1.7,
			0.9,
			b,
			"#5FB4E0"
		)
		fluke(0.95, 2.7, 1.3, d, g)
		chunk(0, 3.1, 0, 3.2, 2.3, 2.0, b)
		box("Fin", 0, 1.95, 0, 2.1, 0.44, 1.7, d)
		pair("Body", 1.8, 3.8, 0, 1.3, 1.1, 1.4, b2, 0, 0, -12)
		pair("Glow", 1.75, 4.6, 0.1, 0.42, 0.9, 0.42, g, 0, 45, -16)
		pair("Glow", 2.25, 4.35, 0.1, 0.32, 0.6, 0.32, "#D8FBFF", 0, 45, -30)
		-- right arm holds an ice maul
		bars("Body", { 2.0, 3.5, 0 }, { 2.4, 2.4, -0.4 }, 0.85, 0.85, b, 0.2)
		pair("Fin", 2.4, 2.32, -0.42, 1.0, 0.3, 1.0, d)
		pair("Body", 2.45, 1.8, -0.55, 1.15, 0.95, 1.15, b2)
		bar("Fin", { 2.45, 1.1, -0.65 }, { 2.45, 3.9, -1.5 }, 0.3, 0.32, "#6B4A3F")
		box("Glow", 2.45, 4.1, -1.55, 1.1, 0.95, 1.5, g, 17)
		box("Glow", 2.45, 4.1, -1.55, 0.8, 1.2, 1.2, "#D8FBFF", 17)
		chunk(0, 4.75, -0.35, 2.1, 1.7, 1.7, b2)
		face(0.52, 4.95, -1.22, { eye = 0.44, cheek = false, brow = WHITE })
		box("Body", 0, 4.6, -1.32, 0.42, 0.4, 0.34, b)
		-- stepped beard, hair
		box("Fin", 0, 4.2, -1.2, 1.8, 0.55, 0.5, WHITE)
		box("Fin", 0, 3.72, -1.24, 1.35, 0.55, 0.46, "#E3F4FC")
		box("Fin", 0, 3.25, -1.2, 0.85, 0.55, 0.42, WHITE)
		box("Fin", 0, 2.85, -1.16, 0.42, 0.42, 0.38, g)
		pair("Fin", 1.02, 4.65, -0.3, 0.3, 1.3, 1.3, WHITE)
		-- ice crown
		box("Fin", 0, 5.6, -0.35, 1.75, 0.28, 1.5, d)
		for i = -2, 2 do
			local a = math.abs(i)
			box(
				"Glow",
				i * 0.38,
				6.1 - a * 0.12,
				-0.75 + a * 0.12,
				0.3,
				0.95 - a * 0.22,
				0.32,
				if a == 1 then "#D8FBFF" else g,
				0,
				0,
				-i * 7
			)
		end
	end

	-- 11 Lost Atlantis
	function MODELS.HippocampusFoal()
		local b, b2, d, w = "#4DD0E1", "#2FB4C8", "#00838F", "#E8FBFF"
		chunk(0, 1.75, 0, 1.5, 1.5, 1.8, b)
		box("Body", 0, 1.6, -0.86, 0.95, 1.0, 0.24, w)
		pair("Fin", 0.42, 0.75, -0.5, 0.46, 1.1, 0.46, b)
		pair("Fin", 0.42, 0.18, -0.53, 0.54, 0.36, 0.58, d)
		-- horse in front, curled fish tail behind
		chain("Body", {
			{ 0, 1.6, 0.6 },
			{ 0, 0.95, 1.25 },
			{ 0, 0.62, 1.95 },
			{ 0, 1.1, 2.5 },
			{ 0, 1.95, 2.5 },
		}, 1.15, 0.5, b, b2)
		box("Fin", 0, 2.6, 2.3, 0.24, 1.1, 0.7, d, -28)
		box("Fin", 0, 2.5, 2.85, 0.3, 1.0, 0.7, w, 32)
		box("Body", 0, 2.65, -0.62, 0.85, 1.3, 0.85, b, -20)
		chunk(0, 3.45, -1.1, 1.5, 1.35, 1.4, b)
		box("Body", 0, 3.06, -2.15, 0.82, 0.62, 1.0, w)
		pair("Eye", 0.42, 3.14, -2.42, 0.08, 0.18, 0.2, d)
		box("Fin", 0, 3.95, -1.86, 0.4, 0.5, 0.26, d)
		face(0.46, 3.65, -1.82, { eye = 0.42 })
		pair("Body", 0.45, 4.35, -0.95, 0.32, 0.6, 0.26, b, 0, 0, -8)
		-- fin mane
		for i = 0, 4 do
			box(
				"Fin",
				0,
				4.3 - i * 0.48,
				-1.05 + i * 0.32 + (if i > 0 then 0.3 else 0),
				0.3,
				0.7,
				0.55,
				if i % 2 == 0 then d else "#7FE6F2",
				-32
			)
		end
		pair("Fin", 0.95, 1.7, 0.5, 0.7, 0.2, 0.85, d, 0, -30, -20)
		for i = -1, 1 do
			box("Glow", i * 0.32, 2.3 - (1 - math.abs(i)) * 0.14, -1.0, 0.24, 0.24, 0.24, "#FFFFFF")
		end
	end

	function MODELS.AmphoraOctopus()
		local b, c, d = "#FF8A65", "#FFF3E0", "#BF360C"
		-- the vase
		box("Body", 0, 0.2, 0, 1.4, 0.4, 1.4, d)
		chunk(0, 1.35, 0, 2.5, 2.0, 2.5, c)
		box("Fin", 0, 1.4, 0, 2.56, 0.5, 2.2, d)
		box("Fin", 0, 1.4, 0, 2.1, 0.5, 2.56, d)
		for i = -1, 1 do
			box("Eye", i * 0.6, 1.4, -1.29, 0.34, 0.24, 0.1, GOLD)
			pair("Eye", 1.29, 1.4, i * 0.6, 0.1, 0.24, 0.34, GOLD)
		end
		box("Body", 0, 2.42, 0, 1.5, 0.5, 1.5, c)
		box("Fin", 0, 2.72, 0, 2.0, 0.28, 2.0, d)
		bars("Fin", { 0.7, 2.45, 0 }, { 1.75, 2.35, 0 }, 0.3, 0.32, d, 0.1)
		bars("Fin", { 1.75, 2.4, 0 }, { 1.3, 1.75, 0 }, 0.28, 0.3, d, 0.1)
		-- the octopus looking out of it
		chunk(0, 4.0, 0.05, 2.3, 2.3, 2.1, b)
		pair("Eye", 0.62, 4.68, -1.01, 0.3, 0.24, 0.08, "#FFB59B")
		face(0.54, 4.05, -1.02, { eye = 0.52, mouth = d })
		tentacles(4, 0.5, 0, { { 0.9, 3.05 }, { 1.7, 2.95 }, { 1.95, 2.15 }, { 2.35, 1.85 } }, 0.5, 0.36, b, "#F2734B")
	end

	function MODELS.SirenBird()
		local b, w, r, g = "#F8BBD0", "#FFF1F5", "#AD1457", "#FFD54F"
		chunk(0, 1.75, 0.3, 1.7, 1.7, 2.0, b)
		box("Body", 0, 1.7, -0.68, 1.1, 1.2, 0.3, w)
		chunk(0, 3.1, -0.4, 1.7, 1.45, 1.45, b)
		face(0.46, 3.25, -1.14, { eye = 0.42 })
		box("Body", 0, 2.95, -1.35, 0.4, 0.28, 0.5, g)
		-- long hair and plumes
		pair("Fin", 0.92, 2.75, -0.15, 0.3, 1.7, 0.75, r)
		box("Fin", 0, 3.88, -0.35, 1.5, 0.3, 1.3, r)
		for i = -1, 1 do
			box("Fin", i * 0.32, 4.35, -0.2, 0.26, 0.85, 0.36, if i == 0 then r else "#D81B60", -24, 0, -i * 16)
			box("Glow", i * 0.44, 4.74 - math.abs(i) * 0.02, -0.02, 0.32, 0.32, 0.32, g)
		end
		-- open wings
		bars("Fin", { 0.8, 2.1, 0.3 }, { 2.1, 2.9, 0.6 }, 0.36, 0.38, b, 0.2)
		for i = 0, 2 do
			pair(
				"Fin",
				1.2 + i * 0.48,
				1.85 + i * 0.3,
				0.5 + i * 0.14,
				0.52,
				1.15 - i * 0.16,
				0.24,
				({ w, r, g })[i + 1],
				0,
				-14
			)
		end
		pair("Fin", 0.42, 0.65, 0.3, 0.24, 0.8, 0.24, g)
		pair("Fin", 0.42, 0.13, 0.08, 0.56, 0.26, 0.8, g)
		-- the lyre
		box("Fin", 0, 1.0, -0.95, 0.85, 0.26, 0.3, "#E0A100")
		pair("Fin", 0.5, 1.5, -0.95, 0.2, 1.0, 0.24, g, 0, 0, -10)
		box("Fin", 0, 1.98, -0.95, 1.35, 0.18, 0.27, "#E0A100")
		for i = -1, 1 do
			box("Glow", i * 0.22, 1.5, -0.95, 0.09, 0.9, 0.12, "#8CF3FF")
		end
		tail(1.6, 1.5, 0.95, r, g, b)
	end

	function MODELS.CyclopsFish()
		local b, d, c = "#8BC34A", "#33691E", "#F1F8D8"
		chunk(0, 1.8, 0, 2.6, 2.7, 2.7, b)
		box("Body", 0, 0.62, 0.05, 1.7, 0.4, 2.0, c)
		-- the one eye
		box("Eye", 0, 2.25, -1.36, 1.45, 1.4, 0.2, WHITE)
		box("Eye", 0, 2.2, -1.46, 0.98, 1.05, 0.12, "#FFB300")
		box("Eye", 0, 2.2, -1.52, 0.58, 0.8, 0.1, INK)
		box("Eye", -0.18, 2.5, -1.57, 0.3, 0.3, 0.08, WHITE)
		box("Fin", 0, 3.02, -1.38, 1.7, 0.32, 0.42, d, 0, 0, 5)
		-- big lips and two teeth
		box("Eye", 0, 1.3, -1.45, 1.35, 0.26, 0.34, "#E8736B")
		box("Eye", 0, 0.96, -1.4, 1.2, 0.26, 0.34, "#C9554F")
		pair("Eye", 0.36, 1.2, -1.6, 0.22, 0.3, 0.14, WHITE)
		pair("Eye", 0.92, 1.5, -1.37, 0.32, 0.2, 0.1, PINK)
		-- horn, spiny back fin
		box("Fin", 0, 3.35, -0.85, 0.5, 0.5, 0.5, IVORY, -14)
		box("Fin", 0, 3.75, -0.92, 0.3, 0.5, 0.3, IVORY, 14)
		for i = 0, 2 do
			box(
				"Fin",
				0,
				3.25 - i * 0.18,
				0.05 + i * 0.5,
				0.26,
				0.8 - i * 0.1,
				0.42,
				if i % 2 == 0 then d else "#5B9A2B",
				-26
			)
		end
		-- gold torc
		box("Fin", 0, 1.8, 0.35, 2.66, 2.0, 0.26, "#FFD54F")
		box("Fin", 0, 1.8, 0.35, 2.14, 2.76, 0.28, "#FFD54F")
		for i = 0, 2 do
			pair("Glow", 1.31, 2.35 - i * 0.45, -0.75 + (i % 2) * 0.35, 0.1, 0.26, 0.26, "#D8FF6B")
		end
		sideFins(1.25, 1.1, 0, 1.3, d, "#B6E37A")
		tail(1.7, 1.55, 1.3, d, "#B6E37A", b)
	end

	function MODELS.MinotaurShark()
		local b, c, s, g = "#6D4C41", "#B89A8C", "#546E7A", "#FFD54F"
		pair("Fin", 0.62, 1.05, 0.1, 0.82, 1.3, 0.88, b)
		pair("Fin", 0.62, 0.24, -0.02, 0.92, 0.48, 1.18, "#2B1C17")
		box("Fin", 0, 1.85, 0.05, 1.95, 0.46, 1.5, g)
		box("Fin", 0, 1.5, -0.66, 0.7, 0.8, 0.2, "#4DD0E1")
		chunk(0, 2.95, 0, 2.7, 2.0, 1.8, b)
		pair("Body", 0.46, 3.2, -0.92, 0.8, 0.6, 0.16, c)
		box("Body", 0, 2.55, -0.92, 1.0, 0.55, 0.14, c)
		bars("Body", { 1.45, 3.45, 0 }, { 2.1, 2.4, -0.15 }, 0.82, 0.82, b, 0.4)
		pair("Fin", 2.1, 2.3, -0.17, 0.98, 0.3, 0.98, g)
		pair("Body", 2.2, 1.8, -0.3, 0.95, 0.85, 0.95, b)
		-- shark fins
		box("Fin", 0, 3.6, 1.15, 0.34, 1.7, 1.1, s, -20)
		box("Fin", 0, 4.75, 1.6, 0.28, 1.0, 0.6, s, -20)
		pair("Fin", 2.35, 3.0, 0.35, 0.8, 0.95, 0.24, s, 0, -30, -20)
		pair("Fin", 2.75, 3.2, 0.6, 0.4, 0.6, 0.3, "#8FA9B5", 0, -30, -20)
		tail(1.9, 1.05, 1.1, s, "#8FA9B5", b)
		-- bull head
		chunk(0, 4.4, -0.45, 1.9, 1.5, 1.6, b)
		box("Body", 0, 3.88, -1.5, 1.25, 0.74, 0.7, c)
		pair("Eye", 0.36, 4.04, -1.87, 0.26, 0.22, 0.1, "#3A2720")
		pair("Eye", 0.18, 3.72, -1.88, 0.12, 0.38, 0.12, g)
		box("Eye", 0, 3.5, -1.89, 0.48, 0.12, 0.13, g)
		-- shark teeth
		pair("Eye", 0.46, 3.45, -1.7, 0.2, 0.28, 0.18, WHITE)
		pair("Eye", 0.52, 3.45, -1.38, 0.18, 0.28, 0.2, WHITE)
		face(0.54, 4.5, -1.27, { eye = 0.4, cheek = false, brow = "#3E2723" })
		pair("Body", 1.15, 4.4, -0.35, 0.6, 0.3, 0.4, c, 0, 0, -20)
		bars("Fin", { 0.8, 4.85, -0.35 }, { 1.65, 5.05, -0.45 }, 0.44, 0.44, IVORY, 0.1)
		bars("Fin", { 1.65, 5.05, -0.45 }, { 1.8, 5.75, -0.7 }, 0.32, 0.32, IVORY, 0.15)
	end

	function MODELS.Cerberus()
		local b, m, r, g = "#33333F", "#6B5866", "#FF1744", "#FFD54F"
		chunk(0, 1.75, 0.6, 2.0, 1.5, 2.8, b)
		box("Body", 0, 1.08, 0.6, 1.3, 0.3, 2.0, m)
		for _, z in { -0.35, 1.5 } do
			pair("Fin", 0.68, 0.7, z, 0.62, 1.2, 0.62, b)
			pair("Fin", 0.68, 0.16, z - 0.05, 0.7, 0.32, 0.78, g)
		end
		-- three heads
		bar("Body", { 0, 2.1, -0.3 }, { 0, 3.0, -0.95 }, 0.95, 0.9, b, 0.3)
		bars("Body", { 0.5, 2.0, -0.2 }, { 1.25, 2.3, -0.85 }, 0.85, 0.85, b, 0.3)
		dogHead(0, 3.45, -1.2, 1.2, 0, b, m, r, "#262630", g)
		dogHead(1.45, 2.6, -1.15, 1.08, -28, b, m, r, "#262630", g)
		dogHead(-1.45, 2.6, -1.15, 1.08, 28, b, m, r, "#262630", g)
		-- embers along the back
		for i = 0, 2 do
			box(
				"Glow",
				0,
				2.65 - i * 0.04,
				0.2 + i * 0.6,
				0.3,
				0.65 - i * 0.08,
				0.4,
				if i % 2 == 0 then r else "#FF7A1E",
				-24
			)
		end
		tail(1.95, 2.2, 1.1, r, g, b)
	end

	function MODELS.Scylla()
		local b, b2, g, d = "#00897B", "#19A896", "#FFD54F", "#004D40"
		tentacles(5, 0.25, 0.1, { { 0.6, 1.9 }, { 1.5, 0.9 }, { 2.4, 0.35 } }, 0.85, 0.6, b, b2)
		for i = 0, 4 do
			local a = (i + 0.25) / 5 * math.pi * 2
			box("Glow", math.cos(a) * 2.75, 0.55, 0.1 + math.sin(a) * 2.75, 0.32, 0.6, 0.32, g)
		end
		chunk(0, 2.8, 0.1, 2.5, 2.2, 2.2, b)
		-- a wide maw
		litEyes(0.58, 3.1, -1.02, 0.46, g, d)
		box("Eye", 0, 2.45, -1.02, 1.6, 0.6, 0.14, "#062A26")
		for i = 0, 3 do
			local x = -0.54 + i * 0.36
			box("Eye", x, if i % 2 == 0 then 2.65 else 2.26, -1.07, 0.2, 0.26, 0.14, WHITE)
		end
		-- three hounds on stalks
		bar("Body", { 0, 3.7, 0.3 }, { 0, 4.75, 0.3 }, 0.65, 0.65, b2)
		bars("Body", { 0.9, 3.2, 0.2 }, { 1.95, 3.75, 0 }, 0.62, 0.62, b2, 0.3)
		dogHead(0, 5.1, 0.15, 0.95, 0, b, "#80CBC4", g, d)
		dogHead(2.05, 4.2, -0.05, 0.9, -24, b, "#80CBC4", g, d)
		dogHead(-2.05, 4.2, -0.05, 0.9, 24, b, "#80CBC4", g, d)
	end

	function MODELS.TritonKing()
		local s, t, t2, w, g = "#FFD98A", "#4DD0E1", "#1FA9C0", "#E8FBFF", "#FFC107"
		-- tail
		chain("Body", { { 0, 2.1, 0.1 }, { 0, 1.0, 0.25 }, { -0.2, 0.55, 1.1 }, { 0, 0.7, 2.0 } }, 1.5, 0.85, t, t2)
		fluke(0.95, 2.5, 1.25, t, g)
		box("Fin", 0, 2.1, 0.05, 1.8, 0.42, 1.45, g)
		box("Glow", 0, 2.1, -0.72, 0.4, 0.4, 0.16, "#7DF0FF", 0, 0, 45)
		chunk(0, 3.05, 0, 2.5, 1.8, 1.6, s)
		-- sash, shell shoulders
		box("Fin", 0, 3.0, -0.82, 0.4, 2.0, 0.12, t2, 0, 0, 40)
		pair("Fin", 1.45, 3.65, 0, 1.1, 0.8, 1.2, w, 0, 0, -14)
		pair("Fin", 1.6, 3.62, 0, 0.3, 0.9, 1.26, t, 0, 0, -14)
		bars("Body", { 1.55, 3.4, 0 }, { 2.1, 2.5, -0.35 }, 0.66, 0.66, s, 0.3)
		pair("Fin", 2.08, 2.52, -0.34, 0.8, 0.32, 0.8, g)
		pair("Body", 2.2, 2.15, -0.5, 0.78, 0.7, 0.78, s)
		-- trident
		bar("Fin", { 2.2, 0.3, -0.62 }, { 2.2, 5.0, -0.62 }, 0.24, 0.24, g)
		box("Fin", 2.2, 5.0, -0.62, 1.3, 0.26, 0.3, g)
		for i = -1, 1 do
			box(
				"Glow",
				2.2 + i * 0.53,
				5.55 + (1 - math.abs(i)) * 0.18,
				-0.62,
				0.24,
				0.95 + (1 - math.abs(i)) * 0.3,
				0.26,
				"#7DF0FF"
			)
		end
		-- head, beard, hair, crown
		chunk(0, 4.6, -0.3, 1.85, 1.55, 1.55, s)
		face(0.46, 4.78, -1.09, { eye = 0.42, brow = w })
		box("Fin", 0, 4.1, -1.05, 1.6, 0.44, 0.5, w)
		box("Fin", 0, 3.7, -1.08, 1.05, 0.5, 0.42, "#C9EEF7")
		box("Fin", 0, 3.28, -1.04, 0.55, 0.46, 0.38, w)
		pair("Fin", 0.96, 4.4, -0.2, 0.3, 1.5, 1.26, w)
		box("Fin", 0, 5.42, -0.3, 1.78, 0.36, 1.62, g)
		for i = -1, 1 do
			box("Fin", i * 0.62, 5.8 + (1 - math.abs(i)) * 0.1, -0.85, 0.32, 0.6 + (1 - math.abs(i)) * 0.2, 0.3, g)
			box("Glow", i * 0.62, 5.46, -1.13, 0.24, 0.24, 0.12, if i == 0 then "#FF4B7D" else "#7DF0FF")
		end
	end

	-- 12 Boneyard Abyss
	local BONE, BONE2, DARK, GREEN = "#F5F5DC", "#CFCFB2", "#33332B", "#76FF03"

	function MODELS.Skelefish()
		chunk(0, 1.75, -1.35, 1.7, 1.9, 1.6, BONE)
		sockets(0.46, 1.95, -2.17, 0.5, GREEN)
		box("Body", 0, 0.88, -1.55, 1.2, 0.36, 1.2, BONE2)
		for i = 0, 3 do
			box("Eye", -0.42 + i * 0.28, 1.12, -2.14, 0.14, 0.24, 0.12, DARK)
		end
		-- the spine with long fish ribs
		box("Glow", 0, 1.8, 0.75, 0.2, 0.62, 2.2, GREEN)
		box("Body", 0, 1.8, 0.8, 0.4, 0.4, 3.0, BONE)
		for i = 0, 3 do
			local z, h = -0.25 + i * 0.55, 1.05 - i * 0.18
			box("Fin", 0, 1.9 + h / 2, z + 0.12, 0.32, h, 0.28, if i % 2 == 0 then BONE else BONE2, 18)
			box("Fin", 0, 1.7 - h / 2, z + 0.12, 0.32, h, 0.28, if i % 2 == 0 then BONE else BONE2, -18)
			pair("Fin", 0.4 - i * 0.03, 1.8, z, 0.62 - i * 0.1, 0.24, 0.26, BONE2)
		end
		tail(1.8, 2.25, 1.15, BONE, GREEN, BONE2)
		bars("Fin", { 0.75, 1.3, -1.0 }, { 1.45, 0.85, -0.5 }, 0.22, 0.42, BONE2)
		pair("Fin", 1.5, 0.82, -0.45, 0.3, 0.3, 0.6, BONE, 0, -30)
	end

	function MODELS.BonePiggy()
		local p = "#FFB3C6"
		-- ribs over a dark core with a glow inside
		box("Body", 0, 1.4, 0.5, 1.2, 1.0, 1.9, DARK)
		box("Glow", 0, 1.4, 0.5, 0.8, 1.06, 1.5, GREEN)
		box("Fin", 0, 2.0, 0.5, 0.4, 0.3, 2.5, BONE)
		for i = 0, 2 do
			local z = -0.2 + i * 0.62
			pair("Fin", 0.82, 1.4, z, 0.26, 1.2, 0.34, BONE)
			pair("Fin", 0.48, 1.94, z, 0.72, 0.26, 0.42, BONE)
			pair("Fin", 0.5, 0.84, z, 0.6, 0.22, 0.26, BONE2)
		end
		for _, z in { -0.25, 1.25 } do
			pair("Fin", 0.55, 0.55, z, 0.36, 0.7, 0.36, BONE2)
			pair("Fin", 0.55, 0.17, z - 0.06, 0.52, 0.34, 0.6, p)
		end
		chunk(0, 2.15, -1.3, 2.0, 1.65, 1.5, BONE)
		sockets(0.55, 2.4, -2.07, 0.46, GREEN)
		box("Body", 0, 1.75, -2.2, 0.95, 0.62, 0.5, p)
		pair("Eye", 0.22, 1.76, -2.47, 0.2, 0.28, 0.08, "#A33F5C")
		pair("Body", 1.0, 2.95, -1.1, 0.72, 0.28, 0.6, p, 0, 0, -30)
		-- curly tail
		bar("Fin", { 0, 1.95, 1.75 }, { 0, 2.2, 2.2 }, 0.26, 0.26, p)
		bar("Fin", { 0, 2.2, 2.2 }, { 0, 2.65, 2.0 }, 0.24, 0.24, p, 0.1)
		box("Fin", 0, 2.62, 2.35, 0.2, 0.5, 0.5, BONE2, 45)
	end

	function MODELS.RibEel()
		local b, d, g = "#E0E0C8", "#A3A388", "#3DEB93"
		-- swims in a rising wave
		local pts: { Point } = {}
		for i = 0, 7 do
			pts[i + 1] = {
				math.sin(i * 0.95) * 1.0 * math.min(i / 2, 1),
				1.75 + (if i > 4 then (i - 4) * 0.42 else 0),
				-1.1 + i * 0.58,
			}
		end
		chain("Body", pts, 0.6, 0.4, b, d)
		for i = 2, 7 do
			local q = pts[i]
			local s = 1 - (i - 2) * 0.08
			-- each vertebra: glowing frill, two ribs bent down
			box("Glow", q[1], q[2] + 0.6 * s, q[3], 0.24, 0.9 * s, 0.5 * s, g, -24)
			for _, sx in { -1, 1 } do
				box(
					"Fin",
					q[1] + sx * 0.6 * s,
					q[2] - 0.28 * s,
					q[3],
					0.28,
					1.5 * s,
					0.32,
					if i % 2 == 0 then b else d,
					0,
					0,
					sx * 26
				)
			end
		end
		local e = pts[8]
		box("Glow", e[1], e[2] + 0.2, e[3] + 0.2, 0.26, 1.1, 0.9, g, 45)
		-- long eel skull
		chunk(0, 2.2, -1.6, 1.9, 1.55, 1.7, b)
		box("Body", 0, 1.95, -2.75, 1.25, 0.55, 0.9, b)
		box("Body", 0, 1.2, -2.35, 1.15, 0.3, 1.6, d, 8)
		box("Glow", 0, 1.5, -2.1, 0.9, 0.42, 1.0, g)
		for i = 0, 2 do
			pair("Eye", 0.5, 1.6, -2.45 - i * 0.32, 0.16, 0.34, 0.18, WHITE)
		end
		pair("Eye", 0.54, 2.5, -2.47, 0.5, 0.52, 0.14, "#22221E")
		pair("Glow", 0.54, 2.5, -2.53, 0.26, 0.28, 0.12, g)
		pair("Glow", 1.2, 2.3, -1.1, 0.75, 1.25, 0.2, g, 0, -34)
	end

	function MODELS.SkeletonShark()
		local b, d, g = "#EEEED8", "#C2C2A6", "#00E676"
		-- rib cage with a green heart
		box("Glow", 0, 2.0, 0.6, 0.8, 0.8, 2.0, g)
		box("Body", 0, 2.75, 0.6, 0.5, 0.42, 3.4, b)
		for i = 0, 3 do
			local z, s = -0.25 + i * 0.6, 1 - i * 0.16
			pair("Fin", 0.52 * s, 2.72, z, 0.8 * s, 0.28, 0.42, if i % 2 == 0 then b else d)
			pair("Fin", 0.98 * s, 2.0 + i * 0.09, z, 0.28, 1.45 * s, 0.34, if i % 2 == 0 then b else d)
			pair("Fin", 0.66 * s, 1.24 + i * 0.2, z, 0.7 * s, 0.26, 0.26, d)
		end
		-- skull, snout and an open jaw
		chunk(0, 2.55, -1.35, 2.1, 1.6, 1.7, b)
		box("Body", 0, 2.55, -2.5, 1.5, 0.8, 1.0, b)
		box("Body", 0, 2.62, -3.15, 1.0, 0.5, 0.5, b)
		box("Body", 0, 1.35, -2.0, 1.55, 0.36, 1.8, d, 12)
		pair("Body", 0.72, 1.7, -1.3, 0.32, 0.8, 0.5, d)
		box("Glow", 0, 1.8, -1.95, 1.2, 0.3, 1.1, g)
		for i = 0, 2 do
			pair("Eye", 0.62, 2.05, -2.15 - i * 0.36, 0.18, 0.36, 0.2, WHITE)
		end
		box("Eye", 0, 1.75, -2.85, 0.3, 0.34, 0.18, WHITE)
		pair("Eye", 0.66, 3.0, -2.2, 0.48, 0.5, 0.16, "#22221E")
		pair("Glow", 0.66, 3.0, -2.28, 0.26, 0.28, 0.12, g)
		-- bone fins
		box("Fin", 0, 3.35, 0.45, 0.32, 1.1, 1.1, b, -24)
		box("Fin", 0, 4.0, 0.85, 0.28, 0.9, 0.6, d, -24)
		bars("Fin", { 0.9, 1.6, -0.4 }, { 2.1, 0.75, 0.3 }, 0.26, 0.44, b)
		bars("Fin", { 0.95, 1.55, 0 }, { 1.8, 0.8, 0.7 }, 0.22, 0.34, d)
		box("Fin", 0, 3.3, 2.75, 0.3, 1.6, 0.6, b, 32)
		box("Fin", 0, 2.2, 2.65, 0.28, 1.0, 0.5, d, -34)
		box("Glow", 0, 4.0, 3.2, 0.34, 0.5, 0.5, g, 32)
	end

	function MODELS.SkeletonCaptain()
		local c, t, g = "#5A2E33", "#3E2723", "#FFD54F"
		-- boot and peg leg
		box("Fin", 0.5, 0.75, 0, 0.62, 1.1, 0.66, t)
		box("Fin", 0.5, 0.2, -0.15, 0.74, 0.4, 1.1, "#241612")
		box("Fin", -0.5, 1.05, 0, 0.42, 0.6, 0.42, BONE)
		box("Fin", -0.5, 0.42, 0, 0.3, 0.84, 0.3, "#A87445")
		-- open coat over the ribs
		box("Body", 0, 2.25, 0, 1.3, 1.8, 0.9, DARK)
		box("Fin", 0, 2.25, 0.28, 2.0, 1.95, 0.95, c)
		pair("Fin", 0.86, 2.1, -0.18, 0.5, 2.2, 1.15, c)
		pair("Fin", 0.62, 2.1, -0.77, 0.16, 2.1, 0.12, g)
		for i = 0, 2 do
			box("Fin", 0, 2.85 - i * 0.36, -0.46, 1.0 - i * 0.08, 0.2, 0.14, BONE)
		end
		box("Fin", 0, 2.45, -0.47, 0.2, 1.1, 0.2, BONE)
		box("Fin", 0, 1.6, -0.05, 1.5, 0.34, 1.1, t)
		box("Fin", 0, 1.6, -0.62, 0.46, 0.42, 0.14, g)
		pair("Fin", 1.12, 3.15, 0, 0.72, 0.34, 0.95, g)
		bar("Fin", { 1.2, 2.95, 0 }, { 1.85, 2.2, -0.5 }, 0.56, 0.58, c)
		bar("Fin", { -1.2, 2.95, 0 }, { -1.85, 2.2, -0.5 }, 0.56, 0.58, c)
		-- cutlass and hook
		box("Body", 1.95, 2.1, -0.62, 0.5, 0.5, 0.5, BONE)
		box("Fin", 1.95, 2.42, -0.72, 0.75, 0.16, 0.6, g)
		bar("Fin", { 1.95, 2.45, -0.75 }, { 2.05, 4.0, -1.25 }, 0.34, 0.16, "#DDE6EE")
		box("Fin", 2.1, 4.05, -1.27, 0.3, 0.5, 0.2, "#DDE6EE", 40, 0, -20)
		box("Fin", -1.92, 2.12, -0.6, 0.56, 0.3, 0.56, g)
		box("Fin", -1.95, 2.45, -0.72, 0.18, 0.6, 0.2, "#DDE6EE")
		box("Fin", -2.15, 2.75, -0.72, 0.56, 0.18, 0.22, "#DDE6EE")
		-- skull
		chunk(0, 3.95, -0.25, 1.8, 1.45, 1.5, BONE)
		sockets(0.44, 4.05, -1.02, 0.44, g)
		box("Body", 0, 3.3, -0.55, 1.1, 0.36, 0.85, BONE2)
		pair("Eye", 0.18, 3.42, -0.99, 0.12, 0.24, 0.1, DARK)
		-- tricorn
		box("Fin", 0, 4.72, -0.2, 2.5, 0.3, 1.9, t)
		box("Fin", 0, 4.9, -1.1, 1.7, 0.6, 0.24, t)
		pair("Fin", 1.2, 4.98, -0.05, 0.24, 0.62, 1.7, t, 0, 14, -10)
		box("Fin", 0, 5.1, -0.1, 1.4, 0.7, 1.2, c)
		box("Fin", 0, 5.22, -1.12, 1.76, 0.12, 0.3, g)
		box("Eye", 0, 4.92, -1.24, 0.4, 0.38, 0.1, BONE)
		-- fish tail under the coat
		tail(1.3, 0.95, 0.85, t, g, c)
	end

	function MODELS.BoneDragon()
		local b, d, g = "#E8E8D0", "#BDBDA2", "#00E676"
		box("Glow", 0, 1.95, 0.5, 1.26, 0.8, 1.5, g)
		box("Body", 0, 2.55, 0.5, 0.48, 0.4, 2.4, b)
		for i = 0, 2 do
			local z = -0.15 + i * 0.62
			pair("Fin", 0.72, 1.95, z, 0.26, 1.2 - i * 0.12, 0.34, if i % 2 == 0 then b else d)
			pair("Fin", 0.44, 2.5, z, 0.68, 0.26, 0.42, if i % 2 == 0 then b else d)
		end
		for _, z in { -0.35, 1.2 } do
			pair("Fin", 0.72, 1.0, z, 0.36, 1.3, 0.38, d)
			pair("Fin", 0.72, 0.18, z - 0.12, 0.62, 0.36, 0.85, b)
		end
		-- neck and tail of vertebrae
		chain("Body", { { 0, 2.5, -0.5 }, { 0, 3.1, -1.0 }, { 0, 3.75, -1.25 } }, 0.55, 0.5, d, b)
		chain("Body", { { 0, 2.5, 1.6 }, { 0, 2.1, 2.2 }, { 0, 1.75, 2.7 }, { 0, 1.85, 3.2 } }, 0.55, 0.34, b, d)
		box("Glow", 0, 1.9, 3.45, 0.24, 0.75, 0.75, g, 45)
		-- horned skull
		chunk(0, 4.1, -1.6, 1.6, 1.3, 1.4, b)
		box("Body", 0, 3.9, -2.75, 1.0, 0.5, 1.1, b)
		box("Body", 0, 3.4, -2.4, 0.86, 0.24, 1.4, d, 8)
		pair("Eye", 0.4, 3.6, -3.1, 0.16, 0.3, 0.18, WHITE)
		pair("Eye", 0.28, 4.17, -3.05, 0.2, 0.12, 0.26, DARK)
		pair("Eye", 0.44, 4.38, -2.32, 0.46, 0.46, 0.14, "#22221E")
		pair("Glow", 0.44, 4.38, -2.38, 0.24, 0.26, 0.12, g)
		bars("Fin", { 0.5, 4.55, -1.5 }, { 1.0, 5.1, -0.4 }, 0.4, 0.4, "#4A4A44")
		wings(0.6, 2.6, 0.1, 1.2, b, "#0FA85C", "#1CC974", true)
	end

	function MODELS.NecroKraken()
		local b, b2, h = "#5D5D4A", "#77775F", "#E8E8D0"
		tentacles(8, 0.5, 0.1, { { 0.7, 1.9 }, { 1.65, 0.85 }, { 2.55, 0.4 } }, 0.8, 0.55, b, b2)
		for i = 0, 7 do
			local a = (i + 0.5) / 8 * math.pi * 2
			box("Glow", math.cos(a) * 2.85, 0.6, 0.1 + math.sin(a) * 2.85, 0.32, 0.7, 0.32, GREEN, 0, -math.deg(a))
		end
		chunk(0, 3.4, 0.2, 2.9, 2.8, 2.7, b)
		-- a skull mask with a maw under it
		box("Body", 0, 3.75, -1.2, 2.1, 1.3, 0.34, h)
		box("Body", 0, 4.45, -1.05, 1.5, 0.5, 0.44, h)
		box("Body", 0, 3.05, -1.22, 1.3, 0.4, 0.3, h)
		sockets(0.55, 3.8, -1.39, 0.62, GREEN)
		box("Glow", 0, 2.6, -1.16, 1.4, 0.5, 0.2, GREEN)
		for i = 0, 3 do
			box("Eye", -0.48 + i * 0.32, if i % 2 == 0 then 2.8 else 2.7, -1.32, 0.18, 0.4, 0.16, WHITE)
		end
		-- horns, back plates
		bars("Fin", { 1.1, 4.4, 0 }, { 1.85, 4.85, -0.1 }, 0.48, 0.48, h, 0.1)
		bars("Fin", { 1.85, 4.85, -0.1 }, { 1.95, 5.6, -0.4 }, 0.34, 0.34, h, 0.15)
		for i = 0, 1 do
			box("Glow", 0, 4.95 - i * 0.25, 0.2 + i * 0.7, 0.34, 0.6, 0.5, GREEN, -24)
		end
	end

	function MODELS.ReaperOfTheDeep()
		local b, b2, h = "#2B2B36", "#3F3F4E", "#E0E0C8"
		-- a cloak that ends in a ghost tail
		chain("Body", { { 0, 1.9, 0.1 }, { 0, 1.15, 0.35 }, { 0.15, 0.6, 0.95 }, { 0, 0.45, 1.8 } }, 1.7, 0.7, b, b2)
		box("Glow", 0, 0.6, 2.3, 0.26, 0.9, 0.9, GREEN, 45)
		for i = -1, 1 do
			box("Fin", i * 0.62, 1.2 - math.abs(i) * 0.1, -0.35, 0.5, 1.0, 0.34, if i == 0 then b else b2)
			box("Glow", i * 0.62, 0.72 - math.abs(i) * 0.1, -0.35, 0.3, 0.26, 0.24, GREEN)
		end
		chunk(0, 2.8, 0.05, 2.4, 2.0, 1.7, b)
		box("Fin", 0, 2.0, 0, 2.06, 0.3, 1.72, "#1B1B22")
		box("Glow", 0, 2.0, -0.9, 0.44, 0.44, 0.14, GREEN, 0, 0, 45)
		for i = 0, 2 do
			box("Fin", 0, 3.2 - i * 0.32, -0.83, 1.05 - i * 0.14, 0.18, 0.14, h)
		end
		pair("Fin", 1.3, 3.45, 0.05, 0.95, 0.7, 1.25, b2, 0, 0, -16)
		-- wide sleeves, bone hands
		bars("Body", { 1.35, 3.3, 0 }, { 2.05, 2.5, -0.5 }, 0.82, 0.82, b, 0.3)
		pair("Body", 2.2, 2.35, -0.75, 0.5, 0.5, 0.5, h)
		-- hood round a skull
		box("Body", 0, 4.45, 0.1, 2.0, 1.8, 1.4, b)
		box("Body", 0, 5.2, -0.25, 1.65, 0.5, 1.7, b2)
		pair("Body", 0.92, 4.4, -0.5, 0.34, 1.5, 1.1, b2)
		box("Body", 0, 5.4, 0.55, 0.9, 0.6, 0.8, b, 30)
		box("Body", 0, 4.4, -0.55, 1.45, 1.25, 0.7, h)
		box("Body", 0, 3.75, -0.6, 0.95, 0.4, 0.6, "#C6C6AC")
		sockets(0.36, 4.5, -0.92, 0.44, GREEN)
		for i = -1, 1 do
			box("Eye", i * 0.24, 3.86, -0.92, 0.1, 0.24, 0.1, DARK)
		end
		-- the scythe
		bar("Fin", { 2.2, 0.5, -0.78 }, { 2.2, 5.7, -0.78 }, 0.24, 0.24, "#7A5236")
		box("Fin", 2.2, 5.6, -0.78, 0.44, 0.44, 0.44, h)
		bar("Glow", { 2.1, 5.7, -0.8 }, { 1.1, 6.15, -0.9 }, 0.55, 0.16, GREEN, 0.1)
		bar("Glow", { 1.1, 6.15, -0.9 }, { 0.1, 6.1, -1.0 }, 0.44, 0.18, GREEN, 0.1)
		bar("Glow", { 0.1, 6.1, -1.0 }, { -0.7, 5.7, -1.1 }, 0.3, 0.2, "#C6FF8A", 0.1)
	end

	return MODELS
end
