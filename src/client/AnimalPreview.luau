--!strict
-- ViewportFrame showing an animal model, framed from a 3/4 front angle. Used by the hatch reveal and the Index.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local AnimalBuilder = require(ReplicatedStorage.Shared.Visual.AnimalBuilder)
local Ui = require(script.Parent.Ui)

local ASPECT = 1.3 -- the narrowest view (width / height) the whole animal must fit in; smaller ones crop a little

-- animal: { species, size, mutation, shine? }. fov: closer than the default for small cards.
-- Returns (viewport, model).
return function(parent: Instance, animal: any, props: { [string]: any }, fov: number?): (ViewportFrame, Model)
	local vp = Ui.make("ViewportFrame", {
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(190, 190, 200),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-1, -1, -0.5),
		Parent = parent,
	})
	for k, v in props do
		(vp :: any)[k] = v
	end
	local model = AnimalBuilder.build(animal.species, AnimalStats.size[animal.size].scale, animal.mutation)
	if animal.shine and animal.shine ~= "None" then
		AnimalBuilder.applyShine(model, animal.shine)
	end
	model.Parent = vp
	local box, ext = model:GetBoundingBox()
	local center = box.Position
	local angle = fov or 40
	local from = Vector3.new(0.6, 0.25, -0.8)
	local view = CFrame.lookAt(center + from, center)
	local up = math.tan(math.rad(angle / 2)) * from.Magnitude
	local dist = if fov then 0 else math.max(ext.X, ext.Y, ext.Z) * 1.35 + 1.5
	for x = -0.5, 0.5 do -- far enough back that every corner is inside the picture
		for y = -0.5, 0.5 do
			for z = -0.5, 0.5 do
				local p = view.Rotation:PointToObjectSpace(box * (ext * Vector3.new(x, y, z)) - center)
				dist =
					math.max(dist, (math.max(math.abs(p.Y), math.abs(p.X) / ASPECT) + p.Z * up / from.Magnitude) / up)
			end
		end
	end
	local cam = Ui.make("Camera", { FieldOfView = angle, Parent = vp })
	cam.CFrame = CFrame.lookAt(center + from * dist, center)
	vp.CurrentCamera = cam
	return vp, model
end
