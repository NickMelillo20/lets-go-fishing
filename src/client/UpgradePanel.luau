--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local UpgradeCard = require(script.Parent.UpgradeCard)

local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyUpgrade") :: RemoteEvent

local U = Economy.upgrades
local function pct(x: number): string
	return tostring(math.round(x * 100))
end
-- per-level numbers come from Config/Economy, so a rebalance updates the text (reel.perLevel is the swim gap multiplier)
local function nowNext(id: string, level: number): string
	if id == "train" then
		local now, nxt = Economy.pond[level + 1], Economy.pond[level + 2]
		return if nxt
			then `Reach/s  {NumberFormat.short(now.reach)}  ->  {NumberFormat.short(nxt.reach)}`
			else `Reach/s  {NumberFormat.short(now.reach)} (best)`
	elseif id == "income" then
		local totals = U.income.totals
		return if level < U.income.maxLevel
			then `Income  +{pct(totals[level] or 0)}%  ->  +{pct(totals[level + 1])}%`
			else `Income  +{pct(totals[level] or 0)}% (best)`
	end
	if id == "polish" then
		local shiny, prismatic = AnimalStats.shinyPolish, AnimalStats.prismaticPolish
		local function x(n: number): string -- 1.7000000000000002 -> 1.7, one decimal from 10 up
			return `x{if n < 10 then math.round(n * 100) / 100 else math.round(n * 10) / 10}`
		end
		local now = `Shiny {x(shiny(level))}, Prismatic {x(shiny(level) * prismatic(level))}`
		return if level < U.polish.maxLevel
			then `{now}  ->  {x(shiny(level + 1))}, {x(shiny(level + 1) * prismatic(level + 1))}`
			else `{now} (best)`
	end
	return `Level {level}`
end
-- `short`: the same line for a landscape phone, where a card has ~100 px for it (two lines of ~17 letters)
local ROWS = {
	{
		id = "reel",
		name = "Fishing Hook",
		icon = "rods",
		color = Ui.colors.blue,
		desc = `Fish swim by {pct(1 - U.reel.perLevel)}% more often, +{pct(U.reel.reach)}% Reach`,
		short = `More fish, +{pct(U.reel.reach)}% Reach`,
	},
	{
		id = "train",
		name = "Pond Training",
		icon = "pond",
		color = Ui.colors.orange,
		desc = "Bigger pond, more Reach per second",
		short = "More Reach per second",
	},
	{
		id = "income",
		name = "Aquarium Ads",
		icon = "moneybag",
		color = Ui.colors.purple,
		desc = "More income from every fish in your tank",
		short = "More income per fish",
	},
	{
		id = "polish",
		name = "Shiny Polish",
		icon = "polish",
		color = Color3.fromHex("#FF5CB8"),
		desc = "More Shiny and Prismatic fish from every egg",
		short = "More Shiny and Prismatic fish",
	},
}

local screen = Ui.screen("UpgradePanel", 5)
local openContent: Frame? = nil

local lastSig = ""

local function render(force: boolean?)
	local content = openContent
	local data = State.data
	if content == nil or data == nil then
		return
	end
	local parts = {}
	for _, row in ROWS do
		local cost = AnimalStats.upgradeCost(row.id, data.upgrades[row.id])
		table.insert(parts, `{data.upgrades[row.id]}{cost ~= nil and data.coins >= cost}`)
	end
	local sig = table.concat(parts, "|")
	if not force and (sig == lastSig or Ui.scrolling(content, render)) then
		return
	end
	lastSig = sig
	local cards = UpgradeCard.row(content)
	local small = Ui.small()
	for i, row in ROWS do
		local level = data.upgrades[row.id]
		local now = nowNext(row.id, level)
		if small then -- one ~100 px line: single spaces, and no "Income" (the line under it says it)
			now = (now:gsub("  ", " "):gsub("^Income ", ""))
		end
		local maxLevel = U[row.id].maxLevel
		local cost = AnimalStats.upgradeCost(row.id, level)
		UpgradeCard.make(cards, {
			order = i,
			color = row.color,
			icon = row.icon,
			title = row.name,
			level = `Lv {level}/{maxLevel}`,
			progress = level / maxLevel,
			lines = { { text = now }, { text = if small then row.short else row.desc, color = Ui.colors.muted } },
			price = cost and NumberFormat.short(cost),
			priceIcon = "coin",
			affordable = cost ~= nil and data.coins >= cost,
			onBuy = function()
				buyRemote:FireServer(row.id)
				Sfx.play("upgrade")
			end,
		})
	end
end

local UpgradePanel = {}

function UpgradePanel.open()
	local frame, content = Ui.panel(screen, "Upgrades", function()
		openContent = nil
	end, Ui.colors.good)
	UpgradeCard.widen(frame)
	openContent = content
	render(true)
end

State.Changed:Connect(function()
	render(false)
end)

return UpgradePanel
