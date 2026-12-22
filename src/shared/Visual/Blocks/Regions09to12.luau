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
	local crystal = k.crystal
	local featherWings = k.featherWings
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
		chunk(0, 1.05, 0.5, 2.0, 1.2, 2.7, b)
		box("Body", 0, 0.48, 0.4, 1.4, 0.3, 2.2, c)
		chunk(0, 1.55, -1.7, 2.5, 1.8, 1.7, b)
		box("Body", 0, 0.82, -1.8, 1.8, 0.4, 1.58, c)
		face(0.7, 1.75, -2.56, { eye = 0.52, mouth = d })
		-- feathery gills with ember tips
		for i = 0, 2 do
			bars("Fin", { 1.1, 1.35 + i * 0.3, -1.4 }, { 1.95, 1.05 + i * 0.75, -1.1 }, 0.3, 0.32, d)
			pair("Glow", 2.0, 1.05 + i * 0.78, -1.08, 0.42, 0.42, 0.42, g)
		end
		for _, z in { -0.4, 1.45 } do
			bars("Fin", { 0.8, 0.85, z }, { 1.45, 0.4, z - 0.1 }, 0.46, 0.5, b)
			pair("Fin", 1.5, 0.17, z - 0.25, 0.7, 0.34, 0.8, d)
		end
		-- a small volcano erupts on its back
		box("Body", 0, 1.8, 0.65, 1.9, 0.5, 1.9, d)
		box("Body", 0, 2.2, 0.65, 1.45, 0.5, 1.45, "#5A3A30")
		box("Body", 0, 2.6, 0.65, 1.05, 0.5, 1.05, d)
		box("Glow", 0, 2.84, 0.65, 0.74, 0.14, 0.74, "#FF5A1F")
		box("Glow", 0, 3.2, 0.65, 0.42, 0.8, 0.42, g)
		box("Glow", 0, 3.68, 0.65, 1.1, 0.34, 0.9, "#FF5A1F", 0, 20)
		box("Glow", 0, 3.92, 0.65, 0.6, 0.34, 0.6, "#FFE27A", 0, 45)
		pair("Glow", 0.52, 3.4, 0.55, 0.26, 0.4, 0.26, g)
		for _, sx in { -1, 1 } do
			box("Glow", sx * 0.56, 2.52, 0.55, 0.1, 0.55, 0.3, g)
			box("Glow", sx * 0.76, 2.15, 0.7, 0.1, 0.5, 0.36, "#FF5A1F")
			box("Glow", sx * 0.99, 1.72, 0.55, 0.1, 0.5, 0.3, g)
		end
		-- finned tail that ends in fire
		chain("Fin", { { 0, 1.0, 1.7 }, { 0.15, 0.95, 2.4 }, { 0, 1.0, 3.1 } }, 0.85, 0.6, b, "#F0592B")
		box("Fin", 0.08, 1.25, 2.6, 0.24, 1.5, 1.1, d)
		box("Glow", 0.04, 1.35, 3.25, 0.3, 1.3, 0.5, g, 24)
	end

	function MODELS.CinderHog()
		local d, f, y = "#2B1C17", "#FF6D00", "#FFC02E"
		local hy, hz, fz = quad({
			body = "#6B4A3F",
			belly = "#A1705A",
			hoof = d,
			muzzle = "#D08B6E",
			fin = f,
			tip = "#FFAB40",
			w = 2.2,
			h = 1.6,
			l = 2.7,
			leg = 0.55,
			head = 1.95,
		})
		face(0.58, hy + 0.3, fz, { eye = 0.46, brow = d })
		box("Body", 0, hy - 0.38, fz - 0.36, 1.05, 0.74, 0.5, "#D08B6E")
		pair("Eye", 0.26, hy - 0.34, fz - 0.62, 0.22, 0.3, 0.08, d)
		bars("Eye", { 0.75, hy - 0.72, fz - 0.05 }, { 1.05, hy - 0.45, fz - 0.55 }, 0.28, 0.28, IVORY, 0.1)
		bars("Eye", { 1.05, hy - 0.45, fz - 0.55 }, { 0.98, hy + 0.15, fz - 0.6 }, 0.24, 0.24, IVORY, 0.1)
		pair("Body", 0.95, hy + 0.95, hz + 0.1, 0.8, 0.28, 0.6, "#A1705A", 0, 0, -28)
		-- a campfire burns on its back
		pair("Body", 0.55, 2.3, 0.65, 0.4, 0.4, 2.0, "#8A5A34")
		box("Body", 0, 2.55, 0.25, 1.9, 0.38, 0.4, "#5A3A24")
		box("Body", 0, 2.55, 1.05, 1.9, 0.38, 0.4, "#5A3A24")
		box("Glow", 0, 2.8, 0.65, 1.2, 0.9, 1.2, "#FF3D1E", 0, 45)
		box("Glow", 0, 3.4, 0.65, 0.95, 0.9, 0.85, f)
		box("Glow", 0.05, 4.0, 0.65, 0.55, 0.75, 0.55, y, 0, 45)
		box("Glow", -0.05, 4.5, 0.65, 0.3, 0.5, 0.3, "#FFF0A0")
		pair("Glow", 0.6, 3.25, 0.6, 0.34, 0.8, 0.32, y, 0, 0, 12)
		-- and toasts a marshmallow
		bar("Body", { 0.95, 1.7, 1.5 }, { 1.1, 4.0, -0.2 }, 0.14, 0.14, "#8A5A34")
		box("Body", 1.1, 3.98, -0.35, 0.56, 0.6, 0.56, "#FFF6E6")
		box("Body", 1.1, 3.72, -0.35, 0.6, 0.2, 0.6, "#D98F4A")
		for i = 0, 1 do
			pair("Glow", 1.11, 1.3 + i * 0.3, 0.1 + i * 0.6, 0.08, 0.6, 0.18, f, 35 - i * 70)
		end
	end

	function MODELS.ObsidianEel()
		local b, b2, r, o = "#24242C", "#3A3A46", "#FF3D00", "#FF9100"
		-- a pillar of lava, the eel is wound around it
		box("Body", 0, 0.25, 0.55, 2.0, 0.5, 2.0, "#4A3733")
		box("Glow", 0, 1.6, 0.55, 1.15, 2.6, 1.15, o)
		box("Glow", 0, 2.95, 0.55, 0.8, 0.7, 0.8, "#FFD24A", 0, 45)
		local pts: { Point } = {}
		for i = 0, 12 do
			local a = math.rad(i * 52)
			local r1 = 1.32 + i * 0.02
			pts[i + 1] = { math.sin(a) * r1, 3.35 - i * 0.235, 0.55 - math.cos(a) * r1 }
		end
		table.insert(pts, { -1.0, 0.5, 2.4 })
		table.insert(pts, { -0.3, 0.75, 3.1 })
		chain("Body", pts, 0.98, 0.6, b, b2)
		-- glass blades and lava cracks on the outer side
		for i = 2, 12, 2 do
			local p = pts[i + 1]
			local q = 1.36
			local x, z = p[1] * q, 0.55 + (p[3] - 0.55) * q
			local ry = math.deg(math.atan2(p[1], p[3] - 0.55))
			box("Glow", x, p[2] + 0.05, z, 0.5, 0.3, 0.2, if i % 4 == 0 then r else o, 0, ry, 30)
		end
		box("Glow", -0.1, 1.05, 3.4, 0.28, 1.0, 0.7, r, 36, 30)
		box("Glow", -0.02, 1.45, 3.75, 0.32, 0.6, 0.5, "#FFD24A", 36, 30)
		-- head over the top, jaws open
		box("Body", 0, 3.6, -0.85, 1.05, 1.0, 1.0, b)
		chunk(0, 4.25, -1.25, 2.1, 1.45, 1.8, b)
		box("Body", 0, 4.0, -2.3, 1.5, 0.6, 0.7, b2)
		box("Body", 0, 3.15, -1.85, 1.35, 0.32, 1.5, b2, -14)
		box("Glow", 0, 3.5, -1.75, 0.98, 0.5, 1.1, r)
		pair("Eye", 0.56, 3.62, -2.5, 0.2, 0.42, 0.18, WHITE)
		pair("Eye", 0.44, 3.38, -2.42, 0.18, 0.32, 0.18, WHITE)
		litEyes(0.55, 4.5, -2.16, 0.48, o, r)
		pair("Glow", 0.3, 4.12, -2.66, 0.2, 0.16, 0.1, o)
		-- crown of obsidian shards
		for i = -1, 1 do
			crystal(i * 0.55, 4.75, -1.0, 0.95 - math.abs(i) * 0.2, b2, if i == 0 then "#FFD24A" else r, 34, -i * 22)
		end
		pair("Fin", 1.3, 4.2, -0.8, 0.8, 1.25, 0.2, r, 0, -30)
		pair("Fin", 1.66, 4.4, -0.58, 0.36, 1.0, 0.28, o, 0, -30)
	end

	function MODELS.BlazeRooster()
		local b, y, r, o = "#FF5722", "#FFEB3B", "#B71C1C", "#FFB300"
		chunk(0, 1.85, 0.25, 1.9, 1.8, 2.1, b)
		box("Body", 0, 1.8, -0.76, 1.2, 1.3, 0.3, y)
		box("Fin", 0, 2.6, -0.4, 1.7, 0.42, 1.5, y)
		chunk(0, 3.35, -0.6, 1.9, 1.6, 1.6, b)
		face(0.56, 3.5, -1.42, { eye = 0.48, brow = r })
		-- crowing into the mike
		box("Body", 0, 3.28, -1.7, 0.56, 0.24, 0.7, o)
		box("Body", 0, 2.86, -1.6, 0.46, 0.2, 0.55, "#E08600", -12)
		box("Eye", 0, 3.06, -1.48, 0.44, 0.24, 0.3, "#7A0F1A")
		pair("Fin", 0.22, 2.6, -1.4, 0.28, 0.42, 0.24, r)
		-- mohawk of fire
		for i = 0, 3 do
			local h = ({ 0.8, 1.25, 1.35, 0.95 })[i + 1]
			box(
				"Glow",
				0,
				4.05 + h / 2,
				-1.15 + i * 0.42,
				0.42,
				h,
				0.46,
				if i % 2 == 0 then "#FF2A2A" else o,
				10 + i * 8
			)
			box("Glow", 0, 4.1 + h, -1.08 + i * 0.52, 0.28, 0.4, 0.3, y, 10 + i * 8)
		end
		-- it plays a burning guitar
		bar("Body", { -0.1, 1.75, -1.2 }, { 1.45, 1.6, -1.2 }, 0.66, 0.3, r)
		bar("Body", { 0, 1.75, -1.22 }, { 0.85, 0.65, -1.22 }, 0.64, 0.3, r)
		box("Glow", 1.6, 1.6, -1.2, 0.4, 0.76, 0.38, o, 0, 0, -6)
		box("Glow", 0.98, 0.5, -1.22, 0.4, 0.74, 0.38, o, 0, 0, -52)
		bar("Body", { 0.35, 1.6, -1.4 }, { -1.9, 2.75, -1.4 }, 0.3, 0.16, "#3E2723")
		bar("Glow", { 0.55, 1.5, -1.5 }, { -1.9, 2.75, -1.5 }, 0.08, 0.06, y)
		box("Body", -2.05, 2.83, -1.4, 0.7, 0.46, 0.22, r, 0, 0, -27)
		box("Eye", 0.4, 1.58, -1.42, 0.2, 0.5, 0.14, WHITE, 0, 0, -27)
		bar("Fin", { -0.95, 2.1, 0.1 }, { -1.45, 2.4, -1.2 }, 0.75, 0.32, r, 0.2)
		bar("Fin", { 0.95, 2.1, 0.1 }, { 0.95, 1.85, -1.3 }, 0.75, 0.32, r, 0.1)
		pair("Fin", 0.45, 0.65, 0.25, 0.3, 0.9, 0.3, o)
		pair("Fin", 0.45, 0.14, 0, 0.7, 0.28, 1.0, "#E08600")
		for i = -2, 2 do
			local ty, tz = 3.7 - math.abs(i) * 0.45, 2.3
			bar("Fin", { i * 0.16, 2.0, 1.05 }, { i * 0.66, ty - 0.1, tz }, 0.36, 0.44, if i % 2 == 0 then r else b)
			box("Glow", i * 0.68, ty, tz + 0.05, 0.44, 0.6, 0.42, if i % 2 == 0 then o else y, 20, 0, -i * 12)
		end
	end

	function MODELS.MagmaGolem()
		local b, c, f, g = "#4E342E", "#775548", "#FF6D00", "#FFD180"
		pair("Body", 0.7, 0.75, 0.05, 0.95, 0.9, 1.0, b)
		pair("Body", 0.78, 0.25, -0.12, 1.25, 0.5, 1.5, c)
		box("Body", 0, 1.3, 0.02, 1.8, 0.6, 1.3, c)
		chunk(0, 2.4, 0, 3.0, 2.0, 1.9, b)
		-- a furnace heart with cracks that run from it
		box("Glow", 0, 2.35, -0.96, 0.75, 0.75, 0.24, g, 0, 0, 45)
		pair("Glow", 0.8, 2.75, -0.95, 0.9, 0.17, 0.12, f, 0, 0, 34)
		pair("Glow", 0.76, 1.95, -0.95, 0.8, 0.17, 0.12, f, 0, 0, -34)
		chunk(0, 3.65, -0.55, 1.9, 1.4, 1.5, b)
		litEyes(0.48, 3.8, -1.32, 0.46, "#FFC94D", "#2E1F1B")
		box("Glow", 0, 3.22, -1.31, 0.95, 0.24, 0.12, f)
		pair("Eye", 0.24, 3.28, -1.36, 0.2, 0.18, 0.1, "#2E1F1B")
		-- it lifts a boulder that still drips lava
		pair("Body", 1.75, 3.05, 0, 1.15, 1.1, 1.3, c, 0, 0, -20)
		bars("Body", { 1.95, 3.2, 0 }, { 2.15, 4.3, -0.05 }, 0.8, 0.8, b, 0.1)
		pair("Glow", 2.12, 4.25, -0.05, 0.94, 0.2, 0.94, f)
		pair("Body", 1.85, 4.8, -0.1, 1.1, 1.0, 1.15, c, 0, 0, 14)
		chunk(0, 5.65, 0, 3.0, 1.9, 2.5, c)
		box("Glow", 0, 5.55, -1.27, 0.24, 1.0, 0.12, g, 0, 0, 30)
		box("Glow", -0.55, 5.85, -1.27, 0.95, 0.2, 0.12, f, 0, 0, -20)
		box("Glow", 0.55, 5.35, -1.27, 0.85, 0.2, 0.12, f, 0, 0, -24)
		pair("Glow", 1.52, 5.7, 0.1, 0.1, 0.22, 1.2, f, 24)
		box("Glow", 0, 6.58, 0, 1.7, 0.22, 1.4, f)
		box("Glow", 0.1, 6.78, 0, 0.9, 0.3, 0.8, g, 0, 24)
		box("Glow", 0.7, 6.4, -1.02, 0.42, 0.7, 0.2, f)
		box("Glow", -0.6, 4.6, -0.5, 0.24, 0.5, 0.24, f)
		box("Glow", 0, 2.9, 1.1, 0.3, 1.0, 0.7, f, 24)
		tail(1.5, 1.0, 0.9, f, g, c)
	end

	function MODELS.FireDrake()
		local b, d, o, y = "#E04A18", "#3E2723", "#FFAB40", "#FFC02E"
		local hy, hz, fz = quad({
			body = b,
			belly = "#FFCC80",
			hoof = d,
			fin = d,
			tip = "#FF6A1E",
			w = 1.8,
			h = 1.6,
			l = 2.3,
			leg = 0.85,
			neck = 0.45,
			head = 1.85,
		})
		face(0.58, hy + 0.24, fz, { eye = 0.46, cheek = false, brow = d })
		-- open snout that blows a cone of fire
		box("Body", 0, hy - 0.12, fz - 0.4, 1.25, 0.52, 0.9, "#F0703A")
		box("Body", 0, hy - 0.8, fz - 0.25, 1.1, 0.24, 0.9, "#FFCC80", -12)
		pair("Fin", 0.36, hy + 0.2, fz - 0.7, 0.26, 0.2, 0.28, d)
		pair("Eye", 0.48, hy - 0.46, fz - 0.74, 0.2, 0.3, 0.18, WHITE)
		box("Glow", 0, hy - 0.48, fz - 0.55, 0.7, 0.36, 1.0, "#FFF0A0")
		box("Glow", 0, hy - 0.55, fz - 1.2, 0.8, 0.8, 0.6, y, 0, 0, 45)
		box("Glow", 0, hy - 0.62, fz - 1.65, 1.15, 1.15, 0.6, "#FF8A1E")
		box("Glow", 0, hy - 0.62, fz - 1.85, 0.85, 0.85, 0.7, y, 0, 0, 45)
		pair("Glow", 0.62, hy - 0.25, fz - 2.0, 0.36, 0.36, 0.5, "#FF5A1F", 0, 0, 30)
		pair("Glow", 0.5, hy - 1.05, fz - 1.95, 0.32, 0.32, 0.45, "#FF5A1F", 0, 0, 30)
		-- horns with burning tips
		bars("Fin", { 0.6, hy + 0.7, hz + 0.1 }, { 1.0, hy + 1.15, hz + 0.7 }, 0.42, 0.42, d, 0.1)
		bars("Fin", { 1.0, hy + 1.15, hz + 0.7 }, { 1.05, hy + 1.75, hz + 0.9 }, 0.32, 0.32, d, 0.1)
		pair("Glow", 1.05, hy + 1.95, hz + 0.93, 0.3, 0.4, 0.3, y)
		wings(0.75, 2.2, 0.2, 1.3, d, "#FF8A1E", y, true)
		-- the fire inside shows through the chest and the flanks
		box("Glow", 0, 1.65, -1.0, 0.95, 0.24, 0.12, y)
		box("Glow", 0, 1.28, -1.0, 0.75, 0.22, 0.12, o)
		for i = 0, 1 do
			box("Glow", 0, 2.55, 0.2 + i * 0.75, 0.32, 0.7, 0.45, if i == 0 then y else "#FF6A1E", 24)
		end
	end

	function MODELS.PhoenixKoi()
		local b, y, r, w = "#FF6F00", "#FFEB3B", "#FF1744", "#FFF3D6"
		chunk(0, 2.0, 0.1, 1.9, 1.9, 2.7, b)
		box("Body", 0, 1.16, 0, 1.3, 0.4, 2.1, y)
		chunk(0, 2.15, -1.45, 2.1, 1.85, 1.4, b)
		-- koi patches
		box("Body", 0, 2.1, 0.85, 1.96, 1.5, 0.55, w)
		box("Body", 0.4, 2.94, -0.05, 0.8, 0.16, 0.8, w)
		box("Body", -0.62, 2.95, -1.5, 0.6, 0.3, 0.8, w)
		face(0.6, 2.35, -2.16, { eye = 0.5 })
		box("Body", 0, 1.86, -2.3, 0.62, 0.26, 0.4, "#FFC107")
		box("Body", 0, 1.62, -2.24, 0.48, 0.2, 0.3, "#E08600")
		bars("Fin", { 0.45, 1.68, -2.2 }, { 1.15, 1.15, -2.35 }, 0.16, 0.16, "#FFC107")
		-- crest of fire
		for i = 0, 2 do
			box(
				"Glow",
				0,
				3.35 - i * 0.05,
				-1.75 + i * 0.5,
				0.36,
				1.15 - i * 0.15,
				0.46,
				({ r, "#FF9100", y })[i + 1],
				30
			)
		end
		-- the pectoral fins are phoenix wings
		featherWings(0.85, 2.2, -0.35, 1.45, "#E0143A", y, { 64, 40, 16, -8 })
		-- tail of long plumes, a glowing eye on each
		for i = -2, 2 do
			local n = math.abs(i)
			local tx, ty, tz = i * 0.72, 3.9 - n * 0.75, 3.0 - n * 0.12
			bar("Fin", { i * 0.12, 2.0, 1.3 }, { tx, ty, tz }, 0.4, 0.3, if i % 2 == 0 then r else b, 0.1)
			box("Glow", tx, ty, tz, 0.72, 0.72, 0.3, if i % 2 == 0 then "#FF9100" else y, 24, 0, 45)
			box("Glow", tx, ty, tz, 0.34, 0.34, 0.42, if i % 2 == 0 then y else r, 24, 0, 45)
		end
		pair("Fin", 0.75, 1.0, 0.5, 0.7, 0.2, 0.6, r, 0, -24, -30)
	end

	function MODELS.MoltenIfrit()
		local b, d, y, o = "#FF3D00", "#262229", "#FFFF8D", "#FFAB40"
		-- the lamp it lives in
		box("Body", 0, 0.14, 0.2, 1.5, 0.28, 1.3, "#D9961A")
		box("Body", 0, 0.7, 0.2, 2.5, 0.8, 1.7, GOLD)
		box("Body", 0, 0.75, 0.2, 2.0, 0.6, 2.1, GOLD)
		box("Body", 0, 1.18, 0.2, 1.5, 0.26, 1.3, "#D9961A")
		bar("Body", { 1.1, 0.7, 0.2 }, { 2.35, 1.35, 0.2 }, 0.5, 0.6, GOLD)
		box("Glow", 2.5, 1.62, 0.2, 0.4, 0.5, 0.4, o, 0, 45)
		box("Body", -1.55, 0.95, 0.2, 0.7, 0.24, 0.4, "#D9961A", 0, 0, -30)
		box("Body", -1.95, 1.3, 0.2, 0.3, 0.8, 0.5, GOLD, 0, 0, 34)
		box("Body", -1.95, 0.75, 0.2, 0.3, 0.7, 0.5, GOLD, 0, 0, -34)
		pair("Glow", 0.55, 0.72, -0.87, 0.3, 0.3, 0.08, "#FF5A1F", 0, 0, 45)
		-- smoke of fire that turns into the ifrit
		chain(
			"Glow",
			{ { 0, 1.2, 0.2 }, { 0.3, 1.65, 0.2 }, { -0.2, 2.1, 0.1 }, { 0, 2.6, 0 } },
			0.7,
			1.2,
			"#FF9A2E",
			"#FF6A1E"
		)
		box("Fin", 0, 2.62, 0, 1.7, 0.4, 1.3, d)
		box("Glow", 0, 2.62, -0.68, 0.5, 0.36, 0.14, y)
		chunk(0, 3.45, 0, 2.4, 1.6, 1.5, b)
		pair("Glow", 0.42, 3.65, -0.76, 0.6, 0.15, 0.1, o, 0, 0, 20)
		pair("Glow", 0.38, 3.2, -0.76, 0.5, 0.15, 0.1, o, 0, 0, -20)
		pair("Body", 1.45, 4.0, 0, 0.95, 0.75, 1.05, d, 0, 0, -14)
		-- flexed arms with fire in both hands
		bars("Body", { 1.5, 3.75, 0 }, { 2.25, 3.2, -0.2 }, 0.62, 0.62, b, 0.3)
		bars("Body", { 2.25, 3.2, -0.2 }, { 2.4, 3.95, -0.6 }, 0.58, 0.58, b, 0.2)
		pair("Body", 2.4, 3.88, -0.58, 0.76, 0.28, 0.76, GOLD)
		pair("Body", 2.43, 4.28, -0.7, 0.7, 0.55, 0.7, b)
		pair("Glow", 2.43, 4.82, -0.7, 0.62, 0.6, 0.56, o, 0, 30)
		pair("Glow", 2.43, 5.3, -0.7, 0.32, 0.5, 0.32, y, 0, 30)
		chunk(0, 4.8, -0.35, 1.85, 1.5, 1.5, "#FF5A1F")
		face(0.5, 4.95, -1.12, { eye = 0.46, cheek = false, brow = d })
		box("Eye", 0, 4.38, -1.12, 0.9, 0.26, 0.12, d)
		pair("Eye", 0.28, 4.44, -1.17, 0.16, 0.2, 0.1, WHITE)
		bars("Fin", { 0.65, 5.3, -0.3 }, { 1.2, 5.65, -0.4 }, 0.38, 0.38, d, 0.1)
		bars("Fin", { 1.2, 5.65, -0.4 }, { 1.15, 6.2, -0.5 }, 0.28, 0.28, d, 0.1)
		for i = -1, 1 do
			box(
				"Glow",
				i * 0.42,
				5.8 - math.abs(i) * 0.12,
				-0.3,
				0.42,
				0.95 - math.abs(i) * 0.2,
				0.55,
				if i == 0 then y else o,
				0,
				0,
				-i * 12
			)
		end
	end

	-- 10 Glacier Depths
	function MODELS.PenguinFish()
		local b, o, ice = "#37474F", "#FFA000", "#CDEFFC"
		-- it stands on its own ice floe
		box("Body", 0, 0.28, 0.2, 3.4, 0.5, 2.8, ice)
		box("Body", 0, 0.22, 0.2, 2.7, 0.44, 3.5, "#A6DDF3")
		box("Body", 0.1, 0.5, 0.35, 2.7, 0.16, 2.3, WHITE)
		chunk(0, 1.75, 0.2, 2.0, 2.1, 1.8, b)
		box("Body", 0, 1.65, -0.68, 1.4, 1.6, 0.26, WHITE)
		pair("Fin", 0.5, 0.7, -0.6, 0.75, 0.3, 0.95, o)
		chunk(0, 3.35, 0.05, 2.25, 1.75, 1.8, b)
		pair("Body", 0.48, 3.3, -0.85, 0.86, 1.05, 0.12, WHITE)
		box("Body", 0, 3.05, -0.85, 1.5, 0.7, 0.1, WHITE)
		face(0.52, 3.4, -0.94, { eye = 0.48 })
		box("Body", 0, 3.06, -1.15, 0.6, 0.24, 0.6, o)
		box("Body", 0, 2.86, -1.08, 0.46, 0.18, 0.42, "#D67F00")
		-- ear muffs and scarf
		pair("Body", 1.22, 3.35, 0.05, 0.4, 0.95, 0.95, o)
		pair("Body", 1.45, 3.35, 0.05, 0.16, 0.6, 0.6, "#FFD180")
		pair("Body", 1.16, 3.95, 0.05, 0.2, 0.6, 0.34, "#5C7480")
		box("Body", 0, 4.27, 0.05, 2.46, 0.16, 0.28, "#5C7480")
		box("Fin", 0, 2.5, 0.12, 2.1, 0.42, 1.95, "#FFD180")
		box("Fin", -0.55, 2.1, -0.9, 0.44, 0.9, 0.16, "#FFD180", 0, 0, -8)
		box("Fin", -0.49, 1.68, -0.92, 0.48, 0.18, 0.2, o, 0, 0, -8)
		-- it went fishing and caught one
		bar("Body", { 0.95, 2.1, 0.1 }, { 1.65, 1.95, -0.75 }, 0.42, 0.75, b, 0.1)
		box("Fin", -1.2, 1.75, 0.2, 0.3, 1.3, 0.85, b, 0, 0, -18)
		bar("Body", { 1.62, 1.5, -0.6 }, { 1.95, 4.4, -1.65 }, 0.2, 0.2, "#8A5A34")
		box("Body", 1.68, 1.75, -0.72, 0.34, 0.5, 0.34, o, -20)
		bar("Eye", { 1.95, 4.4, -1.65 }, { 1.95, 2.75, -1.65 }, 0.07, 0.07, WHITE)
		box("Glow", 1.95, 2.3, -1.65, 0.36, 0.9, 0.62, "#4FD8FF")
		box("Glow", 1.95, 1.7, -1.65, 0.22, 0.5, 0.95, "#1C9BD6")
		pair("Eye", 1.95, 2.52, -1.65, 0.4, 0.18, 0.18, INK)
		box("Fin", 0, 2.35, 1.2, 0.3, 0.9, 0.7, o, 24)
		tail(1.25, 1.25, 0.9, o, "#FFD180", b)
	end

	function MODELS.Snowpup()
		local b, i1, g, h = "#F4FAFF", "#B3E5FC", "#90A4AE", "#3F7FC4"
		-- it rolled down the hill: a snowball with a puppy in it
		box("Body", 0, 1.75, 0.55, 3.5, 2.5, 2.5, "#CBE8F7")
		box("Body", 0, 1.75, 0.55, 2.6, 3.46, 2.4, "#D6EEFA")
		box("Body", 0, 1.75, 0.55, 2.5, 2.4, 3.4, "#C0E1F3")
		box("Body", 0, 0.12, 0.55, 2.0, 0.24, 1.9, i1)
		for _, q in { { 1.78, 2.4, 0.9, 0.9 }, { 1.78, 1.3, 0.2, 0.6 }, { 1.78, 1.2, 1.4, 0.4 } } do
			pair("Body", q[1] - 0.05, q[2], q[3], 0.14, q[4] * 0.6, q[4], WHITE)
		end
		box("Body", 0.7, 3.5, 1.2, 0.9, 0.16, 0.8, WHITE)
		-- head
		chunk(0, 2.6, -1.35, 2.4, 1.9, 1.7, b)
		box("Body", 0.62, 2.85, -2.2, 0.8, 0.96, 0.06, i1)
		face(0.62, 2.82, -2.24, { eye = 0.52 })
		box("Body", 0, 2.2, -2.38, 1.05, 0.6, 0.46, WHITE)
		box("Eye", 0, 2.42, -2.65, 0.46, 0.3, 0.16, INK)
		box("Eye", 0.12, 1.84, -2.5, 0.4, 0.5, 0.16, "#FF7E97")
		pair("Body", 1.34, 2.55, -1.2, 0.36, 1.3, 0.9, g, 0, 0, 12)
		-- knitted hat with a bobble
		box("Body", 0, 3.6, -1.3, 2.1, 0.42, 1.66, WHITE)
		box("Body", 0, 3.98, -1.25, 1.75, 0.46, 1.4, h)
		box("Body", 0, 4.3, -1.2, 1.15, 0.36, 0.95, h)
		box("Body", 0, 4.66, -1.2, 0.56, 0.56, 0.56, WHITE, 0, 45)
		-- paws stick out all round
		pair("Fin", 0.95, 1.0, -1.45, 0.66, 0.62, 0.9, b, -14)
		pair("Eye", 0.95, 1.05, -1.94, 0.34, 0.3, 0.1, PINK, -14)
		pair("Fin", 1.85, 0.75, 1.0, 0.8, 0.62, 0.7, b, 0, 0, 14)
		pair("Eye", 2.27, 0.86, 1.0, 0.08, 0.32, 0.36, PINK, 0, 0, 14)
		tail(2.0, 2.4, 1.05, i1, WHITE, b)
	end

	function MODELS.IceNarwhal()
		local b, f, d = "#A6DDF7", "#4FC3F7", "#1C6FA8"
		chunk(0, 1.65, 0.3, 3.1, 2.3, 3.6, b)
		box("Body", 0, 0.6, 0.1, 2.2, 0.46, 2.9, WHITE)
		box("Body", 0, 1.1, -1.58, 1.9, 0.7, 0.24, WHITE)
		face(0.9, 1.8, -1.53, { eye = 0.54 })
		box("Eye", 0, 1.32, -1.71, 0.5, 0.16, 0.1, d)
		-- long twisted tusk
		for i = 0, 7 do
			local size = 0.9 - i * 0.09
			box(
				"Glow",
				0,
				2.3 + i * 0.24,
				-1.4 - i * 0.4,
				size,
				size,
				0.52,
				if i % 2 == 0 then "#E8FBFF" else "#1E9BE0",
				30,
				0,
				i * 30
			)
		end
		box("Fin", 0, 2.35, -1.3, 1.0, 0.7, 0.7, f, 40)
		-- an iceberg with a lit igloo on its back
		box("Body", 0, 2.85, 0.75, 2.6, 0.34, 2.5, "#E8FAFF")
		box("Body", 0, 3.5, 0.85, 2.2, 1.1, 2.1, WHITE)
		box("Body", 0, 4.2, 0.85, 1.6, 0.6, 1.5, WHITE)
		box("Body", 0, 3.75, 0.85, 2.26, 0.12, 2.16, "#6FBDE4")
		box("Body", 0, 4.22, 0.85, 1.66, 0.12, 1.56, "#6FBDE4")
		box("Body", 0, 3.32, 0.85, 2.26, 0.12, 2.16, "#6FBDE4")
		box("Body", 0, 3.33, -0.35, 1.2, 0.9, 0.5, "#BFE6F8")
		box("Glow", 0, 3.3, -0.6, 0.72, 0.62, 0.06, "#FFB72E")
		pair("Glow", 1.12, 3.54, 0.85, 0.06, 0.32, 0.55, "#FFB72E")
		crystal(1.15, 2.9, -0.2, 0.62, f, "#E8FBFF", -8, -18)
		crystal(-1.15, 2.9, -0.15, 0.5, f, "#E8FBFF", -8, 18)
		crystal(-1.0, 2.9, 1.9, 0.9, f, "#E8FBFF", 18, 14)
		crystal(1.0, 2.9, 1.9, 0.75, f, "#E8FBFF", 18, -14)
		sideFins(1.45, 0.95, -0.3, 1.5, f, WHITE)
		bar("Body", { 0, 1.7, 1.8 }, { 0, 2.2, 2.7 }, 1.0, 1.2, b)
		fluke(2.4, 2.8, 1.3, f, WHITE)
	end

	function MODELS.Yetifin()
		local w, s, f, h = "#F7FCFF", "#CDEBFA", "#81D4FA", "#546E7A"
		-- a fish tail under the fur
		chain("Body", { { 0, 1.4, 0.2 }, { 0, 0.65, 0.5 }, { 0, 0.5, 1.4 }, { 0, 0.85, 2.0 } }, 1.2, 0.7, f, "#5DBCEB")
		tail(1.1, 2.3, 1.2, "#4AB3E8", w, f)
		chunk(0, 2.3, 0, 2.9, 2.2, 2.0, w)
		for i = -1, 1 do
			box("Body", i * 0.85, 1.25 - (1 - math.abs(i)) * 0.14, -0.5, 0.74, 0.8, 0.8, s)
		end
		pair("Body", 0.46, 2.55, -1.0, 0.76, 0.5, 0.14, s)
		chunk(0, 3.8, -0.25, 2.5, 1.8, 1.8, w)
		box("Body", 0, 3.65, -1.14, 1.85, 1.15, 0.2, f)
		face(0.52, 3.85, -1.25, { eye = 0.48 })
		-- blue tongue: it already had a lick
		box("Eye", 0, 3.25, -1.25, 0.9, 0.22, 0.14, h)
		pair("Eye", 0.32, 3.36, -1.3, 0.18, 0.26, 0.12, WHITE)
		box("Eye", 0.05, 3.05, -1.34, 0.4, 0.42, 0.14, "#2F8FE0")
		box("Body", 0, 4.75, -0.5, 1.0, 0.44, 0.9, w, 0, 20)
		bars("Fin", { 0.9, 4.4, -0.2 }, { 1.55, 4.7, -0.25 }, 0.42, 0.42, h, 0.1)
		bars("Fin", { 1.55, 4.7, -0.25 }, { 1.6, 5.3, -0.3 }, 0.32, 0.32, h, 0.1)
		-- a triple scoop in one hand, sprinkles and all
		bar("Body", { 1.35, 2.9, 0 }, { 2.2, 2.2, -0.7 }, 0.9, 0.9, w, 0.4)
		box("Body", 2.3, 2.2, -0.95, 1.0, 0.9, 0.95, f)
		box("Body", 2.3, 1.65, -0.95, 0.42, 0.5, 0.42, "#C98A4B")
		box("Body", 2.3, 2.75, -0.95, 0.7, 0.4, 0.7, "#C98A4B")
		box("Body", 2.3, 2.98, -0.95, 0.95, 0.22, 0.95, "#E0A866")
		box("Body", 2.3, 3.4, -0.95, 1.2, 0.72, 1.15, "#4AB3E8")
		box("Body", 2.3, 4.0, -0.95, 1.05, 0.66, 1.0, "#FFD3E6")
		box("Body", 2.3, 4.55, -0.95, 0.85, 0.6, 0.8, WHITE)
		box("Glow", 2.3, 4.98, -0.95, 0.36, 0.36, 0.36, "#FF4B6E", 0, 45)
		for i, q in { { -0.3, 3.5 }, { 0.3, 3.3 }, { 0.1, 4.1 }, { -0.25, 3.95 } } do
			box(
				"Eye",
				2.3 + q[1],
				q[2],
				if i < 3 then -1.55 else -1.47,
				0.12,
				0.24,
				0.1,
				({ "#FFD23F", "#FF7BE5", "#4FA3FF", "#3DDC6B" })[i],
				0,
				0,
				i * 40
			)
		end
		-- the other fist is up
		bar("Body", { -1.35, 2.9, 0 }, { -2.15, 3.55, -0.3 }, 0.9, 0.9, w, 0.4)
		box("Body", -2.45, 4.1, -0.45, 1.05, 1.0, 0.95, f)
	end

	function MODELS.FrostWolf()
		local b, f, d, g = "#D3EAFB", "#4FC3F7", "#1565C0", "#BDF3FF"
		local hy, hz, fz = quad({
			body = b,
			belly = WHITE,
			hoof = d,
			muzzle = WHITE,
			fin = f,
			tip = d,
			w = 1.7,
			h = 1.5,
			l = 2.6,
			leg = 1.05,
			head = 1.9,
			neck = 0.25,
		})
		face(0.54, hy + 0.2, fz, { eye = 0.46, cheek = false, brow = d })
		box("Body", 0, hy - 0.36, fz - 0.42, 0.9, 0.5, 0.5, WHITE)
		box("Eye", 0, hy - 0.14, fz - 0.68, 0.44, 0.3, 0.16, INK)
		pair("Eye", 0.3, hy - 0.64, fz - 0.52, 0.16, 0.26, 0.16, "#E8FBFF")
		pair("Body", 0.62, hy + 1.2, hz - 0.05, 0.56, 0.9, 0.36, b, 0, 0, -8)
		pair("Fin", 0.62, hy + 1.14, hz - 0.24, 0.3, 0.55, 0.08, d, 0, 0, -8)
		pair("Fin", 0.98, hy - 0.45, hz + 0.15, 0.34, 0.8, 0.7, WHITE, 0, 0, 14)
		-- its mane is a giant snowflake
		local cz = hz + 0.72
		for a = 0, 120, 60 do
			box("Glow", 0, hy + 0.1, cz + a * 0.0004, 0.4, 5.0, 0.26, "#1E9BE0", 0, 0, a)
		end
		for i = 0, 5 do
			local a = i * 60
			local x, y = -math.sin(math.rad(a)), math.cos(math.rad(a))
			for _, side in { -1, 1 } do
				local t = math.rad(a + side * 48)
				box(
					"Glow",
					x * 1.55 - math.sin(t) * 0.45,
					hy + 0.1 + y * 1.55 + math.cos(t) * 0.45,
					cz,
					0.3,
					1.0,
					0.22,
					f,
					0,
					0,
					a + side * 48
				)
			end
			box("Glow", x * 2.5, hy + 0.1 + y * 2.5, cz, 0.5, 0.5, 0.32, g, 0, 0, a + 45)
		end
		crystal(0, 2.45, 0.35, 0.7, f, g, 26)
		crystal(0, 2.4, 0.95, 0.55, f, g, 32)
	end

	function MODELS.IceWyvern()
		local b, w, d, g = "#81D4FA", "#EAF9FF", "#01579B", "#C6F4FF"
		-- two legs and wings for arms
		chunk(0, 2.0, 0.3, 1.8, 1.7, 2.1, b)
		box("Body", 0, 1.85, -0.7, 1.2, 1.3, 0.34, w)
		pair("Body", 0.75, 0.95, 0.5, 0.75, 1.3, 0.95, b)
		pair("Fin", 0.78, 0.18, 0.15, 0.85, 0.36, 1.25, d)
		bar("Body", { 0, 2.4, -0.35 }, { 0, 3.5, -0.9 }, 0.9, 0.95, b, 0.4)
		chunk(0, 4.0, -1.2, 2.0, 1.5, 1.55, b)
		box("Body", 0, 3.72, -2.35, 1.25, 0.52, 0.9, "#A8E4FF")
		box("Body", 0, 3.34, -2.2, 1.05, 0.24, 0.85, w)
		pair("Fin", 0.36, 4.0, -2.6, 0.26, 0.2, 0.3, d)
		pair("Eye", 0.46, 3.42, -2.7, 0.18, 0.32, 0.18, WHITE)
		face(0.6, 4.22, -1.99, { eye = 0.46, cheek = false, brow = d })
		for i = -1, 1 do
			crystal(i * 0.62, 4.6, -0.9, 0.8 - math.abs(i) * 0.12, "#5CC4F5", WHITE, 28, -i * 22)
		end
		-- wings like a frozen roof: long icicles hang from them
		wings(0.75, 2.7, 0.1, 1.35, d, w, "#B3E9FF")
		for i = 0, 3 do
			local x, z = 1.15 + i * 0.68, 0.3 + i * 0.2
			local len = ({ 0.9, 1.35, 1.1, 1.5 })[i + 1]
			pair("Glow", x, 2.75 - len / 2, z, 0.3, len, 0.3, if i % 2 == 0 then "#5CD6FF" else g)
		end
		-- a morning star of ice on its tail
		chain("Fin", { { 0, 1.7, 1.2 }, { 0, 1.2, 1.9 }, { 0, 1.1, 2.6 } }, 0.85, 0.6, b, "#9ADFFC")
		box("Glow", 0, 1.35, 3.2, 1.0, 1.0, 1.0, "#5CD6FF")
		for _, a in { 0, 90, 180, 270 } do
			crystal(0, 1.35, 3.2, 0.62, "#8FE3FF", WHITE, 0, a + 45)
		end
		box("Glow", 0, 1.35, 3.9, 0.36, 0.36, 0.6, WHITE)
	end

	function MODELS.FrostSerpent()
		local b, b2, f, d = "#E1F5FE", "#B8E4F8", "#00B0FF", "#01579B"
		-- it breaks through a sheet of ice: the neck, one coil and the tail are out
		box("Body", 0, 0.2, 0.9, 3.6, 0.4, 6.4, "#8FD6F3")
		box("Body", 0, 0.18, 0.9, 2.8, 0.32, 7.4, "#6FC3EA")
		for _, z in { -0.8, 1.15, 3.35 } do
			box("Eye", 0, 0.4, z, 1.7, 0.08, 1.15, d, 0, 12)
		end
		chain(
			"Body",
			{ { 0, 0.3, -0.7 }, { 0, 1.2, -0.45 }, { 0, 2.15, -0.7 }, { 0, 3.1, -1.25 } },
			1.2,
			1.05,
			b,
			"#9AD3F0"
		)
		chain("Body", {
			{ 0, 0.3, 1.1 },
			{ 0, 1.5, 1.05 },
			{ 0, 2.35, 1.6 },
			{ 0, 2.35, 2.45 },
			{ 0, 1.5, 3.1 },
			{ 0, 0.2, 3.2 },
		}, 0.95, 0.85, b2, "#7FC4EA")
		-- sails of ice
		for _, q in
			{ { 2.75, 1.15, 0.7 }, { 3.15, 2.0, 1.0 }, { 2.7, 2.95, 0.7 }, { 1.4, 0.2, 0.6 }, { 2.4, 0.0, 0.7 } }
		do
			box("Glow", 0, q[1], q[2], 0.28, q[3] * 1.3, q[3] * 0.8, f, 24)
		end
		bar("Body", { 0, 0.3, 4.1 }, { 0, 1.35, 4.3 }, 0.65, 0.65, b, 0.1)
		pair("Glow", 0.5, 1.75, 4.4, 1.15, 0.5, 0.24, f, 0, 0, 34)
		pair("Fin", 0.98, 2.15, 4.41, 0.5, 0.42, 0.32, d, 0, 0, 34)
		-- shards pushed up around the holes
		for _, q in { { 1.15, -1.2, -10, 0.55 }, { 1.2, 0.3, 6, 0.6 }, { 1.2, 2.2, 0, 0.6 }, { 0.95, 3.6, 14, 0.45 } } do
			crystal(q[1], 0.3, q[2], q[4], "#8FE0FA", WHITE, q[3], -24)
			crystal(-q[1], 0.3, q[2] + 0.25, q[4], "#8FE0FA", WHITE, q[3], 24)
		end
		-- dragon head
		chunk(0, 3.75, -1.65, 2.1, 1.6, 1.7, b)
		box("Body", 0, 3.46, -2.8, 1.35, 0.55, 0.95, "#CDEBFA")
		box("Body", 0, 2.95, -2.55, 1.15, 0.26, 1.1, b2, -10)
		pair("Fin", 0.38, 3.78, -3.05, 0.28, 0.2, 0.3, d)
		pair("Eye", 0.52, 3.12, -3.12, 0.18, 0.34, 0.18, WHITE)
		face(0.64, 3.95, -2.52, { eye = 0.48, cheek = false, brow = f })
		pair("Glow", 1.25, 3.95, -1.15, 0.6, 1.2, 0.2, f, 0, -30)
		pair("Fin", 1.58, 4.1, -0.97, 0.36, 0.85, 0.3, d, 0, -30)
		bars("Fin", { 0.6, 4.4, -1.5 }, { 0.95, 5.2, -0.9 }, 0.36, 0.36, d)
		box("Glow", 0, 4.75, -1.4, 0.32, 0.9, 0.55, f, 30)
	end

	function MODELS.Ymir()
		local b, b2, d, g = "#8FD3F2", "#B3E5FC", "#0D47A1", "#7DF0FF"
		chain(
			"Body",
			{ { 0, 2.0, 0.1 }, { 0, 0.95, 0.3 }, { 0.2, 0.6, 1.3 }, { 0, 0.75, 2.2 } },
			1.7,
			0.9,
			b,
			"#5FB4E0"
		)
		fluke(0.95, 2.7, 1.3, d, g)
		chunk(0, 3.0, 0, 3.4, 2.3, 2.0, b)
		box("Fin", 0, 1.9, 0, 2.3, 0.44, 1.7, d)
		pair("Body", 1.95, 3.7, 0, 1.35, 1.1, 1.45, b2, 0, 0, -12)
		crystal(1.95, 4.05, 0.2, 0.7, "#5FB4E0", g, 8, -24)
		crystal(-1.95, 4.05, 0.2, 0.7, "#5FB4E0", g, 8, 24)
		bars("Body", { 2.15, 3.4, 0 }, { 2.55, 2.3, -0.4 }, 0.9, 0.9, b, 0.2)
		pair("Fin", 2.55, 2.22, -0.42, 1.06, 0.3, 1.06, d)
		pair("Body", 2.6, 1.7, -0.55, 1.2, 0.95, 1.2, b2)
		-- ice maul
		bar("Body", { 2.6, 1.0, -0.65 }, { 2.6, 3.9, -1.5 }, 0.32, 0.34, "#6B4A3F")
		box("Glow", 2.6, 4.1, -1.55, 1.15, 1.0, 1.7, g, 17)
		box("Glow", 2.6, 4.1, -1.55, 0.85, 1.25, 1.35, "#D8FBFF", 17)
		chunk(0, 4.65, -0.35, 2.4, 1.7, 1.8, b2)
		face(0.6, 4.85, -1.27, { eye = 0.48, cheek = false, brow = WHITE })
		box("Body", 0, 4.45, -1.38, 0.46, 0.44, 0.38, b)
		box("Fin", 0, 4.0, -1.24, 2.1, 0.58, 0.5, WHITE)
		box("Fin", 0, 3.5, -1.28, 1.6, 0.58, 0.46, "#E3F4FC")
		box("Fin", 0, 3.0, -1.24, 1.0, 0.58, 0.42, WHITE)
		box("Glow", 0, 2.55, -1.2, 0.5, 0.5, 0.38, g)
		-- it wears a whole castle of ice as its crown
		box("Body", 0, 5.6, -0.35, 2.5, 0.5, 2.0, d)
		box("Body", 0, 6.1, -0.35, 1.9, 0.7, 1.5, "#D8F3FF")
		for i = -1, 1 do
			box("Body", i * 0.42, 6.55, -1.0, 0.26, 0.26, 0.24, "#D8F3FF")
		end
		box("Glow", 0, 6.05, -1.12, 0.46, 0.56, 0.08, "#FFD36B")
		pair("Body", 1.05, 6.25, -0.85, 0.7, 1.3, 0.7, "#EFFBFF")
		pair("Body", 1.05, 7.0, -0.85, 0.86, 0.3, 0.86, d)
		pair("Body", 1.05, 7.3, -0.85, 0.46, 0.4, 0.46, "#2F7FD6")
		pair("Glow", 1.05, 6.4, -1.21, 0.22, 0.34, 0.06, "#FFD36B")
		box("Body", 0, 6.9, 0.0, 0.9, 1.4, 0.8, "#EFFBFF")
		box("Body", 0, 7.7, 0.0, 1.1, 0.32, 1.0, d)
		box("Body", 0, 8.02, 0.0, 0.6, 0.42, 0.55, "#2F7FD6")
		box("Glow", 0, 8.4, 0.0, 0.22, 0.46, 0.22, g)
		box("Glow", 0, 7.1, -0.42, 0.26, 0.4, 0.06, "#FFD36B")
	end

	-- 11 Lost Atlantis
	function MODELS.HippocampusFoal()
		local b, b2, d, w, g = "#4DD0E1", "#2FB4C8", "#00838F", "#E8FBFF", "#FFC93C"
		-- a carousel horse of Atlantis: stand, pole and canopy
		box("Body", 0, 0.16, 0.25, 2.2, 0.32, 2.2, g)
		box("Body", 0, 0.4, 0.25, 1.6, 0.24, 1.6, w)
		box("Body", 0, 2.9, 0.25, 0.26, 5.2, 0.26, g)
		box("Body", 0, 5.1, 0.25, 2.8, 0.34, 2.8, d)
		box("Body", 0, 5.42, 0.25, 2.0, 0.34, 2.0, w)
		box("Body", 0, 5.72, 0.25, 1.2, 0.32, 1.2, d)
		box("Glow", 0, 6.05, 0.25, 0.44, 0.44, 0.44, WHITE, 0, 45)
		for i = -1, 1 do
			box("Body", i * 0.92, 4.8, -1.12, 0.72, 0.42, 0.12, if i == 0 then w else g)
			box("Body", i * 0.92, 4.8, 1.62, 0.72, 0.42, 0.12, if i == 0 then w else g)
			pair("Body", 1.37, 4.8, 0.25 + i * 0.92, 0.12, 0.42, 0.72, if i == 0 then w else g)
		end
		-- leaping foal
		chunk(0, 1.95, 0.2, 1.5, 1.4, 2.0, b)
		box("Body", 0, 1.85, -0.78, 0.95, 0.95, 0.2, w)
		bars("Fin", { 0.45, 1.5, -0.6 }, { 0.5, 1.25, -1.35 }, 0.46, 0.46, b, 0.1)
		bars("Fin", { 0.5, 1.3, -1.35 }, { 0.5, 0.65, -1.2 }, 0.42, 0.42, b)
		pair("Fin", 0.5, 0.6, -1.2, 0.54, 0.36, 0.56, d)
		-- shell saddle
		box("Fin", 0, 2.6, 0.25, 1.1, 0.24, 1.1, g)
		pair("Fin", 0.8, 2.1, 0.25, 0.14, 0.9, 0.9, w)
		pair("Glow", 0.88, 2.05, 0.25, 0.1, 0.4, 0.4, "#7DF0FF", 45)
		-- curled fish tail
		chain(
			"Body",
			{ { 0, 1.8, 0.9 }, { 0, 1.2, 1.6 }, { 0, 1.0, 2.3 }, { 0, 1.6, 2.85 }, { 0, 2.3, 2.7 } },
			1.1,
			0.55,
			b,
			b2
		)
		box("Fin", 0, 2.9, 2.45, 0.26, 1.1, 0.75, d, -28)
		box("Fin", 0, 2.85, 3.0, 0.32, 1.0, 0.75, w, 32)
		-- neck, head and fin mane
		box("Body", 0, 2.7, -0.85, 0.9, 1.2, 0.85, b, -20)
		chunk(0, 3.5, -1.45, 1.75, 1.5, 1.5, b)
		box("Body", 0, 3.12, -2.45, 1.0, 0.66, 0.8, w)
		pair("Eye", 0.28, 3.2, -2.87, 0.18, 0.2, 0.08, d)
		face(0.55, 3.7, -2.21, { eye = 0.46 })
		pair("Body", 0.56, 4.4, -1.4, 0.36, 0.5, 0.28, b, 0, 0, -8)
		for i = 0, 3 do
			box("Fin", 0, 4.2 - i * 0.45, -0.95 + i * 0.18, 0.34, 0.75, 0.6, if i % 2 == 0 then d else "#7FE6F2", 32)
		end
	end

	function MODELS.AmphoraOctopus()
		local b, b2, c, d, g = "#FF8A65", "#F2734B", "#FFF3E0", "#BF360C", "#FFC93C"
		-- broken vase, gold runs out of the crack
		box("Body", 0, 0.2, 0, 1.6, 0.4, 1.6, d)
		chunk(0, 1.35, 0, 2.7, 1.9, 2.6, c)
		box("Fin", 0, 1.62, 0, 2.78, 0.3, 2.2, d)
		box("Fin", 0, 1.62, 0, 2.2, 0.3, 2.68, d)
		pair("Fin", 1.4, 1.25, 0, 0.1, 0.34, 0.34, d, 45)
		box("Body", 0, 2.38, 0, 1.6, 0.4, 1.6, c)
		box("Fin", 0, 2.65, 0, 2.1, 0.28, 2.1, d)
		box("Glow", -0.25, 1.55, -1.33, 0.5, 0.5, 0.1, "#FFE27A", 0, 0, 30)
		box("Glow", 0.12, 1.15, -1.33, 0.4, 0.7, 0.1, "#FFE27A", 0, 0, -24)
		for i, q in { { 0.15, 0.16, -1.65 }, { -0.4, 0.14, -1.45 }, { 0.65, 0.13, -1.45 }, { 0.12, 0.42, -1.5 } } do
			box("Body", q[1], q[2], q[3], 0.52, 0.24, 0.52, if i % 2 == 0 then "#FFE27A" else g, 0, i * 27)
		end
		-- octopus with the lid as a hat
		chunk(0, 3.75, 0, 2.6, 2.0, 2.2, b)
		pair("Body", 1.28, 4.0, 0.2, 0.12, 0.42, 0.42, "#FFB59B")
		pair("Body", 1.28, 3.5, -0.4, 0.12, 0.28, 0.28, "#FFB59B")
		face(0.64, 3.85, -1.12, { eye = 0.56, brow = d })
		box("Eye", 0, 3.2, -1.12, 0.42, 0.34, 0.12, "#8E2508")
		box("Fin", 0.1, 4.82, 0, 2.3, 0.28, 2.0, d, 0, 0, -8)
		box("Fin", 0.12, 5.05, 0, 1.5, 0.3, 1.3, c, 0, 0, -8)
		box("Fin", 0.17, 5.35, 0, 0.46, 0.4, 0.46, g, 0, 0, -8)
		-- one arm lifts a trident, one a pearl, two hang over the rim, two behind
		chain("Body", { { 1.0, 2.95, -0.3 }, { 1.9, 2.75, -0.5 }, { 2.3, 3.4, -0.7 } }, 0.55, 0.46, b, b2)
		chain("Body", { { -1.0, 2.95, -0.3 }, { -1.9, 2.8, -0.5 }, { -2.1, 3.6, -0.7 } }, 0.55, 0.46, b, b2)
		box("Body", 2.3, 3.2, -0.75, 0.2, 3.4, 0.2, g)
		box("Body", 2.3, 4.85, -0.75, 1.0, 0.2, 0.22, g)
		for i = -1, 1 do
			box("Glow", 2.3 + i * 0.4, 5.2 + (1 - math.abs(i)) * 0.12, -0.75, 0.24, 0.6, 0.26, "#7DF0FF")
		end
		box("Glow", -2.12, 4.1, -0.75, 0.66, 0.66, 0.66, "#FFC9EE", 0, 45)
		for _, sx in { -1, 1 } do
			chain("Fin", {
				{ sx * 0.8, 2.95, -0.8 },
				{ sx * 1.0, 2.8, -1.5 },
				{ sx * 1.05, 1.9, -1.6 },
				{ sx * 1.35, 1.5, -1.85 },
			}, 0.5, 0.36, b, b2)
			chain("Fin", { { sx * 0.8, 2.95, 0.8 }, { sx * 1.5, 2.7, 1.3 }, { sx * 1.7, 1.8, 1.4 } }, 0.5, 0.4, b, b2)
		end
	end

	function MODELS.SirenBird()
		local b, w, r, g = "#F8BBD0", "#FFF1F5", "#AD1457", "#FFD54F"
		chunk(0, 1.75, 0.3, 1.8, 1.7, 2.0, b)
		box("Body", 0, 1.65, -0.68, 1.2, 1.2, 0.3, w)
		chunk(0, 3.25, -0.4, 2.0, 1.65, 1.6, b)
		face(0.55, 3.45, -1.22, { eye = 0.48 })
		-- she sings
		box("Body", 0, 3.18, -1.45, 0.5, 0.22, 0.56, g)
		box("Body", 0, 2.8, -1.38, 0.42, 0.18, 0.44, "#E0A100", -14)
		box("Eye", 0, 2.98, -1.26, 0.4, 0.26, 0.2, "#8A0F3C")
		-- long hair with a gold band and plumes
		box("Fin", 0, 4.12, -0.3, 1.7, 0.36, 1.5, r)
		pair("Fin", 1.06, 3.0, -0.25, 0.32, 2.0, 0.8, r)
		pair("Fin", 1.1, 1.9, -0.2, 0.38, 0.4, 0.74, "#D81B60")
		box("Fin", 0, 3.0, 0.55, 1.7, 2.1, 0.5, r)
		box("Fin", 0, 4.05, -1.08, 1.8, 0.2, 0.2, g)
		box("Glow", 0, 4.1, -1.2, 0.34, 0.34, 0.14, "#8CF3FF", 0, 0, 45)
		for i = -1, 1 do
			box("Fin", i * 0.34, 4.65, -0.1, 0.3, 0.95, 0.4, if i == 0 then r else "#D81B60", 24, 0, -i * 18)
			box("Glow", i * 0.52, 5.12 - math.abs(i) * 0.06, 0.12, 0.38, 0.38, 0.38, g)
		end
		-- each wing is a harp: gold frame, glowing strings, feathers behind
		bars("Fin", { 0.85, 1.75, 0.3 }, { 2.6, 1.95, 0.55 }, 0.34, 0.36, "#E0A100", 0.1)
		bars("Fin", { 2.6, 1.95, 0.55 }, { 3.0, 4.2, 0.62 }, 0.32, 0.36, g, 0.2)
		bars("Fin", { 1.35, 3.1, 0.35 }, { 2.2, 3.4, 0.5 }, 0.34, 0.34, g, 0.1)
		bars("Fin", { 2.2, 3.4, 0.5 }, { 3.0, 4.2, 0.62 }, 0.34, 0.34, g, 0.1)
		for i = 0, 2 do
			local x = 1.55 + i * 0.42
			local lo, hi = 1.95, 3.1 + i * 0.2
			pair("Glow", x, (lo + hi) / 2, 0.42 + i * 0.05, 0.12, hi - lo, 0.12, "#8CF3FF")
			pair(
				"Fin",
				1.35 + i * 0.6,
				1.3 + i * 0.12,
				0.5 + i * 0.06,
				0.52,
				1.0 - i * 0.1,
				0.22,
				({ w, r, "#D81B60" })[i + 1],
				0,
				0,
				12
			)
		end
		pair("Fin", 0.42, 0.65, 0.3, 0.26, 0.8, 0.26, g)
		pair("Fin", 0.42, 0.13, 0.08, 0.6, 0.26, 0.85, g)
		tail(1.6, 1.5, 1.05, r, g, b)
	end

	function MODELS.CyclopsFish()
		local b, d, c = "#8BC34A", "#33691E", "#F1F8D8"
		chunk(0, 1.8, 0, 2.8, 2.7, 2.7, b)
		box("Body", 0, 0.62, 0.05, 1.8, 0.4, 2.0, c)
		-- the one eye
		box("Eye", 0, 2.3, -1.36, 1.6, 1.36, 0.2, WHITE)
		box("Eye", 0, 2.25, -1.46, 1.08, 1.1, 0.12, "#FFB300")
		box("Eye", 0, 2.25, -1.52, 0.64, 0.84, 0.1, INK)
		box("Eye", -0.2, 2.56, -1.57, 0.32, 0.32, 0.08, WHITE)
		box("Fin", 0, 3.08, -1.38, 1.9, 0.34, 0.42, d, 0, 0, 5)
		box("Eye", 0, 1.3, -1.45, 1.45, 0.26, 0.34, "#E8736B")
		box("Eye", 0, 0.96, -1.4, 1.3, 0.26, 0.34, "#C9554F")
		pair("Eye", 0.4, 1.2, -1.6, 0.24, 0.32, 0.14, WHITE)
		pair("Eye", 1.0, 1.5, -1.37, 0.34, 0.2, 0.1, PINK)
		-- gold torc
		box("Fin", 0, 1.8, 0.35, 2.86, 2.0, 0.26, "#FFD54F")
		box("Fin", 0, 1.8, 0.35, 2.36, 2.8, 0.28, "#FFD54F")
		-- the best sheep of its flock rides on its head
		box("Body", 0, 3.95, 0.25, 1.5, 1.0, 1.5, "#FFFDF2")
		box("Body", 0, 3.95, 0.25, 1.2, 1.25, 1.75, "#F1EBDC")
		pair("Fin", 0.42, 3.3, -0.2, 0.3, 0.44, 0.3, "#4A3B36")
		box("Body", 0, 4.4, -0.8, 0.85, 0.85, 0.65, "#4A3B36")
		box("Body", 0, 4.88, -0.7, 0.75, 0.34, 0.6, "#FFFDF2")
		pair("Fin", 0.58, 4.45, -0.72, 0.42, 0.22, 0.32, "#4A3B36", 0, 0, -20)
		pair("Eye", 0.22, 4.48, -1.14, 0.22, 0.28, 0.08, WHITE)
		pair("Eye", 0.2, 4.45, -1.19, 0.11, 0.18, 0.06, INK)
		box("Eye", 0, 4.18, -1.14, 0.22, 0.12, 0.08, PINK)
		box("Glow", 0, 3.85, -0.72, 0.28, 0.28, 0.2, "#FFD54F")
		-- shepherd's club
		bar("Body", { 1.45, 1.15, -0.5 }, { 2.05, 1.5, -1.0 }, 0.5, 0.7, d, 0.2)
		bar("Body", { 2.0, 0.9, -1.0 }, { 2.2, 2.5, -1.1 }, 0.34, 0.34, "#8A5A34")
		box("Body", 2.27, 2.95, -1.13, 0.72, 1.25, 0.7, "#A5713F", 0, 0, -7)
		pair("Fin", 1.32, 2.4, 0.95, 0.12, 0.4, 0.4, "#B6E37A")
		bar("Fin", { -1.35, 1.1, 0 }, { -2.1, 0.7, 0.25 }, 0.3, 0.8, d, 0.1)
		box("Fin", -2.2, 0.66, 0.3, 0.4, 0.34, 0.66, "#B6E37A")
		tail(1.7, 1.55, 1.35, d, "#B6E37A", b)
	end

	function MODELS.MinotaurShark()
		local b, c, s, g = "#6D4C41", "#B89A8C", "#546E7A", "#FFD54F"
		pair("Fin", 0.66, 1.0, 0.1, 0.9, 1.3, 0.95, b)
		pair("Fin", 0.66, 0.24, -0.02, 1.0, 0.48, 1.25, "#2B1C17")
		box("Fin", 0, 1.8, 0.05, 2.1, 0.46, 1.5, g)
		box("Fin", 0, 1.42, -0.7, 0.75, 0.85, 0.2, "#4DD0E1")
		chunk(0, 2.9, 0, 2.9, 2.0, 1.8, b)
		pair("Body", 0.5, 3.2, -0.92, 0.86, 0.6, 0.16, c)
		box("Fin", 0, 3.7, 1.15, 0.36, 1.9, 1.2, s, 24)
		box("Fin", 0, 4.8, 1.65, 0.3, 1.0, 0.65, "#8FA9B5", 24)
		tail(1.9, 1.05, 1.15, s, "#8FA9B5", b)
		-- bull head
		chunk(0, 4.5, -0.45, 2.1, 1.6, 1.7, b)
		box("Body", 0, 3.95, -1.5, 1.45, 0.8, 0.7, c)
		pair("Eye", 0.4, 4.12, -1.87, 0.28, 0.24, 0.1, "#3A2720")
		pair("Eye", 0.2, 3.76, -1.88, 0.13, 0.4, 0.12, g)
		box("Eye", 0, 3.54, -1.89, 0.53, 0.13, 0.13, g)
		pair("Eye", 0.54, 3.5, -1.7, 0.22, 0.32, 0.2, WHITE)
		face(0.6, 4.65, -1.32, { eye = 0.44, cheek = false, brow = "#3E2723" })
		bars("Fin", { 0.9, 5.0, -0.35 }, { 1.85, 5.15, -0.45 }, 0.5, 0.5, IVORY, 0.1)
		bars("Fin", { 1.85, 5.15, -0.45 }, { 2.05, 5.95, -0.7 }, 0.36, 0.36, IVORY, 0.15)
		-- shield with the plan of its labyrinth
		bar("Body", { -1.5, 3.4, 0 }, { -2.1, 2.5, -0.6 }, 0.85, 0.85, b, 0.4)
		box("Body", -2.0, 2.1, -1.1, 2.3, 1.8, 0.24, g)
		box("Body", -2.0, 2.1, -1.1, 1.8, 2.3, 0.26, g)
		box("Body", -2.0, 2.1, -1.2, 1.7, 1.7, 0.2, "#1E3A44")
		for _, q in
			{
				{ 0, 0.68, 1.36, 0.16 },
				{ -0.6, 0, 0.16, 1.36 },
				{ 0.12, -0.6, 1.28, 0.16 },
				{ 0.62, -0.1, 0.16, 0.9 },
				{ 0.16, 0.28, 0.9, 0.16 },
				{ -0.22, -0.02, 0.16, 0.5 },
			}
		do
			box("Glow", -2.0 + q[1], 2.1 + q[2], -1.33, q[3], q[4], 0.08, "#6FF0FF")
		end
		box("Glow", 0.12 - 2.0, 2.05, -1.33, 0.26, 0.26, 0.1, "#FF5A4B", 0, 0, 45)
		-- double axe
		bar("Body", { 1.5, 3.4, 0 }, { 2.25, 2.5, -0.5 }, 0.85, 0.85, b, 0.4)
		box("Body", 2.35, 2.2, -0.75, 0.95, 0.85, 0.95, b)
		bar("Body", { 2.35, 0.5, -0.8 }, { 2.35, 4.7, -0.8 }, 0.26, 0.26, "#8A5A34")
		for _, sx in { -1, 1 } do
			box("Body", 2.35 + sx * 0.42, 4.1, -0.8, 0.66, 0.8, 0.22, "#8FA9B5")
			box("Body", 2.35 + sx * 0.85, 4.1, -0.8, 0.36, 1.45, 0.26, "#DDE9EF")
		end
		box("Glow", 2.35, 4.1, -0.96, 0.34, 0.34, 0.12, "#6FF0FF", 0, 0, 45)
	end

	function MODELS.Cerberus()
		local b, m, r, g = "#33333F", "#6B5866", "#FF1744", "#FFD54F"
		-- it breaks out through the gate of the underworld
		pair("Body", 2.1, 2.5, 1.5, 0.85, 5.0, 0.95, "#5A5366")
		pair("Body", 2.1, 0.3, 1.5, 1.15, 0.6, 1.25, "#443E50")
		box("Body", 0, 5.3, 1.5, 5.6, 0.7, 1.2, "#443E50")
		box("Body", 0, 5.85, 1.5, 3.4, 0.5, 1.0, "#5A5366")
		box("Glow", 0, 2.6, 1.55, 3.4, 4.8, 0.16, "#D3143A")
		box("Glow", 0, 2.6, 1.55, 2.3, 3.4, 0.24, "#FF7A1E")
		box("Glow", 0, 5.85, 0.98, 0.42, 0.42, 0.12, r, 0, 0, 45)
		pair("Glow", 2.2, 6.0, 1.5, 0.6, 0.7, 0.6, "#FF7A1E", 0, 45)
		pair("Glow", 2.2, 6.45, 1.5, 0.32, 0.5, 0.32, g, 0, 45)
		chunk(0, 1.75, 0.5, 2.1, 1.5, 2.8, b)
		for _, z in { -0.5, 1.0 } do
			pair("Fin", 0.72, 0.7, z, 0.7, 1.2, 0.7, b)
			pair("Fin", 0.72, 0.18, z - 0.08, 0.85, 0.36, 0.95, g)
		end
		bar("Body", { 0, 2.1, -0.3 }, { 0, 3.1, -1.05 }, 1.0, 0.95, b, 0.3)
		bars("Body", { 0.5, 2.0, -0.2 }, { 1.4, 2.3, -1.0 }, 0.9, 0.9, b, 0.3)
		dogHead(0, 3.65, -1.35, 1.35, 0, b, m, r, "#262630", g)
		dogHead(1.7, 2.6, -1.35, 1.2, -24, b, m, r, "#262630", g)
		dogHead(-1.7, 2.6, -1.35, 1.2, 24, b, m, r, "#262630", g)
		tail(1.9, 2.05, 1.1, r, g, b)
	end

	function MODELS.Scylla()
		local b, b2, g, d = "#00897B", "#19A896", "#FFD54F", "#004D40"
		tentacles(5, 0.25, 0.2, { { 0.8, 1.2 }, { 1.8, 0.45 }, { 2.6, 0.75 } }, 0.95, 0.6, b, b2)
		for i = 0, 4 do
			local a = (i + 0.25) / 5 * math.pi * 2
			box("Glow", math.cos(a) * 2.75, 1.05, 0.2 + math.sin(a) * 2.75, 0.36, 0.7, 0.36, g)
		end
		-- the sea monster: a wide maw that glows inside
		chunk(0, 2.35, 0.2, 3.3, 2.5, 2.6, b)
		pair("Glow", 0.82, 3.0, -1.14, 0.62, 0.6, 0.14, g)
		pair("Eye", 0.74, 2.95, -1.21, 0.24, 0.46, 0.1, INK)
		pair("Fin", 0.84, 3.42, -1.2, 0.95, 0.24, 0.3, d, 0, 0, 16)
		box("Glow", 0, 1.95, -1.12, 2.2, 0.85, 0.12, "#7DFFE0")
		for i = 0, 4 do
			box("Eye", -0.84 + i * 0.42, if i % 2 == 0 then 2.22 else 1.7, -1.2, 0.26, 0.4, 0.16, WHITE)
		end
		-- four hounds on long necks instead of hair
		for _, q in { { 0.75, 6.0, -0.45, 0.45 }, { 2.35, 4.6, -0.55, 0.95 } } do
			for _, sx in { -1, 1 } do
				local x, y, z = sx * q[1], q[2], q[3]
				chain("Body", {
					{ sx * q[4], 3.2, 0.5 },
					{ sx * (q[1] + 0.35), (y + 3.0) / 2 + 0.1, 0.75 },
					{ x, y - 0.15, z + 0.4 },
				}, 0.72, 0.62, b2, b)
				box("Body", x, y, z, 1.2, 1.05, 1.1, b2)
				box("Body", x, y - 0.2, z - 0.72, 0.76, 0.5, 0.5, "#A5E3DA")
				box("Eye", x, y - 0.04, z - 0.98, 0.34, 0.24, 0.12, INK)
				for _, e in { -1, 1 } do
					box("Glow", x + e * 0.33, y + 0.2, z - 0.56, 0.28, 0.34, 0.12, g)
					box("Fin", x + e * 0.42, y + 0.68, z + 0.1, 0.34, 0.55, 0.3, d)
				end
			end
		end
	end

	function MODELS.TritonKing()
		local s, t, t2, w, g = "#FFD98A", "#4DD0E1", "#1FA9C0", "#E8FBFF", "#FFC107"
		-- throne: an open scallop shell with a glowing rim
		for i = -3, 3 do
			local a = math.rad(i * 27)
			local len = 3.5 - math.abs(i) * 0.14
			local x, y = math.sin(a), math.cos(a)
			box(
				"Body",
				x * len / 2,
				1.7 + y * len / 2,
				1.25 + (i % 2) * 0.08,
				1.25,
				len,
				0.3,
				if i % 2 == 0 then "#FFC4D6" else "#FFE6EE",
				0,
				0,
				-i * 27
			)
			box("Glow", x * len, 1.7 + y * len, 1.25 + (i % 2) * 0.08, 1.1, 0.34, 0.4, "#FFF3C4", 0, 0, -i * 27)
		end
		box("Body", 0, 1.0, 0.9, 2.6, 0.9, 1.3, "#FFC4D6")
		chain("Body", { { 0, 2.0, 0.1 }, { 0, 1.0, -0.2 }, { -0.3, 0.55, -1.0 }, { -0.7, 0.6, -1.7 } }, 1.4, 0.8, t, t2)
		box("Fin", -1.45, 0.72, -2.2, 1.0, 0.26, 0.7, t, 0, -40)
		box("Fin", -0.5, 0.72, -2.4, 1.0, 0.26, 0.7, g, 0, 50)
		box("Fin", 0, 2.1, 0.05, 1.8, 0.42, 1.45, g)
		box("Glow", 0, 2.1, -0.72, 0.4, 0.4, 0.16, "#7DF0FF", 0, 0, 45)
		chunk(0, 3.05, 0, 2.5, 1.8, 1.5, s)
		box("Fin", 0, 3.0, -0.78, 0.4, 2.0, 0.12, t2, 0, 0, 40)
		pair("Fin", 1.45, 3.65, 0, 1.1, 0.8, 1.2, w, 0, 0, -14)
		bars("Body", { 1.55, 3.4, 0 }, { 2.1, 2.5, -0.35 }, 0.66, 0.66, s, 0.3)
		pair("Body", 2.2, 2.2, -0.5, 0.8, 0.75, 0.8, s)
		-- trident
		box("Body", 2.2, 2.75, -0.62, 0.26, 5.1, 0.26, g)
		box("Body", 2.2, 5.1, -0.62, 1.5, 0.28, 0.32, g)
		for i = -1, 1 do
			box(
				"Glow",
				2.2 + i * 0.6,
				5.7 + (1 - math.abs(i)) * 0.2,
				-0.62,
				0.28,
				1.0 + (1 - math.abs(i)) * 0.4,
				0.28,
				"#7DF0FF"
			)
		end
		-- head, beard, hair, crown
		chunk(0, 4.65, -0.3, 2.0, 1.6, 1.6, s)
		face(0.5, 4.85, -1.11, { eye = 0.44, brow = w })
		box("Fin", 0, 4.12, -1.07, 1.75, 0.46, 0.5, w)
		box("Fin", 0, 3.7, -1.1, 1.15, 0.5, 0.42, "#C9EEF7")
		box("Fin", 0, 3.28, -1.06, 0.6, 0.46, 0.38, w)
		pair("Fin", 1.04, 4.45, -0.2, 0.32, 1.6, 1.3, w)
		box("Fin", 0, 5.52, -0.3, 1.92, 0.4, 1.66, g)
		for i = -1, 1 do
			box("Fin", i * 0.66, 5.95 + (1 - math.abs(i)) * 0.12, -0.85, 0.36, 0.65 + (1 - math.abs(i)) * 0.25, 0.32, g)
		end
		box("Glow", 0, 5.56, -1.15, 0.34, 0.34, 0.12, "#FF4B7D", 0, 0, 45)
	end

	-- 12 Boneyard Abyss
	local BONE, BONE2, DARK, GREEN = "#F5F5DC", "#CFCFB2", "#33332B", "#76FF03"

	function MODELS.Skelefish()
		chunk(0, 1.95, -1.45, 2.2, 2.0, 1.9, BONE)
		sockets(0.6, 2.25, -2.42, 0.66, GREEN)
		-- hanging jaw with a ghost light behind the teeth
		box("Body", 0, 0.62, -1.65, 1.8, 0.36, 1.6, BONE2, -8)
		pair("Body", 0.85, 1.0, -0.95, 0.28, 0.75, 0.5, BONE2)
		box("Glow", 0, 0.98, -1.6, 1.3, 0.5, 1.2, GREEN)
		for i = 0, 3 do
			box("Eye", -0.63 + i * 0.42, 1.2, -2.32, 0.24, 0.42, 0.2, WHITE)
		end
		pair("Eye", 0.4, 0.75, -2.38, 0.24, 0.4, 0.18, WHITE)
		-- a lantern hangs from its forehead
		bar("Fin", { 0, 2.8, -1.3 }, { 0, 4.2, -1.75 }, 0.26, 0.26, BONE2, 0.1)
		bar("Fin", { 0, 4.2, -1.75 }, { 0, 4.3, -2.8 }, 0.24, 0.24, BONE, 0.2)
		box("Fin", 0, 4.0, -2.8, 0.7, 0.18, 0.7, DARK)
		box("Glow", 0, 3.63, -2.8, 0.46, 0.6, 0.46, "#B8FF6B")
		pair("Fin", 0.27, 3.63, -2.8, 0.1, 0.6, 0.56, DARK)
		box("Fin", 0, 3.29, -2.8, 0.7, 0.18, 0.7, DARK)
		-- the comb of a picked fish
		box("Body", 0, 1.95, 1.0, 0.44, 0.44, 3.2, BONE)
		for i = 0, 4 do
			local z, h = -0.05 + i * 0.52, 1.75 - i * 0.24
			local c = if i % 2 == 0 then BONE else BONE2
			box("Fin", 0, 2.05 + h / 2, z + h * 0.16, 0.34, h, 0.32, c, 18)
			box("Fin", 0, 1.85 - h / 2, z + h * 0.16, 0.34, h, 0.32, c, -18)
			box("Glow", 0, 1.95, z + 0.26, 0.5, 0.26, 0.2, GREEN)
		end
		for i = 0, 2 do
			bars(
				"Fin",
				{ 0.95, 1.5, -0.75 },
				{ 1.9 - i * 0.2, 1.3 - i * 0.42, -0.1 + i * 0.15 },
				0.2,
				0.24,
				if i % 2 == 0 then BONE else BONE2
			)
		end
		tail(1.95, 2.6, 1.35, BONE, GREEN, BONE2)
	end

	function MODELS.BonePiggy()
		local p, g = "#FFB3C6", "#FFC93C"
		-- a piggy bank of bone, with the savings on show
		chunk(0, 1.75, 0.5, 2.5, 2.1, 2.9, BONE)
		box("Glow", 0, 1.75, 0.55, 2.56, 1.15, 1.75, GREEN)
		for i = 0, 3 do
			pair("Fin", 1.26, 1.75, -0.2 + i * 0.5, 0.18, 1.45, 0.24, if i % 2 == 0 then BONE else BONE2)
		end
		pair("Fin", 1.28, 2.42, 0.55, 0.2, 0.26, 2.1, BONE)
		pair("Fin", 1.28, 1.1, 0.55, 0.2, 0.26, 2.1, BONE2)
		pair("Body", 1.3, 1.35, 0.3, 0.06, 0.34, 0.42, g)
		pair("Body", 1.3, 1.38, 0.82, 0.06, 0.42, 0.36, "#FFE27A")
		-- a coin drops into the slot
		box("Body", 0, 2.86, 0.6, 0.7, 0.14, 1.5, DARK)
		box("Body", 0, 3.4, 0.6, 0.26, 1.3, 0.9, g)
		box("Body", 0, 3.4, 0.6, 0.28, 0.9, 1.3, g)
		box("Glow", 0, 3.45, 0.6, 0.36, 0.7, 0.24, "#FFF0A0")
		box("Body", 0, 3.0, -0.2, 0.7, 0.2, 0.7, "#FFE27A", 0, 30)
		for _, z in { -0.4, 1.4 } do
			pair("Fin", 0.75, 0.6, z, 0.46, 0.6, 0.46, BONE2)
			pair("Fin", 0.75, 0.18, z - 0.06, 0.66, 0.36, 0.74, p)
		end
		chunk(0, 2.2, -1.4, 2.2, 1.8, 1.5, BONE)
		pair("Eye", 0.6, 2.5, -2.17, 0.54, 0.6, 0.14, "#22221E")
		pair("Glow", 0.6, 2.5, -2.23, 0.28, 0.32, 0.12, GREEN)
		pair("Eye", 0.86, 1.98, -2.16, 0.34, 0.2, 0.1, PINK)
		box("Body", 0, 1.85, -2.3, 1.05, 0.72, 0.5, p)
		pair("Eye", 0.25, 1.87, -2.57, 0.22, 0.32, 0.08, "#A33F5C")
		pair("Body", 0.95, 3.1, -1.3, 0.75, 0.62, 0.3, p, 0, 0, -30)
		-- curly tail with a fin
		bar("Fin", { 0, 2.0, 1.9 }, { 0, 2.35, 2.35 }, 0.28, 0.28, p, 0.1)
		bar("Fin", { 0, 2.35, 2.35 }, { 0, 2.85, 2.1 }, 0.26, 0.26, p, 0.1)
		box("Fin", 0, 2.7, 2.6, 0.22, 0.6, 0.6, BONE2, 45)
	end

	function MODELS.RibEel()
		local b, d, g = "#E0E0C8", "#A3A388", "#3DEB93"
		-- it rears up out of one coil
		local pts: { Point } = {
			{ 0, 4.1, -0.85 },
			{ 0, 3.1, -0.5 },
			{ 0, 2.0, -0.45 },
			{ 0.2, 1.0, -0.4 },
		}
		for i = 1, 7 do
			local a = math.rad(i * 44)
			table.insert(pts, { math.sin(a) * 1.35, 0.72 - i * 0.04, 0.75 - math.cos(a) * 1.3 })
		end
		table.insert(pts, { -1.9, 0.65, -0.55 })
		table.insert(pts, { -2.15, 1.35, -0.75 })
		chain("Body", pts, 0.72, 0.42, b, d)
		for i = 5, 10 do
			local p = pts[i]
			box("Fin", p[1], p[2] + 0.42, p[3], 0.3, 0.5, 0.3, if i % 2 == 0 then d else b, 0, i * 44)
		end
		box("Glow", -2.18, 1.7, -0.78, 0.5, 0.7, 0.5, g, 0, 45)
		-- its ribs open like the hood of a cobra, a ghost light between them
		for i, len in { 1.35, 1.9, 2.05, 1.75, 1.2 } do
			local y = 3.95 - i * 0.5
			bars("Fin", { 0.2, y, -0.5 }, { len, y + 0.4, -0.5 }, 0.26, 0.4, if i % 2 == 0 then d else b)
			pair("Glow", len + 0.05, y + 0.42, -0.5, 0.26, 0.3, 0.44, g)
		end
		pair("Glow", 0.8, 2.7, -0.42, 1.2, 2.5, 0.14, "#1FB56E")
		pair("Glow", 1.5, 2.8, -0.4, 0.6, 1.7, 0.12, "#15965A")
		-- long eel skull
		chunk(0, 4.5, -1.25, 1.9, 1.45, 1.7, b)
		box("Body", 0, 4.25, -2.35, 1.3, 0.55, 0.8, b)
		box("Body", 0, 3.5, -1.95, 1.2, 0.3, 1.5, d, -14)
		box("Glow", 0, 3.85, -1.8, 0.95, 0.46, 1.0, g)
		pair("Eye", 0.5, 3.88, -2.62, 0.2, 0.46, 0.18, WHITE)
		pair("Eye", 0.42, 3.7, -2.45, 0.16, 0.3, 0.16, WHITE)
		pair("Eye", 0.54, 4.78, -2.11, 0.52, 0.56, 0.14, "#22221E")
		pair("Glow", 0.54, 4.78, -2.18, 0.28, 0.3, 0.12, g)
		for i = 0, 1 do
			box("Glow", 0, 5.35 - i * 0.2, -1.35 + i * 0.6, 0.28, 0.85, 0.45, g, 30)
		end
	end

	function MODELS.SkeletonShark()
		local b, d, g = "#EEEED8", "#C2C2A6", "#00E676"
		-- a ghost flame burns in the rib cage
		box("Glow", 0, 1.95, 0.5, 0.9, 1.0, 1.3, g)
		box("Glow", 0, 1.95, 0.5, 0.6, 0.6, 2.2, "#A8FFD0", 0, 0, 45)
		box("Body", 0, 2.95, 0.7, 0.55, 0.46, 3.6, b)
		for i = 0, 3 do
			local z, s = -0.35 + i * 0.68, 1 - i * 0.15
			local c = if i % 2 == 0 then b else d
			pair("Fin", 0.62 * s, 2.9, z, 0.95 * s, 0.32, 0.4, c, 0, 0, -10)
			pair("Fin", 1.16 * s, 2.1 + i * 0.08, z, 0.32, 1.5 * s, 0.38, c)
			pair("Fin", 0.86 * s, 1.24 + i * 0.18, z, 0.7 * s, 0.3, 0.32, c, 0, 0, 24)
		end
		-- huge jaws
		chunk(0, 2.8, -1.5, 2.5, 1.7, 1.8, b)
		box("Body", 0, 2.75, -2.7, 1.9, 0.8, 1.0, b, 8)
		box("Body", 0, 2.95, -3.35, 1.2, 0.5, 0.5, b, 8)
		box("Body", 0, 0.95, -2.15, 2.0, 0.4, 2.0, d, -12)
		pair("Body", 0.98, 1.55, -1.2, 0.36, 1.2, 0.55, d)
		box("Glow", 0, 1.65, -1.55, 1.5, 0.9, 0.9, g)
		for i = 0, 2 do
			pair("Eye", 0.82, 2.18, -2.1 - i * 0.42, 0.24, 0.5, 0.26, WHITE)
			pair("Eye", 0.84, 1.22 - i * 0.07, -1.95 - i * 0.45, 0.22, 0.44, 0.24, WHITE)
		end
		pair("Eye", 0.32, 2.2, -3.12, 0.26, 0.5, 0.24, WHITE)
		pair("Eye", 0.76, 3.3, -2.42, 0.54, 0.56, 0.16, "#22221E")
		pair("Glow", 0.76, 3.3, -2.5, 0.3, 0.32, 0.12, g)
		-- an old harpoon is still stuck in its back
		bar("Fin", { -0.2, 2.9, 0.7 }, { -1.5, 5.0, 1.5 }, 0.2, 0.2, "#7A5236")
		box("Fin", -1.45, 4.9, 1.46, 0.42, 0.4, 0.42, "#8A96A3", 20, 0, 30)
		box("Fin", -0.45, 3.3, 0.85, 0.42, 0.34, 0.42, "#8A96A3", 20, 0, 30)
		-- bone fins
		box("Fin", 0, 3.65, -0.4, 0.34, 1.3, 0.9, b, 24)
		box("Fin", 0, 4.25, -0.05, 0.3, 0.8, 0.55, g, 24)
		bars("Fin", { 1.1, 1.5, -0.5 }, { 2.4, 0.8, 0.35 }, 0.26, 0.5, b)
		bars("Fin", { 1.05, 1.45, 0 }, { 2.0, 0.85, 0.85 }, 0.22, 0.34, d)
		box("Fin", 0, 3.65, 2.85, 0.32, 1.9, 0.65, b, 32)
		box("Fin", 0, 2.35, 2.7, 0.3, 1.1, 0.5, d, -34)
		box("Glow", 0, 4.5, 3.4, 0.36, 0.55, 0.55, g, 32)
	end

	function MODELS.SkeletonCaptain()
		local c, t, g, wood = "#5A2E33", "#3E2723", "#FFD54F", "#7A4E33"
		-- he comes ashore in his ghost dinghy
		box("Body", 0, 0.25, 0.1, 1.7, 0.5, 4.0, "#5C3926")
		pair("Body", 1.15, 0.8, 0.2, 0.34, 0.9, 3.6, wood, 0, 0, -10)
		pair("Body", 0.62, 0.85, -1.95, 1.5, 0.9, 0.34, wood, 0, -34)
		box("Body", 0, 1.0, -2.5, 0.34, 1.5, 0.34, "#5C3926", -10)
		box("Body", 0, 0.85, 2.05, 2.2, 1.1, 0.34, wood)
		pair("Body", 1.25, 1.28, 0.2, 0.42, 0.18, 3.8, g, 0, 0, -10)
		bar("Body", { 0, 1.7, -2.6 }, { 0, 2.3, -2.95 }, 0.2, 0.2, "#5C3926", 0.1)
		box("Fin", 0, 2.35, -3.0, 0.56, 0.16, 0.56, g)
		box("Glow", 0, 2.02, -3.0, 0.42, 0.52, 0.42, GREEN)
		box("Fin", 0, 1.7, -3.0, 0.56, 0.16, 0.56, g)
		pair("Glow", 1.45, 0.75, 0.2, 0.1, 0.34, 0.34, GREEN, 45)
		-- open coat over the ribs
		box("Body", 0, 2.25, 0, 1.3, 1.8, 0.9, DARK)
		box("Fin", 0, 2.25, 0.28, 2.0, 1.95, 0.95, c)
		pair("Fin", 0.86, 2.2, -0.18, 0.5, 2.0, 1.15, c)
		pair("Fin", 0.62, 2.2, -0.77, 0.16, 1.9, 0.12, g)
		for i = 0, 2 do
			box("Fin", 0, 2.85 - i * 0.36, -0.46, 1.0 - i * 0.08, 0.2, 0.14, BONE)
		end
		box("Fin", 0, 2.45, -0.47, 0.2, 1.1, 0.2, BONE)
		pair("Fin", 1.12, 3.15, 0, 0.8, 0.36, 1.0, g)
		-- cutlass up, hook out
		bar("Body", { 1.2, 2.95, 0 }, { 2.0, 3.3, -0.4 }, 0.58, 0.6, c)
		box("Body", 2.15, 3.45, -0.5, 0.52, 0.52, 0.52, BONE)
		box("Body", 2.15, 3.78, -0.55, 0.8, 0.18, 0.62, g)
		bar("Body", { 2.15, 3.8, -0.55 }, { 2.35, 5.4, -0.75 }, 0.42, 0.18, "#DDE6EE")
		box("Glow", 2.46, 5.5, -0.77, 0.34, 0.56, 0.2, "#C6FF8A", 0, 0, -30)
		bar("Body", { -1.2, 2.95, 0 }, { -1.95, 2.3, -0.6 }, 0.58, 0.6, c)
		box("Body", -2.02, 2.2, -0.7, 0.58, 0.32, 0.58, g)
		box("Body", -2.05, 2.55, -0.85, 0.2, 0.6, 0.22, "#DDE6EE")
		box("Body", -2.25, 2.86, -0.85, 0.6, 0.2, 0.24, "#DDE6EE")
		-- skull
		chunk(0, 4.0, -0.25, 2.0, 1.5, 1.6, BONE)
		sockets(0.48, 4.12, -1.07, 0.5, GREEN)
		box("Body", 0, 3.3, -0.55, 1.2, 0.36, 0.9, BONE2)
		pair("Eye", 0.2, 3.42, -1.02, 0.13, 0.26, 0.1, DARK)
		-- tricorn
		box("Fin", 0, 4.8, -0.2, 2.8, 0.3, 2.0, t)
		box("Fin", 0, 5.0, -1.15, 1.9, 0.66, 0.24, t)
		pair("Fin", 1.35, 5.08, -0.05, 0.24, 0.7, 1.8, t, 0, 14, -10)
		box("Fin", 0, 5.2, -0.1, 1.5, 0.75, 1.25, c)
		box("Fin", 0, 5.34, -1.17, 1.96, 0.14, 0.3, g)
		box("Eye", 0, 5.0, -1.3, 0.44, 0.42, 0.1, BONE)
		tail(0.9, 2.4, 0.85, t, g, wood)
	end

	function MODELS.BoneDragon()
		local b, d, g, horn = "#E8E8D0", "#BDBDA2", "#00E676", "#4A4A44"
		-- a cage of ribs around a burning heart
		box("Glow", 0, 1.95, 0.5, 1.1, 1.0, 1.6, g)
		box("Body", 0, 2.75, 0.5, 0.55, 0.46, 2.6, b)
		for i = 0, 2 do
			local z = -0.25 + i * 0.72
			pair("Fin", 0.88, 2.0, z, 0.32, 1.4 - i * 0.12, 0.42, if i % 2 == 0 then b else d)
			pair("Fin", 0.55, 2.68, z, 0.8, 0.32, 0.5, if i % 2 == 0 then b else d)
		end
		for _, z in { -0.45, 1.3 } do
			pair("Fin", 1.0, 1.0, z, 0.62, 1.4, 0.66, d)
			pair("Fin", 1.0, 0.2, z - 0.14, 0.98, 0.42, 1.2, b)
		end
		chain("Body", { { 0, 2.6, -0.6 }, { 0, 3.2, -1.05 }, { 0, 3.95, -1.2 } }, 0.75, 0.65, d, b)
		chain("Body", { { 0, 2.6, 1.8 }, { 0, 2.1, 2.4 }, { 0, 1.75, 3.0 }, { 0, 2.0, 3.6 } }, 0.65, 0.4, b, d)
		box("Glow", 0, 2.2, 3.85, 0.3, 1.05, 1.05, g, 45)
		-- great horned skull with ghost fire in the jaws
		chunk(0, 4.6, -1.55, 2.2, 1.6, 1.7, b)
		box("Body", 0, 4.3, -2.75, 1.5, 0.66, 1.1, b)
		box("Body", 0, 3.45, -2.35, 1.3, 0.32, 1.6, d, -14)
		box("Glow", 0, 3.85, -2.3, 1.0, 0.5, 1.4, g)
		box("Glow", 0, 3.72, -3.25, 0.75, 0.75, 0.6, "#A8FFD0", 0, 0, 45)
		box("Glow", 0, 3.62, -3.75, 1.15, 1.15, 0.6, g)
		box("Glow", 0, 3.62, -3.95, 0.85, 0.85, 0.7, "#A8FFD0", 0, 0, 45)
		pair("Eye", 0.58, 3.86, -3.12, 0.24, 0.5, 0.24, WHITE)
		pair("Eye", 0.62, 4.9, -2.42, 0.6, 0.56, 0.14, "#22221E")
		pair("Glow", 0.62, 4.88, -2.5, 0.32, 0.32, 0.12, g)
		bars("Fin", { 0.7, 5.2, -1.4 }, { 1.4, 5.65, -0.7 }, 0.5, 0.5, horn, 0.1)
		bars("Fin", { 1.4, 5.65, -0.7 }, { 1.5, 6.3, -0.95 }, 0.36, 0.36, horn, 0.15)
		bars("Fin", { 0.95, 4.2, -1.1 }, { 1.5, 4.25, -0.4 }, 0.34, 0.34, horn)
		pair("Glow", 1.52, 6.5, -1.0, 0.34, 0.42, 0.34, g)
		for i = 0, 2 do
			box("Glow", 0, 3.25 - i * 0.05, 0 + i * 0.65, 0.34, 0.95 - i * 0.12, 0.5, g, 26)
		end
		wings(0.75, 3.0, 0.2, 1.55, b, "#0FA85C", "#1CC974", true)
	end

	function MODELS.NecroKraken()
		local b, b2, h = "#5D5D4A", "#77775F", "#E8E8D0"
		tentacles(6, 0.5, 0.1, { { 0.9, 1.7 }, { 1.9, 0.6 }, { 2.75, 0.65 } }, 0.95, 0.62, b, b2)
		for i = 0, 5 do
			local a = (i + 0.5) / 6 * math.pi * 2
			box("Glow", math.cos(a) * 2.95, 1.0, 0.1 + math.sin(a) * 2.95, 0.36, 0.85, 0.36, GREEN, 0, -math.deg(a))
		end
		chunk(0, 3.0, 0.2, 3.1, 2.6, 2.8, b)
		-- a skull mask with a maw under it
		box("Body", 0, 3.45, -1.25, 2.4, 1.35, 0.34, h)
		box("Body", 0, 4.15, -1.1, 1.75, 0.4, 0.44, h)
		box("Body", 0, 2.72, -1.27, 1.5, 0.4, 0.3, h)
		sockets(0.64, 3.5, -1.44, 0.72, GREEN)
		box("Glow", 0, 2.25, -1.2, 1.6, 0.55, 0.2, GREEN)
		for i = 0, 3 do
			box("Eye", -0.54 + i * 0.36, if i % 2 == 0 then 2.45 else 2.36, -1.37, 0.2, 0.44, 0.16, WHITE)
		end
		-- a graveyard grows on its head
		box("Body", 0, 4.4, 0.3, 2.7, 0.24, 2.3, "#4E6B2A")
		for i, q in { { 0.85, -0.45, 1.0, -8 }, { -0.35, -0.6, 0.75, 6 }, { 0.75, 0.95, 0.85, 10 } } do
			box("Body", q[1], 4.45 + q[3] / 2, q[2], 0.72, q[3], 0.28, "#A9B0A2", 0, 0, q[4])
			box(
				"Body",
				q[1] - math.sin(math.rad(q[4])) * q[3] * 0.6,
				4.5 + q[3],
				q[2],
				0.46,
				0.3,
				0.26,
				"#A9B0A2",
				0,
				0,
				q[4]
			)
			box("Eye", q[1], 4.5 + q[3] * 0.6, q[2] - 0.16, 0.12, 0.4, 0.06, DARK, 0, 0, q[4])
			if i == 1 then
				box("Eye", q[1], 4.62 + q[3] * 0.6, q[2] - 0.17, 0.34, 0.12, 0.06, DARK, 0, 0, q[4])
			end
		end
		-- dead tree with a ghost light
		bar("Body", { -0.75, 4.4, 0.7 }, { -0.95, 5.6, 0.7 }, 0.46, 0.46, "#43352C", 0.1)
		bar("Body", { -0.95, 5.5, 0.7 }, { -0.35, 6.4, 0.6 }, 0.32, 0.32, "#43352C", 0.1)
		bar("Body", { -0.95, 5.5, 0.7 }, { -1.75, 6.0, 0.5 }, 0.28, 0.28, "#43352C", 0.1)
		box("Glow", -1.75, 5.55, 0.5, 0.42, 0.56, 0.42, GREEN)
		pair("Fin", 1.75, 3.4, 0.4, 0.6, 1.1, 0.3, b2, 0, -20, -24)
	end

	function MODELS.ReaperOfTheDeep()
		local b, b2, h = "#2B2B36", "#3F3F4E", "#E0E0C8"
		-- a cloak that ends in a ghost tail
		chain("Body", { { 0, 1.9, 0.1 }, { 0, 1.15, 0.35 }, { 0.15, 0.6, 0.95 }, { 0, 0.45, 1.8 } }, 1.8, 0.7, b, b2)
		tail(1.1, 2.2, 1.0, GREEN, "#C6FF8A", b2)
		for i = -1, 1 do
			box("Fin", i * 0.7, 1.2 - math.abs(i) * 0.1, -0.4, 0.56, 1.1, 0.36, if i == 0 then b else b2)
			box("Glow", i * 0.7, 0.62 - math.abs(i) * 0.1, -0.4, 0.34, 0.3, 0.26, GREEN)
		end
		chunk(0, 2.8, 0.05, 2.6, 2.0, 1.7, b)
		box("Fin", 0, 2.0, 0, 2.2, 0.3, 1.74, "#1B1B22")
		for i = 0, 2 do
			box("Fin", 0, 3.2 - i * 0.34, -0.83, 1.15 - i * 0.14, 0.2, 0.14, h)
		end
		-- skulls for shoulders
		pair("Body", 1.45, 3.6, -0.05, 0.95, 0.85, 1.05, h, 0, 0, -10)
		for _, sx in { -1, 1 } do
			for _, e in { -1, 1 } do
				box("Glow", sx * 1.45 + e * 0.22, 3.62, -0.6, 0.24, 0.28, 0.08, GREEN)
			end
		end
		bars("Body", { 1.45, 3.1, 0 }, { 2.15, 2.4, -0.55 }, 0.85, 0.85, b, 0.3)
		pair("Body", 2.3, 2.25, -0.8, 0.52, 0.52, 0.52, h)
		-- hood round a skull
		box("Body", 0, 4.5, 0.1, 2.2, 1.9, 1.4, b)
		box("Body", 0, 5.32, -0.25, 1.8, 0.5, 1.75, b2)
		pair("Body", 1.0, 4.45, -0.5, 0.34, 1.6, 1.15, b2)
		box("Body", 0, 5.5, 0.6, 0.95, 0.65, 0.9, b, 30)
		box("Body", 0, 4.45, -0.55, 1.6, 1.35, 0.7, h)
		box("Body", 0, 3.74, -0.63, 1.05, 0.4, 0.6, "#C6C6AC")
		sockets(0.4, 4.58, -0.92, 0.5, GREEN)
		for i = -1, 1 do
			box("Eye", i * 0.26, 3.86, -0.92, 0.11, 0.26, 0.1, DARK)
		end
		-- the great scythe
		box("Body", 2.3, 3.4, -0.84, 0.26, 5.8, 0.26, "#7A5236")
		box("Body", 2.3, 6.2, -0.84, 0.5, 0.5, 0.5, h)
		bar("Glow", { 2.2, 6.35, -0.86 }, { 1.0, 6.85, -0.95 }, 0.8, 0.16, GREEN, 0.1)
		bar("Glow", { 1.0, 6.85, -0.95 }, { -0.3, 6.75, -1.05 }, 0.62, 0.18, GREEN, 0.1)
		bar("Glow", { -0.3, 6.75, -1.05 }, { -1.4, 6.1, -1.15 }, 0.4, 0.2, "#C6FF8A", 0.1)
		-- the hourglass runs out
		box("Body", -2.3, 2.5, -1.15, 0.95, 0.2, 0.7, "#7A5236")
		box("Body", -2.3, 1.1, -1.15, 0.95, 0.2, 0.7, "#7A5236")
		box("Glow", -2.3, 2.15, -1.15, 0.6, 0.5, 0.5, "#D9FFB0")
		box("Glow", -2.3, 1.8, -1.15, 0.26, 0.4, 0.26, GREEN)
		box("Glow", -2.3, 1.45, -1.15, 0.6, 0.5, 0.5, GREEN)
	end

	return MODELS
end
