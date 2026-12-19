--!strict
-- After a catch: fade, teleport to your aquarium and carry the new animal over your head. Inside your
-- aquarium a ring on the floor in front of you shows where it will go (green = valid, red = not).
-- PLACE (E / gamepad Y / button) sends PlaceFish(uid, x, z); the server checks everything again.
-- Full aquarium: swap out your weakest animal, keep the new one in your inventory, or buy a slot.
-- Nothing is ever lost: the caught animal is already saved in your inventory before you carry it.
-- Also runs the aquarium ambience: on inside your own aquarium, off elsewhere.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local AnimalBuilder = require(ReplicatedStorage.Shared.Visual.AnimalBuilder)
local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local placeRemote = remotes:WaitForChild("PlaceFish") :: RemoteEvent
local buyRemote = remotes:WaitForChild("BuyUpgrade") :: RemoteEvent
local player = Players.LocalPlayer

local REACH = 7 -- studs in front of you where the ring sits
local MARGIN = 2 -- keep off the glass (matches ZooService)

local screen = Ui.screen("HoldFish", 3) -- under panels (5) so open menus cover the carry hint
local held: { uid: string, model: Model, conn: RBXScriptConnection }? = nil
local spot: Vector3? = nil -- floor-space (x, 0, z) of the ring when valid

local ring = Instance.new("Part")
ring.Name = "PlaceRing"
ring.Shape = Enum.PartType.Cylinder
ring.Size = Vector3.new(0.2, 5, 5)
ring.Anchored = true
ring.CanCollide = false
ring.CanQuery = false
ring.CanTouch = false
ring.Material = Enum.Material.Neon
ring.Transparency = 0.35

local fade = Ui.make("Frame", {
	Size = UDim2.new(1, 0, 1, 80),
	Position = UDim2.fromOffset(0, -60),
	BackgroundColor3 = Color3.fromHex("#06203A"),
	BackgroundTransparency = 1,
	ZIndex = 50,
	Parent = screen,
})

local function myPlot(): Model?
	local plots = Workspace:FindFirstChild("Plots")
	for _, plot in if plots then plots:GetChildren() else {} do
		if plot:GetAttribute("OwnerUserId") == player.UserId then
			return plot :: Model
		end
	end
	return nil
end

-- Same test as WorldService.inPlot: over the plot's sand floor.
local function inside(plot: Model, pos: Vector3): boolean
	local base = plot:FindFirstChild("Base") :: BasePart?
	if base == nil then
		return false
	end
	local p = base.CFrame:PointToObjectSpace(pos)
	return math.abs(p.X) <= base.Size.X / 2 and math.abs(p.Z) <= base.Size.Z / 2 and p.Y < 20
end

local function full(): boolean
	local d = State.data
	return d ~= nil and #d.pens >= AnimalStats.penCap(d)
end

-- The placed animal earning the least (the one a swap would move to the inventory).
local function weakest(): string?
	local d = State.data
	local best, uid = math.huge, nil
	for _, u in if d then d.pens else {} do
		local a = d.animals[u]
		if a and not a.favorite and AnimalStats.income(a) < best then
			best, uid = AnimalStats.income(a), u
		end
	end
	return uid
end

local drop: (string?) -> ()

local function place(replace: boolean?)
	if held and spot then
		placeRemote:FireServer(held.uid, spot.X, spot.Z, if replace then weakest() else nil)
	end
end

local bar = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -110),
	Size = UDim2.fromOffset(700, 72),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = screen,
}, {
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 12),
	}),
})
local placeButton = Ui.button("🐟 PLACE  [E]", Ui.colors.good, function()
	place()
end, { Size = UDim2.fromOffset(240, 68), Parent = bar })
local swapButton = Ui.button("🔁 SWAP WEAKEST", Color3.fromHex("#2F9BFF"), function()
	place(true)
end, { Size = UDim2.fromOffset(220, 68), Parent = bar })
local keepButton = Ui.button("🎒 KEEP IN BAG", Color3.fromHex("#8A5CFF"), function()
	drop("🎒 Saved in your inventory. Place it any time from Inventory.")
end, { Size = UDim2.fromOffset(200, 68), Parent = bar })
local slotButton = Ui.button("➕ BUY SLOT", Ui.colors.accent, function()
	buyRemote:FireServer("pens")
end, { Size = UDim2.fromOffset(200, 68), Parent = bar })
Ui.fit(bar)

local hint = Ui.label("🐠 Walk into your aquarium to place it!", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -190),
	Size = UDim2.new(0.9, 0, 0, 40),
	TextColor3 = Ui.colors.accent,
	Visible = false,
	Parent = screen,
})

-- Touch: buttons go to a 2x2 grid on the right, in thumb reach above the jump button.
-- Mouse/gamepad: one row at the bottom center.
Ui.onInput(function(input)
	local touch = input == "Touch"
	placeButton.Text = Ui.prompt("🐟 PLACE  [E]", "🐟 PLACE  (Y)", "🐟 PLACE")
	for _, l in bar:GetChildren() do
		if l:IsA("UIGridStyleLayout") then
			l:Destroy()
		end
	end
	if touch then
		Ui.make("UIGridLayout", {
			CellSize = UDim2.fromOffset(220, 76), -- 76 * 0.6 (Ui.fit on phones) = 45px touch target
			CellPadding = UDim2.fromOffset(12, 12),
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Parent = bar,
		})
	else
		Ui.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 12),
			Parent = bar,
		})
	end
	bar.AnchorPoint = if touch then Vector2.new(1, 1) else Vector2.new(0.5, 1)
	bar.Position = if touch then UDim2.new(1, -12, 1, -140) else UDim2.new(0.5, 0, 1, -110)
	bar.Size = if touch then UDim2.fromOffset(452, 164) else UDim2.fromOffset(700, 72)
	-- touch: under the goal text, between the menu (left) and coin pill (right)
	hint.Position = if touch then UDim2.new(0.5, 0, 0, 56) else UDim2.new(0.5, 0, 1, -190)
	hint.Size = if touch then UDim2.new(0.45, 0, 0, 40) else UDim2.new(0.9, 0, 0, 40)
	hint.AnchorPoint = if touch then Vector2.new(0.5, 0) else Vector2.new(0.5, 1)
end)

function drop(message: string?)
	if held then
		held.conn:Disconnect()
		held.model:Destroy()
		held = nil
	end
	ring.Parent = nil
	spot = nil
	bar.Visible = false
	hint.Visible = false
	if message then
		hint.Text = message
		hint.Visible = true
		task.delay(3, function()
			if held == nil then
				hint.Visible = false
			end
		end)
	end
end

local function fadeTeleport(cf: CFrame)
	local character = player.Character
	if character == nil then
		return
	end
	local calm = State.data and State.data.settings.reducedMotion
	local t = if calm then 0.05 else 0.25
	TweenService:Create(fade, TweenInfo.new(t), { BackgroundTransparency = 0 }):Play()
	task.wait(t)
	character:PivotTo(cf)
	local camera = Workspace.CurrentCamera
	if camera then -- look the way you face (into the tank), not back at yourself
		local eye = cf.Position - cf.LookVector * 14 + Vector3.new(0, 7, 0)
		camera.CFrame = CFrame.lookAt(eye, cf.Position + cf.LookVector * 6)
	end
	task.wait(0.1)
	TweenService:Create(fade, TweenInfo.new(t * 1.6), { BackgroundTransparency = 1 }):Play()
	Sfx.play("pop", 1.2)
end

local HoldFish = {}

-- uid: an animal you own that is not placed. teleport: take you home first (after a catch).
function HoldFish.hold(uid: string, teleport: boolean)
	drop()
	local d = State.data
	local a = d and d.animals[uid]
	local plot = myPlot()
	if a == nil or plot == nil then
		return
	end
	local entrance = plot:FindFirstChild("Entrance") :: BasePart?
	if teleport and entrance then
		fadeTeleport(entrance.CFrame)
	end
	local base = plot:FindFirstChild("Base") :: BasePart

	local model = AnimalBuilder.build(a.species, AnimalStats.size[a.size].scale, a.mutation)
	AnimalBuilder.applyShine(model, a.shine)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
		end
	end
	model.Parent = Workspace
	local extents = model:GetExtentsSize()
	model:ScaleTo(model:GetScale() * math.min(1, 3 / math.max(extents.X, extents.Y, extents.Z))) -- carried ~3 studs
	local height = model:GetExtentsSize().Y
	hint.Text = `🐠 Walk into your aquarium to place your {AnimalStats.name(a)}!`

	local conn = RunService.RenderStepped:Connect(function()
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root == nil then
			return
		end
		local t = os.clock()
		model:PivotTo(root.CFrame * CFrame.new(0, 3.5 + height / 2 + math.sin(t * 3) * 0.3, 0) * CFrame.Angles(0, t, 0))
		local isIn = inside(plot, root.Position)
		hint.Visible = not isIn
		bar.Visible = isIn
		if not isIn then
			ring.Parent = nil
			spot = nil
			return
		end
		-- ring on the floor in front of you
		local ahead = root.Position + root.CFrame.LookVector * REACH
		local p = base.CFrame:PointToObjectSpace(ahead)
		local half = base.Size / 2 - Vector3.new(MARGIN, 0, MARGIN)
		local valid = math.abs(p.X) <= half.X and math.abs(p.Z) <= half.Z
		local isFull = full()
		ring.Color = if valid then Ui.colors.good else Ui.colors.bad
		ring.CFrame = base.CFrame
			* CFrame.new(math.clamp(p.X, -half.X, half.X), half.Y + 0.15, math.clamp(p.Z, -half.Z, half.Z))
			* CFrame.Angles(0, 0, math.rad(90))
		ring.Parent = Workspace
		spot = if valid then Vector3.new(p.X, 0, p.Z) else nil
		placeButton.Visible = not isFull
		swapButton.Visible = isFull and weakest() ~= nil
		slotButton.Visible = isFull
		keepButton.Visible = true
		placeButton.Active = valid
		placeButton.AutoButtonColor = valid
		placeButton.BackgroundTransparency = if valid then 0 else 0.5
	end)
	held = { uid = uid, model = model, conn = conn }
end

-- After a catch (CastGame): go home carrying it.
function HoldFish.start(result: any)
	HoldFish.hold(result.uid, true)
end

-- placed (server put it in the aquarium) or gone: stop carrying it
State.Changed:Connect(function(data)
	if held and (table.find(data.pens, held.uid) or data.animals[held.uid] == nil) then
		Sfx.play("splash", 1.2)
		drop()
	end
	if held and full() then
		hint.Text = `Aquarium full ({#data.pens}/{AnimalStats.penCap(data)}). Next slot: 💰 {NumberFormat.short(
			AnimalStats.upgradeCost("pens", data.upgrades.pens) or 0
		)}`
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or held == nil or not bar.Visible then
		return
	end
	if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonY then
		place(full())
	end
end)

-- aquarium ambience: only inside your own aquarium, and never over the dive's underwater sound
task.spawn(function()
	while true do
		task.wait(0.5)
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		local plot = myPlot()
		if Sfx.ambienceName() ~= "underwater" then
			Sfx.ambience(if root and plot and inside(plot, root.Position) then "aquarium" else nil)
		end
	end
end)

return HoldFish
