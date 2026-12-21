--!strict
-- Ocean regions and their odds at your luck, using the same Genetics code the server rolls with.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Genetics = require(ReplicatedStorage.Shared.Util.Genetics)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local RegionPicker = require(script.Parent.RegionPicker)

local screen = Ui.screen("EggPanel", 5)
local openContent: Frame? = nil
local selected: string? = nil
local lastSig = ""
local scrollY: number? = nil -- kept across redraws; nil = scroll to the selected region (16 rows overflow a phone)

local EggPanel = {}

local function render(force: boolean?)
	local content = openContent
	local data = State.data
	if content == nil or data == nil then
		return
	end
	local parts =
		{ tostring(selected), tostring(data.stats.hatches), tostring(data.settings.region), tostring(data.reach) }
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
	local selIndex = table.find(AnimalStats.eggs, AnimalStats.egg[selected :: string]) or 1
	local want = Vector2.new(0, scrollY or math.max(0, (selIndex - 1) * 72 - 72))
	-- set again once AutomaticCanvasSize has grown, or the position stays clamped to 0
	list:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(function()
		list.CanvasPosition = want
	end)
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		scrollY = list.CanvasPosition.Y
	end)

	local fishing = AnimalStats.fishingRegion(data).id
	-- phones: the left column is ~250 px, so the button shrinks to its icon and the text may go to 11 px
	local small = Ui.small()
	local textW = if small then -132 else -184
	local function fit(l: TextLabel, min: number): TextLabel
		if small then
			(l:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = min
		end
		return l
	end
	for i, egg in AnimalStats.eggs do
		local row = Ui.make("TextButton", {
			Text = "",
			AutoButtonColor = true,
			BackgroundColor3 = if egg.id == selected
				then Ui.colors.panelLight:Lerp(Color3.new(1, 1, 1), 0.12)
				else Ui.colors.panelLight,
			Size = UDim2.new(1, -10, 0, 64),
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
		fit(
			Ui.label(`{egg.name}  {RegionPicker.badge(data, egg)}`, {
				Position = UDim2.fromOffset(54, 6),
				Size = UDim2.new(1, textW, 0, 26),
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = row,
			}),
			11
		)
		fit(
			Ui.label(
				if egg.minDepth == 0
					then "open from the start"
					elseif egg.minDepth > AnimalStats.maxDepth(data) then `🔒 needs {NumberFormat.meters(
						egg.minDepth
					)} reach`
					else `from {NumberFormat.meters(egg.minDepth)} down`,
				{
					Position = UDim2.fromOffset(54, 32),
					Size = UDim2.new(1, textW, 0, 20),
					TextXAlignment = Enum.TextXAlignment.Left,
					TextColor3 = Ui.colors.muted,
					Parent = row,
				}
			),
			10
		)
		if unlocked then
			local here = egg.id == fishing
			Ui.button(
				if small then (if here then "✓" else "🎣") elseif here then "✓ Fishing" else "🎣 Fish here",
				if here then Ui.colors.good else Ui.colors.blue,
				function()
					if not here then
						RegionPicker.set(egg.id)
					end
				end,
				{
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -8, 0, 8),
					Size = UDim2.fromOffset(if small then 64 else 120, 48),
					Parent = row,
				}
			)
		end
	end

	-- odds in the selected region
	local egg = AnimalStats.egg[selected :: string]
	-- your luck there today without boosts: rod x collection luck
	local luck = AnimalStats.castLuck(data, egg.minDepth) * AnimalStats.collectionLuck(data)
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
			`{if known or t ~= "Secret" then AnimalStats.speciesName(id) else "???"} ({t})  1 in {NumberFormat.odds(
				1 / chance
			)}`,
			if known then Color3.fromHex(AnimalStats.rarity[t].color) else Ui.colors.muted
		)
	end
	local tags = {}
	for _, g in AnimalStats.grades do -- weights sum to 100
		table.insert(tags, `{g.id} {g.weight}%`)
	end
	for i = #AnimalStats.shines - 1, 1, -1 do -- rarest is first, Normal last
		local variant = AnimalStats.shines[i]
		table.insert(tags, `{variant.name} 1 in {NumberFormat.odds(variant.oneIn)}`)
	end
	for i = 1, #tags, 3 do
		row(table.concat(tags, ", ", i, math.min(i + 2, #tags)), Ui.colors.accent)
	end

	local pity = {}
	for _, rule in Economy.pity do
		table.insert(
			pity,
			`{if rule.minOrder == 4 then "Epic+" else "Legendary+"} in {rule.after - (data.pity[rule.id] or 0)}`
		)
	end
	fit(
		Ui.label(`Guaranteed: {table.concat(pity, ", ")} catches`, {
			Position = UDim2.new(0, 0, 1, -24),
			Size = UDim2.new(1, 0, 0, 20),
			TextColor3 = Ui.colors.muted,
			Parent = right,
		}),
		10
	)
end

function EggPanel.open()
	local _, content = Ui.panel(screen, "🎲 REGIONS & ODDS", function()
		openContent = nil
	end, Ui.colors.purple)
	openContent, scrollY = content, nil
	render(true)
end

State.Changed:Connect(function()
	render(false)
end)

return EggPanel
