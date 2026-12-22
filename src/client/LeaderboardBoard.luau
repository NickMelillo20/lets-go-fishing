--!strict
-- Global top-10 boards (SurfaceGuis) on the two signs behind the AFK pond. Each board reads a ReplicatedStorage
-- StringValue (LeaderboardService): JSON array best first, { rank, userId, name, gold, odds?, oddsSpecies? }.
-- Missing or empty -> "Be the first!" rows. The parts face Enum.NormalId[part:GetAttribute("Face")], else Front.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Icons = require(script.Parent.Icons)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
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
	odds: number?,
	oddsSpecies: string?,
}

local headshots: { [number]: string } = {}
type Row = { chip: TextLabel, face: ImageLabel, name: TextLabel, sub: TextLabel, gold: TextLabel }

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

local function buildBoard(board: BasePart, title: string, icon: string, side: Enum.NormalId): { Row }
	local rows: { Row } = {}
	local gui = Instance.new("SurfaceGui")
	gui.Face = side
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

	local art = Icons.make(icon, 64)
	art.Size = UDim2.fromScale(0.11, 0.11)
	art.SizeConstraint = Enum.SizeConstraint.RelativeYY
	art.Position = UDim2.fromScale(0.04, 0.015)
	art.Parent = bg
	label(bg, {
		Size = UDim2.fromScale(0.74, 0.11),
		Position = UDim2.fromScale(0.2, 0.015),
		Text = title,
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
		local sub = label(row, { -- species of the luckiest catch, under the value
			Size = UDim2.fromScale(0.3, 0.32),
			Position = UDim2.fromScale(0.68, 0.64),
			TextXAlignment = Enum.TextXAlignment.Right,
			Text = "",
		})
		local gold = label(row, {
			Size = UDim2.fromScale(0.3, 0.62),
			Position = UDim2.fromScale(0.68, 0.19),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = GOLD,
		})
		rows[i] = { chip = chip, face = face, name = name, sub = sub, gold = gold }
	end
	return rows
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

local function speciesName(id: string?): string
	local sp = if id then (Species :: any)[id] else nil
	return if sp then sp.name else ""
end

-- field: the Entry value shown ("gold" or "odds").
local function applyRows(rows: { Row }, list: { Entry }, field: string)
	for i = 1, ROWS do
		local e, r = list[i], rows[i]
		if e and e.name then
			r.name.Text = e.name
			r.name.TextTransparency = 0
			local v = (e :: any)[field] or 0
			local odds = field == "odds"
			r.gold.Text = if odds then `1 in {NumberFormat.odds(v)}` else NumberFormat.short(v)
			r.gold.Size = UDim2.fromScale(0.3, if odds then 0.5 else 0.62)
			r.gold.Position = UDim2.fromScale(0.68, if odds then 0.08 else 0.19)
			r.sub.Text = if odds then speciesName(e.oddsSpecies) else ""
			r.face.Visible = true
			if e.userId then
				headshot(e.userId, r.face)
			end
		else
			r.name.Text = "Be the first!"
			r.name.TextTransparency = 0.45
			r.gold.Text = ""
			r.sub.Text = ""
			r.face.Visible = false
		end
	end
end

local function decode(sv: Instance?): { Entry }
	if sv and sv:IsA("StringValue") and sv.Value ~= "" then
		local ok, decoded = pcall(HttpService.JSONDecode, HttpService, sv.Value)
		if ok and type(decoded) == "table" then
			return decoded :: any
		end
	end
	return {}
end

local function waitFor(name: string): Instance
	local x = Workspace:FindFirstChild(name, true)
	while x == nil do
		task.wait(1)
		x = Workspace:FindFirstChild(name, true)
	end
	return x
end

-- Calls fn(list) now and whenever the server value changes (it may appear after us).
local function watch(valueName: string, fn: ({ Entry }) -> ())
	local sv = ReplicatedStorage:FindFirstChild(valueName)
	fn(decode(sv))
	if sv == nil then
		sv = ReplicatedStorage:WaitForChild(valueName, 30)
	end
	if sv and sv:IsA("StringValue") then
		sv.Changed:Connect(function()
			fn(decode(sv))
		end)
		fn(decode(sv))
	end
end

local function faceOf(part: Instance): Enum.NormalId
	local attr = part:GetAttribute("Face")
	if type(attr) == "string" then
		local ok, f = pcall(function()
			return (Enum.NormalId :: any)[attr]
		end)
		if ok and typeof(f) == "EnumItem" then
			return f :: any
		end
	end
	return Enum.NormalId.Front
end

-- part, title, icon (Icons name), StringValue, shown field
local BOARDS = {
	{ "BoardTopMoney", "TOP MONEY", "moneybag", "LeaderboardTop", "gold" },
	{ "BoardLuckiest", "LUCKIEST ANIMAL", "luck", "LeaderboardLuckiest", "odds" },
}
for _, b in BOARDS do
	task.spawn(function()
		local part = waitFor(b[1]) :: BasePart
		local rows = buildBoard(part, b[2], b[3], faceOf(part))
		watch(b[4], function(list)
			applyRows(rows, list, b[5])
		end)
	end)
end

return {}
