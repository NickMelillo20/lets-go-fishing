--!strict
-- AFK pond pop-up: a round "2x REACH!" button at a random spot; claiming it doubles Reach for a few seconds.
-- The server opens and closes offers and counts the boost down in the player's PondBoost attribute.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local offerRemote = remotes:WaitForChild("PondBoost") :: RemoteEvent
local claimRemote = remotes:WaitForChild("ClaimPondBoost") :: RemoteEvent

local mult = Economy.training.boost.mult
local rng = Random.new()
local screen = Ui.screen("PondBoost", 3) -- under panels (5) so an open panel covers it
local timerTween: Tween? = nil

local button: TextButton
local function hide()
	button.Visible = false
	if timerTween then
		timerTween:Cancel()
		timerTween = nil
	end
end

local function claim()
	if not button.Visible then
		return
	end
	hide()
	Sfx.play("pop")
	claimRemote:FireServer()
end

button = Ui.button(`{mult}x\nREACH!`, Ui.colors.orange, claim, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Visible = false,
	Parent = screen,
})
local corner = button:FindFirstChildOfClass("UICorner") :: UICorner
corner.CornerRadius = UDim.new(1, 0)
local scale = button:FindFirstChildOfClass("UIScale") :: UIScale -- made by Ui.button

local track = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, 14),
	Size = UDim2.new(1, 0, 0, 10),
	BackgroundColor3 = Ui.colors.ink,
	Parent = button,
}, { Ui.corner(5), Ui.stroke() })
local fill = Ui.make("Frame", {
	BackgroundColor3 = Ui.colors.accent,
	Parent = track,
}, { Ui.corner(5) })

local keyHint = Ui.label("", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 0, -10),
	Size = UDim2.new(1, 0, 0, 24),
	Parent = button,
})
Ui.onInput(function()
	keyHint.Text = Ui.prompt("[E]", "[X]", "")
end)

local activeLabel = Ui.label("", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.22),
	Size = UDim2.new(0.5, 0, 0, 36),
	TextColor3 = Ui.colors.accent,
	Visible = false,
	Parent = screen,
})

-- window = seconds the offer stays open, 0 = the server dropped it
offerRemote.OnClientEvent:Connect(function(window: number)
	hide()
	if window <= 0 then
		return
	end
	local size = math.max(72, 120 * Ui.scaleFactor())
	button.Size = UDim2.fromOffset(size, size)
	button.Position = UDim2.fromScale(rng:NextNumber(0.42, 0.62), rng:NextNumber(0.4, 0.58))
	button.Visible = true
	if Ui.calm() then
		scale.Scale = 1
	else
		scale.Scale = 0.3
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	fill.Size = UDim2.fromScale(1, 1)
	local tween =
		TweenService:Create(fill, TweenInfo.new(window, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) })
	timerTween = tween
	tween.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed then
			hide()
		end
	end)
	tween:Play()
end)

player:GetAttributeChangedSignal("PondBoost"):Connect(function()
	local left = player:GetAttribute("PondBoost") or 0
	activeLabel.Visible = left > 0
	activeLabel.Text = `{mult}x REACH {left}s`
end)

-- same keys as CAST, which only works on the dock
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or Ui.openScreen() then
		return
	end
	if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
		claim()
	end
end)

return {}
