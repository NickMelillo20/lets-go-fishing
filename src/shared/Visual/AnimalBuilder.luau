--!strict
-- Builds an ocean animal Model. Sculpted animals come from ReplicatedStorage.AnimalModels (made by
-- tools/blender/build_animals.py: meshes Body, Fin, Eye and Glow with painted colors and swim bones).
-- An animal without a sculpted model is drawn from its Config/Species `look`: a body plan (fish, shark,
-- ray, jelly...) made of soft ellipsoid parts, colored from the look. The head points at -Z (LookVector).
-- Parts are welded to an anchored, invisible Root at y = 0, so in the world one CFrame write on Root
-- moves the whole animal. In a ViewportFrame (no physics) use PivotTo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = script.Parent.Parent
local Shines = require(Shared.Config.Shines)
local Species = require(Shared.Config.Species)
local Christmas = require(Shared.Config.Christmas)
local BlockModels = require(script.Parent.BlockModels)

type Style = { color: Color3?, tint: number?, material: Enum.Material?, reflectance: number?, transparency: number? }

local MUTATION_STYLE: { [string]: Style } = {
	Golden = { color = Color3.fromHex("#FFC83D"), tint = 0.75, material = Enum.Material.Metal, reflectance = 0.25 },
	Diamond = { color = Color3.fromHex("#9FF3FF"), tint = 0.7, material = Enum.Material.Glass, transparency = 0.1 },
	Neon = { material = Enum.Material.Neon },
	Glitched = { color = Color3.fromHex("#00FFEE"), tint = 0.5, material = Enum.Material.ForceField },
}

local HUES: { [string]: { from: number, span: number } } = { -- the part of the color wheel a rainbow tier cycles
	Prismatic = { from = 0, span = 1 },
	Celestial = { from = 0.47, span = 0.13 },
	Cosmic = { from = 0.7, span = 0.15 },
}

local shineById: { [string]: any } = {}
for _, s in Shines do
	shineById[s.id] = s
end

local speciesById: { [string]: any } = {}
for _, s in Species do
	speciesById[s.id] = s
end
for _, s in Christmas.species do
	speciesById[s.id] = s
end

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.fromHex("#111111")

type Ctx = {
	add: (name: string, size: Vector3, cf: CFrame, color: Color3, kind: string?) -> BasePart,
	look: any,
	body: Color3,
	accent: Color3,
	fin: Color3,
}

local function rad(d: number): number
	return math.rad(d)
end

-- Two eyes (white + pupil) at +-x, looking forward/sideways.
local function eyes(c: Ctx, x: number, y: number, z: number, r: number)
	for _, sx in { -1, 1 } do
		c.add("Eye", Vector3.new(r, r, r), CFrame.new(sx * x, y, z), WHITE)
		c.add("Eye", Vector3.one * r * 0.55, CFrame.new(sx * (x + r * 0.3), y, z - r * 0.15), BLACK)
	end
end

local function fishBody(c: Ctx, w: number, h: number, l: number, cy: number)
	local look = c.look
	c.add("Body", Vector3.new(w, h, l), CFrame.new(0, cy, 0), c.body)
	c.add("Belly", Vector3.new(w * 0.86, h * 0.6, l * 0.82), CFrame.new(0, cy - h * 0.18, -l * 0.04), c.accent)
	-- tapered tail stalk: blends the body into the tail so the silhouette curves instead of stacking blobs
	c.add("Body", Vector3.new(w * 0.5, h * 0.5, l * 0.42), CFrame.new(0, cy + h * 0.02, l * 0.4), c.body)
	eyes(c, w * 0.36, cy + h * 0.14, -l * 0.3, math.min(w, h) * 0.38)
	-- chunky lens-shaped fins (thick ellipsoids, no thin slivers): forked tail, dorsal, pectorals
	for _, sy in { -1, 1 } do
		c.add(
			"Fin",
			Vector3.new(0.24, h * 0.75, l * 0.34),
			CFrame.new(0, cy + sy * h * 0.22, l * 0.62) * CFrame.Angles(rad(sy * 34), 0, 0),
			c.fin
		)
	end
	c.add(
		"Fin",
		Vector3.new(0.24, h * 0.55, l * 0.55),
		CFrame.new(0, cy + h * 0.44, l * 0.08) * CFrame.Angles(rad(-12), 0, 0),
		c.fin
	)
	for _, sx in { -1, 1 } do
		c.add(
			"Fin",
			Vector3.new(0.2, h * 0.36, l * 0.28),
			CFrame.new(sx * w * 0.5, cy - h * 0.12, -l * 0.04) * CFrame.Angles(rad(-20), 0, rad(sx * 32)),
			c.fin
		)
	end
	local n = look.stripes or 0
	for i = 1, n do
		local z = -l * 0.32 + (i - 1) * (l * 0.62 / math.max(1, n - 1))
		c.add("Accent", Vector3.new(w * 1.04, h * 1.02, l * 0.08), CFrame.new(0, cy, z), c.accent)
	end
	if look.spots then
		for i = 1, 6 do
			local sx = if i % 2 == 0 then 1 else -1
			c.add(
				"Accent",
				Vector3.one * h * 0.14,
				CFrame.new(sx * w * 0.47, cy + ((i % 3) - 1) * h * 0.2, -l * 0.2 + (i // 2) * l * 0.18),
				c.fin
			)
		end
	end
	if look.dots then
		for i = 1, 5 do
			for _, sx in { -1, 1 } do
				c.add(
					"Glow",
					Vector3.one * h * 0.1,
					CFrame.new(sx * w * 0.44, cy - h * 0.3, -l * 0.3 + i * l * 0.12),
					c.accent,
					"neon"
				)
			end
		end
	end
end

local PLANS: { [string]: (Ctx) -> () } = {}

function PLANS.fish(c: Ctx)
	local w, h, l = 0.9, 1.2, 2.2
	if c.look.long then
		w, h, l = 0.75, 0.85, 3.1
	end
	if c.look.fat then
		w, h, l = 1.3, 1.5, 2.4
	end
	fishBody(c, w, h, l, 1.2)
end

function PLANS.tang(c: Ctx)
	fishBody(c, 0.6, 1.9, 1.8, 1.4)
end

function PLANS.lionfish(c: Ctx)
	fishBody(c, 0.9, 1.1, 2.1, 1.3)
	for i = -4, 4 do -- fan of venomous spines
		local color = if i % 2 == 0 then c.accent else c.body
		c.add("Fin", Vector3.new(0.07, 1.3, 0.07), CFrame.new(0, 2.2, i * 0.2) * CFrame.Angles(rad(i * 9), 0, 0), color)
	end
	for _, sx in { -1, 1 } do
		for i = -2, 2 do
			c.add(
				"Fin",
				Vector3.new(0.06, 1.2, 0.3),
				CFrame.new(sx * 0.75, 1.1, i * 0.18) * CFrame.Angles(rad(i * 14), 0, rad(sx * 55)),
				if i % 2 == 0 then c.accent else c.fin
			)
		end
	end
end

function PLANS.puffer(c: Ctx)
	local r = 1.6
	c.add("Body", Vector3.new(r, r, r * 1.05), CFrame.new(0, 1.2, 0), c.body)
	c.add("Belly", Vector3.new(r * 0.9, r * 0.6, r * 0.9), CFrame.new(0, 0.95, 0), c.accent)
	eyes(c, r * 0.32, 1.45, -r * 0.36, 0.45)
	c.add("Fin", Vector3.new(0.1, 0.6, 0.45), CFrame.new(0, 1.2, r * 0.6), c.fin)
	local center = Vector3.new(0, 1.2, 0)
	for i = 1, 16 do
		local a, b = (i / 16) * math.pi * 2, (i % 4 - 1.5) * 0.45
		local dir = Vector3.new(math.cos(a) * math.cos(b), math.sin(b), math.sin(a) * math.cos(b))
		local pos = center + dir * r * 0.52
		c.add("Spike", Vector3.new(0.12, 0.12, 0.42), CFrame.lookAt(pos, pos + dir), c.fin)
	end
end

function PLANS.seahorse(c: Ctx)
	c.add("Body", Vector3.new(0.6, 0.6, 0.75), CFrame.new(0, 3.0, 0), c.body) -- head
	c.add("Body", Vector3.new(0.22, 0.22, 0.65), CFrame.new(0, 2.95, -0.55), c.body) -- snout
	eyes(c, 0.24, 3.1, -0.1, 0.22)
	local segments = {
		{ 0.75, 2.45, 0.15 },
		{ 0.8, 1.9, 0.25 },
		{ 0.7, 1.4, 0.2 },
		{ 0.55, 0.95, 0.05 },
		{ 0.4, 0.6, -0.1 },
	}
	for i, s in segments do
		c.add("Body", Vector3.new(s[1] * 0.85, 0.65, s[1]), CFrame.new(0, s[2], s[3]), c.body)
		c.add("Accent", Vector3.new(s[1] * 0.9, 0.12, s[1] * 1.02), CFrame.new(0, s[2] + 0.2, s[3]), c.accent)
		if c.look.leafy and i <= 4 then
			for _, sx in { -1, 1 } do
				c.add(
					"Fin",
					Vector3.new(0.08, 0.5, 0.35),
					CFrame.new(sx * 0.45, s[2], s[3]) * CFrame.Angles(0, 0, rad(sx * 50)),
					c.fin
				)
			end
		end
	end
	for i = 1, 4 do -- curled tail
		local a = i * 0.9
		c.add(
			"Body",
			Vector3.one * (0.34 - i * 0.05),
			CFrame.new(0, 0.45 - math.sin(a) * 0.25, -0.2 + math.cos(a) * 0.3),
			c.body
		)
	end
	c.add("Fin", Vector3.new(0.08, 0.6, 0.45), CFrame.new(0, 1.9, 0.6), c.fin)
end

function PLANS.shark(c: Ctx)
	local w, h, l = 1.0, 1.0, 3.4
	if c.look.long then
		w, h, l = 0.8, 0.8, 4.2
	end
	if c.look.fat then
		w, h, l = 1.4, 1.3, 3.6
	end
	local cy = 1.2
	c.add("Body", Vector3.new(w, h, l), CFrame.new(0, cy, 0), c.body)
	c.add("Belly", Vector3.new(w * 0.85, h * 0.5, l * 0.85), CFrame.new(0, cy - h * 0.22, -l * 0.03), c.accent)
	c.add("Body", Vector3.new(w * 0.6, h * 0.55, l * 0.3), CFrame.new(0, cy - h * 0.05, -l * 0.48), c.body) -- snout
	eyes(c, w * 0.4, cy + h * 0.12, -l * 0.33, 0.2)
	c.add(
		"Fin",
		Vector3.new(0.14, h * 1.1, l * 0.22),
		CFrame.new(0, cy + h * 0.75, -l * 0.02) * CFrame.Angles(rad(-25), 0, 0),
		c.fin
	)
	c.add(
		"Fin",
		Vector3.new(0.12, h * 1.3, l * 0.16),
		CFrame.new(0, cy + h * 0.45, l * 0.58) * CFrame.Angles(rad(-35), 0, 0),
		c.fin
	)
	c.add(
		"Fin",
		Vector3.new(0.12, h * 0.7, l * 0.13),
		CFrame.new(0, cy - h * 0.3, l * 0.56) * CFrame.Angles(rad(35), 0, 0),
		c.fin
	)
	for _, sx in { -1, 1 } do
		c.add(
			"Fin",
			Vector3.new(w * 0.9, 0.1, l * 0.15),
			CFrame.new(sx * w * 0.75, cy - h * 0.3, -l * 0.1) * CFrame.Angles(0, rad(sx * -20), rad(sx * -25)),
			c.fin
		)
	end
	if c.look.hammer then
		c.add("Body", Vector3.new(w * 2.3, h * 0.3, l * 0.13), CFrame.new(0, cy + h * 0.05, -l * 0.56), c.body)
	end
	if c.look.spots then
		for i = 1, 8 do
			local sx = if i % 2 == 0 then 1 else -1
			c.add("Accent", Vector3.one * 0.22, CFrame.new(sx * w * 0.45, cy + 0.15, -l * 0.3 + i * l * 0.08), c.fin)
		end
	end
end

function PLANS.ray(c: Ctx)
	local cy = 1
	c.add("Body", Vector3.new(3.4, 0.35, 2.2), CFrame.new(0, cy, 0), c.body)
	c.add("Belly", Vector3.new(3.0, 0.2, 1.9), CFrame.new(0, cy - 0.1, 0), c.accent)
	for _, sx in { -1, 1 } do
		c.add(
			"Accent",
			Vector3.new(1.1, 0.25, 0.6),
			CFrame.new(sx * 1.6, cy + 0.02, 0.35) * CFrame.Angles(0, rad(sx * 25), 0),
			c.fin
		)
		c.add("Fin", Vector3.new(0.22, 0.2, 0.6), CFrame.new(sx * 0.45, cy, -1.15), c.fin) -- head lobes
	end
	eyes(c, 0.45, cy + 0.18, -0.75, 0.22)
	c.add("Fin", Vector3.new(0.12, 0.12, 2.4), CFrame.new(0, cy, 2.2), c.fin) -- tail
end

function PLANS.eel(c: Ctx)
	local n = 9
	for i = 0, n - 1 do
		local t = i / (n - 1)
		local r = 0.6 - t * 0.38
		local pos = Vector3.new(math.sin(t * math.pi * 2) * 0.35, 1.1, -1.8 + i * 0.48)
		c.add(if i == 0 then "Body" else "Body", Vector3.new(r, r * 1.15, 0.75), CFrame.new(pos), c.body)
		c.add("Fin", Vector3.new(0.06, 0.3, 0.55), CFrame.new(pos + Vector3.new(0, r * 0.6, 0)), c.fin)
		if c.look.spots and i % 2 == 1 then
			c.add("Accent", Vector3.one * r * 0.35, CFrame.new(pos + Vector3.new(r * 0.45, 0.05, 0)), c.accent)
		end
	end
	c.add("Belly", Vector3.new(0.5, 0.25, 0.6), CFrame.new(0, 0.95, -1.95), c.accent) -- jaw
	eyes(c, 0.24, 1.3, -2.0, 0.2)
end

function PLANS.jelly(c: Ctx)
	local s = 1.6
	c.add("Body", Vector3.new(s, s * 0.7, s), CFrame.new(0, 2.6, 0), c.body, "ghost")
	c.add("Accent", Vector3.new(s * 0.55, s * 0.4, s * 0.55), CFrame.new(0, 2.6, 0), c.accent)
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		local pos = Vector3.new(math.cos(a) * s * 0.32, 1.5, math.sin(a) * s * 0.32)
		c.add(
			"Fin",
			Vector3.new(0.08, 1.9, 0.08),
			CFrame.new(pos) * CFrame.Angles(math.sin(a) * 0.2, 0, math.cos(a) * 0.2),
			c.fin,
			if c.look.glow then "neon" else nil
		)
	end
	for i = 1, 4 do -- frilly oral arms
		local a = i / 4 * math.pi * 2 + 0.4
		c.add("Accent", Vector3.new(0.22, 1.2, 0.22), CFrame.new(math.cos(a) * 0.15, 1.7, math.sin(a) * 0.15), c.accent)
	end
end

function PLANS.octopus(c: Ctx)
	c.add("Body", Vector3.new(1.3, 1.5, 1.35), CFrame.new(0, 2.1, 0.25) * CFrame.Angles(rad(-15), 0, 0), c.body)
	eyes(c, 0.42, 1.75, -0.45, 0.34)
	if c.look.spots then
		for i = 1, 6 do
			local a = i / 6 * math.pi * 2
			c.add(
				"Glow",
				Vector3.one * 0.22,
				CFrame.new(math.cos(a) * 0.6, 2.2 + math.sin(a) * 0.4, 0.3),
				c.accent,
				"neon"
			)
		end
	end
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		for k = 1, 3 do
			local pos = Vector3.new(0, 1.3, 0)
				+ dir * (0.35 + k * 0.38)
				- Vector3.new(0, k * 0.28 - (k == 3 and 0.25 or 0), 0)
			c.add("Body", Vector3.one * (0.42 - k * 0.09), CFrame.new(pos), if k == 3 then c.fin else c.body)
		end
	end
end

function PLANS.turtle(c: Ctx)
	local cy = 1.1
	c.add("Body", Vector3.new(1.9, 0.75, 2.3), CFrame.new(0, cy, 0), c.body)
	c.add("Belly", Vector3.new(1.75, 0.3, 2.1), CFrame.new(0, cy - 0.25, 0), c.accent)
	for i = 1, 5 do
		local x, z = ((i - 1) % 2 - 0.5) * 0.7, -0.7 + (i - 1) * 0.35
		if i == 5 then
			x, z = 0, 0
		end
		c.add("Accent", Vector3.new(0.6, 0.2, 0.6), CFrame.new(x, cy + 0.33, z), c.fin)
	end
	c.add("Body", Vector3.new(0.55, 0.5, 0.75), CFrame.new(0, cy + 0.05, -1.35), c.accent) -- head
	eyes(c, 0.22, cy + 0.15, -1.5, 0.16)
	for _, sx in { -1, 1 } do
		c.add(
			"Fin",
			Vector3.new(1.2, 0.12, 0.5),
			CFrame.new(sx * 1.2, cy - 0.1, -0.55) * CFrame.Angles(0, rad(sx * 30), rad(sx * -12)),
			c.accent
		)
		c.add(
			"Fin",
			Vector3.new(0.6, 0.1, 0.4),
			CFrame.new(sx * 0.85, cy - 0.15, 0.95) * CFrame.Angles(0, rad(sx * -30), 0),
			c.accent
		)
	end
end

function PLANS.whale(c: Ctx)
	local cy = 1.4
	c.add("Body", Vector3.new(1.7, 1.6, 4.4), CFrame.new(0, cy, 0), c.body)
	c.add("Belly", Vector3.new(1.4, 0.7, 3.8), CFrame.new(0, cy - 0.5, -0.2), c.accent)
	c.add("Body", Vector3.new(1.2, 1.1, 1.0), CFrame.new(0, cy - 0.1, 2.4), c.body) -- tail stock
	for _, sx in { -1, 1 } do
		c.add(
			"Fin",
			Vector3.new(1.3, 0.12, 0.7),
			CFrame.new(sx * 0.75, cy - 0.1, 3.05) * CFrame.Angles(0, rad(sx * 20), 0),
			c.fin
		)
		c.add(
			"Fin",
			Vector3.new(1.0, 0.1, 0.45),
			CFrame.new(sx * 0.95, cy - 0.45, -0.7) * CFrame.Angles(0, rad(sx * -25), rad(sx * -20)),
			c.fin
		)
	end
	eyes(c, 0.75, cy - 0.15, -1.3, 0.2)
end

function PLANS.squid(c: Ctx)
	local cy = 1.3
	c.add("Body", Vector3.new(0.9, 0.9, 2.3), CFrame.new(0, cy, -0.6), c.body)
	c.add("Fin", Vector3.new(1.6, 0.1, 0.7), CFrame.new(0, cy, -1.55), c.fin)
	c.add("Belly", Vector3.new(0.75, 0.7, 0.6), CFrame.new(0, cy, 0.65), c.accent) -- head
	eyes(c, 0.36, cy + 0.1, 0.6, 0.3)
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		local long = i == 2 or i == 6
		local len = if long then 2.6 else 1.6
		c.add(
			"Accent",
			Vector3.new(0.12, 0.12, len),
			CFrame.new(math.cos(a) * 0.25, cy + math.sin(a) * 0.25, 0.9 + len / 2)
				* CFrame.Angles(math.sin(a) * 0.15, math.cos(a) * 0.15, 0),
			if long then c.fin else c.body
		)
	end
end

function PLANS.angler(c: Ctx)
	local cy = 1.3
	c.add("Body", Vector3.new(1.5, 1.4, 1.7), CFrame.new(0, cy, 0), c.body)
	c.add("Belly", Vector3.new(1.3, 0.5, 1.1), CFrame.new(0, cy - 0.55, -0.45) * CFrame.Angles(rad(15), 0, 0), c.accent) -- jaw
	for i = -3, 3 do
		c.add("Eye", Vector3.new(0.08, 0.28, 0.08), CFrame.new(i * 0.16, cy - 0.3, -0.92), WHITE) -- teeth
	end
	eyes(c, 0.4, cy + 0.35, -0.6, 0.24)
	c.add("Fin", Vector3.new(0.1, 0.8, 0.5), CFrame.new(0, cy, 1.0), c.fin)
	c.add("Fin", Vector3.new(0.07, 1.2, 0.07), CFrame.new(0, cy + 1.0, -0.6) * CFrame.Angles(rad(-40), 0, 0), c.fin)
	local bulb = c.add("Glow", Vector3.one * 0.38, CFrame.new(0, cy + 1.45, -1.15), c.accent, "neon")
	local light = Instance.new("PointLight")
	light.Color = c.accent
	light.Range = 8
	light.Brightness = 2
	light.Parent = bulb
end

function PLANS.serpent(c: Ctx)
	local n = 11
	for i = 0, n - 1 do
		local t = i / (n - 1)
		local r = 0.85 - t * 0.55
		local pos =
			Vector3.new(math.sin(t * math.pi * 2.5) * 0.5, 1.4 + math.sin(t * math.pi * 1.5) * 0.35, -2.2 + i * 0.55)
		c.add("Body", Vector3.new(r, r, 0.85), CFrame.new(pos), c.body)
		c.add("Glow", Vector3.new(0.08, r * 0.8, 0.4), CFrame.new(pos + Vector3.new(0, r * 0.6, 0)), c.accent, "neon")
	end
	c.add("Body", Vector3.new(0.9, 0.75, 1.2), CFrame.new(0, 1.45, -2.6), c.body) -- head
	c.add("Belly", Vector3.new(0.7, 0.3, 0.9), CFrame.new(0, 1.15, -2.75), c.fin) -- jaw
	for _, sx in { -1, 1 } do
		c.add(
			"Fin",
			Vector3.new(0.1, 0.1, 0.9),
			CFrame.new(sx * 0.3, 1.95, -2.2) * CFrame.Angles(rad(35), rad(sx * 20), 0),
			c.fin
		)
		c.add("Glow", Vector3.one * 0.2, CFrame.new(sx * 0.32, 1.6, -3.05), c.accent, "neon") -- eyes
	end
end

local AnimalBuilder = { HUES = HUES }

-- speciesId from Config/Species. sizeScale from Config/Sizes. mutation id or nil.
function AnimalBuilder.build(speciesId: string, sizeScale: number?, mutation: string?): Model
	local sp = speciesById[speciesId]
	local look = sp.look
	local boxes = BlockModels.boxes(speciesId)
	-- block models are already 5-8 studs long: look.scale (made for the old sculpts) only adds a little
	local s = (sizeScale or 1) * (if boxes then math.min(look.scale or 1, 1.3) else look.scale or 1)
	local model = Instance.new("Model")
	model.Name = speciesId
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- clients get the bones together with the model

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CFrame = CFrame.new()
	root.Parent = model
	model.PrimaryPart = root
	model:SetAttribute("Plan", look.plan)
	model:SetAttribute("SizeScale", sizeScale or 1) -- AquariumLife maps it back to its Config/Sizes entry

	local style = if mutation then MUTATION_STYLE[mutation] else nil
	local rainbow = mutation == "Rainbow"
	local count = 0

	-- mutation look, then weld to the root
	local function finish(p: BasePart)
		count += 1
		if p.Name ~= "Eye" then
			if rainbow then
				p.Color = Color3.fromHSV((count * 0.13) % 1, 0.75, 1)
				p.Material = Enum.Material.Neon
			elseif style then
				if style.color then
					p.Color = p.Color:Lerp(style.color, style.tint or 1)
				end
				p.Material = style.material or p.Material
				p.Reflectance = style.reflectance or 0
				p.Transparency = math.max(p.Transparency, style.transparency or 0)
			end
		end
		p.Anchored = false
		p.Massless = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = p
		weld.Parent = p
		p.Parent = model
	end

	local function add(name: string, size: Vector3, cf: CFrame, color: Color3, kind: string?): BasePart
		local p = Instance.new("Part")
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		p.Name = name
		p.Size = size * s
		p.CFrame = CFrame.new(cf.Position * s) * cf.Rotation
		p.Color = color
		p.Material = if kind == "neon" or (look.glow and name == "Glow")
			then Enum.Material.Neon
			else Enum.Material.SmoothPlastic
		if look.ghost or kind == "ghost" then
			p.Transparency = if name == "Eye" then 0 else 0.4
		end
		finish(p)
		return p
	end

	if look.glow then -- Mythic / Secret: the animal lights its surroundings
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex(look.accent)
		light.Range = 10 * s
		light.Brightness = 0.4 -- more turns the animal and the sand around it white
		light.Parent = root
	end

	if boxes then -- block animals (Visual/Blocks): plain boxes, drawn in code
		for _, b in boxes do
			local p = Instance.new("Part")
			p.Name = b.name
			p.Size = Vector3.new(b.w, b.h, b.l) * s
			p.CFrame = CFrame.new(b.x * s, b.y * s, b.z * s) * CFrame.Angles(rad(b.rx), rad(b.ry), rad(b.rz))
			p.Color = Color3.fromHex(b.color)
			p.Material = if b.name == "Glow" then Enum.Material.Neon else Enum.Material.SmoothPlastic
			p.CastShadow = false -- dozens of small boxes per animal
			finish(p)
			if b.name ~= "Glow" and p.Material == Enum.Material.Neon then
				p.Material = Enum.Material.SmoothPlastic -- a mutation's Neon would flatten the boxes into one blob
			end
		end
		if speciesId == Christmas.tree then
			local sparkle = Instance.new("ParticleEmitter")
			sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			sparkle.Rate = 12
			sparkle.Lifetime = NumberRange.new(1.5, 2.5)
			sparkle.Speed = NumberRange.new(0.5, 1.5)
			sparkle.SpreadAngle = Vector2.new(180, 180)
			sparkle.LightEmission = 1
			sparkle.Size =
				NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 * s), NumberSequenceKeypoint.new(1, 0) })
			sparkle.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHex("#FF5C5C")),
				ColorSequenceKeypoint.new(0.5, Color3.fromHex("#FFE45C")),
				ColorSequenceKeypoint.new(1, Color3.fromHex("#5CFFB0")),
			})
			local at = Instance.new("Attachment")
			at.Position = Vector3.new(0, 2.5 * s, 0)
			at.Parent = root
			sparkle.Parent = at
			local snow = sparkle:Clone() -- soft snow around it
			snow.Color = ColorSequence.new(WHITE)
			snow.Rate = 8
			snow.Speed = NumberRange.new(2, 3.5)
			snow.Acceleration = Vector3.new(0, -3, 0)
			snow.Parent = at
		end
		return model
	end

	local models = ReplicatedStorage:FindFirstChild("AnimalModels")
	local sculpted = models and models:FindFirstChild(speciesId)
	if sculpted then
		local copy = sculpted:Clone() :: Model
		copy:ScaleTo(s) -- parts sit around the world origin, like the root
		for _, p in copy:GetChildren() do
			if p:IsA("MeshPart") then
				p.Material = if p.Name == "Glow" then Enum.Material.Neon else Enum.Material.SmoothPlastic
				if look.ghost and p.Name ~= "Eye" and p.Name ~= "Glow" then
					p.Transparency = 0.35
				end
				finish(p)
				if p.Name ~= "Glow" and p.Material == Enum.Material.Neon then
					p.Material = Enum.Material.SmoothPlastic -- a mutation's Neon would hide the sculpted detail
				end
			end
		end
		copy:Destroy()
		return model
	end

	local ctx: Ctx = {
		add = add,
		look = look,
		body = Color3.fromHex(look.body),
		accent = Color3.fromHex(look.accent),
		fin = Color3.fromHex(look.fin),
	};
	(PLANS[look.plan] or PLANS.fish)(ctx)
	if look.glow then
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") and (p.Name == "Accent" or p.Name == "Fin") then
				p.Material = Enum.Material.Neon
			end
		end
	end
	return model
end

-- Variant looks (Config/Shines): Shiny and Radiant get their color, shine and sparkles. Prismatic cycles the whole
-- rainbow, Celestial only blues, Cosmic only purples. Those three are tagged so AquariumLife can cycle its colors.
-- Highlights and particles only show in the 3D world; the palette change also shows in ViewportFrames.
function AnimalBuilder.applyShine(model: Model, shine: string?)
	if shine == nil or shine == "None" then
		return
	end
	local color = Color3.fromHex(shineById[shine].color)
	local hues = HUES[shine]
	model:SetAttribute("Shine", shine)
	local i = 0
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Root" and p.Name ~= "Eye" then
			i += 1
			if hues then
				p.Color = Color3.fromHSV(hues.from + hues.span * ((i * 0.11) % 1), 0.55, 1)
			else
				p.Color = p.Color:Lerp(color, if shine == "Radiant" then 0.65 else 0.4)
				p.Reflectance = 0.15
			end
		end
	end
	local root = model.PrimaryPart
	if root == nil then
		return
	end
	local hl = Instance.new("Highlight")
	hl.OutlineColor = color
	hl.FillColor = hl.OutlineColor
	hl.FillTransparency = if hues then 0.7 else 0.8
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = model
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Rate = if hues then 14 else 6
	emitter.Lifetime = NumberRange.new(0.8, 1.4)
	emitter.Speed = NumberRange.new(1, 2.5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0) })
	emitter.LightEmission = 1
	emitter.Color = if shine == "Prismatic"
		then ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("#FF5C5C")),
			ColorSequenceKeypoint.new(0.33, Color3.fromHex("#FFE45C")),
			ColorSequenceKeypoint.new(0.66, Color3.fromHex("#5CFFB0")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("#B05CFF")),
		})
		else ColorSequence.new(color)
	local att = Instance.new("Attachment")
	att.Position = Vector3.new(0, model:GetExtentsSize().Y / 2, 0)
	att.Parent = root
	emitter.Parent = att
end

return AnimalBuilder
