--!strict
-- Christmas event animals and the Christmas Tree (Config/Christmas). Kit: Blocks/Kit.

return function(k: any): { [string]: () -> () }
	local box = k.box
	local pair = k.pair
	local chunk = k.chunk
	local face = k.face
	local santaHat = k.santaHat
	local antlers = k.antlers
	local scarf = k.scarf
	local gift = k.gift
	local bell = k.bell
	local star = k.star
	local lights = k.lights
	local tail = k.tail
	local fluke = k.fluke
	local sideFins = k.sideFins
	local dorsal = k.dorsal
	local legs = k.legs
	local quad = k.quad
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

	-- 1 Coral Cove
	function MODELS.SantaClownfish()
		local o = "#FF7A1A"
		chunk(0, 1.4, 0, 1.6, 1.9, 2.6, o)
		box("Body", 0, 1.4, -0.45, 1.64, 1.94, 0.42, WHITE)
		box("Body", 0, 1.4, 0.62, 1.5, 1.76, 0.36, WHITE)
		box("Body", 0, 0.62, -0.1, 1.0, 0.4, 1.7, "#FFD9B0")
		face(0.42, 1.6, -1.32, { eye = 0.4, mouth = INK })
		tail(1.4, 1.5, 1, o, WHITE)
		sideFins(0.75, 1.05, -0.1, 1, o, WHITE)
		box("Fin", 0, 2.45, 0.55, 0.26, 0.45, 1.0, o)
		santaHat(0, 2.28, -0.5, 1.05)
		-- the beard
		box("Fin", 0, 0.95, -1.3, 1.0, 0.36, 0.3, WHITE)
		box("Fin", 0, 0.68, -1.24, 0.66, 0.34, 0.3, WHITE)
	end

	function MODELS.GingerbreadCrab()
		local g, d = "#C47A3C", "#9C5A26"
		chunk(0, 1.05, 0, 2.5, 1.2, 1.8, g)
		box("Body", 0, 1.68, 0.05, 1.7, 0.12, 1.2, d)
		-- icing zigzag round the shell
		for i = 0, 5 do
			box(
				"Eye",
				-1.0 + i * 0.4,
				1.5 + (i % 2) * 0.14,
				-0.78,
				0.44,
				0.13,
				0.1,
				WHITE,
				0,
				0,
				if i % 2 == 0 then 24 else -24
			)
		end
		for i, c in { RED, GREEN, GOLD } do
			box("Eye", (i - 2) * 0.5, 1.8, 0.1, 0.3, 0.2, 0.3, c)
		end
		face(0.45, 1.08, -0.92, { eye = 0.4, mouth = WHITE })
		-- claws
		pair("Body", 1.5, 1.15, -0.65, 0.42, 0.42, 1.0, g, 0, -30)
		pair("Body", 1.78, 1.4, -1.35, 0.9, 0.85, 0.6, g, 0, -10)
		pair("Body", 1.5, 1.95, -1.4, 0.32, 0.5, 0.42, g, 0, 0, -10)
		pair("Body", 2.08, 1.95, -1.4, 0.32, 0.5, 0.42, g, 0, 0, 10)
		pair("Eye", 1.78, 1.4, -1.67, 0.6, 0.14, 0.1, WHITE)
		for i = 0, 2 do
			pair("Fin", 1.45, 0.62, -0.25 + i * 0.5, 0.9, 0.28, 0.28, d, 0, 0, -28)
			pair("Fin", 1.86, 0.25, -0.25 + i * 0.5, 0.26, 0.5, 0.26, WHITE)
		end
	end

	-- 2 Kelpwood Forest
	function MODELS.Reinfish()
		local b = "#9A6236"
		chunk(0, 1.4, 0, 1.45, 1.75, 2.6, b)
		box("Body", 0, 0.72, -0.1, 1.05, 0.55, 2.0, "#E9CFA8")
		face(0.42, 1.62, -1.32, { eye = 0.4 })
		box("Body", 0, 1.12, -1.42, 0.8, 0.55, 0.4, "#E9CFA8")
		box("Glow", 0, 1.32, -1.72, 0.42, 0.4, 0.34, "#FF2E3A")
		pair("Body", 0.78, 2.1, -0.7, 0.5, 0.26, 0.4, b, 0, 0, 24)
		antlers(0.36, 2.15, -0.55, 0.95, "#E2C08A")
		tail(1.4, 1.5, 1, b, "#E9CFA8")
		sideFins(0.68, 1.0, 0, 1, b, "#E9CFA8")
		box("Body", 0, 1.4, 0.35, 1.5, 1.8, 0.3, RED)
		bell(0, 0.42, 0.3, 0.7)
		for _, p in { { 0.45, 0.75 }, { -0.35, 0.95 }, { 0.1, 0.6 } } do
			box("Eye", p[1], 2.26, p[2], 0.24, 0.12, 0.24, "#E9CFA8")
		end
	end

	function MODELS.ElfOtter()
		local b, c = "#7A4E31", "#E8CDA5"
		chunk(0, 1.05, 0.5, 1.35, 1.2, 2.6, b)
		box("Fin", 0, 1.05, 0.1, 1.42, 1.26, 0.9, GREEN)
		box("Fin", 0, 1.05, 0.1, 1.46, 1.3, 0.24, INK)
		box("Fin", 0, 1.68, 0.1, 0.4, 0.12, 0.34, GOLD)
		chunk(0, 1.75, -1.15, 1.6, 1.4, 1.4, b)
		box("Body", 0, 1.45, -1.86, 1.0, 0.6, 0.34, c)
		face(0.46, 1.9, -1.86, { eye = 0.38 })
		box("Eye", 0, 1.72, -2.05, 0.38, 0.24, 0.16, INK)
		-- elf ears and hat
		pair("Body", 1.0, 1.85, -1.0, 0.62, 0.3, 0.22, c, 0, 0, 22)
		santaHat(0, 2.38, -1.1, 1, GREEN, RED)
		pair("Fin", 0.75, 0.45, -0.35, 0.4, 0.7, 0.45, b, -18)
		pair("Fin", 0.8, 0.12, -0.55, 0.5, 0.24, 0.75, GREEN)
		pair("Fin", 0.8, 0.28, -0.95, 0.28, 0.3, 0.22, GOLD)
		pair("Fin", 0.7, 0.4, 1.2, 0.45, 0.35, 0.8, b)
		box("Fin", 0, 0.95, 2.25, 0.85, 0.34, 1.2, b)
		box("Fin", 0, 0.95, 2.95, 1.1, 0.28, 0.6, "#5E3A22")
	end

	-- 3 Sapphire Reef
	function MODELS.CandyCaneEel()
		local n = 10
		for i = 0, n - 1 do
			local t = i / (n - 1)
			local s = 1.05 - t * 0.5
			local x, y = math.sin(i * 0.75) * 0.5 * math.min(1, i / 2), 1.3 + math.sin(i * 0.55) * 0.3
			box("Body", x, y, -1.3 + i * 0.5, s, s, 0.54, if i % 2 == 0 then RED else WHITE, 0, math.cos(i * 0.75) * 14)
			box("Fin", x, y + s * 0.62, -1.3 + i * 0.5, 0.2, 0.42, 0.42, if i % 2 == 0 then WHITE else GREEN)
		end
		chunk(0, 1.35, -1.9, 1.35, 1.25, 1.35, WHITE)
		box("Body", 0, 1.98, -1.9, 0.9, 0.16, 0.9, RED)
		box("Body", 0, 1.05, -2.6, 0.9, 0.42, 0.4, RED)
		face(0.4, 1.5, -2.58, { eye = 0.38 })
		pair("Fin", 0.8, 1.2, -1.6, 0.5, 0.6, 0.2, GREEN, 0, 30)
		-- green bow
		box("Fin", 0, 2.18, -1.7, 0.3, 0.3, 0.3, GOLD)
		pair("Fin", 0.42, 2.25, -1.7, 0.6, 0.45, 0.24, GREEN, 0, 0, 18)
	end

	function MODELS.SnowmanPuffer()
		chunk(0, 1.45, 0, 2.3, 2.2, 2.3, SNOW)
		chunk(0, 1.45, 0, 2.05, 2.36, 2.05, WHITE)
		-- snow spikes
		for _, p in { { 0, 0.35 }, { 0.75, 0.55 }, { -0.75, 0.55 }, { 0.35, 0.95 }, { -0.35, 0.95 } } do
			box("Fin", p[1], 2.68, p[2], 0.22, 0.4, 0.22, "#BFE3FF")
		end
		for _, y in { 0.9, 1.5, 2.05 } do
			pair("Fin", 1.24, y, 0.35, 0.4, 0.22, 0.22, "#BFE3FF")
		end
		face(0.52, 1.85, -1.18, { eye = 0.44 })
		box("Eye", 0, 1.52, -1.5, 0.3, 0.3, 0.75, "#FF8A1E")
		box("Eye", 0, 1.52, -1.95, 0.18, 0.18, 0.3, "#FF8A1E")
		for i = -2, 2 do
			box("Eye", i * 0.22, 1.02 + math.abs(i) * 0.07, -1.18, 0.15, 0.15, 0.1, INK)
		end
		-- top hat
		box("Fin", 0, 2.66, -0.35, 1.5, 0.16, 1.5, INK)
		box("Fin", 0, 3.1, -0.35, 1.0, 0.85, 1.0, INK)
		box("Fin", 0, 2.86, -0.35, 1.06, 0.22, 1.06, RED)
		box("Fin", 0.4, 2.98, -0.9, 0.34, 0.24, 0.14, GREEN, 0, 0, 25)
		scarf(0.72, -0.35, 2.2, 0.5, RED, GREEN)
		tail(1.4, 1.35, 0.9, "#BFE3FF", WHITE, SNOW)
		pair("Fin", 1.5, 1.35, -0.2, 0.85, 0.14, 0.14, BROWN, 0, 0, 22)
		pair("Fin", 1.85, 1.65, -0.2, 0.14, 0.34, 0.14, BROWN, 0, 0, -20)
	end

	-- 4 Sunken Shipwreck
	function MODELS.NutcrackerShark()
		local g = "#6F86A6"
		chunk(0, 1.3, 0.3, 1.5, 1.5, 3.4, g)
		box("Body", 0, 0.68, 0.1, 1.1, 0.4, 2.8, WHITE)
		-- red uniform with gold braid
		box("Fin", 0, 1.3, 0.35, 1.56, 1.56, 1.4, RED)
		for i = 0, 2 do
			box("Fin", 0, 2.1, -0.1 + i * 0.45, 0.9, 0.1, 0.14, GOLD)
			pair("Fin", 0.8, 1.45, -0.1 + i * 0.45, 0.08, 0.5, 0.14, GOLD)
		end
		pair("Fin", 0.82, 1.95, 0.35, 0.36, 0.2, 0.9, GOLD)
		-- face with the nutcracker jaw
		face(0.45, 1.6, -1.42, { eye = 0.36, brow = INK })
		box("Body", 0, 1.12, -1.5, 1.05, 0.36, 0.42, g)
		box("Eye", 0, 0.88, -1.62, 0.95, 0.22, 0.24, WHITE)
		for i = -1, 1 do
			box("Eye", i * 0.26, 0.88, -1.75, 0.05, 0.22, 0.04, INK)
		end
		box("Fin", 0, 0.55, -1.42, 0.66, 0.5, 0.3, WHITE)
		pair("Fin", 0.3, 1.18, -1.76, 0.5, 0.16, 0.12, INK, 0, 0, 14)
		-- shako
		box("Fin", 0, 2.1, -0.85, 1.25, 0.2, 1.3, INK)
		box("Fin", 0, 2.65, -0.8, 1.0, 1.0, 1.0, RED)
		box("Fin", 0, 3.16, -0.8, 1.1, 0.16, 1.1, GOLD)
		box("Fin", 0, 2.7, -1.34, 0.36, 0.36, 0.12, GOLD, 0, 0, 45)
		box("Fin", 0, 3.5, -1.1, 0.26, 0.6, 0.26, WHITE)
		dorsal(2.05, 1.35, 1, g)
		sideFins(0.72, 0.85, -0.1, 1.1, g)
		tail(1.35, 2.2, 1.1, g)
	end

	function MODELS.GiftTurtle()
		local g = "#6CC24A"
		-- the shell is a present
		box("Body", 0, 1.45, 0.15, 2.1, 1.2, 2.3, RED)
		box("Body", 0, 2.1, 0.15, 2.3, 0.35, 2.5, DARK_RED)
		box("Fin", 0, 1.55, 0.15, 0.42, 1.52, 2.56, GOLD)
		box("Fin", 0, 1.55, 0.15, 2.36, 1.52, 0.42, GOLD)
		pair("Fin", 0.42, 2.6, 0.15, 0.8, 0.5, 0.34, GOLD, 0, 0, 26)
		box("Fin", 0, 2.45, 0.15, 0.36, 0.36, 0.4, "#E5A512")
		pair("Fin", 0.38, 2.34, -0.55, 0.26, 0.12, 0.8, GOLD, 0, -22)
		box("Body", 0, 0.82, 0.1, 1.9, 0.3, 2.2, "#E8E2A8")
		chunk(0, 1.35, -1.6, 1.25, 1.15, 1.2, g)
		face(0.36, 1.45, -2.22, { eye = 0.36, mouth = "#3C7A25" })
		santaHat(0, 1.88, -1.6, 0.72)
		pair("Fin", 1.35, 0.7, -0.75, 1.1, 0.26, 0.7, g, 0, 28, -14)
		pair("Fin", 1.75, 0.55, -0.45, 0.4, 0.27, 0.5, "#4E9A33", 0, 28, -14)
		pair("Fin", 1.1, 0.65, 1.2, 0.7, 0.25, 0.55, g, 0, -28, -14)
		box("Fin", 0, 0.9, 1.5, 0.35, 0.25, 0.5, g)
	end

	-- 5 Twilight Waters
	function MODELS.JingleJelly()
		-- the bell is a jingle bell
		chunk(0, 2.5, 0, 2.2, 1.5, 2.2, GOLD)
		box("Body", 0, 3.3, 0, 1.2, 0.3, 1.2, GOLD)
		box("Fin", 0, 1.95, 0, 2.4, 0.3, 2.4, "#E5A512")
		box("Fin", 0, 3.6, 0, 0.5, 0.4, 0.2, GREEN)
		pair("Fin", 0.42, 3.62, 0, 0.7, 0.34, 0.34, GREEN, 0, 0, 26)
		box("Fin", 0, 3.6, 0, 0.3, 0.3, 0.4, RED)
		face(0.46, 2.7, -1.12, { eye = 0.42, mouth = INK })
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			local x, z = math.cos(a) * 0.8, math.sin(a) * 0.8
			for j = 0, 2 do
				box(
					if j == 2 then "Glow" else "Fin",
					x * (1 + j * 0.08),
					1.55 - j * 0.5,
					z * (1 + j * 0.08),
					0.26,
					0.5,
					0.26,
					if j == 2 then BULBS[i % #BULBS + 1] elseif (i + j) % 2 == 0 then RED else WHITE
				)
			end
		end
	end

	function MODELS.CarolPenguin()
		local b = "#27356B"
		chunk(0, 1.35, 0.1, 1.8, 2.0, 1.6, b)
		box("Body", 0, 1.2, -0.68, 1.2, 1.5, 0.3, WHITE)
		chunk(0, 2.75, -0.05, 1.75, 1.4, 1.5, b)
		box("Body", 0, 2.6, -0.78, 1.3, 0.95, 0.24, WHITE)
		face(0.38, 2.78, -0.92, { eye = 0.38 })
		box("Eye", 0, 2.5, -1.1, 0.5, 0.24, 0.46, "#FF9F1C")
		-- earmuffs
		pair("Fin", 0.98, 2.75, -0.05, 0.3, 0.75, 0.75, RED)
		box("Fin", 0, 3.5, -0.05, 1.9, 0.18, 0.3, INK)
		pair("Fin", 0.92, 3.25, -0.05, 0.18, 0.5, 0.3, INK)
		scarf(1.98, 0, 1.75, 0.42, RED, WHITE)
		-- song book
		pair("Fin", 1.05, 1.35, -0.45, 0.26, 0.42, 1.1, b, 10, 18)
		pair("Fin", 0.36, 1.3, -1.22, 0.74, 0.12, 0.8, WHITE, 28, 0, 8)
		pair("Fin", 0.38, 1.24, -1.22, 0.82, 0.12, 0.88, GREEN, 28, 0, 8)
		pair("Fin", 0.5, 0.16, -0.45, 0.6, 0.26, 0.9, "#FF9F1C")
		box("Fin", 0, 0.7, 1.05, 0.8, 0.26, 0.7, b, -25)
	end

	-- 6 Midnight Trench
	function MODELS.LanternAngler()
		local b = "#3B2A66"
		chunk(0, 1.5, 0, 2.2, 2.0, 2.3, b)
		box("Body", 0, 0.75, -0.75, 1.75, 0.6, 1.2, "#5A4494")
		for i = -3, 3 do
			box("Eye", i * 0.25, 1.15, -1.32, 0.15, 0.34, 0.14, WHITE)
		end
		face(0.58, 2.0, -1.16, { eye = 0.44 })
		-- the lure is a Christmas lantern
		box("Fin", 0, 3.0, -0.3, 0.18, 1.3, 0.18, INK, -20)
		box("Fin", 0, 3.6, -0.95, 0.18, 0.18, 1.2, INK)
		box("Fin", 0, 3.44, -1.55, 0.62, 0.14, 0.62, RED)
		box("Glow", 0, 3.1, -1.55, 0.46, 0.56, 0.46, "#FFD86B")
		box("Fin", 0, 2.78, -1.55, 0.62, 0.14, 0.62, RED)
		pair("Fin", 0.26, 3.1, -1.81, 0.1, 0.6, 0.1, RED)
		pair("Fin", 0.28, 3.62, -1.55, 0.42, 0.2, 0.3, GREEN, 0, 0, 24)
		lights(1.5, 2.2, 2.0, { 0.45 })
		tail(1.5, 1.4, 1.05, "#7A5BD0", "#B79BFF", b)
		sideFins(1.05, 1.1, 0.1, 1, "#7A5BD0", "#B79BFF")
	end

	function MODELS.SnowOwlfish()
		chunk(0, 1.5, 0, 2.0, 2.2, 1.9, WHITE)
		for i = 0, 7 do
			box("Fin", -0.6 + (i % 4) * 0.4, 0.75 + (i // 4) * 0.32, -0.92, 0.2, 0.14, 0.1, "#9FB4CC")
		end
		-- big owl eyes
		for _, sx in { -1, 1 } do
			box("Eye", sx * 0.48, 1.95, -0.94, 0.84, 0.84, 0.14, "#CFE4F7")
			box("Eye", sx * 0.48, 1.95, -1.0, 0.62, 0.62, 0.14, GOLD)
			box("Eye", sx * 0.48, 1.95, -1.06, 0.38, 0.42, 0.14, INK)
			box("Eye", sx * 0.48 - 0.08, 2.07, -1.12, 0.15, 0.15, 0.1, WHITE)
		end
		box("Eye", 0, 1.62, -1.12, 0.3, 0.36, 0.34, "#FF9F1C")
		pair("Fin", 0.72, 2.7, -0.2, 0.42, 0.5, 0.34, "#9FB4CC", 0, 0, -18)
		-- wing fins
		for i = 0, 2 do
			pair(
				"Fin",
				1.25 + i * 0.36,
				1.6 - i * 0.16,
				0.15 + i * 0.12,
				0.46,
				1.2 - i * 0.24,
				0.26,
				if i % 2 == 0 then WHITE else "#9FB4CC",
				0,
				0,
				24
			)
		end
		tail(1.35, 1.2, 1, "#9FB4CC", WHITE, WHITE)
		santaHat(0, 2.58, -0.1, 0.8, "#4FA3FF")
		box("Fin", 0, 0.32, -0.3, 1.2, 0.16, 0.16, BROWN)
		pair("Fin", 0.35, 0.36, -0.36, 0.3, 0.24, 0.34, "#FF9F1C")
		star(0, 0.55, -1.0, 0.34, GOLD)
	end

	-- 7 Abyssal Kingdom
	function MODELS.WreathRay()
		local g = DARK_GREEN
		chunk(0, 1.0, 0, 1.9, 0.8, 2.3, g)
		for i = 0, 3 do
			pair(
				"Fin",
				1.1 + i * 0.48,
				1.0 + i * 0.1,
				0.05 + i * 0.16,
				0.56,
				0.42 - i * 0.05,
				2.0 - i * 0.42,
				if i % 2 == 0 then GREEN else g,
				0,
				0,
				10
			)
		end
		pair("Fin", 2.95, 1.42, 0.62, 0.3, 0.26, 0.5, WHITE, 0, 0, 10)
		-- wreath on the back
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			box(
				"Fin",
				math.cos(a) * 0.72,
				1.52,
				0.15 + math.sin(a) * 0.72,
				0.44,
				0.34,
				0.44,
				if i % 2 == 0 then "#2FBF5E" else GREEN,
				0,
				i * 30
			)
			if i % 2 == 0 then
				box(
					"Glow",
					math.cos(a) * 0.72,
					1.74,
					0.15 + math.sin(a) * 0.72,
					0.22,
					0.2,
					0.22,
					BULBS[i // 2 % #BULBS + 1]
				)
			end
		end
		pair("Fin", 0.3, 1.8, -0.62, 0.55, 0.24, 0.4, RED, 0, 24, 14)
		box("Fin", 0, 1.8, -0.62, 0.24, 0.28, 0.3, DARK_RED)
		face(0.45, 1.12, -1.18, { eye = 0.34, mouth = WHITE })
		for i = 0, 5 do
			box("Fin", 0, 1.0, 1.3 + i * 0.38, 0.3 - i * 0.02, 0.3 - i * 0.02, 0.4, if i % 2 == 0 then RED else WHITE)
		end
		star(0, 1.0, 3.6, 0.6, GOLD)
	end

	function MODELS.KrampusGoatfish()
		local b = "#3A3140"
		local hy, hz, fz =
			quad({ body = b, belly = "#5B4C66", hoof = INK, muzzle = "#6B5A78", fin = RED, tip = GOLD, w = 1.6 })
		face(0.4, hy + 0.2, fz, { eye = 0.36, color = "#FF3B30", cheek = false, brow = INK })
		box("Eye", 0, hy - 0.12, fz - 0.38, 0.3, 0.2, 0.1, INK)
		box("Eye", 0, hy - 0.62, fz - 0.3, 0.32, 0.5, 0.12, RED)
		-- curled horns
		for i = 0, 4 do
			local a = i * 0.75
			pair(
				"Fin",
				0.5 + i * 0.12,
				hy + 0.75 + math.sin(a) * 0.55,
				hz + 0.05 + (1 - math.cos(a)) * 0.5,
				0.36 - i * 0.04,
				0.36 - i * 0.04,
				0.5,
				if i % 2 == 0 then "#D9C9A3" else "#B09B6C",
				-i * 43
			)
		end
		pair("Body", 0.95, hy + 0.15, hz + 0.05, 0.6, 0.24, 0.34, b, 0, 0, -18)
		-- chain with bells and a sack
		box("Fin", 0, 1.5, -0.35, 1.7, 1.45, 0.2, "#9AA3AD")
		bell(0, 0.72, -0.75, 0.62)
		chunk(0, 2.45, 0.65, 1.3, 1.2, 1.2, DARK_RED)
		box("Fin", 0, 3.05, 0.65, 0.6, 0.3, 0.6, GOLD)
		gift(0.3, 2.95, 0.65, 0.5, GREEN, WHITE)
	end

	-- 8 The Forgotten Deep
	function MODELS.MistletoeKraken()
		local g = "#1B7F5A"
		chunk(0, 3.0, 0.1, 2.3, 2.2, 2.2, g)
		box("Body", 0, 4.15, 0.25, 1.5, 0.4, 1.4, g)
		pair("Eye", 0.75, 3.75, -0.85, 0.3, 0.3, 0.1, "#58D6A0")
		face(0.55, 2.9, -1.02, { eye = 0.5, brow = "#0E4A34" })
		for i = 0, 7 do
			local a = (i + 0.5) / 8 * math.pi * 2
			local cx, cz, deg = math.cos(a), math.sin(a), -math.deg(a)
			box("Fin", cx * 0.95, 1.65, 0.1 + cz * 0.95, 0.75, 0.6, 0.6, g, 0, deg, -40)
			box("Fin", cx * 1.5, 1.0, 0.1 + cz * 1.5, 0.9, 0.5, 0.5, g, 0, deg, -52)
			box("Fin", cx * 2.05, 0.5, 0.1 + cz * 2.05, 0.9, 0.42, 0.42, g, 0, deg, -10)
			box("Fin", cx * 2.5, 0.75, 0.1 + cz * 2.5, 0.34, 0.6, 0.34, "#58D6A0", 0, deg)
			box("Eye", cx * 1.62, 1.18, 0.1 + cz * 1.62, 0.22, 0.22, 0.22, RED)
		end
		-- mistletoe crown
		pair("Fin", 0.55, 4.55, 0.1, 1.0, 0.2, 0.5, "#4CCB6A", 0, 16, 22)
		pair("Fin", 0.4, 4.6, 0.5, 0.8, 0.2, 0.45, GREEN, 0, -40, 24)
		for _, p in { { 0, -0.15 }, { 0.26, 0.15 }, { -0.26, 0.15 } } do
			box("Glow", p[1], 4.62, p[2], 0.3, 0.3, 0.3, "#FFF3F3")
		end
	end

	function MODELS.PolarBearwhale()
		chunk(0, 1.6, 0.6, 2.4, 2.2, 3.6, WHITE)
		box("Body", 0, 0.62, 0.5, 1.7, 0.4, 2.8, "#CFE4F7")
		chunk(0, 2.0, -1.65, 2.1, 1.8, 1.7, WHITE)
		pair("Body", 0.75, 2.95, -1.4, 0.55, 0.5, 0.36, WHITE)
		pair("Eye", 0.75, 2.95, -1.6, 0.3, 0.28, 0.08, PINK)
		box("Body", 0, 1.65, -2.6, 1.05, 0.75, 0.6, SNOW)
		box("Eye", 0, 1.95, -2.92, 0.48, 0.32, 0.18, INK)
		face(0.58, 2.2, -2.52, { eye = 0.4 })
		scarf(1.75, -0.8, 2.2, 2.0, RED, GREEN)
		pair("Fin", 1.45, 0.8, -0.5, 1.0, 0.36, 1.1, WHITE, 0, -20, -20)
		pair("Eye", 1.8, 0.66, -1.0, 0.5, 0.2, 0.2, INK, 0, -20, -20)
		fluke(1.6, 2.7, 1.3, WHITE, "#9CC9EE")
		-- snow spout
		box("Fin", 0, 3.0, 0.6, 0.3, 0.7, 0.3, "#BFE3FF")
		pair("Fin", 0.38, 3.4, 0.6, 0.6, 0.24, 0.24, "#BFE3FF", 0, 0, 24)
		box("Fin", 0, 3.6, 0.6, 0.34, 0.34, 0.34, WHITE)
	end

	-- 9 Magma Rift
	function MODELS.YuleLogSalamander()
		local b, d = "#6B4226", "#4A2C17"
		-- a log with glowing ends for a body
		chunk(0, 1.15, 0.4, 1.6, 1.4, 3.0, b)
		for i = 0, 3 do
			pair("Body", 0.79, 0.85 + (i % 2) * 0.5, -0.6 + i * 0.6, 0.1, 0.18, 0.55, d)
			box("Glow", if i % 2 == 0 then 0.35 else -0.35, 1.88, -0.5 + i * 0.55, 0.5, 0.1, 0.16, "#FF7A1E", 0, 30)
		end
		box("Fin", 0, 1.9, 0.5, 1.2, 0.18, 1.5, WHITE)
		pair("Fin", 0.3, 2.05, 0.3, 0.6, 0.12, 0.34, GREEN, 0, 26, 12)
		box("Eye", 0, 2.12, 0.3, 0.26, 0.26, 0.26, RED)
		chunk(0, 1.3, -1.7, 1.75, 1.25, 1.4, "#E8542A")
		box("Body", 0, 0.98, -2.42, 1.3, 0.4, 0.3, "#FFB36B")
		face(0.52, 1.6, -2.4, { eye = 0.4, mouth = INK })
		for i = -1, 1 do
			box("Glow", i * 0.42, 2.12, -1.5, 0.26, 0.5 + (1 - math.abs(i)) * 0.3, 0.26, "#FFB020")
		end
		for _, z in { -0.55, 1.35 } do
			pair("Fin", 1.0, 0.5, z, 0.6, 0.36, 0.42, "#E8542A", 0, 0, -30)
			pair("Fin", 1.28, 0.16, z - 0.12, 0.55, 0.22, 0.66, "#FFB36B")
		end
		for i = 0, 3 do
			box(
				"Fin",
				math.sin(i * 0.8) * 0.3,
				1.0 - i * 0.06,
				2.1 + i * 0.42,
				0.8 - i * 0.14,
				0.7 - i * 0.12,
				0.5,
				if i % 2 == 0 then "#E8542A" else "#FFB36B"
			)
		end
		box("Glow", 0.2, 1.05, 3.75, 0.42, 0.55, 0.42, "#FFD23F")
	end

	function MODELS.CocoaHippo()
		local b = "#8C5A44"
		-- the body is a mug of cocoa
		box("Body", 0, 1.6, 0.6, 2.3, 1.9, 2.3, RED)
		box("Body", 0, 1.6, 0.6, 2.5, 1.7, 1.9, RED)
		box("Body", 0, 1.6, 0.6, 1.9, 1.7, 2.5, RED)
		box("Fin", 0, 1.35, 0.6, 2.56, 0.3, 2.34, WHITE)
		box("Fin", 0, 2.56, 0.6, 2.1, 0.12, 2.1, "#5B301C")
		for _, p in { { -0.45, 0.25, 12 }, { 0.4, 0.5, 40 }, { -0.1, 1.05, 70 } } do
			box("Fin", p[1], 2.78, p[2], 0.55, 0.4, 0.55, WHITE, 0, p[3])
		end
		box("Fin", 0.7, 3.1, 1.15, 0.24, 1.3, 0.24, RED, 0, 0, -12)
		box("Fin", 0.76, 3.35, 1.15, 0.28, 0.24, 0.28, WHITE, 0, 0, -12)
		box("Fin", 0.68, 2.95, 1.15, 0.28, 0.24, 0.28, WHITE, 0, 0, -12)
		-- handle = tail fin
		box("Fin", 0, 2.1, 2.1, 0.36, 0.34, 0.8, RED)
		box("Fin", 0, 1.0, 2.1, 0.36, 0.34, 0.8, RED)
		box("Fin", 0, 1.55, 2.45, 0.36, 1.2, 0.34, RED)
		chunk(0, 1.75, -1.2, 1.8, 1.6, 1.4, b)
		box("Body", 0, 1.35, -2.0, 1.75, 0.95, 0.8, "#A8745B")
		pair("Eye", 0.42, 1.68, -2.42, 0.24, 0.2, 0.1, INK)
		pair("Eye", 0.4, 0.95, -2.35, 0.22, 0.26, 0.16, WHITE)
		face(0.5, 2.2, -1.92, { eye = 0.36, cheek = false })
		pair("Eye", 0.72, 1.4, -2.42, 0.26, 0.18, 0.08, PINK)
		pair("Body", 0.72, 2.68, -0.95, 0.4, 0.42, 0.26, b)
		legs(0.75, { -0.2, 1.4 }, 0.7, 0.66, b, "#5B301C")
	end

	-- 10 Glacier Depths
	function MODELS.Moosewhal()
		local b = "#5C7FA8"
		chunk(0, 1.4, 0.4, 2.0, 1.9, 3.4, b)
		box("Body", 0, 0.58, 0.3, 1.4, 0.4, 2.7, "#DCEBFA")
		box("Body", 0, 1.3, -1.6, 1.3, 1.1, 0.9, "#8FB2D6")
		pair("Eye", 0.36, 1.5, -2.07, 0.2, 0.2, 0.08, INK)
		face(0.62, 1.85, -1.32, { eye = 0.4 })
		-- candy cane tusk
		for i = 0, 5 do
			box(
				"Fin",
				0,
				1.98 + i * 0.12,
				-2.0 - i * 0.36,
				0.34 - i * 0.04,
				0.34 - i * 0.04,
				0.4,
				if i % 2 == 0 then RED else WHITE,
				18
			)
		end
		-- wide moose antlers
		pair("Fin", 0.85, 2.55, -0.5, 0.6, 0.28, 0.32, "#D7B98A", 0, 0, 30)
		pair("Fin", 1.6, 2.95, -0.45, 1.2, 0.3, 0.9, "#D7B98A", 0, 0, 14)
		for i = 0, 2 do
			pair("Fin", 1.35 + i * 0.4, 3.35 + i * 0.1, -0.75, 0.24, 0.62, 0.24, "#D7B98A", 0, 0, -8)
		end
		lights(1.4, 2.0, 1.9, { 0.35, 1.15 })
		sideFins(0.95, 0.8, 0, 1.25, b, "#DCEBFA")
		fluke(1.4, 2.4, 1.15, b, "#DCEBFA")
	end

	function MODELS.ArcticFoxfin()
		local hy, hz, fz = quad({
			body = WHITE,
			belly = "#CFE4F7",
			hoof = "#9CC9EE",
			muzzle = SNOW,
			fin = "#9CC9EE",
			tip = WHITE,
			w = 1.35,
			h = 1.2,
			head = 1.55,
		})
		face(0.44, hy + 0.16, fz, { eye = 0.4 })
		box("Eye", 0, hy - 0.12, fz - 0.4, 0.34, 0.24, 0.12, INK)
		pair("Body", 0.52, hy + 0.95, hz + 0.1, 0.5, 0.75, 0.32, WHITE, 0, 0, -8)
		pair("Eye", 0.52, hy + 0.9, hz - 0.08, 0.26, 0.45, 0.08, PINK, 0, 0, -8)
		pair("Body", 0.85, hy - 0.3, hz + 0.05, 0.3, 0.6, 0.6, SNOW)
		scarf(1.55, -0.72, 1.3, 1.1, "#2F7BE0", WHITE)
		-- snowflake on the side, ice crystals on the back
		for i = 0, 2 do
			pair("Glow", 0.72, 1.45, 0.4, 0.06, 0.72, 0.12, "#8CF3FF", i * 60)
		end
		for i = 0, 2 do
			box("Fin", 0, 2.1 + (i % 2) * 0.1, -0.2 + i * 0.5, 0.26, 0.6, 0.26, "#8CF3FF", 0, 45, 0)
		end
	end

	-- 11 Lost Atlantis
	function MODELS.GoldenBellTurtle()
		local t = "#2BA6A0"
		-- the shell is a great bell with a red bow
		box("Body", 0, 1.1, 0.15, 2.8, 0.36, 2.9, "#E5A512")
		chunk(0, 1.75, 0.15, 2.4, 1.3, 2.5, GOLD)
		box("Body", 0, 2.45, 0.15, 1.5, 0.45, 1.5, GOLD)
		box("Fin", 0, 1.62, 0.15, 2.46, 0.2, 2.56, "#FFF2B0")
		pair("Fin", 0.5, 2.95, 0.15, 0.95, 0.55, 0.42, RED, 0, 0, 24)
		box("Fin", 0, 2.85, 0.15, 0.42, 0.42, 0.5, DARK_RED)
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			box(
				"Glow",
				math.cos(a) * 1.18,
				1.98,
				0.15 + math.sin(a) * 1.22,
				0.24,
				0.24,
				0.24,
				if i % 2 == 0 then "#8CF3FF" else "#FF7BE5"
			)
		end
		box("Body", 0, 0.8, 0.15, 2.0, 0.3, 2.2, "#BFEDE6")
		chunk(0, 1.4, -1.85, 1.35, 1.25, 1.25, t)
		face(0.4, 1.5, -2.48, { eye = 0.38, mouth = "#14635E" })
		-- small crown
		box("Fin", 0, 2.1, -1.8, 0.95, 0.24, 0.95, GOLD)
		for _, p in { { -0.36, -0.36 }, { 0.36, -0.36 }, { -0.36, 0.36 }, { 0.36, 0.36 } } do
			box("Fin", p[1], 2.32, -1.8 + p[2], 0.22, 0.34, 0.22, GOLD)
		end
		pair("Fin", 1.6, 0.65, -0.85, 1.3, 0.28, 0.8, t, 0, 28, -14)
		pair("Fin", 2.1, 0.5, -0.5, 0.45, 0.3, 0.6, GOLD, 0, 28, -14)
		pair("Fin", 1.35, 0.6, 1.3, 0.8, 0.26, 0.6, t, 0, -28, -14)
	end

	function MODELS.OrnamentSeal()
		local b = "#8FA3BD"
		chunk(0, 1.0, 0.7, 1.8, 1.5, 2.8, b)
		box("Body", 0, 1.6, -0.55, 1.3, 1.5, 1.0, b, -24)
		box("Body", 0, 1.3, -0.95, 0.95, 1.4, 0.4, "#DCE6F2", -24)
		chunk(0, 2.5, -1.0, 1.55, 1.3, 1.35, b)
		box("Body", 0, 2.2, -1.72, 0.95, 0.5, 0.34, "#DCE6F2")
		face(0.44, 2.62, -1.68, { eye = 0.38 })
		box("Eye", 0, 2.45, -1.92, 0.32, 0.24, 0.12, INK)
		-- balancing an ornament
		chunk(0, 3.85, -1.05, 1.25, 1.25, 1.25, RED)
		box("Fin", 0, 3.85, -1.05, 1.3, 0.24, 1.3, GOLD)
		box("Fin", 0, 4.55, -1.05, 0.42, 0.24, 0.42, GOLD)
		pair("Eye", 0.3, 4.15, -1.66, 0.2, 0.24, 0.1, WHITE)
		box("Fin", 0, 3.18, -1.05, 0.7, 0.14, 0.7, GREEN)
		scarf(1.85, -0.75, 1.42, 0.5, GREEN, RED)
		pair("Fin", 1.2, 0.45, -0.5, 1.0, 0.26, 0.7, b, 0, -18, -22)
		fluke(0.75, 2.3, 0.9, b, "#DCE6F2")
	end

	-- 12 Boneyard Abyss
	function MODELS.SkeleReindeer()
		local b, d = "#EDE6D2", "#2B2733"
		-- ribs over a dark core with a glow inside
		box("Body", 0, 1.75, 0.2, 0.9, 0.8, 2.0, d)
		box("Glow", 0, 1.75, 0.2, 0.6, 0.86, 1.4, "#6BFFB0")
		box("Fin", 0, 2.3, 0.25, 0.34, 0.3, 2.5, b)
		for i = 0, 3 do
			pair("Fin", 0.62, 1.8, -0.6 + i * 0.55, 0.22, 1.1, 0.26, b)
			pair("Fin", 0.36, 2.3, -0.6 + i * 0.55, 0.6, 0.22, 0.26, b)
		end
		for _, z in { -0.6, 1.1 } do
			pair("Fin", 0.5, 0.95, z, 0.26, 0.8, 0.26, b)
			pair("Fin", 0.5, 0.45, z, 0.4, 0.24, 0.4, b)
			pair("Fin", 0.5, 0.15, z - 0.06, 0.34, 0.32, 0.46, d)
		end
		box("Fin", 0, 2.55, -0.95, 0.36, 0.9, 0.36, b, 30)
		chunk(0, 3.1, -1.5, 1.4, 1.25, 1.2, b)
		box("Body", 0, 2.78, -2.2, 0.85, 0.6, 0.6, b)
		for _, sx in { -1, 1 } do
			box("Eye", sx * 0.4, 3.2, -2.08, 0.46, 0.5, 0.14, d)
			box("Glow", sx * 0.4, 3.2, -2.16, 0.22, 0.24, 0.1, "#6BFFB0")
		end
		box("Glow", 0, 2.98, -2.55, 0.38, 0.36, 0.3, "#FF2E3A")
		for i = -1, 1 do
			box("Eye", i * 0.24, 2.52, -2.46, 0.08, 0.18, 0.1, d)
		end
		antlers(0.4, 3.65, -1.35, 1.25, b)
		scarf(2.35, -0.85, 0.9, 0.5, RED, GREEN)
		box("Fin", 0, 2.25, 1.75, 0.26, 0.26, 0.7, b)
		for _, sy in { -1, 1 } do
			box("Fin", 0, 2.25 + sy * 0.42, 2.3, 0.2, 0.26, 0.95, b, -sy * 36)
		end
	end

	function MODELS.CoalCroc()
		local c, d = "#2C2E38", "#1A1B22"
		chunk(0, 1.0, 0.5, 1.9, 1.3, 3.2, c)
		box("Body", 0, 0.45, 0.4, 1.4, 0.3, 2.6, "#4A4D5C")
		-- coal lumps with embers on the back
		for i = 0, 4 do
			pair("Body", 0.42, 1.72, -0.7 + i * 0.55, 0.5, 0.42, 0.46, if i % 2 == 0 then d else c, 0, i * 25)
			box("Glow", 0, 1.62, -0.7 + i * 0.55, 0.26, 0.26, 0.3, "#FF6A1E")
		end
		-- long snout, open jaw
		chunk(0, 1.25, -1.6, 1.6, 1.05, 1.2, c)
		box("Body", 0, 1.3, -2.75, 1.15, 0.42, 1.5, c)
		box("Body", 0, 0.72, -2.55, 1.1, 0.26, 1.5, "#4A4D5C", 8)
		box("Glow", 0, 0.95, -2.3, 0.8, 0.2, 1.0, "#FF6A1E")
		for i = 0, 3 do
			pair("Eye", 0.5, 1.0, -2.25 - i * 0.35, 0.14, 0.24, 0.14, WHITE)
		end
		pair("Eye", 0.32, 1.55, -3.4, 0.2, 0.14, 0.2, d)
		for _, sx in { -1, 1 } do
			box("Body", sx * 0.48, 1.9, -1.75, 0.5, 0.5, 0.5, c)
			box("Eye", sx * 0.48, 1.94, -2.02, 0.36, 0.38, 0.1, "#FFC93C")
			box("Eye", sx * 0.48, 1.94, -2.08, 0.14, 0.34, 0.08, INK)
		end
		santaHat(0, 1.86, -1.3, 0.85)
		for _, z in { -0.5, 1.5 } do
			pair("Fin", 1.1, 0.4, z, 0.55, 0.62, 0.55, c)
			pair("Fin", 1.18, 0.12, z - 0.15, 0.6, 0.22, 0.75, d)
		end
		for i = 0, 4 do
			box(
				"Fin",
				math.sin(i * 0.7) * 0.25,
				0.95,
				2.3 + i * 0.5,
				1.2 - i * 0.2,
				0.9 - i * 0.14,
				0.56,
				if i % 2 == 0 then c else d
			)
			box("Glow", math.sin(i * 0.7) * 0.25, 1.5 - i * 0.08, 2.3 + i * 0.5, 0.18, 0.3, 0.26, "#FF6A1E")
		end
	end

	-- 13 Dragon Trench
	local function dragonWings(y: number, z: number, bone: string, skin: string, skin2: string)
		pair("Fin", 1.35, y + 0.55, z, 1.7, 0.24, 0.26, bone, 0, 0, 28)
		pair("Fin", 2.5, y + 0.75, z, 1.1, 0.22, 0.24, bone, 0, 0, -18)
		for i = 0, 2 do
			pair(
				"Fin",
				1.1 + i * 0.62,
				y + 0.42 + i * 0.1,
				z + 0.62,
				0.6,
				0.12,
				1.3 - i * 0.12,
				if i % 2 == 0 then skin else skin2,
				0,
				0,
				20 - i * 12
			)
		end
	end

	function MODELS.TinselDragon()
		local g = "#1F8F4D"
		local hy, hz, fz = quad({
			body = g,
			belly = GOLD,
			hoof = GOLD,
			muzzle = "#2FBF5E",
			fin = GOLD,
			tip = RED,
			w = 1.7,
			h = 1.5,
			l = 2.6,
			neck = 0.55,
			head = 1.55,
		})
		face(0.46, hy + 0.2, fz, { eye = 0.4, brow = GOLD })
		pair("Eye", 0.26, hy - 0.16, fz - 0.37, 0.16, 0.14, 0.1, INK)
		pair("Fin", 0.45, hy + 0.95, hz + 0.35, 0.28, 0.8, 0.28, GOLD, 32)
		dragonWings(2.2, 0.1, GOLD, RED, DARK_RED)
		-- tinsel spiral and baubles
		for i = 0, 2 do
			box("Glow", 0, 1.55, -0.55 + i * 0.7, 1.76, 1.6, 0.13, if i % 2 == 0 then "#FFE27A" else "#FF6B74", 0, 14)
		end
		for i = 0, 3 do
			pair("Eye", 0.9, 1.0 + (i % 2) * 0.3, -0.7 + i * 0.55, 0.28, 0.32, 0.32, BULBS[i + 1])
		end
		for i = 0, 3 do
			box("Fin", 0, 2.45, -0.6 + i * 0.5, 0.24, 0.45, 0.34, GOLD)
		end
		star(0, hy + 1.05, hz - 0.2, 0.7, "#FFE27A")
	end

	function MODELS.CandyWyvern()
		-- a long candy cane body with wings
		for i = 0, 8 do
			local t = i / 8
			local s = 1.35 - t * 0.8
			box(
				"Body",
				math.sin(i * 0.6) * 0.3,
				1.7 - t * 0.5 + math.sin(i * 0.8) * 0.12,
				-0.7 + i * 0.5,
				s,
				s,
				0.54,
				if i % 2 == 0 then WHITE else RED,
				0,
				math.cos(i * 0.6) * 10
			)
			if i > 0 and i < 7 then
				box("Fin", math.sin(i * 0.6) * 0.3, 1.7 - t * 0.5 + s * 0.6, -0.7 + i * 0.5, 0.2, 0.4, 0.3, GREEN)
			end
		end
		box("Body", 0, 2.3, -1.05, 0.85, 1.3, 0.7, RED, 22)
		box("Body", 0, 2.35, -1.07, 0.89, 0.4, 0.74, WHITE, 22)
		chunk(0, 3.1, -1.55, 1.6, 1.35, 1.5, WHITE)
		box("Body", 0, 3.72, -1.45, 1.1, 0.2, 1.0, RED)
		box("Body", 0, 2.82, -2.45, 1.0, 0.6, 0.6, "#FFC2CB")
		pair("Eye", 0.26, 3.0, -2.77, 0.16, 0.16, 0.08, INK)
		face(0.48, 3.3, -2.32, { eye = 0.4, brow = DARK_RED })
		-- candy cane horns
		pair("Fin", 0.5, 4.1, -1.2, 0.26, 0.8, 0.26, WHITE, 14)
		pair("Fin", 0.5, 4.1, -1.2, 0.3, 0.22, 0.3, RED, 14)
		pair("Fin", 0.5, 4.52, -0.92, 0.26, 0.26, 0.6, RED, -14)
		dragonWings(2.1, -0.1, WHITE, GREEN, "#2FBF5E")
		pair("Fin", 0.62, 0.65, -0.2, 0.42, 0.9, 0.46, RED)
		pair("Fin", 0.62, 0.16, -0.36, 0.56, 0.26, 0.8, GREEN)
		gift(-0.05, 1.2, 3.45, 0.55, GOLD, RED)
	end

	-- 14 Thunder Fjord
	function MODELS.SleighWalrus()
		local b = "#9C6B52"
		chunk(0, 1.75, 0.5, 2.2, 1.9, 2.8, b)
		chunk(0, 2.4, -1.3, 2.0, 1.7, 1.5, b)
		box("Body", 0, 2.0, -2.1, 1.5, 0.8, 0.5, "#D3A98D")
		pair("Eye", 0.4, 1.95, -2.38, 0.5, 0.4, 0.1, "#E7C7B0")
		box("Eye", 0, 2.35, -2.38, 0.45, 0.28, 0.16, INK)
		pair("Eye", 0.42, 1.2, -2.2, 0.28, 1.1, 0.28, WHITE)
		face(0.58, 2.72, -2.06, { eye = 0.38, cheek = false, brow = WHITE })
		santaHat(0, 3.2, -1.25, 1.15)
		pair("Fin", 1.35, 1.0, -0.5, 0.5, 0.9, 0.8, b, 0, 0, 24)
		-- the sleigh he rides
		box("Fin", 0, 0.72, 0.6, 2.6, 0.3, 3.2, RED)
		pair("Fin", 1.3, 1.15, 0.8, 0.24, 0.9, 2.8, RED)
		pair("Fin", 1.32, 1.62, 0.8, 0.3, 0.16, 2.9, GOLD)
		box("Fin", 0, 1.5, 2.25, 2.6, 1.7, 0.26, RED)
		box("Fin", 0, 2.4, 2.25, 2.7, 0.18, 0.34, GOLD)
		pair("Fin", 1.05, 0.14, 0.3, 0.22, 0.22, 4.2, GOLD)
		pair("Fin", 1.05, 0.5, -1.95, 0.22, 0.8, 0.22, GOLD, 18)
		for _, z in { -0.5, 1.6 } do
			pair("Fin", 1.05, 0.42, z, 0.18, 0.46, 0.18, GOLD)
		end
		gift(0.5, 2.55, 1.5, 0.75, GREEN, GOLD)
		gift(-0.5, 2.55, 1.35, 0.6, "#4FA3FF", WHITE)
	end

	function MODELS.BlizzardYak()
		local b, d = "#DDEBFA", "#A9C6E6"
		chunk(0, 1.95, 0.4, 2.3, 2.0, 3.0, b)
		-- long shaggy fringe
		for i = 0, 5 do
			pair("Body", 1.12, 1.0 - (i % 2) * 0.16, -0.75 + i * 0.48, 0.26, 1.1, 0.46, if i % 2 == 0 then d else b)
		end
		box("Body", 0, 3.05, 0.0, 1.5, 0.5, 1.5, WHITE)
		legs(0.7, { -0.6, 1.4 }, 0.8, 0.6, "#5F7FA6", "#31486B")
		chunk(0, 2.2, -1.65, 1.8, 1.6, 1.4, b)
		box("Body", 0, 1.75, -2.4, 1.2, 0.8, 0.5, "#5F7FA6")
		pair("Eye", 0.3, 1.85, -2.67, 0.22, 0.2, 0.08, INK)
		face(0.5, 2.38, -2.37, { eye = 0.36 })
		for i = -2, 2 do
			box(
				"Fin",
				i * 0.34,
				2.85 - math.abs(i % 2) * 0.12,
				-2.32,
				0.34,
				0.55,
				0.28,
				if i % 2 == 0 then WHITE else d
			)
		end
		-- horns, with storm light
		pair("Fin", 1.15, 2.75, -1.5, 0.8, 0.42, 0.42, "#31486B", 0, 0, 12)
		pair("Fin", 1.6, 3.2, -1.5, 0.36, 0.8, 0.36, "#31486B", 0, 0, -8)
		pair("Glow", 1.62, 3.75, -1.5, 0.26, 0.42, 0.26, "#8CF3FF")
		for _, sx in { -1, 1 } do
			box("Glow", sx * 1.2, 2.3, 0.1, 0.1, 0.7, 0.24, "#FFE45C", 24)
			box("Glow", sx * 1.2, 1.85, 0.0, 0.1, 0.24, 0.5, "#FFE45C")
			box("Glow", sx * 1.2, 1.45, -0.1, 0.1, 0.7, 0.24, "#FFE45C", 24)
		end
		box("Fin", 0, 1.35, -1.1, 1.5, 0.3, 0.5, RED)
		bell(0, 1.0, -1.65, 0.85)
		tail(1.9, 2.1, 1.1, "#8CF3FF", WHITE, b)
	end

	-- 15 Starfall Rift
	function MODELS.NorthStarWhale()
		local b = "#25307A"
		chunk(0, 1.7, 0.2, 2.7, 2.4, 4.2, b)
		box("Body", 0, 0.62, -0.1, 2.0, 0.5, 3.3, "#C8D4FF")
		for i = -2, 2 do
			box("Body", i * 0.38, 0.72, -1.85, 0.2, 0.5, 0.2, "#93A6F0")
		end
		face(0.85, 1.75, -1.93, { eye = 0.44, mouth = "#C8D4FF" })
		-- constellation on the sides
		local pts = { { 2.2, -0.9 }, { 1.7, -0.3 }, { 2.25, 0.3 }, { 1.6, 0.9 }, { 2.05, 1.5 } }
		for i, p in pts do
			pair("Glow", 1.38, p[1], p[2], 0.1, 0.24, 0.24, if i % 2 == 0 then "#FFFFFF" else "#FFE27A", 45)
		end
		-- the north star on its back, beams down the spine
		star(0, 3.75, 0, 1.5, "#FFE27A")
		box("Fin", 0, 3.0, 0, 0.3, 0.4, 0.3, GOLD)
		for i = 0, 3 do
			box("Glow", 0, 2.93 - i * 0.05, 0.6 + i * 0.42, 0.3 - i * 0.05, 0.1, 0.3, "#FFE27A", 0, 45)
		end
		sideFins(1.3, 0.95, -0.2, 1.5, b, "#93A6F0")
		fluke(1.75, 2.65, 1.5, b, "#FFE27A")
		santaHat(0, 2.85, -1.15, 1.0, "#6A4BD8", "#FFE27A")
	end

	function MODELS.StarlightStag()
		local b = "#4B3FA8"
		local hy, hz, fz = quad({
			body = b,
			belly = "#C9B8FF",
			hoof = "#FFE27A",
			muzzle = "#C9B8FF",
			fin = "#8E7BFF",
			tip = "#FFE27A",
			w = 1.45,
			h = 1.35,
			l = 2.5,
			leg = 1.25,
			neck = 0.8,
			head = 1.35,
		})
		face(0.42, hy + 0.18, fz, { eye = 0.38 })
		box("Glow", 0, hy - 0.12, fz - 0.4, 0.34, 0.28, 0.16, "#FFE27A")
		pair("Body", 0.85, hy + 0.35, hz + 0.15, 0.55, 0.26, 0.34, b, 0, 0, 22)
		antlers(0.34, hy + 0.6, hz + 0.1, 1.45, "#FFF1B8", true)
		star(1.42, hy + 3.05, hz + 0.1, 0.42, "#8CF3FF")
		star(-1.42, hy + 3.05, hz + 0.1, 0.42, "#8CF3FF")
		for i = 0, 5 do
			pair("Glow", 0.75, 1.7 + (i % 3) * 0.28, -0.5 + i * 0.32, 0.06, 0.16, 0.16, "#FFFFFF", 45)
		end
		box("Fin", 0, 2.65, 0.25, 1.52, 0.16, 1.2, RED)
		pair("Fin", 0.76, 2.25, 0.25, 0.1, 0.7, 1.2, RED)
		pair("Fin", 0.78, 1.95, 0.25, 0.1, 0.14, 1.24, GOLD)
		box("Fin", 0, 2.85, -0.8, 0.95, 0.24, 0.95, GREEN, 12)
		bell(0, 2.45, -1.25, 0.55)
	end

	-- 16 The Dreaming Void
	function MODELS.SugarplumUnicorn()
		local hy, hz, fz = quad({
			body = "#F6D9FF",
			belly = "#FFFFFF",
			hoof = "#B05CFF",
			muzzle = "#FFFFFF",
			fin = "#FF8AD8",
			tip = "#8CF3FF",
			w = 1.5,
			h = 1.35,
			l = 2.5,
			leg = 1.1,
			neck = 0.7,
			head = 1.45,
		})
		face(0.44, hy + 0.16, fz, { eye = 0.42 })
		pair("Eye", 0.2, hy - 0.2, fz - 0.37, 0.12, 0.12, 0.08, "#B05CFF")
		-- candy horn
		for i = 0, 4 do
			box(
				"Glow",
				0,
				hy + 0.8 + i * 0.3,
				hz - 0.35 - i * 0.12,
				0.42 - i * 0.07,
				0.32,
				0.42 - i * 0.07,
				if i % 2 == 0 then "#FF5CC8" else "#FFFFFF",
				22
			)
		end
		pair("Body", 0.5, hy + 0.85, hz + 0.25, 0.32, 0.5, 0.24, "#F6D9FF")
		-- layered mane
		local mane = { "#FF8AD8", "#B05CFF", "#8CF3FF", "#FF8AD8", "#B05CFF" }
		for i, c in mane do
			box("Fin", 0, hy + 0.75 - i * 0.42, hz + 0.6 + i * 0.12, 0.62, 0.55, 0.5, c)
		end
		box("Fin", 0.3, hy + 0.72, fz + 0.2, 0.6, 0.36, 0.4, "#FF8AD8", 0, 0, -14)
		-- sugar plums and snowflake wings
		for i, c in { "#B05CFF", "#FF5CC8", "#8CF3FF" } do
			pair("Eye", 0.72, 1.45 + (i % 2) * 0.42, -0.35 + i * 0.36, 0.24, 0.36, 0.36, c)
		end
		for i = 0, 2 do
			pair(
				"Glow",
				1.25 + i * 0.42,
				2.7 + i * 0.36,
				0.3 + i * 0.18,
				0.5,
				0.16,
				1.2 - i * 0.26,
				if i % 2 == 0 then "#8CF3FF" else "#FFFFFF",
				0,
				0,
				38
			)
		end
		box("Fin", 0, 2.1, -0.75, 1.0, 0.3, 0.8, "#B05CFF", 10)
		star(0, 1.9, -1.3, 0.45, "#FFE27A")
	end

	function MODELS.FrostLeviathan()
		local b, d = "#3D8FD9", "#CFEFFF"
		-- a sea serpent with Father Frost's beard, crown and staff light
		for i = 0, 10 do
			local t = i / 10
			local s = 1.8 - t * 1.15
			local x, y = math.sin(i * 0.65) * 0.75 * math.min(1, i / 3), 1.6 + math.sin(i * 0.9) * 0.45
			box(
				"Body",
				x,
				y,
				-0.9 + i * 0.62,
				s,
				s,
				0.7,
				if i % 3 == 2 then "#2F6FB8" else b,
				0,
				math.cos(i * 0.65) * 18
			)
			box("Body", x, y - s * 0.42, -0.9 + i * 0.62, s * 0.7, s * 0.25, 0.72, d, 0, math.cos(i * 0.65) * 18)
			box("Glow", x, y + s * 0.62, -0.9 + i * 0.62, 0.24, 0.5 * (1.2 - t * 0.5), 0.24, "#8CF3FF", 0, 45)
		end
		box("Body", 0, 2.4, -1.35, 1.35, 1.5, 1.1, b, 18)
		chunk(0, 3.3, -2.0, 2.1, 1.7, 1.9, b)
		box("Body", 0, 3.0, -3.05, 1.35, 0.75, 0.7, d)
		pair("Eye", 0.34, 3.2, -3.42, 0.2, 0.18, 0.08, INK)
		face(0.62, 3.6, -2.97, { eye = 0.44, cheek = false, brow = WHITE })
		-- beard
		for i = -2, 2 do
			box(
				"Fin",
				i * 0.36,
				2.35 - (2 - math.abs(i)) * 0.3,
				-2.95,
				0.38,
				1.0 + (2 - math.abs(i)) * 0.3,
				0.42,
				if i % 2 == 0 then WHITE else SNOW
			)
		end
		pair("Fin", 0.45, 2.72, -3.45, 0.85, 0.26, 0.22, WHITE, 0, 0, -12)
		-- ice crown with a fur brim
		box("Fin", 0, 4.25, -1.95, 1.9, 0.36, 1.8, WHITE)
		box("Fin", 0, 4.55, -1.95, 1.5, 0.4, 1.4, RED)
		for i = -1, 1 do
			box(
				"Glow",
				i * 0.55,
				5.05 + (1 - math.abs(i)) * 0.25,
				-2.3,
				0.3,
				0.9 + (1 - math.abs(i)) * 0.4,
				0.3,
				"#8CF3FF",
				0,
				45
			)
		end
		star(0, 4.62, -2.72, 0.5, "#FFE27A")
		pair("Fin", 1.25, 3.5, -1.7, 0.7, 1.1, 0.24, "#8CF3FF", 0, 30, 20)
		pair("Fin", 1.35, 1.35, -0.6, 1.1, 0.26, 0.9, "#2F6FB8", 0, -20, -22)
		pair("Fin", 1.85, 1.1, -0.35, 0.45, 0.28, 0.7, "#8CF3FF", 0, -20, -22)
		for _, sy in { -1, 1 } do
			box("Glow", 0.1, 1.95 + sy * 0.45, 5.75, 0.22, 0.5, 1.0, "#8CF3FF", -sy * 34)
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
