--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local RodPanel = require(script.Parent.RodPanel)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyUpgrade") :: RemoteEvent

local ROWS = {
	{ id = "reel", name = "Fast Reel", desc = "Hook sinks 10% faster" },
	{ id = "income", name = "Aquarium Ads", desc = "+10% income from every fish in your tank" },
}

local screen = Ui.screen("UpgradePanel", 5)
local openContent: Frame? = nil

local lastSig = ""
local rodsButton: TextButton? = nil

-- rod name plus current reach (reach grows every second at the pond, so this updates in place)
local function rodsText(data: any): string
	return `🎣 Rods: {AnimalStats.rod(data).name}  •  🎯 {NumberFormat.short(AnimalStats.maxDepth(data))}m reach  >`
end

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
	-- rods have their own shop; this stall links to it
	rodsButton = Ui.button(rodsText(data), Ui.colors.orange, RodPanel.open, {
		Size = UDim2.new(1, -10, 0, 52),
		LayoutOrder = 0,
		Parent = list,
	})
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
		Ui.label(row.desc, {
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
				elseif cost and Ui.pressed() then
					Ui.deny(Ui.pressed() :: GuiObject)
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

State.Changed:Connect(function(data)
	render(false)
	if openContent and rodsButton then
		rodsButton.Text = rodsText(data)
	end
end)

return UpgradePanel
