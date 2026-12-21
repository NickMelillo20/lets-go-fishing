--!strict
-- Hotbar: the best animals from your bag, bottom center. Press 1-5 (or tap a slot) to carry one, again to put
-- it back. With empty hands, E in your aquarium places the first one (HoldFish). Hidden on the dock, where
-- CAST sits.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local AnimalPreview = require(script.Parent.AnimalPreview)
local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local HoldFish = require(script.Parent.HoldFish)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local SLOTS = 5
local KEYS = { "One", "Two", "Three", "Four", "Five" }
local player = Players.LocalPlayer

local screen = Ui.screen("Hotbar", 2) -- under panels (5)
local row = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -12),
	Size = UDim2.fromOffset(SLOTS * 86 - 8, 78),
	BackgroundTransparency = 1,
	Parent = screen,
})
Ui.fit(row)

local shown: { string } = {}
local lastSig = ""

local function pick(i: number)
	local uid = shown[i]
	if uid == nil or not row.Visible then
		return
	elseif HoldFish.uid() == uid then
		HoldFish.keep()
	else
		HoldFish.hold(uid, false)
	end
end

local function render()
	local data = State.data
	if data == nil then
		return
	end
	local bag = AnimalStats.bag(data)
	local list = table.move(bag, 1, SLOTS, 1, {})
	local sig = `{table.concat(list, "|")}|{HoldFish.uid()}|{#bag}|{Ui.input}`
	if sig == lastSig then
		return
	end
	lastSig, shown = sig, list
	row:ClearAllChildren()
	Ui.fit(row)
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
		Parent = row,
	})
	for i, uid in shown do
		local a = data.animals[uid]
		local tier = AnimalStats.shine[a.shine or "None"]
		local slot = Ui.button("", Ui.colors.panel, function()
			pick(i)
		end, { LayoutOrder = i, Size = UDim2.fromOffset(78, 78), Parent = row })
		for _, c in slot:GetChildren() do
			if c:IsA("UIPadding") then
				c:Destroy()
			elseif c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
				c.Color = if HoldFish.uid() == uid
					then Color3.new(1, 1, 1)
					else Color3.fromHex(tier.color or AnimalStats.rarity[a.rarity].color)
				c.Thickness = 4
			end
		end
		AnimalPreview(slot, a, { Size = UDim2.fromScale(1, 0.8), ZIndex = 2 })
		local income = Ui.label(`+{NumberFormat.short(AnimalStats.income(a))}/s`, {
			Position = UDim2.fromScale(0.04, 0.72),
			Size = UDim2.fromScale(0.92, 0.26),
			TextColor3 = Ui.colors.money,
			ZIndex = 3,
			Parent = slot,
		});
		-- the phone slot is ~46 px (Ui.fit): the 14 px floor cut the text off
		(income:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 10
		local corner = if i == SLOTS and #bag > SLOTS
			then `+{#bag - SLOTS}`
			elseif Ui.input == "KeyboardAndMouse" then tostring(i)
			else ""
		Ui.label(corner, {
			Position = UDim2.fromScale(0.06, 0.02),
			Size = UDim2.fromScale(0.5, 0.28),
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 3,
			Parent = slot,
		})
	end
end

local function showOrHide()
	row.Visible = not player:GetAttribute("OnDock")
end
player:GetAttributeChangedSignal("OnDock"):Connect(showOrHide)
showOrHide()

State.Changed:Connect(render)
HoldFish.changed:Connect(render)
Ui.onInput(render)
render()

UserInputService.InputBegan:Connect(function(input, processed)
	local i = table.find(KEYS, input.KeyCode.Name)
	if i and not processed and not Ui.openScreen() then
		pick(i)
	end
end)

return {}
