--!strict
-- A solid sheet over the whole screen that hides a change of scene (dive -> hatch -> home), so the dock never
-- flashes up in between. show() yields until it is solid; hide() fades it out and returns at once.

local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Ui)

local gui = Ui.screen("Cover", 50)
gui.ScreenInsets = Enum.ScreenInsets.None -- edge to edge: top bar and notches too
local sheet = Ui.make("Frame", {
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Size = UDim2.fromScale(1, 1),
	Visible = false,
	Parent = gui,
})
local running: Tween? = nil

local function fade(to: number, seconds: number): Tween
	if running then
		running:Cancel()
	end
	local t = TweenService:Create(sheet, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { BackgroundTransparency = to })
	running = t
	t:Play()
	return t
end

local Cover = { gui = gui }

function Cover.show(color: Color3, seconds: number)
	sheet.BackgroundColor3 = color
	sheet.Visible = true
	fade(0, seconds).Completed:Wait()
end

function Cover.hide(seconds: number)
	fade(1, seconds).Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			sheet.Visible = false
		end
	end)
end

return Cover
