--!strict
-- Kit for the blocky animals (Visual/Blocks/*): every model is a list of plain boxes, no meshes to upload. Style
-- (user reference 2026-12-22, voxel animal packs): chunky stepped bodies, big heads, square black eyes with a glint,
-- pink cheeks. Pure (numbers and hex colors only, no requires), so tools can render it outside Roblox.
-- Studs, head toward -Z, lowest point at about y = 0. Box name: Body | Fin | Eye (keeps its color) | Glow (Neon).

export type Box = {
	name: string,
	x: number,
	y: number,
	z: number,
	w: number, -- X
	h: number, -- Y
	l: number, -- Z
	color: string,
	rx: number, -- degrees
	ry: number,
	rz: number,
}

local WHITE, SNOW, INK, RED, GREEN, GOLD = "#FFFFFF", "#EAF4FF", "#17181F", "#E8313A", "#1E9E4A", "#FFC93C"
local PINK, BROWN, DARK_RED, DARK_GREEN = "#FF9DB0", "#8A5A34", "#B81F2B", "#14743A"
local BULBS = { "#FF4B55", "#FFD23F", "#3DDC6B", "#4FA3FF", "#FF7BE5" }

local out: { Box } = {}

local function box(
	name: string,
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	l: number,
	color: string,
	rx: number?,
	ry: number?,
	rz: number?
)
	table.insert(out, {
		name = name,
		x = x,
		y = y,
		z = z,
		w = w,
		h = h,
		l = l,
		color = color,
		rx = rx or 0,
		ry = ry or 0,
		rz = rz or 0,
	})
end

-- the same box on both sides (mirrored in x)
local function pair(
	name: string,
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	l: number,
	color: string,
	rx: number?,
	ry: number?,
	rz: number?
)
	box(name, x, y, z, w, h, l, color, rx, ry, rz)
	box(name, -x, y, z, w, h, l, color, rx, -(ry or 0), -(rz or 0))
end

-- stepped block: reads as a rounded voxel shape
local function chunk(x: number, y: number, z: number, w: number, h: number, l: number, color: string)
	box("Body", x, y, z, w, h * 0.72, l * 0.86, color)
	box("Body", x, y, z, w * 0.8, h, l * 0.8, color)
	box("Body", x, y, z, w * 0.82, h * 0.7, l, color)
end

-- eyes, cheeks and mouth on a face plane at z (looking toward -Z)
type Face = { eye: number?, cheek: boolean?, mouth: string?, nose: string?, color: string?, brow: string? }
local function face(x: number, y: number, z: number, opts: Face?)
	local o: Face = opts or {}
	local s = o.eye or 0.36
	pair("Eye", x, y, z, s, s * 1.3, 0.14, o.color or INK)
	for _, sx in { -1, 1 } do
		box("Eye", sx * x - s * 0.18, y + s * 0.32, z - 0.05, s * 0.42, s * 0.42, 0.1, WHITE)
	end
	if o.cheek ~= false then
		pair("Eye", x + s * 0.35, y - s * 1.15, z + 0.02, s * 0.8, s * 0.42, 0.1, PINK)
	end
	if o.mouth then
		box("Eye", 0, y - s * 1.2, z, s * 0.9, s * 0.3, 0.12, o.mouth)
	end
	if o.nose then
		box("Eye", 0, y - s * 0.45, z - 0.08, s * 0.9, s * 0.65, 0.3, o.nose)
	end
	if o.brow then
		pair("Eye", x, y + s * 1.05, z - 0.03, s * 1.3, s * 0.35, 0.14, o.brow, 0, 0, 16)
	end
end

local function santaHat(x: number, y: number, z: number, s: number, color: string?, trim: string?)
	local c = color or RED
	box("Fin", x, y + 0.14 * s, z, 1.3 * s, 0.32 * s, 1.3 * s, trim or WHITE)
	box("Fin", x, y + 0.5 * s, z + 0.04 * s, 1.02 * s, 0.5 * s, 1.02 * s, c)
	box("Fin", x, y + 0.88 * s, z + 0.14 * s, 0.72 * s, 0.42 * s, 0.74 * s, c)
	box("Fin", x, y + 1.14 * s, z + 0.4 * s, 0.44 * s, 0.38 * s, 0.7 * s, c, 24)
	box("Fin", x, y + 1.06 * s, z + 0.84 * s, 0.42 * s, 0.42 * s, 0.42 * s, trim or WHITE)
end

local function antlers(x: number, y: number, z: number, s: number, color: string, glow: boolean?)
	local n = if glow then "Glow" else "Fin"
	pair(n, x, y + 0.45 * s, z, 0.2 * s, 1.0 * s, 0.2 * s, color, 0, 0, -18)
	pair(n, x + 0.38 * s, y + 1.05 * s, z, 0.75 * s, 0.2 * s, 0.2 * s, color, 0, 0, 24)
	pair(n, x + 0.7 * s, y + 1.45 * s, z, 0.19 * s, 0.6 * s, 0.19 * s, color)
	pair(n, x + 0.22 * s, y + 1.35 * s, z, 0.19 * s, 0.62 * s, 0.19 * s, color, 0, 0, 6)
	pair(n, x + 0.14 * s, y + 0.62 * s, z - 0.24 * s, 0.17 * s, 0.17 * s, 0.5 * s, color, 28)
end

-- band around a body cross-section, with a tail hanging on one side
local function scarf(y: number, z: number, w: number, h: number, c1: string, c2: string)
	box("Fin", 0, y, z, w, h, 0.42, c1)
	box("Fin", 0, y, z - 0.02, w + 0.04, h + 0.04, 0.16, c2)
	box("Fin", w * 0.3, y - h * 0.42, z - 0.3, 0.42, 0.9, 0.2, c1, 8)
	box("Fin", w * 0.3, y - h * 0.42 - 0.42, z - 0.36, 0.46, 0.2, 0.22, c2, 8)
end

local function gift(x: number, y: number, z: number, s: number, color: string, ribbon: string)
	box("Fin", x, y + 0.42 * s, z, 0.95 * s, 0.8 * s, 0.95 * s, color)
	box("Fin", x, y + 0.82 * s, z, 1.08 * s, 0.24 * s, 1.08 * s, color)
	box("Fin", x, y + 0.45 * s, z, 0.24 * s, 0.94 * s, 1.12 * s, ribbon)
	box("Fin", x, y + 0.45 * s, z, 1.12 * s, 0.94 * s, 0.24 * s, ribbon)
	box("Fin", x + 0.22 * s, y + 1.08 * s, z, 0.42 * s, 0.24 * s, 0.24 * s, ribbon, 0, 0, 28)
	box("Fin", x - 0.22 * s, y + 1.08 * s, z, 0.42 * s, 0.24 * s, 0.24 * s, ribbon, 0, 0, -28)
end

local function bell(x: number, y: number, z: number, s: number, color: string?)
	local c = color or GOLD
	box("Fin", x, y + 0.2 * s, z, 0.42 * s, 0.4 * s, 0.42 * s, c)
	box("Fin", x, y - 0.12 * s, z, 0.66 * s, 0.4 * s, 0.66 * s, c)
	box("Fin", x, y - 0.36 * s, z, 0.86 * s, 0.16 * s, 0.86 * s, c)
	box("Eye", x, y - 0.5 * s, z, 0.24 * s, 0.2 * s, 0.24 * s, INK)
end

local function star(x: number, y: number, z: number, s: number, color: string)
	box("Glow", x, y, z, 0.42 * s, 1.2 * s, 0.26 * s, color)
	box("Glow", x, y, z, 1.2 * s, 0.42 * s, 0.26 * s, color)
	box("Glow", x, y, z, 0.66 * s, 0.66 * s, 0.32 * s, color, 0, 0, 45)
end

-- fairy lights over a back: an arch of bulbs around the body at each z
local function lights(y: number, w: number, h: number, zs: { number })
	local n = 0
	for _, z in zs do
		box("Fin", 0, y, z, w + 0.05, h + 0.05, 0.08, DARK_GREEN)
		for _, at in { { -0.5, 0.05 }, { -0.3, 0.5 }, { 0, 0.5 }, { 0.3, 0.5 }, { 0.5, 0.05 } } do
			n += 1
			box("Glow", at[1] * (w + 0.1), y + at[2] * (h + 0.1), z, 0.24, 0.24, 0.24, BULBS[n % #BULBS + 1])
		end
	end
end

-- forked tail fin behind z, and a stalk that joins it to the body
local function tail(y: number, z: number, s: number, color: string, tip: string?, stalk: string?)
	box("Body", 0, y, z, 0.6 * s, 0.7 * s, 0.7 * s, stalk or color)
	for _, sy in { -1, 1 } do
		box("Fin", 0, y + sy * 0.45 * s, z + 0.62 * s, 0.26 * s, 0.62 * s, 0.9 * s, color, -sy * 32)
		box("Fin", 0, y + sy * 0.86 * s, z + 1.0 * s, 0.34 * s, 0.4 * s, 0.46 * s, tip or color, -sy * 32)
	end
end

-- flat whale / seal tail
local function fluke(y: number, z: number, s: number, color: string, tip: string?)
	box("Body", 0, y, z, 0.8 * s, 0.6 * s, 0.9 * s, color)
	pair("Fin", 0.62 * s, y, z + 0.65 * s, 1.1 * s, 0.24 * s, 0.7 * s, color, 0, -28)
	pair("Fin", 1.08 * s, y, z + 0.95 * s, 0.4 * s, 0.32 * s, 0.5 * s, tip or color, 0, -28)
end

local function sideFins(x: number, y: number, z: number, s: number, color: string, tip: string?)
	pair("Fin", x + 0.3 * s, y, z, 0.8 * s, 0.22 * s, 0.6 * s, color, 0, -22, -22)
	pair("Fin", x + 0.72 * s, y - 0.2 * s, z + 0.2 * s, 0.34 * s, 0.3 * s, 0.48 * s, tip or color, 0, -22, -22)
end

local function dorsal(y: number, z: number, s: number, color: string)
	box("Fin", 0, y + 0.2 * s, z, 0.26 * s, 0.6 * s, 1.1 * s, color)
	box("Fin", 0, y + 0.6 * s, z + 0.22 * s, 0.24 * s, 0.5 * s, 0.66 * s, color)
end

local function legs(x: number, zs: { number }, h: number, s: number, color: string, hoof: string)
	for _, z in zs do
		pair("Fin", x, h / 2 + 0.1, z, s, h, s, color)
		pair("Fin", x, 0.14, z - 0.03, s + 0.1, 0.3, s + 0.14, hoof)
	end
end

-- four-legged animal with a fish tail: body, legs, head block; returns head center y and face z
type Quad = {
	body: string,
	belly: string,
	hoof: string,
	muzzle: string?,
	w: number?,
	h: number?,
	l: number?,
	leg: number?,
	head: number?,
	neck: number?,
	fin: string,
	tip: string?,
}
local function quad(q: Quad): (number, number, number)
	local w, h, l, leg, hd = q.w or 1.5, q.h or 1.35, q.l or 2.3, q.leg or 0.8, q.head or 1.45
	local neck = q.neck or 0
	local cy = leg + h / 2
	chunk(0, cy, 0.2, w, h, l, q.body)
	box("Body", 0, leg + 0.12, 0.2, w * 0.7, 0.3, l * 0.7, q.belly)
	legs(w * 0.32, { -l * 0.27, l * 0.33 }, leg + 0.2, 0.48, q.body, q.hoof)
	local hy, hz = cy + h * 0.45 + neck, -l * 0.5 - 0.1
	if neck > 0 then
		box("Body", 0, cy + h * 0.3 + neck * 0.4, hz + 0.45, hd * 0.55, neck + h * 0.6, 0.7, q.body, 12)
	end
	chunk(0, hy, hz, hd, hd * 0.95, hd * 0.95, q.body)
	local fz = hz - hd * 0.475
	if q.muzzle then
		box("Body", 0, hy - hd * 0.2, fz - 0.14, hd * 0.62, hd * 0.42, 0.42, q.muzzle)
	end
	tail(cy + 0.1, l * 0.5 + 0.35, 0.95, q.fin, q.tip, q.body)
	return hy, hz, fz
end

-- Runs one model function and returns its boxes.
local function build(model: () -> ()): { Box }
	out = {}
	model()
	return out
end

return {
	build = build,
	box = box,
	pair = pair,
	chunk = chunk,
	face = face,
	santaHat = santaHat,
	antlers = antlers,
	scarf = scarf,
	gift = gift,
	bell = bell,
	star = star,
	lights = lights,
	tail = tail,
	fluke = fluke,
	sideFins = sideFins,
	dorsal = dorsal,
	legs = legs,
	quad = quad,
	WHITE = WHITE,
	SNOW = SNOW,
	INK = INK,
	RED = RED,
	GREEN = GREEN,
	GOLD = GOLD,
	PINK = PINK,
	BROWN = BROWN,
	DARK_RED = DARK_RED,
	DARK_GREEN = DARK_GREEN,
	BULBS = BULBS,
}
