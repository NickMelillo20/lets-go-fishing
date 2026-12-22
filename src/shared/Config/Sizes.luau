--!strict
-- One size per animal, rolled independently. `scale` is visual only (hatch, hands, pictures).
-- Aquarium only (client AquariumLife, visual): `tank` = size in the tank relative to the animal at
-- scale 1, `swim` = speed and tail-beat multiplier (above 1 also darts), `breach` = share of the animal's
-- height allowed above the water, so Huge and Gigantic ones tower out over the rim.

export type Size = {
	id: string,
	weight: number,
	scale: number,
	incomeMult: number,
	tank: number,
	swim: number,
	breach: number,
}

local Sizes: { Size } = {
	{ id = "Tiny", weight = 10, scale = 0.6, incomeMult = 0.75, tank = 0.65, swim = 1.5, breach = 0 },
	{ id = "Small", weight = 17, scale = 0.8, incomeMult = 0.9, tank = 0.85, swim = 1.2, breach = 0 },
	{ id = "Normal", weight = 42, scale = 1, incomeMult = 1, tank = 1.25, swim = 1, breach = 0 },
	{ id = "Big", weight = 19, scale = 1.25, incomeMult = 1.2, tank = 1.8, swim = 0.85, breach = 0 },
	{ id = "Huge", weight = 10, scale = 1.5, incomeMult = 1.5, tank = 2.8, swim = 0.7, breach = 0.25 },
	{ id = "Gigantic", weight = 2, scale = 2.2, incomeMult = 3, tank = 4.4, swim = 0.5, breach = 0.45 },
}

return Sizes
