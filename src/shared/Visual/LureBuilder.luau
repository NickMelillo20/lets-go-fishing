--!strict
-- Fishing lure models for the luck roll, weakest to best, then the paid ones. Drawn from plain parts, so nothing
-- has to be uploaded. The profile (the readable side) faces -Z: look at it from (0, 0, -distance).
-- The part data is pure, so Lune can check it (tests/lurebuilder.spec.luau) and draw it (tools/blender/lure_sheet.py).

type Kind = "Ball" | "Block"
export type Piece = {
	kind: Kind,
	at: { number }, -- x right, y up, z toward the viewer; the whole lure fits a square of about 1 x 1
	size: { number }, -- width, height, depth
	rot: number, -- degrees, counterclockwise as the viewer sees it
	color: string,
}
-- rim = true adds a dark, larger and thinner copy inside the piece: an outline that shows from both sides.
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
	rim: boolean?
) -> ()

local INK = "#1B1A33"
local STEEL = "#B4C0D4"
local WHITE = "#FFFFFF"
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
end

-- J-shaped fish hook, s tall, its shank hanging from (x, y) and its point to the right (the tail side).
local function hook(add: Add, x: number, y: number, s: number)
	add("Block", x, y - s / 2, 0, s * 0.2, s, 0.05, STEEL)
	add("Block", x + s * 0.3, y - s * 0.9, 0, s * 0.75, s * 0.2, 0.05, STEEL)
	add("Block", x + s * 0.62, y - s * 0.66, 0, s * 0.2, s * 0.55, 0.05, STEEL, -14)
end

local DRAW: { [string]: (add: Add) -> () } = {
	Jig = function(add)
		hook(add, -0.05, -0.2, 0.3)
		for _, side in { -1, 1, 0 } do
			local color = if side == 0 then "#FF7A6B" else "#FF4B4B"
			local x, y = side * 0.17, if side == 0 then -0.1 else -0.06
			add("Ball", x, y, side * side * -0.05, 0.2, 0.42, 0.16, color, side * 38, true)
		end
		add("Ball", 0, 0.22, 0.06, 0.46, 0.46, 0.4, "#F4F6FF", 0, true)
		eye(add, -0.09, 0.24, 0.24, 0.16)
	end,
	Spoon = function(add)
		hook(add, -0.05, -0.2, 0.3)
		add("Ball", 0, 0.28, 0, 0.28, 0.4, 0.1, "#FFC629", 0, true)
		add("Ball", 0, 0.06, 0, 0.5, 0.58, 0.14, "#FFC629", 0, true)
		add("Ball", -0.09, 0.09, 0.05, 0.12, 0.34, 0.08, "#FFF0A3", -10)
		add("Ball", 0, 0.38, 0.05, 0.09, 0.09, 0.06, INK)
	end,
	Spinner = function(add)
		add("Block", -0.14, 0.17, 0, 0.6, 0.06, 0.05, STEEL, 32)
		add("Block", -0.14, -0.09, 0, 0.6, 0.06, 0.05, STEEL, -32)
		add("Ball", -0.17, 0.15, 0, 0.14, 0.14, 0.14, "#3BE06A")
		add("Ball", -0.04, 0.23, 0, 0.14, 0.14, 0.14, "#FFE03B")
		add("Ball", 0.24, 0.24, 0, 0.32, 0.48, 0.12, "#FF8A1F", 40, true)
		add("Ball", 0.21, 0.26, 0.05, 0.09, 0.26, 0.06, "#FFD39A", 40)
		hook(add, 0.05, -0.24, 0.24)
		add("Ball", 0.29, -0.28, 0, 0.32, 0.16, 0.12, "#3BE06A", -25)
		add("Ball", 0.1, -0.2, 0.02, 0.22, 0.22, 0.2, "#FFE03B", 0, true)
	end,
	Crankbait = function(add)
		add("Ball", 0.38, 0.12, 0, 0.16, 0.36, 0.1, "#1E62D6", -12, true)
		add("Ball", 0, 0.1, 0, 0.72, 0.46, 0.3, "#2F8BFF", 0, true)
		add("Ball", -0.02, 0.02, 0.05, 0.56, 0.26, 0.24, "#FFE36B")
		eye(add, -0.2, 0.17, 0.14, 0.15)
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
		eye(add, -0.08, 0.17, 0.13, 0.16)
		hook(add, -0.06, -0.09, 0.3)
	end,
	Squid = function(add)
		add("Block", 0, 0.3, -0.02, 0.32, 0.32, 0.06, "#D63A96", 45, true)
		for i, x in { -0.21, -0.07, 0.07, 0.21 } do
			local color = if i % 2 == 0 then "#FFA3DA" else "#FF5FB8"
			add("Ball", x, -0.29, 0, 0.12, 0.42, 0.12, color, x * 90)
		end
		add("Ball", 0, 0.12, 0, 0.4, 0.62, 0.3, "#FF5FB8", 0, true)
		eye(add, -0.13, -0.06, 0.13, 0.22)
		eye(add, 0.13, -0.06, 0.13, 0.22)
	end,
	RainbowLure = function(add)
		add("Ball", -0.06, 0.08, 0, 0.86, 0.5, 0.12, INK)
		for i, color in { "#FF3B4E", "#FF962B", "#FFE03B", "#3BE06A", "#2FA0FF", "#9B4DFF" } do
			local h = ({ 0.28, 0.4, 0.43, 0.39, 0.3, 0.2 })[i]
			add("Ball", -0.5 + i * 0.125, 0.08, 0, 0.17, h, 0.24, color)
		end
		add("Ball", 0.38, 0.2, 0, 0.26, 0.12, 0.1, "#FF5AF1", 50)
		add("Ball", 0.38, -0.04, 0, 0.26, 0.12, 0.1, "#FF5AF1", -50)
		eye(add, -0.3, 0.13, 0.12, 0.14)
		hook(add, -0.1, -0.12, 0.3)
	end,
	VoidLure = function(add)
		hook(add, -0.05, -0.18, 0.32)
		for i = 0, 3 do
			local a = math.rad(i * 90 + 45)
			local color = if i % 2 == 0 then "#8B45FF" else "#5A1FC0"
			add("Ball", math.cos(a) * 0.27, math.sin(a) * 0.27, 0, 0.44, 0.22, 0.1, color, i * 90 + 20, true)
		end
		add("Ball", 0, 0, 0, 0.42, 0.42, 0.2, "#D58BFF")
		add("Ball", 0, 0, 0.06, 0.32, 0.32, 0.2, "#07040F")
	end,
	GlitchLure = function(add)
		hook(add, -0.1, -0.16, 0.3)
		add("Block", 0.34, 0.09, -0.02, 0.26, 0.26, 0.08, "#FF3BD4", 45)
		add("Block", 0.06, 0.33, 0, 0.32, 0.13, 0.2, "#19E3CF", 0, true)
		add("Block", -0.1, 0.18, 0, 0.6, 0.15, 0.26, "#8FFFF3", 0, true)
		add("Block", 0.05, 0.02, 0, 0.6, 0.15, 0.26, "#19E3CF", 0, true)
		add("Block", -0.09, -0.13, 0, 0.36, 0.13, 0.2, "#FF3BD4", 0, true)
		add("Block", -0.25, 0.18, 0.1, 0.17, 0.15, 0.08, WHITE)
		add("Block", -0.23, 0.17, 0.13, 0.09, 0.1, 0.08, INK)
	end,
}

LureBuilder.pieces = {} :: { [string]: { Piece } }
for id, draw in DRAW do
	local list: { Piece } = {}
	draw(function(kind, x, y, z, w, h, d, color, rot, rim)
		if rim then
			local size = { w + RIM * 2, h + RIM * 2, d * 0.5 }
			table.insert(list, { kind = kind, at = { x, y, z }, size = size, rot = rot or 0, color = INK })
		end
		table.insert(list, { kind = kind, at = { x, y, z }, size = { w, h, d }, rot = rot or 0, color = color })
	end)
	LureBuilder.pieces[id] = list
end

-- The longer side (width or height) is about `size` studs.
function LureBuilder.build(id: string, size: number): Model
	local model = Instance.new("Model")
	model.Name = if LureBuilder.pieces[id] then id else "Jig"
	for i, piece in LureBuilder.pieces[model.Name] do
		local w, h, d = piece.size[1] * size, piece.size[2] * size, piece.size[3] * size
		local part = Instance.new("Part")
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
		end
		part.CFrame = cf
		part.Color = Color3.fromHex(piece.color)
		part.Material = Enum.Material.SmoothPlastic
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
