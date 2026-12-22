--!strict
-- Lures: every catch rolls all lures on the rod (Util/Lures), and their multipliers multiply into one total.
-- A better rod carries more and better ones (`sets`); the `paid` ones are permanent Robux upgrades (Config/Shop: the
-- item's perk is the lure id), one extra slot each after the rod's own. The roll drives the QUALITY of the fish (tag,
-- variant, mutation, size: `quality` below), never its species: that one was picked in the water, at the rod's `real`.
-- Most rolls are small on purpose, x1 on the first rod: a big number has to stand out. Every rod lure can hit a jackpot
-- (user 2026-12-22): x25, x100 or x1,000, 1.7% together, so any rod can roll 1,000+.
-- A face: the total is multiplied by `mult`; weights of a lure add up to 100, so each is its chance in %.

export type Face = { mult: number, weight: number }
export type Lure = { id: string, name: string, faces: { Face } }

local types: { Lure } = { -- weakest first
	{
		id = "Jig",
		name = "Jig",
		faces = {
			{ mult = 1, weight = 84 },
			{ mult = 2, weight = 11.3 },
			{ mult = 3, weight = 3 },
			{ mult = 25, weight = 1 },
			{ mult = 100, weight = 0.5 },
			{ mult = 1000, weight = 0.2 },
		},
	},
	{
		id = "Spoon",
		name = "Spoon",
		faces = {
			{ mult = 1, weight = 78 },
			{ mult = 2, weight = 16 },
			{ mult = 3, weight = 4.3 },
			{ mult = 25, weight = 1 },
			{ mult = 100, weight = 0.5 },
			{ mult = 1000, weight = 0.2 },
		},
	},
	{
		id = "Spinner",
		name = "Spinner",
		faces = {
			{ mult = 1, weight = 72 },
			{ mult = 2, weight = 20 },
			{ mult = 3, weight = 6.3 },
			{ mult = 25, weight = 1 },
			{ mult = 100, weight = 0.5 },
			{ mult = 1000, weight = 0.2 },
		},
	},
	{
		id = "Crankbait",
		name = "Crankbait",
		faces = {
			{ mult = 1, weight = 66 },
			{ mult = 2, weight = 22 },
			{ mult = 3, weight = 9 },
			{ mult = 5, weight = 1.3 },
			{ mult = 25, weight = 1 },
			{ mult = 100, weight = 0.5 },
			{ mult = 1000, weight = 0.2 },
		},
	},
	{
		id = "Popper",
		name = "Popper",
		faces = {
			{ mult = 1, weight = 60 },
			{ mult = 2, weight = 25 },
			{ mult = 3, weight = 11 },
			{ mult = 5, weight = 2.3 },
			{ mult = 25, weight = 1 },
			{ mult = 100, weight = 0.5 },
			{ mult = 1000, weight = 0.2 },
		},
	},
	{
		id = "Squid",
		name = "Squid",
		faces = {
			{ mult = 1, weight = 54 },
			{ mult = 2, weight = 28 },
			{ mult = 3, weight = 13 },
			{ mult = 5, weight = 3.3 },
			{ mult = 25, weight = 1 },
			{ mult = 100, weight = 0.5 },
			{ mult = 1000, weight = 0.2 },
		},
	},
	-- paid (user call 2026-12-22): about +10%, +20%, +30% coins per fish, about x2 with all three
	{
		id = "RainbowLure",
		name = "Rainbow Lure",
		faces = {
			{ mult = 1, weight = 72 },
			{ mult = 2, weight = 18.5 },
			{ mult = 3, weight = 6 },
			{ mult = 5, weight = 2.5 },
			{ mult = 25, weight = 0.7 },
			{ mult = 100, weight = 0.3 },
		},
	},
	{
		id = "VoidLure",
		name = "Void Lure",
		faces = {
			{ mult = 1, weight = 56 },
			{ mult = 2, weight = 26 },
			{ mult = 3, weight = 11 },
			{ mult = 5, weight = 4.5 },
			{ mult = 10, weight = 1.4 },
			{ mult = 25, weight = 0.6 },
			{ mult = 100, weight = 0.4 },
			{ mult = 1000, weight = 0.1 },
		},
	},
	{
		id = "GlitchLure",
		name = "Glitch Lure",
		faces = {
			{ mult = 1, weight = 42 },
			{ mult = 2, weight = 28 },
			{ mult = 3, weight = 16 },
			{ mult = 5, weight = 8.5 },
			{ mult = 10, weight = 3 },
			{ mult = 50, weight = 1.4 },
			{ mult = 100, weight = 0.7 },
			{ mult = 1000, weight = 0.4 },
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
	-- The luck of a catch = its lures x everything else that multiplies luck (Progress.luckPieces): the total on screen.
	-- Quality luck = base x total ^ exponent, the same on every rod (Util/Lures.quality); 1 = the plain tables of
	-- Config/Grades, Shines, Mutations and Sizes. base under 1: a catch without luck is plainer than those (about x7 = 1).
	-- The sure Shiny waits until x10,000: each new variant is an index entry, and those pay Reach (tools/simulate_economy).
	quality = { base = 0.5, exponent = 0.35, max = 100 },
	-- What a total makes certain, on top of the better odds (user 2026-12-22: "luck should feel important"): this tag,
	-- size, mutation and variant or better. Lowest first, each one keeps what the ones before it promise. text = shown in the luck roll.
	-- Not for Prismatic Eggs: their odds are on the shop card.
	sure = {
		{ from = 10, grade = "Super", text = "SUPER OR BETTER" },
		{ from = 50, grade = "Amazing", size = "Big", text = "BIG OR LARGER" },
		{ from = 100, mutation = "Golden", text = "GOLDEN OR BETTER" },
		{ from = 1000, grade = "Unreal", mutation = "Diamond", text = "DIAMOND OR BETTER" },
		{ from = 10000, grade = "Insane", size = "Huge", shine = "Shiny", text = "HUGE + SHINY + DIAMOND" },
		{ from = 100000, grade = "Godly", shine = "Radiant", text = "GODLY + RADIANT + DIAMOND" },
	},
}
