--!strict
-- The fishing hook of the player's rod, a block model (Visual/Blocks/Hooks) in a ViewportFrame.
-- The ring sits HookModel.EYE above the middle of the frame and the inside of the bend at HookModel.BEND (both in
-- frame heights), so the line can end at the ring and the bend can land on a fish.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(ReplicatedStorage.Shared.Visual.Blocks.Kit)
local Hooks = require(ReplicatedStorage.Shared.Visual.Blocks.Hooks)(Kit)
local Ui = require(script.Parent.Ui)

local VIEW = 3.6 -- studs the frame shows
local MIDDLE = 0.3 -- height of the camera
local AWAY = 20
local GOLD_DARK, GOLD_LIGHT = Color3.fromHex("#C47A00"), Color3.fromHex("#FFF0A0")

local HookModel = { EYE = (1.9 - MIDDLE) / VIEW, BEND = Vector2.new(0.6, MIDDLE + 0.6) / VIEW }
HookModel.__index = HookModel

-- ring = the color of the Fishing Hook upgrade. gold = a Super Lucky Cast: the whole hook in shades of gold.
function HookModel.new(rodId: string, ring: Color3, props: { [string]: any }, gold: boolean?)
	props.BackgroundTransparency = 1
	local holder = Ui.make("Frame", props)
	local camera = Instance.new("Camera")
	camera.FieldOfView = math.deg(2 * math.atan(VIEW / 2 / AWAY))
	local view = Ui.make("ViewportFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(180, 180, 192),
		LightColor = Color3.fromRGB(255, 255, 255),
		LightDirection = Vector3.new(0.7, -1, -0.8),
		CurrentCamera = camera,
		ZIndex = 6,
		Parent = holder,
	})
	camera.Parent = view
	for _, b in Kit.build(Hooks[rodId] or Hooks.Twig) do
		local color = if b.name == "Ring" then ring else Color3.fromHex(b.color)
		if gold then
			local light = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
			color = GOLD_DARK:Lerp(GOLD_LIGHT, light)
		end
		local p = Instance.new("Part")
		p.Anchored = true
		p.Material = if b.name == "Glow" then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Color = color
		p.Size = Vector3.new(b.w, b.h, b.l)
		p.CFrame = CFrame.new(b.x, b.y, b.z) * CFrame.Angles(math.rad(b.rx), math.rad(b.ry), math.rad(b.rz))
		p.Parent = view
	end
	local self = setmetatable({ holder = holder, camera = camera }, HookModel)
	self:turn(0)
	return self
end

-- Turns the hook around its shank (radians), so its sides show. The ring stays on the line.
function HookModel.turn(self: any, yaw: number)
	self.camera.CFrame = CFrame.new(0, MIDDLE, 0) * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0, AWAY)
end

return HookModel
