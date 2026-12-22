--!strict
-- Fishing lure models for the luck roll, weakest to best, then the paid ones. Drawn from plain parts, so nothing
-- has to be uploaded. The profile (the readable side) faces -Z: look at it from (0, 0, -distance).
-- The part data is pure, so Lune can check it (tests/lurebuilder.spec.luau) and draw it (tools/blender/lure_sheet.py).

-- TriL / TriR: a right triangle, its square corner at the bottom left / right.
type Kind = "Ball" | "Block" | "TriL" | "TriR"
export type Piece = {
	kind: Kind,
	at: { number }, -- x right, y up, z toward the viewer; the whole lure fits a square of about 1 x 1
	size: { number }, -- width, height, depth
	rot: number, -- degrees, counterclockwise as the viewer sees it
	color: string,
	glow: boolean?, -- lit from inside (Neon)
}
-- rim = true adds a dark, larger and thinner copy inside the piece: an outline that shows from both sides (not for Tri: peak).
type Add = (
	kind: Kind,
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	d: number,
	color: string,
	rot: number?,
	rim: boolean?,
	glow: boolean?
) -> ()

local INK = "#1B1A33"
local STEEL = "#B4C0D4"
local WHITE = "#FFFFFF"
local GOLD = "#FFC629"
local RAINBOW = { "#FF3B4E", "#FF962B", "#FFE03B", "#3BE06A", "#2FA0FF", "#9B4DFF" }
local RIM = 0.035

local LureBuilder = {}

LureBuilder.order =
	{ "Jig", "Spoon", "Spinner", "Crankbait", "Popper", "Squid", "RainbowLure", "VoidLure", "GlitchLure" }

LureBuilder.colors = {
	Jig = { main = "#FF4B4B", dark = "#8E1B2E" },
	Spoon = { main = "#FFC629", dark = "#9A5B00" },
	Spinner = { main = "#FF8A1F", dark = "#8F3A00" },
	Crankbait = { main = "#2F8BFF", dark = "#123E94" },
	Popper = { main = "#4CD137", dark = "#176B25" },
	Squid = { main = "#FF5FB8", dark = "#99206A" },
	RainbowLure = { main = "#FF5AF1", dark = "#4B2AA8" },
	VoidLure = { main = "#7A35E8", dark = "#220A4F" },
	GlitchLure = { main = "#19E3CF", dark = "#07615F" },
} :: { [string]: { main: string, dark: string } }

local function eye(add: Add, x: number, y: number, z: number, r: number)
	add("Ball", x, y, z, r, r, 0.08, WHITE)
	add("Ball", x, y, z + 0.03, r * 0.55, r * 0.6, 0.08, INK)
	add("Ball", x - r * 0.12, y + r * 0.14, z + 0.06, r * 0.22, r * 0.22, 0.06, WHITE, 0, false, true)
end

-- J-shaped fish hook, s tall, its shank hanging from (x, y) and its point to the right (the tail side).
local function hook(add: Add, x: number, y: number, s: number, color: string?)
	local c = color or STEEL
	add("Block", x, y - s / 2, 0, s * 0.2, s, 0.05, c)
	add("Block", x + s * 0.3, y - s * 0.9, 0, s * 0.75, s * 0.2, 0.05, c)
	add("Block", x + s * 0.62, y - s * 0.66, 0, s * 0.2, s * 0.55, 0.05, c, -14)
end

-- An outlined spike, w wide and h tall; its right half in `shade` gives it a crease. (x, y) = middle of its base.
local function peak(
	add: Add,
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	color: string,
	shade: string,
	rot: number
)
	local c, s = math.cos(math.rad(rot)), math.sin(math.rad(rot))
	local function halves(up: number, bw: number, bh: number, d: number, left: string, right: string)
		for side, kind in { [-1] = "TriR", [1] = "TriL" } do
			local px = side * bw / 4
			add(
				kind :: Kind,
				x + px * c - up * s,
				y + px * s + up * c,
				z,
				bw / 2,
				bh,
				d,
				if side < 0 then left else right,
				rot
			)
		end
	end
	local r = w * h / (w + math.sqrt(w * w + 4 * h * h)) -- the inner circle: grown around its middle, the edge is even
	local k = (r + RIM) / r
	halves(r - r * k + h * k / 2, w * k, h * k, 0.05, INK, INK)
	halves(h / 2, w, h, 0.1, color, shade)
end

-- Four-pointed twinkle.
local function twinkle(add: Add, x: number, y: number, z: number, s: number, color: string?)
	add("Ball", x, y, z, s * 0.28, s, 0.05, color or WHITE, 0, false, true)
	add("Ball", x, y, z, s, s * 0.28, 0.05, color or WHITE, 0, false, true)
end

-- Pixel art: one letter per pixel, a run of one letter is one block. (x, y) = top left corner. ink(letter) = its color.
local function pixels(
	add: Add,
	rows: { string },
	x: number,
	y: number,
	z: number,
	px: number,
	d: number,
	ink: (string) -> string
)
	for row, line in rows do
		local at = 1
		while at <= #line do
			local c, stop = line:sub(at, at), at
			while ink(line:sub(stop + 1, stop + 1)) == ink(c) and stop < #line do
				stop += 1
			end
			if c ~= "." then
				local long = (stop - at + 1) * px
				add("Block", x + (at - 1) * px + long / 2, y - (row - 0.5) * px, z, long, px, d, ink(c))
			end
			at = stop + 1
		end
	end
end

local DRAW: { [string]: (add: Add) -> () } = {
	Jig = function(add)
		hook(add, -0.05, -0.2, 0.3)
		for _, side in { -1, 1, 0 } do
			local color = if side == 0 then "#FFD23D" else "#FF4B4B"
			local x, y = side * 0.17, if side == 0 then -0.1 else -0.06
			add("Ball", x, y, side * side * -0.05, 0.2, 0.42, 0.16, color, side * 38, true)
		end
		add("Ball", 0, 0.22, 0.06, 0.46, 0.46, 0.4, "#F4F6FF", 0, true)
		add("Ball", 0.03, 0.34, 0.12, 0.34, 0.2, 0.24, "#FF4B4B", -12)
		eye(add, -0.09, 0.19, 0.25, 0.18)
	end,
	Spoon = function(add)
		hook(add, -0.05, -0.2, 0.3)
		add("Ball", 0, 0.28, 0, 0.28, 0.4, 0.1, "#FF4B4B", 0, true)
		add("Ball", 0, 0.06, 0, 0.5, 0.58, 0.14, "#FFC629", 0, true)
		add("Ball", 0.05, 0.02, 0.03, 0.36, 0.44, 0.12, "#E08A12")
		add("Ball", 0.01, 0.06, 0.04, 0.36, 0.44, 0.12, "#FFD75C")
		add("Ball", -0.12, 0.12, 0.08, 0.09, 0.28, 0.08, WHITE, -14, false, true)
		add("Ball", 0, 0.38, 0.05, 0.09, 0.09, 0.06, INK)
	end,
	Spinner = function(add)
		add("Block", -0.14, 0.17, 0, 0.6, 0.06, 0.05, STEEL, 32)
		add("Block", -0.14, -0.09, 0, 0.6, 0.06, 0.05, STEEL, -32)
		add("Ball", -0.17, 0.15, 0, 0.14, 0.14, 0.14, "#3BE06A")
		add("Ball", -0.04, 0.23, 0, 0.14, 0.14, 0.14, "#FFE03B")
		add("Ball", 0.24, 0.24, 0, 0.32, 0.48, 0.12, "#FF8A1F", 40, true)
		add("Ball", 0.21, 0.26, 0.05, 0.09, 0.26, 0.06, "#FFE9CF", 40, false, true)
		hook(add, 0.05, -0.24, 0.24)
		add("Ball", 0.29, -0.28, 0, 0.32, 0.16, 0.12, "#3BE06A", -25)
		add("Ball", 0.1, -0.2, 0.02, 0.22, 0.22, 0.2, "#FFE03B", 0, true)
	end,
	Crankbait = function(add)
		add("Ball", 0.38, 0.12, 0, 0.16, 0.36, 0.1, "#1E62D6", -12, true)
		add("Ball", 0, 0.1, 0, 0.72, 0.46, 0.3, "#2F8BFF", 0, true)
		add("Ball", -0.02, 0.02, 0.05, 0.56, 0.26, 0.24, "#FFE36B")
		eye(add, -0.2, 0.17, 0.14, 0.17)
		add("Ball", 0.06, 0.25, 0.1, 0.3, 0.07, 0.06, "#BFE3FF", -8, false, true)
		add("Block", -0.38, -0.08, 0, 0.3, 0.09, 0.2, "#BDEBFF", 42)
		hook(add, -0.14, -0.1, 0.26)
		hook(add, 0.24, -0.02, 0.26)
	end,
	Popper = function(add)
		for i, rot in { 28, -28, 0 } do
			add("Ball", 0.33, 0.07 + rot / 200, -0.02, 0.36, 0.13, 0.08, if i == 3 then "#FFE03B" else "#FFB01F", rot)
		end
		add("Ball", -0.05, 0.07, 0, 0.58, 0.4, 0.3, "#4CD137", 0, true)
		add("Ball", -0.32, 0.07, 0.02, 0.26, 0.56, 0.3, "#A6F07A", 0, true)
		add("Ball", -0.36, 0.07, 0.14, 0.15, 0.4, 0.1, "#C2183C")
		add("Ball", 0.08, 0.17, 0.12, 0.2, 0.06, 0.06, "#DFFFD0", -14, false, true)
		eye(add, -0.09, 0.15, 0.13, 0.17)
		hook(add, -0.06, -0.09, 0.3)
	end,
	Squid = function(add)
		add("Block", 0, 0.3, -0.02, 0.32, 0.32, 0.06, "#D63A96", 45, true)
		for i, x in { -0.21, -0.07, 0.07, 0.21 } do
			local color = if i % 2 == 0 then "#FFA3DA" else "#FF5FB8"
			add("Ball", x, -0.29, 0, 0.12, 0.42, 0.12, color, x * 90)
		end
		add("Ball", 0, 0.12, 0, 0.4, 0.62, 0.3, "#FF5FB8", 0, true)
		add("Ball", -0.09, 0.24, 0.11, 0.08, 0.24, 0.06, "#FFD9F0", -14, false, true)
		eye(add, -0.13, -0.06, 0.13, 0.22)
		eye(add, 0.13, -0.06, 0.13, 0.22)
	end,
	-- the paid ones are prizes: more of everything
	RainbowLure = function(add)
		for i, color in RAINBOW do -- a rainbow fan for a tail
			local deg = 62 - i * 17.7
			local a = math.rad(deg)
			local x, y = 0.16 + math.cos(a) * 0.15, 0.08 + math.sin(a) * 0.2
			add("Ball", x, y, -0.05 + i * 0.006, 0.36, 0.13, 0.09, color, deg, true)
		end
		for i = 2, 4 do -- back fin
			add("Ball", -0.29 + i * 0.09, 0.3 - math.abs(i - 3) * 0.03, -0.03, 0.12, 0.26, 0.08, RAINBOW[i], -24, true)
		end
		add("Ball", -0.12, 0.06, 0, 0.78, 0.52, 0.12, INK)
		for i, color in RAINBOW do
			local h = ({ 0.32, 0.43, 0.46, 0.43, 0.34, 0.22 })[i]
			add("Ball", -0.505 + i * 0.112, 0.06, 0, 0.17, h, 0.28, color)
		end
		add("Ball", -0.12, 0.19, 0.12, 0.34, 0.07, 0.06, WHITE, -5, false, true)
		eye(add, -0.31, 0.1, 0.15, 0.19)
		hook(add, -0.26, -0.14, 0.32, GOLD)
		hook(add, 0.02, -0.12, 0.28, GOLD)
		twinkle(add, 0.36, -0.3, 0.1, 0.2)
		twinkle(add, -0.38, 0.38, 0.1, 0.16)
	end,
	VoidLure = function(add)
		hook(add, -0.02, -0.26, 0.24, "#C9A6FF")
		for i = 0, 7 do -- crystal crown
			local a = math.rad(i * 45 + 90)
			local long = if i % 2 == 0 then 0.25 else 0.19
			peak(add, math.cos(a) * 0.16, 0.04 + math.sin(a) * 0.16, -0.12, 0.2, long, "#C79BFF", "#7A35E8", i * 45)
		end
		add("Ball", 0, 0.04, 0, 0.52, 0.52, 0.3, "#FF4DF0", 0, false, true)
		add("Ball", 0, 0.04, 0.05, 0.46, 0.46, 0.32, "#090312")
		add("Ball", 0, 0.04, 0.2, 0.17, 0.32, 0.08, "#FF4DF0", 0, false, true)
		add("Ball", 0, 0.04, 0.23, 0.07, 0.24, 0.06, WHITE, 0, false, true)
		local tilt = math.rad(20)
		for i = 1, 14 do -- a ring of light around it: the near half passes in front
			local a = i / 14 * math.pi * 2
			local x, y = math.cos(a) * 0.46, math.sin(a) * -0.13
			local px, py = x * math.cos(tilt) - y * math.sin(tilt), x * math.sin(tilt) + y * math.cos(tilt)
			local along = 20 + math.deg(math.atan2(-0.13 * math.cos(a), -0.46 * math.sin(a)))
			local color = if i % 2 == 0 then "#5CF0FF" else "#B8FBFF"
			add("Ball", px, 0.04 + py, math.sin(a) * 0.4, 0.23, 0.065, 0.08, color, along, false, true)
		end
		twinkle(add, -0.36, 0.36, 0, 0.17)
		twinkle(add, 0.38, -0.32, 0, 0.13, "#FF9AF6")
	end,
	GlitchLure = function(add)
		local FISH = {
			"....aaa.....",
			"..bbbbbb...m",
			".bwwbbbbb.mm",
			"bbwkbbbbbmm.",
			"cccccccccmm.",
			".kkcccccc.mm",
			"..dddddd...m",
			"....dd......",
		}
		local INKS = {
			a = "#D4FFFA",
			b = "#5CFFEE",
			c = "#19E3CF",
			d = "#0FA8B8",
			m = "#FF3BD4",
			w = WHITE,
			k = INK,
			["."] = "",
		}
		local function one(color: string): (string) -> string
			return function(c)
				return if c == "." then "" else color
			end
		end
		hook(add, -0.12, -0.2, 0.3, "#E8FFFB")
		pixels(add, FISH, -0.495, 0.355, -0.16, 0.074, 0.06, one("#FF2BD6")) -- the picture torn into its colors
		pixels(add, FISH, -0.395, 0.275, -0.1, 0.074, 0.06, one("#FFF23D"))
		pixels(add, FISH, -0.462, 0.297, -0.02, 0.076, 0.06, one(INK))
		pixels(add, FISH, -0.445, 0.32, 0.06, 0.074, 0.16, function(c)
			return INKS[c]
		end)
		add("Block", -0.36, 0.4, 0, 0.09, 0.09, 0.09, "#19E3CF", 0, false, true) -- loose pixels
		add("Block", 0.36, 0.36, 0, 0.08, 0.08, 0.08, "#FF3BD4", 0, false, true)
		add("Block", 0.28, -0.36, 0, 0.09, 0.09, 0.09, "#FFF23D", 0, false, true)
	end,
}

LureBuilder.pieces = {} :: { [string]: { Piece } }
for id, draw in DRAW do
	local list: { Piece } = {}
	draw(function(kind, x, y, z, w, h, d, color, rot, rim, glow)
		if rim then
			local size = { w + RIM * 2, h + RIM * 2, d * 0.5 }
			table.insert(list, { kind = kind, at = { x, y, z }, size = size, rot = rot or 0, color = INK })
		end
		table.insert(
			list,
			{ kind = kind, at = { x, y, z }, size = { w, h, d }, rot = rot or 0, color = color, glow = glow or nil }
		)
	end)
	LureBuilder.pieces[id] = list
end

-- The longer side (width or height) is about `size` studs.
function LureBuilder.build(id: string, size: number): Model
	local model = Instance.new("Model")
	model.Name = if LureBuilder.pieces[id] then id else "Jig"
	for i, piece in LureBuilder.pieces[model.Name] do
		local w, h, d = piece.size[1] * size, piece.size[2] * size, piece.size[3] * size
		local tri = piece.kind == "TriL" or piece.kind == "TriR"
		local part: BasePart = if tri then Instance.new("WedgePart") else Instance.new("Part")
		part.Name = `{piece.kind}{i}`
		-- The data is drawn facing +Z; the half turn makes it face -Z.
		local cf = CFrame.Angles(0, math.pi, 0)
			* CFrame.new(piece.at[1] * size, piece.at[2] * size, piece.at[3] * size)
			* CFrame.Angles(0, 0, math.rad(piece.rot))
		part.Size = Vector3.new(w, h, d)
		if piece.kind == "Ball" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		elseif tri then -- a wedge is highest at its +Z side: a quarter turn puts that side right or left
			part.Size = Vector3.new(d, h, w)
			cf *= CFrame.Angles(0, if piece.kind == "TriR" then math.pi / 2 else -math.pi / 2, 0)
		end
		part.CFrame = cf
		part.Color = Color3.fromHex(piece.color)
		part.Material = if piece.glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Parent = model
	end
	model.WorldPivot = CFrame.new()
	return model
end

return LureBuilder
