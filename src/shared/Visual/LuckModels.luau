--!strict
-- One small model for each thing that raises the player's luck (the row under the total in the luck roll).
-- Plain parts, nothing to upload. The front faces -Z: look at it from (0, 0, -distance).
-- The part data is pure, so Lune can draw it (tools/blender/luck_sheet.py).

-- Disc = a round plate facing the viewer, Tube = an upright cylinder (both need a round section),
-- WedgeL / WedgeR = a right triangle with its square corner at the bottom left / bottom right.
type Kind = "Ball" | "Block" | "Disc" | "Tube" | "WedgeL" | "WedgeR"
export type Piece = {
	kind: Kind,
	at: { number }, -- x right, y up, z toward the viewer; a model fits a square of about 1 x 1
	size: { number }, -- width, height, depth
	rot: number, -- degrees, counterclockwise as the viewer sees it
	color: string,
	neon: boolean,
}
-- "rim" adds a dark, larger and thinner copy inside the piece: an outline that shows from both sides.
type Style = "rim" | "neon"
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
	style: Style?
) -> ()

local INK = "#1B1A33"
local WHITE = "#FFFFFF"
local GOLD = "#FFC629"
local RIM = 0.03

local LuckModels = {}

LuckModels.order = { "depth", "rewards", "plants", "christmas", "charms", "boost", "waters", "cast", "super", "egg" }

-- main = the colors of LOOKS in src/client/LuckRoll.luau
LuckModels.colors = {
	depth = { main = "#2F7BFF", dark = "#12317F" },
	rewards = { main = "#FF7A3D", dark = "#8A2F10" },
	plants = { main = "#3ED34A", dark = "#12602A" },
	christmas = { main = "#8CF3FF", dark = "#1F6E8C" },
	charms = { main = "#FF5CB8", dark = "#8A1F62" },
	boost = { main = "#A259FF", dark = "#46209A" },
	waters = { main = "#2EE6E6", dark = "#0B5A72" },
	cast = { main = "#FF4D5E", dark = "#86182F" },
	super = { main = "#FFE03D", dark = "#8F5A00" },
	egg = { main = "#C77DFF", dark = "#552390" },
} :: { [string]: { main: string, dark: string } }

-- The same pen, with everything it draws turned around the center.
local function turned(add: Add, degrees: number): Add
	local c, s = math.cos(math.rad(degrees)), math.sin(math.rad(degrees))
	return function(kind, x, y, z, w, h, d, color, rot, style)
		add(kind, x * c - y * s, x * s + y * c, z, w, h, d, color, (rot or 0) + degrees, style)
	end
end

local DRAW: { [string]: (add: Add) -> () } = {
	bobber = function(add)
		add("Tube", 0, 0.38, 0, 0.12, 0.2, 0.12, WHITE, 0, "rim")
		add("Ball", 0, -0.07, 0, 0.76, 0.76, 0.6, WHITE, 0, "rim")
		add("Ball", 0, 0.07, 0, 0.77, 0.53, 0.66, "#FF4D5E")
		add("Ball", -0.17, 0.17, 0.27, 0.15, 0.1, 0.06, WHITE, 35, "neon")
	end,
	-- anchor
	depth = function(add)
		add("Disc", 0, 0.37, 0, 0.25, 0.25, 0.12, GOLD, 0, "rim")
		add("Disc", 0, 0.37, 0, 0.11, 0.11, 0.16, INK)
		add("Block", 0, -0.06, 0, 0.17, 0.68, 0.18, "#2F7BFF", 0, "rim")
		add("Block", 0, 0.16, 0, 0.5, 0.13, 0.22, "#6FB4FF", 0, "rim")
		for _, side in { -1, 1 } do
			add("Ball", side * 0.27, 0.16, 0, 0.17, 0.17, 0.26, GOLD)
			add("Block", side * 0.16, -0.35, 0, 0.36, 0.17, 0.2, "#2F7BFF", side * 24, "rim")
			add("Block", side * 0.35, -0.19, 0, 0.27, 0.27, 0.14, "#6FB4FF", 45, "rim")
		end
		add("Block", 0, -0.38, 0, 0.17, 0.17, 0.23, "#2F7BFF", 45)
		add("Ball", 0, -0.36, 0.1, 0.13, 0.13, 0.12, "#5BF3FF", 0, "neon")
	end,
	-- trophy
	rewards = function(add)
		for _, side in { -1, 1 } do
			add("Disc", side * 0.29, 0.2, -0.02, 0.32, 0.32, 0.1, "#FF9A2E", 0, "rim")
			add("Disc", side * 0.29, 0.2, -0.02, 0.16, 0.16, 0.13, INK)
		end
		add("Tube", 0, -0.2, 0, 0.13, 0.3, 0.13, "#FF9A2E", 0, "rim")
		add("Block", 0, -0.39, 0, 0.5, 0.17, 0.34, "#FF7A3D", 0, "rim")
		add("Ball", 0, 0.12, 0, 0.56, 0.58, 0.44, GOLD, 0, "rim")
		add("Block", 0, 0.36, 0, 0.64, 0.14, 0.46, "#FFE27A", 0, "rim")
		add("Block", 0, 0.1, 0.21, 0.19, 0.19, 0.06, WHITE, 0, "neon")
		add("Block", 0, 0.1, 0.22, 0.19, 0.19, 0.06, WHITE, 45, "neon")
	end,
	-- three swaying fronds on a rock with a face
	plants = function(add)
		add("Ball", 0.05, -0.12, 0, 0.19, 0.34, 0.16, "#2BB84A", -16, "rim")
		add("Ball", -0.02, 0.12, 0.02, 0.19, 0.34, 0.16, "#3ED34A", 16, "rim")
		add("Ball", 0.04, 0.33, 0.04, 0.17, 0.3, 0.16, "#A6FF5C", -18, "neon")
		for _, side in { -1, 1 } do
			add("Ball", side * 0.22, -0.13, 0, 0.18, 0.36, 0.15, "#2BB84A", side * -42, "rim")
			add("Ball", side * 0.33, 0.1, 0.02, 0.17, 0.33, 0.15, "#3ED34A", side * 14, "rim")
			add("Ball", side * 0.29, 0.27, 0.04, 0.13, 0.2, 0.15, "#A6FF5C", side * 24, "neon")
			add("Ball", side * 0.1, -0.32, 0.2, 0.13, 0.15, 0.08, WHITE)
			add("Ball", side * 0.09, -0.32, 0.23, 0.07, 0.09, 0.08, INK)
		end
		add("Ball", 0, -0.34, 0.03, 0.56, 0.29, 0.4, "#FFB35C", 0, "rim")
	end,
	-- present
	christmas = function(add)
		for _, side in { -1, 1 } do
			add("Ball", side * 0.18, 0.33, 0, 0.34, 0.22, 0.18, "#FF3B4E", side * 28, "rim")
			add("Ball", side * 0.2, 0.34, 0.06, 0.17, 0.09, 0.1, "#A3162C", side * 28)
		end
		add("Ball", 0, 0.27, 0.06, 0.17, 0.17, 0.2, "#FF6A78", 0, "rim")
		add("Block", 0, -0.2, 0, 0.66, 0.5, 0.5, "#5FDDF5", 0, "rim")
		add("Block", 0, 0.1, 0, 0.78, 0.18, 0.58, "#B9F8FF", 0, "rim")
		add("Block", 0, -0.2, 0.02, 0.16, 0.5, 0.5, "#FF3B4E")
		add("Block", 0, 0.1, 0.02, 0.16, 0.19, 0.58, "#FF3B4E")
		for _, side in { -1, 1 } do
			add("Block", side * 0.205, -0.19, 0.24, 0.1, 0.1, 0.06, WHITE, 45, "neon")
		end
	end,
	-- four-leaf clover
	charms = function(add)
		add("Block", 0.07, -0.37, -0.04, 0.09, 0.32, 0.08, "#1E9E3E", 22, "rim")
		for i = 0, 3 do
			local leaf = turned(add, 45 + i * 90)
			local color = if i % 2 == 0 then "#34C944" else "#5BEB5E"
			leaf("Ball", -0.075, 0.27, 0, 0.23, 0.36, 0.16, color, 20, "rim")
			leaf("Ball", 0.075, 0.27, 0, 0.23, 0.36, 0.16, color, -20, "rim")
		end
		add("Ball", 0, 0, 0.08, 0.19, 0.19, 0.16, "#FF5CB8", 0, "neon")
	end,
	-- rocket
	boost = function(add)
		local pen = turned(add, -32)
		pen("Ball", 0, -0.39, 0, 0.24, 0.3, 0.2, "#FF7A1F", 0, "neon")
		pen("Ball", 0, -0.36, 0.05, 0.13, 0.2, 0.18, "#FFE95C", 0, "neon")
		pen("WedgeR", -0.22, -0.17, 0, 0.2, 0.3, 0.1, "#FF4D8D", 0, "rim")
		pen("WedgeL", 0.22, -0.17, 0, 0.2, 0.3, 0.1, "#FF4D8D", 0, "rim")
		pen("Block", 0, -0.25, 0, 0.24, 0.12, 0.24, "#FFC629", 0, "rim")
		pen("Ball", 0, 0.1, 0, 0.38, 0.76, 0.38, "#A259FF", 0, "rim")
		pen("Ball", 0, 0.33, 0, 0.27, 0.32, 0.29, "#FF4D8D")
		pen("Disc", 0, 0.08, 0.12, 0.23, 0.23, 0.18, WHITE)
		pen("Disc", 0, 0.08, 0.13, 0.15, 0.15, 0.2, "#5BF3FF", 0, "neon")
	end,
	-- waterspout: a whirlpool standing up
	waters = function(add)
		add("Ball", 0, -0.38, -0.02, 0.72, 0.2, 0.4, "#1597D6", 0, "rim")
		local rings = {
			{ x = 0.03, y = -0.27, w = 0.24, color = "#22CFE6" },
			{ x = -0.05, y = -0.13, w = 0.4, color = "#1597D6" },
			{ x = 0.05, y = 0.02, w = 0.56, color = "#22CFE6" },
			{ x = -0.03, y = 0.17, w = 0.72, color = "#1597D6" },
			{ x = 0.02, y = 0.33, w = 0.88, color = "#2EE6E6" },
		}
		for i, ring in rings do
			add("Ball", ring.x, ring.y, i * 0.01, ring.w, 0.21, 0.2 + i * 0.06, ring.color, 9, "rim")
		end
		add("Ball", 0.02, 0.37, 0.09, 0.58, 0.09, 0.36, "#0B5A72", 9)
		add("Ball", 0.02, 0.37, 0.12, 0.24, 0.05, 0.36, "#B8FFFA", 9, "neon")
		add("Ball", -0.28, -0.34, 0.14, 0.17, 0.13, 0.16, WHITE)
		add("Ball", 0.27, -0.35, 0.14, 0.21, 0.13, 0.16, WHITE)
		add("Ball", -0.38, -0.08, 0, 0.1, 0.14, 0.1, "#8FFFF6", 0, "neon")
		add("Ball", 0.42, 0.02, 0, 0.09, 0.12, 0.1, "#8FFFF6", 0, "neon")
	end,
	-- a float thrown like a dart into the middle of a target
	cast = function(add)
		add("Block", -0.24, -0.38, -0.08, 0.11, 0.28, 0.1, "#B8733A", -22, "rim")
		add("Block", 0.16, -0.38, -0.08, 0.11, 0.28, 0.1, "#B8733A", 22, "rim")
		add("Disc", -0.04, -0.06, 0, 0.74, 0.74, 0.12, "#FF4D5E", 0, "rim")
		add("Disc", -0.04, -0.06, 0.02, 0.53, 0.53, 0.12, WHITE)
		add("Disc", -0.04, -0.06, 0.04, 0.33, 0.33, 0.12, "#FF4D5E")
		add("Disc", -0.04, -0.06, 0.06, 0.15, 0.15, 0.12, "#FFE95C", 0, "neon")
		local pen = turned(add, -45)
		pen("Block", 0, 0.16, 0.18, 0.05, 0.36, 0.05, INK)
		pen("Ball", 0, 0.24, 0.18, 0.18, 0.3, 0.16, "#2F8BFF", 0, "rim")
		pen("WedgeL", -0.09, 0.39, 0.18, 0.13, 0.21, 0.06, GOLD, 180, "rim")
		pen("WedgeR", 0.09, 0.39, 0.18, 0.13, 0.21, 0.06, GOLD, 180, "rim")
		pen("Block", 0, 0.4, 0.18, 0.07, 0.24, 0.12, WHITE)
	end,
	-- star with a lightning bolt
	super = function(add)
		local tip, notch = 0.45, 0.225
		local w, foot = notch * math.sin(math.rad(36)), notch * math.cos(math.rad(36))
		local long = tip - foot
		local grow = 1 + RIM / (tip * w / math.sqrt(w * w + long * long)) -- a larger dark star as the outline
		for i = 0, 4 do
			local pen = turned(add, i * 72)
			local y = (tip + foot) / 2
			pen("WedgeR", -w * grow / 2, y * grow, 0, w * grow, long * grow, 0.1, INK)
			pen("WedgeL", w * grow / 2, y * grow, 0, w * grow, long * grow, 0.1, INK)
			pen("WedgeR", -w / 2, y, 0, w, long, 0.2, "#FFF07A")
			pen("WedgeL", w / 2, y, 0, w, long, 0.2, "#FFC21A")
		end
		add("Disc", 0, 0, 0, notch * 2, notch * 2, 0.24, "#FFE03D")
		add("WedgeR", -0.045, 0.125, 0.12, 0.25, 0.3, 0.1, "#7A2BFF", -14, "neon")
		add("WedgeR", 0.045, -0.125, 0.12, 0.25, 0.3, 0.1, "#7A2BFF", 166, "neon")
	end,
	-- cracked egg, light coming out
	egg = function(add)
		for i = -2, 2 do
			local pen = turned(add, i * -34)
			pen("Ball", 0, 0.38, -0.12, 0.1, 0.32, 0.06, "#FFE95C", 0, "neon")
		end
		add("Ball", 0, -0.14, 0, 0.7, 0.66, 0.5, "#C77DFF", 0, "rim")
		add("Ball", 0, 0.02, 0, 0.58, 0.72, 0.46, "#C77DFF", 0, "rim")
		-- the crack goes right through, so its light shows on the back too
		for i = -2, 2 do
			local deep = 0.53 - i * i * 0.045
			add("Block", i * 0.115, 0.03, 0, 0.19, 0.07, deep, "#FFF3A3", if i % 2 == 0 then 48 else -48, "neon")
		end
		add("Block", 0.03, -0.13, 0, 0.18, 0.05, 0.53, "#FFF3A3", -62, "neon")
		add("Ball", -0.17, -0.25, 0.17, 0.15, 0.17, 0.1, "#FF7CE0")
		add("Ball", 0.2, -0.22, 0.17, 0.1, 0.12, 0.1, "#FF7CE0")
		add("Ball", 0.06, 0.24, 0.16, 0.13, 0.11, 0.1, "#FF7CE0")
	end,
}

LuckModels.pieces = {} :: { [string]: { Piece } }
for id, draw in DRAW do
	local list: { Piece } = {}
	draw(function(kind, x, y, z, w, h, d, color, rot, style)
		local turn = rot or 0
		if style == "rim" then
			local at, size = { x, y, z }, { w + RIM * 2, h + RIM * 2, d * 0.5 }
			if kind == "WedgeL" or kind == "WedgeR" then
				-- grow a triangle around its inner circle, so the outline is as wide on every side
				local inner = (w + h - math.sqrt(w * w + h * h)) / 2
				local grow = RIM / inner
				local side = if kind == "WedgeL" then 1 else -1
				local dx, dy = side * (w / 2 - inner) * grow, (h / 2 - inner) * grow
				local c, s = math.cos(math.rad(turn)), math.sin(math.rad(turn))
				at = { x + dx * c - dy * s, y + dx * s + dy * c, z }
				size = { w * (1 + grow), h * (1 + grow), d * 0.5 }
			end
			table.insert(list, { kind = kind, at = at, size = size, rot = turn, color = INK, neon = false })
		end
		local size = { w, h, d }
		table.insert(
			list,
			{ kind = kind, at = { x, y, z }, size = size, rot = turn, color = color, neon = style == "neon" }
		)
	end)
	LuckModels.pieces[id] = list
end

-- About `scale` studs tall (1 when left out), centered on the origin. An unknown id gives a plain bobber.
function LuckModels.build(id: string, scale: number?): Model
	local size = scale or 1
	local model = Instance.new("Model")
	model.Name = if LuckModels.pieces[id] then id else "bobber"
	for i, piece in LuckModels.pieces[model.Name] do
		local kind = piece.kind
		local w, h, d = piece.size[1] * size, piece.size[2] * size, piece.size[3] * size
		local part = Instance.new("Part")
		part.Name = `{kind}{i}`
		-- The data is drawn facing +Z; the half turn makes it face -Z.
		local cf = CFrame.Angles(0, math.pi, 0)
			* CFrame.new(piece.at[1] * size, piece.at[2] * size, piece.at[3] * size)
			* CFrame.Angles(0, 0, math.rad(piece.rot))
		if kind == "Ball" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		elseif kind == "Disc" or kind == "Tube" then
			-- a cylinder lies along its X axis
			part.Shape = Enum.PartType.Cylinder
			cf *= if kind == "Disc" then CFrame.Angles(0, -math.pi / 2, 0) else CFrame.Angles(0, 0, math.pi / 2)
			w, h, d = if kind == "Disc" then d else h, w, if kind == "Disc" then h else d
		elseif kind == "WedgeL" or kind == "WedgeR" then
			-- a wedge has its square corner at the bottom of its +Z side
			part.Shape = Enum.PartType.Wedge
			cf *= CFrame.Angles(0, if kind == "WedgeL" then -math.pi / 2 else math.pi / 2, 0)
			w, d = d, w
		end
		part.Size = Vector3.new(w, h, d)
		part.CFrame = cf
		part.Color = Color3.fromHex(piece.color)
		part.Material = if piece.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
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

return LuckModels
