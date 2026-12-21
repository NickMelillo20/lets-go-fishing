--!strict
-- The tag every fish gets (GOOD, GREAT, SUPER, ...), rolled on its own: it has nothing to do with rarity, Shiny or
-- Prismatic, and it changes the income only a little. Lowest first: the egg climbs this list and stops on the real one.
-- weight = chance in % (sum 100). A new tag is one line here.

export type Grade = { id: string, weight: number, incomeMult: number, color: string }

local Grades: { Grade } = {
	{ id = "Good", weight = 40, incomeMult = 1, color = "#5BE37A" },
	{ id = "Great", weight = 25, incomeMult = 1.1, color = "#4DA6FF" },
	{ id = "Super", weight = 16, incomeMult = 1.25, color = "#FF6BD0" },
	{ id = "Amazing", weight = 10, incomeMult = 1.4, color = "#A259FF" },
	{ id = "Unreal", weight = 5.5, incomeMult = 1.6, color = "#2EF2C2" },
	{ id = "Insane", weight = 3, incomeMult = 1.8, color = "#FF4D5E" },
	{ id = "Godly", weight = 0.5, incomeMult = 2, color = "#FFE03D" },
}

return Grades
