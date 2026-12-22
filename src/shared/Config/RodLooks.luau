--!strict
-- How each rod in Economy.rods looks in the hand, by index (1 = Twig Rod). Pure art table.
-- body / glow / grip: colors of the Part fallback (the Blender meshes carry their own colors);
-- glow is also the neon tip color. No Reflectance: it mirrors the sky and washes the colors out.
-- fx (all optional, each tier adds or strengthens one): light = PointLight brightness at the tip,
-- sparkles / bubbles / aura = particles per second, trail = streak behind the tip in seconds.
-- fx is for the cards in the rod shop only. The rods themselves, in the hand and on the wall, use Config/RodFx.
export type RodLook = {
	body: string,
	grip: string,
	glow: string,
	fx: {
		light: number?,
		sparkles: number?,
		bubbles: number?,
		aura: number?,
		trail: number?,
	},
}

local RodLooks: { RodLook } = {
	{ body = "#8B5A2B", grip = "#6B4220", glow = "#FFD23F", fx = {} }, -- 1 Twig: plain, as before
	{ body = "#9CCB4F", grip = "#D9B77E", glow = "#FFE680", fx = { sparkles = 1 } }, -- 2 Bamboo
	{ body = "#B4C25A", grip = "#7A6A3E", glow = "#FFEA8C", fx = { sparkles = 1.1 } }, -- 3 Willow
	{ body = "#C4B86A", grip = "#5E7A3A", glow = "#FFEC9A", fx = { sparkles = 1.2 } }, -- 4 Reed
	{ body = "#C9A577", grip = "#8A5A36", glow = "#FFEEA8", fx = { sparkles = 1.3 } }, -- 5 Cork
	{ body = "#C9A23A", grip = "#5A4630", glow = "#FFF0B4", fx = { sparkles = 1.4 } }, -- 6 Brass
	{ body = "#A89F91", grip = "#6E5A48", glow = "#FFF2C2", fx = { sparkles = 1.5 } }, -- 7 Driftwood
	{ body = "#F4F1E8", grip = "#FF7A30", glow = "#FF9A3C", fx = { sparkles = 2, light = 0.5 } }, -- 8 Fiberglass
	{ body = "#5FE0C8", grip = "#1F6F78", glow = "#8FFFF0", fx = { sparkles = 2, light = 0.8 } }, -- 9 Seaglass
	{
		body = "#2E3440",
		grip = "#4FA3FF",
		glow = "#4FA3FF",
		fx = { sparkles = 2, light = 0.8, trail = 0.15 },
	}, -- 10 Carbon
	{ body = "#FF6F91", grip = "#FFB38A", glow = "#FFD0E0", fx = { bubbles = 2, light = 1, trail = 0.15 } }, -- 11 Coral
	{
		body = "#2F80ED",
		grip = "#BDE8FF",
		glow = "#7FE3FF",
		fx = { bubbles = 3, light = 1, trail = 0.2 },
	}, -- 12 Tidecaller
	{
		body = "#FFF4F8",
		grip = "#F2A7C3",
		glow = "#FFC2E2",
		fx = { sparkles = 3, light = 1.2, trail = 0.2 },
	}, -- 13 Pearl
	{
		body = "#14B8A6",
		grip = "#0B4F5C",
		glow = "#6CFFE0",
		fx = { bubbles = 3, sparkles = 2, light = 1.2, trail = 0.25 },
	}, -- 14 Riptide
	{
		body = "#283A70",
		grip = "#151E3F",
		glow = "#FFE14D",
		fx = { sparkles = 4, light = 1.5, trail = 0.25 },
	}, -- 15 Storm
	{
		body = "#F59E5B",
		grip = "#FFF0DC",
		glow = "#FFC46B",
		fx = { bubbles = 3, sparkles = 3, light = 1.5, trail = 0.3 },
	}, -- 16 Nautilus
	{ body = "#2A1B4A", grip = "#120A26", glow = "#B46CFF", fx = { aura = 3, sparkles = 3, light = 1.8, trail = 0.3 } }, -- 17 Abyssal
	{
		body = "#7B2FBE",
		grip = "#3B1166",
		glow = "#FF5FD2",
		fx = { aura = 4, bubbles = 3, light = 1.8, trail = 0.35 },
	}, -- 18 Kraken
	{
		body = "#1E3A8A",
		grip = "#0F1B45",
		glow = "#5EF2FF",
		fx = { aura = 4, sparkles = 4, light = 2, trail = 0.4 },
	}, -- 19 Maelstrom
	{
		body = "#0F766E",
		grip = "#E8B64C",
		glow = "#7CFFB2",
		fx = { aura = 5, sparkles = 5, light = 2.2, trail = 0.45 },
	}, -- 20 Leviathan
	{
		body = "#F2C14E",
		grip = "#0E4D6E",
		glow = "#5EFFF7",
		fx = { aura = 6, sparkles = 6, bubbles = 3, light = 2.5, trail = 0.5 },
	}, -- 21 Trident
	{
		body = "#5A1E0E",
		grip = "#2A0A04",
		glow = "#FF6D00",
		fx = { aura = 6, sparkles = 7, light = 2.6, trail = 0.5 },
	}, -- 22 Ember
	{
		body = "#CFEFFF",
		grip = "#2A5A7A",
		glow = "#80E8FF",
		fx = { aura = 6, sparkles = 7, bubbles = 3, light = 2.6, trail = 0.5 },
	}, -- 23 Glacier
	{
		body = "#F5F0E0",
		grip = "#C9A227",
		glow = "#4DD0E1",
		fx = { aura = 7, sparkles = 7, bubbles = 3, light = 2.8, trail = 0.55 },
	}, -- 24 Atlantean
	{
		body = "#E8E8D0",
		grip = "#3A3A2A",
		glow = "#76FF03",
		fx = { aura = 7, sparkles = 8, light = 2.8, trail = 0.55 },
	}, -- 25 Bone
	{
		body = "#B71C1C",
		grip = "#3E1010",
		glow = "#FFD54F",
		fx = { aura = 8, sparkles = 8, light = 3, trail = 0.6 },
	}, -- 26 Dragonscale
	{
		body = "#455A64",
		grip = "#1A2A35",
		glow = "#40C4FF",
		fx = { aura = 8, sparkles = 9, light = 3, trail = 0.6 },
	}, -- 27 Stormforged
	{
		body = "#2A1A5E",
		grip = "#FFD54F",
		glow = "#E040FB",
		fx = { aura = 9, sparkles = 9, bubbles = 3, light = 3.2, trail = 0.65 },
	}, -- 28 Starlight
	{
		body = "#120A18",
		grip = "#4A148C",
		glow = "#76FF03",
		fx = { aura = 10, sparkles = 10, bubbles = 4, light = 3.5, trail = 0.7 },
	}, -- 29 Void
}

return RodLooks
