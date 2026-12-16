--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyUpgrade") :: RemoteEvent

local ROWS = {
	{ id = "rod", name = "Better Rod", desc = "" }, -- desc filled in describe()
	{ id = "reel", name = "Fast Reel", desc = "Hook sinks 10% faster" },
	{ id = "income", name = "Aquarium Ads", desc = "+10% income from every fish in your tank" },
}

local function describe(row: any, data: any): string
	if row.id == "rod" then
		local nextRod = Economy.rods[data.upgrades.rod + 2]
		if nextRod == nil then
			return `{AnimalStats.rod(data).name} (best rod)`
		end
		return `{nextRod.name}: luck x{nextRod.luck}, +{nextRod.train * Economy.training.perSecond}m/s training`
	end
	return row.desc
end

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
	if not force and sig == lastSig then
		return
	end
	lastSig = sig
	content:ClearAllChildren()
	local list = Ui.list(content, 8)
	for i, row in ROWS do
		local level = data.upgrades[row.id]
		local cost = AnimalStats.upgradeCost(row.id, level)
		local item = Ui.make(
			"Frame",
			{ BackgroundColor3 = Ui.colors.panelLight, Size = UDim2.new(1, -10, 0, 70), LayoutOrder = i, Parent = list },
			{ Ui.corner(10) }
		)
		Ui.label(`{row.name}  (Lv {level})`, {
			Position = UDim2.fromOffset(10, 6),
			Size = UDim2.new(0.62, 0, 0, 30),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = item,
		})
		Ui.label(describe(row, data), {
			Position = UDim2.fromOffset(10, 38),
			Size = UDim2.new(0.62, 0, 0, 22),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.colors.muted,
			Parent = item,
		})
		local affordable = cost ~= nil and data.coins >= cost
		Ui.button(
			if cost then NumberFormat.short(cost) else "MAX",
			if affordable then Ui.colors.good else Ui.colors.panel,
			function()
				if affordable then
					buyRemote:FireServer(row.id)
				end
			end,
			{
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.new(0.32, 0, 0, 50),
				Parent = item,
			}
		)
	end
end

local UpgradePanel = {}

function UpgradePanel.open()
	local _, content = Ui.panel(screen, "Upgrades", function()
		openContent = nil
	end, Ui.colors.good)
	openContent = content
	render(true)
end

State.Changed:Connect(function()
	render(false)
end)

return UpgradePanel
