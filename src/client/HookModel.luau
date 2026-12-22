--!strict
-- A 3D fishing hook in a ViewportFrame: eye, shank, bend and barb built from short rods, with a dark outline.
-- The eye sits HookModel.EYE above the middle of the frame and the inside of the bend at HookModel.BEND (both in
-- frame heights), so the line can end at the eye and the bend can land on a fish.
-- Once Icons has the painted hook (assets/icons/hook.png: silver-white, eyelet at the top center) the frame shows
-- that picture instead, tinted with the hook color; a Super Lucky Cast shows hook_gold.png as painted.

local Icons = require(script.Parent.Icons)
local Ui = require(script.Parent.Ui)

local VIEW = 3.5 -- studs the frame shows
local MIDDLE = 0.37 -- height of the camera
local INK = Color3.fromHex("#14161F")
local SHIFT = 0.5 - 0.329 -- painted hook: its eyelet is left of the middle of the picture

local HookModel = { EYE = 1.55 / VIEW, BEND = Vector2.new(0.6, 1.0) / VIEW }
HookModel.__index = HookModel
if Icons.image("hook") then
	-- assets/icons/hook_alt.png (512 px, fractions from the top left): eyelet hole 0.329, 0.183; a fish sits in the
	-- bend at 0.52, 0.80. The picture is moved right by SHIFT so the eyelet is over the middle of the frame.
	HookModel.EYE = 0.5 - 0.183
	HookModel.BEND = Vector2.new(0.52 - 0.329, 0.80 - 0.5)
end

local function points(): { { Vector3 } }
	local eye, hook = {}, { Vector3.new(0, 1.45, 0) }
	for i = 0, 10 do
		local a = i / 10 * math.pi * 2
		table.insert(eye, Vector3.new(math.cos(a) * 0.24, 1.66 + math.sin(a) * 0.24, 0))
	end
	for i = 0, 8 do
		local a = math.pi * (1 + i / 8)
		table.insert(hook, Vector3.new(0.6 + math.cos(a) * 0.6, -0.5 + math.sin(a) * 0.6, 0))
	end
	table.insert(hook, Vector3.new(1.2, 0.2, 0)) -- the point
	table.insert(hook, Vector3.new(0.85, -0.2, 0)) -- the barb
	return { eye, hook }
end

function HookModel.new(color: Color3, props: { [string]: any }, gold: boolean?)
	local self = setmetatable({ parts = {} :: { Part } }, HookModel)
	props.BackgroundTransparency = 1
	self.holder = Ui.make("Frame", props)
	local painted = Icons.image("hook")
	if painted then
		local golden = if gold then Icons.image("hookGold") else nil
		Ui.make("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + SHIFT, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = golden or painted,
			ImageColor3 = if golden then Color3.new(1, 1, 1) else color,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 2,
			Parent = self.holder,
		})
		return self
	end
	local camera = Instance.new("Camera")
	camera.FieldOfView = math.deg(2 * math.atan(VIEW / 2 / 20))
	camera.CFrame = CFrame.lookAt(Vector3.new(0, MIDDLE, 20), Vector3.new(0, MIDDLE, 0))
	local view = Ui.make("ViewportFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(170, 170, 180),
		LightColor = Color3.fromRGB(255, 255, 255),
		LightDirection = Vector3.new(1, -1, -1),
		CurrentCamera = camera,
		ZIndex = 2,
		Parent = self.holder,
	})
	camera.Parent = view
	local function rod(shape: Enum.PartType, size: Vector3, cf: CFrame, outline: boolean)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Shape = shape
		p.Size = size
		p.CFrame = cf
		p.Material = Enum.Material.SmoothPlastic
		p.Color = if outline then INK else color
		p.Parent = view
		if not outline then
			table.insert(self.parts, p)
		end
	end
	for _, outline in { true, false } do
		local thick = if outline then 0.46 else 0.26
		local depth = Vector3.new(0, 0, if outline then -1 else 0)
		for _, path in points() do
			for i, a in path do
				rod(Enum.PartType.Ball, Vector3.one * thick, CFrame.new(a + depth), outline)
				local b = path[i + 1]
				if b then
					local cf = CFrame.lookAt((a + b) / 2 + depth, b + depth) * CFrame.Angles(0, math.pi / 2, 0)
					rod(Enum.PartType.Cylinder, Vector3.new((b - a).Magnitude, thick, thick), cf, outline)
				end
			end
		end
	end
	return self
end

return HookModel
