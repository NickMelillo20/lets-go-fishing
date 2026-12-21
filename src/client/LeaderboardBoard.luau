--!strict
-- Top-10 gold board (part "LeaderboardBoard", +Z face) and the #1 podium ("PodiumAnchor") with that player's
-- best-earning animal. Reads ReplicatedStorage.LeaderboardTop: StringValue, JSON array best first,
-- { rank, userId, name, gold, species?, variant?, income? }. Missing or empty -> "Be the first!" rows.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local AnimalBuilder = require(ReplicatedStorage.Shared.Visual.AnimalBuilder)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Shines = require(ReplicatedStorage.Shared.Config.Shines)
local Species = require(ReplicatedStorage.Shared.Config.Species)

local ROWS = 10
local FONT = Enum.Font.FredokaOne
local GOLD = Color3.fromHex("#FFC83D")
local CHIP = {
	Color3.fromHex("#FFC83D"), -- gold
	Color3.fromHex("#C9D3DE"), -- silver
	Color3.fromHex("#D9894A"), -- bronze
}
local PLAIN = Color3.fromHex("#5A4A86")

type Entry = {
	rank: number?,
	userId: number?,
	name: string?,
	gold: number?,
	species: string?,
	variant: string?,
	income: number?,
}

local headshots: { [number]: string } = {}
local rows: { { chip: TextLabel, face: ImageLabel, name: TextLabel, gold: TextLabel } } = {}
local podium: { model: Model?, key: string, nameLabel: TextLabel?, animalLabel: TextLabel? } = { key = "" }
local anchor: BasePart? = nil

local function label(parent: Instance, props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = FONT
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	for k, v in props do
		(l :: any)[k] = v
	end
	l.Parent = parent
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Color = Color3.fromHex("#1B1530")
	s.Parent = l
	return l
end

local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(r, 0)
	c.Parent = parent
end

local function buildBoard(board: BasePart)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- +Z, toward the shore
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = board

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromHex("#2A2140")
	bg.BorderSizePixel = 0
	bg.Parent = gui
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.fromHex("#3B2D5E"), Color3.fromHex("#1F1736"))
	grad.Parent = bg

	label(bg, {
		Size = UDim2.fromScale(0.9, 0.11),
		Position = UDim2.fromScale(0.05, 0.015),
		Text = "TOP 10 RICHEST",
		TextColor3 = GOLD,
	})

	local list = Instance.new("Frame")
	list.Size = UDim2.fromScale(0.94, 0.84)
	list.Position = UDim2.fromScale(0.03, 0.14)
	list.BackgroundTransparency = 1
	list.Parent = bg
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0.008, 0)
	layout.Parent = list

	for i = 1, ROWS do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0.092, 0)
		row.BackgroundColor3 = if i <= 3 then Color3.fromHex("#4A3A78") else Color3.fromHex("#33284F")
		row.BorderSizePixel = 0
		row.LayoutOrder = i
		row.Parent = list
		corner(row, 0.25)

		local chip = label(row, {
			Size = UDim2.fromScale(0.07, 0.8),
			Position = UDim2.fromScale(0.015, 0.1),
			Text = tostring(i),
			TextColor3 = if i <= 3 then Color3.fromHex("#2A2140") else Color3.new(1, 1, 1),
			BackgroundTransparency = 0,
			BackgroundColor3 = CHIP[i] or PLAIN,
		})
		for _, c in chip:GetChildren() do
			if c:IsA("UIStroke") then
				c.Enabled = false
			end
		end
		corner(chip, 0.5)

		local face = Instance.new("ImageLabel")
		face.Size = UDim2.fromScale(0.07, 0.8)
		face.SizeConstraint = Enum.SizeConstraint.RelativeYY
		face.Position = UDim2.fromScale(0.1, 0.1)
		face.BackgroundColor3 = PLAIN
		face.Image = ""
		face.Parent = row
		corner(face, 0.5)

		local name = label(row, {
			Size = UDim2.fromScale(0.45, 0.62),
			Position = UDim2.fromScale(0.2, 0.19),
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local gold = label(row, {
			Size = UDim2.fromScale(0.3, 0.62),
			Position = UDim2.fromScale(0.68, 0.19),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = GOLD,
		})
		rows[i] = { chip = chip, face = face, name = name, gold = gold }
	end
end

local function headshot(userId: number, img: ImageLabel)
	local cached = headshots[userId]
	if cached then
		img.Image = cached
		return
	end
	task.spawn(function()
		local ok, url = pcall(function()
			return (Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100))
		end)
		if ok and type(url) == "string" then
			headshots[userId] = url
			img.Image = url
		end
	end)
end

local function applyRows(list: { Entry })
	for i = 1, ROWS do
		local e, r = list[i], rows[i]
		if e and e.name then
			r.name.Text = e.name
			r.name.TextTransparency = 0
			r.gold.Text = NumberFormat.short(e.gold or 0)
			r.face.Visible = true
			if e.userId then
				headshot(e.userId, r.face)
			end
		else
			r.name.Text = "Be the first!"
			r.name.TextTransparency = 0.45
			r.gold.Text = ""
			r.face.Visible = false
		end
	end
end

local function clearAnimal()
	if podium.model then
		podium.model:Destroy()
		podium.model = nil
	end
end

local function applyPodium(e: Entry?)
	local a = anchor
	if a == nil then
		return
	end
	local sp = if e and e.species then (Species :: any)[e.species] else nil
	local key = if e and sp then `{e.userId}|{e.species}|{e.variant}` else ""
	if podium.nameLabel then
		podium.nameLabel.Text = if e and e.name then `👑 {e.name}` else "👑 ???"
	end
	if podium.animalLabel then
		podium.animalLabel.Text = if e and sp
			then `{sp.name}  earns {NumberFormat.short(e.income or 0)}/s`
			else "Nobody yet!"
	end
	if key == podium.key then
		return
	end
	podium.key = key
	clearAnimal()
	if key == "" or e == nil then
		return
	end
	local ok, model = pcall(function()
		local m = AnimalBuilder.build(e.species :: string, 1, nil)
		local shine = e.variant
		if shine and shine ~= "Normal" and shine ~= "None" then
			local known = false
			for _, s in Shines do
				known = known or s.id == shine
			end
			if known then
				AnimalBuilder.applyShine(m, shine)
			end
		end
		return m
	end)
	if not ok or model == nil then
		return
	end
	local m = model :: Model
	local size = m:GetExtentsSize()
	m:ScaleTo(m:GetScale() * 4.5 / math.max(size.X, size.Y, size.Z, 0.1))
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		end
	end
	m.Parent = Workspace
	podium.model = m
end

local function buildPodium(a: BasePart)
	anchor = a
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(11, 4)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 5.5, 0)
	gui.MaxDistance = 120
	gui.Adornee = a -- unrotated
	gui.Parent = a
	podium.nameLabel = label(gui, {
		Size = UDim2.fromScale(1, 0.5),
		TextColor3 = GOLD,
		Text = "👑 ???",
	})
	podium.animalLabel = label(gui, {
		Size = UDim2.fromScale(1, 0.4),
		Position = UDim2.fromScale(0, 0.55),
		Text = "Nobody yet!",
	})
	RunService.Heartbeat:Connect(function()
		local m = podium.model
		if m and m.Parent then
			local t = os.clock()
			m:PivotTo(CFrame.new(a.Position + Vector3.new(0, math.sin(t * 2) * 0.35, 0)) * CFrame.Angles(0, t * 0.8, 0))
		end
	end)
end

local function refresh(sv: StringValue?)
	local list: { Entry } = {}
	if sv and sv.Value ~= "" then
		local ok, decoded = pcall(HttpService.JSONDecode, HttpService, sv.Value)
		if ok and type(decoded) == "table" then
			list = decoded :: any
		end
	end
	applyRows(list)
	applyPodium(list[1])
end

local function waitFor(name: string): Instance
	local x = Workspace:FindFirstChild(name, true)
	while x == nil do
		task.wait(1)
		x = Workspace:FindFirstChild(name, true)
	end
	return x
end

task.spawn(function()
	buildBoard(waitFor("LeaderboardBoard") :: BasePart)
	buildPodium(waitFor("PodiumAnchor") :: BasePart)
	local sv = ReplicatedStorage:FindFirstChild("LeaderboardTop")
	refresh(sv :: StringValue?)
	-- the server value may appear after us
	if sv == nil then
		sv = ReplicatedStorage:WaitForChild("LeaderboardTop", 30)
	end
	if sv and sv:IsA("StringValue") then
		sv.Changed:Connect(function()
			refresh(sv)
		end)
		refresh(sv)
	end
end)

return {}
