--!strict
-- The effects of each held rod, by Economy.rods id. Pure data; src/client/RodFx.luau draws it for every player.
-- They climb with the price: 1 plain, 2-7 a faint glint, 8-13 a themed tip, light and streak, 14-21 beams and
-- orbiting pieces, 22-29 nearly every layer plus a shape of their own (`motion`, no two alike).
-- (Config/RodLooks.fx is only for the cards in the rod shop.) A holiday rod is one more entry here.

export type Puff = { kind: string, rate: number, color: string, to: string? } -- rate: particles per second
export type Orbit = {
	count: number,
	around: "tip" | "body",
	motion: string?, -- how they move, Util/RodMotion (default "circle")
	link: string?, -- color of a thin line from each piece to the next
	shape: "Ball" | "Block" | "Wedge", -- Ball is an ellipsoid of `size`
	size: { number }, -- studs
	color: string,
	neon: boolean?,
	radius: number,
	speed: number, -- radians per second
	tail: string?, -- color of a short streak behind each piece
}
export type Beam = { kind: "helix" | "arc", color: string, to: string, width: number, size: number }
export type Fx = {
	tip: Puff?, -- at the rod's point
	shaft: Puff?, -- along the whole rod
	body: Puff?, -- around the player, left behind while walking
	light: number?, -- brightness at the tip
	trail: { life: number, color: string, to: string }?, -- streak behind the tip
	beam: Beam?, -- helix turns, arc crackles
	orbit: Orbit?,
	steps: { kind: string, color: string, size: number }?, -- one flat mark per step
	ground: { color: string, size: number }?, -- slow ring under the feet
	strike: { every: number, color: string, to: string, width: number }?, -- lightning from the tip to the ground, seconds
	flourish: number?, -- 1 to 3: how big the show is when the rod is equipped or bought (default 1)
}

local RodFx = {}

-- Most particles one rod may have alive at once, and most orbiting parts. Up to 4 players share a server.
RodFx.CAP = { particles = 40, parts = 8, light = 3.5 }
RodFx.STEP_RATE = 5 -- footprints per second, at most
RodFx.GROUND_RATE, RodFx.GROUND_LIFE = 0.8, 2.5

-- How each kind of particle moves. life / size: { from, to }. rise: upward acceleration. glow: LightEmission.
-- texture: a file that ships with Roblox (textures/particles), so nothing has to be uploaded.
RodFx.KINDS = {
	glint = { texture = "sparkles_main", life = { 0.6, 1 }, size = { 0.4, 0 }, speed = 1, rise = 0, glow = 1, fade = 0 },
	star = {
		texture = "sparkles_main",
		life = { 1, 1.5 },
		size = { 0.7, 0 },
		speed = 0.5,
		rise = 0.4,
		glow = 1,
		fade = 0,
	},
	spark = {
		texture = "sparkles_main",
		life = { 0.2, 0.4 },
		size = { 0.5, 0 },
		speed = 7,
		rise = -8,
		glow = 1,
		fade = 0,
	},
	mote = {
		texture = "explosion01_implosion_main",
		life = { 1, 1.5 },
		size = { 0.45, 0.1 },
		speed = 0.5,
		rise = 0.6,
		glow = 0.9,
		fade = 0.2,
	},
	ember = {
		texture = "explosion01_implosion_main",
		life = { 0.7, 1.2 },
		size = { 0.5, 0.05 },
		speed = 0.8,
		rise = 4,
		glow = 1,
		fade = 0,
	},
	flame = {
		texture = "explosion01_core_main",
		life = { 0.4, 0.7 },
		size = { 0.9, 0.2 },
		speed = 0.6,
		rise = 5,
		glow = 0.9,
		fade = 0.2,
	},
	snow = {
		texture = "explosion01_implosion_main",
		life = { 1.2, 1.7 },
		size = { 0.35, 0.2 },
		speed = 0.5,
		rise = -1.6,
		glow = 0.6,
		fade = 0.1,
	},
	bubble = {
		texture = "forcefield_vortex_main",
		life = { 0.9, 1.4 },
		size = { 0.25, 0.5 },
		speed = 0.4,
		rise = 2.5,
		glow = 0.5,
		fade = 0.1,
	},
	mist = {
		texture = "smoke_main",
		life = { 0.9, 1.3 },
		size = { 0.6, 1.5 },
		speed = 0.3,
		rise = 0,
		glow = 0.7,
		fade = 0.65,
	},
	ink = {
		texture = "smoke_main",
		life = { 0.9, 1.3 },
		size = { 0.5, 1.3 },
		speed = 0.3,
		rise = -1,
		glow = 0,
		fade = 0.45,
	},
}
-- Flat marks on the ground, one per step.
RodFx.STEPS = {
	ripple = { texture = "explosion01_shockwave_main", life = 1, grow = 2.2, glow = 0.7 }, -- a ring that widens
	print = { texture = "explosion01_implosion_main", life = 1.4, grow = 0.8, glow = 0.8 }, -- a glowing spot that fades
	rune = { texture = "forcefield_vortex_main", life = 1.3, grow = 1.4, glow = 1 }, -- a circle of stars
	stain = { texture = "smoke_main", life = 1.6, grow = 1.5, glow = 0 }, -- dark ink
}

local rods: { [string]: Fx } = {
	-- plain, then a faint glint
	Twig = {},
	Bamboo = { tip = { kind = "glint", rate = 0.8, color = "#D8FF8A" } },
	Willow = { tip = { kind = "glint", rate = 0.9, color = "#A6F08A" } },
	Reed = { tip = { kind = "glint", rate = 1, color = "#F2E39A" } },
	Cork = { tip = { kind = "glint", rate = 1.2, color = "#FF9A8A" } },
	Brass = { tip = { kind = "glint", rate = 1.5, color = "#FFD23F" } },
	Driftwood = { tip = { kind = "bubble", rate = 1.5, color = "#D9F2FF" } },
	-- a themed tip, a light and a streak
	Fiberglass = {
		tip = { kind = "glint", rate = 2, color = "#FF9A3C" },
		light = 0.5,
		trail = { life = 0.15, color = "#FF9A3C", to = "#FFFFFF" },
	},
	Seaglass = {
		tip = { kind = "mote", rate = 2, color = "#8FFFF0", to = "#3FC9A8" },
		light = 0.8,
		trail = { life = 0.18, color = "#8FFFF0", to = "#D9FFF6" },
	},
	Carbon = {
		tip = { kind = "spark", rate = 4, color = "#FF5A5A", to = "#FFD0B0" },
		light = 0.8,
		trail = { life = 0.2, color = "#FF4545", to = "#5A1020" },
	},
	Coral = {
		tip = { kind = "bubble", rate = 3, color = "#FFD0E0" },
		shaft = { kind = "mote", rate = 1.5, color = "#FF8FA8" },
		light = 1,
		trail = { life = 0.2, color = "#FF6F91", to = "#FFD0B0" },
	},
	Tidecaller = {
		tip = { kind = "bubble", rate = 3, color = "#BDE8FF" },
		light = 1,
		trail = { life = 0.25, color = "#4FA3FF", to = "#D9F6FF" },
		steps = { kind = "ripple", color = "#7FD4FF", size = 1.6 },
	},
	Pearl = {
		tip = { kind = "glint", rate = 3, color = "#FFE3F2", to = "#C9E8FF" },
		light = 1.2,
		trail = { life = 0.25, color = "#FFC2E2", to = "#FFFFFF" },
		orbit = {
			count = 2,
			around = "tip",
			shape = "Ball",
			size = { 0.4, 0.4, 0.4 },
			color = "#FFF1F8",
			radius = 0.9,
			speed = 2,
		},
	},
	-- beams and orbiting pieces
	Riptide = {
		tip = { kind = "bubble", rate = 4, color = "#9FFFF0" },
		shaft = { kind = "mote", rate = 2, color = "#6CFFE0" },
		light = 1.2,
		trail = { life = 0.3, color = "#14D8C0", to = "#D9FFF8" },
		beam = { kind = "helix", color = "#6CFFE0", to = "#14B8A6", width = 0.16, size = 1.6 },
		flourish = 2,
	},
	Storm = {
		tip = { kind = "spark", rate = 8, color = "#FFE14D", to = "#FFFFFF" },
		shaft = { kind = "spark", rate = 4, color = "#8FB4FF" },
		light = 1.5,
		trail = { life = 0.25, color = "#FFE14D", to = "#283A70" },
		beam = { kind = "arc", color = "#FFF3A0", to = "#FFE14D", width = 0.14, size = 1.2 },
		flourish = 2,
	},
	Nautilus = {
		tip = { kind = "bubble", rate = 3, color = "#FFE0B8" },
		shaft = { kind = "mote", rate = 3, color = "#FFC46B" },
		light = 1.5,
		trail = { life = 0.3, color = "#F59E5B", to = "#FFF0DC" },
		orbit = {
			count = 3,
			around = "tip",
			shape = "Ball",
			size = { 0.5, 0.35, 0.5 },
			color = "#FFB36B",
			radius = 1,
			speed = 2.2,
			tail = "#FFE0B8",
		},
		flourish = 2,
	},
	Abyssal = { -- little lures in the dark
		tip = { kind = "mote", rate = 3, color = "#D9A6FF", to = "#6A3BFF" },
		shaft = { kind = "mist", rate = 4, color = "#5B2FA8" },
		light = 1.8,
		trail = { life = 0.35, color = "#B46CFF", to = "#1A0F3A" },
		orbit = {
			count = 3,
			around = "tip",
			shape = "Ball",
			size = { 0.35, 0.35, 0.35 },
			color = "#C98BFF",
			neon = true,
			radius = 1.2,
			speed = 1.5,
			tail = "#7B4BFF",
		},
		flourish = 2,
	},
	Kraken = { -- ink, and two tentacles of light round the shaft
		tip = { kind = "bubble", rate = 3, color = "#A6FFCF" },
		shaft = { kind = "ink", rate = 5, color = "#3B1166", to = "#7B2FBE" },
		light = 1.8,
		trail = { life = 0.4, color = "#B05CFF", to = "#2BD48A" },
		beam = { kind = "helix", color = "#9B4BE0", to = "#2BD48A", width = 0.26, size = 2.2 },
		steps = { kind = "stain", color = "#4A1880", size = 1.8 },
		flourish = 2,
	},
	Maelstrom = {
		tip = { kind = "mist", rate = 4, color = "#BFEFFF" },
		shaft = { kind = "bubble", rate = 4, color = "#5EF2FF" },
		light = 2,
		trail = { life = 0.45, color = "#5EF2FF", to = "#1E3A8A" },
		beam = { kind = "helix", color = "#BFF6FF", to = "#3F7BFF", width = 0.2, size = 3 },
		steps = { kind = "ripple", color = "#7FE3FF", size = 2 },
		flourish = 2,
	},
	Leviathan = {
		tip = { kind = "star", rate = 3, color = "#7CFFB2", to = "#E8B64C" },
		shaft = { kind = "mote", rate = 4, color = "#3FE0A0" },
		light = 2.2,
		trail = { life = 0.45, color = "#7CFFB2", to = "#0F766E" },
		orbit = { -- scales
			count = 4,
			around = "tip",
			shape = "Block",
			size = { 0.45, 0.45, 0.15 },
			color = "#E8B64C",
			radius = 1.3,
			speed = 2,
			tail = "#7CFFB2",
		},
		steps = { kind = "ripple", color = "#7CFFB2", size = 2.2 },
		flourish = 2,
	},
	Trident = {
		tip = { kind = "star", rate = 4, color = "#5EFFF7", to = "#FFE58A" },
		shaft = { kind = "bubble", rate = 4, color = "#BFFFFB" },
		light = 2.5,
		trail = { life = 0.5, color = "#FFD23F", to = "#5EFFF7" },
		beam = { kind = "helix", color = "#5EFFF7", to = "#FFD23F", width = 0.2, size = 2 },
		orbit = { -- three drops, one per prong
			count = 3,
			around = "tip",
			shape = "Ball",
			size = { 0.4, 0.55, 0.4 },
			color = "#5EFFF7",
			neon = true,
			radius = 1.5,
			speed = 2.4,
			tail = "#BFFFFB",
		},
		steps = { kind = "ripple", color = "#5EFFF7", size = 2.4 },
		flourish = 2,
	},
	-- the deep regions: every layer
	Ember = {
		tip = { kind = "flame", rate = 7, color = "#FFB060" },
		shaft = { kind = "ember", rate = 5, color = "#FFB347", to = "#FF3D00" },
		body = { kind = "ember", rate = 4, color = "#FF9A3C", to = "#E02800" },
		light = 2.6,
		trail = { life = 0.5, color = "#FFB347", to = "#8A1500" },
		beam = { kind = "helix", color = "#FF8A1F", to = "#FFE14D", width = 0.18, size = 1.8 },
		orbit = { -- coals rising round you like a fire
			count = 6,
			around = "body",
			motion = "rise",
			shape = "Block",
			size = { 0.4, 0.4, 0.4 },
			color = "#FF6D00",
			neon = true,
			radius = 2.6,
			speed = 1.6,
			tail = "#FFB347",
		},
		steps = { kind = "print", color = "#FF5A00", size = 2.2 },
		ground = { color = "#FF6D00", size = 6 },
		flourish = 3,
	},
	Glacier = {
		tip = { kind = "star", rate = 3, color = "#E8FBFF", to = "#80E8FF" },
		shaft = { kind = "mist", rate = 4, color = "#CFEFFF" },
		body = { kind = "snow", rate = 6, color = "#FFFFFF", to = "#BFEFFF" },
		light = 2.6,
		trail = { life = 0.5, color = "#E8FBFF", to = "#4FB8FF" },
		orbit = { -- a crown of ice shards
			count = 7,
			around = "body",
			motion = "crown",
			shape = "Wedge",
			size = { 0.3, 1.2, 0.5 },
			color = "#A8ECFF",
			radius = 1.2,
			speed = 0.5,
		},
		steps = { kind = "print", color = "#A8ECFF", size = 2.2 },
		ground = { color = "#80E8FF", size = 6 },
		flourish = 3,
	},
	Atlantean = {
		tip = { kind = "bubble", rate = 4, color = "#BFF6FF" },
		shaft = { kind = "star", rate = 3, color = "#FFE58A", to = "#4DD0E1" },
		body = { kind = "bubble", rate = 5, color = "#9FF0FF" },
		light = 2.8,
		trail = { life = 0.55, color = "#4DD0E1", to = "#FFD76A" },
		beam = { kind = "helix", color = "#FFD76A", to = "#4DD0E1", width = 0.2, size = 2.2 },
		orbit = { -- gold tablets of the lost city, a sun disc behind the back
			count = 8,
			around = "body",
			motion = "halo",
			shape = "Block",
			size = { 0.6, 0.9, 0.2 },
			color = "#FFC93C",
			radius = 2.1,
			speed = 0.4,
			link = "#4DD0E1",
		},
		steps = { kind = "rune", color = "#4DD0E1", size = 2.6 },
		ground = { color = "#FFD76A", size = 6.5 },
		flourish = 3,
	},
	Bone = { -- green ghost lights
		tip = { kind = "mote", rate = 4, color = "#B8FF6B", to = "#3FAF1E" },
		shaft = { kind = "mist", rate = 4, color = "#76FF03", to = "#2A5A1A" },
		body = { kind = "mote", rate = 4, color = "#A6FF5A", to = "#2A7A1A" },
		light = 2.8,
		trail = { life = 0.55, color = "#A6FF5A", to = "#2A3A1A" },
		beam = { kind = "helix", color = "#D9FFB0", to = "#76FF03", width = 0.16, size = 1.8 },
		orbit = { -- lost souls
			count = 5,
			around = "body",
			motion = "swarm",
			shape = "Ball",
			size = { 0.45, 0.45, 0.45 },
			color = "#4FD61A",
			neon = true,
			radius = 2.8,
			speed = 1.1,
			tail = "#76FF03",
		},
		steps = { kind = "print", color = "#76FF03", size = 2.2 },
		ground = { color = "#76FF03", size = 6.5 },
		flourish = 3,
	},
	Dragonscale = {
		tip = { kind = "flame", rate = 8, color = "#FFC060" },
		shaft = { kind = "ember", rate = 6, color = "#FFD54F", to = "#D50000" },
		body = { kind = "ember", rate = 5, color = "#FFD54F", to = "#B71C1C" },
		light = 3,
		trail = { life = 0.6, color = "#FFD54F", to = "#B71C1C" },
		beam = { kind = "helix", color = "#FFD54F", to = "#FF3D2E", width = 0.22, size = 2.4 },
		orbit = { -- wings of red scales
			count = 8,
			around = "body",
			motion = "wings",
			shape = "Ball",
			size = { 0.75, 2.8, 0.2 },
			color = "#B71C1C",
			radius = 2.9,
			speed = 2.2,
		},
		steps = { kind = "print", color = "#FF3D1F", size = 2.6 },
		ground = { color = "#FFB03C", size = 7 },
		flourish = 3,
	},
	Stormforged = {
		tip = { kind = "spark", rate = 14, color = "#FFFFFF", to = "#FFE14D" },
		shaft = { kind = "spark", rate = 10, color = "#BFEFFF", to = "#40C4FF" },
		body = { kind = "mist", rate = 4, color = "#5A7A94" },
		light = 3,
		trail = { life = 0.6, color = "#E8FBFF", to = "#2F7BFF" },
		beam = { kind = "arc", color = "#FFFFFF", to = "#40C4FF", width = 0.2, size = 2 },
		orbit = { -- sparks racing round you
			count = 3,
			around = "body",
			shape = "Ball",
			size = { 0.4, 0.4, 0.4 },
			color = "#6FD6FF",
			neon = true,
			radius = 3,
			speed = 4.5,
			tail = "#FFE14D",
		},
		steps = { kind = "ripple", color = "#8FE0FF", size = 2.8 },
		ground = { color = "#40C4FF", size = 7 },
		strike = { every = 2.2, color = "#FFFFFF", to = "#40C4FF", width = 0.35 },
		flourish = 3,
	},
	Starlight = {
		tip = { kind = "star", rate = 6, color = "#FFE58A", to = "#E040FB" },
		shaft = { kind = "star", rate = 5, color = "#FFFFFF", to = "#A66BFF" },
		body = { kind = "star", rate = 5, color = "#FFE58A", to = "#7B5CFF" },
		light = 3.2,
		trail = { life = 0.65, color = "#FFE58A", to = "#7B2FFF" },
		beam = { kind = "helix", color = "#FFE58A", to = "#E040FB", width = 0.18, size = 2.4 },
		orbit = { -- your own constellation
			count = 7,
			around = "body",
			motion = "stars",
			shape = "Ball",
			size = { 0.4, 0.4, 0.4 },
			color = "#FFB300",
			neon = true,
			radius = 2.6,
			speed = 1,
			link = "#E8A6FF",
		},
		steps = { kind = "rune", color = "#E8A6FF", size = 3 },
		ground = { color = "#C77DFF", size = 7.5 },
		flourish = 3,
	},
	Void = { -- every step leaves a dark hole
		tip = { kind = "mote", rate = 6, color = "#E0A6FF", to = "#5A1AA8" },
		shaft = { kind = "ink", rate = 7, color = "#2A0A4A", to = "#0A0414" },
		body = { kind = "star", rate = 6, color = "#C98BFF", to = "#4A14FF" },
		light = 3.5,
		trail = { life = 0.7, color = "#C98BFF", to = "#14062A" },
		beam = { kind = "helix", color = "#B04BFF", to = "#5A1AFF", width = 0.24, size = 2.8 },
		orbit = { -- light falling into the black hole at the tip
			count = 8,
			around = "tip",
			motion = "pull",
			shape = "Ball",
			size = { 0.35, 0.35, 0.35 },
			color = "#B04BFF",
			neon = true,
			radius = 2.8,
			speed = 1.8,
			tail = "#C98BFF",
		},
		steps = { kind = "stain", color = "#2A0A5A", size = 3.2 },
		ground = { color = "#9B4BFF", size = 8 },
		flourish = 3,
	},
}
RodFx.rods = rods

-- Most particles this rod can have alive at once (every rate times its longest life).
function RodFx.alive(fx: Fx): number
	local n = 0
	for _, puff in { fx.tip or false, fx.shaft or false, fx.body or false } :: { any } do
		if puff then
			n += puff.rate * (RodFx.KINDS :: any)[puff.kind].life[2]
		end
	end
	if fx.steps then
		n += RodFx.STEP_RATE * (RodFx.STEPS :: any)[fx.steps.kind].life
	end
	if fx.ground then
		n += RodFx.GROUND_RATE * RodFx.GROUND_LIFE
	end
	return n
end

return RodFx
