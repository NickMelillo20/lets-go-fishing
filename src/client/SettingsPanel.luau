--!strict
-- Settings: music (with ambience) and effects volume, reduced motion, screen shake, fast reveal. Saved on the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local ShopPanel = require(script.Parent.ShopPanel)

local fastReveal = Progress.shopItem.fastReveal

local setSetting = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SetSetting") :: RemoteEvent

local screen = Ui.screen("SettingsPanel", 5)
local openContent: Frame? = nil

local STEPS = { 0, 0.25, 0.5, 0.75, 1 }

local lastSig = ""

local function render(force: boolean?)
	local content = openContent
	local data = State.data
	if content == nil or data == nil then
		return
	end
	local st = data.settings
	-- rebuild only when a shown setting changes, not on every data sync (it dropped clicks)
	local sig =
		`{st.sfx}|{st.music}|{st.screenShake}|{st.reducedMotion}|{st.skipHatch}|{Players.LocalPlayer:GetAttribute(
			"FastReveal"
		)}`
	if not force and (sig == lastSig or Ui.scrolling(content, render)) then
		return
	end
	lastSig = sig
	content:ClearAllChildren()
	local list = Ui.list(content, 10)
	local order = 0

	local function volume(key: string, title: string)
		order += 1
		local row = Ui.make("Frame", {
			BackgroundColor3 = Ui.colors.panelLight,
			Size = UDim2.new(1, -10, 0, 64),
			LayoutOrder = order,
			Parent = list,
		}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 3) })
		Ui.label(title, {
			Position = UDim2.fromOffset(12, 0),
			Size = UDim2.new(0.38, 0, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})
		for i, v in STEPS do
			local on = math.abs((data.settings[key] or 0) - v) < 0.01
			Ui.button(`{math.floor(v * 100)}%`, if on then Ui.colors.good else Ui.colors.panel, function()
				setSetting:FireServer(key, v)
			end, {
				Position = UDim2.new(0.4 + (i - 1) * 0.118, 0, 0.5, -22),
				Size = UDim2.new(0.11, 0, 0, 44),
				Parent = row,
			})
		end
	end

	local function toggle(key: string, title: string)
		order += 1
		local on = data.settings[key] == true
		Ui.button(
			`{title}: {if on then "ON" else "OFF"}`,
			if on then Ui.colors.good else Ui.colors.panelLight,
			function()
				setSetting:FireServer(key, not on)
			end,
			{ Size = UDim2.new(1, -10, 0, 56), LayoutOrder = order, Parent = list }
		)
	end

	volume("sfx", "🔊 Effects")
	volume("music", "🎵 Music")
	toggle("screenShake", "📳 Screen shake")
	toggle("reducedMotion", "🧘 Reduced motion")
	if Players.LocalPlayer:GetAttribute("FastReveal") then
		toggle("skipHatch", "⏩ Fast reveal")
	else
		-- locked: a player click opens the Shop (passes are its first section); never prompts by itself
		order += 1
		local unlock = Ui.button(`{fastReveal.robux}  🔒 Unlock ⏩ Fast reveal`, Ui.colors.panelLight, function()
			ShopPanel.open()
		end, {
			Size = UDim2.new(1, -10, 0, 56),
			LayoutOrder = order,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = list,
		});
		-- price after the shared Robux mark, laid out like the coin on the Upgrades buy buttons
		(unlock:FindFirstChildOfClass("UIPadding") :: UIPadding).PaddingLeft = UDim.new(0, 46)
		local mark = Ui.icon("robux", 30)
		mark.AnchorPoint = Vector2.new(0, 0.5)
		mark.Position = UDim2.new(0, -38, 0.5, 0) -- UIPadding moves children too: back into the 46 px gap
		mark.ZIndex = unlock.ZIndex + 1
		mark.Parent = unlock
	end
end

local SettingsPanel = {}

function SettingsPanel.open()
	local _, content = Ui.panel(screen, "⚙️ SETTINGS", function()
		openContent = nil
	end, Color3.fromHex("#7A8299"))
	openContent = content
	render(true)
end

State.Changed:Connect(function()
	render(false)
end)
Players.LocalPlayer:GetAttributeChangedSignal("FastReveal"):Connect(function()
	render(false)
end)

return SettingsPanel
