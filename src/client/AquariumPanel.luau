--!strict
-- Aquarium upgrades, bought at the stand in front of your tank (or the Aquarium menu tile):
-- capacity (+1 slot), water color (+coins) and plants (+luck), as tall cards in a row (UpgradeCard).
-- The server prices and applies every purchase; this panel only shows State.data and fires BuyUpgrade.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Aquarium = require(ReplicatedStorage.Shared.Config.Aquarium)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local UpgradeCard = require(script.Parent.UpgradeCard)

local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyUpgrade") :: RemoteEvent

local IDS = { "pens", "water", "plants" }

local screen = Ui.screen("AquariumPanel", 5)
local openContent: Frame? = nil
local lastSig = ""
local seenLevels: { [string]: number } = {} -- levels at the last render: a rise = purchase landed

local function pct(f: number): string
	return string.format("%g", math.floor(f * 1000 + 0.5) / 10)
end

-- (icon, card color, title, now, next, next color) for one card
local function describe(id: string, data: any): (string, Color3, string, string, string?, Color3?)
	local level = data.upgrades[id]
	if id == "pens" then
		local cap = AnimalStats.penCap(data)
		return "capacity", Ui.colors.blue, "Capacity", `{#data.pens}/{cap} fish slots`, `{cap + 1} slots`, nil
	elseif id == "water" then
		local now, nxt = Aquarium.water[level + 1], Aquarium.water[level + 2]
		return "water",
			Color3.fromHex(now.color),
			`Water: {now.name}`,
			`+{pct(now.coins)}% coins`,
			nxt and `{nxt.name} (+{pct(nxt.coins)}% coins)`,
			nxt and Color3.fromHex(nxt.color)
	end
	local now, nxt = Aquarium.plants[level + 1], Aquarium.plants[level + 2]
	local function gains(p: any): string
		return if Ui.small() -- a phone card has ~17 letters per line
			then `🍀+{pct(p.luck)}% 🎯+{pct(p.reach)}%`
			else `+{pct(p.luck)}% luck, +{pct(p.reach)}% Reach`
	end
	return "plants",
		Ui.colors.good,
		`Plants: {now.name}`,
		gains(now),
		nxt and (if Ui.small() then `{nxt.name} {gains(nxt)}` else `{nxt.name} ({gains(nxt)})`),
		nil
end

-- Purchase landed: row pops, white flash, sparkles burst from the button, rising chime.
local function celebrate(row: Frame, button: GuiButton, level: number)
	local calm = State.data and State.data.settings.reducedMotion
	Sfx.play("upgrade", math.min(1.25, 1 + level * 0.02))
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
	local parts = { tostring(#data.pens) }
	for _, id in IDS do
		local cost = AnimalStats.upgradeCost(id, data.upgrades[id])
		table.insert(parts, `{data.upgrades[id]}{cost ~= nil and data.coins >= cost}`)
	end
	local sig = table.concat(parts, "|")
	if not force and (sig == lastSig or Ui.scrolling(content, render)) then
		return
	end
	lastSig = sig
	local cards = UpgradeCard.row(content)
	for i, id in IDS do
		local level = data.upgrades[id]
		local cost = AnimalStats.upgradeCost(id, level)
		local icon, color, title, nowText, nextText, nextColor = describe(id, data)
		local card, button = UpgradeCard.make(cards, {
			order = i,
			color = color,
			icon = icon,
			title = title,
			level = `Lv {level + 1}`,
			lines = {
				{ text = nowText },
				if cost and nextText
					-- phone cards fit two lines of ~17 letters: a long one drops the "Next: " (its color still says it)
					then {
						text = if Ui.small() and #nextText > 20 then nextText else `Next: {nextText}`,
						color = nextColor or Ui.colors.muted,
					}
					else { text = "Top tier reached!", color = Ui.colors.accent },
			},
			price = cost and NumberFormat.short(cost),
			priceIcon = "moneybag",
			affordable = cost ~= nil and data.coins >= cost,
			onBuy = function()
				buyRemote:FireServer(id)
			end,
		})
		if not force and seenLevels[id] and level > seenLevels[id] then
			celebrate(card, button, level)
		end
		seenLevels[id] = level
	end
end

local AquariumPanel = {}

function AquariumPanel.open()
	local frame, content = Ui.panel(screen, "MY AQUARIUM", function()
		openContent = nil
	end, Color3.fromHex("#36C5C5"))
	-- the fish-bowl art in front of the title (Ui.panel takes text only)
	local header = frame:FindFirstChild("Header")
	local title = header and header:FindFirstChildWhichIsA("TextLabel")
	if header and title then
		local icon = Ui.icon("aquarium", 44)
		icon.Position = UDim2.fromOffset(36, 30)
		icon.ZIndex = 2
		icon.Parent = header
		title.Position = UDim2.fromOffset(66, 8)
		title.Size = UDim2.new(1, -138, 0, 44)
	end
	UpgradeCard.widen(frame)
	openContent = content
	render(true)
end

State.Changed:Connect(function()
	render(false)
end)

return AquariumPanel
