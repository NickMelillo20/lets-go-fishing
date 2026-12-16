--!strict
-- Tank plants for the aquarium Plants upgrade (Config/Aquarium.plants[*].kinds). 3-5 anchored parts each,
-- visual only (no collisions, no shadows). Pivot = base on the floor. Models with a "Sway" attribute
-- (degrees) are swayed by the client (AquariumLife).

local Plants = {}

local CYL_UP = CFrame.Angles(0, 0, math.rad(90)) -- cylinders run along X; this stands them up

local function add(model: Model, size: Vector3, cf: CFrame, color: string, shape: Enum.PartType?, mat: Enum.Material?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = Color3.fromHex(color)
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Parent = model
	return p
end

-- a stalk standing on `at`, leaning by (tx, tz) radians
local function stalk(
	model: Model,
	at: Vector3,
	h: number,
	w: number,
	tx: number,
	tz: number,
	color: string,
	mat: Enum.Material?
)
	local cf = CFrame.new(at) * CFrame.Angles(tx, 0, tz) * CFrame.new(0, h / 2, 0) * CYL_UP
	return add(model, Vector3.new(h, w, w), cf, color, Enum.PartType.Cylinder, mat)
end

local plans: { [string]: (Model, Random) -> number? } = {
	seagrass = function(m, rng)
		local greens = { "#3FD46A", "#7BE36A", "#2BBE5A" }
		for i, off in { Vector3.new(-0.5, 0, 0), Vector3.new(0.5, 0, 0.3), Vector3.new(0, 0, -0.5) } do
			local h = rng:NextNumber(2.4, 4)
			stalk(m, off, h, 0.7, rng:NextNumber(-0.2, 0.2), rng:NextNumber(-0.25, 0.25), greens[i])
		end
		return 8
	end,
	kelp = function(m, rng)
		local h = rng:NextNumber(7, 9)
		stalk(m, Vector3.zero, h, 0.9, 0, rng:NextNumber(-0.08, 0.08), "#4CB33A")
		add(m, Vector3.one * 1.7, CFrame.new(0.8, h * 0.4, 0), "#8EDC4A", Enum.PartType.Ball)
		add(m, Vector3.one * 1.5, CFrame.new(-0.7, h * 0.7, 0.2), "#8EDC4A", Enum.PartType.Ball)
		add(m, Vector3.one * 1.3, CFrame.new(0, h, 0), "#F2C94C", Enum.PartType.Ball)
		return 6
	end,
	coral = function(m, rng)
		local colors = { "#FF6B8A", "#FF9A3D", "#FF5FA2" }
		local c = colors[rng:NextInteger(1, #colors)]
		add(m, Vector3.one * 1.8, CFrame.new(0, 0.5, 0), c, Enum.PartType.Ball)
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3 + rng:NextNumber(-0.3, 0.3)
			stalk(m, Vector3.new(0, 0.6, 0), rng:NextNumber(1.8, 2.8), 0.8, math.sin(a) * 0.45, math.cos(a) * 0.45, c)
		end
		return nil
	end,
	anemone = function(m, rng)
		local tips = { "#FFB3E6", "#FFD36E", "#9BF0FF" }
		local tip = tips[rng:NextInteger(1, #tips)]
		stalk(m, Vector3.zero, 1.2, 2, 0, 0, "#B05CFF")
		for i = 0, 3 do
			local a = i * math.pi / 2 + 0.4
			stalk(m, Vector3.new(0, 1, 0), 1.5, 0.65, math.sin(a) * 0.55, math.cos(a) * 0.55, tip)
		end
		return 5
	end,
	glowcoral = function(m, rng)
		local glow = if rng:NextNumber() < 0.5 then "#3DFFE0" else "#FF4FD8"
		add(m, Vector3.one * 1.5, CFrame.new(0, 0.4, 0), "#3A2E7A", Enum.PartType.Ball)
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3 + rng:NextNumber(-0.3, 0.3)
			local h = rng:NextNumber(2, 3)
			stalk(m, Vector3.new(0, 0.5, 0), h, 0.7, math.sin(a) * 0.4, math.cos(a) * 0.4, glow, Enum.Material.Neon)
		end
		return nil
	end,
	crystal = function(m, rng)
		local hues = { "#B98CFF", "#7FE7FF" }
		local c = hues[rng:NextInteger(1, #hues)]
		for i, spec in { { 0, 0, 0, 3.4 }, { 0.7, 0.3, -0.45, 2.2 }, { -0.6, -0.4, 0.5, 1.8 } } do
			local at, h = Vector3.new(spec[1], 0, spec[2]), spec[4] * rng:NextNumber(0.85, 1.15)
			local cf = CFrame.new(at)
				* CFrame.Angles(spec[3] * 0.5, rng:NextNumber(0, 1), spec[3])
				* CFrame.new(0, h / 2, 0)
			add(m, Vector3.new(1.1, h, 1.1), cf, c, nil, if i == 1 then Enum.Material.Neon else Enum.Material.Glass)
		end
		return nil
	end,
}

-- Build a plant of `kind` at the origin (pivot on the floor). Unknown kinds fall back to seagrass.
function Plants.build(kind: string, rng: Random): Model
	local model = Instance.new("Model")
	model.Name = kind
	local sway = (plans[kind] or plans.seagrass)(model, rng)
	model.WorldPivot = CFrame.identity
	model:ScaleTo(rng:NextNumber(0.85, 1.25))
	if sway then
		model:SetAttribute("Sway", sway)
	end
	return model
end

return Plants
