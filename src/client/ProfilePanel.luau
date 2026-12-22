--!strict
-- Profile: your rarest fish in a showcase beside your stats (money, time played, fish caught, index).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local AnimalPreview = require(script.Parent.AnimalPreview)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local screen = Ui.screen("ProfilePanel", 5)
local openContent: Frame? = nil
local values: { [string]: TextLabel } = {}
local shownUid: string? = nil

local STATS = {
	{ id = "money", name = "Total money earned", short = "Earned", icon = "moneybag" },
	{ id = "time", name = "⏰ Time played", short = "⏰ Played" },
	{ id = "caught", name = "🎣 Fish caught", short = "🎣 Caught" },
	{ id = "index", name = "📖 Different fish found", short = "📖 Found" },
}

local function refresh()
	local d = State.data
	if openContent == nil or d == nil then
		return
	end
	local minutes = d.stats.playSeconds // 60
	values.money.Text = NumberFormat.short(math.floor(d.stats.coinsEarned))
	values.time.Text = if minutes >= 60 then `{minutes // 60}h {minutes % 60}m` else `{minutes}m`
	values.caught.Text = NumberFormat.short(d.stats.hatches)
	values.index.Text = `{d.stats.discoveries}/{AnimalStats.indexTotal()}`
end

local function showcase(content: Frame)
	local d = State.data
	local uid = if d then AnimalStats.rarest(d) else nil
	shownUid = uid
	local old = content:FindFirstChild("Showcase")
	if old then
		old:Destroy()
	end
	local a = if d and uid then d.animals[uid] else nil
	local color = if a then Color3.fromHex(AnimalStats.rarity[a.rarity].color) else Ui.colors.muted
	local card = Ui.make("Frame", {
		Name = "Showcase",
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.new(0.46, -6, 1, -6),
		BackgroundColor3 = color:Lerp(Ui.colors.ink, 0.6),
		Parent = content,
	}, { Ui.corner(16), Ui.stroke(color, 4) })
	local function line(text: string, y: number, height: number, textColor: Color3)
		local l = Ui.label(text, {
			Position = UDim2.fromScale(0.04, y),
			Size = UDim2.fromScale(0.92, height),
			TextColor3 = textColor,
			ZIndex = 2,
			Parent = card,
		});
		-- the card is ~140 px tall on a landscape phone: the 14 px floor cut the short lines
		(l:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MinTextSize = 10
	end
	line("⭐ RAREST FISH", 0.03, 0.09, Ui.colors.accent)
	if a == nil then
		line("Catch your first fish!", 0.4, 0.14, Ui.colors.text)
		return
	end
	local big = table.clone(a)
	big.size = "Huge" -- every picture fills its frame; the real size is in the text
	AnimalPreview(card, big, { Position = UDim2.fromScale(0.05, 0.12), Size = UDim2.fromScale(0.9, 0.5) })
	line(table.concat(AnimalStats.tags(a), " "):upper(), 0.62, 0.08, Ui.colors.text)
	line(AnimalStats.name(a), 0.7, 0.11, color)
	line(a.rarity:upper(), 0.81, 0.07, color)
	line(`+{NumberFormat.short(AnimalStats.income(a))}/s`, 0.88, 0.09, Ui.colors.money)
end

local ProfilePanel = {}

function ProfilePanel.open()
	local _, content = Ui.panel(screen, Players.LocalPlayer.DisplayName, function()
		openContent = nil
	end, Ui.colors.purple)
	openContent = content
	local rows = Ui.make("Frame", {
		Position = UDim2.new(0.46, 14, 0, 3),
		Size = UDim2.new(0.54, -17, 1, -6),
		BackgroundTransparency = 1,
		Parent = content,
	})
	for i, stat in STATS do
		local row = Ui.make("Frame", {
			Position = UDim2.fromScale(0, (i - 1) / #STATS),
			Size = UDim2.new(1, 0, 1 / #STATS, -8), -- same height for all rows, so the text sizes match
			BackgroundColor3 = Ui.colors.panelLight,
			Parent = rows,
		}, { Ui.corner(14), Ui.stroke() })
		-- landscape phones (~32 px rows): caption and value on one line, short captions
		local tiny = workspace.CurrentCamera.ViewportSize.Y < 400
		local caption = Ui.label(if tiny then stat.short else stat.name, {
			Position = UDim2.new(0, 12, if tiny then 0.12 else 0.08, 0),
			Size = UDim2.new(if tiny then 0.55 else 1, -12, if tiny then 0.76 else 0.34, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Ui.colors.muted,
			Parent = row,
		})
		if stat.icon then
			Ui.leadIcon(caption, stat.icon)
		end
		values[stat.id] = Ui.label("", {
			Position = if tiny then UDim2.new(0.55, 0, 0.12, 0) else UDim2.new(0, 12, 0.42, 0),
			Size = if tiny then UDim2.new(0.45, -12, 0.76, 0) else UDim2.new(1, -24, 0.5, 0),
			TextXAlignment = if tiny then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
			TextColor3 = if stat.id == "money" then Ui.colors.money else Ui.colors.text,
			Parent = row,
		})
	end
	showcase(content)
	refresh()
end

State.Changed:Connect(function(d)
	refresh()
	if openContent and AnimalStats.rarest(d) ~= shownUid then
		showcase(openContent)
	end
end)

return ProfilePanel
