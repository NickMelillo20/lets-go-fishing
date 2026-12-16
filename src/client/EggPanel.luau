--!strict
-- Your eggs by type: hatch 1 or a batch. Odds shown for the next egg to hatch (highest luck first),
-- using the same Genetics code the server rolls with.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Genetics = require(ReplicatedStorage.Shared.Util.Genetics)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local hatchRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("HatchRequest") :: RemoteEvent

local screen = Ui.screen("EggPanel", 5)
local openContent: Frame? = nil
local closeFn: (() -> ())? = nil
local selected: string? = nil
local lastSig = ""

local function oneIn(x: number): string
	if x < 10 then
		return string.format("%.1f", x)
	end
	return NumberFormat.short(math.floor(x + 0.5))
end

-- eggId -> { count, bestLuck }
local function summarize(data: any): { [string]: { count: number, bestLuck: number } }
	local out = {}
	for _, e in data.eggs do
		local s = out[e.egg] or { count = 0, bestLuck = 0 }
		s.count += 1
		s.bestLuck = math.max(s.bestLuck, e.luck)
		out[e.egg] = s
	end
	return out
end

local EggPanel = {}

local function render(force: boolean?)
	local content = openContent
	local data = State.data
	if content == nil or data == nil then
		return
	end
	local sum = summarize(data)
	local parts = { tostring(selected), tostring(data.stats.hatches) }
	for _, egg in AnimalStats.eggs do
		local s = sum[egg.id]
		table.insert(parts, if s then `{s.count}:{s.bestLuck}` else "0")
	end
	local sig = table.concat(parts, "|")
	if not force and sig == lastSig then
		return
	end
	lastSig = sig
	content:ClearAllChildren()

	if selected == nil or sum[selected] == nil then
		selected = nil
		for _, egg in AnimalStats.eggs do
			if sum[egg.id] then
				selected = egg.id
			end
		end
	end

	local left = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.5, 1), Parent = content })
	local right = Ui.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.53, 0),
		Size = UDim2.fromScale(0.47, 1),
		Parent = content,
	})
	local list = Ui.list(left, 8)

	for i, egg in AnimalStats.eggs do
		local s = sum[egg.id]
		local count = if s then s.count else 0
		local row = Ui.make("TextButton", {
			Text = "",
			AutoButtonColor = count > 0,
			BackgroundColor3 = if egg.id == selected
				then Ui.colors.panelLight:Lerp(Color3.new(1, 1, 1), 0.12)
				else Ui.colors.panelLight,
			Size = UDim2.new(1, -10, 0, 96),
			LayoutOrder = i,
			Parent = list,
		}, { Ui.corner(10) })
		row.Activated:Connect(function()
			if count > 0 then
				selected = egg.id
				render(true)
			end
		end)
		Ui.make("Frame", {
			Position = UDim2.fromOffset(10, 10),
			Size = UDim2.fromOffset(34, 44),
			BackgroundColor3 = Color3.fromHex(egg.color),
			Parent = row,
		}, { Ui.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Ui.stroke(Color3.new(0, 0, 0), 2) })
		Ui.label(`{egg.name}  x{count}`, {
			Position = UDim2.fromOffset(54, 6),
			Size = UDim2.new(1, -60, 0, 26),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})
		Ui.label(
			if s
				then `best luck x{string.format("%.2f", s.bestLuck)}`
				elseif egg.minDepth == 0 then "any cast"
				else `fish below {egg.minDepth}m`,
			{
				Position = UDim2.fromOffset(54, 32),
				Size = UDim2.new(1, -60, 0, 20),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = Ui.colors.muted,
				Parent = row,
			}
		)
		if count > 0 then
			local batch = math.min(count, Economy.fishing.hatchBatch)
			Ui.button("Hatch 1", Ui.colors.purple, function()
				hatchRemote:FireServer(egg.id, 1)
				if closeFn then
					closeFn()
				end
			end, { Position = UDim2.new(0, 10, 1, -38), Size = UDim2.new(0.45, -10, 0, 32), Parent = row })
			if batch > 1 then
				Ui.button(`Hatch {batch}`, Ui.colors.good, function()
					hatchRemote:FireServer(egg.id, batch)
					if closeFn then
						closeFn()
					end
				end, { Position = UDim2.new(0.5, 0, 1, -38), Size = UDim2.new(0.5, -10, 0, 32), Parent = row })
			end
		end
	end

	-- odds for the next egg of the selected type
	if selected == nil then
		Ui.label(
			"No eggs yet!\nCast from the fishing dock.",
			{ Size = UDim2.new(1, 0, 0, 60), TextColor3 = Ui.colors.muted, Parent = right }
		)
		return
	end
	local egg = AnimalStats.egg[selected]
	local luck = sum[selected].bestLuck
	local minOrder = AnimalStats.hatchMinOrder(data)
	local forced = Genetics.forcedMinOrder(Economy.pity, data.pity)
	if forced and (minOrder == nil or forced > minOrder) then
		minOrder = forced
	end

	Ui.label(`{egg.name} odds (luck x{string.format("%.2f", luck)})`, { Size = UDim2.new(1, 0, 0, 24), Parent = right })
	local odds = Ui.make("Frame", {
		BackgroundColor3 = Ui.colors.panelLight,
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 1, -58),
		Parent = right,
	}, { Ui.corner(10) })
	local oddsList = Ui.list(odds, 2)
	Ui.make(
		"UIPadding",
		{ PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), Parent = odds }
	)
	local n = 0
	local function row(text: string, color: Color3)
		n += 1
		Ui.label(text, {
			Size = UDim2.new(1, -8, 0, 19),
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = n,
			Parent = oddsList,
		})
	end
	for _, c in Genetics.chances(Genetics.mapEntries(egg.species)) do
		row(
			`{AnimalStats.speciesName(c.id)}  {string.format("%.3g", c.chance * 100)}%`,
			if data.index[c.id] then Ui.colors.text else Ui.colors.muted
		)
	end
	for _, c in Genetics.chances(Genetics.rarityEntries(Rarities, egg.rarityWeights, luck, minOrder)) do
		if c.chance <= 0 then
			continue -- tier this egg can't roll
		end
		row(
			`{c.id}  {string.format("%.3g", c.chance * 100)}%  (1 in {oneIn(c.oneIn)})`,
			Color3.fromHex(AnimalStats.rarity[c.id].color)
		)
	end

	local pity = {}
	for _, rule in Economy.pity do
		table.insert(
			pity,
			`{if rule.minOrder == 4 then "Epic+" else "Legendary+"} in {rule.after - (data.pity[rule.id] or 0)}`
		)
	end
	Ui.label(`Guaranteed: {table.concat(pity, ", ")} hatches`, {
		Position = UDim2.new(0, 0, 1, -24),
		Size = UDim2.new(1, 0, 0, 20),
		TextColor3 = Ui.colors.muted,
		Parent = right,
	})
end

function EggPanel.open()
	local _, content, close = Ui.panel(screen, "Eggs", function()
		openContent = nil
		closeFn = nil
	end, Ui.colors.purple)
	openContent = content
	closeFn = close
	render(true)
end

State.Changed:Connect(function()
	render(false)
end)

return EggPanel
