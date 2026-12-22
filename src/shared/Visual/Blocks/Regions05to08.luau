--!strict
-- Block models of the animals of these ocean regions (Config/Eggs order). Kit: Blocks/Kit.

type P = { number }

return function(k: any): { [string]: () -> () }
	local kTube = k.tube
	local featherWings = k.featherWings
	local tiltedWings = k.tiltedWings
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
	local crystal = k.crystal
	local eyesAt = k.eyesAt
	local WHITE = k.WHITE
	local INK = k.INK

	local MODELS: { [string]: () -> () } = {}

	-- face with a bright iris behind the black eye, so it reads on a dark body
	local function eyes(x: number, y: number, z: number, s: number, iris: string, opts: any?)
		local o = opts or {}
		o.eye = s
		pair("Eye", x, y, z + 0.03, s * 1.5, s * 1.75, 0.12, iris)
		face(x, y, z, o)
	end

	-- one box from p to q
	local function seg(name: string, p: P, q: P, w: number, h: number, color: string)
		local dx, dy, dz = q[1] - p[1], q[2] - p[2], q[3] - p[3]
		local len = math.sqrt(dx * dx + dy * dy + dz * dz)
		box(
			name,
			(p[1] + q[1]) / 2,
			(p[2] + q[2]) / 2,
			(p[3] + q[3]) / 2,
			w,
			h,
			len + math.min(w, h) * 0.6,
			color,
			math.deg(math.atan2(-dy, dz)),
			math.deg(math.asin(dx / len))
		)
	end

	-- chain of boxes through the points, w0 thick at the start and w1 at the end; colors alternate
	local function tube(name: string, points: { P }, w0: number, w1: number, c1: string, c2: string?)
		for i = 1, #points - 1 do
			local w = w0 + (w1 - w0) * (i - 1) / math.max(1, #points - 2)
			seg(name, points[i], points[i + 1], w, w, if i % 2 == 0 and c2 then c2 else c1)
		end
	end

	-- 5 Twilight Waters
	function MODELS.Lanternfish()
		local b, f, g, l = "#3F4FA0", "#252C66", "#7CF3FF", "#7484DC"
		chunk(0, 1.5, -1.05, 2.3, 2.3, 1.5, b)
		box("Body", 0, 0.5, -1.15, 1.5, 0.5, 1.38, l)
		eyes(0.52, 1.8, -1.81, 0.48, "#CFF9FF", { mouth = INK })
		-- the body is the glass of a lantern: glow, bars, two caps and a handle
		box("Glow", 0, 1.45, 0.5, 1.75, 1.74, 1.8, g)
		for _, z in { -0.12, 1.1 } do
			pair("Fin", 0.84, 1.45, z, 0.2, 1.78, 0.2, f)
		end
		pair("Glow", 0.88, 1.35, 0.49, 0.12, 0.62, 0.62, WHITE, 45)
		pair("Glow", 0.9, 1.75, 0.49, 0.1, 0.34, 0.34, WHITE, 45)
		chunk(0, 1.45, 1.6, 2.05, 2.05, 0.7, b)
		box("Fin", 0, 2.45, 0.5, 1.4, 0.3, 2.0, f)
		box("Fin", 0, 2.95, -0.2, 0.28, 0.9, 0.28, l)
		box("Fin", 0, 2.95, 1.2, 0.28, 0.9, 0.28, l)
		box("Fin", 0, 3.45, 0.5, 0.34, 0.3, 1.7, l)
		tail(1.45, 2.1, 1.1, f, g, b)
		sideFins(1.02, 0.8, -0.8, 1.2, f, l)
	end

	function MODELS.GlowBat()
		local b, f, a, pearl = "#6A50B4", "#35236E", "#B388FF", "#FFE45C"
		chunk(0, 2.35, 0, 2.14, 1.9, 1.7, b)
		box("Body", 0, 1.95, -0.8, 1.2, 0.72, 0.36, "#A08ADF")
		eyes(0.52, 2.7, -0.87, 0.46, pearl)
		box("Eye", 0, 2.24, -1.0, 0.34, 0.22, 0.16, f)
		pair("Eye", 0.22, 1.66, -0.95, 0.18, 0.36, 0.14, WHITE)
		-- radar ears
		pair("Body", 0.78, 3.7, -0.1, 0.95, 1.3, 0.4, b, 0, 0, -16)
		pair("Glow", 0.78, 3.65, -0.31, 0.52, 0.9, 0.1, a, 0, 0, -16)
		pair("Fin", 1.02, 4.5, -0.1, 0.5, 0.44, 0.34, f, 0, 0, -16)
		-- wings of glowing glass between dark bones
		pair("Fin", 1.5, 3.0, 0.1, 1.6, 0.32, 0.34, f, 0, -10, 34)
		pair("Fin", 2.75, 3.1, 0.3, 1.5, 0.3, 0.32, f, 0, -10, -20)
		for i, h in { 1.3, 1.75, 1.25 } do
			local x, top = 0.85 + i * 0.66, 2.75 + (if i == 2 then 0.38 else i * 0.02)
			pair("Glow", x, top - h / 2, i * 0.12, 0.6, h, 0.14, if i == 2 then "#C04DFF" else "#8A4DFF", 0, -10)
			pair("Fin", x + 0.35, top - h / 2 - 0.1, 0.03 + i * 0.12, 0.17, h + 0.3, 0.24, f, 0, -10)
		end
		-- the pearl it carries
		pair("Fin", 0.42, 1.2, -0.2, 0.3, 0.7, 0.36, f, 0, 0, -8)
		box("Glow", 0, 0.62, -0.2, 0.86, 1.2, 0.86, pearl)
		box("Glow", 0, 0.62, -0.2, 1.2, 0.84, 0.84, pearl)
		box("Glow", 0, 0.62, -0.2, 0.8, 0.8, 1.2, "#FFF3B0")
		tail(2.1, 1.05, 0.95, f, a, b)
	end

	function MODELS.Owlfish()
		local b, f, c, d, gold = "#A5764F", "#5E3B28", "#EBCB94", "#7E5338", "#FFC93C"
		-- a scholar on a pile of books
		for i, cover in { "#B3303A", "#2F7F8C" } do
			box("Fin", 0, 0.3 + (i - 1) * 0.56, 0.2, 3.1, 0.56, 2.4, cover, 0, i * 14 - 20)
			box("Fin", 0, 0.3 + (i - 1) * 0.56, 0.2, 3.18, 0.32, 2.3, "#FFF6E0", 0, i * 14 - 20)
		end
		pair("Fin", 0.55, 1.25, -0.75, 0.6, 0.28, 0.6, "#FF9F1C")
		chunk(0, 2.5, 0.2, 2.4, 2.4, 1.9, b)
		box("Body", 0, 2.35, -0.72, 1.6, 1.8, 0.3, c)
		chunk(0, 4.15, 0.05, 2.9, 1.8, 2.0, b)
		pair("Body", 1.15, 5.15, 0, 0.6, 0.8, 0.5, f, 0, 0, -24)
		-- round glasses
		pair("Fin", 0.68, 4.2, -1.0, 1.2, 1.2, 0.2, gold)
		pair("Eye", 0.68, 4.2, -1.08, 0.94, 0.94, 0.2, "#FFF6E0")
		box("Fin", 0, 4.35, -1.05, 0.3, 0.2, 0.2, gold)
		face(0.62, 4.2, -1.21, { eye = 0.44, cheek = false })
		box("Eye", 0, 3.72, -1.2, 0.42, 0.62, 0.5, "#FF9F1C", 12)
		-- mortarboard
		box("Fin", 0, 5.15, 0.05, 1.6, 0.45, 1.4, "#2B2A3D")
		box("Fin", 0, 5.45, 0.05, 2.5, 0.2, 2.3, "#3A3852", 0, 12)
		box("Fin", -1.1, 5.2, -0.95, 0.14, 0.7, 0.14, gold)
		box("Glow", -1.1, 4.8, -0.95, 0.28, 0.36, 0.28, gold)
		-- wings hold a book of light
		pair("Fin", 1.35, 2.6, -0.1, 0.4, 1.8, 1.4, d, 18, 0, 12)
		pair("Fin", 1.1, 1.95, -1.15, 0.5, 0.5, 1.0, f)
		pair("Fin", 0.55, 1.9, -1.55, 1.15, 0.16, 1.3, "#6B3FE8", 24, 0, 14)
		pair("Glow", 0.52, 2.03, -1.6, 1.0, 0.16, 1.15, "#FFF1C9", 24, 0, 14)
		tail(2.0, 1.35, 1.1, d, c, b)
	end

	function MODELS.VampireSquid()
		local b, f, p, g, wood = "#B3182F", "#4A0A18", "#FF5574", "#7CF3FF", "#4A3038"
		-- it rises out of its coffin
		box("Fin", 0, 2.7, 1.25, 3.0, 5.4, 0.6, wood)
		box("Fin", 0, 3.5, 1.25, 3.7, 2.0, 0.56, wood)
		box("Fin", 0, 2.75, 0.98, 2.4, 4.7, 0.2, "#7A1030")
		box("Fin", 0, 3.5, 1.0, 3.1, 1.5, 0.2, "#7A1030")
		box("Fin", 2.45, 2.7, 0.35, 0.3, 5.0, 1.9, wood, 0, 28)
		box("Glow", 2.6, 3.7, 0.3, 0.32, 1.2, 0.3, "#FFC93C", 0, 28)
		box("Glow", 2.6, 3.8, 0.3, 0.32, 0.3, 0.9, "#FFC93C", 0, 28)
		chunk(0, 3.75, -0.15, 2.3, 2.0, 1.9, b)
		box("Body", 0, 4.9, 0.05, 1.5, 0.6, 1.3, b)
		-- slick black hair with a point, ear fins
		box("Fin", 0, 4.62, -0.2, 2.36, 0.5, 1.98, "#1E0A14")
		box("Fin", 0, 4.42, -1.1, 0.7, 0.7, 0.16, "#1E0A14", 0, 0, 45)
		pair("Fin", 1.35, 4.65, 0.1, 0.9, 0.65, 0.26, b, 0, -14, 36)
		pair("Glow", 1.35, 4.65, -0.05, 0.55, 0.32, 0.1, p, 0, -14, 36)
		eyes(0.54, 3.85, -1.12, 0.42, g, { brow = f })
		box("Eye", 0, 3.18, -1.1, 1.0, 0.16, 0.1, f)
		pair("Eye", 0.32, 2.96, -1.14, 0.2, 0.4, 0.14, WHITE)
		-- cape: a high collar, the web between the arms
		pair("Fin", 1.3, 3.0, 0.25, 0.3, 1.9, 1.6, f, 0, 0, -20)
		pair("Fin", 1.14, 3.0, 0.2, 0.1, 1.5, 1.4, p, 0, 0, -20)
		box("Body", 0, 2.2, -0.05, 1.8, 1.1, 1.5, b)
		box("Fin", 0, 1.75, 0.0, 2.7, 0.8, 1.9, f)
		box("Glow", 0, 2.45, -0.86, 0.42, 0.42, 0.14, p, 0, 0, 45)
		for i = -2, 2 do
			box(
				"Fin",
				i * 0.62,
				0.95,
				-0.75 + math.abs(i) * 0.12,
				0.52,
				1.6,
				0.5,
				if i % 2 == 0 then b else f,
				14,
				0,
				i * 9
			)
			box("Glow", i * 0.78, 0.2, -1.0 + math.abs(i) * 0.12, 0.42, 0.36, 0.5, p)
		end
	end

	function MODELS.MoonWolf()
		local b, c, f, g = "#88A5CC", "#E3F2FD", "#3C5278", "#FFF27A"
		chunk(0, 1.75, 0.5, 1.5, 1.3, 2.4, b)
		chunk(0, 1.9, -0.55, 1.8, 1.6, 1.3, b)
		legs(0.52, { -0.65, 1.3 }, 1.4, 0.5, b, f)
		-- ruff in two layers, head, ears
		box("Body", 0, 2.1, -1.05, 1.96, 1.5, 0.6, c)
		pair("Body", 0.95, 2.0, -0.95, 0.5, 1.2, 0.5, c, 0, 0, 16)
		box("Body", 0, 1.35, -1.2, 0.8, 0.8, 0.5, c, -14)
		box("Fin", 0, 3.15, -0.8, 1.3, 0.9, 0.5, f, 18)
		chunk(0, 2.75, -1.6, 1.9, 1.5, 1.3, b)
		box("Body", 0, 2.4, -2.45, 0.85, 0.55, 0.7, c)
		box("Eye", 0, 2.64, -2.83, 0.42, 0.3, 0.2, INK)
		face(0.56, 2.95, -2.26, { eye = 0.4 })
		pair("Body", 0.62, 3.7, -1.5, 0.68, 0.7, 0.4, b, 0, 0, -10)
		pair("Fin", 0.7, 4.15, -1.5, 0.4, 0.45, 0.36, f, 0, 0, -10)
		pair("Glow", 0.62, 3.65, -1.72, 0.3, 0.4, 0.06, g, 0, 0, -10)
		box("Glow", 0, 3.3, -2.27, 0.3, 0.3, 0.12, g, 0, 0, 45)
		-- its tail is the crescent moon
		for i = 0, 8 do
			local deg = -85 + i * 24
			local a = math.rad(deg)
			local w = 0.85 - math.abs(i - 4) * 0.15
			box(
				"Glow",
				0,
				3.1 + math.sin(a) * 1.25,
				1.75 + math.cos(a) * 1.25,
				0.44 - math.abs(i - 4) * 0.03,
				0.68,
				w,
				g,
				-deg
			)
		end
		pair("Fin", 0.22, 3.3, 2.95, 0.06, 0.32, 0.32, "#E3C94E")
		pair("Fin", 0.22, 2.55, 2.75, 0.06, 0.22, 0.22, "#E3C94E")
		-- moon phases on the flanks, fins on the elbows
		for i = 0, 2 do
			pair("Glow", 0.75, 1.95, 0.25 + i * 0.45, 0.1, 0.36, 0.12 + i * 0.1, g)
		end
		sideFins(0.85, 1.5, -0.5, 0.9, f, b)
	end

	function MODELS.SpermWhale()
		local b, f, c, squid = "#6F7A98", "#3D455E", "#C3CBDC", "#F0567E"
		chunk(0, 2.75, -1.5, 2.8, 2.6, 3.2, b)
		box("Fin", 0, 4.02, -1.6, 1.7, 0.3, 2.0, f)
		chunk(0, 2.5, 0.9, 2.3, 2.0, 2.4, b)
		chunk(0, 2.75, 2.3, 1.4, 1.3, 1.5, b)
		box("Body", 0, 3.3, 2.75, 0.95, 1.4, 0.9, b, 24)
		fluke(4.0, 2.7, 1.6, b, f)
		face(0.86, 2.95, -3.12, { eye = 0.44, brow = f, cheek = false })
		-- long jaw, hanging open
		box("Eye", 0, 1.75, -1.3, 1.7, 0.3, 2.7, "#D0607C")
		box("Body", 0, 0.6, -1.45, 1.5, 0.45, 3.1, c, -17)
		for i = 0, 3 do
			pair("Eye", 0.6, 0.5 + i * 0.18, -2.6 + i * 0.6, 0.22, 0.5, 0.24, WHITE)
		end
		-- the squid that fights back
		box("Fin", 0, 1.25, -2.95, 1.1, 0.95, 0.9, squid)
		pair("Eye", 0.27, 1.4, -3.42, 0.4, 0.46, 0.08, WHITE)
		pair("Eye", 0.27, 1.34, -3.47, 0.2, 0.26, 0.08, INK)
		for _, sx in { -1, 1 } do
			tube("Fin", {
				{ sx * 0.5, 1.15, -3.0 },
				{ sx * 1.2, 1.35, -3.4 },
				{ sx * 1.55, 2.2, -2.8 },
				{ sx * 1.5, 3.2, -2.3 + sx * 0.3 },
			}, 0.36, 0.28, squid, "#FF8FAB")
		end
		pair("Fin", 0.25, 0.45, -3.3, 0.26, 0.9, 0.26, "#FF8FAB", -12, 0, 8)
		-- old scars and harpoons
		pair("Fin", 1.41, 2.9, -0.9, 0.08, 0.14, 1.1, c, 24)
		pair("Fin", 1.41, 2.5, -0.7, 0.08, 0.14, 0.8, c, 24)
		for _, sx in { -1, 1 } do
			local z = 0.6 + sx * 0.5
			seg("Fin", { sx * 0.4, 3.2, z }, { sx * 1.0, 5.0, z + 0.7 }, 0.2, 0.2, "#8A5A34")
			box("Fin", sx * 0.54, 3.62, z + 0.16, 0.4, 0.3, 0.4, c, 20, 0, -sx * 18)
		end
		sideFins(1.05, 1.7, 0.3, 1.7, f, b)
	end

	function MODELS.NineTailFox()
		local o, c, v, g = "#FF8A1F", "#FFF3E0", "#6B3FE8", "#B388FF"
		-- nine tails in a fan, a foxfire on every tip
		for i = 0, 8 do
			local deg = -80 + 20 * i
			local a = math.rad(deg)
			local z = 1.3 + (i % 2) * 0.3
			local r = if i % 2 == 0 then 2.75 else 2.35
			local s = math.sin(a)
			box(
				"Fin",
				s * r * 0.5,
				1.5 + math.cos(a) * r * 0.5,
				z,
				0.74,
				r * 0.95,
				0.5,
				if i % 2 == 0 then o else "#F26F0C",
				0,
				0,
				-deg
			)
			box("Fin", s * r * 0.98, 1.5 + math.cos(a) * r * 0.98, z, 0.8, 0.46, 0.56, c, 0, 0, -deg)
			box(
				"Glow",
				s * (r + 0.5),
				1.5 + math.cos(a) * (r + 0.5),
				z,
				0.6,
				0.6,
				0.44,
				if i % 2 == 0 then g else v,
				0,
				0,
				45 - deg
			)
		end
		chunk(0, 1.4, 0.3, 1.7, 2.0, 1.7, o)
		box("Body", 0, 1.5, -0.55, 1.2, 1.3, 0.4, c)
		pair("Fin", 0.46, 0.6, -0.68, 0.48, 1.1, 0.48, o)
		pair("Fin", 0.46, 0.17, -0.8, 0.54, 0.32, 0.62, v)
		pair("Fin", 0.92, 0.5, 0.35, 0.5, 0.9, 1.1, o)
		-- shrine rope with a bell
		box("Fin", 0, 2.2, -0.25, 1.75, 0.34, 1.6, "#E8313A")
		box("Glow", 0, 2.0, -1.1, 0.46, 0.46, 0.3, "#FFC93C")
		chunk(0, 3.1, -0.45, 2.0, 1.5, 1.5, o)
		pair("Body", 0.96, 2.8, -0.55, 0.46, 0.6, 0.8, c, 0, 0, 22)
		box("Body", 0, 2.7, -1.4, 0.8, 0.46, 0.6, c)
		box("Eye", 0, 2.9, -1.73, 0.34, 0.24, 0.14, INK)
		pair("Body", 0.66, 4.15, -0.35, 0.64, 1.0, 0.4, o, 0, 0, -10)
		pair("Glow", 0.66, 4.08, -0.57, 0.32, 0.6, 0.08, g, 0, 0, -10)
		face(0.55, 3.25, -1.21, { eye = 0.4 })
		-- a festival mask pushed to the side
		box("Fin", -1.08, 3.75, -0.7, 0.24, 0.95, 0.95, WHITE, -14)
		box("Fin", -1.1, 4.3, -0.98, 0.2, 0.36, 0.3, "#E8313A", -14)
		box("Fin", -1.1, 4.42, -0.42, 0.2, 0.36, 0.3, "#E8313A", -14)
		box("Fin", -1.2, 3.7, -0.75, 0.1, 0.16, 0.7, "#E8313A", -14)
	end

	function MODELS.EclipseSerpent()
		local b, b2, g, o = "#2B2A3D", "#3A3852", "#FFD23F", "#FF6A00"
		local path = {
			{ 0, 4.1, -1.1 },
			{ 0, 3.1, -0.6 },
			{ 0, 2.1, -0.65 },
			{ 0.25, 1.2, -1.0 },
			{ 1.2, 0.65, -0.95 },
			{ 1.9, 0.6, -0.1 },
			{ 1.75, 0.6, 0.95 },
			{ 0.7, 0.6, 1.6 },
			{ -0.6, 0.6, 1.55 },
			{ -1.7, 0.65, 0.95 },
			{ -2.2, 1.1, 0.0 },
			{ -2.4, 2.0, -0.45 },
		}
		tube("Body", path, 1.25, 0.6, b, b2)
		-- glowing rings
		for i = 1, #path - 1 do
			local p, q = path[i], path[i + 1]
			local w = 1.33 - (i - 1) * 0.065
			local dx, dy, dz = q[1] - p[1], q[2] - p[2], q[3] - p[3]
			local len = math.sqrt(dx * dx + dy * dy + dz * dz)
			box(
				"Glow",
				(p[1] + q[1]) / 2,
				(p[2] + q[2]) / 2,
				(p[3] + q[3]) / 2,
				w,
				w,
				0.16,
				if i % 2 == 0 then o else g,
				math.deg(math.atan2(-dy, dz)),
				math.deg(math.asin(dx / len))
			)
		end
		-- the tail holds up a small moon
		box("Glow", -2.45, 2.75, -0.6, 0.95, 0.66, 0.66, "#FFF3C4")
		box("Glow", -2.45, 2.75, -0.6, 0.66, 0.95, 0.62, "#FFF3C4")
		-- the eclipse behind its head, corona and all
		for i = 0, 11 do
			local a = i * 30
			local r = math.rad(a)
			local h = if i % 3 == 0 then 1.4 else 0.8
			local at = 1.45 + h / 2
			box(
				"Glow",
				-math.sin(r) * at,
				4.8 + math.cos(r) * at,
				-0.55,
				0.5,
				h,
				0.18,
				if i % 3 == 0 then g else o,
				0,
				0,
				a
			)
		end
		box("Glow", 0, 4.8, -0.67, 2.75, 2.75, 0.2, g)
		box("Glow", 0, 4.8, -0.62, 2.9, 2.9, 0.2, o, 0, 0, 45)
		box("Body", 0, 4.8, -0.74, 2.2, 2.2, 0.2, INK, 0, 0, 45)
		box("Body", 0, 4.8, -0.78, 2.1, 2.1, 0.2, INK)
		chunk(0, 4.55, -1.6, 1.8, 1.4, 1.7, b)
		box("Body", 0, 4.15, -2.6, 1.25, 0.65, 0.8, b2)
		box("Eye", 0, 3.98, -3.01, 1.1, 0.12, 0.06, g)
		pair("Eye", 0.42, 3.72, -2.85, 0.18, 0.4, 0.18, WHITE)
		eyes(0.5, 4.75, -2.46, 0.38, g, { cheek = false, brow = o })
		pair("Glow", 0.7, 5.4, -1.6, 0.3, 0.95, 0.34, g, 18, 0, -20)
		box("Glow", 0, 5.3, -2.0, 0.3, 0.6, 0.6, o, 20)
	end

	-- 6 Midnight Trench
	function MODELS.Anglerfish()
		local b, l, red, f, g = "#7A4B45", "#B27B6C", "#A3203A", "#43282A", "#8CFFF0"
		chunk(0, 2.2, 0.2, 3.3, 2.9, 3.1, b)
		box("Body", 0, 0.7, -0.75, 3.4, 0.95, 2.5, l)
		box("Eye", 0, 1.6, -1.32, 2.6, 0.9, 0.2, red)
		pair("Eye", 1.2, 1.7, -1.75, 0.36, 1.2, 0.32, WHITE)
		pair("Eye", 0.42, 1.45, -1.75, 0.34, 0.7, 0.32, WHITE)
		for i = -1, 1 do
			box("Eye", i * 0.8, 1.85, -1.55, 0.32, 0.8 - math.abs(i) * 0.15, 0.24, WHITE)
		end
		eyes(0.78, 2.72, -1.36, 0.42, "#FFE9A8", { cheek = false })
		-- it went fishing itself: bucket hat, rod, and a light bulb for bait
		box("Fin", 0, 3.6, 0.0, 3.6, 0.22, 3.4, "#D9C48C")
		box("Fin", 0, 4.1, 0.1, 2.5, 0.9, 2.3, "#D9C48C")
		box("Fin", 0, 3.84, 0.1, 2.58, 0.3, 2.38, red)
		box("Fin", -1.33, 4.1, -0.2, 0.16, 0.7, 0.3, "#FFC93C", 24)
		seg("Fin", { 0, 4.3, -0.6 }, { 0, 5.5, -1.8 }, 0.26, 0.26, "#8A5A34")
		seg("Fin", { 0, 5.5, -1.8 }, { 0, 5.75, -2.8 }, 0.2, 0.2, "#8A5A34")
		box("Fin", 0.28, 4.75, -1.05, 0.4, 0.5, 0.5, f, 45)
		box("Fin", 0, 5.35, -2.85, 0.1, 0.8, 0.1, WHITE)
		box("Fin", 0, 4.9, -2.85, 0.46, 0.34, 0.46, "#8C97A8")
		box("Glow", 0, 4.35, -2.85, 1.0, 0.7, 0.76, g)
		box("Glow", 0, 4.35, -2.85, 0.76, 1.0, 0.72, g)
		box("Glow", 0, 4.35, -2.85, 0.66, 0.66, 1.0, "#D8FFF9")
		pair("Glow", 1.62, 2.4, 0.3, 0.1, 0.36, 0.36, g, 45)
		pair("Glow", 1.62, 1.9, 0.9, 0.1, 0.28, 0.28, g, 45)
		sideFins(1.5, 1.4, 0.2, 1.4, f, l)
		tail(2.2, 2.0, 1.4, f, l, b)
	end

	function MODELS.ArmadilloFish()
		local b, f, c, g = "#B98A72", "#6D4534", "#F0D9C8", "#FFC46B"
		-- a dome of thick plates that fan out over a dark body
		chunk(0, 1.4, 0.45, 2.2, 1.9, 2.4, f)
		for i = -2, 2 do
			local deg = i * 34
			local a = math.rad(deg)
			local cy, cz = 1.2 + math.cos(a) * 1.3, 0.5 + math.sin(a) * 1.35
			local w = 2.0 - math.abs(i) * 0.1
			box("Body", 0, cy, cz, w, 0.7, 0.72, b, deg)
			box("Fin", 0, cy + math.cos(a) * 0.36, cz + math.sin(a) * 0.36, 0.7, 0.36, 0.5, f, deg)
			box("Glow", 0, cy + math.cos(a) * 0.6, cz + math.sin(a) * 0.6, 0.3, 0.3, 0.3, g, deg, 45)
			-- each plate steps down the side
			local h = cy * 0.62
			pair("Body", w * 0.5 + 0.12, cy * 0.62, 0.5 + math.sin(a) * 1.15, 0.36, h, 0.6, if i % 2 == 0 then b else c)
		end
		-- head under a visor
		chunk(0, 1.35, -1.6, 1.7, 1.45, 1.3, c)
		box("Fin", 0, 2.12, -1.6, 1.85, 0.36, 1.4, b)
		box("Fin", 0, 2.1, -2.3, 0.56, 0.6, 0.24, f)
		box("Glow", 0, 2.12, -2.45, 0.26, 0.26, 0.1, g, 0, 0, 45)
		box("Body", 0, 0.98, -2.45, 0.72, 0.52, 0.6, c)
		box("Eye", 0, 1.16, -2.79, 0.4, 0.3, 0.16, INK)
		face(0.52, 1.5, -2.26, { eye = 0.4 })
		pair("Fin", 0.74, 2.6, -1.3, 0.48, 0.85, 0.3, b, 0, 0, -14)
		-- digging claws
		legs(0.78, { -0.75, 1.35 }, 0.6, 0.55, f, f)
		pair("Eye", 0.62, 0.2, -1.32, 0.24, 0.34, 0.6, WHITE)
		pair("Eye", 1.0, 0.2, -1.32, 0.24, 0.34, 0.6, WHITE)
		tail(1.2, 1.95, 1.1, b, c, f)
	end

	function MODELS.RhinoFish()
		local b, d, l, f, horn = "#7D9DB8", "#6485A2", "#D6E2EA", "#34495A", "#FFF3D6"
		local hy, hz, fz = quad({
			body = b,
			belly = l,
			hoof = f,
			w = 2.4,
			h = 1.9,
			l = 2.7,
			leg = 0.75,
			head = 2.0,
			neck = -0.45,
			fin = f,
			tip = l,
		})
		chunk(0, hy - 0.35, fz - 0.3, 1.7, 1.1, 1.0, d)
		pair("Eye", 0.5, hy - 0.45, fz - 0.82, 0.26, 0.26, 0.1, INK)
		face(0.68, hy + 0.35, fz, { eye = 0.42, cheek = false, brow = f })
		pair("Fin", 0.85, hy + 1.15, hz + 0.2, 0.55, 0.7, 0.3, b, 0, 0, -16)
		pair("Eye", 0.85, hy + 1.13, hz + 0.02, 0.28, 0.42, 0.06, "#F2B8B8", 0, 0, -16)
		-- its horn is a drill: turned blocks that get smaller, on a steel collar
		local up = math.rad(52)
		local function drill(name: string, at: number, w: number, h: number, color: string, turn: number)
			box(name, 0, hy + math.sin(up) * at, fz - 0.35 - math.cos(up) * at, w, h, w, color, -38, turn)
		end
		drill("Fin", 0.35, 1.05, 0.3, f, 0)
		for i, w in { 0.9, 0.74, 0.58, 0.42 } do
			drill("Fin", 0.3 + i * 0.42, w, 0.46, if i % 2 == 0 then "#E0B565" else horn, i * 30)
		end
		drill("Glow", 2.4, 0.24, 0.55, "#FFD76A", 0)
		-- riveted plates
		for i, z in { -0.45, 0.3, 1.0 } do
			box("Fin", 0, 1.75, z, 2.62, 1.7, 0.44, if i == 2 then f else d)
			pair("Glow", 1.32, 2.25, z, 0.08, 0.24, 0.24, "#FFD76A")
			pair("Glow", 1.32, 1.3, z, 0.08, 0.24, 0.24, "#FFD76A")
		end
		box("Fin", 0, 2.75, 0.3, 0.5, 0.36, 1.9, f)
	end

	function MODELS.DumboOctopus()
		local c, d, p = "#FF8FBD", "#D9558F", "#FFE0EE"
		-- a hot air balloon that pilots itself
		chunk(0, 4.3, 0, 3.1, 2.8, 3.0, c)
		box("Body", 0, 5.75, 0, 1.5, 0.3, 1.5, d)
		pair("Fin", 0.95, 4.35, 0.25, 0.5, 2.96, 2.1, p)
		pair("Fin", 1.5, 4.3, 0.2, 0.3, 1.7, 0.7, p)
		box("Fin", 0, 2.95, 0, 2.0, 0.4, 1.9, d)
		face(0.7, 4.2, -1.52, { eye = 0.52, mouth = "#A83468" })
		-- ears flap like wings
		pair("Fin", 2.1, 5.1, 0.1, 1.5, 0.9, 0.3, c, 0, -12, 34)
		pair("Fin", 2.75, 5.6, 0.22, 0.7, 1.3, 0.32, d, 0, -12, 34)
		pair("Fin", 2.15, 5.1, -0.1, 1.0, 0.5, 0.1, p, 0, -12, 34)
		-- arms hold the basket
		for _, z in { -0.75, 0.75 } do
			for _, sx in { -1, 1 } do
				tube(
					"Fin",
					{ { sx * 0.9, 2.8, z }, { sx * 1.15, 2.0, z * 1.15 }, { sx * 0.95, 1.1, z * 1.1 } },
					0.34,
					0.28,
					c,
					d
				)
			end
		end
		box("Fin", 0, 0.65, 0, 1.8, 1.1, 1.7, "#B9824E")
		box("Fin", 0, 1.2, 0, 2.0, 0.24, 1.9, "#8A5A34")
		box("Fin", 0, 0.65, 0, 1.88, 0.2, 1.78, "#8A5A34")
		box("Glow", 0, 2.55, 0.3, 0.5, 0.6, 0.5, "#FFB347")
		pair("Fin", 1.0, 0.4, 0, 0.3, 0.6, 0.45, "#E8D3A8")
		-- the passenger
		box("Fin", 0, 1.6, -0.1, 0.85, 0.75, 0.9, "#5CC8F0")
		box("Fin", 0, 2.05, 0.05, 0.2, 0.36, 0.5, "#2F86C8", 20)
		pair("Fin", 0.55, 1.6, 0, 0.36, 0.2, 0.36, "#2F86C8", 0, 0, 30)
		eyesAt(0, 0.22, 1.68, -0.6, 0.24)
	end

	function MODELS.GoblinShark()
		local b, c, f, red, gold = "#F58CA0", "#FFE3E7", "#A84A62", "#A3203A", "#FFD23F"
		chunk(0, 1.75, 0.7, 1.9, 1.7, 2.3, b)
		box("Body", 0, 0.9, 0.5, 1.3, 0.4, 2.0, c)
		tail(1.8, 2.0, 1.25, f, b, b)
		chunk(0, 2.25, -0.85, 2.5, 1.7, 1.8, b)
		eyes(0.74, 2.65, -1.76, 0.44, "#FFE45C", { cheek = false, brow = f })
		-- long goblin nose
		box("Body", 0, 2.25, -2.2, 0.85, 0.6, 1.2, b)
		box("Body", 0, 2.1, -2.9, 0.62, 0.52, 0.8, b, -14)
		box("Fin", 0, 1.88, -3.3, 0.46, 0.46, 0.5, f, -30)
		-- jaws that shoot forward
		box("Eye", 0, 1.35, -1.8, 1.7, 0.85, 1.1, red)
		box("Body", 0, 0.65, -1.95, 1.9, 0.45, 1.5, c)
		for i = -2, 2 do
			box("Eye", i * 0.36, 1.02 + math.abs(i) * 0.06, -2.55, 0.24, 0.42 + math.abs(i) * 0.12, 0.22, WHITE)
		end
		pair("Eye", 0.62, 1.72, -2.36, 0.22, 0.44, 0.2, WHITE)
		-- huge ears, one with a gold ring
		pair("Body", 1.85, 2.85, -0.9, 1.5, 1.0, 0.28, b, 0, -14, 20)
		pair("Body", 2.65, 3.2, -0.7, 0.9, 0.6, 0.3, f, 0, -14, 28)
		pair("Fin", 1.85, 2.85, -1.06, 1.1, 0.55, 0.08, c, 0, -14, 20)
		for _, sx in { -1, 1 } do
			box("Glow", sx * 2.0, 2.2, -0.95, 0.46, 0.46, 0.16, gold, 0, 0, 45)
		end
		-- the loot on its back
		box("Fin", 0, 1.75, 0.7, 2.02, 1.82, 0.26, "#6D4534")
		chunk(0, 3.1, 0.75, 1.8, 1.4, 1.6, "#A8754C")
		box("Fin", 0, 3.8, 0.75, 1.35, 0.24, 1.25, "#6D4534")
		box("Glow", 0, 3.95, 0.75, 1.1, 0.24, 1.0, gold)
		box("Glow", 0.3, 4.2, 0.6, 0.6, 0.6, 0.2, gold, 0, 20, 30)
		box("Glow", -0.3, 4.2, 0.85, 0.46, 0.46, 0.46, "#6BF7E0", 0, 45, 20)
		sideFins(0.9, 1.1, 0.2, 1.3, f, b)
	end

	function MODELS.ColossalSquid()
		local b, p, f, y, st = "#D81B66", "#FF80AB", "#7A0F3C", "#FFC93C", "#5A6475"
		-- the submarine it caught
		chunk(0, 1.1, -0.5, 2.0, 1.8, 5.2, y)
		box("Fin", 0, 1.1, -1.9, 2.1, 1.88, 0.3, st)
		box("Fin", 0, 1.1, -3.08, 1.3, 1.1, 0.2, st)
		box("Glow", 0, 1.1, -3.16, 0.95, 0.76, 0.2, "#38C6FF")
		box("Fin", 0, 2.1, -2.4, 0.8, 0.5, 0.9, "#E0343F")
		box("Fin", 0, 2.6, -2.4, 0.2, 0.8, 0.2, st)
		box("Fin", 0, 2.95, -2.55, 0.3, 0.3, 0.6, st)
		pair("Glow", 1.02, 1.2, -2.45, 0.1, 0.46, 0.46, "#38C6FF", 45)
		box("Fin", 0, 1.25, 2.05, 0.5, 0.5, 0.5, st)
		box("Fin", 0, 1.25, 2.3, 1.7, 0.4, 0.14, st, 0, 0, 30)
		box("Fin", 0, 1.25, 2.3, 1.7, 0.4, 0.14, st, 0, 0, 120)
		-- squid on top
		chunk(0, 3.1, 0.2, 2.3, 1.5, 1.9, b)
		eyes(0.62, 3.25, -0.77, 0.5, "#FFD23F", { cheek = false, brow = f })
		chunk(0, 4.8, 0.15, 2.0, 2.2, 1.7, b)
		box("Body", 0, 6.1, 0.2, 1.2, 0.7, 1.0, f)
		pair("Fin", 1.15, 5.5, 0.3, 1.1, 1.1, 0.3, p, 0, 0, 45)
		for i = 0, 2 do
			box("Glow", 0, 4.3 + i * 0.5, -0.74, 1.0 - i * 0.24, 0.2, 0.1, "#FFD0E2")
		end
		-- arms squeeze the hull
		for i, z in { -1.0, -0.1, 0.9 } do
			for _, sx in { -1, 1 } do
				tube("Fin", {
					{ sx * 0.8, 2.75, z * 0.7 },
					{ sx * 1.4, 1.9, z },
					{ sx * 1.2, 0.7, z + 0.1 },
					{ sx * 0.45, 0.2, z + 0.2 },
				}, 0.5, 0.36, if i == 2 then p else b, if i == 2 then b else p)
			end
		end
		-- two hunting arms
		for _, sx in { -1, 1 } do
			tube("Fin", { { sx * 1.0, 3.0, -0.2 }, { sx * 2.3, 3.2, -0.6 }, { sx * 2.8, 4.6, -0.6 } }, 0.42, 0.36, f)
			box("Fin", sx * 2.9, 5.1, -0.65, 0.8, 1.2, 0.4, p, 0, 0, -sx * 12)
			box("Glow", sx * 2.9, 5.1, -0.87, 0.36, 0.8, 0.1, "#FFD0E2", 0, 0, -sx * 12)
		end
	end

	function MODELS.ShadowPanther()
		local b, l, v, g, pale = "#2B2450", "#43387A", "#8A5CFF", "#00E5FF", "#C04DFF"
		chunk(0, 1.65, 0.6, 1.5, 1.3, 2.8, b)
		chunk(0, 1.8, -0.5, 1.8, 1.55, 1.4, b)
		legs(0.52, { -0.75, 1.55 }, 1.3, 0.5, b, v)
		-- a mane of shadow fire
		for i = -3, 3 do
			local a = i * 32
			local r = math.rad(a)
			local h = if i % 2 == 0 then 1.35 else 1.0
			box(
				"Glow",
				-math.sin(r) * 1.15,
				2.35 + math.cos(r) * 1.1,
				-0.95,
				0.56,
				h,
				0.34,
				if i % 2 == 0 then v else pale,
				0,
				0,
				a
			)
		end
		chunk(0, 2.4, -1.7, 1.95, 1.55, 1.4, b)
		box("Body", 0, 2.0, -2.5, 1.0, 0.55, 0.5, l)
		box("Eye", 0, 2.2, -2.77, 0.38, 0.22, 0.12, v)
		pair("Eye", 0.3, 1.62, -2.6, 0.17, 0.42, 0.17, WHITE)
		eyes(0.54, 2.62, -2.41, 0.38, g, { cheek = false, brow = v })
		pair("Body", 0.68, 3.35, -1.65, 0.58, 0.62, 0.34, b, 0, 0, -10)
		pair("Glow", 0.68, 3.3, -1.84, 0.28, 0.34, 0.08, g, 0, 0, -10)
		-- claw marks that glow, fire on the spine
		for i = 0, 2 do
			pair("Glow", 0.77, 1.75, 0.45 + i * 0.36, 0.1, 0.95 - i * 0.12, 0.17, g, 28)
			box(
				"Glow",
				0,
				2.6 - i * 0.06,
				0.2 + i * 0.6,
				0.26,
				0.85 - i * 0.1,
				0.34,
				if i % 2 == 0 then pale else v,
				38
			)
		end
		tube("Body", { { 0, 1.9, 1.8 }, { 0, 1.75, 2.6 }, { 0, 2.4, 3.2 }, { 0, 3.3, 3.3 } }, 0.46, 0.38, b, l)
		-- tail fin of flame that breaks up into sparks
		box("Glow", 0, 3.95, 3.0, 0.26, 1.15, 0.5, v, -32)
		box("Glow", 0, 3.95, 3.6, 0.26, 1.15, 0.5, v, 32)
		box("Glow", 0, 3.85, 3.3, 0.32, 0.8, 0.4, g)
	end

	function MODELS.MedusaJelly()
		local b, d, l, stone, gold = "#12C95C", "#17713A", "#7BF08F", "#C3BBAE", "#FFD54F"
		chunk(0, 4.0, 0.1, 2.7, 1.9, 2.4, b)
		box("Body", 0, 3.75, -1.15, 1.9, 1.5, 0.3, l)
		face(0.5, 3.8, -1.32, { eye = 0.42, color = gold, brow = d, cheek = false })
		box("Eye", 0, 3.22, -1.32, 0.7, 0.16, 0.1, d)
		pair("Eye", 0.24, 3.06, -1.33, 0.14, 0.24, 0.1, WHITE)
		-- tiara
		box("Fin", 0, 4.62, -1.12, 2.1, 0.26, 0.4, gold)
		box("Glow", 0, 4.85, -1.2, 0.46, 0.46, 0.26, "#5CFFE0", 0, 0, 45)
		-- snakes for hair
		for i, q in
			{
				{ 1.0, 2.35, 5.1, -1.0 },
				{ -1.0, -2.35, 5.0, -1.0 },
				{ 0.7, 1.25, 6.4, -0.7 },
				{ -0.7, -1.2, 6.5, -0.7 },
				{ 0, 0, 6.0, -1.1 },
			}
		do
			local c = if i % 2 == 0 then b else "#3BDB6E"
			tube("Fin", {
				{ q[1], 4.7, 0.1 },
				{ q[2] * 1.05, (4.7 + q[3]) / 2 + 0.1, 0.5 },
				{ q[2], q[3], q[4] + 0.6 },
			}, 0.52, 0.44, c, d)
			box("Fin", q[2], q[3] + 0.1, q[4], 0.72, 0.5, 0.85, l)
			eyesAt(q[2], 0.2, q[3] + 0.2, q[4] - 0.44, 0.17)
		end
		-- collar and arms
		box("Fin", 0, 2.85, 0.1, 3.0, 0.5, 2.6, d)
		box("Glow", 0, 2.62, 0.1, 2.3, 0.2, 2.0, gold)
		for i = -1, 1 do
			box("Fin", i * 0.75, 1.4, 0.7, 0.5, 2.6, 0.5, if i == 0 then d else b, -6, 0, i * 6)
		end
		-- a fish that looked at her
		box("Fin", 0, 0.25, -1.2, 2.6, 0.5, 1.5, "#9E968A")
		box("Fin", 0.2, 1.2, -1.2, 1.5, 0.85, 0.8, stone)
		box("Fin", 0.2, 1.2, -1.2, 1.0, 1.25, 0.76, stone)
		box("Fin", -0.95, 1.5, -1.2, 0.8, 0.4, 0.4, stone, 0, 0, -40)
		box("Fin", -0.95, 0.95, -1.2, 0.8, 0.4, 0.4, stone, 0, 0, 40)
		box("Fin", 0.15, 1.95, -1.2, 0.7, 0.4, 0.36, "#9E968A", 0, 0, 14)
		box("Fin", 0.55, 1.4, -1.62, 0.32, 0.36, 0.1, "#5B554C")
		box("Fin", 0.95, 1.0, -1.2, 0.2, 0.26, 0.6, "#5B554C")
		box("Fin", -0.05, 1.05, -1.65, 0.5, 0.3, 0.16, "#9E968A", 0, 0, 24)
	end

	-- 7 Abyssal Kingdom
	function MODELS.ElephantFish()
		local b, d, f, w, ice = "#A0AABD", "#8D98AD", "#5F7698", "#F2F4F8", "#9FE4FF"
		local hy, hz, fz = quad({
			body = b,
			belly = d,
			hoof = w,
			w = 1.9,
			h = 1.65,
			l = 2.6,
			leg = 0.8,
			head = 1.9,
			fin = f,
			tip = "#C5D4EA",
		})
		face(0.6, hy + 0.2, fz, { eye = 0.42 })
		-- ears are fish fins: web, pink inside, three rays
		pair("Fin", 1.6, hy + 0.15, hz - 0.1, 1.5, 1.8, 0.22, b, 0, -18, 8)
		pair("Fin", 1.6, hy + 0.12, hz - 0.25, 1.05, 1.3, 0.1, "#FFB6C6", 0, -18, 8)
		for i, a in { 42, 6, -30 } do
			local r = math.rad(a)
			pair(
				"Fin",
				1.55 + math.cos(r) * 1.0,
				hy + 0.15 + math.sin(r) * 1.0,
				hz + 0.1 + i * 0.02,
				0.85,
				0.32,
				0.3,
				f,
				0,
				-18,
				a
			)
		end
		-- raised trunk that blows a fountain
		tube("Body", {
			{ 0, hy - 0.25, fz + 0.1 },
			{ 0, hy - 0.55, fz - 0.65 },
			{ 0.45, hy - 0.25, fz - 1.2 },
			{ 1.2, hy + 0.6, fz - 1.15 },
		}, 0.66, 0.5, b, d)
		local tx, ty, tz = 1.25, hy + 0.8, fz - 1.15
		box("Fin", tx, ty, tz, 0.62, 0.22, 0.62, d)
		box("Glow", tx, ty + 0.5, tz, 0.3, 0.9, 0.3, ice)
		for _, sx in { -1, 1 } do
			box("Glow", tx + sx * 0.36, ty + 0.95, tz, 0.72, 0.26, 0.28, ice, 0, 0, sx * 20)
			box("Glow", tx + sx * 0.78, ty + 0.75, tz, 0.24, 0.56, 0.26, WHITE, 0, 0, sx * 12)
		end
		box("Glow", tx, ty + 1.05, tz, 0.44, 0.44, 0.44, WHITE, 0, 45)
		pair("Fin", 0.6, hy - 0.55, fz - 0.35, 0.28, 0.28, 0.85, WHITE, 18)
		dorsal(2.4, 0.4, 1.0, f)
		pair("Fin", 0.96, 1.75, 0.6, 0.08, 0.5, 0.5, "#C5D4EA", 45)
	end

	function MODELS.Fangtooth()
		local b, d, a, red = "#6B3A50", "#3A1D2C", "#A7657F", "#B0233E"
		chunk(0, 2.35, 1.0, 2.3, 3.0, 2.6, b)
		-- a mouth as big as the body: skull, throat and a jaw that sticks out
		box("Body", 0, 3.3, -0.75, 2.6, 1.25, 2.1, b)
		box("Body", 0, 3.95, -0.6, 2.0, 0.4, 1.6, d)
		box("Eye", 0, 1.9, -0.35, 2.1, 1.7, 0.4, red)
		pair("Body", 1.14, 1.9, -0.35, 0.34, 1.8, 0.8, b)
		box("Body", 0, 0.5, -0.95, 2.8, 0.8, 2.7, a)
		box("Eye", 0, 0.94, -1.0, 2.2, 0.16, 2.2, red)
		-- the fangs are a cage
		pair("Eye", 1.12, 2.05, -2.05, 0.4, 2.5, 0.36, WHITE, 0, 0, -3)
		pair("Eye", 1.05, 3.4, -2.04, 0.24, 0.5, 0.24, WHITE)
		pair("Eye", 0.52, 1.35, -2.08, 0.26, 1.1, 0.26, WHITE)
		pair("Eye", 0.78, 2.4, -1.66, 0.26, 1.0, 0.24, WHITE)
		-- and a small fish sits in it
		box("Glow", 0, 1.75, -1.15, 0.72, 0.66, 0.8, "#FFD23F")
		box("Glow", 0, 2.2, -1.1, 0.16, 0.36, 0.44, "#FF9F1C")
		eyesAt(0, 0.19, 1.86, -1.57, 0.2)
		box("Eye", 0, 1.58, -1.57, 0.18, 0.16, 0.1, INK)
		face(0.52, 3.36, -1.84, { eye = 0.4, color = "#FFD23F", cheek = false, brow = d })
		pair("Eye", 0.5, 3.3, -1.93, 0.18, 0.32, 0.1, INK)
		for i = 0, 4 do
			local h = 1.0 - math.abs(i - 1.5) * 0.14
			box("Fin", 0, 4.1 - i * 0.12, -0.2 + i * 0.52, 0.3, h, 0.36, if i % 2 == 0 then a else d, 26)
		end
		for i = 0, 2 do
			pair("Fin", 1.16, 3.0 - i * 0.6, 0.75 + (i % 2) * 0.62, 0.1, 0.42, 0.42, d)
		end
		sideFins(1.15, 1.5, 0.7, 1.2, d, a)
		tail(2.3, 2.5, 1.25, d, a, b)
	end

	function MODELS.SeaLion()
		local b, m, m2, c, g = "#F0AC48", "#9C4A12", "#B95F1C", "#FFE3AC", "#FFD54F"
		-- a seal that sits up
		chunk(0, 1.45, -0.35, 1.8, 2.1, 1.7, b)
		box("Body", 0, 1.35, -1.1, 1.15, 1.5, 0.3, c)
		chunk(0, 0.95, 1.05, 1.8, 1.45, 2.2, b)
		chunk(0, 0.7, 2.35, 1.3, 0.95, 1.1, b)
		fluke(0.65, 2.9, 1.2, m2, g)
		pair("Fin", 1.4, 0.55, -0.6, 1.3, 0.28, 0.85, m2, 0, -24, -24)
		pair("Fin", 1.95, 0.28, -0.32, 0.4, 0.32, 0.75, g, 0, -24, -24)
		-- mane in two layers
		chunk(0, 2.8, -0.71, 2.9, 2.7, 0.9, m)
		for i = 0, 7 do
			local a = (i + 0.5) / 8 * math.pi * 2
			box(
				"Fin",
				math.cos(a) * 1.4,
				2.8 + math.sin(a) * 1.3,
				-1.05,
				0.8,
				0.8,
				0.5,
				if i % 2 == 0 then m2 else g,
				0,
				0,
				45 + i * 45
			)
		end
		chunk(0, 2.75, -1.35, 1.75, 1.6, 1.3, b)
		box("Body", 0, 2.4, -2.15, 0.95, 0.6, 0.5, c)
		box("Eye", 0, 2.66, -2.42, 0.44, 0.3, 0.16, "#5A2A0E")
		face(0.52, 2.95, -2.01, { eye = 0.42 })
		pair("Body", 0.7, 3.62, -1.3, 0.5, 0.5, 0.34, b)
		-- the ball it balances
		box("Fin", 0, 4.5, -1.2, 1.12, 1.12, 1.12, WHITE, 0, 25)
		box("Fin", 0, 4.5, -1.2, 1.44, 0.76, 0.76, "#E8413A", 0, 25)
		box("Fin", 0, 4.5, -1.2, 0.76, 0.76, 1.44, "#3B9BFF", 0, 25)
		box("Glow", 0, 4.5, -1.2, 0.76, 1.44, 0.76, g, 0, 25)
	end

	function MODELS.GhostShark()
		local b, d, f, dark, g = "#E4EEFA", "#C6D6EE", "#8FA6D0", "#2B3560", "#7CF3FF"
		chunk(0, 2.5, -0.6, 2.8, 2.5, 2.4, b)
		box("Body", 0, 3.6, -0.6, 1.7, 0.5, 1.6, b)
		-- hollow eyes with a light inside, small pointed nose, howling grin
		pair("Eye", 0.72, 3.0, -1.82, 0.72, 0.86, 0.16, dark)
		pair("Glow", 0.72, 2.92, -1.9, 0.36, 0.46, 0.12, g)
		pair("Eye", 0.72, 3.55, -1.86, 0.86, 0.24, 0.24, f, 0, 0, 18)
		box("Body", 0, 2.62, -2.0, 0.62, 0.4, 0.7, d)
		box("Eye", 0, 1.88, -1.82, 1.9, 0.95, 0.16, dark)
		for i = -2, 2 do
			box("Eye", i * 0.38, 2.18, -1.95, 0.26, 0.46 - math.abs(i) * 0.05, 0.18, WHITE)
		end
		for i = -1, 1 do
			box("Eye", i * 0.42, 1.56, -1.95, 0.26, 0.36, 0.18, WHITE)
		end
		-- the ragged edge of its sheet
		for i = -2, 2 do
			box(
				"Fin",
				i * 0.52,
				1.05,
				-1.6 + math.abs(i) * 0.05,
				0.5,
				0.75 + (i % 2) * 0.4,
				0.3,
				if i % 2 == 0 then b else d
			)
		end
		for i = 0, 3 do
			local h = 0.75 + (i % 2) * 0.4
			pair("Fin", 1.22, 1.05, -1.0 + i * 0.5, 0.3, h, 0.48, if i % 2 == 0 then d else b)
		end
		-- the body thins out into a wisp that curls up
		chunk(0, 2.3, 0.9, 2.1, 1.7, 1.4, d)
		box("Body", 0, 2.25, 1.95, 1.45, 1.25, 1.4, d)
		box("Body", 0, 2.6, 2.95, 1.0, 0.9, 1.2, f, -28)
		box("Glow", 0, 3.5, 3.4, 0.5, 1.3, 0.55, g, -14)
		box("Glow", 0, 3.3, 3.95, 0.36, 1.0, 0.45, g, 42)
		box("Fin", 0, 4.1, -0.1, 0.36, 1.2, 1.3, f, 20)
		box("Fin", 0, 4.75, 0.3, 0.34, 0.8, 0.7, f, 20)
		-- raised fins, one holds the lantern of a lost ship
		pair("Fin", 1.85, 2.45, -0.9, 1.3, 0.4, 0.85, f, 0, 14, 30)
		pair("Fin", 2.45, 2.9, -1.05, 0.44, 0.7, 0.75, f, 0, 14, -8)
		box("Fin", 2.5, 2.3, -1.35, 0.16, 0.6, 0.16, dark)
		box("Fin", 2.5, 1.95, -1.35, 0.8, 0.2, 0.8, dark)
		box("Glow", 2.5, 1.5, -1.35, 0.58, 0.72, 0.58, g)
		box("Fin", 2.5, 1.05, -1.35, 0.8, 0.2, 0.8, dark)
	end

	function MODELS.GorillaGrouper()
		local b, c, d, f = "#46657A", "#A9C2CE", "#24343F", "#5FA0B8"
		local rock, rock2, lip = "#8C99A3", "#6E7B86", "#E88A8A"
		pair("Body", 0.72, 0.75, 0.35, 0.95, 1.4, 1.1, d)
		pair("Fin", 0.76, 0.22, 0.05, 1.05, 0.44, 1.5, c)
		chunk(0, 2.3, 0.35, 2.5, 2.2, 1.9, b)
		pair("Body", 0.5, 2.65, -0.62, 0.92, 0.8, 0.26, c)
		box("Body", 0, 1.9, -0.6, 1.4, 0.6, 0.22, c)
		-- champion belt with a shell of light
		box("Fin", 0, 1.38, 0.33, 2.56, 0.36, 2.02, d)
		box("Glow", 0, 1.4, -0.76, 0.6, 0.6, 0.18, "#FFC93C", 0, 0, 45)
		chunk(0, 3.85, -0.45, 1.9, 1.5, 1.5, b)
		box("Body", 0, 3.6, -1.2, 1.5, 1.0, 0.3, c)
		box("Body", 0, 4.27, -1.16, 1.65, 0.26, 0.42, d)
		face(0.44, 3.84, -1.38, { eye = 0.36, brow = INK })
		box("Eye", 0, 3.36, -1.46, 1.05, 0.2, 0.36, lip)
		box("Eye", 0, 3.14, -1.42, 0.85, 0.2, 0.32, "#C96A72")
		pair("Fin", 1.2, 3.7, 0.0, 0.66, 0.8, 0.22, f, 0, -30, -8)
		-- arms straight up under a barbell of sea stones
		pair("Body", 1.5, 3.35, 0.1, 0.95, 1.4, 1.05, b, 0, 0, -28)
		pair("Body", 1.74, 4.65, -0.1, 0.9, 1.7, 0.95, d)
		pair("Fin", 1.74, 5.62, -0.15, 0.98, 0.6, 1.1, c)
		box("Body", 0, 5.62, -0.15, 5.4, 0.3, 0.3, "#C8A46A")
		pair("Body", 2.72, 5.62, -0.15, 0.7, 2.1, 1.5, rock)
		pair("Body", 2.72, 5.62, -0.15, 0.64, 1.5, 2.1, rock)
		pair("Body", 2.72, 5.62, -0.15, 0.8, 1.7, 1.7, rock2)
		pair("Body", 3.13, 5.62, -0.15, 0.2, 0.8, 0.8, "#C8A46A", 45)
		pair("Body", 2.72, 6.72, 0.1, 0.5, 0.3, 0.6, f)
		pair("Body", 2.8, 6.55, -0.7, 0.36, 0.5, 0.36, lip, -20)
		for i = 0, 3 do
			box("Fin", 0, 4.55 - i * 0.5, 0.2 + i * 0.36, 0.28, 0.9, 0.4, if i % 2 == 0 then f else d, 28 + i * 8)
		end
		tail(1.6, 1.6, 1.15, f, c, b)
	end

	function MODELS.BlueWhale()
		local b, c, c2, f, ice = "#3B82D0", "#B9DDF7", "#7FB4DE", "#1E4C86", "#D6F1FF"
		chunk(0, 1.65, -1.4, 3.2, 2.2, 2.9, b)
		chunk(0, 1.6, 0.9, 2.8, 1.9, 3.0, b)
		chunk(0, 1.75, 2.6, 1.6, 1.2, 1.6, b)
		fluke(2.2, 3.4, 1.7, b, f)
		-- striped throat and a wide smile
		box("Body", 0, 0.75, -1.45, 2.88, 0.95, 2.9, c)
		for i = -2, 2 do
			box("Eye", i * 0.5, 0.65, -2.92, 0.16, 0.7, 0.06, c2)
		end
		box("Eye", 0, 1.3, -2.92, 2.4, 0.12, 0.08, f)
		face(0.98, 1.85, -2.86, { eye = 0.42 })
		sideFins(1.35, 0.9, -0.5, 1.8, f, c2)
		-- an island on its back
		box("Fin", 0, 2.65, 0.35, 2.4, 0.4, 3.0, "#FFE0A0")
		box("Fin", 0, 2.9, 0.45, 1.9, 0.3, 2.3, "#5CCB68")
		-- lighthouse
		box("Fin", 0.45, 3.35, 1.0, 0.9, 0.8, 0.9, WHITE)
		box("Fin", 0.45, 3.95, 1.0, 0.8, 0.5, 0.8, "#E8413A")
		box("Fin", 0.45, 4.4, 1.0, 0.7, 0.5, 0.7, WHITE)
		box("Glow", 0.45, 4.85, 1.0, 0.56, 0.46, 0.56, "#FFE45C")
		box("Fin", 0.45, 5.15, 1.0, 0.86, 0.2, 0.86, "#E8413A")
		box("Fin", 0.45, 5.35, 1.0, 0.46, 0.24, 0.46, "#E8413A")
		-- palm
		box("Fin", -0.5, 3.4, -0.1, 0.26, 0.9, 0.26, "#A8754C", 0, 0, 8)
		box("Fin", -0.62, 4.05, -0.1, 0.24, 0.7, 0.24, "#A8754C", 0, 0, 14)
		for i = 0, 4 do
			local a = i * 72
			local r = math.rad(a)
			box(
				"Fin",
				-0.7 + math.cos(r) * 0.5,
				4.32,
				-0.1 - math.sin(r) * 0.5,
				0.95,
				0.18,
				0.4,
				if i % 2 == 0 then "#2FA84F" else "#5CCB68",
				0,
				a,
				-22
			)
		end
		-- spout
		box("Glow", 0, 3.1, -1.9, 0.36, 0.9, 0.36, ice)
		pair("Glow", 0.42, 3.6, -1.9, 0.75, 0.28, 0.32, ice, 0, 0, 20)
		box("Glow", 0, 3.72, -1.9, 0.46, 0.46, 0.46, WHITE, 0, 45)
	end

	function MODELS.CrystalKraken()
		local b, d, g, m = "#7FE3FA", "#2E93BC", "#D6FCFF", "#5CCBEA"
		-- it breaks up through a crystal floor
		box("Body", 0, 0.22, 0.1, 5.6, 0.44, 3.9, "#C3EEF8")
		box("Body", 0, 0.2, 0.1, 3.9, 0.36, 5.6, "#C3EEF8")
		box("Body", 0, 0.42, 0.1, 3.3, 0.16, 3.2, d)
		for _, q in { { -1.2, -1.75, 20 }, { 0.1, -1.95, -8 }, { 1.3, -1.7, -24 } } do
			box("Fin", q[1], 0.6, q[2], 0.95, 0.8, 0.3, "#9FE6F7", -28, q[3])
		end
		chunk(0, 2.1, 0.2, 2.6, 3.0, 2.3, b)
		chunk(0, 3.7, 0.37, 2.0, 1.2, 1.8, m)
		pair("Fin", 1.35, 3.3, 0.5, 1.0, 0.8, 0.26, d, 0, -20, 34)
		face(0.62, 2.2, -0.96, { eye = 0.56, brow = d, mouth = d })
		box("Glow", 0, 3.22, -0.95, 0.42, 0.42, 0.16, g, 0, 0, 45)
		crystal(0, 4.1, 0.4, 1.05, "#9FF2FF", WHITE)
		crystal(0.62, 3.95, 0.4, 0.8, g, WHITE, 0, -26)
		crystal(-0.62, 3.95, 0.4, 0.8, g, WHITE, 0, 26)
		-- four arms burst out around the head, a crystal blade on each
		for i, q in { { 2.3, -0.8, 2.5 }, { -2.3, -0.8, 2.5 }, { 1.7, 2.0, 4.0 }, { -1.7, 2.0, 4.0 } } do
			local side = if q[1] > 0 then 1 else -1
			local function path(t: number): (number, number, number)
				return q[1] + side * math.sin(t * 4.2) * 0.75, 0.62 + (q[3] - 0.3) * math.sin(t * 1.75), q[2] + t * 0.1
			end
			kTube(5, 0.95, 0.55, path, if i < 3 then b else m)
			if i < 3 then
				for n = 1, 3 do
					local x, y, z = path(n * 0.25)
					box("Fin", x, y, z - 0.44, 0.34, 0.34, 0.16, WHITE)
				end
			end
			local x, y, z = path(1)
			box("Glow", x - side * 0.25, y + 0.35, z, 0.42, 1.2, 0.42, g, 0, 0, side * 34)
		end
	end

	function MODELS.RoyalGriffin()
		local b, y, a, robe, hoof = "#E9A83A", "#FFD54F", "#4DD0E1", "#1C8FA8", "#8D5A2B"
		-- sits up like a king
		pair("Body", 0.95, 0.85, 0.35, 1.0, 1.4, 1.7, b)
		pair("Fin", 1.0, 0.2, -0.6, 0.96, 0.4, 1.0, hoof)
		chunk(0, 2.0, 0.3, 2.1, 2.7, 1.7, b)
		box("Body", 0, 1.96, -0.55, 1.3, 1.9, 0.3, "#FFF0C2")
		-- robe with a spotted white collar
		box("Body", 0, 2.0, 1.4, 2.76, 2.7, 0.4, robe)
		pair("Body", 1.24, 2.1, 0.5, 0.36, 2.0, 1.7, robe)
		box("Body", 0, 0.62, 1.55, 3.0, 0.44, 0.62, WHITE)
		box("Body", 0, 3.18, 0.15, 2.7, 0.56, 2.3, WHITE)
		for _, x in { -0.95, -0.35, 0.35, 0.95 } do
			box("Eye", x, 3.16, -1.02, 0.16, 0.26, 0.08, INK)
		end
		box("Glow", 0, 2.75, -1.0, 0.5, 0.5, 0.24, a, 0, 0, 45)
		-- trident scepter in one claw, the other on its chest
		box("Body", 1.45, 2.5, -0.7, 0.62, 0.62, 1.3, b, 12, -20)
		box("Fin", 1.62, 2.4, -1.4, 0.66, 0.66, 0.6, hoof)
		box("Body", -1.0, 2.2, -0.75, 0.6, 1.2, 0.6, b, -30, 0, 24)
		box("Fin", -0.66, 1.75, -1.1, 0.6, 0.5, 0.5, hoof)
		box("Body", 1.62, 2.6, -1.42, 0.24, 4.6, 0.24, y)
		box("Body", 1.62, 4.95, -1.42, 1.1, 0.24, 0.26, y)
		for i = -1, 1 do
			box("Glow", 1.62 + i * 0.45, 5.4 - math.abs(i) * 0.12, -1.42, 0.22, 0.9, 0.2, a)
		end
		-- eagle head
		chunk(0, 4.2, -0.3, 2.0, 1.7, 1.8, WHITE)
		pair("Fin", 0.98, 4.5, 0.2, 0.28, 0.8, 0.6, "#FFF0C2", 34, 0, -24)
		box("Eye", 0, 4.02, -1.5, 0.76, 0.5, 0.8, "#FF9F1C")
		box("Eye", 0, 3.74, -1.8, 0.52, 0.5, 0.34, "#E07A10")
		face(0.58, 4.3, -1.22, { eye = 0.42, brow = "#C98A1E" })
		box("Body", 0, 5.12, -0.3, 1.5, 0.36, 1.4, y)
		for _, q in { { -0.6, -0.85 }, { 0, -0.9 }, { 0.6, -0.85 } } do
			box("Glow", q[1], if q[1] == 0 then 5.6 else 5.45, q[2], 0.3, if q[1] == 0 then 0.8 else 0.5, 0.26, y)
		end
		box("Glow", 0, 5.2, -1.03, 0.32, 0.32, 0.16, a, 0, 0, 45)
		featherWings(1.0, 2.9, 1.3, 1.75, "#FFF6D6", y, { 62, 36, 10 })
		tail(0.95, 2.1, 1.1, a, y, b)
	end

	-- 8 The Forgotten Deep
	function MODELS.Bonefish()
		local b, f, g = "#F3ECD8", "#CFC3A2", "#5CFFE0"
		chunk(0, 2.2, -1.5, 2.2, 1.8, 1.7, b)
		pair("Body", 0.89, 1.65, -1.65, 0.5, 0.5, 1.2, f)
		pair("Eye", 0.54, 2.3, -2.32, 0.68, 0.82, 0.16, INK)
		pair("Glow", 0.54, 2.26, -2.38, 0.34, 0.42, 0.12, g)
		box("Eye", 0, 1.84, -2.36, 0.24, 0.3, 0.1, INK)
		-- grin and a loose jaw
		for i = -1, 1 do
			box("Eye", i * 0.42, 1.36, -2.15, 0.32, 0.4, 0.26, WHITE)
		end
		box("Body", 0, 0.66, -1.7, 1.7, 0.42, 1.4, f, -10)
		pair("Eye", 0.24, 0.92, -2.25, 0.28, 0.36, 0.24, WHITE)
		-- the soul in its rib cage
		box("Glow", 0, 1.75, 0.75, 0.9, 1.1, 1.5, g)
		box("Glow", 0, 1.75, 0.75, 1.2, 0.7, 1.1, "#29D9BE")
		box("Body", 0, 3.0, 0.75, 0.46, 0.44, 3.4, f)
		for i, w in { 1.05, 1.15, 0.9 } do
			local z, h = -0.9 + i * 0.8, 0.9 + w * 0.65
			pair("Body", w * 0.5, 2.96, z, w, 0.24, 0.24, b, 0, 0, -12)
			pair("Body", w + 0.04, 2.85 - h / 2, z, 0.24, h, 0.24, b, 0, 0, 5)
			pair("Body", w * 0.72, 2.8 - h, z, 0.62 * w, 0.24, 0.24, b, 0, 0, 24)
			box("Fin", 0, 3.5, z, 0.26, 0.85 - i * 0.08, 0.34, b, 24)
		end
		box("Fin", 0, 3.35, -1.2, 0.3, 0.8, 0.7, f, 24)
		-- bare tail bones with soul light at the ends
		for _, sy in { -1, 1 } do
			box("Fin", 0, 3.0 + sy * 0.5, 2.65, 0.3, 0.34, 1.3, b, -sy * 44)
			box("Fin", 0, 3.0 + sy * 0.18, 2.85, 0.26, 0.28, 1.0, f, -sy * 16)
			box("Glow", 0, 3.0 + sy * 1.02, 3.15, 0.38, 0.42, 0.42, g, -sy * 44)
		end
	end

	function MODELS.MammothFish()
		local b, d, c, ice, ice2 = "#96603C", "#5E3820", "#FFF3D6", "#BFE6F5", "#E6F8FF"
		-- the back half is still frozen in the ice age
		box("Body", 0, 1.75, 1.6, 3.3, 2.8, 2.5, ice)
		box("Body", 0, 1.75, 1.6, 2.9, 3.4, 2.4, ice2)
		box("Body", 0, 1.75, 1.6, 2.8, 2.7, 3.0, ice)
		pair("Fin", 1.63, 1.9, 1.65, 0.1, 1.1, 1.7, "#94A5AA")
		pair("Fin", 1.64, 1.0, 2.15, 0.1, 1.0, 0.6, "#94A5AA")
		pair("Fin", 1.68, 2.6, 0.95, 0.1, 0.24, 0.9, WHITE, 40)
		-- broken edge
		for i, q in { { -1.2, 2.9, 35 }, { 0, 3.4, 0 }, { 1.2, 2.9, -35 }, { -1.55, 1.5, 70 }, { 1.55, 1.5, -70 } } do
			box("Glow", q[1], q[2], 0.15, 0.7, if i % 2 == 0 then 0.9 else 0.6, 0.6, "#A9E4FA", -34, 0, q[3])
		end
		chunk(0, 1.9, -0.2, 2.3, 2.1, 1.6, b)
		pair("Fin", 1.16, 1.5, -0.35, 0.24, 1.3, 0.9, d)
		pair("Body", 0.68, 0.65, -0.75, 0.8, 1.2, 0.85, b)
		pair("Fin", 0.68, 0.2, -0.84, 0.92, 0.4, 1.0, c)
		-- head
		chunk(0, 3.0, -1.35, 2.1, 1.9, 1.7, b)
		box("Body", 0, 4.05, -1.2, 1.5, 0.55, 1.4, d)
		box("Body", 0, 4.4, -1.1, 0.9, 0.4, 0.9, d)
		box("Body", 0, 3.72, -2.18, 1.1, 0.4, 0.3, d)
		pair("Body", 1.3, 3.0, -1.0, 0.7, 1.0, 0.28, d, 0, 24, 10)
		face(0.68, 3.15, -2.24, { eye = 0.4 })
		-- trunk raised to trumpet
		box("Body", 0, 2.7, -2.4, 0.66, 0.9, 0.6, b)
		box("Body", 0, 2.35, -2.85, 0.6, 0.6, 0.8, b)
		box("Body", 0, 2.75, -3.3, 0.54, 0.95, 0.52, b, 12)
		box("Body", 0, 3.3, -3.5, 0.62, 0.44, 0.62, "#C48A62")
		-- tusks sweep out, forward and up
		for side = -1, 1, 2 do
			kTube(6, 0.52, 0.32, function(q)
				return side * (0.78 + math.sin(q * 2.2) * 0.7),
					2.2 - math.sin(q * 3) * 0.75 + q * q * 0.9,
					-2.2 - math.sin(q * 1.6) * 1.75
			end, c)
		end
		tail(1.9, 3.12, 1.0, "#5B7F9C", "#A9CBE0", b)
	end

	function MODELS.SabertoothFish()
		local b, c, f, ice, pale = "#E0A052", "#FFF0D8", "#7A4524", "#8FE4FF", "#E2FAFF"
		local hy, hz, fz = quad({
			body = b,
			belly = c,
			hoof = c,
			w = 1.9,
			h = 1.6,
			l = 2.7,
			leg = 0.95,
			head = 2.0,
			fin = f,
			tip = c,
		})
		box("Body", 0, hy - 0.4, fz - 0.25, 1.35, 0.75, 0.7, c)
		box("Eye", 0, hy - 0.05, fz - 0.5, 0.5, 0.34, 0.3, INK)
		face(0.58, hy + 0.25, fz, { eye = 0.42, brow = f, cheek = false })
		pair("Body", 0.75, hy + 1.05, hz + 0.1, 0.56, 0.5, 0.36, b, 0, 0, -10)
		pair("Eye", 0.75, hy + 1.02, hz - 0.1, 0.3, 0.28, 0.06, f, 0, 0, -10)
		-- sabers down to the ground, with frozen points
		pair("Fin", 0.46, hy - 1.0, fz - 0.42, 0.34, 1.0, 0.4, WHITE, 8)
		pair("Fin", 0.46, hy - 1.6, fz - 0.4, 0.27, 0.7, 0.32, WHITE, -10)
		pair("Glow", 0.46, hy - 2.05, fz - 0.28, 0.2, 0.4, 0.24, ice, -22)
		-- cheek fur and chest fur
		pair("Body", 1.0, hy - 0.3, hz - 0.2, 0.5, 1.1, 0.7, c, 0, 0, 14)
		pair("Body", 1.1, hy + 0.35, hz + 0.05, 0.4, 0.6, 0.5, c, 0, 0, 24)
		-- stripes
		for i = 0, 2 do
			pair("Fin", 0.96, 1.95, -0.2 + i * 0.55, 0.08, 0.95 - i * 0.12, 0.22, f, 14)
		end
		-- ice of the age it slept through
		crystal(0, 2.4, 0.0, 1.0, ice, pale, 14)
		crystal(-0.45, 2.35, 0.65, 0.8, "#5CC4F5", pale, 24, 26)
		crystal(0.5, 2.35, 0.5, 0.75, "#5CC4F5", pale, 18, -28)
		crystal(0, 2.3, 1.15, 0.7, ice, pale, 40)
	end

	function MODELS.DodoFish()
		local b, c, y, d, a = "#93A1BC", "#E6EBF4", "#FFD02E", "#6B4630", "#4FB7C9"
		chunk(0, 1.85, 0.4, 2.1, 2.0, 2.3, b)
		box("Body", 0, 1.5, -0.68, 1.5, 1.3, 0.3, c)
		chunk(0, 3.7, -0.5, 1.9, 1.6, 1.6, b)
		box("Body", 0, 3.4, -1.26, 1.4, 0.95, 0.24, c)
		-- hooked beak
		box("Eye", 0, 3.28, -1.75, 0.86, 0.66, 0.9, y)
		box("Eye", 0, 3.12, -2.35, 0.72, 0.86, 0.5, "#F08A1C")
		box("Eye", 0, 2.66, -2.42, 0.42, 0.24, 0.3, d)
		face(0.6, 3.72, -1.4, { eye = 0.4 })
		-- pilot: leather cap, goggles, scarf in the wind
		box("Body", 0, 4.42, -0.42, 2.02, 0.5, 1.72, d)
		box("Body", 0, 4.7, -0.4, 1.5, 0.3, 1.3, d)
		pair("Body", 0.98, 3.75, -0.2, 0.18, 1.1, 0.7, d)
		pair("Body", 0.44, 4.45, -1.32, 0.78, 0.62, 0.26, y)
		pair("Glow", 0.44, 4.45, -1.44, 0.5, 0.38, 0.14, "#B8EEF5")
		box("Body", 0, 2.82, -0.35, 1.75, 0.42, 1.6, a)
		box("Fin", 0.5, 2.95, 0.9, 0.5, 0.2, 1.2, a, 14, -10)
		box("Fin", 0.62, 3.2, 1.7, 0.56, 0.2, 0.7, "#B8EEF5", -12, -10)
		-- it can not fly, so it built wings
		box("Body", 0, 2.0, 0.35, 2.2, 0.28, 2.42, d)
		tiltedWings(0.85, 2.3, 0.2, 15, -42, {
			{ 1.0, 0, 1.9, 1.5, 0.14, "#FFF3D6" },
			{ 1.0, -0.74, 2.1, 0.22, 0.26, d },
			{ 0.75, 0.1, 0.18, 1.6, 0.24, d },
			{ 1.55, 0.1, 0.18, 1.6, 0.24, d },
			{ 2.15, 0.05, 0.5, 1.2, 0.18, a },
		})
		pair("Fin", 0.55, 0.65, 0.2, 0.34, 0.9, 0.34, y)
		pair("Fin", 0.55, 0.16, -0.12, 0.85, 0.32, 1.1, y)
		tail(1.8, 1.8, 1.15, a, "#B8EEF5", b)
	end

	function MODELS.Megalodon()
		local b, c, f, red = "#5B7392", "#E3EAF1", "#2C3B50", "#B0233E"
		chunk(0, 2.2, 1.1, 2.5, 2.3, 2.6, b)
		box("Body", 0, 1.1, 1.0, 1.8, 0.4, 2.4, c)
		chunk(0, 2.3, 2.7, 1.5, 1.35, 1.4, b)
		tail(2.4, 3.45, 1.5, f, b, b)
		-- jaws wide open around a burning throat
		box("Body", 0, 3.15, -1.0, 2.9, 1.2, 2.8, b, 18)
		box("Eye", 0, 2.55, -0.95, 2.6, 0.24, 2.6, red, 18)
		box("Body", 0, 0.72, -1.1, 2.7, 0.6, 2.8, c, -14)
		box("Eye", 0, 1.0, -1.15, 2.3, 0.24, 2.5, red, -14)
		box("Glow", 0, 1.95, -0.1, 2.3, 1.7, 0.4, "#FF4B3A")
		for i = -2, 2 do
			box("Eye", i * 0.54, 2.66, -2.5, 0.38, 0.72 - (i % 2) * 0.2, 0.3, WHITE, 18)
			box("Eye", i * 0.5, 1.02, -2.42, 0.36, 0.72 - ((i + 1) % 2) * 0.2, 0.3, WHITE, -14)
		end
		for i = 0, 1 do
			pair("Eye", 1.26, 2.42 - i * 0.2, -1.8 + i * 0.65, 0.26, 0.6, 0.36, WHITE, 18)
			pair("Eye", 1.16, 1.18 + i * 0.16, -1.75 + i * 0.65, 0.26, 0.56, 0.36, WHITE, -14)
		end
		box("Body", 0, 3.95, -0.75, 2.5, 1.0, 1.5, b)
		face(0.85, 4.12, -1.51, { eye = 0.4, cheek = false, brow = f })
		-- lunch
		box("Fin", 0, 1.72, -1.9, 0.62, 0.6, 0.9, "#FF9A3C")
		box("Fin", 0, 1.72, -1.3, 0.2, 0.66, 0.4, "#FFD23F")
		eyesAt(0, 0.17, 1.85, -2.37, 0.22)
		-- torn dorsal fin, gills
		box("Fin", 0, 4.0, 1.0, 0.32, 1.7, 0.7, f, 26)
		box("Fin", 0, 3.7, 1.75, 0.3, 0.9, 0.5, f, 26)
		for i = 0, 2 do
			pair("Fin", 1.26, 2.3, 0.45 + i * 0.35, 0.08, 1.0 - i * 0.12, 0.14, f, 10)
		end
		sideFins(1.15, 1.5, 0.9, 1.7, f, b)
	end

	function MODELS.AncientWhale()
		local b, d, g, stone, bark = "#2F66A0", "#173A5E", "#9FE8FF", "#93AFC4", "#6B7F92"
		chunk(0, 1.95, -1.3, 3.1, 2.4, 3.6, b)
		chunk(0, 2.05, 1.2, 2.4, 1.8, 2.4, b)
		kTube(4, 1.5, 0.95, function(t)
			return 0, 2.1 + t * t * 1.9, 2.3 + t * 1.5
		end, b)
		pair("Fin", 0.8, 4.35, 3.85, 1.5, 0.4, 0.9, d, 40, 0, 24)
		pair("Fin", 1.6, 4.7, 3.85, 0.6, 0.46, 0.8, g, 40, 0, 24)
		-- stone jaw and brow
		box("Body", 0, 0.8, -1.45, 2.9, 0.8, 3.5, stone)
		for i = -2, 2 do
			box("Fin", i * 0.54, 0.66, -3.2, 0.3, 0.8 - math.abs(i) * 0.1, 0.2, "#D3E2EC")
		end
		box("Body", 0, 2.75, -2.95, 2.7, 0.36, 0.5, stone)
		face(0.95, 1.95, -3.14, { eye = 0.44 })
		pair("Fin", 1.95, 0.95, -0.9, 1.3, 0.3, 0.9, d, 0, -24, -20)
		pair("Fin", 2.62, 0.7, -0.6, 0.5, 0.36, 0.75, g, 0, -24, -20)
		-- an old tree took root on its back
		pair("Body", 0.95, 3.12, -0.5, 1.5, 0.4, 0.44, bark, 0, 24, -14)
		pair("Body", 1.62, 2.4, -0.2, 0.32, 1.5, 0.44, bark, 14)
		pair("Body", 1.62, 1.75, 0.2, 0.26, 0.7, 0.34, bark, 44)
		box("Body", 0, 3.5, -0.6, 1.2, 0.8, 1.2, bark)
		box("Body", 0.08, 4.35, -0.55, 0.75, 1.5, 0.75, bark, 0, 0, -8)
		pair("Body", 0.8, 5.0, -0.55, 1.4, 0.36, 0.4, bark, 0, 0, 40)
		-- crown of glowing leaves in three tiers
		box("Fin", 0, 5.75, -0.55, 2.6, 0.9, 2.4, "#5CC8F0")
		pair("Fin", 1.55, 5.55, -0.7, 1.1, 0.95, 1.3, "#3FA9DB")
		box("Fin", 0.3, 5.5, 0.85, 1.4, 0.8, 0.8, "#3FA9DB")
		box("Glow", -0.1, 6.4, -0.5, 2.0, 0.8, 1.8, g)
		box("Fin", 0.1, 6.95, -0.45, 1.2, 0.6, 1.1, "#D9F7FF")
		for _, q in { { -1.5, 4.8, -1.0 }, { 1.7, 4.75, -0.8 }, { -0.7, 5.1, -1.6 }, { 0.8, 5.1, 0.95 } } do
			box("Glow", q[1], q[2], q[3], 0.18, 0.7, 0.18, g)
		end
		for i = 0, 2 do
			pair(
				"Glow",
				1.58,
				1.95 + (i % 2) * 0.24,
				-2.6 + i * 0.6,
				0.08,
				0.14,
				0.7,
				g,
				if i % 2 == 0 then 36 else -36
			)
		end
	end

	function MODELS.Plesiosaur()
		local b, b2, c, d, g = "#45A866", "#3B9559", "#D3EDA8", "#236B40", "#B2FF59"
		chunk(0, 1.5, 1.0, 2.8, 1.8, 3.4, b)
		box("Body", 0, 0.65, 1.0, 2.0, 0.4, 2.6, c)
		tube("Body", { { 0, 1.7, -0.3 }, { 0, 2.6, -1.25 }, { 0, 3.7, -1.55 }, { 0, 4.8, -1.35 } }, 1.35, 0.95, b, b2)
		-- glowing sail down the neck
		for i, q in { { 2.95, -0.35 }, { 3.85, -0.75 }, { 4.75, -0.6 } } do
			box("Glow", 0, q[1], q[2], 0.3, 0.8, 1.1, if i == 2 then "#E4FFA8" else g, 40 - i * 14)
			box("Fin", 0, q[1] - 0.6, q[2] - 1.35 - i * 0.12, 0.8 - i * 0.08, 0.6, 0.3, c, -8)
		end
		chunk(0, 5.35, -1.75, 1.95, 1.45, 1.6, b)
		box("Body", 0, 5.05, -2.8, 1.35, 0.72, 0.8, b)
		pair("Eye", 0.3, 5.25, -3.21, 0.14, 0.16, 0.06, d)
		pair("Eye", 0.45, 4.65, -3.05, 0.2, 0.34, 0.2, WHITE)
		face(0.62, 5.65, -2.56, { eye = 0.42, cheek = false })
		-- crown fins
		box("Glow", 0, 6.35, -1.75, 0.3, 1.0, 0.5, g, 16)
		pair("Glow", 0.6, 6.2, -1.55, 0.3, 0.8, 0.45, g, 16, 0, -24)
		pair("Fin", 1.25, 5.4, -1.35, 0.8, 0.75, 0.2, d, 0, -24, 16)
		-- the baby in its egg rides along
		box("Fin", 0, 2.75, 1.1, 1.3, 0.85, 1.3, "#FFF6DC")
		for _, z in { 0.55, 1.65 } do
			pair("Fin", 0.42, 3.2, z, 0.36, 0.36, 0.2, "#FFF6DC", 0, 0, 45)
		end
		pair("Fin", 0.66, 2.7, 1.1, 0.06, 0.34, 0.34, g, 45)
		box("Body", 0, 3.3, 1.15, 0.6, 0.8, 0.55, "#7FDB8E")
		box("Body", 0, 3.95, 1.0, 1.0, 0.8, 0.9, "#7FDB8E")
		eyesAt(0, 0.27, 4.0, 0.53, 0.26)
		box("Glow", 0, 4.5, 1.05, 0.2, 0.44, 0.34, g, 16)
		-- flippers, flank marks, tail fin
		for i, z in { -0.1, 2.1 } do
			pair("Fin", 1.8, 0.85, z, 1.5, 0.32, 1.0 - i * 0.1, d, 0, -26, -18)
			pair("Fin", 2.5, 0.58, z + 0.38, 0.6, 0.36, 0.8 - i * 0.1, g, 0, -26, -18)
			pair("Glow", 1.42, 1.65, 0.0 + i * 0.65, 0.08, 0.42, 0.42, g, 45)
		end
		tube("Body", { { 0, 1.5, 2.4 }, { 0, 1.45, 3.3 }, { 0, 1.9, 4.1 } }, 1.05, 0.65, b, b2)
		box("Glow", 0, 2.4, 4.3, 0.26, 1.1, 0.6, g, 32)
	end

	function MODELS.TheForgottenOne()
		local s, v, t, stone = "#D6CDFB", "#B05CFF", "#5CFFE0", "#8E82C4"
		-- a broken gate, and it is coming back through
		local cy, z0 = 3.35, 1.3
		for i = 0, 9 do
			local a = math.rad(i * 36 + 18)
			local r = if i == 2 then 3.15 else 2.75
			box(
				"Body",
				math.cos(a) * r,
				cy + math.sin(a) * r,
				z0,
				0.8,
				if i == 2 then 1.1 else 1.72,
				if i % 2 == 0 then 0.9 else 0.78,
				if i % 2 == 0 then stone else "#A99EDB",
				0,
				0,
				i * 36 + 18 + if i == 2 then 16 else 0
			)
		end
		box("Glow", 0, cy, z0, 4.4, 4.4, 0.2, "#5A2E9E", 0, 0, 18)
		box("Glow", 0, cy, z0, 4.4, 4.4, 0.24, "#5A2E9E", 0, 0, 63)
		box("Glow", 0, cy, z0, 3.1, 3.1, 0.3, v, 0, 0, 34)
		box("Glow", 0, cy, z0, 2.0, 2.0, 0.36, t, 0, 0, 10)
		kTube(8, 1.3, 1.1, function(q)
			return 0, 1.9 - math.sin(q * 3.1) * 0.5 + q * q * 2.6, 1.1 - math.sin(q * 1.7) * 2.9
		end, "#ECE7FF")
		for i = 0, 3 do
			box("Glow", 0, 1.5 + i * 0.62, -2.36, 0.7 - i * 0.06, 0.2, 0.3, if i % 2 == 0 then v else t)
		end
		-- the end of its tail comes out beside it
		kTube(4, 0.8, 0.5, function(q)
			return 1.5 + math.sin(q * 3) * 0.9, 2.2 - q * 1.7, 1.0 - q * 2.6
		end, WHITE, { alt = s })
		for i = -1, 1, 2 do
			box("Glow", 1.62 + i * 0.4, 0.5, -2.1, 0.9, 0.34, 0.44, t, 0, i * 38)
		end
		-- pale mask with four eyes
		chunk(0, 4.85, -2.6, 2.3, 1.9, 1.9, WHITE)
		box("Body", 0, 4.25, -3.6, 1.5, 0.75, 0.7, s)
		box("Glow", 0, 4.13, -3.97, 1.1, 0.14, 0.08, v)
		face(0.66, 4.90, -3.58, { eye = 0.46, color = v, cheek = false })
		pair("Glow", 0.42, 5.47, -3.42, 0.26, 0.34, 0.16, t)
		pair("Glow", 0.75, 6.20, -2.3, 0.36, 1.4, 0.4, v, 20, 0, -18)
		pair("Fin", 1.3, 5.65, -2.2, 0.34, 1.1, 0.4, WHITE, 20, 0, -50)
		box("Glow", 0, 6.30, -2.4, 0.4, 1.5, 0.44, t, 14)
		-- a fan of light behind the head
		for i = 0, 3 do
			local deg = 50 - i * 27
			local c, n = math.cos(math.rad(deg)), math.sin(math.rad(deg))
			pair("Fin", c * 1.75, 4.5 + n * 1.75, -1.6 + i * 0.06, 1.6, 0.5, 0.2, s, 0, 0, deg)
			pair(
				"Glow",
				c * 2.6,
				4.5 + n * 2.6,
				-1.59 + i * 0.06,
				0.45,
				0.4,
				0.28,
				if i % 2 == 0 then t else v,
				0,
				0,
				deg
			)
		end
	end

	-- longest side in studs; every model is scaled to it, centered and set on y = 0
	local SIZE: { [string]: number } = {
		Lanternfish = 5.2,
		GlowBat = 6.4,
		Owlfish = 5.4,
		VampireSquid = 5.6,
		MoonWolf = 6,
		SpermWhale = 7.8,
		NineTailFox = 6.2,
		EclipseSerpent = 7,
		Anglerfish = 5.6,
		ArmadilloFish = 5.6,
		RhinoFish = 6.2,
		DumboOctopus = 5.6,
		GoblinShark = 6.8,
		ColossalSquid = 7,
		ShadowPanther = 6.4,
		MedusaJelly = 6.4,
		ElephantFish = 6.4,
		Fangtooth = 5.4,
		SeaLion = 6.4,
		GhostShark = 6.6,
		GorillaGrouper = 6,
		BlueWhale = 8,
		CrystalKraken = 6.8,
		RoyalGriffin = 6.8,
		Bonefish = 5.8,
		MammothFish = 7,
		SabertoothFish = 6.4,
		DodoFish = 5.8,
		Megalodon = 7,
		AncientWhale = 8,
		Plesiosaur = 7.4,
		TheForgottenOne = 8,
	}
	for id, model in MODELS do
		MODELS[id] = function()
			local boxes = k.build(model) -- the kit's current list, so scaling it in place is enough
			local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
			for _, b in boxes do
				local cx, sx = math.cos(math.rad(b.rx)), math.sin(math.rad(b.rx))
				local cy, sy = math.cos(math.rad(b.ry)), math.sin(math.rad(b.ry))
				local cz, sz = math.cos(math.rad(b.rz)), math.sin(math.rad(b.rz))
				local at = { b.x, b.y, b.z }
				-- rows of Rx * Ry * Rz
				for i, row in
					{
						{ cy * cz, -cy * sz, sy },
						{ sx * sy * cz + cx * sz, cx * cz - sx * sy * sz, -sx * cy },
						{ sx * sz - cx * sy * cz, cx * sy * sz + sx * cz, cx * cy },
					}
				do
					local half = (math.abs(row[1]) * b.w + math.abs(row[2]) * b.h + math.abs(row[3]) * b.l) / 2
					lo[i] = math.min(lo[i], at[i] - half)
					hi[i] = math.max(hi[i], at[i] + half)
				end
			end
			local s = SIZE[id] / math.max(hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3])
			for _, b in boxes do
				b.x, b.y, b.z = b.x * s, (b.y - lo[2]) * s, (b.z - (lo[3] + hi[3]) / 2) * s
				b.w, b.h, b.l = b.w * s, b.h * s, b.l * s
			end
		end
	end

	return MODELS
end
