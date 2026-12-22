--!strict
-- A square tile with a lure on it: the lure's dark color, a thick outline and the model in a ViewportFrame.
-- Used by the luck roll, the Rods panel and the shop. Static: nothing runs per frame.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LureBuilder = require(ReplicatedStorage.Shared.Visual.LureBuilder)
local Ui = require(script.Parent.Ui)

local FOV = 20

local LureTile = {}

-- props: any Frame property (Size, Position, LayoutOrder, Parent, ...). Default 40 px square. An unknown id shows the Jig.
function LureTile.new(id: string, props: { [string]: any }?): Frame
	local colors = LureBuilder.colors[id] or LureBuilder.colors.Jig
	local dark = Color3.fromHex(colors.dark)
	local tile = Ui.make("Frame", {
		Name = "LureTile",
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = dark,
		BorderSizePixel = 0,
	})
	Ui.make("UICorner", { CornerRadius = UDim.new(0.2, 0), Parent = tile })
	Ui.make("UIStroke", { Color = Color3.fromHex("#14132A"), Thickness = 2.5, Parent = tile })

	local view = Ui.make("ViewportFrame", {
		Name = "Lure",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(185, 185, 200),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(0.4, -0.7, 1), -- the lure faces -Z, so the light comes from the camera's side
		Parent = tile,
	})
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	-- the lure is about 1 stud: leave a small margin around it
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 0, -0.58 / math.tan(math.rad(FOV / 2))), Vector3.zero)
	camera.Parent = view
	view.CurrentCamera = camera
	LureBuilder.build(id, 1).Parent = view

	for key, value in props or {} do
		if key ~= "Parent" then
			(tile :: any)[key] = value
		end
	end
	if props and props.Parent then
		tile.Parent = props.Parent
	end
	return tile
end

return LureTile
