--!strict
-- Lures: every catch rolls all lures on the rod (Util/Lures), and their multipliers multiply into one total.
-- A better rod carries more and better ones (`sets`); the `paid` ones are permanent Robux upgrades (Config/Shop: the
-- item's perk is the lure id), one extra slot each after the rod's own. The roll drives the QUALITY of the fish (tag,
-- variant, mutation, size: `quality` below), never its species: that one was picked in the water, at the rod's `real`.
-- A face: the total is multiplied by `mult`; weights of a lure add up to 100, so each is its chance in %.

export type Face = { mult: number, weight: number }
export type Lure = { id: string, name: string, color: string, faces: { Face } }

local types: { Lure } = { -- weakest first
	{
		id = "Jig",
		name = "Jig",
		color = "#AEB8C8",
		faces = {
			{ mult = 1, weight = 40 },
			{ mult = 2, weight = 35 },
			{ mult = 3, weight = 20 },
			{ mult = 4, weight = 5 },
		},
	},
	{
		id = "Spoon",
		name = "Spoon",
		color = "#FFC93D",
		faces = {
			{ mult = 1, weight = 15 },
			{ mult = 2, weight = 35 },
			{ mult = 3, weight = 30 },
			{ mult = 4, weight = 15 },
			{ mult = 5, weight = 5 },
		},
	},
	{
		id = "Spinner",
		name = "Spinner",
		color = "#3ED34A",
		faces = {
			{ mult = 1, weight = 5 },
			{ mult = 2, weight = 30 },
			{ mult = 3, weight = 35 },
			{ mult = 4, weight = 20 },
			{ mult = 5, weight = 10 },
		},
	},
	{
		id = "Crankbait",
		name = "Crankbait",
		color = "#2F9BFF",
		faces = {
			{ mult = 2, weight = 30 },
			{ mult = 3, weight = 30 },
			{ mult = 4, weight = 20 },
			{ mult = 5, weight = 15 },
			{ mult = 6, weight = 5 },
		},
	},
	{
		id = "Popper",
		name = "Popper",
		color = "#FF5A4D",
		faces = {
			{ mult = 2, weight = 20 },
			{ mult = 3, weight = 30 },
			{ mult = 4, weight = 25 },
			{ mult = 5, weight = 15 },
			{ mult = 6, weight = 10 },
		},
	},
	{
		id = "Squid",
		name = "Squid",
		color = "#B05CFF",
		faces = {
			{ mult = 2, weight = 12 },
			{ mult = 3, weight = 26 },
			{ mult = 4, weight = 26 },
			{ mult = 5, weight = 18 },
			{ mult = 6, weight = 12 },
			{ mult = 10, weight = 6 },
		},
	},
	-- paid (user call 2026-12-22): about +10%, +20%, +30% coins per fish, about x2 with all three
	{
		id = "RainbowLure",
		name = "Rainbow Lure",
		color = "#FF5CF0",
		faces = {
			{ mult = 1, weight = 30 },
			{ mult = 2, weight = 40 },
			{ mult = 3, weight = 20 },
			{ mult = 4, weight = 8 },
			{ mult = 5, weight = 2 },
		},
	},
	{
		id = "VoidLure",
		name = "Void Lure",
		color = "#7B2FFF",
		faces = {
			{ mult = 1, weight = 10 },
			{ mult = 2, weight = 30 },
			{ mult = 3, weight = 30 },
			{ mult = 5, weight = 20 },
			{ mult = 10, weight = 10 },
		},
	},
	{
		id = "GlitchLure",
		name = "Glitch Lure",
		color = "#00FFEE",
		faces = {
			{ mult = 1, weight = 5 },
			{ mult = 2, weight = 20 },
			{ mult = 3, weight = 25 },
			{ mult = 5, weight = 25 },
			{ mult = 10, weight = 20 },
			{ mult = 50, weight = 5 },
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
	quality = { exponent = 0.4, center = 0.96, drift = 0.015, min = 0.2, max = 30 },
}
