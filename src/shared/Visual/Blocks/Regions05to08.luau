--!strict
-- Block models of the animals of these ocean regions (Config/Eggs order). Kit: Blocks/Kit.

type P = { number }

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

	local function mirror(points: { P }): { P }
		local list = {}
		for i, p in points do
			list[i] = { -p[1], p[2], p[3] }
		end
		return list
	end

	-- n teeth in a row across x; up = they stand on a lower jaw
	local function teeth(n: number, y: number, z: number, gap: number, w: number, h: number)
		for i = 1, n do
			box("Eye", (i - (n + 1) / 2) * gap, y, z, w, h * (if i % 2 == 0 then 0.75 else 1), w, WHITE)
		end
	end

	-- angles of n arms around the body
	local function around(n: number, arm: (c: number, s: number, i: number) -> ())
		for i = 0, n - 1 do
			local a = (i + 0.5) / n * math.pi * 2
			arm(math.cos(a), math.sin(a), i)
		end
	end

	-- 5 Twilight Waters
	function MODELS.Lanternfish()
		local b, f, g = "#3F4FA0", "#252C66", "#7CF3FF"
		chunk(0, 1.6, 0, 1.35, 2.0, 2.7, b)
		box("Body", 0, 0.72, -0.1, 0.95, 0.5, 1.9, "#7484DC")
		eyes(0.38, 1.9, -1.36, 0.4, "#CFF9FF", { mouth = INK })
		-- rows of light organs
		for i = 0, 3 do
			pair("Glow", 0.68, 1.1, -0.72 + i * 0.5, 0.1, 0.24, 0.24, g)
		end
		for i = 0, 2 do
			pair("Glow", 0.68, 1.62, -0.2 + i * 0.5, 0.1, 0.18, 0.18, g)
		end
		box("Glow", 0, 2.56, -0.75, 0.42, 0.24, 0.42, g)
		dorsal(2.5, 0.35, 0.9, f)
		tail(1.6, 1.5, 1.05, f, g, b)
		sideFins(0.62, 0.95, -0.35, 0.9, f, "#7484DC")
	end

	function MODELS.GlowBat()
		local b, f, a = "#6A50B4", "#35236E", "#B388FF"
		chunk(0, 2.0, 0, 1.8, 1.8, 1.7, b)
		box("Body", 0, 1.5, -0.74, 1.1, 0.7, 0.36, "#A08ADF")
		eyes(0.42, 2.3, -0.87, 0.4, "#FFE45C")
		box("Eye", 0, 1.98, -0.92, 0.3, 0.2, 0.2, f)
		pair("Eye", 0.17, 1.62, -0.96, 0.15, 0.32, 0.12, WHITE)
		-- big ears
		pair("Body", 0.6, 3.2, -0.1, 0.72, 1.2, 0.4, b, 0, 0, -14)
		pair("Glow", 0.6, 3.15, -0.31, 0.38, 0.8, 0.1, a, 0, 0, -14)
		pair("Fin", 0.79, 3.95, -0.1, 0.4, 0.4, 0.32, f, 0, 0, -14)
		-- wings: arm, membranes, glowing finger tips
		pair("Fin", 1.65, 2.72, 0.1, 1.9, 0.3, 0.34, b, 0, 0, 16)
		pair("Fin", 2.95, 2.7, 0.1, 1.05, 0.28, 0.32, b, 0, 0, -38)
		for i = 0, 2 do
			local h = 1.5 - i * 0.2
			local x, y = 1.2 + i * 0.7, 2.62 + i * 0.12 - h / 2
			pair("Fin", x, y, 0.12 + (i % 2) * 0.05, 0.74, h, 0.16, if i % 2 == 0 then f else "#4B3592")
			pair("Glow", x + 0.12, y - h / 2 - 0.08, 0.14, 0.2, 0.26, 0.2, a)
		end
		tail(1.8, 1.05, 0.9, f, a, b)
	end

	function MODELS.Owlfish()
		local b, f, c = "#A5764F", "#5E3B28", "#EBCB94"
		chunk(0, 1.7, 0.1, 1.9, 2.4, 1.7, b)
		box("Body", 0, 1.35, -0.72, 1.3, 1.5, 0.24, c)
		for i = 0, 4 do
			box(
				"Fin",
				if i < 3 then (i - 1) * 0.4 else (i - 3.5) * 0.4,
				if i < 3 then 1.6 else 1.2,
				-0.85,
				0.2,
				0.16,
				0.1,
				f
			)
		end
		chunk(0, 3.0, -0.05, 2.3, 1.6, 1.8, b)
		-- moon-eye discs
		for _, sx in { -1, 1 } do
			box("Eye", sx * 0.54, 3.05, -0.97, 1.0, 1.05, 0.14, "#FFF1C9")
			box("Eye", sx * 0.52, 3.05, -1.04, 0.74, 0.76, 0.14, "#FFC93C")
			box("Eye", sx * 0.5, 3.05, -1.1, 0.48, 0.54, 0.14, INK)
			box("Eye", sx * 0.5 - 0.1, 3.2, -1.16, 0.18, 0.18, 0.1, WHITE)
		end
		box("Eye", 0, 2.72, -1.15, 0.32, 0.46, 0.4, "#FF9F1C")
		pair("Fin", 0.86, 3.95, -0.2, 0.42, 0.7, 0.36, f, 0, 0, -22)
		box("Fin", 0, 3.72, -0.75, 0.9, 0.2, 0.3, f)
		-- folded wing fins
		pair("Fin", 1.12, 1.95, 0.15, 0.36, 1.5, 1.25, f, 0, 0, 9)
		pair("Fin", 1.33, 1.15, 0.5, 0.32, 0.9, 0.8, "#7E5338", 0, 0, 9)
		pair("Fin", 0.45, 0.28, -0.4, 0.5, 0.3, 0.6, "#FF9F1C")
		tail(1.05, 1.25, 1.1, f, c, b)
	end

	function MODELS.VampireSquid()
		local b, d, a = "#B3182F", "#4A0A18", "#FF5574"
		chunk(0, 3.6, 0, 1.9, 1.9, 1.8, b)
		box("Body", 0, 4.6, 0.05, 1.05, 0.34, 1.0, b)
		pair("Fin", 1.35, 4.2, 0.2, 1.1, 0.95, 0.24, a, 0, 0, 24)
		pair("Fin", 1.35, 4.2, 0.2, 0.7, 0.5, 0.32, b, 0, 0, 24)
		eyes(0.46, 3.65, -0.92, 0.44, "#7CF3FF", { brow = d })
		box("Eye", 0, 3.1, -0.92, 0.62, 0.16, 0.12, d)
		pair("Eye", 0.2, 2.96, -0.95, 0.15, 0.32, 0.12, WHITE)
		-- the cape: high collar, then webbed skirt with glowing spikes
		pair("Fin", 1.12, 2.95, 0.2, 0.26, 1.2, 1.7, d, 0, 0, -24)
		box("Fin", 0, 3.0, 1.1, 2.2, 1.3, 0.26, d, 16)
		box("Fin", 0, 2.35, 0.08, 1.9, 0.7, 1.9, b)
		box("Fin", 0, 1.75, 0.08, 2.5, 0.75, 2.5, d)
		around(8, function(c, s)
			local deg = -math.deg(math.atan2(s, c))
			box("Fin", c * 1.22, 1.1, 0.08 + s * 1.22, 0.36, 1.2, 0.95, b, 0, deg, 14)
			box("Glow", c * 1.48, 0.35, 0.08 + s * 1.48, 0.26, 0.5, 0.3, a, 0, deg, 14)
		end)
	end

	function MODELS.MoonWolf()
		local b, c, f, g = "#88A5CC", "#E3F2FD", "#3C5278", "#FFF27A"
		local hy, hz, fz = quad({
			body = b,
			belly = c,
			hoof = f,
			muzzle = c,
			fin = f,
			tip = g,
			w = 1.4,
			h = 1.25,
			l = 2.5,
			leg = 1.0,
			neck = 0.3,
		})
		-- ruff, ears and snout
		box("Body", 0, hy - 0.8, hz + 0.3, 1.5, 1.15, 0.85, c)
		pair("Body", 0.76, hy - 0.45, hz + 0.3, 0.42, 0.95, 0.66, c, 0, 0, 14)
		pair("Body", 0.46, hy + 0.82, hz + 0.05, 0.62, 0.42, 0.36, b, 0, 0, -8)
		pair("Fin", 0.54, hy + 1.18, hz + 0.05, 0.34, 0.4, 0.32, f, 0, 0, -8)
		box("Body", 0, hy - 0.32, fz - 0.42, 0.62, 0.42, 0.5, c)
		box("Eye", 0, hy - 0.14, fz - 0.7, 0.36, 0.26, 0.18, INK)
		face(0.38, hy + 0.2, fz, { eye = 0.34 })
		box("Glow", 0, hy + 0.5, fz + 0.01, 0.24, 0.24, 0.1, g, 0, 0, 45)
		-- crescent moon as the back fin
		for i = -2, 2 do
			local a = math.rad(i * 38)
			local w = 0.5 - math.abs(i) * 0.11
			box("Glow", 0, 2.85 + math.sin(a) * 0.75, 0.15 + math.cos(a) * 0.75, 0.26, 0.6, w, g, -i * 38)
		end
	end

	function MODELS.SpermWhale()
		local b, f, c = "#6F7A98", "#3D455E", "#C3CBDC"
		-- the head is a third of the whale
		chunk(0, 2.1, -1.6, 2.4, 2.5, 3.2, b)
		chunk(0, 1.85, 0.9, 2.05, 1.9, 2.5, b)
		chunk(0, 1.75, 2.35, 1.25, 1.15, 1.4, b)
		fluke(1.8, 3.05, 1.7, b, f)
		box("Body", 0, 0.5, -1.45, 0.95, 0.36, 2.9, c, -7)
		for i = 0, 3 do
			pair("Eye", 0.36, 0.55 + i * 0.05, -2.65 + i * 0.45, 0.16, 0.4, 0.16, WHITE)
		end
		face(0.74, 1.85, -3.22, { eye = 0.44 })
		-- squid scars
		pair("Fin", 1.21, 2.35, -1.7, 0.08, 0.14, 1.1, c, 24)
		pair("Fin", 1.21, 2.0, -1.4, 0.08, 0.14, 0.8, c, 24)
		sideFins(0.95, 1.1, 0.2, 1.7, f, b)
		for i = 0, 2 do
			box("Fin", 0, 2.85 - i * 0.18, 1.1 + i * 0.55, 0.36, 0.4 - i * 0.06, 0.42, f)
		end
		-- spout
		box("Fin", 0, 3.7, -2.3, 0.34, 0.9, 0.34, "#BFE8FF", -16)
		pair("Fin", 0.42, 4.2, -2.5, 0.7, 0.28, 0.3, "#BFE8FF", 0, 0, 24)
		box("Fin", 0, 4.45, -2.5, 0.4, 0.4, 0.4, WHITE)
	end

	function MODELS.NineTailFox()
		local o, c, v, g = "#FF8A1F", "#FFF3E0", "#6B3FE8", "#B388FF"
		-- nine tails in a fan
		for i = 0, 8 do
			local deg = -76 + 19 * i
			local a = math.rad(deg)
			local z = 1.35 + (i % 2) * 0.22
			local r = 3.0 - math.abs(i - 4) * 0.08
			box(
				"Fin",
				math.sin(a) * 1.5,
				1.35 + math.cos(a) * 1.5,
				z,
				0.52,
				2.2,
				0.4,
				if i % 2 == 0 then o else "#F26F0C",
				0,
				0,
				-deg
			)
			box(
				"Glow",
				math.sin(a) * r,
				1.35 + math.cos(a) * r,
				z,
				0.66,
				0.95,
				0.46,
				if i % 2 == 0 then g else v,
				0,
				0,
				-deg
			)
		end
		chunk(0, 1.35, 0.3, 1.5, 1.9, 1.6, o)
		box("Body", 0, 1.45, -0.5, 1.05, 1.2, 0.34, c)
		pair("Fin", 0.4, 0.6, -0.62, 0.42, 1.1, 0.42, o)
		pair("Fin", 0.4, 0.17, -0.75, 0.48, 0.32, 0.58, v)
		pair("Fin", 0.82, 0.5, 0.35, 0.46, 0.85, 1.05, o)
		chunk(0, 2.85, -0.45, 1.8, 1.4, 1.4, o)
		pair("Body", 0.86, 2.55, -0.55, 0.42, 0.5, 0.7, c, 0, 0, 22)
		box("Body", 0, 2.5, -1.35, 0.72, 0.42, 0.55, c)
		box("Eye", 0, 2.66, -1.65, 0.3, 0.22, 0.14, INK)
		pair("Body", 0.58, 3.85, -0.3, 0.56, 0.95, 0.36, o, 0, 0, -10)
		pair("Glow", 0.58, 3.78, -0.49, 0.28, 0.55, 0.08, g, 0, 0, -10)
		face(0.48, 3.0, -1.16, { eye = 0.36 })
	end

	function MODELS.EclipseSerpent()
		local b, g, o = "#2B2A3D", "#FFD23F", "#FF6A00"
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
		tube("Body", path, 1.1, 0.5, b, "#3A3852")
		-- glowing rings
		for i = 1, #path - 1 do
			local p, q = path[i], path[i + 1]
			local w = 1.17 - (i - 1) * 0.06
			local m = { p[1] * 0.55 + q[1] * 0.45, p[2] * 0.55 + q[2] * 0.45, p[3] * 0.55 + q[3] * 0.45 }
			local n = { p[1] * 0.45 + q[1] * 0.55, p[2] * 0.45 + q[2] * 0.55, p[3] * 0.45 + q[3] * 0.55 }
			local dx, dy, dz = n[1] - m[1], n[2] - m[2], n[3] - m[3]
			local len = math.sqrt(dx * dx + dy * dy + dz * dz)
			box(
				"Glow",
				(m[1] + n[1]) / 2,
				(m[2] + n[2]) / 2,
				(m[3] + n[3]) / 2,
				w,
				w,
				0.14,
				if i % 2 == 0 then o else g,
				math.deg(math.atan2(-dy, dz)),
				math.deg(math.asin(dx / len))
			)
		end
		box("Glow", -2.45, 2.5, -0.6, 0.42, 0.7, 0.42, o, 0, 0, 45)
		-- the eclipse behind its head
		box("Glow", 0, 4.75, -0.62, 2.7, 2.7, 0.16, o, 0, 0, 45)
		box("Glow", 0, 4.75, -0.66, 2.55, 2.55, 0.2, g)
		box("Body", 0, 4.75, -0.74, 2.05, 2.05, 0.2, INK, 0, 0, 45)
		box("Body", 0, 4.75, -0.78, 1.95, 1.95, 0.2, INK)
		chunk(0, 4.55, -1.6, 1.5, 1.2, 1.6, b)
		box("Body", 0, 4.2, -2.5, 1.0, 0.55, 0.6, "#3A3852")
		box("Eye", 0, 4.05, -2.8, 0.9, 0.12, 0.06, g)
		eyes(0.42, 4.72, -2.41, 0.32, g, { cheek = false })
		pair("Glow", 0.62, 5.25, -1.5, 0.24, 0.8, 0.28, g, 18, 0, -20)
	end

	-- 6 Midnight Trench
	function MODELS.Anglerfish()
		local b, a, f = "#7A4B45", "#B27B6C", "#43282A"
		-- a head that is all mouth
		chunk(0, 2.6, 0.2, 2.5, 2.0, 2.6, b)
		box("Body", 0, 0.75, -0.2, 2.3, 0.75, 2.5, a)
		box("Eye", 0, 1.45, 0.05, 1.9, 0.9, 1.9, "#A3203A")
		teeth(5, 1.6, -0.98, 0.42, 0.22, 0.6)
		teeth(4, 1.3, -1.28, 0.5, 0.24, 0.6)
		eyes(0.62, 2.8, -1.12, 0.42, "#FFE9A8")
		-- the lure
		tube("Fin", { { 0, 3.5, 0.1 }, { 0, 4.35, -0.35 }, { 0, 4.55, -1.15 }, { 0, 4.25, -1.75 } }, 0.24, 0.18, f)
		box("Glow", 0, 3.95, -1.85, 0.62, 0.62, 0.62, "#8CFFF0")
		box("Glow", 0, 3.95, -1.85, 0.42, 0.8, 0.42, "#D8FFF9")
		pair("Fin", 1.27, 2.3, 0.4, 0.1, 0.3, 0.3, a)
		dorsal(3.5, 0.9, 0.9, f)
		tail(2.0, 1.6, 1.15, f, a, b)
		sideFins(1.12, 1.5, 0.4, 1, f, a)
	end

	function MODELS.ArmadilloFish()
		local b, c, f = "#B98A72", "#F0D9C8", "#6D4534"
		-- banded shell
		for i = 0, 6 do
			local s = math.sin((i + 0.6) / 7.2 * math.pi)
			local h, w = 1.0 + s * 1.05, 1.5 + s * 0.75
			box("Body", 0, 0.5 + (i % 2) * 0.05 + h / 2, -1.1 + i * 0.4, w, h, 0.44, if i % 2 == 0 then b else f)
			box("Body", 0, 0.6 + h, -1.1 + i * 0.4, w * 0.66, 0.3, 0.36, if i % 2 == 0 then b else f)
		end
		chunk(0, 1.25, -1.85, 1.35, 1.15, 1.2, c)
		box("Body", 0, 1.85, -1.8, 1.0, 0.24, 0.95, b)
		box("Body", 0, 0.98, -2.68, 0.62, 0.52, 0.75, c)
		box("Eye", 0, 1.17, -3.08, 0.34, 0.26, 0.16, INK)
		pair("Fin", 0.46, 2.25, -1.55, 0.34, 0.85, 0.26, f, 0, 0, -16)
		face(0.35, 1.42, -2.46, { eye = 0.34 })
		legs(0.67, { -0.7, 0.95 }, 0.65, 0.46, c, f)
		tail(1.15, 1.75, 0.95, f, c, b)
	end

	function MODELS.RhinoFish()
		local b, c, f = "#7D9DB8", "#D6E2EA", "#34495A"
		local hy, hz, fz = quad({
			body = b,
			belly = c,
			hoof = f,
			fin = f,
			tip = c,
			w = 2.1,
			h = 1.75,
			l = 2.7,
			leg = 0.7,
			head = 1.6,
			neck = -0.4,
		})
		-- armor plates
		box("Body", 0, 1.6, -0.45, 2.18, 1.4, 0.7, "#6485A2")
		box("Body", 0, 2.48, -0.45, 1.75, 0.2, 0.7, "#6485A2")
		box("Body", 0, 1.6, 0.85, 2.18, 1.4, 0.6, "#6485A2")
		-- blunt snout and horns
		box("Body", 0, hy - 0.28, fz - 0.4, 1.2, 0.85, 0.95, b)
		pair("Eye", 0.3, hy - 0.25, fz - 0.89, 0.16, 0.2, 0.08, INK)
		box("Eye", 0, hy + 0.36, fz - 0.5, 0.58, 0.5, 0.6, "#FFF3D6")
		box("Eye", 0, hy + 0.8, fz - 0.62, 0.42, 0.55, 0.44, "#FFF3D6")
		box("Eye", 0, hy + 1.22, fz - 0.74, 0.26, 0.5, 0.28, WHITE)
		face(0.56, hy + 0.27, fz, { eye = 0.32, cheek = false })
		pair("Body", 0.62, hy + 0.95, hz + 0.15, 0.36, 0.5, 0.26, b, 0, 0, -16)
	end

	function MODELS.DumboOctopus()
		local p, c, d = "#FF8FBD", "#FFE0EE", "#D9558F"
		chunk(0, 2.5, 0, 2.6, 2.2, 2.4, p)
		box("Body", 0, 3.65, 0.05, 1.4, 0.3, 1.3, p)
		-- ear fins
		pair("Fin", 1.7, 3.2, 0.15, 1.1, 0.8, 0.36, p, 0, 0, 28)
		pair("Fin", 2.35, 3.75, 0.15, 0.8, 1.15, 0.32, d, 0, 0, 28)
		pair("Fin", 2.3, 3.7, 0, 0.42, 0.7, 0.14, c, 0, 0, 28)
		face(0.62, 2.45, -1.22, { eye = 0.52, mouth = d })
		for _, q in { { 0.5, 0.35 }, { -0.45, 0.55 }, { 0.05, -0.25 } } do
			box("Eye", q[1], 3.8, q[2], 0.34, 0.14, 0.34, c)
		end
		-- webbed skirt and stubby curled arms
		box("Fin", 0, 1.4, 0, 2.75, 0.4, 2.55, d)
		around(8, function(x, z, i)
			local deg = -math.deg(math.atan2(z, x))
			box("Fin", x * 1.2, 0.85, z * 1.2, 0.6, 0.95, 0.6, p, 0, deg, 12)
			box("Fin", x * 1.62, 0.35, z * 1.62, 0.6, 0.42, 0.52, if i % 2 == 0 then c else d, 0, deg)
		end)
	end

	function MODELS.GoblinShark()
		local p, c, d = "#F58CA0", "#FFE3E7", "#A84A62"
		chunk(0, 1.75, 0.6, 1.7, 1.75, 3.6, p)
		box("Body", 0, 1.0, 0.5, 1.1, 0.4, 2.9, c)
		-- the blade nose
		box("Body", 0, 2.58, -1.5, 0.66, 0.34, 1.5, p, 3)
		box("Body", 0, 2.64, -2.5, 0.54, 0.28, 1.1, p, 3)
		box("Fin", 0, 2.7, -3.15, 0.38, 0.26, 0.6, d, 3)
		face(0.5, 1.98, -1.23, { eye = 0.36, cheek = false })
		-- jaws that shoot out
		box("Eye", 0, 1.1, -1.35, 0.8, 0.7, 0.9, "#A3203A")
		box("Body", 0, 1.42, -1.6, 1.05, 0.26, 1.2, p)
		box("Body", 0, 0.72, -1.56, 0.95, 0.26, 1.2, c)
		teeth(4, 1.18, -2.1, 0.25, 0.14, 0.3)
		teeth(3, 0.95, -2.02, 0.28, 0.14, 0.3)
		for i = 0, 2 do
			pair("Eye", 0.86, 1.75, -0.35 + i * 0.26, 0.06, 0.6, 0.1, d)
		end
		dorsal(2.4, 0.9, 1, d)
		sideFins(0.7, 1.1, 0.2, 1.2, d, p)
		tail(1.8, 2.75, 1.25, d, p, p)
	end

	function MODELS.ColossalSquid()
		local m, a, d = "#D81B66", "#FF80AB", "#7A0F3C"
		-- arrow-shaped mantle
		chunk(0, 4.2, 0.1, 1.9, 2.5, 1.8, m)
		box("Body", 0, 5.6, 0.1, 1.3, 0.55, 1.2, m)
		box("Body", 0, 6.05, 0.1, 0.65, 0.5, 0.6, d)
		pair("Fin", 1.1, 5.15, 0.15, 0.8, 1.2, 0.3, a, 0, 0, 12)
		pair("Fin", 1.7, 4.85, 0.15, 0.6, 0.75, 0.28, d, 0, 0, 12)
		for i = 0, 2 do
			box("Fin", 0, 3.7 + i * 0.55, -0.82, 0.8 - i * 0.2, 0.2, 0.1, a)
		end
		chunk(0, 2.6, 0, 1.75, 1.2, 1.5, m)
		eyes(0.5, 2.7, -0.78, 0.5, "#FFD23F", { cheek = false })
		around(6, function(c, s)
			tube(
				"Fin",
				{ { c * 0.5, 2.1, s * 0.5 }, { c * 1.0, 1.1, s * 1.0 }, { c * 1.5, 0.25, s * 1.6 } },
				0.5,
				0.36,
				m,
				a
			)
		end)
		-- the two long hunting arms, hooks up
		local arm = { { 0.6, 2.0, -0.4 }, { 1.7, 1.3, -0.9 }, { 2.7, 1.9, -1.1 }, { 2.95, 3.0, -1.1 } }
		tube("Fin", arm, 0.34, 0.3, d, m)
		tube("Fin", mirror(arm), 0.34, 0.3, d, m)
		pair("Fin", 3.0, 3.55, -1.12, 0.62, 1.0, 0.42, a, 0, 0, -6)
		pair("Glow", 3.0, 3.7, -1.36, 0.26, 0.26, 0.1, "#FFD0E2")
		pair("Glow", 2.97, 3.32, -1.36, 0.26, 0.26, 0.1, "#FFD0E2")
	end

	function MODELS.ShadowPanther()
		local b, l, v, g = "#2B2450", "#43387A", "#8A5CFF", "#00E5FF"
		chunk(0, 1.65, 0.4, 1.35, 1.2, 3.2, b)
		chunk(0, 1.8, -0.55, 1.55, 1.35, 1.3, b)
		legs(0.45, { -0.75, 1.55 }, 1.3, 0.46, b, v)
		chunk(0, 2.15, -1.75, 1.6, 1.3, 1.3, b)
		box("Body", 0, 1.82, -2.5, 0.85, 0.5, 0.45, l)
		box("Eye", 0, 1.98, -2.74, 0.34, 0.2, 0.12, v)
		pair("Eye", 0.22, 1.5, -2.62, 0.13, 0.28, 0.13, WHITE)
		eyes(0.42, 2.3, -2.42, 0.3, g, { cheek = false })
		pair("Body", 0.6, 2.95, -1.6, 0.5, 0.5, 0.3, b, 0, 0, -10)
		pair("Glow", 0.6, 2.92, -1.77, 0.26, 0.28, 0.08, v, 0, 0, -10)
		-- violet stripes and smoke along the spine
		for i = 0, 2 do
			pair("Glow", 0.7, 1.7, 0.35 + i * 0.5, 0.08, 0.62, 0.16, v, 18)
		end
		for i = 0, 2 do
			box(
				"Glow",
				0,
				2.55 - i * 0.06,
				-0.55 + i * 0.6,
				0.24,
				0.75 - i * 0.08,
				0.32,
				if i % 2 == 0 then v else g,
				35
			)
		end
		tube("Body", { { 0, 1.9, 1.8 }, { 0, 1.75, 2.6 }, { 0, 2.3, 3.2 }, { 0, 3.2, 3.3 } }, 0.42, 0.36, b, l)
		-- the tail ends in a glowing fish fin
		box("Glow", 0, 3.7, 3.05, 0.2, 0.95, 0.42, g, -36)
		box("Glow", 0, 3.7, 3.55, 0.22, 0.95, 0.42, g, 36)
	end

	function MODELS.MedusaJelly()
		local g, d, a, stone = "#12C95C", "#17713A", "#FFD54F", "#C3BBAE"
		chunk(0, 3.0, 0, 2.5, 1.8, 2.3, g)
		box("Body", 0, 2.2, 0, 2.75, 0.34, 2.55, d)
		-- stone face
		box("Body", 0, 2.9, -1.16, 1.8, 1.53, 0.32, stone)
		eyes(0.45, 3.05, -1.32, 0.36, a, { cheek = false, brow = "#7A7268" })
		box("Eye", 0, 2.75, -1.36, 0.24, 0.46, 0.2, "#A79E90")
		box("Eye", 0, 2.38, -1.3, 0.6, 0.12, 0.12, INK)
		-- snake hair
		around(6, function(c, s, i)
			local r = if i % 2 == 0 then 1 else 0.72
			local up = if i % 2 == 0 then 0 else 0.55
			local x, z = c * 1.75 * r, s * 1.3 * r + 0.15
			tube(
				"Fin",
				{ { c * 0.7, 3.7, s * 0.6 + 0.15 }, { c * 1.5 * r, 4.2 + up, s * 1.1 * r + 0.15 }, { x, 4.9 + up, z } },
				0.4,
				0.34,
				d,
				"#3BDB6E"
			)
			box("Fin", x, 5.1 + up, z - 0.16, 0.52, 0.42, 0.72, "#7BF08F")
			box("Eye", x, 5.18 + up, z - 0.36, 0.58, 0.14, 0.14, INK)
			box("Eye", x, 4.98 + up, z - 0.6, 0.12, 0.08, 0.3, "#FF3B5C")
		end)
		around(5, function(c, s, i)
			tube(
				"Fin",
				{ { c * 0.85, 2.0, s * 0.85 }, { c * 1.1, 1.1, s * 1.1 }, { c * 0.95, 0.2, s * 0.95 } },
				0.42,
				0.3,
				if i % 2 == 0 then g else d,
				a
			)
		end)
	end

	-- 7 Abyssal Kingdom
	function MODELS.ElephantFish()
		local b, f, ear = "#A0AABD", "#5F7698", "#FFB6C6"
		local hy, hz, fz = quad({
			body = b,
			belly = "#F2F4F8",
			hoof = "#F2F4F8",
			fin = f,
			tip = "#C5D4EA",
			w = 1.9,
			h = 1.6,
			l = 2.4,
			leg = 0.8,
			head = 1.7,
			neck = 0.15,
		})
		pair("Body", 1.45, hy + 0.1, hz + 0.25, 1.3, 1.7, 0.26, b, 0, 14, 6)
		pair("Eye", 1.42, hy + 0.08, hz + 0.08, 0.86, 1.2, 0.1, ear, 0, 14, 6)
		tube("Body", {
			{ 0, hy - 0.2, fz + 0.1 },
			{ 0, hy - 0.8, fz - 0.45 },
			{ 0, hy - 1.45, fz - 0.6 },
			{ 0, hy - 1.65, fz - 1.15 },
			{ 0, hy - 1.2, fz - 1.5 },
		}, 0.62, 0.42, b, "#8D98AD")
		pair("Eye", 0.52, hy - 0.62, fz - 0.4, 0.22, 0.24, 0.9, WHITE, 24)
		face(0.47, hy + 0.2, fz, { eye = 0.36 })
		dorsal(2.5, 0.5, 0.85, f)
	end

	function MODELS.Fangtooth()
		local b, d, a = "#6B3A50", "#3A1D2C", "#A7657F"
		-- tall flat body
		chunk(0, 2.2, 0.2, 1.6, 2.9, 2.6, b)
		box("Eye", 0, 1.5, -0.95, 1.25, 0.9, 0.7, "#B0233E")
		box("Body", 0, 0.85, -0.95, 1.5, 0.6, 1.5, a)
		box("Body", 0, 2.35, -1.2, 1.45, 1.1, 0.7, b)
		-- fangs too big for its mouth
		pair("Eye", 0.55, 1.5, -1.65, 0.26, 1.0, 0.24, WHITE)
		box("Eye", 0, 1.35, -1.62, 0.22, 0.6, 0.2, WHITE)
		pair("Eye", 0.27, 1.45, -1.45, 0.2, 0.75, 0.2, WHITE)
		eyes(0.42, 2.5, -1.58, 0.36, "#FFD23F", { cheek = false, brow = d })
		for i = 0, 4 do
			box(
				"Fin",
				0,
				3.75 - math.abs(i - 1.5) * 0.12,
				-0.6 + i * 0.45,
				0.26,
				0.85 - math.abs(i - 1.5) * 0.1,
				0.26,
				if i % 2 == 0 then d else a,
				24
			)
		end
		for i = 0, 2 do
			pair("Fin", 0.82, 2.7 - i * 0.55, 0.35 + (i % 2) * 0.4, 0.08, 0.34, 0.34, d)
		end
		sideFins(0.72, 1.4, 0.2, 1.1, d, a)
		tail(2.0, 1.65, 1.15, d, a, b)
	end

	function MODELS.SeaLion()
		local b, m, c, f = "#F0AC48", "#9C4A12", "#FFE3AC", "#FFD54F"
		-- lion in front, seal behind
		chunk(0, 1.35, 0.55, 1.7, 1.5, 2.3, b)
		chunk(0, 1.05, 2.0, 1.2, 1.0, 1.6, b)
		fluke(1.0, 3.0, 1.35, m, f)
		box("Body", 0, 0.68, 0.8, 1.1, 0.34, 2.4, c)
		pair("Fin", 0.62, 0.65, -0.35, 0.54, 1.2, 0.54, b)
		pair("Fin", 0.75, 0.16, -0.65, 0.8, 0.3, 1.0, m, 0, -16)
		-- mane
		box("Body", 0, 2.55, -0.65, 2.6, 2.5, 0.6, m)
		box("Body", 0, 2.55, -0.5, 2.4, 2.4, 0.66, "#B95F1C", 0, 0, 45)
		box("Body", 0, 1.35, -0.75, 1.2, 0.8, 0.5, m)
		chunk(0, 2.55, -1.15, 1.7, 1.5, 1.2, b)
		pair("Body", 0.78, 3.45, -1.05, 0.5, 0.46, 0.34, b)
		pair("Eye", 0.78, 3.43, -1.24, 0.26, 0.24, 0.08, c)
		box("Body", 0, 2.22, -1.85, 0.95, 0.56, 0.42, c)
		box("Eye", 0, 2.46, -2.06, 0.42, 0.26, 0.16, INK)
		pair("Eye", 0.72, 2.2, -2.0, 0.55, 0.07, 0.07, WHITE, 0, 0, 10)
		face(0.46, 2.8, -1.76, { eye = 0.36, cheek = false })
		pair("Fin", 0.95, 1.0, 1.3, 0.8, 0.24, 0.55, f, 0, -24, -20)
	end

	function MODELS.GhostShark()
		local b, f, g = "#E4EEFA", "#8FA6D0", "#7CF3FF"
		chunk(0, 2.0, -0.2, 1.9, 1.7, 2.7, b)
		-- pointed snout over a grin
		box("Body", 0, 2.55, -1.75, 1.7, 0.95, 1.3, b)
		box("Body", 0, 2.32, -2.5, 1.1, 0.42, 0.4, b)
		eyes(0.5, 2.66, -2.41, 0.34, g, { cheek = false })
		box("Eye", 0, 1.75, -1.55, 1.3, 0.8, 0.5, "#2B3560")
		box("Body", 0, 1.3, -1.85, 1.35, 0.34, 1.1, "#C6D6EE")
		teeth(5, 1.98, -2.2, 0.28, 0.2, 0.36)
		for i = 0, 2 do
			pair("Glow", 0.97, 2.0, -0.6 + i * 0.3, 0.06, 0.8, 0.12, g)
		end
		dorsal(2.8, -0.1, 1.4, f)
		sideFins(0.9, 1.5, -0.3, 1.4, f, b)
		-- the body thins out into a wisp with a ragged hem
		tube(
			"Body",
			{ { 0, 2.0, 0.9 }, { 0.2, 1.8, 1.8 }, { -0.2, 1.9, 2.6 }, { 0, 2.3, 3.2 } },
			1.3,
			0.6,
			b,
			"#C6D6EE"
		)
		for i = 0, 2 do
			box("Fin", (i % 2) * 0.3 - 0.15, 1.05 + i * 0.12, 0.5 + i * 0.75, 0.9 - i * 0.2, 0.7, 0.34, f, 24)
		end
		box("Fin", 0, 3.1, 3.6, 0.28, 1.5, 0.6, f, 30)
		box("Glow", 0, 3.8, 4.0, 0.38, 0.5, 0.44, g, 30)
		box("Fin", 0, 1.8, 3.5, 0.28, 0.8, 0.5, f, -32)
	end

	function MODELS.GorillaGrouper()
		local b, c, d, f = "#46657A", "#A9C2CE", "#24343F", "#5FA0B8"
		chunk(0, 2.1, 0.35, 2.3, 2.0, 1.8, b)
		pair("Body", 0.46, 2.3, -0.55, 0.84, 0.8, 0.24, c)
		box("Body", 0, 1.5, -0.52, 1.3, 0.6, 0.2, c)
		-- knuckle-walking arms
		pair("Body", 1.5, 2.45, 0, 0.85, 1.4, 0.9, b, 0, 0, 14)
		pair("Body", 1.75, 1.2, -0.3, 0.92, 1.4, 0.92, b)
		pair("Fin", 1.75, 0.34, -0.45, 1.05, 0.62, 1.08, d)
		pair("Fin", 0.62, 0.7, 0.55, 0.75, 1.1, 0.85, b)
		pair("Fin", 0.62, 0.18, 0.35, 0.8, 0.34, 1.15, d)
		chunk(0, 3.55, -0.45, 1.75, 1.4, 1.35, b)
		box("Body", 0, 3.35, -1.1, 1.4, 1.0, 0.3, c)
		box("Body", 0, 3.98, -1.12, 1.55, 0.26, 0.42, d)
		face(0.4, 3.6, -1.28, { eye = 0.32, cheek = false })
		-- grouper lips
		box("Eye", 0, 3.12, -1.32, 1.15, 0.2, 0.34, "#E88A8A")
		box("Eye", 0, 2.92, -1.28, 0.95, 0.18, 0.3, "#C96A72")
		-- fish half: cheek fins, spiny back, tail
		pair("Fin", 1.12, 3.5, -0.1, 0.62, 0.8, 0.2, f, 0, -30, -8)
		for i = 0, 3 do
			box("Fin", 0, 4.45 - i * 0.42, -0.4 + i * 0.5, 0.26, 0.85, 0.36, if i % 2 == 0 then f else d, 28 + i * 8)
		end
		tail(1.5, 1.55, 1.15, f, c, b)
	end

	function MODELS.BlueWhale()
		local b, c, d = "#3B82D0", "#B9DDF7", "#1E4C86"
		-- long and low
		chunk(0, 1.75, -1.3, 2.5, 1.7, 3.8, b)
		box("Body", 0, 0.92, -1.45, 2.3, 0.9, 3.7, c)
		for i = -2, 2 do
			box("Fin", i * 0.42, 0.86, -1.5, 0.1, 0.86, 3.72, "#7FB4DE")
		end
		chunk(0, 1.65, 1.1, 1.95, 1.45, 2.2, b)
		chunk(0, 1.65, 2.4, 1.15, 0.95, 1.4, b)
		fluke(1.7, 3.15, 1.8, b, d)
		box("Eye", 0, 1.36, -3.29, 2.0, 0.1, 0.12, d)
		face(0.78, 1.82, -3.24, { eye = 0.38, cheek = false })
		pair("Eye", 0.98, 1.13, -3.36, 0.32, 0.16, 0.08, k.PINK)
		pair("Fin", 1.75, 0.85, -0.7, 1.5, 0.28, 0.8, d, 0, -30, -18)
		pair("Fin", 2.45, 0.55, -0.2, 0.6, 0.3, 0.6, b, 0, -30, -18)
		dorsal(2.2, 1.7, 0.6, d)
		for _, p in { { 0.6, -1.6 }, { -0.5, -0.9 }, { 0.35, -0.2 }, { -0.6, -2.1 } } do
			box("Body", p[1], 2.6, p[2], 0.34, 0.1, 0.34, "#7CB8EE")
		end
		box("Fin", 0, 3.05, -1.7, 0.36, 1.0, 0.36, "#D6F1FF")
		pair("Fin", 0.5, 3.6, -1.7, 0.8, 0.3, 0.32, "#D6F1FF", 0, 0, 26)
		pair("Fin", 0.95, 3.5, -1.7, 0.3, 0.5, 0.3, WHITE)
	end

	function MODELS.CrystalKraken()
		local b, d, g = "#7FE3FA", "#2E93BC", "#D6FCFF"
		chunk(0, 3.0, 0.1, 2.1, 2.0, 2.0, b)
		eyes(0.5, 2.95, -0.93, 0.44, WHITE, { brow = d })
		-- crystal crown
		box("Glow", 0, 4.75, 0.15, 0.6, 1.9, 0.6, g, 0, 45)
		pair("Glow", 0.62, 4.45, 0.1, 0.46, 1.4, 0.46, "#9FF2FF", 0, 30, -20)
		pair("Glow", 1.08, 3.95, 0.25, 0.4, 1.1, 0.4, g, 0, 20, -42)
		box("Glow", 0, 4.3, 0.85, 0.46, 1.3, 0.46, "#9FF2FF", 28, 45)
		box("Glow", 0, 3.8, -0.92, 0.32, 0.32, 0.14, g, 0, 0, 45)
		around(8, function(c, s, i)
			local z = 0.1
			tube(
				"Fin",
				{ { c * 0.8, 2.1, z + s * 0.8 }, { c * 1.6, 0.9, z + s * 1.6 }, { c * 2.5, 0.35, z + s * 2.5 } },
				0.7,
				0.5,
				if i % 2 == 0 then b else "#5CCBEA",
				d
			)
			box("Glow", c * 2.75, 0.85, z + s * 2.75, 0.36, 1.1, 0.36, g, 0, -math.deg(math.atan2(s, c)), -14)
		end)
	end

	function MODELS.RoyalGriffin()
		local b, w, y, a = "#E9A83A", WHITE, "#FFD54F", "#4DD0E1"
		local hy, hz, fz = quad({
			body = b,
			belly = "#FFF0C2",
			hoof = "#8D5A2B",
			fin = a,
			tip = y,
			w = 1.6,
			h = 1.4,
			l = 2.4,
			leg = 1.0,
			head = 0.9,
			neck = 0.8,
		})
		-- eagle head over a feather ruff
		chunk(0, hy, hz, 1.6, 1.4, 1.4, w)
		box("Body", 0, hy - 0.85, hz + 0.25, 1.5, 0.8, 1.2, w)
		box("Body", 0, hy - 1.4, hz + 0.1, 1.15, 0.6, 0.9, w)
		fz -= 0.28
		box("Eye", 0, hy - 0.18, fz - 0.3, 0.6, 0.46, 0.75, "#FF9F1C")
		box("Eye", 0, hy - 0.48, fz - 0.56, 0.42, 0.4, 0.28, "#E07A10")
		face(0.45, hy + 0.12, fz, { eye = 0.34, brow = "#C98A1E" })
		-- crown
		box("Glow", 0, hy + 0.84, hz, 1.2, 0.3, 1.2, y)
		for _, p in { { -0.46, -0.46 }, { 0.46, -0.46 }, { -0.46, 0.46 }, { 0.46, 0.46 } } do
			box("Glow", p[1], hy + 1.15, hz + p[2], 0.28, 0.5, 0.28, y)
		end
		box("Glow", 0, hy + 0.9, hz - 0.62, 0.3, 0.3, 0.12, a, 0, 0, 45)
		-- raised wings
		for i = 0, 3 do
			pair(
				"Fin",
				1.05 + i * 0.52,
				3.0 + i * 0.3,
				0.35 + i * 0.08,
				0.74,
				2.2 - i * 0.2,
				0.34,
				if i % 2 == 0 then w else "#FFE9A8",
				18,
				0,
				-18
			)
		end
		pair("Glow", 2.95, 4.85, 0.85, 0.42, 0.7, 0.3, y, 18, 0, -24)
	end

	-- 8 The Forgotten Deep
	function MODELS.Bonefish()
		local b, d, g = "#F3ECD8", "#CFC3A2", "#5CFFE0"
		-- skull
		chunk(0, 1.9, -1.5, 1.6, 1.7, 1.5, b)
		box("Body", 0, 1.0, -1.65, 1.15, 0.3, 1.2, d)
		teeth(4, 1.18, -2.2, 0.27, 0.15, 0.28)
		pair("Eye", 0.42, 2.05, -2.25, 0.58, 0.68, 0.14, INK)
		pair("Glow", 0.42, 2.05, -2.32, 0.24, 0.28, 0.1, g)
		pair("Eye", 0.12, 1.62, -2.26, 0.12, 0.2, 0.1, INK)
		-- spine and ribs
		for i = 0, 4 do
			local z, h = -0.5 + i * 0.55, 1.2 - i * 0.16
			box("Body", 0, 1.9, z, 0.42, 0.42, 0.44, if i % 2 == 0 then b else d)
			box("Fin", 0, 1.9 + 0.2 + h * 0.4, z + 0.1, 0.2, h * 0.85, 0.24, b, 20)
			pair("Fin", 0.5 - i * 0.05, 1.85 - h * 0.45, z, 0.2, h, 0.24, b, 14, 0, 22)
		end
		seg("Body", { 0, 1.9, -0.8 }, { 0, 1.9, 2.4 }, 0.24, 0.24, d)
		tail(1.9, 2.4, 1.1, b, d, d)
	end

	function MODELS.MammothFish()
		local b, d, c = "#96603C", "#5E3820", "#FFF3D6"
		local hy, hz, fz = quad({
			body = b,
			belly = d,
			hoof = "#EADBC0",
			fin = "#5B7F9C",
			tip = "#A9CBE0",
			w = 2.1,
			h = 1.9,
			l = 2.6,
			leg = 0.8,
			head = 1.8,
			neck = 0.25,
		})
		-- shaggy coat, shoulder hump and hair dome
		for i = 0, 2 do
			pair("Fin", 1.08, 1.25 - (i % 2) * 0.14, -0.65 + i * 0.78, 0.24, 1.2, 0.68, d)
		end
		box("Body", 0, 2.85, -0.1, 1.5, 0.5, 1.4, d)
		box("Body", 0, hy + 1.05, hz + 0.1, 1.35, 0.5, 1.3, d)
		box("Body", 0, hy + 0.78, fz - 0.02, 0.9, 0.5, 0.3, d)
		pair("Body", 1.08, hy + 0.05, hz + 0.3, 0.5, 0.75, 0.3, d, 0, 20, 10)
		tube("Body", {
			{ 0, hy - 0.3, fz + 0.1 },
			{ 0, hy - 1.0, fz - 0.4 },
			{ 0, hy - 1.9, fz - 0.45 },
			{ 0, hy - 2.25, fz - 0.85 },
		}, 0.62, 0.42, b, "#80502F")
		-- great curled tusks
		local tusk = {
			{ 0.55, hy - 0.6, fz + 0.1 },
			{ 0.95, hy - 1.35, fz - 0.6 },
			{ 1.0, hy - 1.3, fz - 1.4 },
			{ 0.6, hy - 0.7, fz - 1.8 },
		}
		tube("Eye", tusk, 0.36, 0.24, c, WHITE)
		tube("Eye", mirror(tusk), 0.36, 0.24, c, WHITE)
		face(0.52, hy + 0.15, fz, { eye = 0.36, cheek = false })
	end

	function MODELS.SabertoothFish()
		local b, c, d = "#E0A052", "#FFF0D8", "#7A4524"
		local hy, hz, fz = quad({
			body = b,
			belly = c,
			hoof = c,
			fin = d,
			tip = c,
			w = 1.65,
			h = 1.45,
			l = 2.6,
			leg = 0.75,
			head = 1.75,
			neck = 0.05,
		})
		box("Body", 0, 2.25, -0.45, 1.25, 0.4, 1.0, b)
		for i = 0, 2 do
			pair("Fin", 0.84, 1.65, -0.35 + i * 0.55, 0.08, 0.75 - i * 0.1, 0.2, d, 14)
			box("Fin", 0, 2.24 - (if i == 0 then -0.2 else 0), -0.35 + i * 0.6, 0.85, 0.12, 0.2, d)
		end
		-- wide muzzle and the sabers
		box("Body", 0, hy - 0.38, fz - 0.24, 1.15, 0.6, 0.6, c)
		box("Eye", 0, hy - 0.12, fz - 0.56, 0.44, 0.28, 0.14, INK)
		pair("Eye", 0.36, hy - 1.0, fz - 0.42, 0.24, 1.2, 0.26, WHITE)
		pair("Body", 0.92, hy - 0.35, hz + 0.05, 0.4, 0.75, 0.6, c, 0, 0, 14)
		pair("Body", 0.65, hy + 0.95, hz + 0.05, 0.54, 0.5, 0.34, b)
		pair("Eye", 0.65, hy + 0.93, hz - 0.14, 0.28, 0.26, 0.08, d)
		face(0.48, hy + 0.22, fz, { eye = 0.36, cheek = false })
	end

	function MODELS.DodoFish()
		local b, c, y, d = "#93A1BC", "#E6EBF4", "#FFD02E", "#6B4630"
		chunk(0, 1.75, 0.35, 2.1, 1.9, 2.3, b)
		box("Body", 0, 1.35, -0.72, 1.4, 1.1, 0.3, c)
		box("Body", 0, 2.85, -0.45, 1.1, 1.1, 1.0, b)
		chunk(0, 3.75, -0.6, 1.6, 1.4, 1.4, b)
		box("Body", 0, 3.55, -1.25, 1.2, 0.95, 0.24, c)
		-- hooked beak
		box("Eye", 0, 3.42, -1.75, 0.78, 0.62, 0.9, y)
		box("Eye", 0, 3.28, -2.35, 0.66, 0.8, 0.46, "#F08A1C")
		box("Eye", 0, 2.84, -2.4, 0.42, 0.24, 0.3, d)
		face(0.52, 3.95, -1.38, { eye = 0.36 })
		-- head plume, stubby wings, big feet
		box("Fin", 0, 4.6, -0.45, 0.26, 0.6, 0.3, c, 20)
		pair("Fin", 0.2, 4.5, -0.3, 0.2, 0.46, 0.26, c, 30, 0, -24)
		pair("Fin", 1.2, 1.95, 0.25, 0.36, 0.95, 1.1, "#74829F", 0, 0, 16)
		pair("Fin", 1.4, 1.5, 0.55, 0.3, 0.5, 0.7, c, 0, 0, 16)
		pair("Fin", 0.5, 0.6, 0.15, 0.32, 0.8, 0.32, y)
		pair("Fin", 0.5, 0.16, -0.15, 0.75, 0.3, 1.0, y)
		-- curly rump feathers over a fish tail
		box("Fin", 0, 2.85, 1.25, 0.6, 0.7, 0.5, c, 24)
		pair("Fin", 0.42, 2.7, 1.3, 0.4, 0.5, 0.42, c, 24, 0, -22)
		tail(1.7, 1.75, 1.15, "#4FB7C9", "#B8EEF5", b)
	end

	function MODELS.Megalodon()
		local b, c, d = "#5B7392", "#E3EAF1", "#2C3B50"
		chunk(0, 2.2, 0.5, 2.6, 2.4, 4.0, b)
		box("Body", 0, 1.1, 0.5, 1.9, 0.6, 3.1, c)
		-- open jaws
		box("Body", 0, 2.75, -2.0, 2.3, 1.3, 1.7, b)
		box("Body", 0, 2.85, -2.95, 1.7, 0.85, 0.5, b)
		box("Eye", 0, 1.65, -1.75, 1.85, 1.0, 1.2, "#B0233E")
		box("Body", 0, 0.9, -1.95, 2.1, 0.55, 1.9, c, -6)
		teeth(5, 2.0, -2.77, 0.42, 0.28, 0.55)
		teeth(4, 1.4, -2.72, 0.46, 0.28, 0.55)
		pair("Eye", 1.0, 1.98, -2.25, 0.24, 0.45, 0.24, WHITE)
		pair("Eye", 0.95, 1.42, -2.2, 0.24, 0.45, 0.24, WHITE)
		face(0.62, 2.95, -3.22, { eye = 0.34, cheek = false, brow = d })
		-- battle scars and gills
		box("Fin", 1.17, 2.95, -1.9, 0.06, 0.12, 0.95, "#F2B8B8", 32)
		for i = 0, 2 do
			pair("Eye", 1.31, 2.2, -0.6 + i * 0.36, 0.06, 0.95, 0.13, d)
		end
		dorsal(3.4, 0.5, 1.7, d)
		sideFins(1.2, 1.4, 0.1, 1.7, d, b)
		tail(2.3, 2.9, 1.7, d, b, b)
	end

	function MODELS.AncientWhale()
		local b, d, g, stone = "#2F66A0", "#173A5E", "#9FE8FF", "#93AFC4"
		chunk(0, 2.0, -1.3, 2.7, 2.2, 3.2, b)
		chunk(0, 2.15, 1.0, 2.1, 1.7, 2.6, b)
		-- the tail stands up out of the water
		tube("Body", { { 0, 2.1, 2.0 }, { 0, 2.6, 2.9 }, { 0, 3.5, 3.4 } }, 1.25, 0.9, b, "#28598E")
		pair("Fin", 0.75, 4.05, 3.45, 1.4, 0.75, 0.3, d, 0, 0, 24)
		pair("Fin", 1.5, 4.45, 3.45, 0.6, 0.7, 0.32, g, 0, 0, 24)
		-- stone jaw and brow
		box("Body", 0, 1.0, -1.5, 2.56, 0.7, 3.1, stone)
		for i = -2, 2 do
			box("Fin", i * 0.45, 0.72, -2.85, 0.26, 0.9 - math.abs(i) * 0.14, 0.42, "#D3E2EC")
		end
		box("Body", 0, 2.75, -2.75, 2.32, 0.34, 0.5, stone)
		eyes(0.76, 2.1, -2.93, 0.36, g, { cheek = false })
		-- glowing cracks
		for i = 0, 2 do
			pair("Glow", 1.36, 2.1 + (i % 2) * 0.24, -2.0 + i * 0.6, 0.06, 0.12, 0.7, g, if i % 2 == 0 then 36 else -36)
			pair("Glow", 1.06, 2.1 + (i % 2) * 0.22, 0.3 + i * 0.5, 0.06, 0.12, 0.6, g, if i % 2 == 0 then 36 else -36)
		end
		-- crystals on the back
		for i = 0, 3 do
			box(
				"Glow",
				if i % 2 == 0 then 0.32 else -0.32,
				3.4 - i * 0.07,
				-1.9 + i * 0.9,
				0.42,
				1.3 - i * 0.15,
				0.42,
				if i % 2 == 0 then g else "#5CC8F0",
				14,
				45,
				if i % 2 == 0 then -10 else 10
			)
		end
		-- long humpback flippers
		pair("Fin", 1.9, 1.0, -0.5, 1.6, 0.32, 0.9, d, 0, -24, -20)
		pair("Fin", 2.75, 0.62, 0.0, 0.8, 0.34, 0.75, stone, 0, -24, -20)
	end

	function MODELS.Plesiosaur()
		local b, c, d, g = "#45A866", "#D3EDA8", "#236B40", "#B2FF59"
		chunk(0, 1.4, 0.8, 2.3, 1.6, 3.0, b)
		box("Body", 0, 0.7, 0.8, 1.6, 0.34, 2.3, c)
		tube("Body", {
			{ 0, 1.6, -0.4 },
			{ 0, 2.3, -1.3 },
			{ 0, 3.3, -1.6 },
			{ 0, 4.3, -1.55 },
		}, 1.1, 0.8, b, "#3B9559")
		for i = 0, 2 do
			box(
				"Fin",
				0,
				2.25 + i * 0.75,
				-1.85 - math.min(i, 1) * 0.25 + (if i == 2 then 0.08 else 0),
				0.6 - i * 0.05,
				0.5,
				0.3,
				c
			)
		end
		chunk(0, 4.75, -1.95, 1.45, 1.2, 1.5, b)
		box("Body", 0, 4.45, -2.85, 1.05, 0.6, 0.7, b)
		box("Eye", 0, 4.3, -3.21, 0.85, 0.1, 0.06, d)
		pair("Eye", 0.24, 4.62, -3.21, 0.12, 0.14, 0.06, d)
		pair("Eye", 0.36, 4.14, -3.19, 0.14, 0.24, 0.12, WHITE)
		face(0.44, 5.0, -2.71, { eye = 0.34, cheek = false })
		pair("Eye", 0.56, 4.5, -2.95, 0.12, 0.16, 0.3, k.PINK)
		-- glowing crest and back spots
		for i = 0, 2 do
			box("Glow", 0, 5.5 - i * 0.25, -1.75 + i * 0.4, 0.26, 0.6 - i * 0.1, 0.36, g, 24)
		end
		for i = 0, 3 do
			box("Glow", 0, 2.3 - math.abs(i - 1) * 0.06, -0.1 + i * 0.62, 0.34, 0.5, 0.34, g, 0, 45)
			pair("Glow", 1.16, 1.5, -0.1 + i * 0.6, 0.08, 0.28, 0.28, g, 45)
		end
		-- four flippers
		for _, z in { -0.1, 1.8 } do
			pair("Fin", 1.6, 0.8, z, 1.3, 0.3, 0.8, d, 0, -26, -20)
			pair("Fin", 2.25, 0.5, z + 0.35, 0.65, 0.32, 0.6, g, 0, -26, -20)
		end
		tube("Body", { { 0, 1.4, 2.1 }, { 0, 1.25, 3.0 }, { 0, 1.35, 3.8 } }, 0.9, 0.55, b, d)
	end

	function MODELS.TheForgottenOne()
		local w, s, v, t = WHITE, "#D6CDFB", "#B05CFF", "#5CFFE0"
		local path = {
			{ 0, 4.7, -2.0 },
			{ 0, 3.6, -1.5 },
			{ 0, 2.4, -1.6 },
			{ 0, 1.2, -1.5 },
			{ 0, 0.8, -0.6 },
			{ 0, 1.7, 0.2 },
			{ 0, 2.7, 0.8 },
			{ 0, 2.1, 1.7 },
			{ 0, 1.0, 2.1 },
			{ 0, 1.0, 3.0 },
			{ 0, 2.0, 3.6 },
		}
		tube("Body", path, 1.35, 0.6, w, s)
		-- light under every scale row
		for i = 1, #path - 1 do
			local p, q = path[i], path[i + 1]
			local r = 1.35 - (i - 1) * 0.083
			local dy, dz = q[2] - p[2], q[3] - p[3]
			local len = math.sqrt(dy * dy + dz * dz)
			-- spine plates stand off the back, away from the belly
			local ny, nz = dz / len, -dy / len
			box(
				"Glow",
				0,
				(p[2] + q[2]) / 2 + ny * r * 0.72,
				(p[3] + q[3]) / 2 + nz * r * 0.72,
				0.26,
				0.7,
				0.42,
				if i % 2 == 0 then t else v,
				math.deg(math.atan2(-dy, dz)) + 20
			)
		end
		-- pale mask with four eyes
		chunk(0, 5.2, -2.4, 1.9, 1.5, 1.7, w)
		box("Body", 0, 4.75, -3.35, 1.2, 0.7, 0.7, s)
		box("Glow", 0, 4.6, -3.71, 0.95, 0.12, 0.06, v)
		eyes(0.52, 5.3, -3.26, 0.36, v, { cheek = false })
		pair("Glow", 0.36, 5.88, -2.98, 0.22, 0.3, 0.14, t)
		-- crown of horns
		pair("Glow", 0.62, 6.35, -2.1, 0.3, 1.1, 0.34, v, 20, 0, -18)
		pair("Fin", 1.05, 5.95, -1.9, 0.28, 0.9, 0.32, w, 20, 0, -48)
		box("Glow", 0, 6.45, -2.2, 0.32, 1.3, 0.36, t, 14)
		-- wing fins at the neck
		for i = 0, 3 do
			pair(
				"Fin",
				1.05 + i * 0.66,
				3.1 + i * 0.36,
				-1.0 + (i % 2) * 0.08,
				0.8,
				2.3 - i * 0.36,
				0.26,
				if i % 2 == 0 then "#7F5AF0" else "#B79CFF",
				0,
				-8,
				-20
			)
		end
		pair("Glow", 3.5, 4.7, -0.9, 0.44, 1.2, 0.3, t, 0, -8, -20)
		pair("Glow", 2.2, 2.3, -0.92, 0.34, 0.7, 0.3, v, 0, -8, -20)
		-- tail fan
		box("Glow", 0, 2.75, 3.75, 0.3, 1.3, 0.42, v, 4)
		pair("Glow", 0.42, 2.6, 3.8, 0.28, 1.0, 0.36, t, 4, 0, -34)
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
