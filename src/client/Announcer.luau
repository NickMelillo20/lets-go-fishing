--!strict
-- Server-wide catch banner: another player's Epic+ catch slides in at the top in the rarity color with
-- a Visit button. One on screen at a time, 6 s each, queued; held back while you dive or watch a reveal.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)

local MAX_QUEUE = 3 -- older banners drop first, so a long dive does not replay a backlog

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local screen = Ui.screen("Announcer", 14)
local queue: { any } = {}
local visitPlot: RemoteEvent? = nil

-- a dive (underwater ambience), a reveal screen or an open panel is on: the catch banner waits (or leaves),
-- so it never covers a panel header
local function busy(): boolean
	return Sfx.ambienceName() == "underwater" or playerGui:FindFirstChild("Reveal") ~= nil or Ui.openScreen() ~= nil
end

local function show(msg: any)
	local rarity = AnimalStats.rarity[msg.rarity]
	local color = if rarity then Color3.fromHex(rarity.color) else Ui.colors.accent
	local words = {}
	if msg.grade then
		table.insert(words, msg.grade)
	end
	if msg.shine and msg.shine ~= "None" then
		table.insert(words, msg.shine)
	end
	table.insert(words, msg.rarity)
	local species = AnimalStats.species[msg.species]
	table.insert(words, if species then species.name else tostring(msg.species))
	local phrase = table.concat(words, " ")
	local article = if string.find(phrase, "^[AEIOUaeiou]") then "an" else "a"

	local top = 70 * Ui.scaleFactor() -- just under the goal text (ends ~56)
	local banner = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, -140),
		Size = UDim2.fromOffset(620, 92),
		BackgroundColor3 = Ui.colors.panel,
		Parent = screen,
	}, { Ui.corner(20), Ui.stroke(color, 4), Ui.shine() })
	Ui.fit(banner)
	Ui.label(`⭐ {msg.name} caught {article} {phrase}!`, {
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.new(1, -170, 1, -20),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = color,
		Parent = banner,
	})
	local closed = false
	local function hide()
		if closed then
			return
		end
		closed = true
		local t = TweenService:Create(banner, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(0.5, 0, 0, -140),
		})
		t:Play()
		t.Completed:Wait()
		banner:Destroy()
	end
	-- 80 px at the 0.6 phone scale = a 48 px touch target
	Ui.button("Visit", Ui.colors.good, function()
		if visitPlot then
			visitPlot:FireServer(msg.userId)
		end
		task.spawn(hide)
	end, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(140, 80),
		Parent = banner,
	})

	Sfx.play("tick", 1.3)
	if Ui.calm() then
		banner.Position = UDim2.new(0.5, 0, 0, top)
	else
		TweenService:Create(banner, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, 0, 0, top),
		}):Play()
	end
	local t0 = os.clock()
	while not closed and os.clock() - t0 < 6 do
		if busy() then
			break -- a dive started: get out of the way
		end
		task.wait(0.1)
	end
	hide()
end

task.spawn(function()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	visitPlot = remotes:WaitForChild("VisitPlot") :: RemoteEvent
	local announce = remotes:WaitForChild("Announce") :: RemoteEvent
	announce.OnClientEvent:Connect(function(msg)
		if type(msg) ~= "table" or msg.userId == Players.LocalPlayer.UserId then
			return
		end
		table.insert(queue, msg)
		if #queue > MAX_QUEUE then
			table.remove(queue, 1)
		end
	end)
	while true do
		if #queue > 0 and not busy() then
			show(table.remove(queue, 1))
		else
			task.wait(0.2)
		end
	end
end)

return {}
