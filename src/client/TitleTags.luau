--!strict
-- Shows each player's equipped title (player attributes Title / TitleColor, set by QuestService)
-- in a small tag over their head. Client-side so it survives respawns without server work.

local Players = game:GetService("Players")

local function tag(player: Player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if head == nil then
		return
	end
	local old = head:FindFirstChild("TitleTag")
	if old then
		old:Destroy()
	end
	local text = player:GetAttribute("Title")
	if type(text) ~= "string" then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "TitleTag"
	gui.Size = UDim2.fromOffset(220, 36)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = 80
	gui.AlwaysOnTop = false
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = `« {text} »`
	label.TextColor3 = Color3.fromHex(tostring(player:GetAttribute("TitleColor") or "#FFFFFF"))
	label.TextStrokeTransparency = 0.2
	label.Parent = gui
	gui.Parent = head
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("Title"):Connect(function()
		tag(player)
	end)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Head", 10)
		tag(player)
	end)
	tag(player)
end

Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	task.spawn(watch, player)
end

return {}
