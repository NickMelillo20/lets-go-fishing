--!strict
-- Lures: every catch rolls all lures on the rod (Util/Lures), and their multipliers multiply into one total.
-- A better rod carries more and better ones (`sets`); the `paid` ones are permanent Robux upgrades (Config/Shop: the
-- item's perk is the lure id), one extra slot each after the rod's own. The roll drives the QUALITY of the fish (tag,
-- variant, mutation, size: `quality` below), never its species: that one was picked in the water, at the rod's `real`.
-- Every rod lure can hit a jackpot (user 2026-12-22): x25, x100 or x1,000, 5% together, so any rod can roll 1,000+.
-- A face: the total is multiplied by `mult`; weights of a lure add up to 100, so each is its chance in %.

export type Face = { mult: number, weight: number }
export type Lure = { id: string, name: string, faces: { Face } }

local types: { Lure } = { -- weakest first
	{
		id = "Jig",
		name = "Jig",
		faces = {
			{ mult = 1, weight = 38 },
			{ mult = 2, weight = 32 },
			{ mult = 3, weight = 18 },
			{ mult = 5, weight = 7 },
			{ mult = 25, weight = 3 },
			{ mult = 100, weight = 1.5 },
			{ mult = 1000, weight = 0.5 },
		},
	},
	{
		id = "Spoon",
		name = "Spoon",
		faces = {
			{ mult = 1, weight = 15 },
			{ mult = 2, weight = 33 },
			{ mult = 3, weight = 28 },
			{ mult = 4, weight = 13 },
			{ mult = 5, weight = 6 },
			{ mult = 25, weight = 3 },
			{ mult = 100, weight = 1.5 },
			{ mult = 1000, weight = 0.5 },
		},
	},
	{
		id = "Spinner",
		name = "Spinner",
		faces = {
			{ mult = 1, weight = 5 },
			{ mult = 2, weight = 29 },
			{ mult = 3, weight = 33 },
			{ mult = 4, weight = 18 },
			{ mult = 5, weight = 10 },
			{ mult = 25, weight = 3 },
			{ mult = 100, weight = 1.5 },
			{ mult = 1000, weight = 0.5 },
		},
	},
	{
		id = "Crankbait",
		name = "Crankbait",
		faces = {
			{ mult = 2, weight = 29 },
			{ mult = 3, weight = 29 },
			{ mult = 4, weight = 19 },
			{ mult = 5, weight = 13 },
			{ mult = 6, weight = 5 },
			{ mult = 25, weight = 3 },
			{ mult = 100, weight = 1.5 },
			{ mult = 1000, weight = 0.5 },
		},
	},
	{
		id = "Popper",
		name = "Popper",
		faces = {
			{ mult = 2, weight = 19 },
			{ mult = 3, weight = 29 },
			{ mult = 4, weight = 24 },
			{ mult = 5, weight = 14 },
			{ mult = 6, weight = 9 },
			{ mult = 25, weight = 3 },
			{ mult = 100, weight = 1.5 },
			{ mult = 1000, weight = 0.5 },
		},
	},
	{
		id = "Squid",
		name = "Squid",
		faces = {
			{ mult = 2, weight = 12 },
			{ mult = 3, weight = 25 },
			{ mult = 4, weight = 25 },
			{ mult = 5, weight = 17 },
			{ mult = 6, weight = 11 },
			{ mult = 10, weight = 5 },
			{ mult = 25, weight = 3 },
			{ mult = 100, weight = 1.5 },
			{ mult = 1000, weight = 0.5 },
		},
	},
	-- paid (user call 2026-12-22): about +10%, +20%, +30% coins per fish, about x2 with all three
	{
		id = "RainbowLure",
		name = "Rainbow Lure",
		faces = {
			{ mult = 1, weight = 26 },
			{ mult = 2, weight = 38 },
			{ mult = 3, weight = 20 },
			{ mult = 4, weight = 9 },
			{ mult = 5, weight = 4 },
			{ mult = 25, weight = 2 },
			{ mult = 100, weight = 1 },
		},
	},
	{
		id = "VoidLure",
		name = "Void Lure",
		faces = {
			{ mult = 1, weight = 8 },
			{ mult = 2, weight = 24 },
			{ mult = 3, weight = 27 },
			{ mult = 5, weight = 20 },
			{ mult = 10, weight = 12 },
			{ mult = 25, weight = 5 },
			{ mult = 100, weight = 3 },
			{ mult = 1000, weight = 1 },
		},
	},
	{
		id = "GlitchLure",
		name = "Glitch Lure",
		faces = {
			{ mult = 1, weight = 4 },
			{ mult = 2, weight = 14 },
			{ mult = 3, weight = 20 },
			{ mult = 5, weight = 24 },
			{ mult = 10, weight = 20 },
			{ mult = 50, weight = 10 },
			{ mult = 100, weight = 6 },
			{ mult = 1000, weight = 2 },
		},
	},
}

-- rod id -> its lures, best first, at most 8. Every rod beats the one before (tests/lures.spec.luau).
local sets: { [string]: { string } } = {
	Twig = { "Jig" },
	Bamboo = { "Spoon" },
	Willow = { "Spoon", "Jig" },
	Reed = { "Spoon", "Spoon" },
	Cork = { "Spoon", "Spoon", "Jig" },
	Brass = { "Spoon", "Spoon", "Spoon" },
	Driftwood = { "Spoon", "Spoon", "Spoon", "Jig" },
	Fiberglass = { "Spoon", "Spoon", "Spoon", "Spoon" },
	Seaglass = { "Spoon", "Spoon", "Spoon", "Spoon", "Jig" },
	Carbon = { "Spoon", "Spoon", "Spoon", "Spoon", "Spoon" },
	Coral = { "Spoon", "Spoon", "Spoon", "Spoon", "Spoon", "Jig" },
	Tidecaller = { "Spoon", "Spoon", "Spoon", "Spoon", "Spoon", "Spoon" },
	Pearl = { "Spoon", "Spoon", "Spoon", "Spoon", "Spoon", "Spoon", "Jig" },
	Riptide = { "Spoon", "Spoon", "Spoon", "Spoon", "Spoon", "Spoon", "Spoon" },
	Storm = { "Spoon", "Spoon", "Spoon", "Spoon", "Spoon", "Spoon", "Spoon", "Jig" },
	Nautilus = { "Spoon", "Spoon", "Spoon", "Spoon", "Spoon", "Spoon", "Spoon", "Spoon" },
	Abyssal = { "Spinner", "Spoon", "Spoon", "Spoon", "Spoon", "Spoon", "Spoon", "Spoon" },
	Kraken = { "Spinner", "Spinner", "Spoon", "Spoon", "Spoon", "Spoon", "Spoon", "Spoon" },
	Maelstrom = { "Crankbait", "Spinner", "Spinner", "Spoon", "Spoon", "Spoon", "Spoon", "Spoon" },
	Leviathan = { "Crankbait", "Crankbait", "Spinner", "Spinner", "Spoon", "Spoon", "Spoon", "Spoon" },
	Trident = { "Popper", "Crankbait", "Crankbait", "Spinner", "Spinner", "Spoon", "Spoon", "Spoon" },
	Ember = { "Popper", "Popper", "Crankbait", "Crankbait", "Spinner", "Spinner", "Spoon", "Spoon" },
	Glacier = { "Squid", "Popper", "Popper", "Crankbait", "Crankbait", "Spinner", "Spinner", "Spoon" },
	Atlantean = { "Squid", "Squid", "Popper", "Popper", "Crankbait", "Crankbait", "Spinner", "Spinner" },
	Bone = { "Squid", "Squid", "Squid", "Popper", "Popper", "Crankbait", "Crankbait", "Spinner" },
	Dragonscale = { "Squid", "Squid", "Squid", "Squid", "Popper", "Popper", "Crankbait", "Crankbait" },
	Stormforged = { "Squid", "Squid", "Squid", "Squid", "Squid", "Popper", "Popper", "Crankbait" },
	Starlight = { "Squid", "Squid", "Squid", "Squid", "Squid", "Squid", "Popper", "Popper" },
	Void = { "Squid", "Squid", "Squid", "Squid", "Squid", "Squid", "Squid", "Squid" },
}

return {
	types = types,
	sets = sets,
	paid = { "RainbowLure", "VoidLure", "GlitchLure" }, -- shown in this order after the rod's lures
	-- Quality luck of a roll (Util/Lures.quality) = center x typical ^ drift x (total ^ exponent / its average on this rod),
	-- clamped to min..max; typical = the rod's typical total. x1 = the plain tables of Config/Grades, Shines, Mutations
	-- and Sizes. Dividing by the rod's own average keeps incomes where the economy was balanced (tools/lure_income.luau:
	-- within 5% for every rod); drift makes each rod a little better than the last. Paid lures are not in that average,
	-- so they are pure gain.
	quality = { exponent = 0.3, center = 0.97, drift = 0.02, min = 0.2, max = 100 },
}
