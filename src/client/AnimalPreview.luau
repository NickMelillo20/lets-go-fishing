--!strict
-- ViewportFrame showing an animal model, framed from a 3/4 front angle. Used by the hatch reveal and the Index.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local AnimalBuilder = require(ReplicatedStorage.Shared.Visual.AnimalBuilder)
local Ui = require(script.Parent.Ui)

-- animal: { species, size, mutation, shine? }. Returns (viewport, model).
return function(parent: Instance, animal: any, props: { [string]: any }): (ViewportFrame, Model)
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
	local ext = model:GetExtentsSize()
	local center = Vector3.new(0, ext.Y / 2, 0)
	local dist = math.max(ext.X, ext.Y, ext.Z) * 1.35 + 1.5
	local cam = Ui.make("Camera", { FieldOfView = 40, Parent = vp })
	cam.CFrame = CFrame.lookAt(center + Vector3.new(dist * 0.6, dist * 0.25, -dist * 0.8), center)
	vp.CurrentCamera = cam
	return vp, model
end
