--!strict
-- Block models of the animals of these ocean regions (Config/Eggs order). Kit: Blocks/Kit.

return function(k: any): { [string]: () -> () }
	local box = k.box
	local pair = k.pair
	local chunk = k.chunk
	local face = k.face
	local antlers = k.antlers
	local tail = k.tail
	local fluke = k.fluke
	local sideFins = k.sideFins
	local quad = k.quad
	local WHITE = k.WHITE
	local INK = k.INK
	local GOLD = k.GOLD
	local PINK = k.PINK
	local LIME = "#76FF03"

	local MODELS: { [string]: () -> () } = {}

	local tube = k.tube
	local batWings = k.batWings
	local featherWings = k.featherWings
	local sideBolt = k.sideBolt
	local eyesAt = k.eyesAt
	local monsterEye = k.monsterEye
	local ring = k.ring
	local crystal = k.crystal
	local star = k.star

	-- 13 Dragon Trench
	function MODELS.DragonHatchling()
		local b, y, f, shell = "#66BB6A", "#FFF59D", "#2E7D32", "#FFF6DA"
		-- too curious to wait: runs off with the egg still on
		chunk(0, 1.75, 0.2, 3.0, 1.9, 2.8, shell)
		box("Body", 0, 0.75, 0.2, 2.0, 0.4, 1.9, "#F0DDB0")
		for _, x in { 0.36, 1.08 } do
			pair("Body", x, 2.62, -0.95, 0.56, 0.56, 0.24, shell, 0, 0, 45)
		end
		for _, z in { -0.35, 0.4, 1.1 } do
			pair("Body", 1.26, 2.62, z, 0.24, 0.52, 0.52, shell, 45)
		end
		box("Body", 0.75, 1.9, -1.2, 0.55, 0.5, 0.12, b)
		box("Body", -0.6, 1.4, -1.2, 0.45, 0.45, 0.12, b)
		pair("Body", 1.5, 1.5, 0.75, 0.12, 0.6, 0.6, b)
		pair("Fin", 0.62, 0.55, -0.35, 0.6, 0.7, 0.6, b, -18)
		pair("Fin", 0.62, 0.22, -0.75, 0.82, 0.44, 1.05, f)
		pair("Eye", 0.62, 0.18, -1.3, 0.5, 0.2, 0.14, y)
		-- arms and wings broke through
		pair("Body", 1.0, 2.75, -1.15, 0.5, 0.46, 0.8, b, -14)
		batWings(1.15, 2.1, 0.6, 1.0, f, y, "#FFE45C")
		box("Body", 0, 2.75, 0.1, 1.7, 0.9, 1.4, b)
		chunk(0, 4.05, -0.4, 2.6, 2.0, 2.1, b)
		box("Body", 0, 3.6, -1.6, 1.5, 0.7, 0.7, "#8EDB92")
		pair("Eye", 0.34, 3.78, -1.97, 0.18, 0.18, 0.08, INK)
		face(0.74, 4.25, -1.47, { eye = 0.56 })
		pair("Fin", 1.5, 4.1, 0.05, 0.85, 0.95, 0.24, f, 0, -20, 24)
		box("Body", 0, 5.15, -0.4, 1.7, 0.5, 1.6, shell, 0, 0, 7)
		box("Body", 0, 5.5, -0.4, 1.0, 0.4, 1.0, shell, 0, 0, 7)
		-- the first flame, a very small one
		box("Glow", 0, 3.5, -2.3, 0.46, 0.46, 0.46, "#FF9F43", 0, 0, 45)
		box("Glow", 0, 3.65, -2.75, 0.7, 0.7, 0.5, "#FFD23F", 0, 0, 45)
		tail(1.2, 1.95, 0.95, f, y, b)
	end

	function MODELS.WyrmlingKoi()
		local o, y, foam = "#FF6A35", "#FFD54F", "#D6F7FF"
		-- leaps up the waterfall that turns a koi into a dragon
		box("Fin", 0, 0.3, 1.1, 2.9, 0.6, 2.7, "#4FC3F7")
		box("Fin", 0, 0.72, 1.35, 2.2, 0.5, 1.9, foam)
		pair("Fin", 1.4, 0.95, 0.5, 0.5, 1.1, 0.55, foam, 0, 0, -24)
		pair("Fin", 1.25, 0.8, 2.1, 0.42, 0.9, 0.5, foam, 0, 0, -30)
		pair("Fin", 1.75, 1.75, 0.45, 0.3, 0.3, 0.3, "#8FE3FF", 0, 0, 30)
		tube(5, 1.95, 1.05, function(t)
			return 0, 3.3 - t * 2.1, -0.3 + t * 1.9
		end, WHITE, { alt = o })
		box("Body", 0.35, 3.55, 0.35, 1.4, 1.1, 1.0, o, 45)
		chunk(0, 3.75, -1.0, 2.2, 1.9, 1.9, o)
		box("Body", 0, 4.45, -1.0, 0.7, 0.6, 1.98, WHITE)
		box("Body", 0, 3.25, -2.0, 1.25, 0.6, 0.6, WHITE)
		box("Eye", 0, 3.17, -2.32, 0.6, 0.14, 0.08, INK)
		pair("Eye", 0.28, 3.42, -2.32, 0.14, 0.12, 0.08, INK)
		face(0.62, 3.95, -1.96, { eye = 0.46, brow = y })
		-- first dragon horns, whiskers and mane
		pair("Fin", 0.72, 4.85, -0.65, 0.36, 0.9, 0.4, y, 30, 0, -14)
		pair("Fin", 0.86, 5.3, -0.1, 0.3, 0.34, 0.9, y, -16, 0, -14)
		pair("Fin", 1.05, 3.1, -2.2, 0.95, 0.18, 0.2, y, 0, 18, 14)
		pair("Fin", 1.55, 2.75, -2.1, 0.2, 0.9, 0.22, y)
		for i = 0, 3 do
			box("Glow", 0, 4.6 - i * 0.62, 0.35 + i * 0.6, 0.28, 0.8 - i * 0.08, 0.6, y, 48)
		end
		-- fins as wide as wings, and a fan of a tail
		featherWings(0.85, 2.75, -0.2, 1.05, y, WHITE, { 30, 4 })
		for _, a in { -24, 0, 24 } do
			box("Fin", a * 0.028, 2.0 - math.abs(a) * 0.012, 2.75, 0.5, 0.24, 1.9, if a == 0 then o else y, -52, a)
			box("Fin", a * 0.042, 2.95 - math.abs(a) * 0.016, 3.38, 0.6, 0.28, 0.6, WHITE, -52, a)
		end
	end

	function MODELS.Lindworm()
		local b, y, d, wood = "#8D6E63", "#FFD54F", "#3E2723", "#A65A2A"
		-- hugs the treasure chest it guards
		chunk(0, 2.0, 0.35, 2.1, 2.7, 1.8, b)
		tube(7, 1.5, 0.6, function(t)
			return math.sin(t * 5) * 1.0, 0.85 - t * 0.3, 1.0 + t * 3.0
		end, b, { alt = "#7A5C51", crest = d, crestH = 0.7 })
		box("Fin", -1.05, 0.95, 4.35, 0.3, 1.2, 0.8, y, -20, -20)
		-- chest: open lid, coins, lock
		box("Fin", 0, 0.75, -1.55, 2.5, 1.2, 1.3, wood)
		pair("Fin", 0.85, 0.76, -1.55, 0.3, 1.26, 1.38, y)
		box("Fin", 0, 1.85, -0.72, 2.5, 1.1, 0.4, wood, 14)
		pair("Fin", 0.85, 1.86, -0.72, 0.3, 1.16, 0.48, y, 14)
		box("Glow", 0, 1.4, -1.6, 2.1, 0.4, 0.95, "#FFE45C")
		box("Glow", -0.4, 1.65, -1.6, 0.8, 0.34, 0.6, "#FFD23F", 0, 24)
		box("Glow", 0.5, 1.7, -1.7, 0.36, 0.36, 0.36, "#4DF0FF", 45, 0, 45)
		box("Eye", 0, 0.95, -2.24, 0.46, 0.5, 0.14, y)
		box("Eye", 0, 0.92, -2.33, 0.14, 0.24, 0.06, INK)
		-- arms round it
		pair("Body", 1.35, 2.15, -0.15, 0.75, 1.2, 0.85, b, -20, 0, 14)
		pair("Body", 1.55, 1.35, -1.0, 0.6, 0.6, 1.4, b, 10)
		pair("Fin", 1.5, 1.2, -1.8, 0.64, 0.5, 0.5, d)
		-- head
		chunk(0, 4.05, -0.45, 2.4, 1.8, 1.9, b)
		box("Body", 0, 3.6, -1.65, 1.6, 0.75, 0.8, "#A98A7D")
		pair("Eye", 0.38, 3.75, -2.07, 0.2, 0.18, 0.08, INK)
		pair("Eye", 0.55, 3.15, -1.8, 0.24, 0.4, 0.24, WHITE)
		face(0.68, 4.35, -1.42, { eye = 0.46, brow = d })
		pair("Fin", 1.45, 4.1, 0.0, 0.8, 1.3, 0.24, y, 0, -30, 12)
		pair("Fin", 0.95, 5.05, 0.15, 0.34, 1.0, 0.38, d, 34, 0, -20)
		-- a crown from the hoard
		box("Fin", 0, 5.05, -0.55, 1.15, 0.36, 1.05, y)
		for i = -1, 1 do
			box("Fin", i * 0.42, 5.38, -0.93, 0.28, 0.46, 0.26, y)
		end
		box("Glow", 0, 5.08, -1.1, 0.26, 0.26, 0.1, "#FF4B55", 0, 0, 45)
	end

	function MODELS.SeaWyvern()
		local b, l, d, y = "#26A69A", "#B2DFDB", "#00695C", "#FFE45C"
		chunk(0, 2.35, 0.45, 2.1, 2.2, 2.2, b)
		for i = 0, 2 do
			box("Body", 0, 1.6 + i * 0.55, -0.66 - (i % 2) * 0.03, 1.35, 0.46, 0.3, l)
		end
		box("Body", 0, 3.65, -0.35, 1.2, 1.4, 1.1, b, 18)
		chunk(0, 4.6, -1.0, 2.2, 1.7, 1.8, b)
		box("Body", 0, 4.2, -2.1, 1.4, 0.7, 0.8, l)
		pair("Eye", 0.34, 4.38, -2.52, 0.18, 0.18, 0.08, INK)
		pair("Eye", 0.5, 3.8, -2.2, 0.22, 0.34, 0.22, WHITE)
		face(0.64, 4.85, -1.92, { eye = 0.46, brow = d })
		-- a sail fin for a crown, and ear fins
		for i = 0, 2 do
			box("Fin", 0, 5.55 - i * 0.28, -1.25 + i * 0.6, 0.28, 1.0, 0.62, if i == 1 then l else d, 26)
		end
		pair("Fin", 1.4, 4.75, -0.6, 0.85, 1.2, 0.22, d, 0, -30, 16)
		pair("Glow", 1.72, 4.88, -0.34, 0.24, 1.0, 0.28, "#7CFFE9", 0, -30, 16)
		-- the anchor of a ship it sank hangs on its chest
		pair("Fin", 0.56, 3.05, -0.92, 0.9, 0.2, 0.22, "#8FA3AD", 0, 0, 40)
		box("Fin", 0, 1.95, -1.05, 0.32, 1.7, 0.3, y)
		box("Fin", 0, 2.45, -1.06, 1.1, 0.28, 0.32, y)
		box("Fin", 0, 1.15, -1.06, 0.9, 0.34, 0.34, y)
		pair("Fin", 0.68, 1.42, -1.06, 0.34, 0.85, 0.33, y, 0, 0, -26)
		-- wings
		batWings(0.85, 2.9, 0.75, 1.7, d, "#5CC9BE", l)
		pair("Glow", 2.42, 5.22, 1.1, 0.36, 0.65, 0.36, y, 0, 0, -10)
		-- legs with talons
		pair("Body", 0.85, 1.0, 0.45, 0.85, 1.3, 1.1, b, 8)
		pair("Fin", 0.9, 0.25, 0.15, 0.95, 0.46, 1.25, d)
		pair("Fin", 0.65, 0.2, -0.6, 0.28, 0.32, 0.4, y)
		pair("Fin", 1.15, 0.2, -0.6, 0.28, 0.32, 0.4, y)
		tube(3, 1.1, 0.6, function(t)
			return 0, 1.4 - t * 0.35, 1.6 + t * 1.5
		end, b, { crest = d, crestH = 0.7 })
		pair("Fin", 0.55, 1.15, 3.8, 0.6, 0.28, 1.2, l, -14, 34)
		box("Fin", 0, 1.3, 3.9, 0.36, 0.34, 1.3, d, -14)
	end

	function MODELS.Quetzalcoatl()
		local g, y, r, c = "#00C853", "#FFEB3B", "#E5202A", "#19E3FF"
		tube(7, 1.55, 0.8, function(t)
			return math.sin(t * 6) * 0.7, 1.9 + math.cos(t * 7) * 1.05, -0.5 + t * 4.0
		end, g, { belly = y, alt = "#00A846" })
		box("Body", 0, 3.3, -0.75, 1.3, 1.3, 1.1, g, 16)
		-- headdress as wide as a sunrise
		for i = -3, 3 do
			local a = i * 32
			local s, u = math.sin(math.rad(a)), math.cos(math.rad(a))
			local long = 2.2 - math.abs(i) * 0.14
			local col = if i % 2 == 0 then r else y
			box("Fin", -s * (0.7 + long / 2), 4.2 + u * (0.7 + long / 2), -0.35, 0.72, long, 0.24, col, 0, 0, a)
			box("Glow", -s * (0.7 + long), 4.2 + u * (0.7 + long), -0.36, 0.52, 0.52, 0.3, c, 0, 0, a + 45)
		end
		box("Fin", 0, 4.3, -0.55, 2.4, 2.1, 0.3, GOLD, 0, 0, 45)
		-- head
		chunk(0, 4.2, -1.4, 2.1, 1.7, 1.8, g)
		box("Body", 0, 3.8, -2.45, 1.4, 0.75, 0.8, y)
		pair("Eye", 0.34, 3.98, -2.87, 0.18, 0.18, 0.08, INK)
		pair("Eye", 0.5, 3.36, -2.6, 0.2, 0.34, 0.2, WHITE)
		face(0.62, 4.45, -2.32, { eye = 0.46, brow = r })
		box("Glow", 0, 5.0, -2.05, 0.4, 0.4, 0.3, c, 0, 0, 45)
		-- golden collar, feather wings, plumed tail
		box("Fin", 0, 2.95, -1.35, 1.7, 0.34, 0.5, GOLD, 16)
		box("Glow", 0, 2.55, -1.4, 0.5, 0.5, 0.2, c, 0, 0, 45)
		featherWings(0.7, 2.0, 0.5, 1.15, r, y, { 28, 0 })
		for i = -1, 1 do
			box("Fin", i * 0.45, 2.75, 4.2, 0.5, 0.24, 1.6, if i == 0 then y else r, -16, i * 24)
			box("Glow", i * 0.82, 2.98, 4.95, 0.44, 0.3, 0.44, c, -16, i * 24 + 45)
		end
	end

	function MODELS.Hydra()
		local b, l, d = "#2E7D32", "#C6FF00", "#1B5E20"
		chunk(0, 1.75, 0.9, 2.9, 1.9, 2.8, b)
		box("Body", 0, 1.45, -0.42, 1.8, 1.2, 0.3, "#8BD34A")
		pair("Fin", 1.0, 0.6, 0.1, 0.95, 1.1, 1.0, b)
		pair("Fin", 1.0, 0.2, -0.15, 1.05, 0.4, 1.2, d)
		pair("Fin", 1.0, 0.45, 1.8, 0.9, 0.9, 0.95, d)
		-- five heads, five moods: x, y, z, size, color
		for i, h in
			{
				{ 0, 5.15, -0.75, 1.65, b },
				{ 1.62, 4.05, -1.0, 1.35, "#4DB04F" },
				{ -1.62, 4.05, -1.0, 1.35, "#4DB04F" },
				{ 2.35, 2.45, -1.4, 1.25, b },
				{ -2.35, 2.45, -1.4, 1.25, b },
			} :: { { any } }
		do
			local x, y, z, s, c = h[1], h[2], h[3], h[4], h[5]
			tube(2, 0.8, 0.95, function(t)
				return x * (0.95 - t * 0.5), y - 0.6 + t * (2.6 - y) * 0.75, z + 0.35 + t * 0.55
			end, c)
			box("Body", x, y, z, s, s * 0.82, s, c)
			box("Body", x, y - s * 0.16, z - s * 0.62, s * 0.72, s * 0.42, s * 0.42, "#8BD34A")
			box("Glow", x, y + s * 0.55, z + 0.1, 0.26, s * 0.5, s * 0.62, l, 18)
			local ez = z - s * 0.5 - 0.02
			if i == 3 then
				-- asleep
				box("Eye", x - s * 0.28, y + s * 0.18, ez, s * 0.3, 0.12, 0.12, INK)
				box("Eye", x + s * 0.28, y + s * 0.18, ez, s * 0.3, 0.12, 0.12, INK)
			else
				eyesAt(x, s * 0.28, y + s * 0.2, ez, s * 0.25)
			end
			if i == 1 then
				pair("Eye", s * 0.28, y + s * 0.44, ez - 0.03, s * 0.36, 0.16, 0.14, l, 0, 0, 18)
				pair("Eye", 0.38, y - 0.62, z - 1.2, 0.2, 0.34, 0.2, WHITE)
			elseif i == 2 then
				-- tongue out
				box("Eye", x, y - s * 0.4, z - s * 0.78, 0.36, 0.5, 0.14, "#FF5C8A", -14)
			elseif i == 4 then
				box("Eye", x, y - s * 0.24, z - s * 0.84, 0.5, 0.2, 0.08, INK)
			elseif i == 5 then
				box("Eye", x, y - s * 0.38, z - s * 0.72, s * 0.6, 0.2, 0.3, WHITE)
			end
		end
		tube(2, 1.3, 0.8, function(t)
			return 0, 1.5 - t * 0.35, 2.4 + t * 1.2
		end, b, { crest = l, crestName = "Glow", crestH = 0.7 })
		box("Fin", 0, 1.35, 4.35, 0.3, 1.5, 0.9, d, 20)
	end

	function MODELS.ElderSeaDragon()
		local b, l, d = "#1565C0", "#90CAF9", "#0D47A1"
		-- the scholar of the trench, older than its own book
		chunk(0, 1.95, 0.9, 2.5, 2.2, 2.9, b)
		box("Body", 0, 3.1, -0.3, 1.5, 1.4, 1.2, b, 14)
		chunk(0, 4.3, -0.9, 2.5, 1.9, 2.0, b)
		box("Body", 0, 3.85, -2.0, 1.6, 0.75, 0.7, l)
		pair("Eye", 0.36, 4.05, -2.37, 0.2, 0.18, 0.08, INK)
		face(0.68, 4.65, -1.92, { eye = 0.42, cheek = false })
		pair("Fin", 0.72, 5.25, -1.95, 0.85, 0.32, 0.4, WHITE, 0, 0, -12)
		-- golden spectacles
		for _, dy in { -0.42, 0.4 } do
			pair("Fin", 0.68, 4.68 + dy, -2.05, 0.9, 0.12, 0.12, GOLD)
		end
		pair("Fin", 1.12, 4.67, -2.05, 0.12, 0.82, 0.13, GOLD)
		pair("Fin", 0.24, 4.67, -2.05, 0.12, 0.82, 0.13, GOLD)
		-- beard down to the pages
		for i = -1, 1 do
			local mid = 1 - math.abs(i)
			box("Fin", i * 0.5, 3.05 - mid * 0.15, -1.95, 0.46, 1.1 + mid * 0.3, 0.46, WHITE)
			box("Fin", i * 0.36, 2.3 - mid * 0.25, -1.85, 0.4, 0.7, 0.4, "#DCEBFA")
		end
		antlers(0.6, 5.1, -0.6, 0.9, GOLD)
		-- the book, open and glowing
		pair("Fin", 0.8, 1.25, -2.35, 1.65, 0.2, 1.3, "#8A3B2A", 28, 0, 12)
		pair("Fin", 0.76, 1.4, -2.38, 1.45, 0.24, 1.12, "#FFF3D6", 28, 0, 12)
		for i = 0, 1 do
			pair("Glow", 0.78, 1.72 - i * 0.24, -2.62 + i * 0.42 - 0.1, 0.9, 0.12, 0.14, "#4FC3F7", 28, 0, 12)
		end
		pair("Fin", 1.6, 1.35, -1.35, 0.6, 0.5, 1.7, d, 6, 12)
		pair("Fin", 1.5, 0.85, 1.5, 1.2, 0.3, 0.8, d, 0, -30, -20)
		for i = 0, 2 do
			box(
				"Fin",
				0,
				3.35 - i * 0.12,
				0.5 + i * 0.65,
				0.3,
				1.0 - i * 0.14,
				0.52,
				if i % 2 == 0 then GOLD else "#4FC3F7",
				20
			)
		end
		fluke(1.75, 2.85, 1.4, b, GOLD)
	end

	function MODELS.Bahamut()
		local g, o, l, c = "#FFD54F", "#FF7A00", "#FFF3C4", "#19E3FF"
		-- the king of dragons on a throne of coral and gold
		box("Fin", 0, 0.25, 0.3, 3.6, 0.5, 3.2, "#D9661A")
		box("Fin", 0, 0.85, 0.45, 2.9, 0.8, 2.3, o)
		box("Fin", 0, 3.2, 1.45, 3.7, 4.2, 0.45, "#D9661A")
		box("Fin", 0, 3.3, 1.2, 3.1, 3.7, 0.12, "#B4234A")
		pair("Fin", 1.9, 3.2, 1.45, 0.46, 5.0, 0.62, o)
		pair("Glow", 1.9, 5.95, 1.45, 0.58, 0.58, 0.58, c, 45, 0, 45)
		pair("Fin", 1.5, 1.95, 0.35, 0.5, 0.36, 2.0, GOLD)
		pair("Fin", 1.5, 1.4, -0.5, 0.36, 0.9, 0.36, "#D9661A")
		-- the king
		chunk(0, 2.35, 0.35, 2.0, 2.2, 1.6, g)
		box("Body", 0, 2.4, -0.42, 1.35, 1.6, 0.3, WHITE)
		box("Glow", 0, 2.75, -0.6, 0.5, 0.5, 0.16, c, 0, 0, 45)
		pair("Body", 0.72, 1.5, -0.6, 0.8, 0.75, 1.3, g)
		pair("Body", 0.74, 0.95, -1.35, 0.72, 0.9, 0.6, g)
		pair("Body", 0.76, 0.5, -1.6, 0.86, 0.42, 1.0, o)
		pair("Eye", 0.76, 0.46, -2.14, 0.5, 0.24, 0.2, WHITE)
		pair("Body", 1.3, 2.55, -0.05, 0.55, 0.6, 1.2, g, 20)
		chunk(0, 4.4, -0.1, 2.4, 1.8, 1.9, g)
		box("Body", 0, 3.95, -1.2, 1.5, 0.75, 0.75, WHITE)
		pair("Eye", 0.36, 4.15, -1.6, 0.18, 0.18, 0.08, INK)
		face(0.7, 4.65, -1.07, { eye = 0.48, brow = o })
		pair("Fin", 1.05, 5.3, 0.3, 0.4, 1.0, 0.44, WHITE, 30, 0, -22)
		-- crown
		box("Fin", 0, 5.4, -0.2, 1.3, 0.36, 1.2, "#FFB300")
		for i = -1, 1 do
			box("Glow", i * 0.46, 5.78, -0.62, 0.3, 0.55, 0.28, if i == 0 then c else "#FFF27A")
		end
		-- scepter
		box("Fin", 1.5, 3.3, -0.75, 0.18, 2.9, 0.18, GOLD)
		box("Glow", 1.5, 4.9, -0.75, 0.6, 0.6, 0.6, c, 45, 0, 45)
		batWings(1.95, 2.9, 1.75, 1.0, "#D9661A", WHITE, l)
		box("Fin", -1.7, 0.75, -0.6, 0.5, 0.4, 1.4, g, 8, 30)
		box("Fin", -2.0, 0.65, -1.45, 0.7, 0.3, 0.7, o, 0, 45)
	end

	-- 14 Thunder Fjord
	function MODELS.StormPuffin()
		local b, o, y = "#2F3E47", "#FF7043", "#FFEB3B"
		-- waits for the storm to pass, on the storm
		chunk(0, 1.0, 0.1, 2.9, 1.0, 2.3, "#90A4AE")
		pair("Body", 1.5, 0.87, 0.3, 1.0, 0.7, 1.3, "#B0BEC5")
		box("Body", 0.4, 0.88, -1.15, 1.3, 0.6, 0.5, "#B0BEC5")
		for i, x in { 0.9, -0.7 } do
			box("Glow", x, 0.45, -0.35 + i * 0.2, 0.3, 0.6, 0.24, y, 0, 0, -26)
			box("Glow", x - 0.1, 0.12, -0.35 + i * 0.2, 0.26, 0.5, 0.22, y, 0, 0, 22)
		end
		chunk(0, 2.6, 0.2, 2.0, 2.1, 1.8, b)
		box("Body", 0, 2.5, -0.7, 1.4, 1.7, 0.26, WHITE)
		pair("Fin", 0.5, 1.6, -0.75, 0.66, 0.24, 0.85, o)
		chunk(0, 4.2, -0.15, 2.4, 1.7, 1.9, b)
		pair("Body", 0.68, 4.2, -1.08, 0.9, 1.2, 0.16, WHITE)
		face(0.7, 4.38, -1.19, { eye = 0.44 })
		-- striped beak
		box("Eye", 0, 4.0, -1.3, 0.66, 0.95, 0.4, "#455A64")
		box("Eye", 0, 3.98, -1.62, 0.6, 0.85, 0.3, y)
		box("Eye", 0, 3.94, -1.92, 0.54, 0.7, 0.36, o)
		box("Fin", 1.2, 2.65, 0.15, 0.36, 1.6, 1.1, "#455A64", 0, 0, 24)
		-- umbrella
		box("Fin", -1.4, 3.1, -0.5, 1.1, 0.4, 0.8, "#455A64", 0, 0, 14)
		box("Fin", -1.75, 4.15, -0.55, 0.18, 3.2, 0.18, "#8A5A34")
		box("Fin", -1.6, 2.6, -0.55, 0.46, 0.2, 0.2, "#8A5A34")
		box("Fin", -1.2, 5.6, -0.3, 3.7, 0.34, 3.7, y)
		box("Fin", -1.2, 5.62, -0.3, 1.2, 0.36, 3.76, o)
		box("Fin", -1.2, 5.61, -0.3, 3.75, 0.35, 1.2, o)
		box("Fin", -1.2, 5.92, -0.3, 2.7, 0.5, 2.7, y)
		box("Fin", -1.2, 6.28, -0.3, 1.3, 0.3, 1.3, o)
		box("Glow", -1.2, 6.65, -0.3, 0.26, 0.6, 0.26, "#FFF9C4")
		pair("Eye", 0.9, 3.72, -1.1, 0.3, 0.16, 0.1, PINK)
		for i, q in { { 1.75, 3.3, -0.9 }, { 1.9, 4.9, 0.1 }, { 1.7, 2.1, -1.2 } } do
			box("Glow", q[1], q[2], q[3], 0.18, 0.44 + i * 0.04, 0.18, "#4FC3F7")
		end
		tail(2.0, 1.4, 0.85, b, y, b)
	end

	function MODELS.ThunderGoat()
		local b, s, y, steel = "#A7ADB3", "#64B5F6", "#FFE45C", "#56616B"
		local hy, hz, fz = quad({
			body = b,
			belly = "#ECEFF1",
			hoof = "#424242",
			muzzle = "#ECEFF1",
			fin = s,
			tip = y,
			w = 2.0,
			h = 1.7,
			l = 2.7,
			leg = 0.9,
			neck = 0.25,
			head = 1.85,
		})
		face(0.58, hy + 0.24, fz, { eye = 0.46, brow = WHITE })
		box("Eye", 0, hy - 0.2, fz - 0.38, 0.5, 0.26, 0.16, INK)
		box("Fin", 0, hy - 1.0, fz - 0.1, 0.55, 0.9, 0.4, WHITE, -8)
		box("Glow", 0, hy - 1.5, fz - 0.04, 0.32, 0.36, 0.3, y)
		-- horns swept back, charged at the tips
		pair("Fin", 0.62, hy + 1.1, hz + 0.05, 0.5, 0.8, 0.5, s, 24, 0, -16)
		pair("Fin", 0.88, hy + 1.6, hz + 0.6, 0.46, 0.46, 1.0, "#4A97DD", -16, 14)
		pair("Glow", 1.05, hy + 1.6, hz + 1.25, 0.4, 0.4, 0.5, y, 14, 14)
		pair("Body", 1.15, hy + 0.35, hz + 0.1, 0.7, 0.3, 0.42, b, 0, 0, -18)
		-- bears the hammer that makes the thunder
		box("Fin", 0, 2.7, 0.55, 1.5, 0.24, 1.7, "#1565C0")
		pair("Fin", 1.06, 2.0, 0.55, 0.14, 1.3, 0.4, "#8A5A34")
		box("Fin", 0, 3.35, 0.55, 2.7, 1.1, 1.3, steel)
		pair("Fin", 1.3, 3.35, 0.55, 0.36, 1.3, 1.5, "#78848C")
		box("Glow", 0, 3.35, -0.13, 0.6, 0.6, 0.12, s, 0, 0, 45)
		pair("Glow", 0.75, 3.35, -0.12, 0.16, 0.7, 0.1, s, 0, 0, 24)
		pair("Glow", 1.49, 3.35, 0.55, 0.1, 0.62, 0.62, y, 45)
		box("Fin", 0, 4.75, 0.55, 0.42, 1.8, 0.42, "#8A5A34")
		for i = 0, 1 do
			box("Fin", 0, 4.3 + i * 0.6, 0.55, 0.5, 0.2, 0.5, GOLD)
		end
		box("Fin", 0, 5.7, 0.55, 0.66, 0.36, 0.66, GOLD)
	end

	function MODELS.RuneRaven()
		local b, c, d, st = "#262A33", "#40C4FF", "#3A4150", "#78848C"
		-- perched on the rune stone it reads
		box("Fin", 0, 0.3, 0.3, 2.9, 0.6, 2.2, "#5C666E")
		box("Fin", 0, 1.2, 0.3, 2.3, 1.7, 1.6, st)
		box("Fin", 0.12, 2.1, 0.3, 1.9, 0.5, 1.4, "#8E9AA2", 0, 0, -5)
		box("Glow", 0, 1.3, -0.52, 0.2, 1.2, 0.12, c)
		box("Glow", 0.22, 1.6, -0.53, 0.62, 0.18, 0.12, c, 0, 0, 40)
		box("Glow", 0.22, 1.2, -0.54, 0.62, 0.18, 0.12, c, 0, 0, 40)
		pair("Glow", 0.75, 1.3, -0.52, 0.16, 0.7, 0.12, c)
		pair("Glow", 1.16, 1.3, 0.3, 0.12, 0.6, 0.6, c, 45)
		pair("Fin", 0.48, 2.42, 0.1, 0.5, 0.3, 0.95, "#5C666E")
		chunk(0, 3.4, 0.5, 1.8, 1.7, 2.0, b)
		box("Body", 0, 3.15, -0.45, 1.25, 1.1, 0.4, d)
		box("Glow", 0, 3.2, -0.68, 0.42, 0.42, 0.12, c, 0, 0, 45)
		chunk(0, 4.7, -0.5, 2.2, 1.7, 1.8, b)
		face(0.64, 4.9, -1.42, { eye = 0.48, color = c })
		box("Eye", 0, 4.5, -1.85, 0.8, 0.6, 1.0, st)
		box("Eye", 0, 4.36, -2.42, 0.56, 0.6, 0.44, "#5C666E")
		box("Eye", 0, 4.0, -2.52, 0.34, 0.34, 0.26, "#5C666E")
		for i = 0, 2 do
			box(
				if i == 1 then "Glow" else "Fin",
				0,
				5.7 - i * 0.2,
				-0.75 + i * 0.5,
				0.32,
				0.95,
				0.46,
				if i == 1 then c else d,
				34
			)
		end
		featherWings(0.65, 3.4, 0.5, 1.45, d, c, { 60, 36, 12 })
		for i = -1, 1 do
			box("Fin", i * 0.5, 2.85, 2.0, 0.56, 0.24, 1.7, if i == 0 then d else b, 20, i * 18)
		end
		-- small runes float round it
		pair("Fin", 2.15, 2.2, 0.1, 0.66, 0.8, 0.26, st, 0, 0, 14)
		pair("Glow", 2.15, 2.2, -0.06, 0.3, 0.3, 0.1, c, 0, 0, 45)
	end

	function MODELS.Sleipnir()
		local b, c, sky, y = "#ECEFF1", "#64B5F6", "#40E0FF", "#FFE45C"
		-- gallops over the rainbow bridge
		for i, q in { "#FF6B8B", "#FFB03A", y, "#6BF7A0", "#6FA8FF" } do
			box("Glow", -1.5 + i * 0.5, 0.12 + (i % 2) * 0.02, 0.35, 0.5, 0.24, 5.0 - math.abs(i - 3) * 0.3, q)
		end
		chunk(0, 2.6, 0.5, 1.9, 1.6, 3.4, b)
		-- eight legs
		for i, z in { -0.9, 0.0, 1.0, 1.85 } do
			local a = if i % 2 == 0 then 20 else -20
			pair("Fin", 0.68, 1.4, z, 0.52, 1.5, 0.54, if i % 2 == 0 then "#9DB4CC" else b, a)
			pair("Glow", 0.68, 0.55, z - math.sin(math.rad(a)) * 0.85, 0.64, 0.5, 0.68, sky)
		end
		box("Body", 0, 3.5, -1.0, 1.05, 1.7, 1.0, b, -20)
		chunk(0, 4.5, -1.5, 1.8, 1.55, 1.7, b)
		box("Body", 0, 4.15, -2.6, 1.2, 0.85, 0.8, "#CFD8DC")
		pair("Eye", 0.32, 4.25, -3.02, 0.18, 0.22, 0.08, INK)
		face(0.58, 4.7, -2.37, { eye = 0.42 })
		pair("Body", 0.55, 5.45, -1.2, 0.38, 0.65, 0.32, b, 0, 0, -10)
		-- armor
		box("Fin", 0, 5.15, -2.05, 0.7, 0.7, 0.56, GOLD)
		box("Glow", 0, 5.15, -2.36, 0.3, 0.3, 0.1, sky, 0, 0, 45)
		box("Fin", 0, 3.0, -1.55, 1.3, 0.8, 0.24, GOLD, -20)
		box("Fin", 0, 3.45, 0.5, 1.5, 0.2, 1.4, "#1565C0")
		pair("Fin", 1.0, 2.75, 0.5, 0.16, 1.2, 1.4, "#1565C0")
		sideBolt(1.1, 2.8, 0.5, 0.95, y)
		-- storm mane and tail
		for i, q in { { 5.55, -1.3 }, { 5.35, -0.6 }, { 4.7, -0.3 }, { 4.05, 0.0 } } do
			box(if i % 2 == 0 then "Fin" else "Glow", 0, q[1], q[2], 0.5, 0.85, 0.9, if i % 2 == 0 then c else sky, 34)
		end
		box("Fin", 0, 3.2, 2.45, 0.6, 0.6, 0.9, c, -20)
		box("Glow", 0, 3.35, 3.1, 0.75, 1.1, 0.8, sky, -30)
		box("Fin", 0, 4.05, 3.5, 0.34, 0.9, 0.7, c, 30)
		box("Fin", 0, 2.65, 3.65, 0.34, 0.9, 0.7, c, -30)
	end

	function MODELS.Valkyrie()
		local steel, y, blue, skin, sky = "#CFD8DC", GOLD, "#1565C0", "#FFD9B8", "#40E0FF"
		-- surfs the storm on her shield
		box("Fin", 0, 0.6, 0.4, 2.6, 0.3, 4.4, blue, 9)
		box("Fin", 0, 0.6, 0.4, 3.9, 0.28, 2.4, blue, 9)
		box("Fin", 0, 0.6, 0.4, 3.4, 0.29, 3.6, "#1E78D6", 9)
		box("Fin", 0, 0.74, 0.4, 3.3, 0.2, 0.42, y, 9)
		box("Fin", 0, 0.75, 0.4, 0.42, 0.2, 3.9, y, 9)
		box("Glow", 0, 1.02, -1.0, 0.8, 0.24, 0.8, sky, 9, 45)
		pair("Glow", 1.45, 0.25, 1.7, 0.6, 0.4, 1.6, sky, 0, 24)
		tube(4, 1.25, 0.7, function(t)
			return 0, 2.35 - math.sin(t * 1.6) * 1.15, 0.05 + t * t * 1.5
		end, steel, { alt = "#90A4AE" })
		fluke(1.2, 2.0, 1.0, "#90A4AE", y)
		-- armor
		box("Fin", 0, 2.45, 0.02, 1.45, 0.3, 1.15, y)
		box("Body", 0, 3.05, 0.02, 1.4, 1.1, 1.0, steel)
		box("Glow", 0, 3.15, -0.52, 0.42, 0.42, 0.12, sky, 0, 0, 45)
		pair("Fin", 0.95, 3.4, 0.02, 0.7, 0.5, 0.85, y)
		chunk(0, 4.5, -0.1, 2.1, 1.6, 1.7, skin)
		face(0.54, 4.42, -0.97, { eye = 0.46, mouth = "#D9705F" })
		-- hair and winged helmet
		box("Fin", 0, 4.0, 0.75, 2.0, 2.4, 0.46, y)
		pair("Fin", 1.02, 3.75, -0.5, 0.4, 1.7, 0.5, y)
		pair("Fin", 1.02, 2.85, -0.55, 0.46, 0.28, 0.54, blue)
		box("Fin", 0, 5.2, -0.05, 2.2, 0.5, 1.86, "#90A4AE")
		box("Fin", 0, 5.55, -0.03, 1.6, 0.4, 1.35, steel)
		box("Fin", 0, 5.05, -0.98, 0.38, 0.66, 0.14, y)
		for i, a in { 62, 38 } do
			local u, v = math.cos(math.rad(a)), math.sin(math.rad(a))
			pair("Fin", 1.1 + u * 0.75, 5.15 + v * 0.75, 0.05 + i * 0.12, 1.6 - i * 0.2, 0.46, 0.26, WHITE, 0, 0, a)
		end
		-- spear with a banner in the wind
		pair("Body", 1.3, 3.1, -0.4, 0.44, 0.46, 1.1, skin, -14)
		box("Fin", 1.35, 3.6, -0.95, 0.18, 4.8, 0.18, "#8A5A34")
		box("Glow", 1.35, 6.2, -0.95, 0.5, 0.5, 0.2, sky, 0, 0, 45)
		box("Glow", 1.35, 6.5, -0.95, 0.24, 0.6, 0.18, sky)
		for i = 0, 2 do
			box(
				"Fin",
				1.75 + i * 0.62,
				5.25 - i * 0.04,
				-0.9 + i * 0.1,
				0.68,
				1.15 - i * 0.24,
				0.14,
				if i == 1 then y else blue,
				0,
				if i % 2 == 0 then 12 else -12
			)
		end
	end

	function MODELS.Fenrir()
		local b, m, l, c, d = "#3B4B55", "#4C606C", "#78909C", "#40C4FF", "#212B30"
		chunk(0, 2.05, 1.25, 2.0, 1.8, 2.6, b)
		chunk(0, 2.6, -0.15, 3.0, 2.8, 1.5, m)
		box("Body", 0, 1.5, -0.85, 1.7, 1.3, 0.54, l)
		pair("Body", 1.08, 0.95, -0.35, 0.9, 1.7, 0.95, b)
		pair("Body", 1.05, 0.26, -0.6, 1.0, 0.5, 1.2, d)
		pair("Body", 0.8, 0.95, 2.0, 0.8, 1.5, 0.95, b, -10)
		pair("Body", 0.8, 0.24, 1.8, 0.88, 0.46, 1.05, d)
		-- mane of ice
		for i, a in { -64, -32, 0, 32, 64 } do
			local r = math.rad(a)
			crystal(
				-math.sin(r) * 1.2,
				2.75 + math.cos(r) * 1.2,
				0.0,
				1.2,
				if i % 2 == 0 then l else c,
				"#D6F4FF",
				26,
				a
			)
		end
		crystal(0, 2.8, 1.35, 0.8, l, "#D6F4FF", 36)
		-- carries the sword that once held its jaws open
		chunk(0, 3.75, -1.5, 2.4, 1.6, 1.8, b)
		box("Body", 0, 3.4, -2.8, 1.5, 0.7, 1.1, l)
		box("Eye", 0, 3.62, -3.34, 0.6, 0.36, 0.24, INK)
		box("Body", 0, 2.3, -2.5, 1.4, 0.4, 1.4, l, -6)
		box("Eye", 0, 2.75, -2.3, 1.2, 0.7, 1.0, "#E05263")
		pair("Eye", 0.6, 2.92, -3.28, 0.26, 0.46, 0.22, WHITE)
		pair("Eye", 0.3, 2.6, -3.2, 0.2, 0.34, 0.2, WHITE)
		box("Glow", 1.0, 2.78, -2.95, 3.2, 0.5, 0.2, "#D6F4FF")
		box("Glow", 2.75, 2.78, -2.95, 0.38, 0.38, 0.18, "#D6F4FF", 0, 0, 45)
		box("Glow", 1.1, 2.78, -2.95, 2.6, 0.16, 0.26, c)
		box("Fin", -0.95, 2.78, -2.95, 0.3, 1.3, 0.4, GOLD)
		box("Fin", -1.5, 2.78, -2.95, 0.9, 0.3, 0.3, "#8A5A34")
		box("Fin", -2.05, 2.78, -2.95, 0.42, 0.42, 0.42, GOLD, 0, 0, 45)
		face(0.7, 4.12, -2.41, { eye = 0.44, color = c, cheek = false, brow = d })
		pair("Body", 0.85, 4.95, -1.2, 0.7, 1.0, 0.44, b, 0, 0, -10)
		pair("Fin", 0.86, 4.9, -1.44, 0.36, 0.62, 0.1, c, 0, 0, -10)
		-- shackles, one chain still on
		pair("Fin", 1.05, 0.72, -0.36, 1.02, 0.3, 1.08, "#B8C6CE")
		for i = 0, 2 do
			box(
				"Fin",
				1.62 + i * 0.34,
				0.62 - i * 0.2,
				-0.45,
				0.4,
				0.26,
				if i == 1 then 0.4 else 0.2,
				"#8C9BA4",
				0,
				0,
				-24
			)
		end
		box("Body", 0, 2.6, 2.75, 0.85, 0.85, 1.1, b, -30)
		box("Body", 0, 3.35, 3.35, 1.15, 1.15, 1.2, m, -45)
		box("Glow", 0, 4.05, 3.9, 0.7, 0.7, 0.7, c, -45)
	end

	function MODELS.StormRoc()
		local b, l, d, y, wood = "#4E6470", "#90A4AE", "#1565C0", "#FFEB3B", "#8A5A34"
		-- carries off a longship
		box("Fin", 0, 0.5, 0.2, 1.3, 0.8, 3.2, wood)
		box("Fin", 0, 0.92, 0.2, 1.5, 0.22, 3.3, "#6E4325")
		box("Fin", 0, 1.15, -1.7, 0.42, 1.5, 0.5, wood, -16)
		box("Fin", 0, 1.9, -2.0, 0.5, 0.46, 0.8, "#6E4325")
		pair("Eye", 0.26, 1.95, -2.1, 0.08, 0.18, 0.18, y)
		box("Fin", 0, 1.1, 2.05, 0.42, 1.4, 0.5, wood, 16)
		for i = -1, 1 do
			pair("Fin", 0.76, 0.78, 0.2 + i * 0.85, 0.16, 0.56, 0.56, if i == 0 then y else "#E05263", 45)
		end
		pair("Fin", 0.55, 1.45, 0.4, 0.34, 0.9, 0.4, y)
		pair("Fin", 0.62, 1.02, 0.2, 0.56, 0.3, 1.1, y)
		chunk(0, 2.65, 0.6, 2.2, 1.9, 2.5, b)
		box("Body", 0, 2.55, -0.55, 1.6, 1.4, 0.5, l)
		chunk(0, 4.2, -0.8, 2.3, 1.8, 1.9, b)
		box("Body", 0, 3.45, -0.55, 1.9, 0.5, 1.6, WHITE)
		face(0.68, 4.45, -1.77, { eye = 0.48, cheek = false, brow = y })
		box("Eye", 0, 4.1, -2.15, 0.9, 0.7, 0.9, y)
		box("Eye", 0, 3.9, -2.7, 0.62, 0.7, 0.44, "#F9A825")
		for i = 0, 2 do
			box("Fin", 0, 5.3 - i * 0.2, -0.95 + i * 0.55, 0.36, 1.05, 0.5, if i == 1 then y else d, 38)
		end
		-- wings with a bolt across the feathers
		featherWings(0.8, 2.85, 0.5, 1.6, b, d, { 58, 36, 14 })
		pair("Glow", 2.25, 4.7, 0.42, 0.3, 1.0, 0.2, y, 0, 0, -30)
		pair("Glow", 2.3, 4.15, 0.4, 0.95, 0.26, 0.2, y, 0, 0, 16)
		pair("Glow", 2.35, 3.55, 0.42, 0.3, 1.0, 0.2, y, 0, 0, -30)
		for i = -1, 1 do
			box("Fin", i * 0.62, 2.7, 2.35, 0.62, 0.26, 1.7, if i == 0 then l else d, -14, i * 20)
		end
	end

	function MODELS.Jormungandr()
		local g, l, c = "#1F7A2A", "#9CCC65", "#40C4FF"
		-- holds the whole world, clouds and all, and bites its own tail
		chunk(0, 2.6, 0.2, 3.4, 3.5, 3.4, "#1E88E5")
		box("Body", 0, 4.3, 0.2, 1.5, 0.3, 1.5, WHITE)
		box("Body", -0.65, 3.2, -1.5, 1.2, 0.8, 0.24, l)
		box("Body", 0.75, 2.4, -1.5, 0.9, 1.0, 0.24, l)
		pair("Body", 1.72, 3.1, 0.4, 0.2, 0.9, 1.3, l)
		pair("Fin", 1.9, 3.75, -0.5, 0.5, 0.34, 1.2, WHITE)
		tube(14, 1.0, 1.25, function(t)
			local a = math.pi * (0.5 + t * 2)
			return math.cos(a) * 2.3, 0.75 + t * 2.5, 0.2 + math.sin(a) * 2.3
		end, g, { alt = "#2E9A3C", crest = c, crestName = "Glow", crestH = 0.6, every = 3 })
		box("Body", 0, 4.15, 2.1, 1.4, 1.8, 1.2, g, -16)
		box("Body", 0, 5.1, 1.35, 1.45, 1.2, 1.5, g)
		-- head
		chunk(0, 5.5, 0.05, 2.7, 1.8, 2.3, g)
		box("Body", 0, 5.1, -1.35, 1.8, 0.8, 1.0, l)
		pair("Eye", 0.42, 5.3, -1.86, 0.22, 0.2, 0.08, INK)
		pair("Eye", 0.72, 4.55, -1.6, 0.28, 0.6, 0.28, WHITE)
		face(0.78, 5.85, -1.12, { eye = 0.54, cheek = false, brow = "#FFD54F" })
		-- the end of the tail between its teeth
		box("Body", 0, 4.5, -1.75, 2.6, 0.5, 0.5, "#2E9A3C", 0, 0, -10)
		box("Fin", -1.6, 4.85, -1.75, 0.9, 1.0, 0.28, c, 0, 0, 35)
		pair("Fin", 0.9, 6.65, 0.5, 0.42, 1.2, 0.46, "#FFD54F", 34, 0, -16)
		pair("Fin", 1.75, 5.5, 0.5, 0.95, 1.5, 0.28, l, 0, -30, 14)
		pair("Glow", 2.15, 5.65, 0.76, 0.3, 1.2, 0.3, c, 0, -30, 14)
	end

	-- 15 Starfall Rift
	function MODELS.StarBunny()
		local b, y, pink, suit = "#D9A7E6", "#FFE27A", "#FFB3DA", "#F4F0FF"
		-- lifts off to put a fallen star back
		chunk(0, 1.85, 0.25, 2.1, 1.9, 1.8, suit)
		box("Fin", 0, 1.4, 0.25, 2.16, 0.26, 1.86, "#B388E8")
		pair("Body", 0.6, 0.72, -0.2, 0.7, 0.6, 0.9, suit, -10)
		pair("Body", 0.6, 0.5, -0.75, 0.8, 0.8, 0.42, b, -14)
		pair("Eye", 0.6, 0.5, -0.98, 0.42, 0.42, 0.1, pink, -14)
		box("Fin", 0, 2.8, 0.0, 2.3, 0.34, 1.9, "#B388E8")
		chunk(0, 3.8, -0.2, 2.6, 1.9, 2.1, b)
		box("Body", 0, 3.35, -1.28, 1.05, 0.6, 0.3, WHITE)
		box("Eye", 0, 3.56, -1.46, 0.36, 0.26, 0.14, "#FF7BAC")
		box("Eye", 0, 3.0, -1.32, 0.4, 0.3, 0.2, WHITE)
		face(0.72, 3.95, -1.27, { eye = 0.56 })
		-- pilot goggles on the brow
		pair("Fin", 0.55, 4.8, -1.0, 0.85, 0.6, 0.4, "#8A6BD1", -20)
		pair("Glow", 0.55, 4.86, -1.2, 0.56, 0.36, 0.14, "#8CF3FF", -20)
		-- ears in the wind
		pair("Body", 0.65, 5.35, 0.05, 0.66, 1.4, 0.44, b, 14, 0, -12)
		pair("Fin", 0.66, 5.4, -0.18, 0.34, 1.0, 0.1, pink, 14, 0, -12)
		pair("Body", 0.88, 6.1, 0.55, 0.62, 0.46, 1.1, b, 10, 0, -12)
		-- jet pack
		pair("Fin", 1.25, 2.35, 1.0, 0.8, 1.7, 0.8, "#8A6BD1")
		pair("Fin", 1.25, 3.35, 1.0, 0.5, 0.5, 0.5, "#FF7BAC")
		pair("Fin", 1.25, 1.42, 1.0, 0.95, 0.24, 0.95, "#B388E8")
		pair("Glow", 1.25, 0.95, 1.0, 0.62, 0.8, 0.62, y)
		pair("Glow", 1.25, 0.35, 1.0, 0.36, 0.6, 0.36, "#FFF7D6")
		-- the star
		star(0, 2.05, -1.35, 1.25, "#FFD23F")
		pair("Body", 1.0, 2.05, -0.95, 0.5, 0.5, 1.1, suit, 0, 24)
		tail(1.5, 1.4, 0.8, WHITE, y, WHITE)
	end

	function MODELS.CometKoi()
		local b, y, c, fire = "#5E9BFF", "#FFD54F", "#B9E6FF", "#FF9F43"
		chunk(0, 1.95, -1.0, 2.6, 2.4, 2.5, b)
		box("Body", 0, 0.92, -1.0, 1.8, 0.5, 2.1, WHITE)
		box("Body", 0.6, 3.0, -0.6, 1.0, 0.5, 1.0, WHITE)
		pair("Body", 1.26, 1.75, -0.45, 0.2, 1.0, 0.9, WHITE)
		face(0.7, 2.1, -2.27, { eye = 0.52, mouth = "#2C4B9E" })
		star(0, 3.25, -2.15, 0.95, y)
		pair("Fin", 1.25, 1.35, -2.25, 0.9, 0.18, 0.2, y, 0, 18, 16)
		pair("Fin", 1.72, 1.55, -2.15, 0.2, 0.6, 0.22, y)
		sideFins(1.25, 1.0, -0.8, 1.6, WHITE, y)
		-- the comet: a blaze that climbs away behind it
		for i, q in { { 2.1, 0.6, 1.9 }, { 2.75, 1.6, 1.55 }, { 3.6, 2.45, 1.15 }, { 4.55, 3.1, 0.75 } } do
			local a = -14 - i * 11
			box("Glow", 0, q[1], q[2], q[3], q[3], 1.5, if i % 2 == 0 then "#FFE27A" else y, a)
			pair(
				"Fin",
				q[3] * 0.62 + 0.1,
				q[1] - 0.3,
				q[2] + 0.1,
				q[3] * 0.4,
				q[3] * 0.5,
				1.5,
				if i % 2 == 0 then c else "#8FC1FF",
				a,
				10
			)
			pair("Glow", q[3] * 0.38, q[1] + q[3] * 0.55, q[2] + 0.1, q[3] * 0.34, q[3] * 0.34, 1.3, fire, a - 6, 8)
		end
		box("Glow", 0, 5.35, 3.45, 0.5, 0.9, 0.5, "#FFF3B0", 20)
		pair("Glow", 1.55, 3.4, 1.7, 0.4, 0.4, 0.4, "#FFF3B0", 45, 0, 45)
		pair("Glow", 1.15, 4.6, 2.5, 0.3, 0.3, 0.3, "#FFF3B0", 45, 0, 45)
		pair("Glow", 1.34, 2.55, -1.2, 0.1, 0.28, 0.28, y, 45)
	end

	function MODELS.NebulaJelly()
		local m, c, d = "#D633F0", "#00E5FF", "#6A1FC2"
		-- a whole solar system hangs from its arms
		chunk(0, 4.75, 0, 3.7, 2.2, 3.5, m)
		box("Body", 0, 6.0, 0, 2.3, 0.5, 2.2, "#F07BFF")
		star(0, 6.75, 0, 0.9, "#FFF3B0")
		box("Fin", 0, 3.75, 0, 3.3, 0.4, 3.1, d)
		for _, x in { 0.55, 1.45 } do
			pair("Glow", x, 3.6, -1.5, 0.5, 0.5, 0.3, c)
		end
		for _, z in { -0.6, 0.3, 1.2 } do
			pair("Glow", 1.72, 3.6, z, 0.3, 0.5, 0.5, c)
		end
		face(0.8, 4.75, -1.77, { eye = 0.58, mouth = "#5B0F70" })
		-- a swirl of stars on each side
		pair("Glow", 1.87, 5.0, -0.1, 0.1, 0.36, 1.3, "#FFD6FF", 24)
		pair("Glow", 1.88, 5.0, -0.1, 0.1, 1.0, 0.3, c, 24)
		-- the sun in the middle, planets around it
		box("Fin", 0, 3.1, 0, 0.6, 1.0, 0.6, "#F07BFF")
		box("Glow", 0, 2.05, 0, 1.3, 1.3, 1.3, "#FFD23F", 0, 45)
		box("Glow", 0, 2.05, 0, 0.95, 1.65, 0.95, "#FFE88A")
		for _, p in
			{
				{ -1.45, 1.75, -1.2, 0.95, "#FF8A5C", "#FFC09A" },
				{ 1.4, 1.1, -1.3, 1.1, "#3DA5FF", "#6BF7A0" },
				{ 1.6, 1.9, 1.1, 0.8, "#FF7BE5", "#FFD6FF" },
				{ -1.5, 0.85, 1.0, 1.0, "#8C6BFF", "#C9B2FF" },
			} :: { { any } }
		do
			local x, y, z, s = p[1], p[2], p[3], p[4]
			box("Fin", x, (y + 3.7) / 2, z, 0.26, 3.7 - y, 0.26, d)
			box("Fin", x, y, z, s, s * 0.76, s, p[5])
			box("Fin", x, y, z, s * 0.78, s, s * 0.78, p[5])
			box("Fin", x, y + s * 0.1, z, s * 1.04, s * 0.2, s * 1.04, p[6])
		end
		box("Glow", -1.45, 1.75, -1.2, 1.7, 0.12, 0.5, "#FFF3B0", 0, 0, 20)
		box("Glow", -1.45, 1.75, -1.2, 0.5, 0.12, 1.7, "#FFF3B0", 0, 0, 20)
	end

	function MODELS.LunarOwl()
		local b, y, f, night = "#CFD8DC", "#FFF2A0", "#5C6BC0", "#36439A"
		-- bedtime on the crescent moon
		for i = -4, 4 do
			local a = math.rad(i * 24)
			local thick = 1.35 - math.abs(i) * 0.2
			box(
				"Glow",
				math.sin(a) * 2.35,
				2.9 - math.cos(a) * 2.2,
				0.3,
				1.15,
				thick,
				1.2 - math.abs(i) * 0.12,
				if i % 2 == 0 then y else "#FFF7C9",
				0,
				0,
				i * 24
			)
		end
		box("Fin", 0.8, 0.8, -0.35, 0.46, 0.42, 0.12, "#E8D27A")
		box("Fin", -0.45, 0.6, -0.36, 0.34, 0.32, 0.12, "#E8D27A")
		-- stars on strings
		for i, q in { { 2.45, 2.0 }, { -2.45, 2.4 } } do
			box("Fin", q[1], q[2] + 0.75, 0.2, 0.1, 1.5, 0.1, "#8EA0E8")
			box("Glow", q[1], q[2] - 0.2, 0.2, 0.5, 0.5, 0.26, if i == 1 then "#FFD23F" else "#8CF3FF", 0, 0, 45)
			box("Glow", q[1], q[2] - 0.2, 0.2, 0.5, 0.5, 0.3, if i == 1 then "#FFD23F" else "#8CF3FF")
		end
		chunk(0, 2.25, 0.2, 2.0, 2.0, 1.7, b)
		box("Body", 0, 2.15, -0.66, 1.4, 1.5, 0.26, WHITE)
		for i = 0, 2 do
			box("Fin", (i - 1) * 0.42, 2.35 - (i % 2) * 0.42, -0.82, 0.26, 0.26, 0.08, f, 0, 0, 45)
		end
		pair("Fin", 1.15, 2.3, 0.25, 0.34, 1.7, 1.3, f, 0, 0, 10)
		pair("Fin", 1.35, 1.45, 0.35, 0.36, 0.7, 0.9, "#7F8CDB", 0, 0, 10)
		pair("Fin", 0.45, 1.25, -0.75, 0.5, 0.26, 0.65, GOLD)
		-- head, heavy eyes
		chunk(0, 4.0, -0.05, 2.5, 1.8, 1.9, b)
		pair("Body", 0.62, 4.0, -0.98, 1.15, 1.3, 0.2, WHITE)
		face(0.6, 4.0, -1.13, { eye = 0.56, color = night })
		pair("Fin", 0.6, 4.48, -1.16, 0.95, 0.34, 0.3, f, 0, 0, -10)
		box("Eye", 0, 3.65, -1.2, 0.36, 0.5, 0.4, GOLD)
		-- nightcap
		box("Fin", 0, 4.92, 0.0, 2.2, 0.36, 1.9, WHITE)
		box("Fin", -0.05, 5.3, 0.1, 1.8, 0.6, 1.5, f)
		box("Fin", -0.35, 5.75, 0.2, 1.3, 0.55, 1.1, night, 0, 0, 16)
		box("Fin", -1.05, 5.85, 0.2, 1.0, 0.5, 0.8, f, 0, 0, 30)
		box("Fin", -1.55, 5.35, 0.15, 0.46, 0.9, 0.5, night, 0, 0, -10)
		star(-1.6, 4.75, 0.1, 0.65, "#FFD23F")
		tail(1.5, 1.3, 0.8, f, "#7F8CDB", b)
	end

	function MODELS.Qilin()
		local g, o, c, fire = "#FFD54F", "#E64A19", "#4DD0E1", "#FF9E40"
		local hy, hz, fz = quad({
			body = g,
			belly = "#FFF3C4",
			hoof = c,
			muzzle = "#FFF3C4",
			fin = o,
			tip = fire,
			w = 1.9,
			h = 1.6,
			l = 2.7,
			leg = 1.05,
			neck = 0.45,
			head = 1.95,
		})
		face(0.6, hy + 0.28, fz, { eye = 0.48, brow = o })
		box("Eye", 0, hy - 0.2, fz - 0.4, 0.5, 0.26, 0.16, o)
		-- jade antlers carry two lanterns
		antlers(0.5, hy + 0.8, hz + 0.1, 1.05, c, true)
		pair("Fin", 1.55, hy + 2.2, hz + 0.1, 0.8, 0.2, 0.2, c)
		pair("Fin", 1.85, hy + 1.85, hz + 0.1, 0.12, 0.7, 0.12, o)
		pair("Fin", 1.85, hy + 1.5, hz + 0.1, 0.62, 0.18, 0.62, o)
		pair("Glow", 1.85, hy + 1.1, hz + 0.1, 0.78, 0.66, 0.78, "#FF7A45")
		pair("Fin", 1.85, hy + 0.7, hz + 0.1, 0.5, 0.2, 0.5, g)
		-- mane of fire
		for i, q in { { 0.75, 0.85 }, { 0.05, 1.05 }, { -0.7, 1.25 } } do
			box("Fin", 0, hy + q[1], hz + q[2], 1.5 - i * 0.12, 0.85, 0.8, if i % 2 == 0 then fire else o, 32)
			box("Glow", 0, hy + q[1] + 0.42, hz + q[2] + 0.5, 0.8, 0.6, 0.6, "#FFE27A", 32)
		end
		pair("Fin", 1.05, hy - 0.35, hz + 0.4, 0.34, 1.2, 0.8, o, 14, 0, 10)
		-- golden scales
		for i = 0, 2 do
			pair("Fin", 0.96, 2.1 - (i % 2) * 0.45, 0.1 + i * 0.45, 0.12, 0.4, 0.4, "#FFB300", 45)
		end
		box("Glow", 0, 2.75, 1.85, 0.5, 1.1, 0.7, "#FFE27A", 24)
	end

	function MODELS.StarPegasus()
		local b, m, y, line = "#FFFFFF", "#B388FF", "#FFE27A", "#D9C6FF"
		chunk(0, 2.5, 0.5, 1.9, 1.7, 2.8, b)
		box("Body", 0, 3.4, -0.8, 1.1, 1.7, 1.1, b, -20)
		chunk(0, 4.5, -1.35, 1.9, 1.6, 1.7, b)
		box("Body", 0, 4.1, -2.4, 1.2, 0.85, 0.75, "#EDE7FF")
		pair("Eye", 0.32, 4.2, -2.8, 0.18, 0.22, 0.08, INK)
		face(0.62, 4.7, -2.22, { eye = 0.46 })
		pair("Body", 0.6, 5.5, -1.05, 0.38, 0.65, 0.32, b, 0, 0, -10)
		box("Glow", 0, 5.55, -1.95, 0.36, 0.9, 0.36, y, -20)
		for i, q in { { 5.4, -1.1 }, { 4.95, -0.35 }, { 4.2, 0.0 } } do
			box("Fin", 0, q[1], q[2], 0.56, 0.95, 0.85, if i % 2 == 0 then "#8C5CF0" else m, 28)
		end
		-- gallops across the sky
		pair("Body", 0.62, 1.95, -1.05, 0.54, 0.56, 1.3, b, 14)
		pair("Fin", 0.62, 1.65, -1.65, 0.6, 0.62, 0.56, y)
		pair("Body", 0.6, 1.4, 1.75, 0.54, 1.4, 0.58, b, -34)
		pair("Fin", 0.6, 0.72, 2.2, 0.6, 0.56, 0.6, y, -34)
		-- its wings are a constellation: stars joined by lines
		local stars = { { 0.9, 3.0 }, { 1.9, 4.5 }, { 3.0, 5.6 }, { 3.7, 4.3 }, { 3.0, 3.1 }, { 2.0, 2.4 } }
		local function join(p: { number }, q: { number })
			local dx, dy = q[1] - p[1], q[2] - p[2]
			pair(
				"Glow",
				(p[1] + q[1]) / 2,
				(p[2] + q[2]) / 2,
				0.45,
				math.sqrt(dx * dx + dy * dy),
				0.16,
				0.16,
				line,
				0,
				0,
				math.deg(math.atan2(dy, dx))
			)
		end
		for i, p in stars do
			join(p, stars[i % #stars + 1])
			if i > 1 then
				pair("Glow", p[1], p[2], 0.42, 0.46, 0.46, 0.3, y, 0, 0, 45)
			end
		end
		join(stars[2], stars[5])
		pair("Fin", 1.85, 3.55, 0.62, 1.9, 1.0, 0.14, m, 0, 0, 40)
		pair("Fin", 2.85, 4.3, 0.64, 1.0, 1.4, 0.14, "#8C5CF0", 0, 0, 14)
		tail(2.8, 2.1, 1.1, m, y, m)
	end

	function MODELS.GalaxyWhale()
		local b, p, m, c = "#232E9C", "#7E57C2", "#E040FB", "#00E5FF"
		-- a planet of a whale, rings included
		chunk(0, 2.0, -0.4, 3.6, 3.1, 4.0, b)
		box("Body", 0, 0.55, -0.6, 2.7, 0.6, 3.3, p)
		for i = -2, 2 do
			box("Body", i * 0.54, 0.75, -2.3, 0.3, 0.62, 0.24, "#A98AE0")
		end
		face(1.1, 2.2, -2.42, { eye = 0.6, mouth = "#A98AE0" })
		ring(2.3, 0.75, 2.6, 12, 0.72, m, -16)
		ring(2.3, 0.75, 3.15, 12, 0.36, c, -16)
		box("Fin", 2.75, 2.35, -0.95, 0.8, 0.8, 0.8, "#FFE27A", 20, 30)
		-- blows stars
		box("Glow", 0, 3.85, -0.8, 0.42, 1.1, 0.42, c)
		pair("Glow", 0.48, 4.45, -0.8, 0.9, 0.3, 0.36, c, 0, 0, 34)
		star(0, 5.1, -0.8, 1.1, "#FFF7D6")
		pair("Glow", 1.1, 4.45, -0.8, 0.32, 0.32, 0.32, "#FFB8FF", 0, 0, 45)
		for i, q in { { 3.0, -1.4 }, { 2.9, 0.4 } } do
			pair("Glow", 1.82, q[1], q[2], 0.12, 0.3, 0.3, if i % 2 == 0 then WHITE else c, 45)
		end
		sideFins(1.6, 0.9, -1.0, 1.6, b, m)
		box("Body", 0, 2.35, 1.9, 2.1, 1.8, 1.3, b, -10)
		box("Body", 0, 2.9, 2.85, 1.3, 1.1, 1.2, b, -24)
		fluke(3.45, 3.6, 1.6, b, m)
	end

	function MODELS.Ryujin()
		local w, y, m, pearl = "#FFFFFF", "#FFC93C", "#E040FB", "#8CF3FF"
		-- the dragon king closes a ring around the pearl of the tides
		local function at(deg: number, r: number): (number, number)
			local a = math.rad(deg)
			return math.cos(a) * r, 2.85 + math.sin(a) * r
		end
		tube(14, 1.15, 0.6, function(t)
			local x, h = at(95 + t * 290, 1.95 + t * 0.35)
			return x, h, 0.1 + t * 0.9
		end, w, { alt = "#E3B8F5" })
		for i = 0, 6 do
			local deg = 130 + i * 36
			local x, h = at(deg, 2.65 + i * 0.03)
			box("Glow", x, h, 0.25 + i * 0.12, 0.6, 0.5, 0.26, m, 0, 0, deg + 14)
		end
		for _, a in { -34, 0, 34 } do
			local r = math.rad(a)
			box(
				"Fin",
				2.35 - math.sin(r) * 0.8,
				4.0 + math.cos(r) * 0.65,
				1.0,
				0.42,
				1.3,
				0.28,
				if a == 0 then y else m,
				0,
				0,
				a
			)
		end
		box("Glow", 0, 2.45, -0.9, 1.6, 1.6, 1.6, pearl, 0, 20)
		box("Glow", 0, 2.45, -0.9, 1.25, 2.0, 1.25, "#D6FCFF", 0, 20)
		pair("Body", 1.35, 2.75, -0.45, 0.46, 0.46, 1.2, w, 0, -20)
		pair("Fin", 1.02, 2.75, -1.15, 0.46, 0.7, 0.46, y)
		-- head
		chunk(0, 5.0, -0.75, 2.5, 1.8, 2.0, w)
		box("Body", 0, 4.5, -1.95, 1.6, 0.75, 0.9, "#FFE9A8")
		box("Eye", 0, 4.82, -2.32, 0.8, 0.3, 0.26, PINK)
		pair("Eye", 0.55, 4.06, -2.1, 0.24, 0.36, 0.24, WHITE)
		face(0.76, 5.2, -1.77, { eye = 0.5, brow = y })
		antlers(0.55, 5.7, -0.6, 0.95, y)
		pair("Fin", 1.3, 4.4, -2.2, 1.1, 0.2, 0.22, y, 0, 18, 18)
		pair("Fin", 1.86, 4.15, -2.0, 0.22, 1.1, 0.24, y, 0, 0, 12)
		pair("Fin", 1.35, 5.05, 0.0, 0.7, 1.3, 0.5, m, 0, -24, -14)
		box("Fin", 0, 5.6, 0.3, 1.3, 1.2, 0.6, "#B026D6", 24)
		box("Glow", 0, 5.8, -1.45, 0.4, 0.4, 0.3, pearl, 0, 0, 45)
	end

	-- 16 The Dreaming Void
	function MODELS.Eyefish()
		local b, f, d = "#4527A0", "#7E57C2", "#2A1470"
		chunk(0, 2.4, 0.2, 3.3, 3.2, 2.9, b)
		box("Body", 0, 0.85, 0.1, 2.2, 0.46, 2.0, "#D8CBFF")
		-- the one that never blinks, wide awake
		box("Fin", 0, 2.75, -1.32, 2.86, 2.3, 0.2, d)
		monsterEye(0, 2.75, -1.42, 2.15, LIME)
		box("Eye", 0.42, 2.3, -1.63, 0.26, 0.26, 0.2, WHITE)
		box("Fin", 0, 3.98, -1.45, 2.9, 0.44, 0.6, f)
		box("Fin", 0, 1.6, -1.45, 2.5, 0.3, 0.5, f)
		for i = -2, 2 do
			box("Glow", i * 0.62, 4.45 - math.abs(i) * 0.1, -1.6, 0.24, 0.8, 0.26, LIME, -24, 0, -i * 14)
		end
		-- grin
		box("Eye", 0, 1.05, -1.3, 1.6, 0.42, 0.16, INK)
		for i = -1, 1 do
			box("Eye", i * 0.46, 1.1, -1.38, 0.3, 0.28, 0.12, WHITE)
		end
		pair("Eye", 1.2, 1.25, -1.3, 0.44, 0.26, 0.12, PINK)
		-- hands up, an eye in each palm
		pair("Fin", 1.95, 2.2, -0.2, 1.0, 0.5, 0.5, b, 0, 0, 38)
		pair("Fin", 2.6, 3.2, -0.3, 1.3, 1.3, 0.4, f, 0, 0, -8)
		for i = -1, 1 do
			pair(
				"Fin",
				2.72 + i * 0.44,
				4.15 - math.abs(i) * 0.12,
				-0.3,
				0.34,
				0.9,
				0.36,
				if i == 0 then f else "#9575D6",
				0,
				0,
				-8 - i * 10
			)
		end
		pair("Eye", 2.6, 3.2, -0.53, 0.8, 0.8, 0.12, WHITE)
		pair("Glow", 2.6, 3.2, -0.59, 0.48, 0.48, 0.12, LIME)
		pair("Eye", 2.6, 3.2, -0.65, 0.18, 0.38, 0.1, INK)
		for i = 0, 2 do
			box("Fin", 0, 4.2 - i * 0.35, 0.1 + i * 0.62, 0.32, 0.9, 0.6, f, 26)
		end
		tail(2.3, 1.9, 1.45, f, LIME, b)
	end

	function MODELS.VoidPiglet()
		local b, d, v = "#6A22B8", "#2A0A52", "#C46BFF"
		chunk(0, 1.75, 0.7, 2.3, 1.9, 2.5, b)
		box("Body", 0, 0.9, 0.7, 1.6, 0.36, 1.9, LIME)
		-- tentacles where a pig has trotters
		for _, z in { -0.1, 1.45 } do
			pair("Fin", 0.8, 0.75, z, 0.6, 1.0, 0.6, b, 0, 0, 14)
			pair("Fin", 1.12, 0.24, z - 0.05, 0.9, 0.42, 0.56, d)
			pair("Glow", 1.62, 0.42, z - 0.05, 0.32, 0.6, 0.4, LIME)
		end
		chunk(0, 2.75, -1.0, 2.7, 2.1, 1.9, b)
		box("Eye", 0, 2.35, -2.1, 1.25, 0.85, 0.5, "#A8FF5A")
		pair("Eye", 0.3, 2.38, -2.37, 0.24, 0.42, 0.08, d)
		face(0.84, 2.98, -1.96, { eye = 0.5, color = LIME })
		pair("Eye", 0.84, 2.93, -2.04, 0.22, 0.42, 0.1, INK)
		pair("Body", 1.45, 3.4, -0.95, 1.0, 0.34, 0.85, d, 0, 0, -10)
		pair("Body", 1.88, 2.9, -1.0, 0.36, 0.9, 0.75, d, 0, 0, 8)
		-- eye stalks keep watch
		for i, q in { { 0, 4.95, -1.0 }, { -0.95, 4.5, -0.7 }, { 0.95, 4.5, -0.7 } } do
			local s = if i == 1 then 0.95 else 0.7
			box("Fin", q[1] * 0.8, (q[2] + 3.5) / 2, q[3] + 0.1, 0.28, q[2] - 3.4, 0.28, v, 0, 0, -q[1] * 14)
			box("Eye", q[1], q[2], q[3], s, s, s * 0.9, WHITE)
			box("Glow", q[1], q[2], q[3] - s * 0.45, s * 0.6, s * 0.66, 0.12, LIME)
			box("Eye", q[1], q[2], q[3] - s * 0.45 - 0.05, s * 0.24, s * 0.5, 0.12, INK)
		end
		-- a hole into the void on each flank
		pair("Glow", 1.16, 1.95, 0.8, 0.12, 1.0, 1.0, v, 45)
		pair("Fin", 1.2, 1.95, 0.8, 0.12, 0.66, 0.66, INK, 45)
		box("Body", 0, 2.0, 2.1, 0.5, 0.5, 0.7, b)
		tail(2.2, 2.6, 1.0, d, LIME, b)
	end

	function MODELS.FacelessEel()
		local b, g, f, v = "#24222C", "#B4B0BC", "#6A1FC2", "#C46BFF"
		-- rises from its coil like a cobra, a borrowed face on each side
		tube(12, 1.25, 0.5, function(t)
			if t < 0.4 then
				local u = t / 0.4
				return 0, 3.4 - u * 2.8, 0.0 + math.sin(u * 3.1) * 0.7
			end
			local a = (t - 0.4) / 0.6 * 5.6
			return math.sin(a) * 1.8, 0.5, 1.4 - math.cos(a) * 1.5
		end, b, { alt = "#35313F" })
		-- hood
		pair("Fin", 1.15, 3.7, 0.15, 1.5, 3.0, 0.4, b, 0, -14, 6)
		pair("Fin", 2.05, 3.85, 0.42, 0.8, 2.5, 0.36, f, 0, -14, 6)
		pair("Glow", 2.52, 3.95, 0.56, 0.26, 1.8, 0.38, v, 0, -14, 6)
		pair("Glow", 1.6, 3.75, 0.02, 0.85, 0.85, 0.24, v, 0, -14, 45)
		for i = 0, 2 do
			box("Fin", 0, 2.75 - i * 0.62, -0.78 + i * 0.28, 1.0, 0.36, 0.3, f, -24)
		end
		-- the blank mask
		chunk(0, 4.7, -0.55, 2.1, 2.1, 1.8, b)
		box("Eye", 0, 4.65, -1.5, 1.6, 1.8, 0.2, g)
		box("Eye", 0, 4.65, -1.48, 1.86, 1.4, 0.2, g)
		pair("Eye", 0.46, 4.85, -1.61, 0.5, 0.24, 0.06, "#8A8498")
		box("Glow", 0.16, 5.3, -1.62, 0.14, 0.5, 0.06, v, 0, 0, 24)
		box("Glow", 0.02, 4.95, -1.63, 0.14, 0.36, 0.06, v, 0, 0, -30)
		box("Glow", 0.12, 4.65, -1.62, 0.12, 0.36, 0.06, v, 0, 0, 24)
		box("Fin", 0, 5.95, -0.3, 0.34, 1.1, 1.3, f, 20)
		-- stolen faces: one laughs, one cries
		for _, sx in { -1, 1 } do
			local x, y, z = sx * 1.75, 1.75, -1.25
			box("Fin", sx * 1.1, 2.1, -0.75, 1.2, 0.26, 0.3, f, 0, sx * 40, -sx * 20)
			box("Eye", x, y, z, 1.1, 1.2, 0.22, if sx < 0 then WHITE else g)
			for _, e in { -1, 1 } do
				box("Eye", x + e * 0.27, y + 0.16, z - 0.12, 0.24, 0.34, 0.08, INK)
				box("Eye", x + e * 0.24, y - 0.32, z - 0.12, 0.34, 0.13, 0.08, INK, 0, 0, -sx * e * 26)
			end
		end
	end

	function MODELS.BrainJelly()
		local p, l, d = "#F48FB1", "#FFB3CF", "#C2185B"
		-- top of the class
		for _, sx in { -1, 1 } do
			chunk(sx * 0.95, 4.1, 0.1, 1.72, 2.1, 3.2, p)
			box("Fin", sx * 1.82, 4.6, -0.2, 0.22, 0.3, 1.9, l)
			box("Fin", sx * 1.82, 3.95, 0.35, 0.22, 0.3, 1.6, l)
			box("Fin", sx * 1.82, 4.28, 0.95, 0.24, 0.8, 0.3, l)
			box("Fin", sx * 0.95, 4.82, -1.42, 1.0, 0.28, 0.26, l)
		end
		box("Glow", 0, 4.05, 0.1, 0.26, 2.0, 2.9, LIME)
		face(0.85, 4.05, -1.54, { eye = 0.56 })
		box("Eye", 0, 3.5, -1.5, 0.6, 0.22, 0.2, "#880E4F")
		box("Body", 0, 2.95, 0.1, 2.7, 0.44, 2.4, d)
		-- scholar's cap
		box("Fin", 0, 5.3, 0.1, 2.2, 0.6, 2.1, "#4A1030")
		box("Fin", 0, 5.75, 0.1, 3.3, 0.26, 3.3, "#6B1745", 0, 45)
		box("Glow", 0, 5.95, 0.1, 0.4, 0.2, 0.4, LIME)
		box("Glow", 0.95, 5.95, -0.65, 2.3, 0.12, 0.16, LIME, 0, 38)
		box("Glow", 1.75, 5.4, -1.35, 0.18, 0.9, 0.18, LIME)
		box("Glow", 1.75, 4.9, -1.35, 0.4, 0.46, 0.4, LIME)
		-- arms
		for i = 0, 3 do
			local a = (i + 0.5) * math.pi / 2
			local x, z = math.cos(a), math.sin(a)
			box("Fin", x * 1.15, 2.2, 0.1 + z * 1.0, 0.44, 1.3, 0.44, d, 0, 0, x * 14)
			box("Fin", x * 1.5, 1.2, 0.1 + z * 1.25, 0.4, 1.1, 0.4, p, 0, 0, x * 18)
			box("Glow", x * 1.62, 0.45, 0.1 + z * 1.4, 0.46, 0.8, 0.46, LIME, 0, 0, -x * 18)
		end
		box("Body", 0, 2.1, 0.2, 0.9, 1.5, 0.9, p)
		box("Body", 0, 1.1, 0.25, 0.6, 0.9, 0.6, l)
		-- one takes notes
		box("Fin", -1.6, 2.5, -1.0, 1.0, 0.4, 0.4, d, 0, 30, -20)
		box("Fin", -2.05, 2.4, -1.5, 0.44, 1.9, 0.44, "#FFD23F", 0, 0, 18)
		box("Fin", -2.38, 3.42, -1.5, 0.46, 0.4, 0.46, PINK, 0, 0, 18)
		box("Fin", -1.7, 1.32, -1.5, 0.34, 0.34, 0.34, "#FFE6C4", 0, 0, 18)
		box("Eye", -1.62, 1.08, -1.5, 0.16, 0.24, 0.16, INK, 0, 0, 18)
	end

	function MODELS.VoidWatcher()
		local b, f, dark, g, v = "#26222E", "#6A1B9A", "#571585", LIME, "#C46BFF"
		-- a wheel of eyes turns behind the one that sees all
		for i = 0, 4 do
			local a = math.rad(-10 + i * 50)
			local x, y = math.cos(a) * 2.35, 3.85 + math.sin(a) * 2.35
			box("Eye", x, y, 0.75, 0.95, 0.95, 0.3, WHITE, 0, 0, 45)
			box("Glow", x, y, 0.62, 0.5, 0.5, 0.2, if i % 2 == 0 then g else v)
			box("Eye", x, y, 0.55, 0.18, 0.4, 0.2, INK)
			if i < 4 then
				local m = a + math.rad(25)
				box("Glow", math.cos(m) * 2.2, 3.85 + math.sin(m) * 2.2, 0.85, 0.24, 1.3, 0.24, v, 0, 0, math.deg(m))
			end
		end
		-- robe that ends in tentacles
		box("Body", 0, 2.75, 0.1, 1.9, 1.2, 1.48, b)
		box("Fin", 0, 1.95, 0.15, 2.3, 1.0, 1.7, f)
		box("Fin", 0, 1.2, 0.2, 2.8, 0.8, 2.1, dark)
		box("Glow", 0, 1.55, 0.18, 2.4, 0.16, 1.84, g)
		for i = -1, 1 do
			box("Fin", i * 1.0, 0.55, -0.55, 0.7, 0.9, 0.5, f, 14, 0, i * 12)
			box("Fin", i * 1.15, 0.2, -1.0, 0.56, 0.36, 0.8, v)
		end
		box("Glow", 0, 2.55, -0.66, 0.5, 0.5, 0.14, g, 0, 0, 45)
		-- hood
		chunk(0, 4.05, 0.0, 2.7, 2.1, 2.0, f)
		box("Fin", 0, 5.25, 0.2, 1.5, 0.7, 1.4, f, 14)
		box("Fin", 0, 5.8, 0.65, 0.85, 0.8, 0.9, dark, 30)
		box("Body", 0, 3.95, -0.96, 2.1, 1.7, 0.26, b)
		monsterEye(0, 4.0, -1.12, 1.55, g)
		pair("Eye", 0.84, 3.4, -1.11, 0.34, 0.2, 0.1, PINK)
		-- hands raise two green flames
		pair("Fin", 1.5, 2.55, -0.45, 0.8, 0.85, 1.3, dark, 20, 10)
		pair("Body", 1.5, 2.45, -1.2, 0.56, 0.5, 0.5, b)
		pair("Glow", 1.5, 3.0, -1.25, 0.6, 0.6, 0.6, g, 45, 0, 45)
	end

	function MODELS.ElderKraken()
		local b, l, d = "#5A1FA8", "#9B5DE0", "#220840"
		chunk(0, 4.3, 0.7, 2.7, 2.8, 2.4, b)
		box("Body", 0, 5.85, 1.0, 1.7, 0.8, 1.5, b, 14)
		pair("Fin", 1.6, 4.9, 0.95, 0.9, 1.4, 0.28, l, 0, -16, -18)
		chunk(0, 2.4, 0.1, 3.1, 2.0, 2.7, b)
		face(0.95, 2.85, -1.28, { eye = 0.58, color = LIME, cheek = false, brow = d })
		pair("Eye", 0.95, 2.78, -1.37, 0.22, 0.52, 0.1, INK)
		pair("Glow", 0.62, 3.95, -0.56, 0.34, 0.34, 0.12, LIME, 0, 0, 45)
		box("Glow", 0, 4.5, -0.56, 0.5, 0.5, 0.12, LIME, 0, 0, 45)
		-- maw
		box("Eye", 0, 1.8, -1.28, 1.7, 0.8, 0.2, d)
		for i = -1, 1 do
			box("Eye", i * 0.5, 2.04, -1.42, 0.28, 0.34, 0.14, WHITE)
		end
		pair("Eye", 0.26, 1.56, -1.42, 0.26, 0.3, 0.14, WHITE)
		-- arms on the sea floor
		for _, a in { 0, 45, 90, 135, 180 } do
			local r = math.rad(a)
			local x, z = math.cos(r), math.sin(r)
			box("Body", x * 1.75, 0.8, 0.2 + z * 1.5, 1.4, 0.66, 0.66, if a % 90 == 0 then b else "#6E30C4", 0, -a)
			box("Glow", x * 2.6, 0.6, 0.2 + z * 2.3, 0.6, 0.8, 0.5, LIME, 0, -a)
		end
		-- two arms lift a submarine over its head
		pair("Body", 1.95, 1.75, -0.7, 0.8, 1.5, 0.8, "#6E30C4", 0, 0, -26)
		pair("Body", 2.35, 3.3, -1.0, 0.7, 2.0, 0.7, b)
		pair("Body", 2.05, 4.75, -1.15, 0.62, 1.3, 0.62, "#6E30C4", 0, 0, 26)
		for i = 0, 1 do
			pair("Glow", 2.35, 2.8 + i * 0.75, -1.38, 0.36, 0.36, 0.12, LIME)
		end
		box("Fin", 0, 5.75, -1.15, 3.2, 1.0, 1.0, "#FFB03A")
		box("Fin", 0, 5.75, -1.15, 2.5, 1.2, 1.2, "#FFC95C")
		box("Fin", 0.3, 6.55, -1.15, 0.8, 0.6, 0.7, "#FFB03A")
		for i = -1, 1 do
			box("Glow", i * 0.72, 5.8, -1.76, 0.46, 0.46, 0.12, "#8CF3FF")
		end
		box("Fin", -1.75, 5.75, -1.15, 0.2, 1.3, 0.34, "#E05263")
	end

	function MODELS.Leviathan()
		local b, l, d, rock = "#1557B8", "#42A5F5", "#0B1430", "#7F9CC9"
		chunk(0, 1.85, 1.0, 3.0, 2.2, 3.6, b)
		box("Body", 0, 0.8, 0.9, 2.3, 0.5, 3.0, l)
		chunk(0, 2.6, -1.7, 3.1, 1.9, 2.2, b)
		-- jaws that swallow ships
		box("Body", 0, 2.35, -3.2, 2.2, 0.8, 1.3, b)
		box("Body", 0, 0.85, -2.7, 2.1, 0.5, 2.1, l, -8)
		box("Eye", 0, 1.5, -2.5, 1.8, 1.0, 1.4, "#7A1230")
		box("Glow", 0, 1.6, -3.0, 0.9, 0.5, 0.6, LIME)
		for i = 0, 1 do
			pair("Eye", 0.94, 1.85, -3.6 + i * 0.7, 0.26, 0.5, 0.28, WHITE)
			pair("Eye", 0.32 + i * 0.52, 1.35 - i * 0.05, -3.55 + i * 0.25, 0.26, 0.5, 0.26, WHITE)
		end
		pair("Eye", 0.55, 2.65, -3.86, 0.24, 0.18, 0.08, INK)
		face(1.05, 3.2, -2.81, { eye = 0.52, color = LIME, cheek = false, brow = d })
		pair("Eye", 1.05, 3.15, -2.9, 0.2, 0.44, 0.1, INK)
		pair("Fin", 1.2, 3.9, -1.4, 0.46, 1.2, 0.5, d, 36, 0, -14)
		pair("Fin", 1.95, 2.7, -1.0, 0.9, 1.5, 0.26, d, 0, -30, 12)
		pair("Glow", 2.3, 2.8, -0.78, 0.26, 1.1, 0.28, LIME, 0, -30, 12)
		-- a sunken temple grows on its back
		box("Fin", 0, 3.05, 0.95, 2.3, 0.4, 2.4, rock)
		box("Fin", 0, 4.0, 1.1, 1.1, 1.7, 1.1, "#93AED8")
		box("Fin", 0, 4.95, 1.1, 1.4, 0.3, 1.4, rock)
		box("Fin", 0, 5.35, 1.1, 0.9, 0.55, 0.9, d)
		box("Glow", 0, 5.75, 1.1, 0.36, 0.5, 0.36, LIME)
		box("Glow", 0, 4.15, 0.53, 0.42, 0.8, 0.1, LIME)
		pair("Glow", 0.56, 4.15, 1.1, 0.1, 0.8, 0.42, LIME)
		pair("Fin", 0.85, 3.65, 0.15, 0.36, 0.9, 0.36, "#93AED8")
		pair("Fin", 0.85, 4.15, 0.15, 0.52, 0.2, 0.52, rock)
		pair("Fin", 1.75, 0.9, 0.2, 1.5, 0.34, 1.1, d, 0, -26, -22)
		pair("Glow", 2.35, 0.62, 0.65, 0.34, 0.36, 0.8, LIME, 0, -26, -22)
		box("Body", 0, 1.9, 3.1, 1.8, 1.5, 1.2, b, -14)
		fluke(2.5, 3.95, 1.5, b, LIME)
	end

	function MODELS.TheDreamer()
		local g, l, d, v = "#23803A", "#58B85C", "#0B2A14", "#C46BFF"
		-- asleep on the sea floor
		chunk(0, 2.1, 0.5, 3.0, 2.6, 2.3, g)
		box("Body", 0, 1.95, -0.66, 2.1, 1.9, 0.34, l)
		pair("Body", 1.3, 0.7, -0.6, 1.1, 1.1, 1.9, g, 0, 14)
		pair("Body", 1.5, 0.34, -1.65, 1.2, 0.64, 0.8, d)
		pair("Body", 1.75, 2.4, 0.1, 0.85, 1.4, 1.0, g, -20, 0, 14)
		pair("Body", 1.25, 1.75, -1.0, 1.3, 0.62, 0.7, g, 0, -26, -8)
		chunk(0, 4.3, -0.2, 3.1, 2.2, 2.4, g)
		box("Body", 0, 5.5, 0.0, 2.0, 0.46, 1.6, g)
		-- closed eyes
		pair("Eye", 0.82, 4.5, -1.41, 1.0, 0.56, 0.16, d)
		pair("Glow", 0.82, 4.34, -1.48, 0.84, 0.18, 0.14, LIME)
		pair("Body", 0.82, 4.68, -1.48, 1.12, 0.34, 0.24, l, 0, 0, -8)
		pair("Eye", 1.18, 3.95, -1.41, 0.42, 0.24, 0.1, PINK)
		-- beard of tentacles
		for i = -2, 2 do
			local long = 2 - math.abs(i)
			box("Fin", i * 0.5, 3.35 - long * 0.14, -1.45, 0.44, 1.1 + long * 0.28, 0.48, if i % 2 == 0 then l else g)
			box("Fin", i * 0.6, 2.6 - long * 0.28, -1.65, 0.38, 0.46, 0.56, if i % 2 == 0 then g else l)
		end
		pair("Fin", 1.35, 5.4, 0.1, 0.46, 0.8, 0.46, d, 18, 0, -30)
		pair("Glow", 1.65, 5.85, 0.25, 0.32, 0.42, 0.32, LIME, 18, 0, -30)
		batWings(1.1, 2.9, 1.5, 1.45, d, "#2F9E49", l)
		-- it dreams of a small fish
		box("Glow", 0.4, 5.95, -0.5, 0.34, 0.34, 0.34, v, 0, 0, 45)
		box("Fin", 0, 7.05, -0.5, 2.7, 1.5, 0.8, "#EBD6FF")
		box("Fin", 0, 7.0, -0.5, 3.4, 0.9, 0.7, "#EBD6FF")
		box("Fin", 0.35, 6.4, -0.5, 1.2, 0.4, 0.6, "#C9A6F5")
		box("Glow", 0.2, 7.05, -0.94, 1.0, 0.66, 0.14, "#FF9F43")
		box("Glow", -0.55, 7.05, -0.94, 0.5, 0.5, 0.13, "#FF9F43", 0, 0, 45)
		box("Eye", 0.42, 7.15, -1.03, 0.18, 0.24, 0.08, INK)
		box("Glow", 0.95, 7.45, -0.93, 0.2, 0.2, 0.1, v, 0, 0, 45)
	end

	return MODELS
end
