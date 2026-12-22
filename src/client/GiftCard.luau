--!strict
-- The next playtime gift as a card under its top bar button (user 2026-12-22). It shows once when a gift gets ready,
-- with CLAIM on it, and whenever the player opens the Roblox menu, the step before leaving: Roblox tells a game
-- nothing about the Leave button itself. After the menu closes it stays a few seconds more.
-- It never covers a cast, a dive, a hatch or an open panel; only the Roblox menu shows it then too.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local PlaytimePanel = require(script.Parent.PlaytimePanel)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local WIDTH, HEIGHT = 390, 102
local READY_SECONDS = 12 -- how long a gift that just got ready stays on screen
local AFTER_MENU_SECONDS = 8

local GiftCard = {}

local function busy(): boolean
	return player:GetAttribute("Casting") == true
		or playerGui:FindFirstChild("Dive") ~= nil
		or playerGui:FindFirstChild("Reveal") ~= nil
		or (Workspace.CurrentCamera :: Camera).CameraType == Enum.CameraType.Scriptable
		or Ui.openScreen() ~= nil
end

-- button = the top bar gift button the card hangs under
function GiftCard.start(button: GuiObject)
	local screen = Ui.screen("GiftCard", 7) -- over the upgrade pill (6), under the hatch (15) and toasts (20)
	local holder = Ui.make("Frame", {
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = screen,
	})
	local scale = Ui.make("UIScale", { Parent = holder })
	local card = Ui.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Ui.colors.panel,
		Parent = holder,
	}, { Ui.corner(18), Ui.stroke(Ui.colors.good, 4), Ui.shine() })
	Ui.shineSweep(card, 3, 0, 18)
	local art = Ui.icon("gift", 62)
	art.Position = UDim2.fromOffset(44, HEIGHT / 2)
	art.Parent = card
	local title = Ui.label("", {
		Position = UDim2.fromOffset(82, 10),
		Size = UDim2.new(1, -94, 0, 28),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})
	local reward = Ui.label("", {
		Position = UDim2.fromOffset(82, 44),
		Size = UDim2.fromOffset(180, 48), -- three lines: the 1 hour gift
		TextColor3 = Ui.colors.money,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})

	local hideAt = 0
	local shownFor: number? = nil -- the last gift announced as ready
	local current: number? = nil
	local currentReady = false
	local action = Ui.button("CLAIM!", Ui.colors.good, function()
		hideAt = 0
		if current and currentReady then
			PlaytimePanel.claim(current)
		else
			PlaytimePanel.open()
		end
	end, { Position = UDim2.fromOffset(270, 44), Size = UDim2.fromOffset(108, 46), Parent = card })

	local function refresh()
		local i, ready, left = PlaytimePanel.nextGift()
		current, currentReady = i, ready
		local menu = GuiService.MenuIsOpen
		local hidden = busy()
		if menu then
			hideAt = os.clock() + AFTER_MENU_SECONDS
		elseif
			i
			and ready
			and shownFor ~= i
			and not hidden
			-- short screens: the dock buttons and the PLACE bar need the room (the same rule as AffordPopup)
			and not (Ui.small() and player:GetAttribute("OnDock") == true)
		then
			hideAt = os.clock() + READY_SECONDS
		end
		local show = i ~= nil and os.clock() < hideAt and (menu or not hidden)
		if show and i then
			title.Text = if ready then "FREE GIFT READY!" else `FREE GIFT IN {PlaytimePanel.clock(left)}`
			reward.Text = PlaytimePanel.rewardText(i)
			action.Text = if ready then "CLAIM!" else "SEE GIFTS"
			action.BackgroundColor3 = if ready then Ui.colors.good else Ui.colors.purple
			local s = math.max(Ui.scaleFactor(), 0.8) -- CLAIM stays big enough for a thumb
			local x = button.AbsolutePosition.X - screen.AbsolutePosition.X
			holder.Position = UDim2.fromOffset(math.max(6, math.min(x, screen.AbsoluteSize.X - WIDTH * s - 6)), 8)
			if ready then
				shownFor = i
			end
			if not holder.Visible then
				holder.Visible = true
				Sfx.play(if ready then "milestone" else "ui_open")
				scale.Scale = if Ui.calm() then s else s * 0.6
				TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = s }):Play()
			end
		else
			holder.Visible = false
		end
		-- AffordPopup waits while the card is up: both hang from the top of the screen
		player:SetAttribute("GiftCard", if show then true else nil)
	end

	GuiService.MenuOpened:Connect(refresh)
	task.spawn(function()
		while true do
			refresh()
			task.wait(0.25)
		end
	end)
end

return GiftCard
