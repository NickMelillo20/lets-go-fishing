--!strict
-- Ocean regions and their odds at your luck (and eggs left in old saves: hatch 1 or a batch). Odds shown for the next egg to hatch (highest luck first),
-- using the same Genetics code the server rolls with.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Genetics = require(ReplicatedStorage.Shared.Util.Genetics)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local RegionPicker = require(script.Parent.RegionPicker)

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
	local parts =
		{ tostring(selected), tostring(data.stats.hatches), tostring(data.settings.region), tostring(data.reach) }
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

	if selected == nil then
		selected = AnimalStats.eggAt(AnimalStats.maxDepth(data)).id -- the deepest region you can reach
	end

	local left = Ui.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.5, 1), Parent = content })
	local right = Ui.make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.53, 0),
		Size = UDim2.fromScale(0.47, 1),
		Parent = content,
	})
	local list = Ui.list(left, 8)

	local fishing = RegionPicker.current(data).id
	for i, egg in AnimalStats.eggs do
		local s = sum[egg.id]
		local count = if s then s.count else 0
		local row = Ui.make("TextButton", {
			Text = "",
			AutoButtonColor = true,
			BackgroundColor3 = if egg.id == selected
				then Ui.colors.panelLight:Lerp(Color3.new(1, 1, 1), 0.12)
				else Ui.colors.panelLight,
			Size = UDim2.new(1, -10, 0, 96),
			LayoutOrder = i,
			Parent = list,
		}, { Ui.corner(10) })
		row.Activated:Connect(function()
			selected = egg.id
			render(true)
		end)
		Ui.make("Frame", {
			Position = UDim2.fromOffset(10, 10),
			Size = UDim2.fromOffset(34, 44),
			BackgroundColor3 = Color3.fromHex(egg.color),
			Parent = row,
		}, { Ui.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Ui.stroke(Color3.new(0, 0, 0), 2) })
		local unlocked = table.find(AnimalStats.unlockedRegions(data), egg.id) ~= nil
		Ui.label(`{egg.name}{if count > 0 then ` x{count}` else ""}  {RegionPicker.badge(data, egg)}`, {
			Position = UDim2.fromOffset(54, 6),
			Size = UDim2.new(1, -184, 0, 26),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})
		Ui.label(
			if s
				then `best luck x{string.format("%.2f", s.bestLuck)}`
				elseif egg.minDepth == 0 then "any cast"
				elseif
					egg.minDepth > AnimalStats.maxDepth(data)
				then `🔒 needs {NumberFormat.short(egg.minDepth)} m reach`
				else `cast below {NumberFormat.short(egg.minDepth)} m`,
			{
				Position = UDim2.fromOffset(54, 32),
				Size = UDim2.new(1, -184, 0, 20),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = Ui.colors.muted,
				Parent = row,
			}
		)
		if unlocked then
			local here = egg.id == fishing
			Ui.button(
				if here then "✓ Fishing" else "🎣 Fish here",
				if here then Ui.colors.good else Ui.colors.blue,
				function()
					if not here then
						RegionPicker.set(egg.id)
					end
				end,
				{
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -8, 0, 8),
					Size = UDim2.fromOffset(120, 48),
					Parent = row,
				}
			)
		end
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
	local egg = AnimalStats.egg[selected :: string]
	-- your luck there today without timing or boosts: rod/reel x collection luck (eggs keep their own)
	local luck = if sum[egg.id]
		then sum[egg.id].bestLuck
		else AnimalStats.castLuck(data, egg.minDepth) * AnimalStats.collectionLuck(data)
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
	-- each animal = its rarity's chance x its share among that rarity's animals here
	local tierChance = {}
	for _, c in Genetics.chances(Genetics.rarityEntries(Rarities, egg.rarityWeights, luck, minOrder)) do
		tierChance[c.id] = c.chance
	end
	local tierWeight = {}
	for id, w in egg.species do
		local t = AnimalStats.speciesRarity[id]
		tierWeight[t] = (tierWeight[t] or 0) + w
	end
	local ids = {}
	for id in egg.species do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		return AnimalStats.rarity[AnimalStats.speciesRarity[a]].order
			< AnimalStats.rarity[AnimalStats.speciesRarity[b]].order
	end)
	for _, id in ids do
		local t = AnimalStats.speciesRarity[id]
		local chance = (tierChance[t] or 0) * egg.species[id] / tierWeight[t]
		if chance <= 0 then
			continue
		end
		local known = data.discovered[`{id}:None`]
		row(
			`{if known or t ~= "Secret" then AnimalStats.speciesName(id) else "???"} ({t})  1 in {oneIn(1 / chance)}`,
			if known then Color3.fromHex(AnimalStats.rarity[t].color) else Ui.colors.muted
		)
	end
	row("Variants: Shiny 1 in 100, Prismatic 1 in 1,000 (any animal)", Ui.colors.accent)

	local pity = {}
	for _, rule in Economy.pity do
		table.insert(
			pity,
			`{if rule.minOrder == 4 then "Epic+" else "Legendary+"} in {rule.after - (data.pity[rule.id] or 0)}`
		)
	end
	Ui.label(`Guaranteed: {table.concat(pity, ", ")} catches`, {
		Position = UDim2.new(0, 0, 1, -24),
		Size = UDim2.new(1, 0, 0, 20),
		TextColor3 = Ui.colors.muted,
		Parent = right,
	})
end

function EggPanel.open()
	local _, content, close = Ui.panel(screen, "🎲 REGIONS & ODDS", function()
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
