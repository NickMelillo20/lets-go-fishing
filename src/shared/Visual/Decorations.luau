--!strict
-- Builds an aquarium decoration (Config/Cosmetics.decorations) from a few anchored parts.
-- Pivot = centre of its footprint on the floor.

local Decorations = {}

local function add(model: Model, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?, neon: boolean?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Parent = model
	return p
end

local plans: { [string]: (Model, Color3) -> () } = {
	chest = function(m, _)
		local wood, gold = Color3.fromHex("#8B5A2B"), Color3.fromHex("#FFD23F")
		add(m, Vector3.new(4, 2.4, 2.6), CFrame.new(0, 1.2, 0), wood)
		add(
			m,
			Vector3.new(2.6, 4, 4),
			CFrame.new(0, 2.4, 0) * CFrame.Angles(0, 0, math.rad(90)),
			wood,
			Enum.PartType.Cylinder
		)
		add(m, Vector3.new(0.5, 0.8, 0.3), CFrame.new(0, 2.2, -1.35), gold)
		add(m, Vector3.new(3, 0.6, 2), CFrame.new(0, 2.7, 0), gold, nil, true)
	end,
	arch = function(m, c)
		for i = 0, 6 do
			local a = math.rad(i * 30)
			add(
				m,
				Vector3.new(1.6, 1.6, 1.6),
				CFrame.new(math.cos(a) * 3, math.sin(a) * 3.4 + 0.6, 0),
				c,
				Enum.PartType.Ball
			)
		end
	end,
	kelp = function(m, c)
		for i = 0, 5 do
			local w = math.sin(i) * 0.4
			add(m, Vector3.new(0.7, 1.4, 1.6), CFrame.new(w, 0.7 + i * 1.3, 0) * CFrame.Angles(0, i * 0.6, 0), c)
		end
	end,
	crystal = function(m, c)
		add(m, Vector3.new(1.6, 5, 1.6), CFrame.new(0, 2.5, 0) * CFrame.Angles(0, math.rad(45), 0), c, nil, true)
		add(m, Vector3.new(1, 3, 1), CFrame.new(1.4, 1.4, 0.3) * CFrame.Angles(0, 0, math.rad(-25)), c, nil, true)
		add(m, Vector3.new(1, 2.6, 1), CFrame.new(-1.3, 1.2, -0.2) * CFrame.Angles(0, 0, math.rad(25)), c, nil, true)
	end,
	anchor = function(m, c)
		add(m, Vector3.new(0.7, 5, 0.7), CFrame.new(0, 2.8, 0), c)
		add(m, Vector3.new(3, 0.7, 0.7), CFrame.new(0, 4.6, 0), c)
		add(m, Vector3.new(4.4, 0.8, 0.8), CFrame.new(0, 0.6, 0), c)
		add(m, Vector3.new(1.4, 1.4, 0.4), CFrame.new(0, 5.6, 0), c, Enum.PartType.Cylinder)
	end,
	lamp = function(m, c)
		add(m, Vector3.new(0.4, 4, 0.4), CFrame.new(0, 2, 0), Color3.fromHex("#333344"))
		local bulb = add(m, Vector3.new(1.6, 1.6, 1.6), CFrame.new(0, 4.6, 0), c, Enum.PartType.Ball, true)
		local light = Instance.new("PointLight")
		light.Color = c
		light.Range = 10
		light.Brightness = 1.5
		light.Parent = bulb
	end,
	vent = function(m, c)
		add(m, Vector3.new(3, 1.6, 3), CFrame.new(0, 0.8, 0), c, Enum.PartType.Ball)
		add(m, Vector3.new(1.4, 2.4, 1.4), CFrame.new(0, 2, 0), c)
		local top = add(m, Vector3.new(1, 0.3, 1), CFrame.new(0, 3.3, 0), Color3.fromHex("#FF6A00"), nil, true)
		local bubbles = Instance.new("ParticleEmitter")
		bubbles.Rate = 4
		bubbles.Lifetime = NumberRange.new(2, 3)
		bubbles.Speed = NumberRange.new(3, 4)
		bubbles.Size = NumberSequence.new(0.3)
		bubbles.Parent = top
	end,
	throne = function(m, c)
		local gold = Color3.fromHex("#FFD23F")
		add(m, Vector3.new(3, 1.4, 3), CFrame.new(0, 0.7, 0), gold)
		add(m, Vector3.new(3, 4, 0.6), CFrame.new(0, 3, 1.2), c)
		add(m, Vector3.new(2.6, 0.5, 2.4), CFrame.new(0, 1.6, 0), c)
		add(m, Vector3.new(0.8, 0.8, 0.8), CFrame.new(0, 5.4, 1.2), gold, Enum.PartType.Ball, true)
	end,
	ruins = function(m, c)
		add(m, Vector3.new(1.2, 4.5, 1.2), CFrame.new(-1.6, 2.25, 0), c, Enum.PartType.Cylinder)
		add(m, Vector3.new(1.2, 2.5, 1.2), CFrame.new(1.6, 1.25, 0), c, Enum.PartType.Cylinder)
		add(m, Vector3.new(4.6, 0.8, 1.6), CFrame.new(-0.4, 4.6, 0) * CFrame.Angles(0, 0, math.rad(-8)), c)
	end,
}

function Decorations.build(dec: { id: string, plan: string, color: string? }): Model
	local model = Instance.new("Model")
	model.Name = dec.id
	local plan = plans[dec.plan] or plans.chest
	plan(model, Color3.fromHex(dec.color or "#FFFFFF"))
	-- cylinders lie on X by default: stand the pillar ones up
	if dec.plan == "ruins" then
		for _, p in model:GetChildren() do
			if p:IsA("Part") and p.Shape == Enum.PartType.Cylinder then
				p.CFrame *= CFrame.Angles(0, 0, math.rad(90))
			end
		end
	end
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.Transparency = 1
	root.Size = Vector3.new(1, 1, 1)
	root.CFrame = CFrame.new()
	root.Parent = model
	model.PrimaryPart = root
	return model
end

return Decorations
