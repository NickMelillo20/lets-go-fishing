--!strict
-- Playtime Gifts: 6 daily gifts unlocked by minutes played today (Economy.playtime). Cards show a
-- countdown, a pulsing CLAIM button, or a faded check. The server owns the seconds and every claim;
-- the client only interpolates the countdown between syncs.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)

local remotes = ReplicatedStorage:WaitForChild("Remotes")

local GOLD = Color3.fromHex("#FFD23F")
local PINK = Color3.fromHex("#FF6FB5")

local screen = Ui.screen("PlaytimePanel", 5)
local openContent: Frame? = nil
local lastSig = ""
local countdowns: { [number]: TextLabel } = {}
local pulses: { UIScale } = {}

-- seconds only change on server ticks: count up locally from the moment the value last changed
local snapSeconds, snapAt = 0, os.clock()

local function today(d: any): any?
	local p = d.playtime
	return if p and p.day == Progress.day(os.time()) then p else nil
end

local function onData(d: any)
	local p = today(d)
	local s = if p then p.seconds else 0
	if s ~= snapSeconds then
		snapSeconds, snapAt = s, os.clock()
	end
end

local function played(): number
	return snapSeconds + (os.clock() - snapAt)
end

local function clock(s: number): string
	s = math.max(0, math.ceil(s))
	return string.format("%d:%02d", s // 60, s % 60)
end

local function span(s: number): string
	return if s >= 3600 then `{s // 3600}h` else `{s // 60} min`
end

local function claimedAt(d: any, i: number): boolean
	local p = today(d)
	return p ~= nil and p.claimed[tostring(i)] == true
end

local PlaytimePanel = {}

-- HUD summary: (claimable now, seconds to the next locked gift or nil, all 6 claimed today)
function PlaytimePanel.status(): (boolean, number?, boolean)
	local d = State.data
	if d == nil or d.playtime == nil or Economy.playtime == nil then
		return false, nil, true
	end
	local ready = #Progress.playtimeClaimable(d) > 0
	local now = played()
	local nextIn: number? = nil
	local allDone = true
	for i, tier in Economy.playtime do
		if not claimedAt(d, i) then
			allDone = false
			if nextIn == nil and tier.at > snapSeconds then
				nextIn = tier.at - now
			end
		end
	end
	return ready, nextIn, allDone
end

local function card(list: Instance, i: number, tier: any, d: any): GuiObject?
	local claimed = claimedAt(d, i)
	local ready = not claimed and table.find(Progress.playtimeClaimable(d), i) ~= nil
	local frame = Ui.make("Frame", {
		Size = UDim2.fromOffset(108, 200),
		BackgroundColor3 = if ready then Color3.fromHex("#2E4A2A") else Ui.colors.panelLight,
		LayoutOrder = i,
		Parent = list,
	}, { Ui.corner(14), Ui.stroke(if ready then Ui.colors.good else Ui.colors.ink, if ready then 4 else 3) })
	Ui.label(if tier.at >= 3600 then `{tier.at // 3600} HOUR` else `{tier.at // 60} MIN`, {
		Position = UDim2.fromOffset(4, 6),
		Size = UDim2.new(1, -8, 0, 28),
		TextColor3 = Ui.colors.accent,
		Parent = frame,
	})
	-- reward: one icon + line per boost kind (luck green, coins gold); the 1 hour gift has all three
	local kinds = {}
	for _, id in Progress.boostIds do
		if tier.boost[id] then
			table.insert(kinds, id)
		end
	end
	for k, id in kinds do
		local isReach = id == "reach" or id == "reach3"
		local icon = Ui.icon(
			if id == "coins" then "coin" elseif isReach then "reach" else id,
			if #kinds > 2 then 32 elseif #kinds > 1 then 40 else 54
		)
		icon.Position = UDim2.new((2 * k - 1) / (2 * #kinds), 0, 0, 68)
		icon.Parent = frame
		Ui.label(`{Progress.boostName(id)} {span(tier.boost[id])}`, {
			Position = UDim2.fromOffset(4, if #kinds > 2 then 94 + (k - 1) * 18 else 100 + (k - 1) * 22),
			Size = UDim2.new(1, -8, 0, if #kinds > 2 then 18 else 20),
			TextColor3 = if id == "luck" then Ui.colors.money elseif isReach then Ui.colors.blue else GOLD,
			Parent = frame,
		})
	end
	local slot = { Position = UDim2.fromOffset(8, 150), Size = UDim2.new(1, -16, 0, 42), Parent = frame }
	if claimed then
		-- faded: dark veil over the card, check on top
		Ui.make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Ui.colors.ink,
			BackgroundTransparency = 0.4,
			ZIndex = 2,
			Parent = frame,
		}, { Ui.corner(14) })
		Ui.label("✅", { Position = slot.Position, Size = slot.Size, ZIndex = 3, Parent = frame })
	elseif ready then
		local b: TextButton
		b = Ui.button("CLAIM!", Ui.colors.good, function()
			local remote = remotes:FindFirstChild("ClaimPlaytime") :: RemoteEvent?
			if remote then
				remote:FireServer(i)
				Sfx.play("pop", 1.25)
				b.Interactable = false -- the server's sync re-renders the card
			end
		end, slot)
		table.insert(pulses, Ui.make("UIScale", { Parent = frame }))
		return b
	else
		local box = Ui.make("Frame", {
			Position = slot.Position,
			Size = slot.Size,
			BackgroundColor3 = Ui.colors.panel,
			Parent = frame,
		}, { Ui.corner(12), Ui.stroke(Ui.colors.ink, 2) })
		countdowns[i] = Ui.label(clock(tier.at - played()), { Size = UDim2.fromScale(1, 1), Parent = box })
	end
	return nil
end

local function render(force: boolean?)
	local content = openContent
	local d = State.data
	if content == nil or d == nil or Economy.playtime == nil then
		return
	end
	local claimable = Progress.playtimeClaimable(d)
	local sig = table.concat(claimable, ",")
	for i in Economy.playtime do
		sig ..= if claimedAt(d, i) then "c" else "-"
	end
	if sig == lastSig and not force then
		return
	end
	lastSig = sig
	content:ClearAllChildren()
	table.clear(countdowns)
	table.clear(pulses)

	Ui.label("resets daily", {
		Size = UDim2.new(1, 0, 0, 22),
		TextColor3 = Ui.colors.muted,
		Parent = content,
	})
	-- one row of 6 cards; scrolls sideways when the panel is narrower than 688 px (phones)
	local row = Ui.make("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 28),
		Size = UDim2.new(1, 0, 1, -28),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 8,
		Parent = content,
	}, {
		Ui.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Ui.make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }),
	})
	local first: GuiObject? = nil
	for i, tier in Economy.playtime do
		local b = card(row, i, tier, d)
		first = first or b
	end
	if first and Ui.input == "Gamepad" then
		GuiService.SelectedObject = first
	end
end

local stepConn: RBXScriptConnection? = nil

function PlaytimePanel.open()
	local _, content = Ui.panel(screen, "🎁 Playtime Gifts", function()
		openContent = nil
		if stepConn then
			stepConn:Disconnect()
			stepConn = nil
		end
	end, PINK)
	openContent = content
	render(true)
	local nextTick = 0
	stepConn = RunService.RenderStepped:Connect(function()
		-- claimable cards pulse gently (not under reduced motion)
		local s = if Ui.calm() then 1 else 1 + 0.03 * math.sin(os.clock() * math.pi * 2)
		for _, p in pulses do
			p.Scale = s
		end
		if os.clock() >= nextTick then
			nextTick = os.clock() + 0.2
			for i, label in countdowns do
				label.Text = clock(Economy.playtime[i].at - played())
			end
		end
	end)
end

State.Changed:Connect(function(d)
	onData(d)
	render(false)
end)
if State.data then
	onData(State.data)
end

return PlaytimePanel
