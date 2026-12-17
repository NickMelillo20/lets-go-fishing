--!strict
-- Dock region picker: choose which unlocked ocean region the next cast fishes, so shallow regions
-- can be finished later. "" = Auto (the deepest region you can reach). The server owns the rule and
-- the saved choice (SetSetting "region"); this only shows it and sends the intent.
-- Shown by CastGame while you stand on the dock, just above the CAST button.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimalStats = require(ReplicatedStorage.Shared.Game.AnimalStats)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local setSetting = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SetSetting") :: RemoteEvent

local ROW = 56 -- touch target height (48px+ at 1x)
local BAR_W = 420

local RegionPicker = {}

local function isUnlocked(data: any, id: string): boolean
	return table.find(AnimalStats.unlockedRegions(data), id) ~= nil
end

-- The region the next cast fishes: the chosen one while it is unlocked. Else Auto: returns the
-- deepest reachable region and true, but cast power decides the depth (0..reach), so it may go shallower.
function RegionPicker.current(data: any): (any, boolean)
	local id = data.settings.region
	if id and id ~= "" and AnimalStats.egg[id] and isUnlocked(data, id) then
		return AnimalStats.egg[id], false
	end
	return AnimalStats.eggAt(AnimalStats.maxDepth(data)), true
end

-- "50 - 300 m".
function RegionPicker.rangeText(data: any, id: string): string
	local lo, hi = AnimalStats.regionRange(data, id)
	if lo == nil or hi == nil then
		return ""
	end
	return `{NumberFormat.short(lo)} - {NumberFormat.short(math.round(hi))} m`
end

-- Auto mode's depth range: anything from the surface to your reach.
function RegionPicker.autoRangeText(data: any): string
	return `0 - {NumberFormat.short(math.round(AnimalStats.maxDepth(data)))} m`
end

-- "🔒" when locked, else "found/total" plus ✓ (complete) or ★ (secret found).
function RegionPicker.badge(data: any, egg: any): string
	if not isUnlocked(data, egg.id) then
		return "🔒"
	end
	local status = AnimalStats.regionStatus(data, egg.id)
	local mark = if status == "secret" then " ★" elseif status == "complete" then " ✓" else ""
	return `{AnimalStats.normalFound(data, egg)}/{AnimalStats.count(egg.species)}{mark}`
end

local render: () -> ()

-- Sends the choice. The local mirror updates at once so the picker never waits on the round trip;
-- the next DataSync from the server replaces it with the truth.
function RegionPicker.set(id: string)
	setSetting:FireServer("region", id)
	if State.data then
		State.data.settings.region = id
	end
	render()
end

-- ---------------------------------------------------------------- UI

local screen = Ui.screen("RegionPicker", 4) -- same layer as CAST, under panels
screen.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

local bar = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -148), -- above the CAST button and its key hint
	Size = UDim2.fromOffset(BAR_W, 64),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = screen,
})

local listOpen = false
local listFrame: Frame? = nil
local lastKey = ""

local function options(data: any): { string }
	local out = { "" }
	for _, id in AnimalStats.unlockedRegions(data) do
		table.insert(out, id)
	end
	return out
end

local function cycle(step: number)
	local data = State.data
	if data == nil then
		return
	end
	local opts = options(data)
	local i = table.find(opts, data.settings.region or "") or 1
	RegionPicker.set(opts[(i - 1 + step) % #opts + 1])
end

local prev = Ui.button("◀", Ui.colors.panelLight, function()
	cycle(-1)
end, { Size = UDim2.fromOffset(64, 64), Parent = bar })
local nextB = Ui.button(
	"▶",
	Ui.colors.panelLight,
	function()
		cycle(1)
	end,
	{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(64, 64), Parent = bar }
)
local mid = Ui.button("", Ui.colors.blue, function()
	listOpen = not listOpen
	render()
end, { Position = UDim2.fromOffset(72, 0), Size = UDim2.new(1, -144, 1, 0), Parent = bar })
local title = Ui.label("", { Size = UDim2.new(1, 0, 0.58, 0), Parent = mid })
local sub = Ui.label("", {
	Position = UDim2.fromScale(0, 0.6),
	Size = UDim2.new(1, 0, 0.4, 0),
	TextColor3 = Color3.fromHex("#EAF6FF"),
	Parent = mid,
})
prev.NextSelectionRight = mid
mid.NextSelectionLeft = prev
mid.NextSelectionRight = nextB
nextB.NextSelectionLeft = mid
-- Width, not Ui.fit: scaling would shrink the 56px rows under 44px. 0.6 of the screen keeps a
-- 125px+ left margin on a 640px phone, clear of the Hud tile column.
local function fitWidth()
	bar.Size = UDim2.fromOffset(math.min(BAR_W, math.floor(0.6 * screen.AbsoluteSize.X)), 64)
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitWidth)
fitWidth()

local function row(text: string, color: Color3, order: number, onClick: () -> (), parent: Instance)
	Ui.button(text, color, onClick, {
		Size = UDim2.new(1, -12, 0, ROW - 6),
		LayoutOrder = order,
		Parent = parent,
	})
end

function render()
	local data = State.data
	if data == nil then
		return
	end
	local chosen = data.settings.region or ""
	local egg, auto = RegionPicker.current(data)
	title.Text = if auto then "🌊 Auto (cast power)" else `🌊 Fishing: {egg.name}`
	sub.Text = if auto
		then RegionPicker.autoRangeText(data)
		else `{RegionPicker.badge(data, egg)} · {RegionPicker.rangeText(data, egg.id)}`
	mid.BackgroundColor3 = if auto then Ui.colors.blue else Color3.fromHex(egg.color)

	-- DataSync fires every second: rebuild the list only when what it shows changed, or taps get lost
	local key = `{listOpen and bar.Visible}|{chosen}|{data.reach}|{AnimalStats.discoveries(data)}`
	if key == lastKey then
		return
	end
	lastKey = key
	if listFrame then
		listFrame:Destroy()
		listFrame = nil
	end
	if not (listOpen and bar.Visible) then
		return
	end
	-- dropdown opens upward; capped so it fits a landscape phone above the dock buttons
	local n = #AnimalStats.eggs + 1
	local room = math.max(2 * ROW, screen.AbsoluteSize.Y - 240)
	local frame = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -8),
		Size = UDim2.new(1, 0, 0, math.min(n * ROW + 12, room)),
		BackgroundColor3 = Ui.colors.panel,
		Parent = bar,
	}, { Ui.corner(14), Ui.stroke(Ui.colors.ink, 3) })
	Ui.make("UIPadding", {
		PaddingLeft = UDim.new(0, 6),
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
		Parent = frame,
	})
	listFrame = frame
	local list = Ui.list(frame, 6)
	local function pick(id: string)
		listOpen = false
		RegionPicker.set(id)
	end
	row(
		`{if chosen == "" then "▶ " else ""}Auto (cast power)`,
		if chosen == "" then Ui.colors.good else Ui.colors.panelLight,
		0,
		function()
			pick("")
		end,
		list
	)
	for i, e in AnimalStats.eggs do
		local open = isUnlocked(data, e.id)
		row(
			`{if chosen == e.id then "▶ " else ""}{e.name}  {RegionPicker.badge(data, e)}`,
			if open then Color3.fromHex(e.color) else Color3.fromHex("#5A5F70"), -- gray = locked
			i,
			function()
				if open then
					pick(e.id)
				end
			end,
			list
		)
	end
end

function RegionPicker.setVisible(visible: boolean)
	bar.Visible = visible
	if not visible then
		listOpen = false
	end
	render()
end

State.Changed:Connect(render)

return RegionPicker
