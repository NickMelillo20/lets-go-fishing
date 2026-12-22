--!strict
-- Pond upgrade sign: shows level + next price, buys on E, and restyles the AFK pond to the region it has
-- reached (level 0 = region 1, level n = region n + 1, up to 16). All client-side from the player's pond level.
-- CONTRACT SWAP: LEVEL_KEY / BUY_ID / Economy.upgrades[BUY_ID] follow function-rabbit's pond contract.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Eggs = require(ReplicatedStorage.Shared.Config.Eggs)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Sfx = require(script.Parent.Sfx)
local State = require(script.Parent.State)

local LEVEL_KEY = "train"
local BUY_ID = "train"
local MAX_LEVEL = #Eggs - 1
local DECOR = MAX_LEVEL -- glow gems on the rim: one more per level

local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyUpgrade") :: RemoteEvent
local SAND = Color3.fromHex("#F1D39A")

local pond: Model? = nil
local gems: { BasePart } = {}
local shownLevel = -1
local sparkle: ParticleEmitter? = nil
local label: TextLabel? = nil
local button: TextButton? = nil

local function level(): number
	local d = State.data
	return if d and d.upgrades then (d.upgrades[LEVEL_KEY] or 0) else 0
end

local function price(lv: number): number?
	local p = (Economy :: any).pond[lv + 2]
	return p and p.price
end

local function refreshSign()
	local lv = level()
	if label == nil or button == nil then
		return
	end
	if lv >= MAX_LEVEL then
		label.Text = Eggs[#Eggs].name
		button.Text = "MAX"
		button.BackgroundColor3 = Color3.fromHex("#8A93A6")
		return
	end
	local p = price(lv)
	label.Text = "> " .. Eggs[lv + 2].name
	button.Text = if p then "$" .. NumberFormat.short(p) else "?"
	-- green when the next level is affordable, red when not (re-run on every State change, so coins too)
	local d = State.data
	local affordable = p ~= nil and d ~= nil and d.coins >= p
	button.BackgroundColor3 = Color3.fromHex(if affordable then "#2FC75A" else "#E5484D")
end

local function restyle(lv: number, animate: boolean)
	local m = pond
	if m == nil then
		return
	end
	local egg = Eggs[math.min(lv + 1, #Eggs)]
	local accent, water = Color3.fromHex(egg.color), Color3.fromHex(egg.water)
	local function set(name: string, props: { [string]: any })
		local p = m:FindFirstChild(name)
		if p then
			TweenService:Create(p, TweenInfo.new(if animate then 0.8 else 0), props):Play()
		end
	end
	set("Ring", { Color = accent })
	set("Water", { Color = water })
	set("Beach", { Color = SAND:Lerp(Color3.fromHex(egg.deep), 0.18) })
	local n = 0
	for _, c in m:GetChildren() do
		if c.Name == "Rock" then
			n += 1
			TweenService:Create(c, TweenInfo.new(if animate then 0.8 else 0), {
				Color = Color3.fromHex(if n % 2 == 1 then "#B9AE9F" else "#A0968A"):Lerp(accent, 0.22),
			}):Play()
		end
	end
	for i, g in gems do
		g.Transparency = if i <= lv then 0 else 1
		g.Color = accent
	end
	if animate and sparkle then
		sparkle.Color = ColorSequence.new(accent)
		sparkle:Emit(40)
	end
end

local function onData()
	local lv = level()
	if lv ~= shownLevel then
		restyle(lv, shownLevel >= 0)
		if shownLevel >= 0 and lv > shownLevel then
			Sfx.play("reach_up")
		end
		shownLevel = if State.data then lv else -1 -- the first save data is not a level up
	end
	refreshSign()
end

local function setupPond(m: Model)
	pond = m
	local center = (m:WaitForChild("SignAnchor") :: BasePart).Position
	local folder = Instance.new("Folder")
	folder.Name = "PondGems"
	folder.Parent = m
	for i = 1, DECOR do
		local a = i / DECOR * math.pi * 2
		local g = Instance.new("Part")
		g.Name = "Gem"
		g.Shape = Enum.PartType.Ball
		g.Size = Vector3.new(1, 1, 1) * 0.9
		g.Material = Enum.Material.Neon
		g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch, g.CastShadow = true, false, false, false, false
		g.Transparency = 1
		g:SetAttribute("Angle", a)
		g.Position = center + Vector3.new(math.cos(a) * 8.2, 1, math.sin(a) * 8.2)
		g.Parent = folder
		table.insert(gems, g)
	end
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Rate = 0
	e.Lifetime = NumberRange.new(0.8, 1.4)
	e.Speed = NumberRange.new(10, 18)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	e.LightEmission = 1
	e.Parent = m:FindFirstChild("Water")
	sparkle = e
	RunService.Heartbeat:Connect(function()
		local t = os.clock()
		for i, g in gems do
			if g.Transparency == 0 then
				g.Position = center
					+ Vector3.new(g.Position.X - center.X, 1 + math.sin(t * 2 + i) * 0.3, g.Position.Z - center.Z)
			end
		end
	end)
	shownLevel = -1
	onData()
end

local function setupSign(m: Instance)
	local board = m:WaitForChild("Board", 10) :: BasePart?
	if board == nil then
		return
	end
	-- In PlayerGui with an Adornee so the button takes clicks and taps. Front face = -Z, toward the pond.
	local gui = Instance.new("SurfaceGui")
	gui.Name = "PondSignGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.Adornee = board
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local function text(props: { [string]: any }): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		for k, v in props do
			(l :: any)[k] = v
		end
		l.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.Color = Color3.fromHex("#14161F")
		stroke.Parent = l
		return l
	end
	text({
		Size = UDim2.fromScale(0.94, 0.22),
		Position = UDim2.fromScale(0.03, 0.08),
		Text = "UPGRADE POND",
		TextColor3 = Color3.new(1, 1, 1),
	})
	label = text({
		Size = UDim2.fromScale(0.94, 0.2),
		Position = UDim2.fromScale(0.03, 0.31),
		TextColor3 = Color3.fromHex("#5CFF7A"),
	})
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromScale(0.74, 0.42) -- bigger tap target: this is a 3D sign, so on phones it is small on screen
	b.Position = UDim2.fromScale(0.13, 0.54)
	b.AutoButtonColor = true
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.BorderSizePixel = 0
	b.Parent = gui
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0.3, 0)
	bc.Parent = b
	local bs = Instance.new("UIStroke")
	bs.Thickness = 3
	bs.Color = Color3.fromHex("#14161F")
	bs.Parent = b
	b.Activated:Connect(function()
		if level() < MAX_LEVEL then
			buyRemote:FireServer(BUY_ID)
		end
	end)
	button = b
	refreshSign()
end

ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if prompt.Name == "PondUpgradePrompt" and who == Players.LocalPlayer and level() < MAX_LEVEL then
		buyRemote:FireServer(BUY_ID)
	end
end)

State.Changed:Connect(onData)
task.spawn(function()
	local m = Workspace:FindFirstChild("TrainingPond", true)
	while m == nil do
		task.wait(1)
		m = Workspace:FindFirstChild("TrainingPond", true)
	end
	setupPond(m :: Model)
end)
task.spawn(function()
	local s = Workspace:FindFirstChild("PondUpgradeSign", true)
	while s == nil do
		task.wait(1)
		s = Workspace:FindFirstChild("PondUpgradeSign", true)
	end
	setupSign(s)
end)

return {}
