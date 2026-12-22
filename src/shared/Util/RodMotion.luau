--!strict
-- Where the pieces around a rod or its player are (Config/RodFx `orbit.motion`). Pure math: the client draws it.
-- Every rod has its own. Space: studs from the center (the root part, the rod tip, or for `shaft` motions the rod
-- above the hand, with -Z running up to the tip). -Z is the way the player faces, so +Z is behind.
-- `facing` motions turn with the player; the others keep the world's axes.

export type Place = (
	i: number, -- 1..n
	n: number, -- pieces shown (fewer on weak devices)
	t: number, -- seconds
	radius: number,
	speed: number,
	walk: number -- 0 standing, 1 running
) -> (number, number, number, number, number, number, number) -- x, y, z, rx, ry, rz (radians), transparency 0..1
export type Motion = { facing: boolean, loops: boolean?, place: Place } -- loops: a piece jumps back to its start

local TAU = math.pi * 2
local SHAFT = 4.7 -- studs of rod above the hand

-- Transparency of a piece that goes round once per u = 0..1: hidden while it jumps back.
local function ends(u: number): number
	return math.clamp(1.1 - 5 * math.min(u, 1 - u), 0, 1)
end

-- A fixed "random" number 0..1 for a whole number.
local function hash(n: number): number
	return (math.sin(n * 12.9898) * 43758.5453) % 1
end

local RodMotion: { [string]: Motion } = {
	-- round the center, bobbing
	circle = {
		facing = false,
		place = function(i, n, t, radius, speed)
			local a = t * speed + (i - 1) / n * TAU
			local bob = math.min(radius * 0.3, 0.9)
			return math.cos(a) * radius, math.sin(t * 1.7 + i * 2) * bob, math.sin(a) * radius, 0.3, -a, t + i, 0
		end,
	},
	-- spiral up from the feet and burn out over the head
	rise = {
		facing = false,
		loops = true,
		place = function(i, n, t, radius, speed)
			local u = (t * speed * 0.15 + i / n) % 1
			local a = (u * 1.25 + i / n) * TAU
			local r = radius * (1 - 0.45 * u)
			return math.cos(a) * r,
				-2.6 + u * 6,
				math.sin(a) * r,
				t * 2 + i,
				-a,
				t + i,
				1 - math.min(1, 4 * math.min(u, 1 - u))
		end,
	},
	-- points standing in a ring above the head, leaning outward
	crown = {
		facing = false,
		place = function(i, n, t, radius, speed)
			local a = t * speed + (i - 1) / n * TAU
			return math.cos(a) * radius, 2.9 + math.sin(t * 1.5) * 0.12, math.sin(a) * radius, 0, -a, -0.35, 0
		end,
	},
	-- an upright sun disc behind the back
	halo = {
		facing = true,
		place = function(i, n, t, radius, speed)
			local a = t * speed + (i - 1) / n * TAU
			return math.cos(a) * radius, 0.9 + math.sin(a) * radius, 1.5, 0, 0, a - math.pi / 2, 0
		end,
	},
	-- lost lights wandering about, each on its own path
	swarm = {
		facing = false,
		place = function(i, _, t, radius, speed)
			local s = t * speed
			return math.sin(s * 0.9 + i * 2.4) * radius,
				0.6 + math.sin(s * 1.3 + i) * 1.6,
				math.cos(s * 0.7 + i * 1.7) * radius,
				0,
				0,
				0,
				0.15 + 0.15 * math.sin(t * 3 + i * 2)
		end,
	},
	-- two wings behind the shoulders, odd pieces right and even pieces left; they beat harder on the run
	wings = {
		facing = true,
		place = function(i, n, t, radius, speed, walk)
			local side = if i % 2 == 1 then 1 else -1
			local k, half = math.ceil(i / 2), math.ceil(n / 2)
			local lift = 0.95 - (k - 1) / math.max(half - 1, 1) * 1.35 + math.sin(t * speed) * 0.14 * (1 + walk)
			return side * (0.4 + math.cos(lift) * radius * 0.6),
				0.9 + math.sin(lift) * radius * 0.6,
				1 + 0.12 * k,
				0,
				0,
				-side * (math.pi / 2 - lift),
				0
		end,
	},
	-- a constellation over the shoulders, twinkling
	stars = {
		facing = true,
		place = function(i, n, t, radius)
			local u = (i - 0.5) / n
			return (u * 2 - 1) * radius,
				2.2 + math.sin(u * math.pi) * 1.1 + (i % 2) * 0.6 + math.sin(t + i) * 0.08,
				1.1,
				0,
				t,
				0,
				0.2 + 0.2 * math.sin(t * 3 + i * 2)
		end,
	},
	-- fall in from outside, faster and faster, and vanish in the middle
	pull = {
		facing = false,
		loops = true,
		place = function(i, n, t, radius, speed)
			local u = (t * speed * 0.2 + i / n) % 1
			local a = i / n * TAU + u * u * 10
			local r = radius * (1 - u * u)
			return math.cos(a) * r,
				math.sin(i * 2) * 0.35 * r,
				math.sin(a) * r,
				0,
				0,
				0,
				math.clamp(math.max(1 - u * 5, (u - 0.9) * 10), 0, 1)
		end,
	},
	-- one leaf after another falls from the tip, side to side
	flutter = {
		facing = false,
		loops = true,
		place = function(i, n, t, radius, speed)
			local u = (t * speed * 0.3 + i / n) % 1
			local swing = math.sin(u * TAU * 1.5)
			return swing * radius, -u * 2.4, math.cos(u * TAU) * radius * 0.4, 0, u * 4, swing * 0.8, ends(u)
		end,
	},
	-- up the rod, winding round it
	climb = {
		facing = false,
		loops = true,
		place = function(i, n, t, radius, speed)
			local u = (t * speed * 0.2 + i / n) % 1
			local a = (u * 2 + i / n) * TAU
			return math.cos(a) * radius, math.sin(a) * radius, -u * SHAFT, 0, 0, a, ends(u)
		end,
	},
	-- long strands hanging from the tip, swinging
	droop = {
		facing = false,
		place = function(i, n, t, radius, speed)
			local a = (i - 1) / n * TAU
			local swing = math.sin(t * speed + i) * 0.25
			return math.cos(a) * radius + swing * 0.7, -0.9, math.sin(a) * radius, swing * 0.5, 0, swing, 0
		end,
	},
	-- blades over the tip, opening and closing like a hand fan
	fan = {
		facing = true,
		place = function(i, n, t, radius, speed)
			local e = (i - (n + 1) / 2) / n * (1.2 + math.sin(t * speed) * 0.7) * 2
			return math.sin(e) * radius, math.cos(e) * radius, 0, 0, 0, -e, 0
		end,
	},
	-- a float riding small waves beside the tip
	float = {
		facing = false,
		place = function(i, n, t, radius, speed)
			local a = t * 0.5 + (i - 1) / n * TAU
			return math.cos(a) * radius,
				math.sin(t * speed) * 0.35,
				math.sin(a) * radius,
				0,
				0,
				math.sin(t * speed + 1) * 0.4,
				0
		end,
	},
	-- cogs: turn one notch, wait, turn again
	gear = {
		facing = true,
		place = function(i, n, t, radius, speed)
			local notch = math.min((t * speed % 1) * 3, 1)
			notch = notch * notch * (3 - 2 * notch)
			local a = ((math.floor(t * speed) + notch) / 2 + i - 1) / n * TAU
			return math.cos(a) * radius, math.sin(a) * radius, 0, 0, 0, a, 0
		end,
	},
	-- a lazy figure eight
	eight = {
		facing = false,
		place = function(i, n, t, radius, speed)
			local a = t * speed * 0.6 + (i - 1) / n * TAU
			return math.sin(a) * radius,
				math.sin(a * 2) * radius * 0.4,
				math.cos(a) * radius * 0.5,
				t * 0.5,
				a,
				t * 0.7,
				0
		end,
	},
	-- hoops shooting up the rod
	slide = {
		facing = false,
		loops = true,
		place = function(i, n, t, _, speed)
			local u = (t * speed * 0.3 + i / n) % 1
			return 0, 0, -u * SHAFT, 0, 0, t * 2, ends(u)
		end,
	},
	-- two rings turning against each other, every piece tumbling
	counter = {
		facing = false,
		place = function(i, n, t, radius, speed)
			local way = if i % 2 == 1 then 1 else -1
			local a = way * t * speed + (i - 1) / n * TAU
			local r = if way == 1 then radius else radius * 0.65
			return math.cos(a) * r, way * 0.2, math.sin(a) * r, t + i, t * 0.8, i, 0
		end,
	},
	-- race up and down on both sides of the rod
	shuttle = {
		facing = false,
		place = function(i, n, t, radius, speed)
			local side = if i % 2 == 1 then 1 else -1
			local u = 0.5 - 0.5 * math.cos(t * speed + (i - 1) / n * TAU)
			return side * radius, 0, -u * SHAFT, 0, 0, 0, 0
		end,
	},
	-- petals round the tip, opening and closing
	bloom = {
		facing = false,
		place = function(i, n, t, radius, speed)
			local a = t * 0.3 + (i - 1) / n * TAU
			local tilt = 0.75 + math.sin(t * speed) * 0.4
			local r = math.sin(tilt) * radius
			return math.cos(a) * r, math.cos(tilt) * radius, math.sin(a) * r, 0, -a, -tilt, 0
		end,
	},
	-- a ring round the player with a wave running through it
	tide = {
		facing = false,
		place = function(i, n, t, radius, speed)
			local at = (i - 1) / n * TAU
			local a = t * speed * 0.5 + at
			return math.cos(a) * radius, -1 + math.sin(t * speed * 2 + at * 2) * 0.7, math.sin(a) * radius, 0, -a, 0, 0
		end,
	},
	-- each on its own tilted ring, like an atom
	atom = {
		facing = false,
		place = function(i, n, t, radius, speed)
			local a, tilt = t * speed + i * 2, i / n * math.pi
			return math.cos(a) * math.cos(tilt) * radius,
				math.cos(a) * math.sin(tilt) * radius,
				math.sin(a) * radius,
				0,
				0,
				0,
				0
		end,
	},
	-- a water spout round the rod, wide at the top
	funnel = {
		facing = false,
		place = function(i, n, t, radius, speed)
			local k = i / n
			local a = t * speed + k * TAU * 1.5
			local r = radius * (0.3 + 0.7 * k)
			return math.cos(a) * r, math.sin(a) * r, -k * SHAFT, 0, 0, a, 0
		end,
	},
	-- sparks that flash up in one place, then in another
	jump = {
		facing = false,
		loops = true,
		place = function(i, n, t, radius, speed)
			local c = t * speed + i / n
			local u, seed = c % 1, math.floor(c) * 7 + i
			local a, up = hash(seed) * TAU, hash(seed + 0.5) * 2 - 1
			return math.cos(a) * radius,
				up * radius * 0.7,
				math.sin(a) * radius,
				seed,
				seed * 2,
				0,
				math.clamp(math.max(1.3 - u * 12, (u - 0.6) * 5), 0, 1)
		end,
	},
	-- a snail shell, turning
	spiral = {
		facing = true,
		place = function(i, n, t, radius, speed)
			local k = i / n
			local a = k * TAU * 1.4 + t * speed
			local r = radius * (0.15 + 0.85 * k ^ 1.5)
			return math.cos(a) * r, math.sin(a) * r, 0, 0, 0, a, 0
		end,
	},
	-- lures in the dark: one lights up slowly near the player, goes out, and shows up elsewhere
	blink = {
		facing = false,
		loops = true,
		place = function(i, n, t, radius, speed)
			local c = t * speed * 0.3 + i / n
			local u, seed = c % 1, math.floor(c) * 7 + i
			local a = hash(seed) * TAU
			return math.cos(a) * radius,
				hash(seed + 0.5) * 3.5 - 1.5 + u * 0.4,
				math.sin(a) * radius,
				0,
				0,
				0,
				1 - math.sin(u * math.pi)
		end,
	},
	-- two arms curling up behind the back; the row runs from one end over the back to the other
	tentacles = {
		facing = true,
		place = function(i, n, t, radius, speed)
			local half = n / 2
			local side = if i <= half then 1 else -1
			local p = (if i <= half then half - i + 1 else i - half) / math.ceil(half)
			return side * (0.3 + p * radius * 0.7 + math.sin(t * speed + p * 4) * 0.35 * p),
				-0.4 + p * p * 2.8,
				1.1 + (0.3 + math.cos(t * speed * 0.8 + p * 3) * 0.4) * p,
				0,
				0,
				0,
				0
		end,
	},
	-- a whirlpool at the feet, faster toward the middle
	whirlpool = {
		facing = false,
		place = function(i, n, t, radius, speed)
			local k = i / n
			local a = t * speed * (1.6 - k) + i * 2.4
			local r = radius * (0.4 + 0.6 * k)
			return math.cos(a) * r, -2.5 + k * 0.4, math.sin(a) * r, 0, -a, 0, 0
		end,
	},
	-- one long body swimming round the player, piece after piece
	serpent = {
		facing = false,
		place = function(i, _, t, radius, speed)
			local a = t * speed - i * 0.38
			local r = radius + math.sin(a * 3) * 0.35
			return math.cos(a) * r, 0.2 + math.sin(a * 1.5) * 1.3, math.sin(a) * r, 0, -a, 0, 0
		end,
	},
	-- upright spears behind the back, thrusting up one after the other
	spears = {
		facing = true,
		place = function(i, n, t, radius, speed)
			local side = (i - 1) / math.max(n - 1, 1) * 2 - 1
			local thrust = math.max(0, math.sin(t * speed - i * 2.1)) ^ 4 * 0.8
			return side * radius, 1.7 - math.abs(side) * 0.5 + thrust, 1.3, 0, 0, -side * 0.3, 0
		end,
	},
}

return RodMotion
