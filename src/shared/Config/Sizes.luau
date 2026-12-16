--!strict
-- One size per animal, rolled independently. `scale` is visual only.

export type Size = { id: string, weight: number, scale: number, incomeMult: number }

local Sizes: { Size } = {
	{ id = "Tiny", weight = 12, scale = 0.6, incomeMult = 0.75 },
	{ id = "Small", weight = 20, scale = 0.8, incomeMult = 0.9 },
	{ id = "Normal", weight = 55, scale = 1, incomeMult = 1 },
	{ id = "Huge", weight = 11.5, scale = 1.5, incomeMult = 1.5 },
	{ id = "Colossal", weight = 1.5, scale = 2.2, incomeMult = 3 },
}

return Sizes
