--!strict
-- Where the pieces around a rod or its player are (Config/RodFx `orbit.motion`). Pure math: the client draws it.
-- Space: studs from the center (the root part, or the rod tip). -Z is the way the player faces, so +Z is behind.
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
}

return RodMotion
