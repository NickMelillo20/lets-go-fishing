--!strict
-- Cube eggs that look like the animal inside (style: user reference 2026-12-22). Config/EggLooks gives each species
-- colors and words; this file turns them into boxes. Pure (no requires), so tests and tools can run it in Lune.
-- Unit = one cube: x and z from the middle, y = 0 at the bottom to 16 at the crown, face toward -Z.
-- A look is { color 1, color 2, ..., "words" }; a color that ends in ! glows; "word:3" paints it in color 3.
-- Boxes never cross the seam at y = 9, so everything with top = true can lift off when the egg opens.

export type Box = {
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	l: number,
	color: string,
	glow: boolean,
	top: boolean,
}
export type Look = { string }

local HEIGHT, SEAM, HALF = 16, 9, 7
local INK, WHITE, PINK = "#17181F", "#FFFFFF", "#FF9DB0"
local BULBS = { "#FF4B55!", "#FFD23F!", "#3DDC6B!", "#4FA3FF!", "#FF7BE5!" }

-- Cubes from the middle to the shell at height y (in cubes); the egg outline of build_egg.py.
local function radius(y: number): number
	local t = math.clamp((y - 8) / 8, -1, 1)
	return 6.05 * math.sqrt(1 - t * t) * (1 - 0.17 * t)
end

-- cell index i covers i .. i + 1
local function inside(i: number, y: number, k: number): boolean
	if y < 0 or y >= HEIGHT then
		return false
	end
	local r = radius(y + 0.5) + 0.15
	return (i + 0.5) ^ 2 + (k + 0.5) ^ 2 <= r * r
end

local function key(i: number, y: number, k: number): number
	return (i + 8) * 1024 + y * 32 + k + 8
end

-- The shape is the same for every egg: all cubes, and the ones you can see.
local SOLID: { [number]: boolean } = {}
local SHELL: { { x: number, y: number, z: number, at: number } } = {}
for y = 0, HEIGHT - 1 do
	for i = -HALF, HALF - 1 do
		for k = -HALF, HALF - 1 do
			if inside(i, y, k) then
				SOLID[key(i, y, k)] = true
				local buried = inside(i - 1, y, k)
					and inside(i + 1, y, k)
					and inside(i, y - 1, k)
					and inside(i, y + 1, k)
					and inside(i, y, k - 1)
					and inside(i, y, k + 1)
				if not buried then
					table.insert(SHELL, { x = i + 0.5, y = y + 0.5, z = k + 0.5, at = key(i, y, k) })
				end
			end
		end
	end
end

-- how far the shell reaches toward the viewer behind a w x h patch at (x, y) (positive number)
local function front(x: number, y: number, w: number, h: number): number
	local far = 0
	for i = math.floor(x - w / 2 + 0.2), math.ceil(x + w / 2 - 0.2) - 1 do
		for v = math.max(0, math.floor(y - h / 2 + 0.2)), math.min(HEIGHT, math.ceil(y + h / 2 - 0.2)) - 1 do
			for k = -HALF, -far - 1 do
				if inside(i, v, k) then
					far = -k
					break
				end
			end
		end
	end
	return far
end

-- Fixed places for spots, quills and bulbs: angle from the face in degrees, height. None sits on the eyes or mouth.
local PLACES = {
	{ 42, 13 },
	{ -75, 11 },
	{ 88, 7 },
	{ -38, 4 },
	{ 30, 2.5 },
	{ 145, 11.5 },
	{ 178, 5.5 },
	{ -128, 4.5 },
	{ -150, 12.5 },
	{ 112, 3 },
	{ -85, 6.5 },
	{ 180, 14 },
}
local function place(i: number): (number, number, number)
	local a, y = math.rad(PLACES[i][1]), PLACES[i][2]
	return math.sin(a) * radius(y), y, -math.cos(a) * radius(y)
end
local function blobs(size: number): (number, number, number) -> boolean
	return function(x, y, z)
		for i in PLACES do
			local px, py, pz = place(i)
			if (x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2 < size * size then
				return true
			end
		end
		return false
	end
end

-- Markings: which shell cubes a word paints (x, y, z = middle of the cube). Default color 2.
local PAINT: { [string]: (x: number, y: number, z: number) -> boolean } = {
	belly = function(x, y, z)
		return z < 0 and (x / 3.6) ^ 2 + ((y - 3.4) / 3.8) ^ 2 < 1
	end,
	mask = function(x, y, z)
		return z < 0 and ((math.abs(x) - 2) / 2.7) ^ 2 + ((y - 9.6) / 3) ^ 2 < 1
	end,
	face = function(x, y, z)
		return z < 0 and math.abs(x) < 4 and y > 6 and y < 13
	end,
	blaze = function(x, y, z)
		return z < 0 and math.abs(x) < 1 and y > 8
	end,
	bands = function(_, y)
		return (y > 3 and y < 5) or (y > 12 and y < 14)
	end,
	edges = function(_, y)
		return (y > 2 and y < 3) or (y > 5 and y < 6) or (y > 11 and y < 12) or (y > 14 and y < 15)
	end,
	belt = function(_, y)
		return y > 4 and y < 6
	end,
	rings = function(_, y)
		return math.floor(y) % 3 == 1
	end,
	stripes = function(x, y, z)
		return math.floor(y) % 3 == 1 and (math.abs(x) > 3 or z > 0) or (z < 1 and y > 13 and math.abs(x) < 1)
	end,
	candy = function(x, y, z)
		local around = math.atan2(x, -z) / math.pi * 8
		return (math.floor(around + y * 0.75 + 16)) % 4 < 2
	end,
	grooves = function(x, y, z)
		return z < 0 and y < 6 and math.floor(math.abs(x)) % 2 == 0
	end,
	ribs = function(x, y, z)
		return z < 0 and y < 6 and ((math.floor(y) % 2 == 0 and math.abs(x) < 4) or math.abs(x) < 1)
	end,
	dots = blobs(1.15),
	spots = blobs(1.75),
	patches = blobs(2.4),
	cap = function(x, y, z)
		return y > 13 or (y > 12 and (math.floor(x) + math.floor(z)) % 2 == 0)
	end,
	back = function(_, _, z)
		return z > 1
	end,
	base = function(x, y, z)
		return y < 3 or (y < 4 and (math.floor(x) + math.floor(z)) % 2 == 0)
	end,
	half = function(x, y, z)
		return y < 6 or (y < 7 and (math.floor(x) + math.floor(z)) % 2 == 0)
	end,
	veins = function(x, y, z)
		local lean = if z < 0 then math.floor(x) else math.floor(-x)
		return (math.floor(y) + lean) % 8 == 0 and (y < 6 or y > 12 or math.abs(x) > 4 or z > 0)
	end,
	ribbon = function(x, y, z)
		return math.abs(x) < 1 and (z > 0 or y < 6 or y > 12) or math.abs(z) < 1 or (y > 4 and y < 6)
	end,
}

type Add = (x: number, y: number, z: number, w: number, h: number, l: number, color: string) -> ()
type Kit = {
	add: Add,
	pair: Add, -- both sides
	-- on the front of the shell, sticking out by `out`
	plate: (x: number, y: number, w: number, h: number, out: number, color: string) -> (),
	plates: (x: number, y: number, w: number, h: number, out: number, color: string) -> (),
	color: (i: number) -> string,
}

local function eyes(k: Kit, layers: { { x: number, y: number, w: number, h: number, c: string } })
	local first = layers[1]
	local far = front(first.x, first.y, first.w, first.h)
	for i, at in layers do
		local out = 0.2 + i * 0.18
		k.pair(at.x, at.y, -far - out + 1, at.w, at.h, 2, at.c)
	end
end

-- a feather or tail fan behind the egg: tips in `tip`
local function fan(k: Kit, c: string, tip: string)
	for i, at in { { 0, 16.4, 5 }, { 3.2, 15.6, 4.6 }, { 6, 13.2, 4.6 }, { 8, 10.4, 2.6 } } do
		local add = if i == 1 then k.add else k.pair
		add(at[1], at[2], 3.4 + i * 0.1, 3, at[3], 1, c)
		add(at[1], at[2] + at[3] / 2 + 0.7, 3.4 + i * 0.1, 2.2, 1.6, 1.2, tip)
	end
end

-- Body parts. `c` = the color of "word:n" (default in DEFAULT).
local PARTS: { [string]: (k: Kit, c: string) -> () } = {
	-- eyes
	eyes = function(k)
		eyes(
			k,
			{ { x = 2.2, y = 10.4, w = 1.8, h = 2.6, c = INK }, { x = 1.85, y = 11.1, w = 0.8, h = 0.9, c = WHITE } }
		)
		k.plates(3.9, 8.7, 1.3, 0.7, 0.2, PINK)
	end,
	wide = function(k, c)
		eyes(k, {
			{ x = 2.1, y = 10.5, w = 3, h = 3.2, c = c },
			{ x = 1.8, y = 10.4, w = 1.5, h = 2.1, c = INK },
			{ x = 1.5, y = 11, w = 0.6, h = 0.7, c = WHITE },
		})
	end,
	angry = function(k, c)
		eyes(k, {
			{ x = 2.2, y = 10.3, w = 2.4, h = 2.4, c = c },
			{ x = 1.8, y = 10.2, w = 1, h = 1.8, c = INK },
		})
		k.plates(1.6, 11.9, 1.6, 0.8, 0.9, INK)
		k.plates(3.1, 12.5, 1.6, 0.8, 0.9, INK)
	end,
	skull = function(k, c)
		eyes(k, { { x = 2.3, y = 10.4, w = 2.6, h = 2.8, c = INK }, { x = 2.2, y = 10.3, w = 1.2, h = 1.4, c = c } })
		k.plate(0, 8.4, 1, 1, 0.2, INK)
		k.plate(0, 6.5, 5, 0.5, 0.25, INK)
		k.plates(1, 6.5, 0.5, 1.5, 0.3, INK)
		k.plates(2.4, 6.5, 0.5, 1.5, 0.3, INK)
	end,
	one = function(k, c)
		k.plate(0, 10.9, 4.6, 3.6, 0.4, WHITE)
		k.plate(0, 10.9, 3, 3, 0.6, c)
		k.plate(0, 10.9, 1.4, 2.4, 0.8, INK)
		k.plate(0.7, 11.8, 0.8, 0.8, 0.95, WHITE)
	end,
	sleepy = function(k, c)
		k.plates(2.3, 10.2, 2.2, 0.8, 0.4, c)
	end,
	hammer = function(k, c)
		k.pair(6.8, 10.6, -2.4, 5.4, 2.8, 2.6, c)
		k.pair(8, 10.7, -3.8, 1.6, 2.2, 0.5, INK)
		k.pair(7.8, 11.3, -4.1, 0.7, 0.7, 0.3, WHITE)
	end,
	third = function(k, c)
		k.plate(0, 13.3, 1.8, 1.6, 0.5, WHITE)
		k.plate(0, 13.3, 0.9, 1.2, 0.7, c)
	end,
	-- mouths and noses
	smile = function(k)
		k.plate(0, 7.6, 1.6, 0.6, 0.15, INK)
	end,
	lips = function(k, c)
		k.plate(0, 7.3, 3, 0.9, 0.8, c)
		k.plate(0, 6.3, 2.4, 0.8, 0.6, c)
	end,
	snout = function(k, c)
		k.plate(0, 7.3, 4, 2.6, 1.3, c)
		k.plates(0.9, 7.4, 0.7, 1.1, 1.4, INK)
	end,
	muzzle = function(k, c)
		k.plate(0, 7, 3.6, 2.4, 1.1, c)
		k.plate(0, 7.9, 1.6, 1, 1.5, INK)
		k.plate(0, 6.6, 0.4, 1.2, 1.7, INK)
	end,
	rednose = function(k, c)
		k.plate(0, 8, 2, 1.8, 2, c)
	end,
	beak = function(k, c)
		k.plate(0, 8, 2.4, 1, 2, c)
		k.plate(0, 7.1, 1.6, 0.8, 1.4, c)
	end,
	bigbeak = function(k, c)
		k.plate(0, 7.8, 2.6, 2, 2.6, c)
		k.plate(0, 6.6, 1.6, 1.4, 2.9, c)
	end,
	wattle = function(k, c)
		k.plate(0, 5.8, 1.2, 1.8, 1, c)
	end,
	teeth = function(k, c)
		k.plate(0, 6.2, 7, 2.6, 0.2, "#5A1020")
		for _, x in { 0.75, 2.25 } do
			k.plates(x, 6.7, 0.9, 1.6, 0.55, WHITE)
		end
		k.plate(0, 4.7, 7, 1.2, 1, c)
	end,
	fangs = function(k)
		k.plate(0, 7.4, 3.6, 0.6, 0.2, INK)
		k.plates(1.2, 6.6, 0.8, 1.4, 0.4, WHITE)
	end,
	tusks = function(k)
		k.plates(1.9, 5.4, 1, 3.4, 1.1, WHITE)
	end,
	bigtusks = function(k)
		k.plates(2.7, 6, 1.1, 1.6, 2.2, WHITE)
		k.pair(2.7, 6.9, -8, 1, 1.4, 1.6, WHITE)
	end,
	trunk = function(k, c)
		k.plate(0, 7.8, 2.2, 1.8, 1.5, c)
		k.plate(0, 5.8, 1.9, 2.6, 2.1, c)
		k.plate(0, 3.8, 1.7, 1.8, 3.4, c)
	end,
	whiskers = function(k, c)
		k.pair(4.6, 8, -5, 3, 0.4, 0.4, c)
		k.pair(4.6, 6.9, -5, 3, 0.4, 0.4, c)
	end,
	barbels = function(k, c)
		k.pair(4, 7, -5.4, 2.6, 0.8, 0.8, c)
		k.pair(5, 5.8, -5.4, 0.8, 2, 0.8, c)
	end,
	beard = function(k, c)
		k.plate(0, 6, 5, 2, 0.8, c)
		k.plate(0, 4.2, 3.4, 2, 1, c)
		k.plate(0, 2.8, 1.6, 1.4, 1.6, c)
	end,
	feelers = function(k, c)
		k.plate(0, 5, 1.2, 4.6, 1.3, c)
		k.plates(1.6, 5.4, 1.1, 3.6, 1, c)
		k.plates(3, 6, 1, 2.6, 0.7, c)
	end,
	carrot = function(k, c)
		k.plate(0, 8.2, 1.5, 1.4, 1.8, c)
		k.plate(0, 8, 0.8, 0.8, 3.2, c)
		for _, x in { 0.8, 2.3 } do
			k.plates(x, 5.9 + x * 0.3, 0.7, 0.7, 0.3, INK)
		end
	end,
	tongue = function(k, c)
		k.plate(0.6, 5.2, 1.3, 1.6, 1, c)
	end,
	gem = function(k, c)
		k.plate(0, 13.2, 1.4, 1.8, 0.4, c)
		k.plate(0, 13.2, 2.2, 0.8, 0.4, c)
	end,
	bolt = function(k, c)
		k.plate(0.7, 5, 1.2, 1.6, 0.35, c)
		k.plate(0, 3.9, 2.4, 0.8, 0.35, c)
		k.plate(-0.7, 2.8, 1.2, 1.6, 0.35, c)
	end,
	holdstar = function(k, c)
		k.plate(0, 4.4, 1.4, 3.8, 0.7, c)
		k.plate(0, 4.4, 3.8, 1.4, 0.7, c)
	end,
	-- ears
	cat = function(k, c)
		k.pair(3.2, 14.4, -0.8, 2.8, 2.4, 1.8, k.color(1))
		k.pair(3.7, 16, -0.8, 1.6, 1.4, 1.6, k.color(1))
		k.pair(3.3, 14.8, -1.8, 1.3, 1.6, 0.3, c)
	end,
	round = function(k, c)
		k.pair(4.3, 14, -0.4, 3, 3, 1.6, k.color(1))
		k.pair(4.3, 14, -1.3, 1.6, 1.6, 0.4, c)
	end,
	bunny = function(k, c)
		k.pair(2, 18, 0, 2, 6.4, 1.6, k.color(1))
		k.pair(2, 18, -0.9, 1, 4.8, 0.3, c)
	end,
	flop = function(k, c)
		k.pair(5.8, 11.6, -0.6, 1.6, 5, 3.4, c)
	end,
	side = function(k, c)
		k.pair(5.8, 12.4, -0.8, 3.4, 1.8, 1.6, c)
	end,
	bigears = function(k, c)
		k.pair(7.2, 11.6, 0, 4.4, 5, 1.2, k.color(1))
		k.pair(7.4, 11.6, -0.7, 2.8, 3.4, 0.4, c)
	end,
	fins = function(k, c)
		k.pair(6.4, 11.2, 0, 2, 3.8, 1, c)
		k.pair(7.6, 12, 0.2, 1.4, 1.8, 1, c)
	end,
	-- horns and hair
	horns = function(k, c)
		k.pair(2.8, 15.4, -0.6, 1.4, 3, 1.4, c)
	end,
	bull = function(k, c)
		k.pair(5.2, 13.8, 0, 3, 1.5, 1.5, c)
		k.pair(6.6, 15.4, 0, 1.4, 2.8, 1.4, c)
	end,
	ram = function(k, c)
		k.pair(4.8, 14, 0.4, 3, 2.2, 3, c)
		k.pair(6.4, 12.2, 1.4, 1.8, 4, 2.4, c)
		k.pair(6.5, 10.6, -0.8, 1.8, 1.8, 3, c)
	end,
	horn = function(k, c)
		k.add(0, 16.4, -1, 2, 1.6, 2, c)
		k.add(0, 17.8, -1, 1.5, 1.4, 1.5, WHITE)
		k.add(0, 19.3, -1, 1, 1.8, 1, c)
	end,
	nosehorn = function(k, c)
		k.plate(0, 8, 2, 1.8, 2, c)
		k.add(0, 9.7, -6.9, 1.2, 1.4, 1.2, c)
	end,
	antlers = function(k, c)
		k.pair(2.4, 17, 0, 1, 5, 1, c)
		k.pair(4, 17.4, 0, 2.8, 1, 1, c)
		k.pair(5.2, 19, 0, 1, 3, 1, c)
		k.pair(2.4, 20.2, 0, 1, 2, 1, c)
		k.pair(1.4, 19, 0, 1.6, 0.9, 0.9, c)
	end,
	dragon = function(k, c)
		k.pair(2.8, 15.2, 0.8, 1.5, 2.4, 1.5, c)
		k.pair(3, 16.6, 2.4, 1.3, 1.3, 3, c)
	end,
	comb = function(k, c)
		k.add(0, 16.4, -2, 1.5, 2, 1.5, c)
		k.add(0, 17, 0, 1.5, 3, 1.5, c)
		k.add(0, 16.2, 2, 1.5, 2.2, 1.5, c)
	end,
	spikes = function(k, c)
		k.add(0, 16.6, 0, 1.4, 2.2, 2, c)
		k.add(0, 14.6, 3.8, 1.4, 2.4, 2.2, c)
		k.add(0, 11, 5.8, 1.4, 2.6, 2.4, c)
		k.add(0, 6.6, 6.6, 1.4, 2.6, 2.2, c)
		k.add(0, 2.8, 5.8, 1.4, 2, 2, c)
	end,
	crest = function(k, c)
		k.add(0, 17.6, 0, 1.6, 4, 1.2, c)
		k.pair(1.9, 16.8, 0.3, 1.4, 3.4, 1.2, c)
		k.pair(3.6, 15.6, 0.5, 1.4, 2.8, 1.2, c)
	end,
	tuft = function(k, c)
		k.add(0, 16.2, -1, 2.6, 1.4, 2.6, c)
		k.add(0.4, 17.4, -0.4, 1.4, 1.6, 1.4, c)
	end,
	flame = function(k, c)
		k.add(0, 16.6, 0, 4.4, 2, 3, c)
		k.add(-0.5, 18.2, 0, 2.4, 2.4, 2, "#FFD23F!")
		k.add(1.3, 17.8, 0.3, 1.2, 1.8, 1.2, c)
	end,
	hair = function(k, c)
		k.add(0, 15.9, -1.4, 2.6, 2, 3, c)
		k.add(0, 15.2, 2.4, 2.6, 2.8, 3, c)
		k.add(0, 11.4, 5.4, 2.6, 4.6, 2.4, c)
		k.add(0, 7, 6.2, 2.6, 3.8, 1.8, c)
	end,
	mane = function(k, c)
		k.add(0, 15, -1.6, 8, 2.6, 3, c)
		k.pair(5.2, 12.8, -1.8, 2.4, 3.2, 3, c)
		k.pair(6.2, 10.2, -1.8, 1.8, 2.4, 3, c)
		k.pair(5.8, 7.4, -2.2, 2.2, 3.2, 3, c)
		k.pair(4.4, 5, -3.2, 2.6, 2.4, 2.6, c)
	end,
	snakes = function(k, c)
		for i, at in { { 0, 19 }, { 2.6, 17.6 }, { 5, 15.6 } } do
			local add = if i == 1 then k.add else k.pair
			add(at[1], at[2] - 2.4, 0, 1.3, 4, 1.3, k.color(1))
			add(at[1], at[2], -0.8, 1.9, 1.6, 2.8, c)
			add(at[1], at[2] + 0.2, -2.3, 1.2, 0.5, 0.3, INK)
		end
	end,
	heads = function(k, c)
		k.pair(5.4, 14, -0.4, 2, 3, 2, k.color(1))
		k.pair(6, 16.2, -1, 3.2, 2.8, 3.2, k.color(1))
		k.pair(6, 15.7, -3, 1.8, 1.2, 1.2, k.color(1))
		k.pair(5.3, 16.8, -2.7, 0.8, 1, 0.3, c)
		k.pair(6.7, 16.8, -2.7, 0.8, 1, 0.3, c)
	end,
	-- hats and things on top
	santa = function(k)
		k.add(0, 14.4, 0, 9.4, 1.8, 9.4, WHITE)
		k.add(0, 16.2, 0, 6.8, 2, 6.8, "#E8313A")
		k.add(0.8, 17.9, 0, 4.2, 1.8, 4.2, "#E8313A")
		k.add(3, 18.6, 0, 2, 2, 2, WHITE)
	end,
	hat = function(k, c)
		k.add(0, 14.4, 0, 9.4, 1.8, 9.4, k.color(4))
		k.add(0, 16.2, 0, 6.8, 2, 6.8, c)
		k.add(0.8, 17.9, 0, 4.2, 1.8, 4.2, c)
		k.add(3, 18.6, 0, 1.6, 1.6, 1.6, k.color(4))
	end,
	pirate = function(k)
		k.add(0, 14.4, 0, 13, 1.6, 8.4, "#1E1F29")
		k.add(0, 16.2, 0, 8.4, 2.6, 6, "#1E1F29")
		k.add(0, 15, -4.4, 9, 0.7, 0.4, "#FFC93C")
		k.add(0, 16.5, -3.2, 1.8, 1.6, 0.4, WHITE)
	end,
	patch = function(k)
		k.plates(2.2, 10.4, 2.4, 2.4, 0.6, INK)
		k.plate(0, 11.8, 9, 0.6, 0.3, INK)
	end,
	tophat = function(k, c)
		k.add(0, 14.4, 0, 10, 1.2, 10, INK)
		k.add(0, 17.4, 0, 6.6, 5, 6.6, INK)
		k.add(0, 15.7, 0, 7, 1.2, 7, c)
	end,
	crown = function(k, c)
		k.add(0, 14.6, 0, 7.8, 1.6, 7.8, c)
		k.add(0, 16.2, -3.3, 1.4, 1.8, 1.2, c)
		k.pair(3.3, 16.2, -3.3, 1.2, 1.8, 1.2, c)
		k.pair(3.3, 16.2, 3.3, 1.2, 1.8, 1.2, c)
		k.plate(0, 14.6, 1, 1, 0.9, "#FF4B8B!")
	end,
	halo = function(k, c)
		k.pair(3.2, 19, 0, 0.9, 0.9, 5.5, c)
		k.add(0, 19, -3.2, 5.6, 0.9, 0.9, c)
		k.add(0, 19, 3.2, 5.6, 0.9, 0.9, c)
	end,
	star = function(k, c)
		k.add(0, 18.4, 0, 1.6, 4.8, 1.6, c)
		k.add(0, 18.6, 0, 4.8, 1.6, 1.6, c)
	end,
	holly = function(k)
		k.pair(2, 16.2, 0, 3, 1, 2, "#1E9E4A")
		k.add(0, 16.6, 0, 1.6, 1.6, 1.6, "#E8313A")
	end,
	bow = function(k, c)
		k.pair(2.2, 17, 0, 3, 2.2, 2, c)
		k.add(0, 16.6, 0, 1.6, 1.6, 2.2, c)
	end,
	spout = function(k, c)
		k.add(0, 17, 0, 1.2, 2.6, 1.2, c)
		k.pair(1.7, 18.6, 0, 2.4, 1.2, 1.2, c)
		k.pair(2.7, 17.6, 0, 1, 1.4, 1.1, c)
	end,
	ship = function(k)
		k.add(0, 15.4, 0, 7, 1.8, 9, "#2C4A66")
		k.add(0, 19, 0, 0.9, 7, 0.9, "#4A3222")
		k.add(0, 19.6, -0.7, 5.6, 3.6, 0.6, WHITE)
	end,
	lure = function(k, c)
		k.add(0, 17.2, -0.6, 0.9, 3.6, 0.9, k.color(3))
		k.add(0, 18.8, -3, 0.9, 0.9, 5, k.color(3))
		k.add(0, 17.2, -5.6, 2.4, 2.6, 2.4, c)
	end,
	dorsal = function(k, c)
		k.add(0, 16.2, 0.4, 1.4, 2, 5, c)
		k.add(0, 17.8, 1.4, 1.4, 1.6, 2.8, c)
	end,
	-- sides, back and bottom
	sidefins = function(k, c)
		k.pair(6.8, 5.6, 0.2, 2.6, 2.8, 1.2, c)
		k.pair(8.4, 4.8, 0.4, 1.8, 1.8, 1.2, c)
	end,
	tail = function(k, c)
		k.add(0, 4.4, 7.2, 1.6, 2, 3, c)
		k.add(0, 6.4, 8.8, 1.6, 2.4, 1.8, c)
		k.add(0, 2.4, 8.8, 1.6, 2.2, 1.8, c)
	end,
	wings = function(k, c)
		k.pair(6.4, 6.2, 0.4, 1.6, 4.8, 5, c)
		k.pair(6.6, 3.4, 1.8, 1.4, 2, 3, c)
	end,
	bat = function(k, c)
		k.pair(7, 13, 2.4, 4.4, 1.4, 1.2, k.color(3))
		k.pair(9.8, 14.4, 2.4, 2.4, 1.6, 1.2, k.color(3))
		k.pair(6.6, 10.9, 2.6, 2.6, 3, 0.7, c)
		k.pair(8.6, 11.6, 2.6, 2, 2.4, 0.7, c)
		k.pair(10.4, 12.4, 2.6, 1.8, 3, 0.7, c)
	end,
	plumes = function(k, c)
		k.pair(7, 11.4, 2.4, 3.4, 3.6, 1.2, k.color(1))
		k.pair(9.2, 13.2, 2.6, 1.8, 3.4, 1.1, k.color(1))
		k.pair(9.4, 15.4, 2.6, 1.4, 1.6, 1, c)
		k.pair(7.4, 9.7, 2.9, 2.4, 1.2, 1, c)
	end,
	fan = function(k, c)
		fan(k, k.color(3), c)
	end,
	tails = function(k, c)
		fan(k, k.color(1), c)
	end,
	rays = function(k, c)
		k.add(0, 12.4, 4.4, 12.6, 1.8, 0.8, c)
		k.add(0, 13.4, 4.6, 9.6, 8.4, 0.8, c)
		k.add(0, 13.4, 4.8, 1.8, 11.4, 0.8, k.color(3))
		k.add(0, 12.4, 4.8, 15.4, 1.6, 0.8, k.color(3))
	end,
	moon = function(k, c)
		k.pair(7, 2, 1.4, 3, 2, 1.6, c)
		k.pair(8.2, 5, 1.4, 2, 4.4, 1.6, c)
		k.pair(7.6, 10.4, 1.4, 1.2, 2.6, 1.6, c)
		k.add(0, 0.6, 1.4, 12, 1.4, 1.6, c)
	end,
	arms = function(k, c)
		k.pair(4.9, 4.4, -3.6, 2.4, 2.4, 2.4, c)
	end,
	tentacles = function(k, c)
		for i = 0, 7 do
			local a = math.rad(22.5 + i * 45)
			local s, n = math.sin(a), -math.cos(a)
			k.add(s * 4.8, 1.8, n * 4.8, 2.2, 2.8, 2.2, k.color(1))
			k.add(s * 6.8, 0.7, n * 6.8, 2, 1.4, 2, c)
		end
	end,
	skirt = function(k, c)
		k.add(0, 4.6, 0, 12.6, 1.4, 9.4, c)
		k.add(0, 4.6, 0, 9.4, 1.4, 12.6, c)
	end,
	quills = function(k, c)
		for i in PLACES do
			local x, y, z = place(i)
			k.add(x * 1.06, y, z * 1.06, 1.3, 1.3, 1.3, c)
		end
	end,
	bulbs = function(k)
		for i in PLACES do
			local x, y, z = place(i)
			k.add(x * 1.03, y, z * 1.03, 1.2, 1.2, 1.2, BULBS[(i - 1) % #BULBS + 1])
		end
	end,
	feet = function(k, c)
		k.pair(2, 0.5, -3.4, 2.8, 1.2, 3.4, c)
	end,
}

-- colors of words written without ":n"
local DEFAULT: { [string]: number } =
	{ eyes = 1, comb = 3, beak = 3, bigbeak = 3, horns = 3, lure = 2, hat = 3, hair = 3 }

-- Words the config may use, for the test.
local function known(word: string): boolean
	return PAINT[word] ~= nil or PARTS[word] ~= nil
end

local function build(look: Look): { Box }
	local out: { Box } = {}
	local words: { { name: string, color: string } } = {}
	local count = #look - 1
	local function color(i: number): string
		return look[math.min(i, count)]
	end
	for word in string.gmatch(look[#look], "%S+") do
		local name, n = string.match(word, "^(%a+):?(%d*)$")
		table.insert(words, { name = name :: string, color = color(tonumber(n) or DEFAULT[name :: string] or 2) })
	end

	local function add(x: number, y: number, z: number, w: number, h: number, l: number, c: string)
		local low, high = y - h / 2, y + h / 2
		if low < SEAM - 0.01 and high > SEAM + 0.01 then -- crosses the seam: one piece for each half
			add(x, (low + SEAM) / 2, z, w, SEAM - low, l, c)
			add(x, (high + SEAM) / 2, z, w, high - SEAM, l, c)
			return
		end
		local glow = string.sub(c, -1) == "!"
		table.insert(out, {
			x = x,
			y = y,
			z = z,
			w = w,
			h = h,
			l = l,
			color = string.sub(c, 1, 7),
			glow = glow,
			top = y >= SEAM,
		})
	end

	-- 1. color every shell cube
	local cells: { [number]: string } = {} -- shell cubes only; the inside is free to cover
	for _, cube in SHELL do
		local c = look[1]
		for _, word in words do
			local paint = PAINT[word.name]
			if paint and paint(cube.x, cube.y, cube.z) then
				c = word.color
			end
		end
		cells[cube.at] = c
	end

	-- 2. cover them with as few boxes as possible: grow each box while every cube in it is inside or has its color
	local done: { [number]: boolean } = {}
	for half = 0, 1 do
		local y0, y1 = if half == 0 then 0 else SEAM, if half == 0 then SEAM - 1 else HEIGHT - 1
		for y = y0, y1 do
			for i = -HALF, HALF - 1 do
				for k = -HALF, HALF - 1 do
					local start = key(i, y, k)
					local c = cells[start]
					if c and not done[start] then
						local lo, hi = { i, y, k }, { i, y, k }
						local function fits(a: { number }, b: { number }): boolean
							if a[2] < y0 or b[2] > y1 then
								return false
							end
							for u = a[1], b[1] do
								for v = a[2], b[2] do
									for w = a[3], b[3] do
										local at = key(u, v, w)
										if not SOLID[at] or (cells[at] ~= nil and cells[at] ~= c) then
											return false
										end
									end
								end
							end
							return true
						end
						local grew = true
						while grew do
							grew = false
							for axis = 1, 3 do
								for _, step in { 1, -1 } do
									local a, b = table.clone(lo), table.clone(hi)
									if step == 1 then
										b[axis] += 1
										a[axis] = b[axis]
									else
										a[axis] -= 1
										b[axis] = a[axis]
									end
									if fits(a, b) then
										if step == 1 then
											hi[axis] += 1
										else
											lo[axis] -= 1
										end
										grew = true
									end
								end
							end
						end
						for u = lo[1], hi[1] do
							for v = lo[2], hi[2] do
								for w = lo[3], hi[3] do
									done[key(u, v, w)] = true
								end
							end
						end
						add(
							(lo[1] + hi[1] + 1) / 2,
							(lo[2] + hi[2] + 1) / 2,
							(lo[3] + hi[3] + 1) / 2,
							hi[1] - lo[1] + 1,
							hi[2] - lo[2] + 1,
							hi[3] - lo[3] + 1,
							c
						)
					end
				end
			end
		end
	end

	-- 3. face and body parts
	local function plate(x: number, y: number, w: number, h: number, sticks: number, c: string)
		local far = front(x, y, w, h) + sticks
		add(x, y, -far + (sticks + 2) / 2, w, h, sticks + 2, c)
	end
	local kit: Kit = {
		add = add,
		pair = function(x, y, z, w, h, l, c)
			add(x, y, z, w, h, l, c)
			add(-x, y, z, w, h, l, c)
		end,
		plate = plate,
		plates = function(x, y, w, h, sticks, c)
			plate(x, y, w, h, sticks, c)
			plate(-x, y, w, h, sticks, c)
		end,
		color = color,
	}
	for _, word in words do
		local part = PARTS[word.name]
		if part then
			part(kit, word.color)
		end
	end
	return out
end

return { build = build, known = known, HEIGHT = HEIGHT, SEAM = SEAM }
