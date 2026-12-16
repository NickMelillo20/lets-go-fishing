--!strict
-- After a catch: teleport to your aquarium carrying the new fish over your head. Walk into the
-- tank and press PLACE (or E) to drop it in; the server checks you are inside (ZooService PlaceFish).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local AnimalBuilder = require(ReplicatedStorage.Shared.Visual.AnimalBuilder)
local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)

local placeRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PlaceFish") :: RemoteEvent
local player = Players.LocalPlayer

local screen = Ui.screen("HoldFish", 8)
local held: { uid: string, model: Model, conn: RBXScriptConnection }? = nil

local function place()
	if held then
		placeRemote:FireServer(held.uid)
	end
end

local button = Ui.button("🐟 PLACE FISH  [E]", Ui.colors.good, place, {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -120),
	Size = UDim2.fromOffset(320, 72),
	Visible = false,
	Parent = screen,
})
local hint = Ui.label("🐠 Walk into your aquarium to place your fish!", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -130),
	Size = UDim2.fromOffset(560, 40),
	TextColor3 = Ui.colors.accent,
	Visible = false,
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

local function drop()
	if held then
		held.conn:Disconnect()
		held.model:Destroy()
		held = nil
	end
	button.Visible = false
	hint.Visible = false
end

local HoldFish = {}

function HoldFish.start(result: any)
	drop()
	local plot = myPlot()
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if plot == nil or character == nil or hrp == nil then
		return
	end
	local entrance = plot:FindFirstChild("Entrance") :: BasePart?
	if entrance then
		character:PivotTo(entrance.CFrame)
		Sfx.play("pop", 1.2)
	end

	local a = result.animal
	local model = AnimalBuilder.build(a.species, AnimalStats.size[a.size].scale, a.mutation)
	AnimalBuilder.applyShine(model, a.shine)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
		end
	end
	model.Parent = Workspace
	local extents = model:GetExtentsSize()
	model:ScaleTo(model:GetScale() * math.min(1, 3 / math.max(extents.X, extents.Y, extents.Z))) -- carried fish ~3 studs
	local height = model:GetExtentsSize().Y
	local conn = RunService.RenderStepped:Connect(function()
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root == nil then
			return
		end
		local t = os.clock()
		model:PivotTo(root.CFrame * CFrame.new(0, 3.5 + height / 2 + math.sin(t * 3) * 0.3, 0) * CFrame.Angles(0, t, 0))
		local isIn = inside(plot, root.Position)
		button.Visible = isIn
		hint.Visible = not isIn
	end)
	held = { uid = result.uid, model = model, conn = conn }
end

-- placed (server put it in a pen) or gone (sold): stop carrying it
State.Changed:Connect(function(data)
	if held and (table.find(data.pens, held.uid) or data.animals[held.uid] == nil) then
		Sfx.play("splash", 1.2)
		drop()
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.E and button.Visible then
		place()
	end
end)

return HoldFish
