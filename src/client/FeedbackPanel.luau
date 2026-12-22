--!strict
-- Feedback stand by the spawn: write to the owner of the game (the first message pays a Super Lucky Cast, the server
-- decides). The owner (attribute CanReadFeedback, set by the server) also gets READ: every message, a week per page.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local sendRemote = remotes:WaitForChild("SendFeedback") :: RemoteEvent
local listRemote = remotes:WaitForChild("FeedbackList") :: RemoteEvent

local F = Economy.feedback
local screen = Ui.screen("FeedbackPanel", 5)
local openContent: Frame? = nil
local reading = false
local waitingSince = 0 -- feedbackAt when SEND was pressed; a new value = the server saved it
local waiting = false
local draft = "" -- kept while the panel is closed

local FeedbackPanel = {}

local writeView: () -> ()

local function readView(page: number)
	local content = openContent
	if content == nil then
		return
	end
	reading = true
	content:ClearAllChildren()
	Ui.button("✏️ WRITE", Ui.colors.blue, function()
		writeView()
	end, { Size = UDim2.fromScale(0.3, 0.12), Parent = content })
	Ui.label(if page == 0 then "Newest 7 days" else `{page * F.pageDays} to {(page + 1) * F.pageDays} days ago`, {
		Position = UDim2.fromScale(0.32, 0.01),
		Size = UDim2.fromScale(0.2, 0.1),
		Parent = content,
	})
	if page > 0 then
		Ui.button("NEWER", Ui.colors.purple, function()
			readView(page - 1)
		end, { Position = UDim2.fromScale(0.54, 0), Size = UDim2.fromScale(0.22, 0.12), Parent = content })
	end
	Ui.button("OLDER", Ui.colors.purple, function()
		readView(page + 1)
	end, { Position = UDim2.fromScale(0.78, 0), Size = UDim2.fromScale(0.22, 0.12), Parent = content })
	local holder = Ui.make("Frame", {
		Name = "Messages",
		Position = UDim2.fromScale(0, 0.15),
		Size = UDim2.fromScale(1, 0.85),
		BackgroundTransparency = 1,
		Parent = content,
	})
	Ui.label("Loading...", { Size = UDim2.fromScale(1, 0.12), TextColor3 = Ui.colors.muted, Parent = holder })
	listRemote:FireServer(page)
end

listRemote.OnClientEvent:Connect(function(msg)
	local content = openContent
	local holder = content and content:FindFirstChild("Messages")
	if holder == nil or not reading then
		return
	end
	holder:ClearAllChildren()
	if #msg.items == 0 then
		Ui.label(if msg.failed then "Could not load. Try again in a minute." else "No messages in these 7 days.", {
			Size = UDim2.fromScale(1, 0.12),
			TextColor3 = Ui.colors.muted,
			Parent = holder,
		})
		return
	end
	local list = Ui.list(holder, 8)
	for i, m in msg.items do
		Ui.make("TextLabel", {
			LayoutOrder = i,
			Size = UDim2.new(1, -14, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Ui.colors.panelLight,
			Font = Enum.Font.GothamMedium,
			Text = `{m.name}  •  {os.date("%b %d, %H:%M", m.at)}\n{m.text}`,
			TextColor3 = Ui.colors.text,
			TextSize = 18,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = list,
		}, {
			Ui.corner(10),
			Ui.make("UIPadding", {
				PaddingLeft = UDim.new(0, 12),
				PaddingRight = UDim.new(0, 12),
				PaddingTop = UDim.new(0, 8),
				PaddingBottom = UDim.new(0, 8),
			}),
		})
	end
end)

function writeView()
	local content = openContent
	if content == nil then
		return
	end
	reading = false
	content:ClearAllChildren()
	local owner = Players.LocalPlayer:GetAttribute("CanReadFeedback") == true
	local d = State.data
	local first = d == nil or (d.feedbackAt or 0) == 0
	Ui.label(
		if first
			then `🎁 Send your first message and get {F.superCasts} SUPER LUCKY CAST!`
			else "Thank you! Tell us more any time.",
		{
			Size = UDim2.fromScale(if owner then 0.68 else 1, 0.12),
			TextColor3 = Ui.colors.accent,
			Parent = content,
		}
	)
	if owner then
		Ui.button("📬 READ", Ui.colors.purple, function()
			readView(0)
		end, { Position = UDim2.fromScale(0.7, 0), Size = UDim2.fromScale(0.3, 0.12), Parent = content })
	end
	local box = Ui.make("TextBox", {
		Position = UDim2.new(0, 3, 0.15, 0),
		Size = UDim2.new(1, -6, 0.6, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ClearTextOnFocus = false,
		MultiLine = true,
		Font = Enum.Font.GothamMedium,
		PlaceholderText = "What do you like? What should be better? Found a bug?",
		PlaceholderColor3 = Color3.fromHex("#6B7285"),
		Text = draft,
		TextColor3 = Ui.colors.ink,
		TextSize = 22,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = content,
	}, {
		Ui.corner(12),
		Ui.stroke(),
		Ui.make("UIPadding", {
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12),
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 10),
		}),
	})
	local count = Ui.label("", {
		Position = UDim2.fromScale(0, 0.82),
		Size = UDim2.fromScale(0.5, 0.1),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Ui.colors.muted,
		Parent = content,
	})
	local sendButton: TextButton
	local function refresh()
		local n = utf8.len(box.Text) or 0
		if n > F.maxLength then
			box.Text = string.sub(box.Text, 1, (utf8.offset(box.Text, F.maxLength + 1) or 1) - 1)
			return -- runs again for the shorter text
		end
		draft = box.Text
		count.Text = if n < F.minLength then `Write at least {F.minLength} letters` else `{n} / {F.maxLength}`
		sendButton.BackgroundColor3 = if n >= F.minLength and not waiting then Ui.colors.good else Ui.colors.muted
		sendButton.Text = if waiting then "SENDING..." else "SEND"
	end
	sendButton = Ui.button("SEND", Ui.colors.good, function()
		if waiting then
			return
		end
		if (utf8.len(box.Text) or 0) < F.minLength or not string.find(box.Text, "%S") then
			Ui.deny(sendButton)
			return
		end
		waiting = true
		waitingSince = if State.data then State.data.feedbackAt or 0 else 0
		sendRemote:FireServer(box.Text)
		refresh()
		task.delay(8, function() -- refused (a toast says why) or lost: allow another try
			if waiting then
				waiting = false
				if box.Parent then
					refresh()
				end
			end
		end)
	end, { Position = UDim2.fromScale(0.55, 0.79), Size = UDim2.new(0.45, -3, 0.18, 0), Parent = content })
	box:GetPropertyChangedSignal("Text"):Connect(refresh)
	refresh()
end

function FeedbackPanel.open()
	local _, content = Ui.panel(screen, "💬 Feedback", function()
		openContent = nil
	end, Ui.colors.blue)
	openContent = content
	writeView()
end

State.Changed:Connect(function(d)
	if waiting and (d.feedbackAt or 0) ~= waitingSince then
		waiting = false
		draft = ""
		if openContent then
			Ui.closePanel() -- the thank-you banner shows once no panel is open
		end
	end
end)

return FeedbackPanel
