--!strict
-- Aquarium upgrades, bought at the stand in front of your tank (or the Aquarium menu tile):
-- capacity (+1 slot), water color (+coins) and plants (+luck). Bottom: region-completion bonus.
-- The server prices and applies every purchase; this panel only shows State.data and fires BuyUpgrade.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Aquarium = require(ReplicatedStorage.Shared.Config.Aquarium)
local Eggs = require(ReplicatedStorage.Shared.Config.Eggs)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local EggPanel = require(script.Parent.EggPanel)

local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyUpgrade") :: RemoteEvent

local IDS = { "pens", "water", "plants" }

local screen = Ui.screen("AquariumPanel", 5)
local openContent: Frame? = nil
local lastSig = ""
local seenLevels: { [string]: number } = {} -- levels at the last render: a rise = purchase landed

local function pct(f: number): string
	return string.format("%g", math.floor(f * 1000 + 0.5) / 10)
end

-- (icon, swatch color, title, now, next, next color) for one row
local function describe(id: string, data: any): (string, Color3, string, string, string?, Color3?)
	local level = data.upgrades[id]
	if id == "pens" then
		local cap = AnimalStats.penCap(data)
		return "🐟", Ui.colors.blue, "Capacity", `{#data.pens}/{cap} fish slots`, `{cap + 1} slots`, nil
	elseif id == "water" then
		local now, nxt = Aquarium.water[level + 1], Aquarium.water[level + 2]
		return "💧",
			Color3.fromHex(now.color),
			`Water: {now.name}`,
			`+{pct(now.coins)}% coins`,
			nxt and `{nxt.name} (+{pct(nxt.coins)}% coins)`,
			nxt and Color3.fromHex(nxt.color)
	end
	local now, nxt = Aquarium.plants[level + 1], Aquarium.plants[level + 2]
	return "🌿",
		Ui.colors.good,
		`Plants: {now.name}`,
		`+{pct(now.luck)}% luck`,
		nxt and `{nxt.name} (+{pct(nxt.luck)}% luck)`,
		nil
end

-- Purchase landed: row pops, white flash, sparkles burst from the button, rising chime.
local function celebrate(row: Frame, button: GuiButton, level: number)
	local calm = State.data and State.data.settings.reducedMotion
	Sfx.play("pop", math.min(1.6, 1 + level * 0.06))
	local flash = Ui.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.3,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 5,
		Parent = row,
	}, { Ui.corner(12) })
	TweenService:Create(flash, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	task.delay(0.3, function()
		flash:Destroy()
	end)
	if calm then
		return
	end
	local scale = Ui.make("UIScale", { Scale = 1.08, Parent = row })
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local center = button.Position
	for i = 1, 7 do
		local angle = i / 7 * math.pi * 2
		local spark = Ui.label("✨", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = center,
			Size = UDim2.fromOffset(26, 26),
			ZIndex = 6,
			Parent = row,
		})
		TweenService:Create(spark, TweenInfo.new(0.4, Enum.EasingStyle.Quint), {
			Position = center + UDim2.fromOffset(math.cos(angle) * 60, math.sin(angle) * 40),
			TextTransparency = 1,
		}):Play()
		task.delay(0.4, function()
			spark:Destroy()
		end)
	end
end

local function render(force: boolean?)
	local content = openContent
	local data = State.data
	if content == nil or data == nil then
		return
	end
	local parts = { tostring(#data.pens), pct(AnimalStats.regionBonus(data)) }
	for _, id in IDS do
		local cost = AnimalStats.upgradeCost(id, data.upgrades[id])
		table.insert(parts, `{data.upgrades[id]}{cost ~= nil and data.coins >= cost}`)
	end
	local sig = table.concat(parts, "|")
	if not force and sig == lastSig then
		return
	end
	lastSig = sig
	content:ClearAllChildren()
	local list = Ui.list(content, 8)

	for i, id in IDS do
		local level = data.upgrades[id]
		local cost = AnimalStats.upgradeCost(id, level)
		local icon, swatchColor, title, nowText, nextText, nextColor = describe(id, data)
		local row = Ui.make("Frame", {
			BackgroundColor3 = Ui.colors.panelLight,
			Size = UDim2.new(1, -10, 0, 96),
			LayoutOrder = i,
			Parent = list,
		}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 3) })
		local swatch = Ui.make("Frame", {
			BackgroundColor3 = swatchColor,
			Position = UDim2.fromOffset(10, 12),
			Size = UDim2.fromOffset(72, 72),
			Parent = row,
		}, { Ui.corner(14), Ui.stroke(Ui.colors.ink, 3), Ui.shine() })
		Ui.label(icon, { Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.1, 0.1), Parent = swatch })
		Ui.label(title, {
			Position = UDim2.fromOffset(94, 6),
			Size = UDim2.new(0.68, -94, 0, 30),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})
		Ui.label(nowText, {
			Position = UDim2.fromOffset(94, 40),
			Size = UDim2.new(0.68, -94, 0, 22),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.colors.money,
			Parent = row,
		})
		Ui.label(if cost and nextText then `Next: {nextText}` else "Top tier reached!", {
			Position = UDim2.fromOffset(94, 66),
			Size = UDim2.new(0.68, -94, 0, 22),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = if cost then nextColor or Ui.colors.muted else Ui.colors.accent,
			Parent = row,
		})
		local affordable = cost ~= nil and data.coins >= cost
		local button = Ui.button(
			if cost then `💰 {NumberFormat.short(cost)}` else "MAX",
			if affordable then Ui.colors.good elseif cost then Ui.colors.panel else Ui.colors.accent,
			function()
				if affordable then
					buyRemote:FireServer(id)
				elseif cost and Ui.pressed() then
					Ui.deny(Ui.pressed() :: GuiObject) -- too poor: red shake, low thud
				end
			end,
			{
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.84, -5, 0.5, 0),
				Size = UDim2.new(0.3, 0, 0, 56),
				Parent = row,
			}
		)
		if not force and seenLevels[id] and level > seenLevels[id] then
			celebrate(row, button, level)
		end
		seenLevels[id] = level
	end

	-- region completion: every region found = permanent coin bonus (more with its Secret)
	local done, total = 0, 0
	for _, egg in Eggs do
		total += 1
		done += if AnimalStats.regionStatus(data, egg.id) ~= "none" then 1 else 0
	end
	local summary = Ui.make("Frame", {
		BackgroundColor3 = Ui.colors.panel,
		Size = UDim2.new(1, -10, 0, 62),
		LayoutOrder = 10,
		Parent = list,
	}, { Ui.corner(12), Ui.stroke(Ui.colors.accent, 2) })
	Ui.label(`🏝️ Regions completed: {done}/{total}  =  +{pct(AnimalStats.regionBonus(data))}% coins forever`, {
		Position = UDim2.fromOffset(10, 4),
		Size = UDim2.new(1, -20, 0, 28),
		TextColor3 = Ui.colors.accent,
		Parent = summary,
	})
	Ui.label(
		`Find every fish in a region: +{pct(Aquarium.regionBonus.complete)}%. Its Secret too: +{pct(
			Aquarium.regionBonus.secret
		)}% more.`,
		{
			Position = UDim2.fromOffset(10, 34),
			Size = UDim2.new(1, -20, 0, 22),
			TextColor3 = Ui.colors.muted,
			Parent = summary,
		}
	)
	Ui.button("🎲 Catch odds", Color3.fromHex("#36C5C5"), EggPanel.open, {
		Size = UDim2.new(0.4, 0, 0, 48),
		LayoutOrder = 11,
		Parent = list,
	})
end

local AquariumPanel = {}

function AquariumPanel.open()
	local _, content = Ui.panel(screen, "🐠 MY AQUARIUM", function()
		openContent = nil
	end, Color3.fromHex("#36C5C5"))
	openContent = content
	render(true)
end

State.Changed:Connect(function()
	render(false)
end)

return AquariumPanel
