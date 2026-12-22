--!strict
-- Block models of the animals of these ocean regions (Config/Eggs order). Kit: Blocks/Kit.

return function(k: any): { [string]: () -> () }
	local box = k.box
	local pair = k.pair
	local chunk = k.chunk
	local face = k.face
	local star = k.star
	local tail = k.tail
	local sideFins = k.sideFins
	local legs = k.legs
	local quad = k.quad
	local tube = k.tube
	local batWings = k.batWings
	local featherWings = k.featherWings
	local eyesAt = k.eyesAt
	local WHITE = k.WHITE
	local INK = k.INK
	local GOLD = k.GOLD
	local PINK = k.PINK

	local MODELS: { [string]: () -> () } = {}

	local crystal = k.crystal
	local gear = k.gear
	local sideGear = k.sideGear
	local ring = k.ring

	-- 17 Crystal Nebula

	local ICE, VIOLET, ROSE, GLOW = "#8FE9FF", "#9B7BFF", "#FF9DF2", "#D9FBFF"

	function MODELS.CrystalHedgehog()
		local b, cream = "#5057C4", "#F1EAFF"
		chunk(0, 1.35, 0.35, 2.3, 1.9, 2.6, b)
		box("Body", 0, 0.5, 0.2, 1.6, 0.4, 2.0, cream)
		chunk(0, 1.3, -1.05, 1.75, 1.5, 0.9, cream)
		box("Body", 0, 1.0, -1.65, 0.62, 0.5, 0.42, cream)
		box("Eye", 0, 1.18, -1.92, 0.3, 0.26, 0.2, INK)
		face(0.5, 1.5, -1.51, { eye = 0.4 })
		pair("Fin", 0.72, 2.1, -0.9, 0.5, 0.5, 0.26, b, 0, 0, -14)
		pair("Fin", 0.6, 0.2, -0.7, 0.55, 0.36, 0.7, "#CFC2FF")
		pair("Fin", 0.6, 0.2, 1.0, 0.55, 0.36, 0.7, "#CFC2FF")
		for row, z in { -0.35, 0.45, 1.2 } do
			for i = -2, 2 do
				local a = i * 34
				local r = math.rad(a)
				crystal(
					-math.sin(r) * 0.95,
					1.4 + math.cos(r) * 0.75,
					z,
					0.78 - math.abs(i) * 0.06,
					if (i + row) % 2 == 0 then ICE else VIOLET,
					if (i + row) % 2 == 0 then GLOW else ROSE,
					12 + row * 10,
					a
				)
			end
		end
		tail(1.3, 1.95, 0.8, ICE, ROSE, b)
	end

	function MODELS.PrismFox()
		local b = "#7C6BFF"
		local hy, hz, fz = quad({
			body = b,
			belly = WHITE,
			hoof = "#3B2F9E",
			muzzle = WHITE,
			w = 1.45,
			l = 2.4,
			leg = 0.95,
			head = 1.7,
			fin = ICE,
			tip = ROSE,
		})
		face(0.5, hy + 0.16, fz - 0.02, { eye = 0.42 })
		box("Eye", 0, hy - 0.16, fz - 0.4, 0.36, 0.26, 0.16, INK)
		pair("Fin", 0.74, hy - 0.3, hz - 0.4, 0.34, 0.6, 0.8, WHITE)
		-- tall ears
		pair("Fin", 0.55, hy + 1.1, hz + 0.1, 0.6, 0.9, 0.34, b, 0, 0, -10)
		pair("Fin", 0.64, hy + 1.6, hz + 0.1, 0.34, 0.42, 0.3, "#3B2F9E", 0, 0, -10)
		pair("Glow", 0.55, hy + 1.05, hz - 0.09, 0.3, 0.55, 0.06, ROSE, 0, 0, -10)
		box("Glow", 0, hy + 0.62, fz - 0.03, 0.3, 0.3, 0.14, GLOW, 0, 0, 45)
		-- the light it splits runs over its back
		for i, c in { "#FF6B8B", "#FFD54A", "#6BF7A0", ICE, ROSE } do
			box("Glow", 0, 1.62, -0.72 + i * 0.32, 1.52, 1.42, 0.17, c)
		end
		-- a brush made of crystals around the tail
		crystal(0, 2.2, 1.35, 0.9, VIOLET, ROSE, 42)
		crystal(-0.35, 2.0, 1.45, 0.7, ICE, GLOW, 52, 26)
		crystal(0.35, 2.0, 1.45, 0.7, ICE, GLOW, 52, -26)
		box("Fin", 0, 1.45, -1.08, 0.9, 0.9, 0.4, WHITE, -12)
	end

	function MODELS.GeodeTurtle()
		local skin, rock = "#4FC4BD", "#5E6284"
		chunk(0, 1.65, 0.4, 3.5, 1.7, 3.7, rock)
		box("Body", 0, 0.85, 0.4, 3.0, 0.4, 3.2, "#D8CFF5")
		for i, q in { { 1.2, 1.9 }, { 2.1, 1.2 }, { 0.1, 2.0 } } do
			pair("Body", 1.68, 1.35 + i * 0.16, q[1] - 0.8, 0.3, 0.5, 0.6, if i % 2 == 0 then "#737899" else "#4A4E6C")
		end
		-- the open geode
		box("Fin", 0, 2.5, 0.4, 2.8, 0.36, 3.0, "#F3ECFF")
		box("Glow", 0, 2.6, 0.4, 2.3, 0.3, 2.5, VIOLET)
		crystal(0, 2.6, 0.4, 1.35, "#B79BFF", ROSE)
		crystal(-0.65, 2.6, 0.0, 0.95, VIOLET, ROSE, -8, 20)
		crystal(0.7, 2.6, 0.2, 1.0, "#C9B2FF", GLOW, 0, -22)
		crystal(-0.45, 2.6, 1.1, 0.85, "#C9B2FF", GLOW, 24, 14)
		crystal(0.5, 2.6, 1.15, 0.8, VIOLET, ROSE, 26, -14)
		crystal(0.1, 2.6, -0.55, 0.7, VIOLET, ROSE, -24)
		-- head
		box("Body", 0, 1.3, -1.6, 1.0, 0.9, 0.8, skin)
		chunk(0, 1.65, -2.35, 1.7, 1.45, 1.4, skin)
		face(0.5, 1.8, -3.06, { eye = 0.42, mouth = "#2B7F7A" })
		pair("Glow", 0.4, 2.42, -2.4, 0.3, 0.24, 0.3, GLOW)
		-- flippers
		pair("Fin", 2.1, 0.7, -0.9, 1.7, 0.34, 0.9, skin, 0, -28, -14)
		pair("Fin", 2.85, 0.5, -0.45, 0.6, 0.38, 0.75, ICE, 0, -28, -14)
		pair("Fin", 1.6, 0.6, 1.9, 0.9, 0.32, 0.8, skin, 0, 30, -10)
		box("Fin", 0, 1.0, 2.5, 0.5, 0.4, 0.8, skin, -14)
	end

	function MODELS.AuroraMoth()
		local fur, w1, w2 = "#F4EEFF", "#6A5CF0", "#3AD9C8"
		chunk(0, 2.2, 0.55, 1.3, 1.3, 2.1, "#D9CCFF")
		box("Body", 0, 2.2, 1.3, 1.12, 1.12, 0.3, ROSE)
		box("Body", 0, 2.2, 0.75, 1.36, 1.36, 0.26, ROSE)
		box("Fin", 0, 2.45, -0.4, 1.75, 1.2, 0.7, fur)
		chunk(0, 3.05, -1.05, 1.75, 1.5, 1.3, fur)
		face(0.52, 3.15, -1.72, { eye = 0.52 })
		-- feather antennae
		for i = 0, 3 do
			pair("Fin", 0.45 + i * 0.26, 3.95 + i * 0.3, -1.2 - i * 0.08, 0.2, 0.44, 0.2, "#B79BFF", 0, 0, -38)
			pair(
				"Fin",
				0.55 + i * 0.26,
				3.95 + i * 0.3,
				-1.2 - i * 0.08,
				0.6 - i * 0.1,
				0.12,
				0.16,
				"#B79BFF",
				0,
				0,
				26
			)
		end
		-- upper and lower wings, a bright eye spot on each
		pair("Fin", 1.75, 3.5, 0.45, 2.3, 1.9, 0.22, w1, 0, -14, 24)
		pair("Fin", 2.85, 4.2, 0.72, 1.1, 1.7, 0.2, w2, 0, -14, 24)
		pair("Glow", 3.35, 4.5, 0.86, 0.3, 1.4, 0.24, ROSE, 0, -14, 24)
		pair("Glow", 1.95, 3.65, 0.38, 0.85, 0.85, 0.24, GLOW, 0, -14, 69)
		pair("Eye", 1.95, 3.65, 0.3, 0.42, 0.42, 0.26, INK, 0, -14, 69)
		pair("Fin", 1.45, 1.55, 0.7, 1.6, 1.4, 0.2, w2, 0, -14, -22)
		pair("Fin", 2.05, 1.1, 0.86, 0.7, 1.1, 0.2, w1, 0, -14, -22)
		pair("Glow", 1.5, 1.5, 0.6, 0.5, 0.5, 0.22, ROSE, 0, -14, 23)
		pair("Fin", 0.4, 1.3, -0.3, 0.2, 0.7, 0.2, "#7A6BC9", 20)
		pair("Fin", 0.4, 1.3, 0.4, 0.2, 0.7, 0.2, "#7A6BC9", -10)
		tail(2.2, 1.9, 0.75, w2, ROSE, "#D9CCFF")
	end

	function MODELS.ShardCrocodile()
		local b, belly = "#2C7FB8", "#BFEFFF"
		chunk(0, 1.25, 0.6, 2.2, 1.3, 3.6, b)
		box("Body", 0, 0.62, 0.5, 1.7, 0.4, 3.2, belly)
		-- long jaws, open
		chunk(0, 1.85, -1.6, 1.9, 1.0, 1.3, b)
		box("Body", 0, 1.85, -2.9, 1.5, 0.55, 1.9, b, 8)
		box("Body", 0, 1.05, -2.55, 1.35, 0.36, 2.0, belly, -8)
		box("Eye", 0, 1.32, -2.3, 1.15, 0.36, 1.5, "#E0567F")
		for i = 0, 2 do
			pair("Eye", 0.62, 1.55 + i * 0.09, -2.35 - i * 0.55, 0.22, 0.34, 0.22, WHITE)
		end
		pair("Eye", 0.5, 1.12, -3.45, 0.2, 0.36, 0.2, WHITE)
		pair("Eye", 0.36, 2.28, -3.72, 0.22, 0.16, 0.22, INK)
		pair("Body", 0.56, 2.5, -1.65, 0.62, 0.62, 0.7, b)
		for _, sx in { -1, 1 } do
			eyesAt(sx * 0.56, 0, 2.52, -2.02, 0.36)
		end
		legs(1.05, { -0.6, 1.7 }, 0.8, 0.6, b, "#1D5A8A")
		-- tail
		box("Body", 0, 1.3, 2.75, 1.4, 1.0, 1.1, b)
		box("Body", 0, 1.45, 3.65, 0.95, 0.8, 1.1, b, -8)
		box("Fin", 0, 1.75, 4.45, 0.5, 1.2, 0.9, ICE, -14)
		-- shards along the back
		for i, s in { 0.75, 1.0, 1.15, 0.95 } do
			crystal(0, 1.8, -1.15 + i * 0.78, s, if i % 2 == 0 then ICE else VIOLET, GLOW, 16)
		end
		for i = 0, 1 do
			crystal(0.7, 1.7, 0.1 + i * 1.2, 0.7, "#6FC4FF", ROSE, 10, -30)
			crystal(-0.7, 1.7, 0.1 + i * 1.2, 0.7, "#6FC4FF", ROSE, 10, 30)
		end
	end

	function MODELS.NebulaTiger()
		local b, st = "#4B2AA8", "#4DF0FF"
		local hy, hz, fz = quad({
			body = b,
			belly = "#E9DBFF",
			hoof = "#E9DBFF",
			muzzle = "#F6EEFF",
			w = 2.0,
			h = 1.7,
			l = 3.1,
			leg = 1.0,
			head = 2.15,
			fin = "#7A3FE0",
			tip = ROSE,
		})
		face(0.62, hy + 0.18, fz - 0.02, { eye = 0.5, brow = "#2B1670" })
		box("Eye", 0, hy - 0.2, fz - 0.42, 0.46, 0.3, 0.16, PINK)
		pair("Eye", 0.2, hy - 0.86, fz - 0.3, 0.18, 0.34, 0.16, WHITE)
		pair("Fin", 0.8, hy + 1.1, hz + 0.1, 0.66, 0.6, 0.36, b)
		pair("Glow", 0.8, hy + 1.06, hz - 0.1, 0.34, 0.34, 0.06, ROSE)
		-- stripes: head, back, flanks
		box("Glow", 0, hy + 0.92, fz + 0.02, 0.22, 0.5, 0.14, st)
		pair("Glow", 0.4, hy + 0.88, fz + 0.02, 0.18, 0.36, 0.14, st)
		pair("Glow", 1.06, hy + 0.1, hz - 0.3, 0.1, 0.2, 0.66, st)
		pair("Glow", 1.06, hy - 0.35, hz - 0.2, 0.1, 0.2, 0.5, st)
		for i = 0, 3 do
			local z = -0.75 + i * 0.68
			box("Glow", 0, 2.74, z, 1.3, 0.12, 0.24, st)
			pair(
				"Glow",
				1.02,
				2.25 - (i % 2) * 0.12,
				z,
				0.1,
				0.9 - (i % 2) * 0.2,
				0.24,
				if i % 2 == 0 then st else ROSE
			)
		end
		pair("Fin", 1.0, hy - 0.62, hz + 0.05, 0.42, 0.72, 0.9, "#E9DBFF")
		crystal(0, 2.65, 0.55, 0.9, VIOLET, GLOW, 18)
	end

	function MODELS.GeminiSerpent()
		-- one body, two heads: the day twin and the night twin
		chunk(0, 0.95, 0.8, 2.6, 1.5, 2.6, "#3C3AA6")
		box("Glow", 0, 1.0, -0.52, 0.7, 0.7, 0.12, GLOW, 0, 0, 45)
		for i, t in { { -1, "#38C6F4", "#D9FBFF", "#1C7FC0" }, { 1, "#E85BD8", "#FFE0FA", "#9A2FA8" } } :: { { any } } do
			local sx = t[1]
			tube(7, 0.95, 1.05, function(u: number)
				return sx * (1.35 + math.sin(u * 3.1) * 0.55 - (1 - u) * 0.05) * (1.05 - u * 0.62),
					4.0 - u * 2.9,
					-0.75 + math.sin(u * 3.1) * 0.75 + u * 1.2
			end, t[2], { alt = t[4] })
			local x = sx * 1.4
			chunk(x, 4.5, -1.15, 1.75, 1.35, 1.6, t[2])
			box("Body", x, 4.2, -2.05, 1.15, 0.6, 0.6, t[3])
			eyesAt(x, 0.46, 4.72, -1.97, 0.4)
			crystal(x - 0.45, 5.05, -0.95, 0.62, t[4], t[3], 24, 14)
			crystal(x + 0.45, 5.05, -0.95, 0.62, t[4], t[3], 24, -14)
			box("Glow", x, 5.02, -1.85, 0.26, 0.26, 0.2, if i == 1 then GOLD else GLOW, 0, 0, 45)
		end
		box("Body", 0, 0.8, 2.3, 1.5, 1.0, 1.0, "#3C3AA6")
		tail(0.9, 3.1, 1.15, "#38C6F4", "#E85BD8", "#3C3AA6")
	end

	function MODELS.StarTitan()
		local b, robe, arm = "#2A2468", "#17133F", "#6A5CF0"
		-- robe of night sky
		box("Body", 0, 0.55, 0.2, 3.2, 1.1, 2.4, robe)
		box("Body", 0, 1.45, 0.2, 2.7, 0.9, 2.0, robe)
		box("Glow", 0, 1.05, 0.2, 3.0, 0.14, 2.24, ROSE)
		chunk(0, 2.9, 0.1, 3.0, 2.1, 1.7, b)
		crystal(-1.55, 3.6, 0.1, 1.0, arm, GLOW, 0, 34)
		crystal(1.55, 3.6, 0.1, 1.0, arm, GLOW, 0, -34)
		star(0, 2.95, -0.86, 0.9, GOLD)
		for i, q in { { 0.9, 0.5 }, { 1.2, 1.5 }, { 0.6, 1.6 }, { 1.0, 3.4 } } do
			pair(
				"Glow",
				q[1],
				q[2],
				if i == 4 then -0.8 else -1.05,
				0.2,
				0.2,
				0.1,
				if i % 2 == 0 then GLOW else WHITE,
				0,
				0,
				45
			)
		end
		-- head with a crown of crystals
		chunk(0, 4.75, -0.1, 1.9, 1.7, 1.6, "#8C7BFF")
		face(0.5, 4.8, -0.92, { eye = 0.44, color = "#D9FBFF", cheek = false, brow = GOLD })
		box("Eye", 0, 4.2, -0.94, 0.7, 0.14, 0.12, robe)
		box("Fin", 0, 5.55, -0.1, 2.0, 0.3, 1.7, GOLD)
		for i = -1, 1 do
			crystal(i * 0.66, 5.6, -0.2, 0.85 - math.abs(i) * 0.15, ICE, GLOW, 0, -i * 12)
		end
		-- arms; between the hands hangs a small galaxy
		pair("Body", 1.75, 2.75, -0.35, 0.75, 1.5, 0.8, arm, -24, 0, 12)
		pair("Body", 1.75, 2.0, -1.2, 0.62, 0.62, 1.3, "#8C7BFF", 8)
		box("Glow", 0, 2.1, -2.0, 0.8, 0.8, 0.8, "#FFF3C9", 20, 45)
		ring(2.1, -2.0, 1.05, 8, 0.24, ROSE, 24)
	end

	-- 18 Clockwork Abyss

	local BRASS, COPPER, STEEL, DARK, TEAL = "#E0A93B", "#B5602C", "#6B7683", "#3A3338", "#4DF5E0"

	function MODELS.CogCrab()
		chunk(0, 1.35, 0, 2.9, 1.3, 1.9, COPPER)
		box("Body", 0, 0.85, 0, 2.3, 0.4, 1.7, BRASS)
		gear(0, 2.45, 0.55, 3.0, BRASS, TEAL)
		face(0.62, 1.45, -0.98, { eye = 0.44, mouth = DARK })
		pair("Fin", 1.1, 1.85, -0.7, 0.22, 0.22, 0.22, BRASS)
		-- claws
		pair("Fin", 1.8, 1.45, -0.6, 0.9, 0.42, 0.42, STEEL, 0, 28, 20)
		pair("Fin", 2.35, 2.05, -1.05, 0.95, 0.85, 0.7, COPPER)
		pair("Fin", 2.05, 2.75, -1.15, 0.38, 0.8, 0.5, BRASS, 0, 0, 14)
		pair("Fin", 2.68, 2.75, -1.15, 0.34, 0.8, 0.5, BRASS, 0, 0, -10)
		-- legs
		for i = 0, 2 do
			local z = -0.45 + i * 0.6
			pair("Fin", 1.7, 0.85, z, 0.9, 0.3, 0.3, STEEL, 0, 0, -18)
			pair("Fin", 2.15, 0.38, z, 0.26, 0.8, 0.26, BRASS)
		end
		tail(1.2, 1.2, 0.65, BRASS, TEAL, COPPER)
	end

	function MODELS.WindUpDuck()
		local b, o = "#FFD23F", "#FF8A2B"
		chunk(0, 1.45, 0.4, 2.1, 1.8, 2.7, b)
		box("Fin", 0, 1.5, 0.4, 2.18, 1.3, 0.14, "#C98A17")
		chunk(0, 3.15, -0.6, 1.8, 1.65, 1.65, b)
		face(0.54, 3.3, -1.45, { eye = 0.46 })
		box("Fin", 0, 2.88, -1.75, 1.05, 0.24, 0.75, o)
		box("Fin", 0, 2.66, -1.65, 0.9, 0.2, 0.55, "#D9661A")
		box("Fin", 0, 4.05, -0.5, 0.3, 0.5, 0.3, b, -24)
		-- riveted wings
		pair("Fin", 1.12, 1.6, 0.55, 0.3, 1.0, 1.6, BRASS, -8)
		pair("Glow", 1.3, 1.75, 0.15, 0.1, 0.22, 0.22, TEAL)
		pair("Glow", 1.3, 1.6, 0.85, 0.1, 0.22, 0.22, TEAL)
		-- the key
		box("Fin", 0, 2.8, 0.95, 0.26, 1.2, 0.26, STEEL)
		for _, sx in { -1, 1 } do
			box("Fin", sx * 0.62, 3.95, 0.95, 0.24, 0.95, 0.3, BRASS)
			box("Fin", sx * 0.4, 4.4, 0.95, 0.62, 0.24, 0.3, BRASS)
			box("Fin", sx * 0.4, 3.45, 0.95, 0.62, 0.24, 0.3, BRASS)
		end
		box("Fin", 0, 3.9, 0.95, 0.3, 1.15, 0.32, BRASS)
		pair("Fin", 0.5, 0.35, 0.1, 0.24, 0.6, 0.24, o)
		pair("Fin", 0.5, 0.12, -0.12, 0.66, 0.22, 0.95, o)
		tail(1.7, 2.0, 0.8, BRASS, o, b)
	end

	function MODELS.SteamHippo()
		local b = "#7288A8"
		local hy, hz, fz = quad({
			body = b,
			belly = BRASS,
			hoof = DARK,
			w = 2.3,
			h = 1.8,
			l = 3.0,
			leg = 0.7,
			head = 1.95,
			fin = BRASS,
			tip = TEAL,
		})
		chunk(0, hy - 0.45, fz - 0.4, 2.2, 1.15, 1.2, "#8FA5C4")
		face(0.58, hy + 0.42, fz - 0.02, { eye = 0.42, cheek = false })
		pair("Eye", 0.42, hy + 0.0, fz - 1.02, 0.26, 0.2, 0.1, INK)
		pair("Eye", 0.8, hy - 0.45, fz - 1.02, 0.3, 0.2, 0.1, PINK)
		pair("Eye", 0.45, hy - 1.02, fz - 0.85, 0.3, 0.4, 0.26, WHITE)
		pair("Fin", 0.72, hy + 1.05, hz + 0.2, 0.42, 0.42, 0.26, b)
		-- boiler plates, gauge, chimneys with steam
		for _, z in { -0.7, 1.05 } do
			box("Fin", 0, 1.62, z, 2.38, 1.72, 0.2, BRASS)
		end
		pair("Fin", 1.17, 1.75, 0.2, 0.14, 0.95, 0.95, BRASS, 45)
		pair("Glow", 1.24, 1.75, 0.2, 0.1, 0.62, 0.62, TEAL, 45)
		pair("Eye", 1.31, 1.85, 0.15, 0.06, 0.4, 0.1, INK, 30)
		for i, q in { { -0.45, 0.1, 1.1 }, { 0.45, 0.7, 0.8 } } do
			box("Fin", q[1], 2.4 + q[3] / 2, q[2], 0.5, q[3], 0.5, COPPER)
			box("Fin", q[1], 2.45 + q[3], q[2], 0.68, 0.26, 0.68, BRASS)
			box("Fin", q[1] + 0.05, 2.95 + q[3], q[2] + 0.1, 0.62, 0.5, 0.62, WHITE, 0, i * 20)
			box("Fin", q[1] + 0.2, 3.45 + q[3], q[2] + 0.35, 0.82, 0.62, 0.8, "#EAF1F7", 0, i * 34)
		end
	end

	function MODELS.GearRam()
		local wool = "#F0DDB4"
		local hy, hz, fz = quad({
			body = "#8A5A3C",
			belly = wool,
			hoof = DARK,
			muzzle = "#C98F62",
			w = 1.8,
			h = 1.6,
			l = 2.6,
			leg = 0.95,
			head = 1.6,
			neck = 0.2,
			fin = BRASS,
			tip = TEAL,
		})
		-- wool in riveted plates
		for i = 0, 2 do
			local z = -0.65 + i * 0.85
			box("Fin", 0, 1.95, z, 2.2, 1.55, 0.72, if i % 2 == 0 then wool else "#FFF1D0")
			box("Fin", 0, 2.75, z, 1.5, 0.4, 0.66, if i % 2 == 0 then "#FFF1D0" else wool)
			pair("Glow", 1.12, 2.1, z, 0.08, 0.2, 0.2, TEAL)
		end
		face(0.48, hy + 0.18, fz - 0.02, { eye = 0.42, brow = DARK })
		box("Eye", 0, hy - 0.16, fz - 0.4, 0.46, 0.22, 0.12, INK)
		box("Fin", 0, hy + 0.85, hz + 0.1, 1.2, 0.45, 1.1, wool)
		-- horns are cog wheels
		pair("Fin", 0.8, hy + 0.55, hz + 0.05, 0.6, 0.4, 0.4, BRASS)
		sideGear(1.12, hy + 0.35, hz + 0.05, 1.75, BRASS, TEAL)
		sideGear(1.34, hy + 0.35, hz + 0.05, 0.9, COPPER, GOLD)
	end

	function MODELS.BrassScorpion()
		local b, r = "#4A4048", "#FF5A2A"
		chunk(0, 1.15, -0.4, 2.1, 1.05, 2.0, b)
		box("Fin", 0, 1.72, -0.4, 1.4, 0.2, 1.4, BRASS)
		box("Glow", 0, 1.82, -0.4, 0.6, 0.16, 0.6, r, 0, 45)
		box("Fin", 0, 1.2, -1.36, 1.7, 0.75, 0.2, BRASS)
		face(0.46, 1.3, -1.5, { eye = 0.42, brow = b })
		pair("Fin", 0.36, 0.78, -1.55, 0.22, 0.36, 0.3, BRASS)
		-- tail arches over the back, brass joints between dark plates
		tube(9, 0.72, 1.15, function(u: number)
			local a = math.rad(-40 + u * 200)
			return 0, 3.05 + math.cos(a) * 1.9, 1.35 + math.sin(a) * 1.55
		end, b, { alt = BRASS })
		box("Fin", 0, 4.25, 0.05, 0.85, 0.85, 0.85, BRASS, 20)
		box("Glow", 0, 3.75, -0.5, 0.42, 1.1, 0.42, r, 40)
		-- claws
		pair("Fin", 1.35, 1.1, -1.5, 0.45, 0.42, 1.2, b, 0, -34)
		pair("Fin", 1.75, 1.3, -2.45, 0.95, 0.8, 0.95, BRASS)
		pair("Fin", 1.42, 1.35, -3.2, 0.32, 0.55, 0.95, b, 0, -8)
		pair("Fin", 2.08, 1.35, -3.2, 0.36, 0.55, 0.95, b, 0, 10)
		for i = 0, 3 do
			local z = -0.95 + i * 0.48
			pair("Fin", 1.4, 1.05, z, 0.95, 0.24, 0.26, BRASS, 0, 14 - i * 10, 16)
			pair("Fin", 1.95, 0.58, z + 0.05 * i, 0.24, 1.0, 0.24, b, 0, 0, 14)
		end
		pair("Glow", 1.08, 1.2, 0.2, 0.08, 0.22, 0.22, r)
	end

	function MODELS.TorpedoShark()
		local b, red = "#7D8A99", "#E8413A"
		chunk(0, 2.0, 0.2, 2.1, 2.0, 4.4, b)
		box("Body", 0, 1.2, 0.1, 1.5, 0.6, 3.8, "#D5DDE4")
		box("Body", 0, 2.1, -2.3, 1.9, 1.75, 1.2, b)
		box("Fin", 0, 2.05, -1.8, 2.16, 2.06, 0.22, BRASS)
		-- red nose cone, grin, eyes
		box("Fin", 0, 2.4, -3.1, 1.2, 0.75, 0.5, red)
		box("Fin", 0, 2.4, -3.45, 0.75, 0.45, 0.4, red)
		box("Eye", 0, 1.55, -2.92, 1.5, 0.5, 0.14, "#8E1F2A")
		for q = -1, 1 do
			box("Eye", q * 0.46, 1.68, -3.0, 0.3, 0.26, 0.12, WHITE)
			box("Eye", q * 0.46 * 0.9, 1.4, -3.0, 0.24, 0.2, 0.12, WHITE)
		end
		pair("Fin", 0.86, 2.85, -2.75, 0.55, 0.62, 0.5, b)
		for _, sx in { -1, 1 } do
			eyesAt(sx * 0.86, 0, 2.85, -3.03, 0.4)
		end
		-- portholes
		for i = 0, 2 do
			local z = -0.9 + i * 0.95
			pair("Fin", 1.04, 2.2, z, 0.12, 0.66, 0.66, BRASS, 45)
			pair("Glow", 1.09, 2.2, z, 0.1, 0.42, 0.42, TEAL, 45)
		end
		-- tower with a periscope as its dorsal fin
		box("Fin", 0, 3.25, 0.2, 0.9, 0.7, 1.4, b)
		box("Fin", 0, 3.7, 0.3, 0.7, 0.3, 1.1, red)
		box("Fin", 0, 4.2, 0.1, 0.22, 0.9, 0.22, BRASS)
		box("Fin", 0, 4.6, -0.1, 0.34, 0.34, 0.7, BRASS)
		box("Glow", 0, 4.6, -0.47, 0.22, 0.22, 0.08, TEAL)
		sideFins(1.0, 1.4, -0.4, 1.5, b, red)
		box("Body", 0, 2.0, 2.6, 1.4, 1.35, 0.8, b)
		box("Fin", 0, 2.9, 2.7, 0.24, 1.0, 0.8, red, -24)
		pair("Fin", 0.95, 2.0, 2.75, 0.9, 0.22, 0.7, red)
		-- propeller
		box("Fin", 0, 2.0, 3.2, 0.36, 0.36, 0.6, BRASS)
		for a = 0, 90, 90 do
			box("Fin", 0, 2.0, 3.45, 2.1, 0.44, 0.14, BRASS, 0, 0, a + 45)
		end
	end

	function MODELS.TeslaGorilla()
		local b, skin, z1 = "#34435E", "#A9B8D6", "#7DE8FF"
		-- leans on its fists
		chunk(0, 2.75, 0.4, 3.0, 2.3, 2.4, b)
		box("Body", 0, 2.3, -0.75, 1.9, 1.5, 0.4, skin)
		box("Glow", 0, 2.55, -0.98, 0.7, 0.7, 0.14, z1, 0, 0, 45)
		box("Fin", 0, 2.55, -0.94, 1.0, 1.0, 0.14, BRASS)
		chunk(0, 4.05, -1.0, 1.9, 1.7, 1.6, b)
		box("Body", 0, 3.95, -1.78, 1.5, 1.05, 0.2, skin)
		box("Body", 0, 3.6, -2.05, 1.15, 0.7, 0.55, skin)
		pair("Eye", 0.2, 3.76, -2.34, 0.16, 0.14, 0.08, INK)
		box("Eye", 0, 3.42, -2.34, 0.66, 0.12, 0.08, INK)
		face(0.46, 4.2, -1.92, { eye = 0.36, cheek = false, brow = DARK })
		pair("Fin", 1.02, 4.1, -0.9, 0.24, 0.5, 0.5, skin)
		box("Fin", 0, 4.95, -0.9, 1.3, 0.3, 1.3, BRASS)
		-- arms and legs
		pair("Body", 1.85, 2.9, -0.35, 1.05, 1.7, 1.15, b, -8, 0, 8)
		pair("Body", 2.0, 1.4, -0.75, 1.15, 1.7, 1.2, "#27344C")
		pair("Fin", 2.0, 1.85, -0.75, 1.25, 0.26, 1.3, BRASS)
		pair("Fin", 2.0, 0.35, -0.9, 1.25, 0.7, 1.4, skin)
		pair("Body", 0.95, 0.85, 1.2, 1.05, 1.5, 1.2, "#27344C")
		pair("Fin", 0.95, 0.22, 1.0, 1.1, 0.44, 1.5, skin)
		-- coils on the shoulders with a spark between them
		for i = 0, 2 do
			pair("Fin", 1.35, 4.1 + i * 0.36, 0.55, 0.8 - i * 0.12, 0.2, 0.8 - i * 0.12, COPPER)
		end
		pair("Fin", 1.35, 4.5, 0.55, 0.34, 1.2, 0.34, STEEL)
		pair("Glow", 1.35, 5.35, 0.55, 0.62, 0.62, 0.62, z1, 0, 45)
		for i, q in { { -0.75, 18 }, { -0.25, -24 }, { 0.25, 24 }, { 0.75, -18 } } do
			box("Glow", q[1], 5.42 + (i % 2) * 0.12, 0.55, 0.62, 0.14, 0.14, "#E6FBFF", 0, 0, q[2])
		end
		tail(2.4, 1.9, 0.9, BRASS, z1, b)
	end

	function MODELS.TheTimeKeeper()
		local cream = "#FFF4DA"
		-- the clock is its body and face
		box("Body", 0, 3.0, 0.1, 3.5, 3.5, 1.3, BRASS)
		box("Body", 0, 3.0, 0.1, 3.5, 3.5, 1.24, BRASS, 0, 0, 45)
		box("Body", 0, 3.0, -0.5, 2.9, 2.9, 0.3, cream)
		box("Body", 0, 3.0, -0.5, 2.9, 2.9, 0.28, cream, 0, 0, 45)
		for i = 0, 11 do
			local a = math.rad(i * 30)
			local big = i % 3 == 0
			box(
				"Eye",
				math.sin(a) * 1.55,
				3.0 + math.cos(a) * 1.55,
				-0.68,
				if big then 0.2 else 0.12,
				if big then 0.4 else 0.24,
				0.08,
				DARK,
				0,
				0,
				-i * 30
			)
		end
		face(0.66, 3.3, -0.72, { eye = 0.5, brow = COPPER })
		box("Glow", 0.34, 2.55, -0.76, 0.16, 1.1, 0.1, TEAL, 0, 0, 45)
		box("Glow", -0.22, 2.75, -0.76, 0.16, 0.75, 0.1, TEAL, 0, 0, -58)
		box("Fin", 0, 2.95, -0.78, 0.36, 0.36, 0.16, COPPER, 0, 0, 45)
		-- top hat with a cog
		box("Fin", 0, 5.2, 0.05, 2.5, 0.28, 1.9, DARK)
		box("Fin", 0, 6.0, 0.05, 1.6, 1.4, 1.3, DARK)
		box("Fin", 0, 5.55, 0.05, 1.68, 0.32, 1.38, COPPER)
		gear(0.5, 5.7, -0.68, 0.9, BRASS, TEAL)
		-- arms; one holds an hourglass
		pair("Fin", 2.35, 2.6, -0.2, 0.9, 0.4, 0.4, COPPER, 0, 16, -28)
		pair("Fin", 2.75, 2.3, -0.6, 0.62, 0.62, 0.62, WHITE)
		pair("Fin", 2.75, 3.35 - 0.3, -0.75, 0.9, 0.18, 0.8, BRASS)
		pair("Glow", 2.75, 3.4, -0.75, 0.5, 0.5, 0.45, "#FFD87A", 0, 0, 45)
		pair("Glow", 2.75, 3.95, -0.75, 0.6, 0.5, 0.5, TEAL, 0, 0, 45)
		pair("Fin", 2.75, 4.35, -0.75, 0.9, 0.18, 0.8, BRASS)
		-- pendulum
		box("Fin", 0, 0.95, 0.1, 0.22, 1.1, 0.22, STEEL)
		box("Fin", 0, 0.42, 0.1, 0.8, 0.8, 0.3, BRASS, 0, 0, 45)
		tail(2.6, 1.1, 1.1, COPPER, TEAL, BRASS)
	end

	-- 19 Sunken Heaven

	local SKY, CREAM, SUN = "#8FD6FF", "#FFF3D2", "#FFE88A"

	-- a gold ring that floats over a head at x = 0
	local function halo(y: number, z: number, r: number)
		ring(y, z, r, 8, 0.2, SUN, 10)
	end
	-- small folded wing on both sides
	local function cherubWings(x: number, y: number, z: number, s: number, tip: string)
		featherWings(x, y, z, s, WHITE, tip, { 48, 20 })
	end

	function MODELS.CloudLamb()
		-- its wool is a cloud, and it floats on another one
		chunk(0, 2.2, 0.5, 2.3, 1.9, 2.6, WHITE)
		for _, q in
			{ { 0.95, 2.75, -0.2, 1.1 }, { 1.0, 1.75, 0.3, 1.1 }, { 0.9, 2.6, 1.1, 1.15 }, { 0.75, 1.8, 1.5, 1.0 } }
		do
			pair("Fin", q[1], q[2], q[3], q[4], q[4] * 0.85, q[4], if q[2] > 2.2 then WHITE else "#E3F3FF")
		end
		box("Fin", 0, 3.15, 0.5, 1.3, 0.7, 1.6, WHITE)
		chunk(0, 2.75, -1.35, 1.55, 1.45, 1.2, CREAM)
		face(0.46, 2.85, -1.97, { eye = 0.44, nose = PINK })
		box("Fin", 0, 3.6, -1.2, 1.35, 0.6, 1.0, WHITE)
		box("Fin", 0.1, 3.95, -1.15, 0.8, 0.4, 0.7, WHITE)
		pair("Fin", 0.95, 2.95, -1.2, 0.6, 0.36, 0.3, CREAM, 0, 0, -22)
		halo(4.6, -1.15, 0.6)
		cherubWings(1.3, 2.9, 0.7, 0.95, SKY)
		box("Fin", 0, 0.45, 0.3, 2.9, 0.6, 2.4, "#CBE9FF")
		pair("Fin", 1.2, 0.35, 0.0, 1.2, 0.5, 1.5, "#E3F3FF")
		box("Fin", 0, 0.62, 1.4, 1.6, 0.6, 1.0, "#E3F3FF")
		legs(0.55, { -0.35, 1.1 }, 1.2, 0.4, CREAM, SUN)
	end

	function MODELS.HaloSwan()
		chunk(0, 1.45, 0.7, 2.2, 1.7, 3.0, WHITE)
		box("Body", 0, 0.7, 0.6, 1.7, 0.5, 2.4, "#CFE6FF")
		tube(7, 0.95, 0.72, function(u: number)
			return 0, 1.7 + u * 2.5, -0.75 - math.sin(u * 4.4) * 0.62
		end, WHITE)
		chunk(0, 4.55, -0.55, 1.35, 1.15, 1.35, WHITE)
		face(0.4, 4.68, -1.24, { eye = 0.4 })
		box("Fin", 0, 4.38, -1.55, 0.62, 0.34, 0.75, "#FF9A3D")
		box("Eye", 0, 4.6, -1.35, 0.7, 0.2, 0.3, INK)
		-- crown and halo
		box("Fin", 0, 5.2, -0.45, 0.85, 0.2, 0.8, GOLD)
		pair("Fin", 0.33, 5.42, -0.45, 0.18, 0.36, 0.7, GOLD)
		box("Glow", 0, 5.45, -0.75, 0.22, 0.4, 0.2, SKY)
		halo(6.0, -0.4, 0.72)
		-- wings held up, gold and blue at the tips
		featherWings(0.85, 1.75, 0.35, 1.6, WHITE, GOLD, { 66, 46, 26 })
		featherWings(0.85, 1.6, 1.05, 1.2, "#E3F1FF", SKY, { 56, 30 })
		tail(1.9, 2.4, 1.05, WHITE, GOLD, WHITE)
		box("Glow", 0, 1.75, -1.02, 0.42, 0.42, 0.2, SUN, 0, 0, 45)
	end

	function MODELS.CherubPanda()
		local ink = "#2B2F42"
		chunk(0, 1.45, 0.2, 2.4, 2.1, 2.0, WHITE)
		box("Fin", 0, 2.15, 0.2, 2.46, 0.7, 2.06, ink)
		chunk(0, 3.5, -0.15, 2.5, 2.0, 1.95, WHITE)
		-- eye patches, then the eyes
		pair("Eye", 0.6, 3.6, -1.13, 0.75, 0.85, 0.1, ink, 0, 0, -14)
		face(0.56, 3.65, -1.2, { eye = 0.4, color = "#0F1118" })
		box("Body", 0, 3.12, -1.2, 0.9, 0.55, 0.3, "#F4F6FA")
		box("Eye", 0, 3.28, -1.38, 0.34, 0.24, 0.12, INK)
		pair("Fin", 0.98, 4.6, 0.05, 0.75, 0.7, 0.5, ink)
		-- sits and holds a glowing heart
		pair("Fin", 0.78, 0.4, -0.95, 0.85, 0.8, 1.0, ink)
		pair("Eye", 0.78, 0.42, -1.47, 0.42, 0.42, 0.08, PINK)
		pair("Fin", 0.95, 1.85, -0.95, 0.6, 0.55, 1.0, ink, -10, 24)
		pair("Glow", 0.24, 1.85, -1.6, 0.52, 0.52, 0.4, "#FF6FA5", 0, 0, 45)
		box("Glow", 0, 1.62, -1.6, 0.52, 0.52, 0.42, "#FF6FA5", 0, 0, 45)
		halo(5.5, 0, 0.8)
		cherubWings(1.0, 2.5, 0.95, 1.2, SUN)
		tail(1.0, 1.35, 0.75, SKY, SUN, WHITE)
	end

	function MODELS.SunbeamGiraffe()
		local b, spot = "#FFE08A", "#D9781C"
		chunk(0, 2.35, 0.5, 1.7, 1.45, 2.5, b)
		legs(0.52, { -0.35, 1.35 }, 1.75, 0.46, b, WHITE)
		box("Body", 0, 3.95, -0.75, 0.85, 3.0, 0.85, b, -8)
		chunk(0, 5.75, -1.15, 1.35, 1.2, 1.35, b)
		box("Body", 0, 5.5, -2.0, 0.95, 0.66, 0.75, CREAM)
		face(0.44, 5.95, -1.84, { eye = 0.38 })
		pair("Eye", 0.24, 5.62, -2.39, 0.15, 0.15, 0.06, INK)
		pair("Fin", 0.85, 5.95, -0.9, 0.6, 0.32, 0.26, b, 0, 0, 16)
		-- horns carry two little suns
		pair("Fin", 0.34, 6.6, -1.0, 0.2, 0.6, 0.2, spot)
		pair("Glow", 0.34, 7.0, -1.0, 0.4, 0.4, 0.4, "#FFB52E", 0, 45)
		-- spots
		for _, q in { { 2.7, -0.2 }, { 2.15, 0.35 }, { 2.75, 0.85 }, { 2.15, 1.35 } } do
			pair("Fin", 0.84, q[1], q[2], 0.1, 0.44, 0.48, spot)
		end
		for i = 0, 3 do
			pair("Fin", 0.42, 3.05 + i * 0.6, -0.62 - i * 0.09 + (i % 2) * 0.22, 0.1, 0.36, 0.32, spot, -8)
		end
		for i = 0, 3 do
			box("Fin", 0, 3.4 + i * 0.62, -0.2 - i * 0.09, 0.3, 0.56, 0.4, WHITE, -8)
		end
		halo(7.75, -1.0, 0.7)
		-- cloud under its feet
		box("Fin", 0, 0.25, 0.5, 2.3, 0.5, 2.9, "#E3F3FF")
		pair("Fin", 1.0, 0.2, 0.9, 0.9, 0.4, 1.4, WHITE)
		tail(2.6, 2.0, 0.85, SKY, WHITE, b)
	end

	function MODELS.SolarLion()
		local b, m1, m2 = "#FFC94A", "#FF9A2E", "#FFF1A8"
		local hy, hz, fz = quad({
			body = b,
			belly = CREAM,
			hoof = WHITE,
			muzzle = CREAM,
			w = 1.8,
			h = 1.6,
			l = 2.8,
			leg = 1.05,
			head = 1.8,
			neck = 0.35,
			fin = m1,
			tip = m2,
		})
		-- the mane is a sun: a disc and twelve rays
		box("Fin", 0, hy, hz + 0.2, 2.5, 2.5, 0.8, m1)
		box("Fin", 0, hy, hz + 0.2, 2.5, 2.5, 0.76, "#FF8420", 0, 0, 45)
		for i = 0, 11 do
			local a = math.rad(i * 30)
			local long = i % 2 == 0
			local r = if long then 1.95 else 1.8
			box(
				"Glow",
				-math.sin(a) * r,
				hy + math.cos(a) * r,
				hz + 0.3,
				0.42,
				if long then 1.0 else 0.6,
				0.36,
				if long then m2 else "#FFB52E",
				0,
				0,
				i * 30
			)
		end
		face(0.54, hy + 0.2, fz - 0.02, { eye = 0.44, brow = "#B5541A" })
		box("Eye", 0, hy - 0.12, fz - 0.42, 0.44, 0.3, 0.16, "#8A3B12")
		box("Glow", 0, hy + 0.68, fz - 0.04, 0.34, 0.34, 0.14, SKY, 0, 0, 45)
		featherWings(0.75, 2.6, 0.55, 1.15, WHITE, m2, { 50, 26 })
	end

	function MODELS.SeraphRay()
		local b, y = WHITE, GOLD
		chunk(0, 2.6, 0, 2.5, 1.6, 3.0, b)
		box("Body", 0, 1.85, -0.1, 1.8, 0.4, 2.4, "#CFE6FF")
		face(0.72, 2.75, -1.52, { eye = 0.5, mouth = "#E8A25A" })
		-- three pairs of wings, each a joint, a blade and a gold tip
		for i, q in { { -0.7, 0.8, 38 }, { 0.25, 1.15, 16 }, { 1.15, 0.75, -8 } } do
			local z, s, up = q[1], q[2], q[3]
			local cx, cy = math.cos(math.rad(up)), math.sin(math.rad(up))
			local shade = if i == 2 then "#DCEFFF" else b
			pair("Fin", 1.0 + cx * 0.7 * s, 2.7 + cy * 0.7 * s, z, 1.5 * s, 0.4, 1.3, b, 0, -14, up)
			pair("Fin", 1.0 + cx * 1.85 * s, 2.7 + cy * 1.85 * s, z + 0.3, 1.2 * s, 0.34, 1.0, shade, 0, -14, up)
			pair("Fin", 1.0 + cx * 2.65 * s, 2.7 + cy * 2.65 * s, z + 0.5, 0.6 * s, 0.4, 0.75, y, 0, -14, up)
			-- an eye watches from every wing
			pair("Glow", 1.0 + cx * 1.3 * s, 2.7 + cy * 1.3 * s, z - 0.62, 0.55, 0.34, 0.14, SKY, 0, -14, up)
			pair("Eye", 1.0 + cx * 1.3 * s, 2.7 + cy * 1.3 * s, z - 0.72, 0.2, 0.3, 0.1, INK, 0, -14, up)
		end
		pair("Fin", 0.95, 2.4, -1.9, 0.45, 0.45, 1.0, y, 0, 14)
		for i = 0, 2 do
			box("Glow", 0, 3.45, -0.75 + i * 0.75, 0.5, 0.2, 0.5, SUN, 0, 45)
		end
		ring(4.5, -0.4, 1.0, 10, 0.26, SUN, 10)
		-- ribbon tail
		tube(6, 0.62, 0.32, function(u: number)
			return math.sin(u * 5) * 0.4, 2.4 - u * 1.4 + math.sin(u * 4) * 0.3, 1.6 + u * 2.6
		end, y)
		box("Glow", -0.38, 0.85, 4.45, 0.6, 0.6, 0.6, SKY, 45, 0, 45)
	end

	function MODELS.Airavata()
		local b, blue = "#F7F9FF", "#3F7BE8"
		chunk(0, 2.6, 0.7, 2.9, 2.5, 3.4, b)
		legs(0.85, { -0.3, 1.75 }, 1.5, 0.9, "#E4EAF8", GOLD)
		chunk(0, 3.7, -1.5, 2.2, 2.0, 1.8, b)
		face(0.62, 3.9, -2.41, { eye = 0.44 })
		-- ears
		pair("Fin", 1.7, 3.75, -1.05, 1.4, 1.7, 0.26, b, 0, -26)
		pair("Fin", 1.72, 3.7, -1.2, 0.95, 1.2, 0.2, "#FFC9DB", 0, -26)
		-- trunk curls up and holds a star
		box("Body", 0, 3.05, -2.55, 0.8, 1.2, 0.7, b, 14)
		box("Body", 0, 2.1, -2.95, 0.7, 1.0, 0.62, b, 20)
		box("Body", 0, 1.65, -3.5, 0.62, 0.6, 0.8, b)
		box("Body", 0, 2.1, -3.95, 0.55, 0.85, 0.5, b)
		star(0, 3.0, -3.95, 0.8, SUN)
		-- four tusks
		pair("Fin", 0.62, 2.85, -2.75, 0.28, 0.3, 1.1, GOLD, -14)
		pair("Fin", 0.95, 2.95, -2.55, 0.24, 0.26, 0.9, GOLD, -8, -18)
		-- head cloth, saddle and a small shrine
		box("Fin", 0, 4.72, -1.55, 1.3, 0.2, 1.75, blue)
		box("Fin", 0, 4.45, -2.42, 0.7, 0.5, 0.14, GOLD)
		box("Glow", 0, 4.45, -2.5, 0.3, 0.3, 0.12, SKY, 0, 0, 45)
		box("Fin", 0, 3.15, 0.8, 3.0, 1.5, 1.6, blue)
		pair("Fin", 1.5, 2.5, 0.8, 0.08, 0.24, 1.7, GOLD)
		box("Fin", 0, 4.05, 0.8, 1.9, 0.35, 1.5, GOLD)
		pair("Fin", 0.75, 4.75, 0.3, 0.18, 1.1, 0.18, WHITE)
		pair("Fin", 0.75, 4.75, 1.3, 0.18, 1.1, 0.18, WHITE)
		box("Fin", 0, 5.4, 0.8, 2.1, 0.3, 1.7, blue)
		box("Fin", 0, 5.7, 0.8, 1.3, 0.35, 1.05, GOLD)
		box("Glow", 0, 6.1, 0.8, 0.45, 0.5, 0.45, SUN, 0, 45)
		tail(2.6, 2.6, 1.1, SKY, GOLD, b)
	end

	function MODELS.TheArchangel()
		local skin, plate = "#FFE0C2", "#F4F8FF"
		-- fish tail, armor, head
		box("Body", 0, 0.75, 0.35, 1.1, 1.0, 1.0, SKY, 24)
		box("Body", 0, 0.45, 1.0, 0.9, 0.75, 1.0, SKY)
		pair("Fin", 0.55, 0.5, 1.75, 1.0, 0.26, 0.8, GOLD, 0, -34)
		box("Fin", 0, 1.4, 0.05, 1.6, 0.6, 1.2, GOLD)
		chunk(0, 2.4, 0, 1.9, 1.7, 1.25, plate)
		box("Glow", 0, 2.5, -0.66, 0.5, 0.5, 0.14, SKY, 0, 0, 45)
		box("Fin", 0, 1.95, -0.62, 1.2, 0.2, 0.14, GOLD)
		pair("Fin", 1.2, 3.0, 0, 0.8, 0.6, 1.0, GOLD, 0, 0, -12)
		chunk(0, 4.05, -0.1, 1.7, 1.55, 1.5, skin)
		face(0.44, 4.05, -0.88, { eye = 0.42, mouth = "#D9826A" })
		-- winged helmet
		box("Fin", 0, 4.75, -0.05, 1.85, 0.55, 1.65, GOLD)
		box("Fin", 0, 4.25, 0.45, 1.85, 1.1, 0.75, GOLD)
		box("Glow", 0, 4.75, -0.92, 0.32, 0.5, 0.14, SKY, 0, 0, 45)
		pair("Fin", 1.1, 5.05, 0.15, 0.24, 0.95, 0.6, WHITE, 18, 0, -16)
		halo(6.0, 0.1, 0.95)
		-- sword of light in one hand, shield on the other
		pair("Body", 1.35, 2.15, -0.35, 0.5, 0.95, 0.55, plate, -34)
		pair("Fin", 1.35, 1.8, -0.85, 0.5, 0.5, 0.5, skin)
		box("Fin", 1.35, 2.15, -0.95, 1.0, 0.22, 0.34, GOLD)
		box("Glow", 1.35, 3.8, -0.95, 0.36, 3.1, 0.2, "#FFF6B8")
		box("Glow", 1.35, 3.6, -0.95, 0.6, 2.2, 0.12, "#FFB84A")
		box("Fin", -1.4, 1.95, -1.15, 1.2, 1.4, 0.24, GOLD)
		box("Fin", -1.4, 1.95, -1.26, 0.85, 1.05, 0.14, WHITE)
		star(-1.4, 1.95, -1.36, 0.6, SKY)
		-- six wings
		featherWings(0.6, 2.75, 0.75, 1.75, WHITE, SUN, { 62, 34, 6, -20 })
	end

	-- 20 Edge of the World

	local BLACK, ASH, BLOOD, LAVA, BONE = "#211A26", "#3A2D3C", "#FF2B4E", "#FF8A2E", "#F0E3D2"

	function MODELS.DoomKitty()
		local hy, hz, fz = quad({
			body = BLACK,
			belly = ASH,
			hoof = BLOOD,
			muzzle = ASH,
			w = 1.5,
			h = 1.25,
			l = 2.2,
			leg = 0.7,
			head = 2.0,
			neck = 0.15,
			fin = ASH,
			tip = BLOOD,
		})
		face(0.56, hy + 0.12, fz - 0.02, { eye = 0.52, color = BLOOD })
		pair("Eye", 0.56, hy + 0.1, fz - 0.08, 0.16, 0.6, 0.1, INK)
		box("Eye", 0, hy - 0.2, fz - 0.4, 0.3, 0.2, 0.12, PINK)
		pair("Eye", 0.2, hy - 0.8, fz - 0.24, 0.17, 0.3, 0.14, WHITE)
		-- ears, small horns, whiskers
		pair("Fin", 0.72, hy + 1.15, hz + 0.1, 0.66, 0.7, 0.36, BLACK, 0, 0, -8)
		pair("Fin", 0.8, hy + 1.6, hz + 0.1, 0.34, 0.36, 0.3, BLACK, 0, 0, -8)
		pair("Glow", 0.72, hy + 1.12, hz - 0.1, 0.34, 0.42, 0.06, BLOOD, 0, 0, -8)
		pair("Fin", 0.26, hy + 1.2, hz - 0.3, 0.24, 0.6, 0.24, BONE, 0, 0, 12)
		pair("Eye", 1.05, hy - 0.2, fz - 0.05, 0.8, 0.08, 0.08, BONE, 0, 0, 8)
		pair("Eye", 1.05, hy - 0.42, fz - 0.05, 0.8, 0.08, 0.08, BONE, 0, 0, -8)
		-- cracks that glow
		pair("Glow", 0.76, 1.5, 0.0, 0.08, 0.14, 0.7, BLOOD, 30)
		pair("Glow", 0.76, 1.35, 0.6, 0.08, 0.14, 0.7, LAVA, -30)
		box("Glow", 0, 1.98, 0.35, 0.16, 0.1, 1.2, BLOOD, 0, 14)
		batWings(0.65, 2.0, 0.4, 0.85, BLOOD, ASH, BLACK)
	end

	function MODELS.ApocalypseYak()
		local hair, hair2 = "#5A1F2C", "#3E1620"
		chunk(0, 2.5, 0.6, 2.7, 2.3, 3.6, hair)
		box("Body", 0, 3.65, -0.1, 1.9, 0.6, 1.9, hair2)
		legs(0.8, { -0.5, 1.7 }, 1.3, 0.75, hair2, BLACK)
		-- hair hangs in strips, embers glow at the ends
		for i = 0, 4 do
			local z = -0.75 + i * 0.66
			local h = 1.3 + (i % 2) * 0.4
			pair("Fin", 1.38, 1.95 - h * 0.1, z, 0.26, h, 0.52, if i % 2 == 0 then hair2 else hair)
			pair("Glow", 1.39, 1.85 - h * 0.6, z, 0.2, 0.2, 0.4, if i % 2 == 0 then LAVA else BLOOD)
		end
		chunk(0, 2.75, -1.75, 2.0, 1.8, 1.5, hair)
		box("Body", 0, 2.25, -2.6, 1.35, 0.95, 0.6, "#C9A79A")
		pair("Eye", 0.34, 2.4, -2.92, 0.24, 0.24, 0.08, INK)
		face(0.62, 2.95, -2.52, { eye = 0.42, color = LAVA, cheek = false })
		for i = -1, 1 do
			box(
				"Fin",
				i * 0.5,
				3.45 - math.abs(i) * 0.05,
				-2.45,
				0.46,
				0.75 - math.abs(i) * 0.2,
				0.3,
				hair2,
				0,
				0,
				i * 8
			)
		end
		-- great horns
		pair("Fin", 1.35, 3.35, -1.7, 1.0, 0.55, 0.55, BONE, 0, 0, 8)
		pair("Fin", 2.0, 3.8, -1.75, 0.5, 1.0, 0.5, BONE, 0, 0, -14)
		pair("Fin", 2.05, 4.5, -1.85, 0.36, 0.8, 0.36, BONE, 0, 0, 16)
		pair("Glow", 1.9, 4.98, -1.9, 0.26, 0.4, 0.26, BLOOD, 0, 0, 24)
		tail(2.7, 2.7, 1.1, hair2, LAVA, hair)
	end

	function MODELS.RiftSpider()
		chunk(0, 1.85, -0.7, 2.0, 1.4, 1.8, ASH)
		chunk(0, 2.5, 1.35, 2.9, 2.5, 2.7, BLACK)
		-- the rift: a torn hourglass on its back
		box("Glow", 0, 3.72, 1.1, 1.1, 0.2, 0.4, BLOOD, -6)
		box("Glow", 0, 3.74, 1.45, 0.4, 0.2, 0.6, "#FFD0D8")
		box("Glow", 0, 3.72, 1.8, 1.1, 0.2, 0.4, BLOOD, 6)
		pair("Glow", 1.46, 2.6, 1.1, 0.1, 1.2, 0.22, BLOOD, 24)
		pair("Glow", 1.46, 2.4, 1.6, 0.1, 0.9, 0.2, LAVA, -24)
		-- two big eyes, four small ones, fangs
		face(0.44, 1.95, -1.62, { eye = 0.48, color = BLOOD, cheek = false })
		pair("Glow", 0.3, 2.5, -1.5, 0.22, 0.22, 0.14, LAVA)
		pair("Glow", 0.72, 2.45, -1.45, 0.18, 0.18, 0.14, LAVA)
		pair("Fin", 0.3, 1.2, -1.65, 0.28, 0.6, 0.3, BONE)
		-- eight legs, high knees, burning feet
		for i, q in { { -1.35, 32 }, { -0.85, 10 }, { -0.35, -12 }, { 0.1, -34 } } do
			local z = q[1] + (i - 2.5) * 0.35
			pair("Fin", 1.6, 2.5, z, 1.6, 0.34, 0.36, BLACK, 0, q[2], 38)
			pair("Fin", 2.6, 1.65, z + (i - 2.5) * 0.3, 0.32, 2.8, 0.34, ASH, 0, 0, 12)
			pair("Glow", 2.92, 0.3, z + (i - 2.5) * 0.3, 0.3, 0.6, 0.3, BLOOD, 0, 0, 12)
		end
		tail(2.4, 2.85, 0.85, ASH, BLOOD, BLACK)
	end

	function MODELS.NightmareStallion()
		local hy, hz, fz = quad({
			body = BLACK,
			belly = ASH,
			hoof = LAVA,
			w = 1.6,
			h = 1.5,
			l = 2.9,
			leg = 1.5,
			head = 1.35,
			neck = 1.15,
			fin = BLOOD,
			tip = LAVA,
		})
		box("Body", 0, hy - 0.3, fz - 0.3, 0.95, 0.75, 0.95, ASH)
		pair("Glow", 0.26, hy - 0.2, fz - 0.79, 0.18, 0.2, 0.08, LAVA)
		face(0.44, hy + 0.2, fz - 0.02, { eye = 0.38, color = BLOOD, cheek = false, brow = BONE })
		pair("Fin", 0.4, hy + 0.85, hz + 0.1, 0.28, 0.55, 0.26, BLACK, 0, 0, -8)
		-- a broken horn of bone
		box("Fin", 0, hy + 0.95, fz + 0.15, 0.32, 0.8, 0.32, BONE, -24)
		box("Glow", 0, hy + 1.4, fz - 0.05, 0.2, 0.5, 0.2, BLOOD, -24)
		-- mane and tail burn
		for i = 0, 4 do
			box(
				"Glow",
				0,
				hy + 0.75 - i * 0.52,
				hz + 0.55 + i * 0.12,
				0.42,
				0.8,
				0.6,
				if i % 2 == 0 then BLOOD else LAVA,
				34
			)
			box(
				"Glow",
				0,
				hy + 1.1 - i * 0.52,
				hz + 0.95 + i * 0.12,
				0.26,
				0.6,
				0.3,
				if i % 2 == 0 then LAVA else "#FFD27A",
				34
			)
		end
		-- fire over the hooves
		for _, z in { -0.78, 0.96 } do
			pair("Glow", 0.52, 0.55, z + 0.24, 0.6, 0.5, 0.24, BLOOD, 24)
			pair("Glow", 0.8, 0.62, z, 0.14, 0.6, 0.4, LAVA)
		end
		for i = 0, 2 do
			pair(
				"Glow",
				0.81,
				2.0 + (i % 2) * 0.32,
				-0.4 + i * 0.6,
				0.08,
				0.14,
				0.7,
				BLOOD,
				if i % 2 == 0 then 28 else -28
			)
		end
	end

	function MODELS.DoomMantis()
		local b, b2 = "#3B1530", "#5E1E45"
		-- upright chest, long back
		box("Body", 0, 2.5, -0.35, 1.1, 2.6, 1.0, b, -14)
		box("Glow", 0, 2.6, -0.92, 0.42, 0.42, 0.14, BLOOD, -14, 0, 45)
		chunk(0, 1.5, 1.25, 1.5, 1.2, 2.6, b2)
		-- wide head, eyes on the corners
		chunk(0, 4.35, -0.85, 2.0, 1.15, 1.1, b2)
		box("Body", 0, 3.75, -1.0, 0.9, 0.6, 0.8, b)
		pair("Eye", 0.92, 4.6, -1.05, 0.75, 0.95, 0.9, BLOOD, 0, 0, -14)
		pair("Eye", 0.86, 4.6, -1.52, 0.24, 0.5, 0.1, INK)
		pair("Eye", 0.76, 4.86, -1.54, 0.2, 0.2, 0.1, WHITE)
		pair("Fin", 0.24, 3.45, -1.35, 0.2, 0.4, 0.24, BONE, 0, 0, 12)
		pair("Fin", 0.45, 5.35, -1.1, 0.14, 1.1, 0.14, b, -20, 0, -24)
		pair("Glow", 0.7, 5.9, -1.3, 0.24, 0.24, 0.24, LAVA)
		-- scythes
		pair("Body", 0.95, 3.0, -0.9, 0.42, 0.42, 1.3, b2, 24, -24)
		pair("Body", 1.35, 3.3, -1.75, 0.46, 1.5, 0.46, b, 16)
		pair("Fin", 1.35, 4.1, -2.35, 0.3, 0.5, 1.4, BONE, -14)
		pair("Fin", 1.35, 3.6, -3.05, 0.24, 1.3, 0.42, BONE, -16)
		pair("Glow", 1.35, 3.2, -2.75, 0.14, 1.5, 0.16, BLOOD, -30)
		-- legs
		for i, z in { 0.35, 1.7 } do
			pair("Fin", 1.15, 1.5, z, 1.1, 0.26, 0.28, b, 0, i * 14 - 20, 26)
			pair("Fin", 1.75, 0.85, z + (i - 1.5) * 0.4, 0.26, 1.8, 0.28, b2, 0, 0, 10)
		end
		-- wing cases and torn wings
		pair("Fin", 0.62, 2.3, 1.5, 0.9, 0.2, 2.9, b, 10, -12, -10)
		pair("Glow", 0.62, 2.42, 1.5, 0.16, 0.16, 2.3, BLOOD, 10, -12, -10)
		pair("Fin", 1.5, 2.65, 1.9, 1.7, 0.14, 1.6, "#8A2A55", 12, -26, 14)
		tail(1.5, 2.75, 0.85, b2, BLOOD, b2)
	end

	function MODELS.RagnarokBull()
		local b = "#2A1C22"
		-- a mountain of shoulders
		chunk(0, 2.6, 0.7, 2.5, 2.1, 3.0, b)
		chunk(0, 3.15, -0.6, 3.3, 2.6, 2.1, ASH)
		legs(1.05, { -0.7 }, 1.8, 1.0, b, BLOOD)
		legs(0.85, { 1.7 }, 1.6, 0.85, b, BLOOD)
		chunk(0, 2.95, -2.15, 1.9, 1.7, 1.5, b)
		box("Body", 0, 2.4, -3.05, 1.35, 0.9, 0.7, "#5B3A40")
		pair("Glow", 0.34, 2.55, -3.42, 0.26, 0.26, 0.08, LAVA)
		box("Fin", 0, 1.98, -3.46, 0.7, 0.18, 0.18, GOLD)
		pair("Fin", 0.32, 2.2, -3.46, 0.17, 0.5, 0.18, GOLD)
		face(0.56, 3.15, -2.92, { eye = 0.42, color = BLOOD, cheek = false, brow = BONE })
		-- horns sweep forward and burn at the tips
		pair("Fin", 1.3, 3.75, -2.1, 1.1, 0.62, 0.62, BONE, 0, 14, 14)
		pair("Fin", 1.95, 4.02, -2.62, 0.56, 0.58, 1.2, BONE, 14, 4)
		pair("Fin", 1.85, 4.45, -3.45, 0.4, 0.45, 0.9, BONE, 30, -8)
		pair("Glow", 1.78, 4.8, -3.95, 0.28, 0.32, 0.5, LAVA, 36, -8)
		-- cracks full of lava, spikes on the shoulders
		for i, q in { { 3.4, -0.9, 30 }, { 3.0, -0.35, -34 }, { 2.6, -0.8, 30 } } do
			pair("Glow", 1.67, q[1], q[2], 0.08, 0.18, 0.95, if i == 2 then LAVA else BLOOD, q[3])
		end
		pair("Glow", 1.27, 2.7, 1.2, 0.08, 0.16, 1.1, LAVA, -24)
		box("Glow", 0, 4.46, -0.6, 0.2, 0.12, 1.5, BLOOD, 0, 18)
		for i = 0, 1 do
			pair("Fin", 0.95, 4.55, -1.0 + i * 0.9, 0.44, 0.9, 0.44, BONE, 10, 0, -20)
		end
		pair("Fin", 1.15, 3.25, -1.95, 0.5, 0.36, 0.3, b, 0, 0, -20)
		tail(2.9, 2.5, 1.15, ASH, LAVA, b)
	end

	function MODELS.ApocalypseDragon()
		local b, belly = "#2B1A30", "#7A1F35"
		-- sits upright, a furnace in its chest
		chunk(0, 2.3, 0.35, 2.4, 2.9, 2.0, b)
		for i = 0, 3 do
			box(
				"Glow",
				0,
				1.3 + i * 0.62,
				-0.72,
				1.5 - math.abs(i - 1.5) * 0.18,
				0.42,
				0.26,
				if i % 2 == 0 then BLOOD else LAVA
			)
			box("Fin", 0, 1.6 + i * 0.62, -0.72, 1.56, 0.18, 0.32, belly)
		end
		pair("Body", 1.05, 0.85, -0.1, 1.05, 1.5, 1.6, b)
		pair("Fin", 1.05, 0.25, -0.85, 1.05, 0.5, 0.9, ASH)
		pair("Body", 1.35, 2.75, -0.6, 0.55, 0.6, 1.3, b, -20, 10)
		pair("Fin", 1.25, 2.45, -1.3, 0.6, 0.4, 0.5, BONE)
		box("Body", 0, 4.0, -0.1, 1.2, 1.0, 1.1, b, -10)
		-- head
		chunk(0, 5.0, -0.6, 2.0, 1.45, 1.7, b)
		box("Body", 0, 4.72, -1.75, 1.35, 0.6, 1.0, ASH)
		box("Glow", 0, 4.34, -1.6, 1.1, 0.22, 0.9, LAVA)
		box("Body", 0, 4.12, -1.6, 1.15, 0.28, 0.9, b)
		pair("Eye", 0.48, 4.42, -2.2, 0.2, 0.34, 0.16, WHITE)
		pair("Glow", 0.34, 4.86, -2.27, 0.2, 0.16, 0.08, BLOOD)
		face(0.62, 5.25, -1.46, { eye = 0.42, color = BLOOD, cheek = false, brow = BONE })
		-- a crown of horns
		pair("Fin", 0.8, 5.95, -0.1, 0.4, 1.1, 0.4, BONE, 30, 0, -22)
		pair("Fin", 1.08, 6.6, 0.4, 0.26, 0.6, 0.26, BLOOD, 40, 0, -14)
		pair("Fin", 0.32, 5.95, -0.6, 0.28, 0.7, 0.28, BONE, 8, 0, -8)
		batWings(1.0, 3.6, 0.8, 1.55, BONE, "#8F1D38", belly)
		tube(5, 1.1, 0.5, function(u: number)
			return math.sin(u * 2.6) * 0.9, 0.7 + u * 0.7, 1.4 + u * 2.6
		end, b)
		box("Glow", 0.5, 1.75, 4.3, 0.35, 1.1, 0.9, BLOOD, -20)
	end

	function MODELS.TheEnd()
		-- a hungry black sun; what it has not eaten yet still circles it
		local core = "#0E0A14"
		chunk(0, 3.5, 0.2, 3.5, 3.5, 3.3, core)
		box("Body", 0, 3.5, 0.2, 2.9, 3.9, 2.7, core)
		box("Glow", 0, 3.5, 0.75, 4.3, 4.3, 0.2, BLOOD, 0, 0, 22)
		box("Glow", 0, 3.5, 0.8, 4.3, 4.3, 0.2, LAVA, 0, 0, 67)
		-- white eyes, a jagged grin
		pair("Glow", 0.78, 4.1, -1.5, 0.75, 0.85, 0.14, WHITE, 0, 0, -10)
		pair("Eye", 0.7, 4.02, -1.6, 0.3, 0.46, 0.14, core)
		pair("Eye", 0.86, 4.78, -1.56, 1.1, 0.24, 0.16, BLOOD, 0, 0, 20)
		box("Glow", 0, 3.05, -1.48, 2.0, 0.62, 0.14, BLOOD)
		for i = 0, 3 do
			box("Eye", -0.72 + i * 0.48, 3.24, -1.58, 0.3, 0.3, 0.12, core, 0, 0, 45)
			box("Eye", -0.48 + i * 0.48 - 0.24, 2.82, -1.58, 0.3, 0.3, 0.12, core, 0, 0, 45)
		end
		-- the burning ring
		ring(2.75, 0.2, 3.1, 14, 0.46, LAVA, -18)
		ring(2.75, 0.2, 2.6, 10, 0.26, "#FFE0A8", -18)
		-- broken pieces of the world
		for i, q in
			{ { -2.3, 5.5, -0.4, 0.9 }, { 2.4, 5.7, 0.6, 0.75 }, { -2.4, 1.2, -0.7, 0.7 }, { 2.3, 1.1, -0.5, 0.9 } }
		do
			box("Fin", q[1], q[2], q[3], q[4], q[4] * 0.6, q[4], "#6B5A52", 14 * i, 25 * i, 10)
			box(
				"Fin",
				q[1],
				q[2] + q[4] * 0.36,
				q[3],
				q[4],
				q[4] * 0.24,
				q[4],
				if i % 2 == 0 then "#4FA35A" else "#3E8FD0",
				14 * i,
				25 * i,
				10
			)
		end
		-- a tail of smoke that keeps it in the water
		box("Fin", 0, 1.1, 0.4, 1.9, 1.0, 1.7, core)
		box("Fin", 0, 0.5, 0.7, 1.1, 0.8, 1.1, ASH)
		box("Glow", 0, 0.12, 1.0, 0.5, 0.4, 0.6, BLOOD)
	end

	return MODELS
end
