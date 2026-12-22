--!strict
-- Feedback stand (user 2026-12-22): players write to the owner of the game. The first message pays one
-- Super Lucky Cast; later ones are welcome but pay nothing, so nobody farms it. The owner reads everything in the
-- same panel (attribute CanReadFeedback). Messages are stored per UTC day, one list per key, filtered by Roblox.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local AnalyticsService = require(script.Parent.AnalyticsService)
local DataService = require(script.Parent.DataService)
local Net = require(script.Parent.Parent.Net)
local WorldService = require(script.Parent.WorldService)

local F = Economy.feedback
local DAY = 86400
local MAX_PER_DAY = 5000 -- a key holds 4 MB; the oldest message of a busier day goes first
local MAX_SENT = 200 -- messages per page to the owner's client

type Message = { at: number, name: string, userId: number, text: string }

local FeedbackService = {}

local store: DataStore? = nil
local localDays: { [string]: { Message } } = {} -- Studio without DataStore access: this session only
local busy: { [Player]: boolean } = {}

local function isOwner(player: Player): boolean
	if game.CreatorId == 0 then
		return RunService:IsStudio() -- a local test file has no creator
	elseif game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	end
	local ok, rank = pcall(player.GetRankInGroupAsync, player, game.CreatorId)
	return ok and rank == 255
end

local function dayKey(at: number): string
	return os.date("!%Y-%m-%d", at) :: any
end

local function append(old: { Message }?, message: Message): { Message }
	local list = old or {}
	table.insert(list, message)
	while #list > MAX_PER_DAY do
		table.remove(list, 1)
	end
	return list
end

local function save(message: Message): boolean
	local key = dayKey(message.at)
	local s = store
	if s == nil then
		localDays[key] = append(localDays[key], message)
		return RunService:IsStudio()
	end
	local ok, err = pcall(function()
		s:UpdateAsync(key, function(old)
			return append(old, message)
		end)
	end)
	if not ok then
		warn(`[Feedback] not saved: {err}`)
	end
	return ok
end

local function fail(player: Player, text: string)
	Net.fire(player, "Notify", { kind = "bad", text = text })
end

local function send(player: Player, text: string)
	local data = DataService.get(player)
	if data == nil then
		return
	end
	local last = data.feedbackAt or 0
	if os.time() - last < F.cooldown then
		fail(player, "You just sent feedback. Try again in a few minutes!")
		return
	end
	local first = last == 0
	data.feedbackAt = os.time() -- before the calls below wait, or leaving at once would skip the cooldown
	local function failed()
		data.feedbackAt = last
		fail(player, "Could not send. Please try again!")
	end
	-- Roblox rule: text shown to another player is filtered first
	local okFilter, filtered = pcall(function()
		return TextService:FilterStringAsync(text, player.UserId):GetNonChatStringForBroadcastAsync()
	end)
	if not okFilter then
		failed()
		return
	end
	if not save({ at = os.time(), name = player.Name, userId = player.UserId, text = filtered }) then
		failed()
		return
	end
	data = DataService.get(player) -- the calls above yield
	if data == nil then
		return
	end
	if first then
		data.superCasts = (data.superCasts or 0) + F.superCasts
	end
	DataService.markDirty(player)
	Net.fire(player, "Notify", {
		kind = "milestone",
		text = if first
			then `💬 Thank you! +{F.superCasts} SUPER LUCKY CAST`
			else "💬 Thank you for your feedback!",
	})
	if first then
		DataService.saveNow(player)
	end
end

local function read(player: Player, page: number)
	local items: { Message } = {}
	local failed = false
	for d = page * F.pageDays, (page + 1) * F.pageDays - 1 do
		local key = dayKey(os.time() - d * DAY)
		local list: { Message }? = localDays[key]
		local s = store
		if s then
			local ok, got = pcall(s.GetAsync, s, key)
			failed = failed or not ok
			list = if ok then got else nil
		end
		for i = #(list or {}), 1, -1 do -- newest first
			if #items < MAX_SENT then
				table.insert(items, (list :: { Message })[i])
			end
		end
	end
	Net.fire(player, "FeedbackList", { page = page, items = items, failed = failed })
end

-- Runs fn unless this player's last request is still waiting for Roblox.
local function once(player: Player, fn: () -> ())
	if busy[player] then
		return
	end
	busy[player] = true
	local ok, err = pcall(fn)
	busy[player] = nil
	if not ok then
		warn(`[Feedback] {err}`)
	end
end

-- Letter box at the west end of the lawn, off every walking route, front to the spawn.
local function buildStand()
	local part = WorldService.part
	local model = Instance.new("Model")
	model.Name = "FeedbackStand"
	local origin = CFrame.lookAt(Vector3.new(-66.65, 0, 1), Vector3.new(0, 0, 1)) -- its posts touch the west fence, between two fence posts
	local function block(name: string, size: Vector3, x: number, y: number, z: number, color: string): Part
		return part({
			Name = name,
			Size = size,
			CFrame = origin * CFrame.new(x, y, z),
			Color = Color3.fromHex(color),
			Material = Enum.Material.SmoothPlastic,
			Parent = model,
		})
	end
	block("Post", Vector3.new(1, 3, 1), 0, 1.5, 0, "#B27D52")
	block("Box", Vector3.new(4.4, 3, 3), 0, 4.5, 0, "#2F9BFF")
	block("Roof", Vector3.new(4.9, 0.6, 3.5), 0, 6.3, 0, "#1F6FD0")
	block("RoofTop", Vector3.new(3.6, 0.5, 2.6), 0, 6.8, 0, "#1F6FD0")
	block("Slot", Vector3.new(2.6, 0.4, 0.2), 0, 5.1, -1.55, "#14161F")
	block("Letter", Vector3.new(2, 1.3, 0.15), 0.1, 5.7, -1.7, "#FFFFFF")
	block("Flag", Vector3.new(0.3, 2, 0.3), 2.45, 5.6, 0.6, "#FF4545")
	block("FlagTop", Vector3.new(0.35, 0.8, 1.2), 2.47, 6.3, 0.2, "#FF4545")
	for _, x in { -3.6, 3.6 } do
		block("SidePost", Vector3.new(0.6, 9.4, 0.6), x, 4.7, 1.8, "#B27D52")
	end
	local board = block("Board", Vector3.new(9, 2.4, 0.5), 0, 9.4, 1.8, "#FFD23F")
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = board
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(0.94, 0.9)
	text.Position = UDim2.fromScale(0.03, 0.05)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.Text = "FEEDBACK"
	text.TextColor3 = Color3.new(1, 1, 1)
	text.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 6
	stroke.Color = Color3.fromHex("#14161F")
	stroke.Parent = text
	local sign = WorldService.billboard(
		board,
		"💬 TELL US WHAT YOU THINK\nGet a FREE Super Lucky Cast!",
		3,
		UDim2.fromScale(12, 2.8)
	)
	sign.TextColor3 = Color3.fromHex("#FFD23F");
	(sign.Parent :: BillboardGui).MaxDistance = 120
	WorldService.walkZone(model, origin * CFrame.new(0, 0, -3.5), 5, 3, "feedback") -- only right at the box
	model.Parent = Workspace:WaitForChild("Map")
end

function FeedbackService.start()
	local ok, s = pcall(DataStoreService.GetDataStore, DataStoreService, "BalanceTest_Feedback_v1")
	if ok and RunService:IsStudio() then
		ok = pcall(s.GetAsync, s, "ping") -- Studio without API access keeps messages in memory
	end
	store = if ok then s else nil
	buildStand()

	Net.on("SendFeedback", 2, function(text)
		if type(text) ~= "string" or #text > F.maxLength * 4 then
			return false
		end
		local n = utf8.len(text)
		return n ~= nil and n >= F.minLength and n <= F.maxLength and string.find(text, "%S") ~= nil
	end, function(player, text)
		once(player, function()
			send(player, text)
			AnalyticsService.count(player, "feedback_sent")
		end)
	end)
	Net.on("FeedbackList", 2, function(page)
		return type(page) == "number" and page >= 0 and page <= 60 and page % 1 == 0
	end, function(player, page)
		if player:GetAttribute("CanReadFeedback") == true then
			once(player, function()
				read(player, page)
			end)
		end
	end)
	local function mark(player: Player)
		if isOwner(player) then
			player:SetAttribute("CanReadFeedback", true) -- set on the server; a client's own change stays with it
		end
	end
	Players.PlayerAdded:Connect(mark)
	for _, player in Players:GetPlayers() do
		task.spawn(mark, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		busy[player] = nil
	end)
end

return FeedbackService
