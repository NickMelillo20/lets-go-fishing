--!strict
-- The effects of each held rod, by Economy.rods id. Pure data; src/client/RodFx.luau draws it for every player.
-- Every rod has a glow, pieces with a shape and a `motion` of their own (no two alike) and a tip effect. They climb with
-- the price: 1-7 small and at the rod, 8-13 a light and a streak, 14-21 beams and pieces round the player, 22-29 nearly
-- every layer.
-- (Config/RodLooks.fx is only for the cards in the rod shop.) A holiday rod is one more entry here.

export type Puff = { kind: string, rate: number, color: string, to: string? } -- rate: particles per second
export type Orbit = {
	count: number,
	around: "tip" | "body" | "shaft",
	motion: string, -- how they move, Util/RodMotion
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
	glow: { color: string, width: number }, -- soft shine around the whole rod, studs wide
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
	-- small and at the rod
	Twig = {
		glow = { color = "#FFD98A", width = 1.60 },
		tip = { kind = "glint", rate = 0.5, color = "#FFE9A8" },
		orbit = { -- a falling leaf
			count = 1,
			around = "tip",
			motion = "flutter",
			shape = "Ball",
			size = { 0.45, 0.08, 0.25 },
			color = "#7DBB45",
			radius = 0.6,
			speed = 1.2,
		},
	},
	Bamboo = {
		glow = { color = "#B8F56A", width = 1.67 },
		tip = { kind = "glint", rate = 0.8, color = "#D8FF8A" },
		orbit = { -- leaves winding up the cane
			count = 3,
			around = "shaft",
			motion = "climb",
			shape = "Ball",
			size = { 0.5, 0.18, 0.08 },
			color = "#8ED14A",
			radius = 0.4,
			speed = 1,
		},
	},
	Willow = {
		glow = { color = "#8FE070", width = 1.74 },
		tip = { kind = "glint", rate = 0.9, color = "#A6F08A" },
		orbit = { -- hanging willow strands
			count = 4,
			around = "tip",
			motion = "droop",
			shape = "Ball",
			size = { 0.14, 1.5, 0.14 },
			color = "#8CC95A",
			radius = 0.45,
			speed = 1.4,
		},
	},
	Reed = {
		glow = { color = "#F0D878", width = 1.81 },
		tip = { kind = "glint", rate = 1, color = "#F2E39A" },
		orbit = { -- reed blades
			count = 5,
			around = "tip",
			motion = "fan",
			shape = "Wedge",
			size = { 0.1, 0.9, 0.22 },
			color = "#D9C46A",
			radius = 0.8,
			speed = 1.5,
		},
	},
	Cork = {
		glow = { color = "#FF9A7A", width = 1.88 },
		tip = { kind = "glint", rate = 1.2, color = "#FF9A8A" },
		orbit = { -- a red float on the waves
			count = 1,
			around = "tip",
			motion = "float",
			shape = "Ball",
			size = { 0.5, 0.6, 0.5 },
			color = "#FF4D3D",
			radius = 0.9,
			speed = 2.4,
		},
	},
	Brass = {
		glow = { color = "#FFC53A", width = 1.95 },
		tip = { kind = "glint", rate = 1.5, color = "#FFD23F" },
		orbit = { -- cog teeth, one notch at a time
			count = 6,
			around = "tip",
			motion = "gear",
			shape = "Block",
			size = { 0.35, 0.2, 0.15 },
			color = "#E0A92E",
			radius = 0.65,
			speed = 1.5,
		},
	},
	Driftwood = {
		glow = { color = "#8FD8F0", width = 2.02 },
		tip = { kind = "bubble", rate = 1.5, color = "#D9F2FF" },
		orbit = { -- driftwood chips
			count = 3,
			around = "tip",
			motion = "eight",
			shape = "Block",
			size = { 0.5, 0.16, 0.22 },
			color = "#B39B80",
			radius = 1,
			speed = 1.6,
		},
	},
	-- a themed tip, a light and a streak
	Fiberglass = {
		glow = { color = "#FF9A3C", width = 2.09 },
		tip = { kind = "glint", rate = 2, color = "#FF9A3C" },
		light = 0.5,
		trail = { life = 0.15, color = "#FF9A3C", to = "#FFFFFF" },
		orbit = { -- light hoops shooting up the rod
			count = 3,
			around = "shaft",
			motion = "slide",
			shape = "Block",
			size = { 0.5, 0.5, 0.08 },
			color = "#FF9A3C",
			neon = true,
			radius = 0.3,
			speed = 1.8,
		},
	},
	Seaglass = {
		glow = { color = "#5FF0D8", width = 2.16 },
		tip = { kind = "mote", rate = 2, color = "#8FFFF0", to = "#3FC9A8" },
		light = 0.8,
		trail = { life = 0.18, color = "#8FFFF0", to = "#D9FFF6" },
		orbit = { -- tumbling glass, two rings
			count = 6,
			around = "tip",
			motion = "counter",
			shape = "Wedge",
			size = { 0.2, 0.35, 0.3 },
			color = "#5FE8C8",
			neon = true,
			radius = 1,
			speed = 1.4,
		},
	},
	Carbon = {
		glow = { color = "#FF4545", width = 2.23 },
		tip = { kind = "spark", rate = 4, color = "#FF5A5A", to = "#FFD0B0" },
		light = 0.8,
		trail = { life = 0.2, color = "#FF4545", to = "#5A1020" },
		orbit = { -- racing lights on both sides
			count = 2,
			around = "shaft",
			motion = "shuttle",
			shape = "Block",
			size = { 0.1, 0.1, 0.9 },
			color = "#FF3030",
			neon = true,
			radius = 0.3,
			speed = 2.6,
			tail = "#FF7A6A",
		},
	},
	Coral = {
		glow = { color = "#FF7F9F", width = 2.30 },
		tip = { kind = "bubble", rate = 3, color = "#FFD0E0" },
		shaft = { kind = "mote", rate = 1.5, color = "#FF8FA8" },
		light = 1,
		trail = { life = 0.2, color = "#FF6F91", to = "#FFD0B0" },
		orbit = { -- a coral flower
			count = 6,
			around = "tip",
			motion = "bloom",
			shape = "Ball",
			size = { 0.28, 0.85, 0.14 },
			color = "#FF6F91",
			radius = 0.65,
			speed = 1.2,
		},
	},
	Tidecaller = {
		glow = { color = "#4FB0FF", width = 2.37 },
		tip = { kind = "bubble", rate = 3, color = "#BDE8FF" },
		light = 1,
		trail = { life = 0.25, color = "#4FA3FF", to = "#D9F6FF" },
		steps = { kind = "ripple", color = "#7FD4FF", size = 1.6 },
		orbit = { -- a ring of drops with a wave in it
			count = 8,
			around = "body",
			motion = "tide",
			shape = "Ball",
			size = { 0.32, 0.45, 0.32 },
			color = "#4FB0FF",
			neon = true,
			radius = 2.4,
			speed = 1.3,
		},
	},
	Pearl = {
		glow = { color = "#FFB8E0", width = 2.44 },
		tip = { kind = "glint", rate = 3, color = "#FFE3F2", to = "#C9E8FF" },
		light = 1.2,
		trail = { life = 0.25, color = "#FFC2E2", to = "#FFFFFF" },
		orbit = { -- pearls like an atom
			count = 4,
			around = "tip",
			motion = "atom",
			shape = "Ball",
			size = { 0.36, 0.36, 0.36 },
			color = "#FFEAF6",
			radius = 1,
			speed = 2.2,
			tail = "#FFC2E2",
		},
	},
	-- beams and orbiting pieces
	Riptide = {
		glow = { color = "#2FE8D0", width = 2.51 },
		tip = { kind = "bubble", rate = 4, color = "#9FFFF0" },
		shaft = { kind = "mote", rate = 2, color = "#6CFFE0" },
		light = 1.2,
		trail = { life = 0.3, color = "#14D8C0", to = "#D9FFF8" },
		beam = { kind = "helix", color = "#6CFFE0", to = "#14B8A6", width = 0.16, size = 1.6 },
		flourish = 2,
		orbit = { -- a water spout
			count = 8,
			around = "shaft",
			motion = "funnel",
			shape = "Ball",
			size = { 0.3, 0.3, 0.3 },
			color = "#2FE8D0",
			neon = true,
			radius = 1.1,
			speed = 4,
			tail = "#9FFFF0",
		},
	},
	Storm = {
		glow = { color = "#FFE14D", width = 2.58 },
		tip = { kind = "spark", rate = 8, color = "#FFE14D", to = "#FFFFFF" },
		shaft = { kind = "spark", rate = 4, color = "#8FB4FF" },
		light = 1.5,
		trail = { life = 0.25, color = "#FFE14D", to = "#283A70" },
		beam = { kind = "arc", color = "#FFF3A0", to = "#FFE14D", width = 0.14, size = 1.2 },
		flourish = 2,
		orbit = { -- sparks flashing here and there
			count = 5,
			around = "tip",
			motion = "jump",
			shape = "Block",
			size = { 0.14, 0.7, 0.14 },
			color = "#FFD21F",
			neon = true,
			radius = 1.2,
			speed = 2.2,
		},
	},
	Nautilus = {
		glow = { color = "#FFA65B", width = 2.65 },
		tip = { kind = "bubble", rate = 3, color = "#FFE0B8" },
		shaft = { kind = "mote", rate = 3, color = "#FFC46B" },
		light = 1.5,
		trail = { life = 0.3, color = "#F59E5B", to = "#FFF0DC" },
		flourish = 2,
		orbit = { -- a turning shell
			count = 8,
			around = "tip",
			motion = "spiral",
			link = "#FFE0B8",
			shape = "Ball",
			size = { 0.34, 0.34, 0.34 },
			color = "#FF9A4A",
			radius = 1.3,
			speed = 1.2,
		},
	},
	Abyssal = { -- little lures in the dark
		glow = { color = "#8A4BFF", width = 2.72 },
		tip = { kind = "mote", rate = 3, color = "#D9A6FF", to = "#6A3BFF" },
		shaft = { kind = "mist", rate = 4, color = "#5B2FA8" },
		light = 1.8,
		trail = { life = 0.35, color = "#B46CFF", to = "#1A0F3A" },
		flourish = 2,
		orbit = { -- lures in the dark
			count = 6,
			around = "body",
			motion = "blink",
			shape = "Ball",
			size = { 0.35, 0.35, 0.35 },
			color = "#A050FF",
			neon = true,
			radius = 2.6,
			speed = 1,
		},
	},
	Kraken = { -- ink, and two tentacles of light round the shaft
		glow = { color = "#A050F0", width = 2.79 },
		tip = { kind = "bubble", rate = 3, color = "#A6FFCF" },
		shaft = { kind = "ink", rate = 5, color = "#3B1166", to = "#7B2FBE" },
		light = 1.8,
		trail = { life = 0.4, color = "#B05CFF", to = "#2BD48A" },
		beam = { kind = "helix", color = "#9B4BE0", to = "#2BD48A", width = 0.26, size = 2.2 },
		steps = { kind = "stain", color = "#4A1880", size = 1.8 },
		flourish = 2,
		orbit = { -- two tentacles behind the back
			count = 8,
			around = "body",
			motion = "tentacles",
			link = "#B05CFF",
			shape = "Ball",
			size = { 0.5, 0.5, 0.5 },
			color = "#7B2FBE",
			radius = 2.4,
			speed = 2,
		},
	},
	Maelstrom = {
		glow = { color = "#4FA8FF", width = 2.86 },
		tip = { kind = "mist", rate = 4, color = "#BFEFFF" },
		shaft = { kind = "bubble", rate = 4, color = "#5EF2FF" },
		light = 2,
		trail = { life = 0.45, color = "#5EF2FF", to = "#1E3A8A" },
		beam = { kind = "helix", color = "#BFF6FF", to = "#3F7BFF", width = 0.2, size = 3 },
		steps = { kind = "ripple", color = "#7FE3FF", size = 2 },
		flourish = 2,
		orbit = { -- a whirlpool at your feet
			count = 8,
			around = "body",
			motion = "whirlpool",
			shape = "Ball",
			size = { 0.45, 0.2, 0.45 },
			color = "#4FC8FF",
			neon = true,
			radius = 3,
			speed = 2.4,
			tail = "#BFF6FF",
		},
	},
	Leviathan = {
		glow = { color = "#3FE8A0", width = 2.93 },
		tip = { kind = "star", rate = 3, color = "#7CFFB2", to = "#E8B64C" },
		shaft = { kind = "mote", rate = 4, color = "#3FE0A0" },
		light = 2.2,
		trail = { life = 0.45, color = "#7CFFB2", to = "#0F766E" },
		steps = { kind = "ripple", color = "#7CFFB2", size = 2.2 },
		flourish = 2,
		orbit = { -- a sea serpent round you
			count = 8,
			around = "body",
			motion = "serpent",
			link = "#E8B64C",
			shape = "Ball",
			size = { 0.6, 0.6, 1.1 },
			color = "#1FA878",
			radius = 2.7,
			speed = 1.5,
		},
	},
	Trident = {
		glow = { color = "#FFD23F", width = 3.00 },
		tip = { kind = "star", rate = 4, color = "#5EFFF7", to = "#FFE58A" },
		shaft = { kind = "bubble", rate = 4, color = "#BFFFFB" },
		light = 2.5,
		trail = { life = 0.5, color = "#FFD23F", to = "#5EFFF7" },
		beam = { kind = "helix", color = "#5EFFF7", to = "#FFD23F", width = 0.2, size = 2 },
		steps = { kind = "ripple", color = "#5EFFF7", size = 2.4 },
		flourish = 2,
		orbit = { -- three gold spears behind the back
			count = 3,
			around = "body",
			motion = "spears",
			shape = "Wedge",
			size = { 0.22, 2.4, 0.4 },
			color = "#FFC93C",
			radius = 1.5,
			speed = 2.4,
		},
	},
	-- the deep regions: every layer
	Ember = {
		glow = { color = "#FF6D00", width = 3.07 },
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
		glow = { color = "#80DCFF", width = 3.14 },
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
		glow = { color = "#4DD0E1", width = 3.21 },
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
		glow = { color = "#76FF03", width = 3.28 },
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
		glow = { color = "#FF4A2A", width = 3.35 },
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
		glow = { color = "#40C4FF", width = 3.42 },
		tip = { kind = "spark", rate = 14, color = "#FFFFFF", to = "#FFE14D" },
		shaft = { kind = "spark", rate = 10, color = "#BFEFFF", to = "#40C4FF" },
		body = { kind = "mist", rate = 4, color = "#5A7A94" },
		light = 3,
		trail = { life = 0.6, color = "#E8FBFF", to = "#2F7BFF" },
		beam = { kind = "arc", color = "#FFFFFF", to = "#40C4FF", width = 0.2, size = 2 },
		orbit = { -- sparks racing round you
			count = 3,
			around = "body",
			motion = "circle",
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
		glow = { color = "#D070FF", width = 3.49 },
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
		glow = { color = "#8A2BFF", width = 3.56 },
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
