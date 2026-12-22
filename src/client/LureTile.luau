--!strict
-- A square tile for a lure, another luck source or a Reach pack: its picture (Config/IconArt), or a small 3D model in a
-- ViewportFrame while there is none. Used by the luck roll, the Rods panel and the shop. `rich` dresses it up: nothing = color only (the Rods
-- panel shows hundreds), 1 = light behind the model, 2 = rays and an inner rim, 3 = a prize: rainbow rim and sparkles.
-- Static until LureTile.idle(tile).

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local IconArt = require(ReplicatedStorage.Shared.Config.IconArt)
local Visual = ReplicatedStorage.Shared.Visual
local LuckModels = require(Visual.LuckModels)
local LureBuilder = require(Visual.LureBuilder)
local ShopModels = require(Visual.ShopModels)
local Ui = require(script.Parent.Ui)

local FOV = 20
-- the model is about 1 stud: leave a small margin around it
local FRONT = CFrame.lookAt(Vector3.new(0, 0, -0.58 / math.tan(math.rad(FOV / 2))), Vector3.zero)
local WHITE = Color3.new(1, 1, 1)
local POP = 1.14 -- on a rich tile the model stands a little over the edge
local TOUCH_MODELS = 3 -- models turning at once on a phone: every one is drawn again each frame
local PACKS: { [string]: { main: string, dark: string, size: number } } = {
	reachPack1 = { main = "#5CC4FF", dark = "#134A9E", size = 0.76 },
	reachPack2 = { main = "#5CF0B4", dark = "#0A6B62", size = 0.9 },
	reachPack3 = { main = "#B884FF", dark = "#3A1680", size = 1.04 },
}

-- the luck roll is over in seconds: its pictures have to be there already
task.spawn(function()
	local ids = {}
	for _, image in IconArt.sheets do
		if image ~= "" then
			table.insert(ids, image)
		end
	end
	if #ids > 0 then
		ContentProvider:PreloadAsync(ids)
	end
end)

local LureTile = {}

-- Shows the drawn icon of `id` on an ImageLabel. False when it has none.
function LureTile.picture(label: ImageLabel, id: string): boolean
	local image, x, y = IconArt.find(id)
	if not image then
		return false
	end
	label.Image = image
	label.ImageRectOffset = Vector2.new(x, y)
	label.ImageRectSize = Vector2.new(IconArt.cell, IconArt.cell)
	label.ScaleType = Enum.ScaleType.Fit
	return true
end

-- The luck clover right before (side -1) or after (1) the centered text of a label, as high as the text; it follows the
-- text. Shares of the label, so a UIScale on the label does not push it away.
function LureTile.clover(label: TextLabel, side: number): ImageLabel
	local icon = Ui.make("ImageLabel", {
		AnchorPoint = Vector2.new(if side < 0 then 1.12 else -0.12, 0.5),
		BackgroundTransparency = 1,
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ZIndex = label.ZIndex,
		Parent = label,
	})
	LureTile.picture(icon, "charms")
	local function place()
		local text, all = label.TextBounds, label.AbsoluteSize
		icon.Visible = text.X > 0 and all.X > 0 and all.Y > 0
		if icon.Visible then
			local high = math.min(1, text.Y / all.Y)
			icon.Size = UDim2.fromScale(high, high)
			icon.Position = UDim2.fromScale(0.5 + side * text.X / all.X / 2, 0.5)
		end
	end
	label:GetPropertyChangedSignal("TextBounds"):Connect(place)
	label:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()
	return icon
end

-- The empty tile. props: any Frame property (Size, Position, LayoutOrder, Parent, ...). Default 40 px square.
function LureTile.plate(main: Color3, dark: Color3, props: { [string]: any }?, rich: number?): Frame
	local level = rich or 0
	local tile = Ui.make("Frame", {
		Name = "LureTile",
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = dark:Lerp(main, 0.6),
		BorderSizePixel = 0,
	}, {
		Ui.make("UICorner", { CornerRadius = UDim.new(0.2, 0) }),
		Ui.make("UIStroke", { Color = Color3.fromHex("#14132A"), Thickness = if level > 0 then 3 else 2.5 }),
		Ui.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(125, 125, 145)) }),
	})
	if level >= 1 then
		for _, size in { 0.92, 0.7, 0.48 } do
			Ui.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(size, size),
				BackgroundColor3 = main:Lerp(WHITE, 0.6),
				BackgroundTransparency = 0.8,
				Parent = tile,
			}, { Ui.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
		end
	end
	if level >= 2 then
		local rays = Ui.make("Frame", {
			Name = "Rays",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Parent = tile,
		})
		for i = 1, 5 do -- each bar is two rays; as long as the tile is wide, so no turn takes one over the edge
			Ui.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(1, 0.09),
				Rotation = i * 36 - 18,
				BackgroundColor3 = WHITE,
				BorderSizePixel = 0,
				Parent = rays,
			}, {
				Ui.make("UIGradient", {
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.5, 0.35),
						NumberSequenceKeypoint.new(1, 1),
					}),
				}),
			})
		end
		local rim = Ui.make("UIStroke", { Color = main:Lerp(WHITE, 0.55), Thickness = 2 })
		Ui.make("Frame", {
			Name = "Rim",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -6, 1, -6),
			BackgroundTransparency = 1,
			ZIndex = 2,
			Parent = tile,
		}, { Ui.make("UICorner", { CornerRadius = UDim.new(0.17, 0) }), rim })
		if level >= 3 then
			local keys = {}
			for i = 0, 6 do
				keys[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6 % 1, 0.55, 1))
			end
			rim.Color, rim.Thickness = WHITE, 3
			Ui.spin(Ui.make("UIGradient", { Color = ColorSequence.new(keys), Parent = rim }), 3)
		end
	end
	if level >= 3 then
		for i, spot in { { 0.1, 0.16, 0.26 }, { 0.92, 0.3, 0.2 }, { 0.86, 0.9, 0.24 } } do
			Ui.make("TextLabel", {
				Name = "Sparkle",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(spot[1], spot[2]),
				Size = UDim2.fromScale(spot[3], spot[3]),
				BackgroundTransparency = 1,
				Text = "✨",
				TextScaled = true,
				ZIndex = 4,
				Parent = tile,
			}, { Ui.make("UIScale", { Name = "Twinkle", Scale = 1 }) }):SetAttribute("Phase", i * 0.37)
		end
	end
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

-- id: a lure, a luck source (LuckModels) or a Reach pack (ShopModels). An unknown id shows a bobber.
function LureTile.new(id: string, props: { [string]: any }?, rich: number?): Frame
	local colors: { main: string, dark: string } = LureBuilder.colors[id]
		or LuckModels.colors[id]
		or PACKS[id]
		or { main = "#8A94A8", dark = "#2A3148" }
	local tile = LureTile.plate(Color3.fromHex(colors.main), Color3.fromHex(colors.dark), props, rich)
	local size = if rich then POP else 1
	local look = {
		Name = "Art",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(size, size),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = tile,
	}
	if IconArt.find(id) then
		LureTile.picture(Ui.make("ImageLabel", look), id)
		return tile
	end
	local model: Model
	if LureBuilder.pieces[id] then
		model = LureBuilder.build(id, 1)
	elseif PACKS[id] then
		model = ShopModels.build(id, PACKS[id].size)
	else
		model = LuckModels.build(id)
	end
	local view = Ui.make("ViewportFrame", look)
	view.Ambient = Color3.fromRGB(185, 185, 200)
	view.LightColor = WHITE
	view.LightDirection = Vector3.new(0.4, -0.7, 1) -- the model faces -Z, so the light comes from the camera's side
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.CFrame = FRONT
	camera.Parent = view
	view.CurrentCamera = camera
	model.Parent = view
	return tile
end

-- Turns what is on the tile by `angle` (radians, 0 = as made): a model around its upright axis, a picture like a wheel.
function LureTile.turn(tile: Frame, angle: number)
	local art = tile:FindFirstChild("Art") :: GuiObject
	local camera = art:FindFirstChildOfClass("Camera")
	if camera then
		camera.CFrame = CFrame.Angles(0, angle, 0) * FRONT
	else
		art.Rotation = math.deg(angle)
	end
end

type Idle = { rays: Frame?, art: GuiObject?, model: boolean, stars: { TextLabel }, phase: number }
local moving: { [Frame]: Idle } = {}
local loop: RBXScriptConnection? = nil

local function onScreen(tile: Frame): boolean
	local list = tile:FindFirstAncestorWhichIsA("ScrollingFrame")
	if list == nil then
		return true
	end
	local y, top = tile.AbsolutePosition.Y, list.AbsolutePosition.Y
	return y + tile.AbsoluteSize.Y > top and y < top + list.AbsoluteWindowSize.Y
end

local function step()
	local t = os.clock()
	local turns = if Ui.input == "Touch" then TOUCH_MODELS else math.huge
	for tile, m in moving do
		if not tile:IsDescendantOf(game) then
			moving[tile] = nil
		elseif onScreen(tile) then
			local at = t + m.phase
			if m.rays then
				m.rays.Rotation = at * 24 % 360
			end
			if m.art then
				m.art.Position = UDim2.fromScale(0.5, 0.5 + 0.03 * math.sin(at * 2.4))
				if not m.model then
					m.art.Rotation = 5 * math.sin(at * 1.7)
				elseif turns > 0 then
					turns -= 1
					LureTile.turn(tile, 0.42 * math.sin(at * 1.7))
				end
			end
			for _, star in m.stars do
				local beat = math.sin((at + star:GetAttribute("Phase") :: number * 4) * 2.6);
				(star:FindFirstChildOfClass("UIScale") :: UIScale).Scale = 0.55 + 0.5 * math.max(0, beat)
			end
		end
	end
	if next(moving) == nil and loop then
		loop:Disconnect()
		loop = nil
	end
end

-- Idle motion for a tile that is already on a screen: the model sways, the rays turn, the sparkles twinkle. Only while the
-- tile is in view; ends with the tile. Its picture is the child named "Art". Reduced motion: nothing moves.
function LureTile.idle(tile: Frame)
	if Ui.calm() then
		return
	end
	local art = tile:FindFirstChild("Art") :: GuiObject?
	local stars = {}
	for _, child in tile:GetChildren() do
		if child.Name == "Sparkle" then
			table.insert(stars, child :: TextLabel)
		end
	end
	moving[tile] = {
		rays = tile:FindFirstChild("Rays") :: Frame?,
		art = art,
		model = art ~= nil and art:IsA("ViewportFrame"),
		stars = stars,
		phase = math.random() * 4,
	}
	loop = loop or RunService.RenderStepped:Connect(step)
end

return LureTile
