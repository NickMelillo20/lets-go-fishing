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
local renderedAt = 0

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

-- The gift to show next: (index or nil when all are claimed, ready to claim, seconds left)
function PlaytimePanel.nextGift(): (number?, boolean, number)
	local d = State.data
	if d == nil or d.playtime == nil then
		return nil, false, 0
	end
	local ready = Progress.playtimeClaimable(d)[1]
	if ready then
		return ready, true, 0
	end
	for i, tier in Economy.playtime do
		if not claimedAt(d, i) then
			return i, false, math.max(0, tier.at - played())
		end
	end
	return nil, false, 0
end

PlaytimePanel.clock = clock

-- 0 to 1: how far from the gift before it to the next one
function PlaytimePanel.progress(): number
	local i, ready, left = PlaytimePanel.nextGift()
	if i == nil or ready then
		return 1
	end
	local from = if i > 1 then Economy.playtime[i - 1].at else 0
	return 1 - left / (Economy.playtime[i].at - from)
end

-- "2x Luck 5 min + 500 m Reach"
function PlaytimePanel.rewardText(i: number): string
	local tier = Economy.playtime[i] :: any
	local text = Progress.describeGrants(tier.boost)
	return if tier.reach then `{text} + {tier.reach} m Reach` else text
end

function PlaytimePanel.claim(i: number)
	local remote = remotes:FindFirstChild("ClaimPlaytime") :: RemoteEvent?
	if remote then
		remote:FireServer(i)
		Sfx.play("quest_done")
	end
end

local function card(list: Instance, i: number, tier: any, d: any, isNext: boolean): GuiObject?
	local claimed = claimedAt(d, i)
	local ready = not claimed and table.find(Progress.playtimeClaimable(d), i) ~= nil
	local frame = Ui.make("Frame", {
		-- fills the row: it is only ~150 px on an 800x360 phone, ~200 px on desktop
		Size = UDim2.new(0, 108, 1, -12),
		BackgroundColor3 = if ready then Color3.fromHex("#2E4A2A") else Ui.colors.panelLight,
		LayoutOrder = i,
		Parent = list,
	}, {
		Ui.corner(14),
		Ui.stroke(
			if ready then Ui.colors.good elseif isNext then GOLD else Ui.colors.ink,
			if ready or isNext then 4 else 3
		),
		-- a tall desktop panel must not stretch the card: cap it at the old 108x200 look
		Ui.make("UISizeConstraint", { MaxSize = Vector2.new(108, 200) }),
	})
	Ui.label(
		if tier.at >= 3600
			then `{tier.at // 3600} HOUR`
			elseif tier.at < 60 then `{tier.at} SEC`
			else `{tier.at // 60} MIN`,
		{
			Position = UDim2.new(0, 4, 0.02, 0),
			Size = UDim2.new(1, -8, 0.15, 0),
			TextColor3 = Ui.colors.accent,
			Parent = frame,
		}
	)
	-- reward: one icon + line per boost kind (luck green, coins gold); the 1 hour gift has all three
	local kinds = {}
	for _, id in Progress.boostIds do
		if tier.boost[id] then
			table.insert(kinds, id)
		end
	end
	for k, id in kinds do
		local isReach = id == "reach" or id == "reach3"
		local icon =
			Ui.icon(if id == "coins" then "coin" elseif isReach then "reach" else id, if #kinds > 2 then 32 else 40)
		icon.Position = UDim2.fromScale((2 * k - 1) / (2 * #kinds), 0.29)
		icon.Parent = frame
		Ui.label(`{Progress.boostName(id)} {span(tier.boost[id])}`, {
			Position = UDim2.new(0, 4, if #kinds > 2 then 0.4 + (k - 1) * 0.1 else 0.46 + (k - 1) * 0.12, 0),
			Size = UDim2.new(1, -8, if #kinds > 2 then 0.1 else 0.12, 0),
			TextColor3 = if id == "luck" then Ui.colors.money elseif isReach then Ui.colors.blue else GOLD,
			Parent = frame,
		})
	end
	if ready or isNext then
		Ui.shineSweep(frame, 3, i * 0.5, 14)
	end
	local slot = { Position = UDim2.new(0, 8, 0.72, 0), Size = UDim2.new(1, -16, 0.26, 0), Parent = frame }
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
			PlaytimePanel.claim(i)
			b.Interactable = false -- the server's sync re-renders the card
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
	if not force and (sig == lastSig or Ui.scrolling(content, render)) then
		return
	end
	lastSig = sig
	renderedAt = os.clock()
	content:ClearAllChildren()
	table.clear(countdowns)
	table.clear(pulses)

	-- one row of 6 cards, the whole panel height; scrolls sideways when narrower than 688 px (phones)
	local row = Ui.make("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 8,
		Parent = content,
	}, {
		Ui.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Left, -- Center pushes the first card off the left edge when the row overflows
			VerticalAlignment = Enum.VerticalAlignment.Center, -- capped cards sit in the middle of a tall row
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Ui.make("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2) }),
	})
	row.CanvasPosition = Vector2.zero
	row:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		content:SetAttribute("ListScrolledAt", os.clock()) -- Ui.scrolling holds a rebuild while the player drags
	end)
	local nextIdx = 0 -- the next gift still counting down
	for i in Economy.playtime do
		if nextIdx == 0 and not claimedAt(d, i) and not table.find(claimable, i) then
			nextIdx = i
		end
	end
	local first: GuiObject? = nil
	for i, tier in Economy.playtime do
		local b = card(row, i, tier, d, i == nextIdx)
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
	-- size the panel to the 7 cards (no empty band above and below them); a narrow screen scrolls sideways
	local frame = content.Parent :: Frame
	local view = screen.AbsoluteSize
	local cap = frame:FindFirstChildOfClass("UISizeConstraint")
	if cap then
		cap.MaxSize = Vector2.new(850, 560) -- 7 cards need about 836 px
	end
	frame.Size = UDim2.fromOffset(math.min(842, view.X * 0.96), math.min(310, view.Y * 0.96))
	-- "resets daily" lives beside the title, not alone above the cards
	local header = content.Parent and content.Parent:FindFirstChild("Header")
	if header then
		local pill = Ui.make("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -72, 0, 30),
			Size = UDim2.fromOffset(112, 26),
			BackgroundColor3 = Ui.colors.ink,
			BackgroundTransparency = 0.35,
			ZIndex = 3,
			Parent = header,
		}, { Ui.corner(13) })
		Ui.label("resets daily", { Size = UDim2.fromScale(1, 1), TextColor3 = GOLD, ZIndex = 4, Parent = pill })
	end
	render(true)
	local nextTick = 0
	stepConn = RunService.RenderStepped:Connect(function()
		-- claimable cards pulse gently (not under reduced motion)
		local s = if Ui.calm() then 1 else 1 + 0.03 * math.sin(os.clock() * math.pi * 2)
		if os.clock() - renderedAt > 0.7 then -- after the panel finished popping in
			for _, p in pulses do
				p.Scale = s
			end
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
