--!strict
-- Fish half of every hybrid: each species (Config/Species `fish`) swims on this fish type's tail
-- and fins instead of legs. Display name = "<species name> <fish name>". Sizes are in studs at Normal size.

export type FishType = {
	id: string,
	name: string,
	color: string, -- tail + fins
	accent: string, -- stripe / fin tips
	tail: number, -- tail fin size
	dorsal: number, -- top fin size (0 = none)
	spikes: boolean?, -- puffer spikes
}

local FishTypes: { FishType } = {
	{ id = "Goldfish", name = "Goldfish", color = "#FF9A3D", accent = "#FFE08A", tail = 1.3, dorsal = 0.6 },
	{ id = "Shark", name = "Shark", color = "#7E93AB", accent = "#E8EEF5", tail = 1.4, dorsal = 1.2 },
	{ id = "Clown", name = "Clownfish", color = "#FF7A1A", accent = "#FFFFFF", tail = 1, dorsal = 0.7 },
	{ id = "Puffer", name = "Puffer", color = "#F2C94C", accent = "#8A5A2B", tail = 0.8, dorsal = 0.4, spikes = true },
	{ id = "Angel", name = "Angelfish", color = "#4FB8FF", accent = "#FFE45C", tail = 1.2, dorsal = 1.5 },
	{ id = "Koi", name = "Koi", color = "#FF5B5B", accent = "#FFFFFF", tail = 1.5, dorsal = 0.5 },
}

return FishTypes
