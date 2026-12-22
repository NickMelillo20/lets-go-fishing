--!strict
-- Shop card models of the Reach packs: a depth gauge (arrow = deeper), a bag of them, a chest bursting with them.
-- Plain parts, nothing uploaded. About 1 stud at scale 1, centered, readable side toward -Z. The turn that shows the
-- sides is built in, so look straight at it from (0, 0, -distance). Picture: tools/blender/shop_sheet.py.

type Shape = "Ball" | "Block" | "Disc"
-- x right, y up, z toward the viewer. A Disc is a coin facing the viewer: w = diameter, d = thickness.
type Add = (shape: Shape, at: CFrame, w: number, h: number, d: number, color: string, neon: boolean?) -> ()

local GOLD = "#FFC22E"
local AMBER = "#E58A12"
local NAVY = "#123A9C"
local CYAN = "#2FE6FF"
local WHITE = "#FFFFFF"
local WOOD = "#B4552A"
local BAG = "#8A45F0"
local STEEL = "#D5DEEE"

local function at(x: number, y: number, z: number, rot: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(rot or 0))
end

-- Arrow pointing down, s tall. 3 parts.
local function arrow(add: Add, cf: CFrame, s: number, color: string)
	add("Block", cf * at(0, s * 0.14, 0), s * 0.26, s * 0.72, s * 0.12, color, true)
	for _, side in { -1, 1 } do
		local head = cf * at(side * s * 0.17, -s * 0.2, side * 0.002, side * 45)
		add("Block", head, s * 0.74, s * 0.26, s * 0.13, color, true)
	end
end

-- Depth gauge, r = radius. 6 parts, small ones 5 (no knob).
local function gauge(add: Add, cf: CFrame, r: number, face: string, mark: string, small: boolean?)
	if not small then
		add("Block", cf * at(0, r * 1.08, 0), r * 0.46, r * 0.4, r * 0.3, AMBER)
	end
	add("Disc", cf, r * 2, r * 2, r * 0.44, GOLD)
	add("Disc", cf * at(0, 0, r * 0.05), r * 1.56, r * 1.56, r * 0.44, face, face == CYAN)
	arrow(add, cf * at(0, 0, r * 0.3), r * 1.15, mark)
end

local DRAW: { [string]: (add: Add) -> () } = {
	reachPack1 = function(add)
		gauge(add, at(0, 0.1, 0), 0.3, NAVY, CYAN)
		add("Block", at(-0.175, 0.257, 0.08, 45), 0.12, 0.04, 0.02, WHITE, true) -- glint
		-- the hook it lowers into the deep
		add("Block", at(-0.03, -0.27, 0), 0.085, 0.24, 0.085, STEEL)
		add("Block", at(0.07, -0.4, 0), 0.285, 0.085, 0.089, STEEL)
		add("Block", at(0.185, -0.31, 0, -12), 0.085, 0.2, 0.085, STEEL)
	end,
	reachPack2 = function(add)
		gauge(add, at(-0.32, 0.18, -0.04, -14), 0.2, CYAN, NAVY, true)
		gauge(add, at(0.32, 0.18, -0.04, 14), 0.2, CYAN, NAVY, true)
		gauge(add, at(0, 0.24, 0.04), 0.22, NAVY, CYAN)
		add("Ball", at(0, -0.24, 0), 0.8, 0.52, 0.6, BAG)
		for _, side in { -1, 1 } do
			add("Ball", at(side * 0.23, -0.35, 0.02), 0.4, 0.27, 0.5, BAG)
		end
		add("Ball", at(0, -0.02, 0), 0.72, 0.13, 0.56, "#B98AFF")
		add("Ball", at(0, -0.08, 0), 0.66, 0.1, 0.55, GOLD)
		arrow(add, at(0, -0.27, 0.3), 0.28, "#FFE14A")
	end,
	reachPack3 = function(add)
		add("Block", at(0, -0.33, 0), 0.74, 0.26, 0.42, WOOD)
		add("Block", at(0, -0.19, 0), 0.82, 0.08, 0.5, GOLD)
		add("Block", at(0, -0.15, 0), 0.72, 0.04, 0.4, CYAN, true)
		for _, side in { -1, 1 } do
			add("Block", at(side * 0.33, -0.33, 0), 0.12, 0.29, 0.46, GOLD)
		end
		add("Block", at(0, -0.25, 0.25), 0.16, 0.17, 0.08, "#FFE14A")
		local lid = CFrame.new(0, 0.04, -0.27) * CFrame.Angles(math.rad(-12), 0, 0)
		add("Block", lid, 0.82, 0.46, 0.12, GOLD)
		add("Block", lid * at(0, 0, 0.03), 0.7, 0.35, 0.12, WOOD)
		gauge(add, at(-0.33, 0.13, 0.04, -14), 0.2, CYAN, NAVY, true)
		gauge(add, at(0.33, 0.13, 0.04, 14), 0.2, CYAN, NAVY, true)
		gauge(add, at(0, 0.23, 0.12), 0.24, NAVY, CYAN)
	end,
}

local ShopModels = {}

function ShopModels.has(id: string): boolean
	return DRAW[id] ~= nil
end

function ShopModels.build(id: string, scale: number?): Model
	local draw = DRAW[id]
	assert(draw, `no shop model "{id}"`)
	local s = scale or 1
	local model = Instance.new("Model")
	model.Name = id
	-- Drawn facing +Z: the half turn makes it face -Z, the rest shows a side and the top.
	local pose = CFrame.Angles(0, math.pi, 0) * CFrame.Angles(math.rad(14), 0, 0) * CFrame.Angles(0, math.rad(-18), 0)
	draw(function(shape, cf, w, h, d, color, neon)
		local part = Instance.new("Part")
		part.Name = shape
		cf = pose * (cf.Rotation + cf.Position * s)
		if shape == "Disc" then
			part.Shape = Enum.PartType.Cylinder -- its axis is X
			part.Size = Vector3.new(d, h, w) * s
			cf *= CFrame.Angles(0, math.pi / 2, 0)
		else
			part.Size = Vector3.new(w, h, d) * s
		end
		if shape == "Ball" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		part.CFrame = cf
		part.Color = Color3.fromHex(color)
		part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Parent = model
	end)
	model.WorldPivot = CFrame.new()
	return model
end

return ShopModels
