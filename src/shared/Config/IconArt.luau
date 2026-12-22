--!strict
-- The drawn icons (luck roll, lures, Reach packs, Christmas Eggs), packed into 1024 px sheets by `python tools/cut_icons.py`:
-- `columns` x `columns` cells per sheet, in the order below (the script reads that list). Upload a sheet as an Image and
-- put its number in `sheets`; while a number is "" the 3D models show instead.
local IconArt = {}

IconArt.sheets = { "rbxassetid://93332988130256", "rbxassetid://88882501534407" } -- assets/icons/sheet1.png and sheet2.png
IconArt.cell = 256
IconArt.columns = 4
-- stylua: ignore
IconArt.order = {
	"depth", "rewards", "plants", "christmas",
	"charms", "boost", "waters", "cast",
	"super", "egg", "Jig", "Spoon",
	"Spinner", "Crankbait", "Popper", "Squid",
	"RainbowLure", "VoidLure", "GlitchLure", "reachPack1",
	"reachPack2", "reachPack3", "christmasEggs1", "christmasEggs3",
	"christmasEggs10", "christmasEggs50",
}

-- The sheet and the left / top pixel of an icon, or nil when it has none (yet).
function IconArt.find(id: string): (string?, number, number)
	local index = table.find(IconArt.order, if id == "rod" then "cast" else id) -- the old-rod luck piece has no own art
	if not index then
		return nil, 0, 0
	end
	local perSheet = IconArt.columns * IconArt.columns
	local image = IconArt.sheets[(index - 1) // perSheet + 1]
	if not image or image == "" then
		return nil, 0, 0
	end
	local at = (index - 1) % perSheet
	return image, at % IconArt.columns * IconArt.cell, at // IconArt.columns * IconArt.cell
end

return IconArt
