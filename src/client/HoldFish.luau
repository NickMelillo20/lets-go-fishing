--!strict
-- After a catch: fade, teleport to your aquarium and carry the new animal in your arms (the rod is hidden). Inside your
-- aquarium a ring on the floor in front of you shows where it will go (always a spot the server accepts).
-- Empty hands in your own aquarium: the same button places the best animal from your bag.
-- PLACE (E / gamepad Y / button) sends PlaceFish(uid, x, z); the server checks everything again.
-- Full aquarium: swap out your weakest animal, keep the new one in your inventory, or buy a slot.
-- Nothing is ever lost: the caught animal is already saved in your inventory before you carry it.
-- Nothing to place (no bag fish, or a full tank with empty hands): the same key opens or closes My Aquarium, with an
-- on-screen button for touch. The PLACE bar always wins, so E never does two things at once.
-- Also runs the aquarium ambience: on inside your own aquarium, off elsewhere.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local AnimalBuilder = require(ReplicatedStorage.Shared.Visual.AnimalBuilder)
local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Christmas = require(ReplicatedStorage.Shared.Config.Christmas)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local AquariumPanel = require(script.Parent.AquariumPanel)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local placeRemote = remotes:WaitForChild("PlaceFish") :: RemoteEvent
local buyRemote = remotes:WaitForChild("BuyUpgrade") :: RemoteEvent
local player = Players.LocalPlayer

local REACH = 7 -- studs in front of you where the ring sits
local MARGIN = 2 -- keep off the glass (matches AquariumService)

local screen = Ui.screen("HoldFish", 3) -- under panels (5) so open menus cover the carry hint
local held: { uid: string, model: Model, conns: { RBXScriptConnection } }? = nil
local spot: Vector3? = nil -- floor-space (x, 0, z) of the ring
local nextUid: string? = nil -- best animal in the bag, placed by E when your hands are empty
local placing: string? = nil -- sent to the server from the bag, not confirmed yet
local changed = Instance.new("BindableEvent") -- carrying something else (Hotbar listens)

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
ring.Color = Ui.colors.good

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

-- Same test as WorldService.inPlot: over the plot's sand floor. edge: studs to stay away from its border.
local function inside(plot: Model, pos: Vector3, edge: number): boolean
	local base = plot:FindFirstChild("Base") :: BasePart?
	if base == nil then
		return false
	end
	local p = base.CFrame:PointToObjectSpace(pos)
	return math.abs(p.X) <= base.Size.X / 2 - edge and math.abs(p.Z) <= base.Size.Z / 2 - edge and p.Y < 20
end

local function full(): boolean
	local d = State.data
	return d ~= nil and #d.pens >= AnimalStats.penCap(d)
end

-- The placed animal earning the least (the one a swap would move to the inventory); never the Christmas Tree.
local function weakest(): string?
	local d = State.data
	local best, uid = math.huge, nil
	for _, u in if d then d.pens else {} do
		local a = d.animals[u]
		if a and a.species ~= Christmas.tree and AnimalStats.income(a) < best then
			best, uid = AnimalStats.income(a), u
		end
	end
	return uid
end

-- The rod in your hand (welded by the server, HeldRodService) is hidden while you carry an animal: on this
-- client only, like the carried animal. It stays in the character, so a cast still finds it (FishingFx.makeRod).
local rodHidden = false
local dimmed: { [Instance]: boolean } = {} -- rod effects switched off by hideRod

local function hideRod(character: Model)
	local rod = character:FindFirstChild("FishingRod")
	for _, d in if rod then rod:GetDescendants() else {} do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
		elseif (d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Light")) and (d :: any).Enabled then
			(d :: any).Enabled = false
			dimmed[d] = true
		end
	end
	rodHidden = true
end

local function showRod()
	if not rodHidden then
		return
	end
	rodHidden = false
	local character = player.Character
	local rod = character and character:FindFirstChild("FishingRod")
	for _, d in if rod then rod:GetDescendants() else {} do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 0
		end
	end
	for d in dimmed do
		(d :: any).Enabled = true
	end
	table.clear(dimmed)
end

-- Both arms forward and a little inward, around the animal. Set in Stepped, after the Animator, so it wins over
-- the walk and tool poses; the Animator writes the joints again as soon as we stop.
local function armPose(character: Model)
	local torso = character:FindFirstChild("Torso") -- R6
	if torso then
		local r, l = torso:FindFirstChild("Right Shoulder"), torso:FindFirstChild("Left Shoulder")
		if r and r:IsA("Motor6D") then
			r.Transform = CFrame.Angles(0, 0, math.rad(75))
		end
		if l and l:IsA("Motor6D") then
			l.Transform = CFrame.Angles(0, 0, math.rad(-75))
		end
		return
	end
	for side, yaw in { Right = 22, Left = -22 } do -- R15
		local arm = character:FindFirstChild(side .. "UpperArm")
		local joint = arm and arm:FindFirstChild(side .. "Shoulder")
		-- newer avatars join the arm with an AnimationConstraint, not a Motor6D; both have Transform
		if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
			(joint :: any).Transform = CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(70), 0, 0)
		end
	end
end

local drop: (string?) -> ()

local function place(replace: boolean?)
	local uid = if held then held.uid else nextUid
	if uid and spot then
		placing = uid
		placeRemote:FireServer(uid, spot.X, spot.Z, if replace then weakest() else nil)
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

-- same place as the PLACE bar, shown only when that bar is hidden
local toggleAquarium = Ui.toggle("AquariumPanel", AquariumPanel.open)
local inMyPlot = false -- standing in your own aquarium (set every frame)
local aquariumHolder = Ui.make("Frame", { -- holder takes the screen scale: a button's UIScale belongs to pop()
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -110),
	Size = UDim2.fromOffset(250, 60),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = screen,
})
local aquariumButton = Ui.button("MY AQUARIUM  [E]", Color3.fromHex("#36C5C5"), toggleAquarium, {
	Size = UDim2.fromScale(1, 1),
	Parent = aquariumHolder,
})
Ui.fit(aquariumHolder)

local hint = Ui.label("🐠 Walk into your aquarium to place it!", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -190),
	Size = UDim2.new(0.9, 0, 0, 40),
	TextColor3 = Ui.colors.accent,
	Visible = false,
	Parent = screen,
})
local slotBag = Ui.leadIcon(hint, "moneybag", true) -- after the next tank slot's price, only on that line
slotBag.Visible = false

-- Touch: buttons go to a 2x2 grid at the bottom center, above the hotbar, clear of My Fish (right) and jump.
-- Mouse/gamepad: one row at the bottom center.
Ui.onInput(function(input)
	local touch = input == "Touch"
	for _, l in bar:GetChildren() do
		if l:IsA("UIGridStyleLayout") then
			l:Destroy()
		end
	end
	if touch then
		Ui.make("UIGridLayout", {
			CellSize = UDim2.fromOffset(220, 76), -- 76 * 0.6 (Ui.fit on phones) = 45px touch target
			CellPadding = UDim2.fromOffset(12, 12),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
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
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = if touch then UDim2.new(0.5, 0, 1, -100) else UDim2.new(0.5, 0, 1, -110)
	bar.Size = if touch then UDim2.fromOffset(452, 164) else UDim2.fromOffset(700, 72)
	aquariumHolder.Size = UDim2.fromOffset(250, if touch then 76 else 60) -- 76 * 0.6 = 45 px touch target
	-- touch: under the goal text, between the menu (left) and coin pill (right)
	hint.Position = if touch then UDim2.new(0.5, 0, 0, 56) else UDim2.new(0.5, 0, 1, -190)
	hint.Size = if touch then UDim2.new(0.45, 0, 0, 40) else UDim2.new(0.9, 0, 0, 40)
	hint.AnchorPoint = if touch then Vector2.new(0.5, 0) else Vector2.new(0.5, 1)
end)

function drop(message: string?)
	if held then
		for _, conn in held.conns do
			conn:Disconnect()
		end
		held.model:Destroy()
		held = nil
		showRod()
		changed:Fire()
	end
	ring.Parent = nil
	spot = nil
	bar.Visible = false
	hint.Visible = false
	if message then
		hint.Text = message
		slotBag.Visible = false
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

-- The ring and the buttons, every frame: while you carry something, or with empty hands when the bag has
-- an animal and the aquarium has a free slot. MARGIN from the edge: the server sees you a moment late.
RunService.RenderStepped:Connect(function()
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	local plot = myPlot()
	local base = plot and plot:FindFirstChild("Base") :: BasePart?
	local isFull = full()
	local ready = held ~= nil or (nextUid ~= nil and not isFull and Ui.openScreen() == nil)
	local isIn = root ~= nil and plot ~= nil and inside(plot, root.Position, MARGIN)
	if held then
		hint.Visible = not isIn
	end
	bar.Visible = ready and isIn
	inMyPlot = isIn
	aquariumHolder.Visible = isIn and not bar.Visible and Ui.openScreen() == nil
	if aquariumHolder.Visible then
		aquariumButton.Text = Ui.prompt("MY AQUARIUM  [E]", "MY AQUARIUM  (Y)", "MY AQUARIUM")
	end
	if not bar.Visible or root == nil or base == nil then
		ring.Parent = nil
		spot = nil
		return
	end
	local p = base.CFrame:PointToObjectSpace(root.Position + root.CFrame.LookVector * REACH)
	local half = base.Size / 2 - Vector3.new(MARGIN, 0, MARGIN)
	local x, z = math.clamp(p.X, -half.X, half.X), math.clamp(p.Z, -half.Z, half.Z)
	spot = Vector3.new(x, 0, z)
	ring.CFrame = base.CFrame * CFrame.new(x, half.Y + 0.15, z) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = Workspace
	local word = if held then "PLACE" else "PLACE BEST"
	placeButton.Text = Ui.prompt(`🐟 {word}  [E]`, `🐟 {word}  (Y)`, `🐟 {word}`)
	placeButton.Visible = not isFull
	local worst = weakest()
	local animals = if State.data then State.data.animals else {}
	local mine, theirs = animals[if held then held.uid else ""], animals[worst or ""]
	local better = mine ~= nil
		and theirs ~= nil
		and (mine.species == Christmas.tree or AnimalStats.income(mine) > AnimalStats.income(theirs))
	swapButton.Visible = isFull and better -- never trade for a weaker fish
	slotButton.Visible = held ~= nil and isFull
	keepButton.Visible = held ~= nil
end)

local HoldFish = { changed = changed.Event }

function HoldFish.uid(): string?
	return if held then held.uid else nil
end

-- Put the carried animal back in the bag.
function HoldFish.keep()
	drop()
end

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
		drop() -- the fade yields: a hotbar key in that time may have started another carry
	end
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
	-- longest side 3 studs at Normal size, 5.5 at Huge, 9 at Gigantic: a big catch must look big in your arms
	local long = math.clamp(3 * AnimalStats.size[a.size].scale ^ 1.5, 1.8, 9)
	model:ScaleTo(model:GetScale() * long / math.max(extents.X, extents.Y, extents.Z, 0.1))
	local size = model:GetExtentsSize()
	local box = model:GetPivot():ToObjectSpace((model:GetBoundingBox())) -- the pivot is not always the middle
	local turn = if size.Z > size.X then math.rad(90) else 0 -- long side across the chest
	local depth = math.min(size.X, size.Z)
	local lift = math.max(0.4, size.Y / 2 - 1.6) -- a tall one is held higher, off the ground
	hint.Text = `🐠 Walk into your aquarium to place your {AnimalStats.name(a)}!`
	slotBag.Visible = false

	-- While a cast runs (FishingFx's "Fishing" folder) the rod is back and the arms are free.
	local function carrying(): Model?
		local c = player.Character
		return if c and c:FindFirstChild("Fishing") == nil then c else nil
	end
	local pose = RunService.Stepped:Connect(function()
		local c = carrying()
		if c then
			armPose(c)
		end
	end)
	-- Heartbeat: after physics, so the animal does not trail a frame behind the chest
	local follow = RunService.Heartbeat:Connect(function()
		local c = player.Character
		local chest = c and (c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso") or c.PrimaryPart) :: BasePart?
		if c == nil or chest == nil then
			return
		end
		if carrying() then
			hideRod(c) -- every frame: the server may weld a new rod, and the camera script resets the modifier
		else
			showRod()
		end
		local bob = math.sin(os.clock() * 3) * 0.06
		local middle = chest.CFrame * CFrame.new(0, lift + bob, -(0.6 + depth / 2)) * CFrame.Angles(0, turn, 0)
		model:PivotTo(middle * box:Inverse())
	end)
	held = { uid = uid, model = model, conns = { pose, follow } }
	changed:Fire()
end

-- After a catch (CastGame, SeaItem): go home carrying it, unless it was sold on the hatch (stay where you are).
function HoldFish.start(result: any)
	if result.sold or result.autoSold then -- autoSold: bag full, the server sold it at the catch
		return
	end
	HoldFish.hold(result.uid, true)
end

-- placed (server put it in the aquarium) or gone: stop carrying it
State.Changed:Connect(function(data)
	nextUid = AnimalStats.bag(data)[1]
	if placing and held == nil and table.find(data.pens, placing) then
		Sfx.play("splash", 1.2)
	end
	if placing and table.find(data.pens, placing) then
		placing = nil
	end
	if held and (table.find(data.pens, held.uid) or data.animals[held.uid] == nil) then
		if data.animals[held.uid] then -- placed; a sold one (My Fish, sell stand) just leaves your hands
			Sfx.play("splash", 1.2)
		end
		drop()
	end
	if held and full() then
		hint.Text = `Aquarium full ({#data.pens}/{AnimalStats.penCap(data)}). Next slot: {NumberFormat.short(
			AnimalStats.upgradeCost("pens", data.upgrades.pens) or 0
		)}`
		slotBag.Visible = true
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not (input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonY) then
		return
	end
	if bar.Visible then
		place(full())
	elseif inMyPlot and (Ui.openScreen() == nil or (Ui.openScreen() :: ScreenGui).Name == "AquariumPanel") then
		toggleAquarium() -- nothing to place: E opens My Aquarium (again to close)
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
			Sfx.ambience(if root and plot and inside(plot, root.Position, 0) then "aquarium" else nil)
		end
	end
end)

return HoldFish
