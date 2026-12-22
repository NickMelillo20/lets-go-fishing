--!strict
-- The hook each rod fishes with (rod id -> model), as block models in the shape and colors of that rod. Kit: Blocks/Kit.
-- All share one frame, so client/HookModel can hang any of them on the line: looked at from +Z, x right, y up, the ring at
-- the top ends at (0, 1.94), a fish sits in the bend at (0.6, -0.6), everything within x -1.7..1.7, y -1.4..2.
-- Box name "Ring" = the eyelet: it takes the color of the Fishing Hook upgrade.

return function(k: any): { [string]: () -> () }
	local box = k.box
	local WHITE, INK, GOLD = k.WHITE, k.INK, k.GOLD

	-- a bar from one point to another, w thick
	local function bar(
		x1: number,
		y1: number,
		x2: number,
		y2: number,
		w: number,
		color: string,
		name: string?,
		z: number?,
		d: number?
	)
		local dx, dy = x2 - x1, y2 - y1
		local long = math.sqrt(dx * dx + dy * dy)
		box(
			name or "Body",
			(x1 + x2) / 2,
			(y1 + y2) / 2,
			z or 0,
			w,
			long + w * 0.35,
			d or w,
			color,
			0,
			0,
			math.deg(math.atan2(-dx, dy))
		)
	end

	-- bars through a list of points; the colors take turns, w runs to w2
	local function path(points: { { number } }, w: number, w2: number, colors: { string }, name: string?)
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			bar(
				a[1],
				a[2],
				b[1],
				b[2],
				w + (w2 - w) * (i - 1) / math.max(1, #points - 2),
				colors[(i - 1) % #colors + 1],
				name
			)
		end
	end

	local function ring()
		box("Ring", 0, 1.86, 0, 0.42, 0.16, 0.2, "#D5DCE8")
		box("Ring", 0, 1.46, 0, 0.42, 0.16, 0.2, "#D5DCE8")
		box("Ring", -0.2, 1.66, 0, 0.16, 0.4, 0.2, "#D5DCE8")
		box("Ring", 0.2, 1.66, 0, 0.16, 0.4, 0.2, "#D5DCE8")
	end

	-- the round bend from the foot of the shank to under the point, r = 0.6
	local function bend(from: number?, to: number?): { { number } }
		local points = {}
		for i = 0, 6 do
			local a = math.pi * (1 + (from or 0) + ((to or 1) - (from or 0)) * i / 6)
			points[i + 1] = { 0.6 + math.cos(a) * 0.6, -0.5 + math.sin(a) * 0.6 }
		end
		return points
	end

	local function shank(colors: { string }, w: number, parts: number)
		for i = 1, parts do
			local top = 1.42 - 1.92 * (i - 1) / parts
			bar(0, top, 0, 1.42 - 1.92 * i / parts, w, colors[(i - 1) % #colors + 1])
		end
	end

	-- the classic point: up, sharp, with a barb inward
	local function point(color: string, w: number, name: string?)
		bar(1.2, -0.5, 1.2, 0.1, w, color, name)
		box(name or "Body", 1.2, 0.22, 0, w * 0.72, w * 0.72, w * 0.8, color, 0, 0, 45)
		bar(1.12, 0.14, 0.86, -0.12, w * 0.55, color, name)
	end

	local function hook(colors: { string }, tip: string, w: number, parts: number?, tipName: string?)
		ring()
		shank(colors, w, parts or 4)
		path(bend(), w, w * 0.88, colors)
		point(tip, w * 0.85, tipName)
	end

	local function leaf(x: number, y: number, long: number, rz: number, color: string, vein: string, z: number?)
		box("Fin", x, y, z or 0, 0.3, long, 0.12, color, 0, 0, rz)
		box("Fin", x, y, z or 0, 0.18, long * 1.35, 0.12, color, 0, 0, rz)
		box("Fin", x, y, (z or 0) + 0.05, 0.06, long * 1.1, 0.1, vein, 0, 0, rz)
	end

	local function gem(x: number, y: number, z: number, s: number, color: string, light: string)
		box("Glow", x, y, z, s, s, s * 0.7, color, 0, 0, 45)
		box("Glow", x, y, z + s * 0.12, s * 0.5, s * 0.5, s * 0.7, light, 0, 0, 45)
	end

	local hooks: { [string]: () -> () } = {}

	-- ---------------------------------------------------------------- wood and plants
	function hooks.Twig()
		ring()
		local a, b = "#8B5A2B", "#7A4C22"
		path({ { 0.02, 1.42 }, { -0.1, 0.9 }, { 0.06, 0.35 }, { -0.04, -0.15 }, { 0, -0.5 } }, 0.32, 0.32, { a, b })
		path(bend(), 0.32, 0.24, { a, b })
		bar(1.2, -0.5, 1.26, 0.12, 0.22, a)
		box("Body", 1.28, 0.24, 0, 0.15, 0.2, 0.15, "#D9A866")
		bar(-0.06, 0.72, -0.5, 1.02, 0.17, b) -- a side twig with its leaf
		leaf(-0.72, 1.16, 0.36, 58, "#6BBF3A", "#3F8A25")
		bar(0.02, 0.1, 0.32, 0.32, 0.15, b)
		box("Body", 0, 1.22, 0, 0.44, 0.12, 0.42, "#E8D9A8") -- the string
		box("Body", 0, 1.06, 0, 0.42, 0.1, 0.4, "#CDB97E")
	end

	function hooks.Bamboo()
		hook({ "#9CCB4F" }, "#D9E88A", 0.32, 3)
		for _, y in { 1.2, 0.62, 0.02 } do
			box("Body", 0, y, 0, 0.44, 0.13, 0.44, "#5E8A2C")
		end
		box("Body", 0.6, -1.1, 0, 0.13, 0.44, 0.42, "#5E8A2C")
		box("Body", 1.2, -0.42, 0, 0.4, 0.12, 0.4, "#5E8A2C")
		leaf(-0.42, 0.86, 0.5, 62, "#7ED957", "#3F8A25")
		leaf(-0.38, 0.5, 0.34, 108, "#5DBB3B", "#2F7A20")
	end

	function hooks.Willow()
		local a, b = "#8FA83E", "#74902F"
		hook({ a, b }, "#C8D86A", 0.26, 4)
		for i, x in { -0.72, -0.46, 0.4 } do -- hanging strands
			local top = 1.18 - i * 0.05
			bar(0, 1.2, x, top, 0.1, "#5E7A2A")
			for j = 1, 5 - i % 2 do
				box(
					"Fin",
					x + (j % 2 * 2 - 1) * 0.07,
					top - j * 0.24,
					0.05,
					0.16,
					0.24,
					0.1,
					if j % 2 == 0 then "#B9E05A" else "#8CCB3E",
					0,
					0,
					(j % 2 * 2 - 1) * 24
				)
			end
		end
	end

	function hooks.Reed()
		hook({ "#D3C57C", "#C4B262" }, "#EFE3A6", 0.24, 5)
		box("Body", 0, 0.62, 0, 0.5, 0.86, 0.5, "#7A4A26") -- the cattail
		box("Body", 0, 0.62, 0, 0.4, 1.02, 0.4, "#8E5A30")
		box("Body", 0, 0.62, 0, 0.56, 0.6, 0.38, "#6B3F1E")
		bar(-0.04, -0.4, -0.62, 0.9, 0.15, "#6FA83C", "Fin", -0.12, 0.08)
		bar(-0.04, -0.4, -0.36, 0.5, 0.15, "#8CC552", "Fin", 0.12, 0.08)
		bar(0.04, -0.4, 0.42, 1.05, 0.13, "#5E9430", "Fin", -0.16, 0.08)
	end

	function hooks.Cork()
		hook({ "#B9C2CF", "#A7B1C0" }, "#E3E9F2", 0.2, 3)
		local function float(y: number, h: number, w: number, color: string)
			box("Body", 0, y, 0, w, h, w, color)
			box("Body", 0, y, 0, w * 0.76, h, w * 1.2, color, 0, 0, 0)
			box("Body", 0, y, 0, w * 1.2, h, w * 0.76, color)
		end
		float(1.12, 0.18, 0.42, "#FF5A4E")
		float(0.9, 0.28, 0.68, "#FF4B4B")
		float(0.66, 0.2, 0.78, WHITE)
		float(0.42, 0.28, 0.72, "#D8A66E")
		float(0.18, 0.2, 0.48, "#C08B54")
		box("Body", 0.24, 0.5, 0.42, 0.1, 0.1, 0.08, "#A06F3E")
		box("Body", -0.16, 0.36, 0.42, 0.12, 0.08, 0.08, "#A06F3E")
	end

	function hooks.Driftwood()
		ring()
		local a, b = "#A89F91", "#948A7B"
		path({ { 0, 1.42 }, { 0.1, 0.95 }, { -0.08, 0.4 }, { 0.04, -0.1 }, { 0, -0.5 } }, 0.42, 0.4, { a, b })
		path(bend(), 0.4, 0.3, { b, a })
		bar(1.2, -0.5, 1.12, 0.02, 0.26, a)
		bar(1.12, 0, 0.94, 0.28, 0.17, b) -- a forked point
		bar(1.14, 0, 1.36, 0.34, 0.18, a)
		bar(-0.05, 0.55, -0.56, 0.78, 0.22, b)
		bar(-0.52, 0.76, -0.7, 1.12, 0.15, a)
		box("Body", 0.06, 0.82, 0.18, 0.26, 0.3, 0.18, "#5B5348") -- knots
		box("Body", 0.06, 0.82, 0.24, 0.12, 0.15, 0.16, "#3E382F")
		box("Body", 0.44, -1.06, 0.17, 0.24, 0.2, 0.16, "#5B5348")
		box("Fin", -0.2, -0.3, 0.14, 0.2, 0.46, 0.14, "#5FA05A", 0, 0, 14) -- seaweed
		box("Fin", -0.3, -0.62, 0.14, 0.15, 0.4, 0.12, "#7CC06A", 0, 0, -16)
	end

	-- ---------------------------------------------------------------- made of metal, glass and shell
	function hooks.Brass()
		hook({ "#D9A93A", "#C0902A" }, "#FFE08A", 0.28, 4)
		for i = 0, 3 do -- a gear on the shank
			box("Body", -0.02, 0.5, 0.06, 0.24, 1.16, 0.24, "#B07F22", 0, 0, i * 45)
		end
		for i = 0, 1 do
			box("Body", -0.02, 0.5, 0.08, 0.78, 0.78, 0.32, "#E3B548", 0, 0, i * 45)
		end
		box("Body", -0.02, 0.5, 0.12, 0.4, 0.4, 0.38, "#8A5F16", 0, 0, 45)
		box("Body", -0.02, 0.5, 0.16, 0.2, 0.2, 0.4, "#FFE08A", 0, 0, 45)
		box("Body", 0, -0.42, 0, 0.42, 0.12, 0.42, "#FFE08A")
		box("Body", 1.2, -0.4, 0, 0.38, 0.12, 0.38, "#FFE08A")
	end

	function hooks.Fiberglass()
		hook({ "#F6F4EC", "#FF7A30", "#F6F4EC", "#2F6BD8", "#F6F4EC" }, "#FF7A30", 0.28, 5)
		box("Fin", -0.3, 0.42, 0, 0.36, 0.5, 0.1, "#FF7A30", 0, 0, 24) -- racing fins
		box("Fin", -0.44, 0.24, 0, 0.3, 0.22, 0.08, "#FFB27A", 0, 0, 24)
		box("Fin", -0.24, -0.72, 0, 0.44, 0.24, 0.1, "#2F6BD8", 0, 0, 36)
	end

	function hooks.Seaglass()
		hook({ "#5FE0C8", "#3FC4B4" }, "#C9FFF4", 0.26, 4, "Glow")
		for _, c in
			{
				{ -0.3, 1.0, 0.62, 26, "#8FFFF0" },
				{ 0.32, 0.72, 0.5, -30, "#4AD6C4" },
				{ -0.36, 0.34, 0.7, 40, "#37B5B0" },
				{ 0.28, 0.1, 0.4, -44, "#A8FFF2" },
				{ -0.26, -0.72, 0.5, 118, "#5FE0C8" },
				{ 0.62, -1.24, 0.3, 180, "#8FFFF0" },
			}
		do
			box("Body", c[1], c[2], 0.02, 0.26, c[3], 0.24, c[5] :: any, 0, 0, c[4])
			box("Glow", c[1], c[2], 0.06, 0.1, (c[3] :: number) * 0.7, 0.24, "#E4FFFA", 0, 0, c[4])
		end
	end

	function hooks.Carbon()
		ring() -- all corners, no curves
		local a, b = "#2E3440", "#3B4352"
		bar(0, 1.4, 0, -0.92, 0.32, a)
		bar(-0.02, -0.98, 1.2, -0.98, 0.32, b)
		bar(1.2, -0.98, 1.2, 0.02, 0.28, a)
		box("Body", 1.2, 0.18, 0, 0.24, 0.24, 0.24, "#FF3B3B", 0, 0, 45)
		bar(1.12, 0.06, 0.88, -0.2, 0.15, "#FF3B3B")
		box("Glow", 0, 0.3, 0.1, 0.09, 1.7, 0.2, "#FF3B3B")
		box("Glow", 0.6, -0.98, 0.1, 0.8, 0.09, 0.2, "#FF3B3B")
		for _, y in { 1.0, 0.72, 0.44 } do
			box("Body", -0.2, y, 0, 0.2, 0.14, 0.34, "#151922")
		end
	end

	function hooks.Coral()
		hook({ "#FF6F91", "#F0587E" }, "#FFD0E0", 0.32, 4)
		local function branch(x: number, y: number, x2: number, y2: number, x3: number, y3: number)
			bar(x, y, x2, y2, 0.22, "#FF7F9C")
			bar(x2, y2, x3, y3, 0.18, "#FF9AB2")
			box("Body", x3, y3, 0, 0.26, 0.22, 0.26, "#FFE3EC")
		end
		branch(0, 0.2, -0.46, 0.5, -0.56, 0.96)
		branch(-0.4, 0.46, -0.8, 0.52, -0.98, 0.78)
		branch(0, 0.62, 0.42, 0.86, 0.46, 1.24)
		branch(-0.05, -0.66, -0.5, -0.72, -0.72, -0.42)
		for _, p in { { 0, 1.0 }, { 0.02, -0.12 }, { 0.6, -1.1 }, { 1.12, -0.7 } } do
			box("Body", p[1], p[2], 0.17, 0.14, 0.14, 0.12, "#FFB38A")
		end
	end

	function hooks.Pearl()
		hook({ "#FFF4F8", "#F3DDE8" }, "#F2C14E", 0.26, 4)
		for i = -2, 2 do -- an open shell with its pearl
			local lean = i * 24
			local a = math.rad(lean)
			box(
				"Fin",
				math.sin(-a) * 0.42,
				0.5 + math.cos(a) * 0.42,
				-0.1,
				0.3,
				0.72,
				0.16,
				if i % 2 == 0 then "#FFC2D9" else "#FFDCE9",
				0,
				0,
				lean
			)
		end
		box("Body", 0, 0.24, 0.12, 0.98, 0.24, 0.44, "#FF9FC4")
		box("Body", 0, 0.12, 0.1, 0.66, 0.2, 0.4, "#F2C14E")
		box("Glow", 0, 0.54, 0.24, 0.42, 0.42, 0.4, WHITE)
		box("Glow", 0, 0.54, 0.24, 0.54, 0.28, 0.36, WHITE)
		box("Glow", 0, 0.54, 0.24, 0.28, 0.54, 0.36, WHITE)
		box("Body", 0.6, -1.1, 0, 0.16, 0.36, 0.36, "#F2C14E")
	end

	-- ---------------------------------------------------------------- water and storm
	function hooks.Tidecaller()
		ring()
		local a, b, c = "#2F80ED", "#1F62C4", "#6FB8FF"
		path({ { 0, 1.42 }, { -0.14, 0.9 }, { -0.12, 0.4 }, { -0.04, -0.1 }, { 0, -0.5 } }, 0.34, 0.46, { a, b })
		path(bend(), 0.46, 0.4, { b, a })
		path({ { 1.2, -0.5 }, { 1.28, -0.1 }, { 1.16, 0.22 }, { 0.9, 0.34 }, { 0.72, 0.2 } }, 0.36, 0.2, { a, c }) -- the wave breaks
		for _, p in
			{
				{ 1.36, 0.2, 0.24 },
				{ 1.2, 0.42, 0.26 },
				{ 0.94, 0.5, 0.22 },
				{ 0.68, 0.36, 0.18 },
				{ 0.64, 0.14, 0.14 },
			}
		do
			box("Body", p[1], p[2], 0, p[3], p[3], 0.4, WHITE, 0, 0, 20)
		end
		path(
			{ { -0.32, 1.1 }, { -0.42, 0.6 }, { -0.34, 0 }, { -0.28, -0.6 }, { 0.1, -1.16 } },
			0.12,
			0.16,
			{ WHITE, c }
		)
		box("Body", -0.1, 0.62, 0.22, 0.4, 0.34, 0.2, "#FFD9A8") -- a shell
		box("Body", -0.1, 0.8, 0.22, 0.24, 0.16, 0.18, "#FFB676")
	end

	function hooks.Riptide()
		hook({ "#14B8A6", "#0E8F86" }, "#D5FFF8", 0.28, 4)
		for i, y in { 1.0, 0.56, 0.12, -0.34 } do -- a saw of fins down the back
			local s = 0.34 + i * 0.05
			box("Fin", -0.26, y, 0, s, s, 0.14, "#5EEAD4", 0, 0, 45)
			box("Fin", -0.26 - s * 0.3, y + s * 0.18, 0, s * 0.5, s * 0.5, 0.12, "#D5FFF8", 0, 0, 45)
		end
		box("Fin", 0.24, -1.2, 0, 0.42, 0.42, 0.14, "#5EEAD4", 0, 0, 45)
		box("Fin", 1.36, -0.42, 0, 0.32, 0.32, 0.14, "#5EEAD4", 0, 0, 45)
	end

	function hooks.Storm()
		ring()
		for _, p in
			{ { 0, 1.02, 0.94, 0.36 }, { -0.34, 0.92, 0.5, 0.3 }, { 0.36, 0.94, 0.5, 0.28 }, { -0.12, 1.22, 0.5, 0.3 } }
		do
			box("Body", p[1], p[2], 0, p[3], p[4], 0.56, "#4A5A8A") -- the cloud
		end
		box("Body", 0, 0.8, 0, 1.0, 0.16, 0.5, "#283A70")
		bar(0.16, 0.74, -0.16, 0.16, 0.24, "#FFD23F", "Glow") -- the bolt
		bar(-0.16, 0.14, 0.18, 0.14, 0.2, "#FFD23F", "Glow")
		bar(0.18, 0.12, 0, -0.5, 0.2, "#FFD23F", "Glow")
		path(bend(), 0.28, 0.26, { "#283A70", "#34498A" })
		bar(1.2, -0.5, 1.34, -0.08, 0.2, "#FFD23F", "Glow")
		bar(1.34, -0.06, 1.1, -0.06, 0.15, "#FFD23F", "Glow")
		bar(1.1, -0.04, 1.3, 0.44, 0.15, "#FFD23F", "Glow")
		bar(0.52, 0.7, 0.42, 0.34, 0.12, "#FFE98A", "Glow")
		bar(-0.5, 0.7, -0.6, 0.42, 0.1, "#FFE98A", "Glow")
	end

	function hooks.Maelstrom()
		hook({ "#1E3A8A", "#2849A8" }, "#BFE6FF", 0.24, 4)
		for i, y in { 1.08, 0.78, 0.48, 0.18, -0.12 } do -- rings of a whirlpool, wide at the top
			local r = 0.78 - i * 0.1
			local color = if i % 2 == 0 then "#BFE6FF" else "#4F9BFF"
			for side = -1, 1, 2 do
				box("Body", side * r * 0.86, y, 0, 0.16, 0.14, r * 1.1, color, 0, 0, 7)
				box("Body", 0, y + side * r * 0.03, side * r * 0.72, r * 1.6, 0.14, 0.16, color, 0, 0, 7)
			end
		end
		box("Glow", 0.98, 0.42, 0, 0.12, 0.12, 0.12, WHITE)
		box("Glow", -0.86, 0.42, 0.2, 0.12, 0.12, 0.12, WHITE)
	end

	-- ---------------------------------------------------------------- sea creatures
	function hooks.Nautilus()
		hook({ "#C77A3E", "#E0924E" }, "#FFE3BF", 0.26, 4)
		-- the shell: smaller and smaller discs toward its mouth, with stripes on the outer one
		for i, disc in { { 1.08, "#F59E5B" }, { 0.74, "#FFF0DC" }, { 0.56, "#F59E5B" }, { 0.3, "#FFF0DC" } } do
			local size, at = disc[1] :: number, (i - 1) * 0.06
			for turn = 0, 3 do
				box("Body", -0.42 + at, 0.46 - at, i * 0.04, size * 0.92, size * 0.42, 0.4, disc[2], 0, 0, turn * 45)
			end
		end
		for _, deg in { 60, 100, 140, 180, 220 } do
			local r = math.rad(deg)
			box(
				"Body",
				-0.42 + math.cos(r) * 0.42,
				0.46 + math.sin(r) * 0.42,
				0.05,
				0.24,
				0.1,
				0.42,
				"#B5602A",
				0,
				0,
				deg
			)
		end
		for i = 0, 2 do
			bar(0.02 + i * 0.05, 0.02 - i * 0.1, 0.34 + i * 0.03, -0.14 - i * 0.16, 0.1, "#FFC98F")
		end
		box("Eye", 0.02, 0.22, 0.28, 0.14, 0.16, 0.08, INK)
	end

	function hooks.Abyssal()
		hook({ "#2A1B4A", "#1D1236" }, "#B46CFF", 0.3, 4, "Glow")
		for i, y in { 1.05, 0.5, -0.05, -0.6 } do -- thorns
			bar(-0.08, y, -0.52 - i % 2 * 0.12, y + 0.26, 0.15, "#3B2768")
			box("Body", -0.56 - i % 2 * 0.12, y + 0.29, 0, 0.1, 0.12, 0.1, "#6B49B0")
		end
		bar(0.08, 1.2, 0.44, 1.34, 0.1, "#3B2768") -- an angler's lamp
		bar(0.44, 1.34, 0.66, 1.06, 0.1, "#3B2768")
		box("Glow", 0.68, 0.86, 0, 0.34, 0.34, 0.34, "#C99BFF")
		box("Glow", 0.68, 0.86, 0.06, 0.18, 0.18, 0.34, WHITE)
		for _, y in { 0.78, 0.22, -0.34 } do
			box("Glow", 0, y, 0.12, 0.14, 0.14, 0.12, "#B46CFF", 0, 0, 45)
		end
	end

	function hooks.Kraken()
		ring()
		local a, b = "#7B2FBE", "#6A25A8"
		box("Body", 0, 0.96, 0, 0.86, 0.7, 0.66, a) -- the head
		box("Body", 0, 1.3, 0, 0.6, 0.24, 0.52, b)
		for side = -1, 1, 2 do
			box("Eye", side * 0.22, 0.92, 0.34, 0.24, 0.26, 0.06, "#FFE45E")
			box("Eye", side * 0.2, 0.9, 0.38, 0.1, 0.2, 0.06, INK)
		end
		path({ { 0, 0.7 }, { 0.05, 0.3 }, { -0.04, -0.1 }, { 0, -0.5 } }, 0.42, 0.4, { a, b })
		path(bend(), 0.4, 0.32, { a, b })
		path({ { 1.2, -0.5 }, { 1.34, -0.1 }, { 1.26, 0.24 }, { 1.0, 0.32 }, { 0.88, 0.12 } }, 0.3, 0.15, { a, b })
		for i, p in bend() do -- suckers on the inside
			if i > 1 then
				box("Body", 0.6 + (p[1] - 0.6) * 0.74, -0.5 + (p[2] + 0.5) * 0.74, 0.08, 0.13, 0.13, 0.24, "#FFB3E6")
			end
		end
		path(
			{ { -0.3, 0.68 }, { -0.62, 0.36 }, { -0.6, -0.02 }, { -0.86, -0.2 }, { -1.02, -0.02 } },
			0.24,
			0.13,
			{ b, a }
		)
		path({ { 0.32, 0.68 }, { 0.6, 0.46 }, { 0.82, 0.6 }, { 0.8, 0.82 } }, 0.22, 0.13, { b, a })
	end

	function hooks.Leviathan()
		ring()
		local a, b, belly = "#0F766E", "#0B5C57", "#C9F2DC"
		path({ { 0, 1.42 }, { -0.1, 0.94 }, { 0.08, 0.42 }, { -0.04, -0.06 }, { 0, -0.5 } }, 0.28, 0.42, { a, b })
		path(bend(), 0.42, 0.42, { a, b })
		bar(1.2, -0.5, 1.2, -0.06, 0.4, a)
		box("Body", 1.1, 0.16, 0, 0.66, 0.42, 0.52, a) -- its head bites inward
		box("Body", 0.72, 0.12, 0, 0.3, 0.24, 0.42, "#138A80")
		box("Body", 0.78, -0.08, 0, 0.36, 0.1, 0.38, belly)
		box("Body", 0.64, 0, 0.12, 0.08, 0.14, 0.08, WHITE)
		box("Eye", 1.02, 0.26, 0.28, 0.16, 0.16, 0.06, "#FFD23F")
		box("Eye", 0.99, 0.26, 0.31, 0.07, 0.14, 0.05, INK)
		bar(1.28, 0.34, 1.5, 0.66, 0.13, GOLD)
		for i, y in { 1.08, 0.7, 0.3, -0.1, -0.5 } do -- the crest
			box("Fin", -0.28 - i * 0.012, y, 0, 0.28, 0.28, 0.12, GOLD, 0, 0, 45)
		end
		box("Fin", 0.14, -1.14, 0, 0.3, 0.3, 0.12, GOLD, 0, 0, 45)
		box("Fin", 0.6, -1.3, 0, 0.3, 0.26, 0.12, GOLD, 0, 0, 45)
	end

	-- ---------------------------------------------------------------- the deep rods
	function hooks.Trident()
		hook({ "#F2C14E", "#DBA531" }, "#FFE9A8", 0.28, 4)
		bar(0.84, -0.24, 1.56, -0.24, 0.2, "#F2C14E") -- the point is a trident
		for _, x in { 0.84, 1.56 } do
			bar(x, -0.24, x, 0.22, 0.17, "#F2C14E")
			box("Body", x, 0.34, 0, 0.17, 0.17, 0.17, "#FFE9A8", 0, 0, 45)
		end
		bar(1.2, 0.1, 1.2, 0.46, 0.18, "#F2C14E")
		box("Body", 1.2, 0.6, 0, 0.2, 0.2, 0.2, "#FFE9A8", 0, 0, 45)
		gem(0, 0.94, 0.12, 0.36, "#25B8F0", "#BFF0FF")
		gem(0, -0.5, 0.12, 0.3, "#25B8F0", "#BFF0FF")
		box("Body", 0, 0.62, 0, 0.42, 0.12, 0.4, "#1F5FA8")
		box("Body", 0, 0.3, 0, 0.42, 0.12, 0.4, "#1F5FA8")
	end

	function hooks.Ember()
		hook({ "#3A1710", "#5A1E0E" }, "#FFE08A", 0.34, 4, "Glow")
		for _, p in
			{
				{ 0.03, 1.06, 20 },
				{ -0.04, 0.66, -24 },
				{ 0.05, 0.24, 26 },
				{ -0.03, -0.2, -20 },
				{ 0.3, -0.98, 60 },
				{ 0.9, -0.98, -60 },
			}
		do
			box("Glow", p[1], p[2], 0.14, 0.1, 0.4, 0.12, "#FF7A1F", 0, 0, p[3]) -- lava cracks
		end
		local function flame(x: number, y: number, s: number)
			box("Glow", x, y, 0, 0.46 * s, 0.46 * s, 0.3 * s, "#FF4A12", 0, 0, 45)
			box("Glow", x + 0.03 * s, y + 0.32 * s, 0, 0.3 * s, 0.36 * s, 0.24 * s, "#FF8A1F", 0, 0, 40)
			box("Glow", x, y - 0.04 * s, 0.06 * s, 0.24 * s, 0.3 * s, 0.3 * s, "#FFE08A", 0, 0, 45)
			box("Glow", x + 0.08 * s, y + 0.6 * s, 0, 0.14 * s, 0.2 * s, 0.14 * s, "#FFC04A", 0, 0, 30)
		end
		flame(1.22, 0.24, 0.95)
		flame(-0.34, 0.86, 0.75)
		flame(-0.36, 0.2, 0.6)
		flame(-0.14, -0.86, 0.5)
	end

	function hooks.Glacier()
		hook({ "#BFE9FF", "#9AD6F5" }, WHITE, 0.32, 4)
		box("Body", 0, 1.24, 0, 0.7, 0.22, 0.6, WHITE) -- snow
		box("Body", 0.1, 1.36, 0, 0.44, 0.16, 0.44, "#EAF7FF")
		for _, p in
			{
				{ -0.28, 0.92, 0.6 },
				{ 0.26, 0.96, 0.46 },
				{ -0.1, 0.98, 0.3 },
				{ 0.36, -1.2, 0.36 },
				{ 0.62, -1.24, 0.5 },
				{ 0.9, -1.14, 0.34 },
			}
		do
			box("Body", p[1], p[2], 0.1, 0.18, p[3], 0.18, "#DDF4FF") -- icicles
			box("Body", p[1], (p[2] :: number) - (p[3] :: number) * 0.55, 0.1, 0.1, 0.2, 0.1, WHITE)
		end
		gem(-0.34, 0.1, 0, 0.42, "#6CC8F5", "#E9FBFF")
		gem(0.02, 0.36, 0.12, 0.3, "#8FDCFF", WHITE)
		box("Body", 1.34, -0.36, 0, 0.2, 0.44, 0.2, "#DDF4FF", 0, 0, -28)
	end

	function hooks.Atlantean()
		hook({ "#2FB5A8", "#239488" }, "#FFE9A8", 0.28, 4)
		for _, y in { 1.18, -0.42 } do
			box("Body", 0, y, 0, 0.42, 0.13, 0.42, GOLD)
		end
		-- a temple crown on the shank and the second arm of an anchor
		box("Body", 0, 0.86, 0, 1.1, 0.18, 0.34, GOLD)
		for _, x in { -0.46, 0, 0.46 } do
			box("Body", x, 1.04, 0, 0.16, 0.28, 0.24, GOLD)
			box("Glow", x, 1.22, 0, 0.14, 0.14, 0.2, "#FF6F5E", 0, 0, 45)
		end
		path(
			{ { 0, -0.7 }, { -0.24, -1.0 }, { -0.62, -1.04 }, { -0.98, -0.8 }, { -1.1, -0.4 } },
			0.28,
			0.22,
			{ "#2FB5A8", GOLD }
		)
		box("Body", -1.14, -0.2, 0, 0.26, 0.26, 0.24, "#FFE9A8", 0, 0, 45)
		gem(0, 0.26, 0.14, 0.4, "#5FFFE8", WHITE)
		box("Body", 0.6, -1.1, 0, 0.16, 0.38, 0.38, GOLD)
	end

	function hooks.Bone()
		ring()
		local a, b = "#EFEAD2", "#D6CFAE"
		for i = 0, 5 do -- a spine
			local y = 0.62 - i * 0.24
			box("Body", 0, y, 0, 0.36, 0.17, 0.34, if i % 2 == 0 then a else b)
			box("Body", 0, y - 0.12, 0, 0.18, 0.12, 0.18, "#8F8866")
		end
		for i, y in { 0.6, 0.3, 0 } do -- ribs
			local s = 0.62 - i * 0.08
			bar(-0.12, y, -s, y - 0.1, 0.12, a)
			bar(-s, y - 0.1, -s + 0.02, y - 0.3, 0.1, b)
		end
		path(bend(), 0.32, 0.28, { a, b })
		bar(1.2, -0.5, 1.2, 0, 0.26, a)
		bar(1.2, -0.04, 1.08, 0.34, 0.16, WHITE)
		box("Body", 0, 1.1, 0.04, 0.72, 0.52, 0.6, a) -- the skull
		box("Body", 0, 0.8, 0.1, 0.44, 0.2, 0.46, b)
		for side = -1, 1, 2 do
			box("Eye", side * 0.18, 1.08, 0.34, 0.2, 0.22, 0.06, INK)
			box("Glow", side * 0.18, 1.06, 0.38, 0.09, 0.09, 0.04, "#7CFF3A")
			box("Eye", side * 0.1, 0.78, 0.34, 0.04, 0.16, 0.04, INK)
		end
		box("Eye", 0, 0.92, 0.34, 0.09, 0.09, 0.06, INK)
	end

	function hooks.Dragonscale()
		ring()
		shank({ "#B71C1C", "#8E1414" }, 0.36, 5)
		path(bend(), 0.36, 0.34, { "#B71C1C", "#8E1414" })
		for i, y in { 1.08, 0.68, 0.28, -0.12 } do -- scales and back spikes
			box("Body", 0, y, 0.18, 0.24, 0.24, 0.12, if i % 2 == 0 then "#2E9E4A" else "#E5483F", 0, 0, 45)
			box("Fin", -0.28, y + 0.06, 0, 0.3, 0.3, 0.13, "#2E9E4A", 0, 0, 45)
			box("Fin", -0.42, y + 0.16, 0, 0.15, 0.15, 0.11, "#8BE39A", 0, 0, 45)
		end
		for i, x in { 0.86, 1.2, 1.54 } do -- a claw: three talons that close inward
			bar(1.2, -0.42, x, -0.06, 0.2, "#B71C1C", "Body", i * 0.01)
			bar(x, -0.04, x + (1.1 - x) * 0.3, 0.42 - math.abs(i - 2) * 0.1, 0.14, "#F5E6C0")
		end
		box("Body", 1.2, -0.42, 0, 0.42, 0.14, 0.42, GOLD)
		-- one small wing
		bar(-0.1, 0.5, -0.74, 1.02, 0.14, "#8E1414", "Fin", -0.1)
		for i, x in { -0.98, -0.78, -0.52 } do
			bar(-0.72, 1.0, x, 0.42 - i * 0.12, 0.2, if i % 2 == 0 then "#E5483F" else "#C92A2A", "Fin", -0.1, 0.08)
		end
	end

	function hooks.Stormforged()
		ring()
		local a, b = "#546A76", "#3E515C"
		box("Body", 0, 0.94, 0, 1.24, 0.52, 0.54, a) -- a hammer
		for side = -1, 1, 2 do
			box("Body", side * 0.62, 0.94, 0, 0.18, 0.66, 0.64, "#8FA6B2")
		end
		box("Glow", 0, 0.94, 0.22, 0.12, 0.34, 0.16, "#FFE45E", 0, 0, -28)
		box("Glow", 0.07, 0.86, 0.23, 0.26, 0.1, 0.16, "#FFE45E", 0, 0, -28)
		bar(0, 0.7, 0, -0.5, 0.3, b)
		path(bend(), 0.32, 0.3, { a, b })
		for _, p in { { 0.4, -20 }, { 0.12, 24 }, { -0.16, -20 }, { -0.42, 24 } } do
			box("Glow", 0, p[1], 0.13, 0.09, 0.34, 0.12, "#FFE45E", 0, 0, p[2])
		end
		bar(1.2, -0.5, 1.2, -0.06, 0.3, a)
		bar(1.18, -0.02, 1.34, 0.22, 0.17, "#FFE45E", "Glow")
		bar(1.34, 0.24, 1.12, 0.24, 0.13, "#FFE45E", "Glow")
		bar(1.12, 0.26, 1.3, 0.66, 0.13, "#FFE45E", "Glow")
		box("Body", 0.6, -1.1, 0, 0.18, 0.42, 0.42, "#8FA6B2")
	end

	function hooks.Starlight()
		ring()
		local a, b = "#3A2A86", "#2A1A5E"
		for i = 1, 4 do
			bar(0, 1.42 - (i - 1) * 0.48, 0, 1.42 - i * 0.48, 0.26, if i % 2 == 0 then a else b)
		end
		-- the bend is a crescent moon: thick in the middle
		for i, w in { 0.24, 0.36, 0.46, 0.46, 0.36, 0.24 } do
			local p = bend()
			local f, t = p[i], p[i + 1]
			bar(
				f[1],
				f[2] - (w - 0.24) * 0.3,
				t[1],
				t[2] - (w - 0.24) * 0.3,
				w,
				if i % 2 == 0 then "#FFE08A" else "#FFD25E",
				"Glow",
				0,
				0.3
			)
		end
		bar(1.2, -0.5, 1.12, 0.02, 0.2, "#FFE08A", "Glow")
		k.star(1.1, 0.28, 0, 0.46, "#FFF6CF")
		k.star(0, 0.62, 0.14, 0.78, "#FFD23F")
		k.star(-0.62, 1.06, 0, 0.34, "#FF8AF0")
		k.star(-0.5, 0.06, 0, 0.26, "#9FE8FF")
		k.star(0.6, 1.2, 0, 0.28, "#9FE8FF")
		box("Glow", -0.34, -0.7, 0, 0.1, 0.1, 0.1, WHITE)
		box("Glow", 0.5, 0.5, 0, 0.1, 0.1, 0.1, WHITE)
	end

	function hooks.Void()
		ring()
		local a, b, light = "#1A0F26", "#0D0714", "#B14DFF"
		box("Body", 0, 0.62, 0, 0.72, 0.72, 0.6, b) -- a black hole
		box("Body", 0, 0.62, 0, 0.9, 0.44, 0.5, b)
		box("Body", 0, 0.62, 0, 0.44, 0.9, 0.5, b)
		for side = -1, 1, 2 do -- its disk
			box("Glow", side * 0.62, 0.62 + side * 0.17, 0, 0.44, 0.13, 0.5, "#D9A0FF", 0, 0, 15)
		end
		box("Glow", 0, 0.6, 0.38, 1.2, 0.13, 0.2, light, 0, 0, 15)
		box("Glow", 0, 0.62, -0.36, 1.3, 0.13, 0.2, "#7A2FD0", 0, 0, 15)
		bar(0, 1.4, 0, 1.0, 0.24, a)
		bar(0, 0.2, 0, -0.44, 0.3, a)
		-- the rest is broken up and only held by light
		for i = 1, 6 do
			local p = bend()
			local f, t = p[i], p[i + 1]
			local out = if i % 2 == 0 then 1.12 else 1
			local mx, my = 0.6 + ((f[1] + t[1]) / 2 - 0.6) * out, -0.5 + ((f[2] + t[2]) / 2 + 0.5) * out
			local rz = math.deg(math.atan2(-(t[1] - f[1]), t[2] - f[2]))
			box("Glow", (f[1] + t[1]) / 2, (f[2] + t[2]) / 2, 0, 0.12, 0.34, 0.14, light, 0, 0, rz)
			box("Body", mx, my, 0, 0.34, 0.23, 0.34, if i % 2 == 0 then a else "#2C1A42", 0, 0, rz + i * 5)
		end
		bar(1.2, -0.46, 1.2, -0.06, 0.26, a)
		box("Glow", 1.2, 0.02, 0, 0.2, 0.1, 0.22, light)
		box("Body", 1.2, 0.2, 0, 0.26, 0.26, 0.24, "#2C1A42", 0, 0, 45)
		box("Glow", 1.14, 0.42, 0, 0.13, 0.13, 0.13, "#F0D0FF", 0, 0, 45)
		for _, p in { { -0.62, -0.16, 0.16 }, { -0.44, -0.62, 0.12 }, { 0.78, 1.16, 0.14 }, { -0.82, 1.14, 0.1 } } do
			box("Glow", p[1], p[2], 0, p[3], p[3], p[3], light, 0, 0, 30)
		end
	end

	return hooks
end
