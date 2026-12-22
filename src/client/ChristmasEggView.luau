--!strict
-- A picture of the Christmas Egg (ViewportFrame): shop banner, Index and the Christmas panel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ChristmasEgg = require(ReplicatedStorage.Shared.Visual.ChristmasEgg)
local Ui = require(script.Parent.Ui)

return function(props: { [string]: any }): ViewportFrame
	local vp = Ui.make("ViewportFrame", {
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(190, 190, 200),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-1, -1, 0.5),
	})
	local model = ChristmasEgg.build(1)
	model.Parent = vp
	local box, size = model:GetBoundingBox()
	local cam = Ui.make("Camera", { FieldOfView = 30, Parent = vp })
	-- far enough for its height and depth, a little from the side and above
	local distance = math.max(size.X, size.Y) * 2 + size.Z / 2
	cam.CFrame = CFrame.lookAt(box.Position + Vector3.new(0.35, 0.2, -1).Unit * distance, box.Position)
	vp.CurrentCamera = cam
	for k, v in props do
		(vp :: any)[k] = v
	end
	return vp
end
