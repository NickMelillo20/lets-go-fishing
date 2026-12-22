--!strict
-- Sell-all payoff: a big center card "SOLD 12 FISH" + "+4.2K" (money bag icon) counting up, a ring of coins bursting out and a pop.
-- Fires on the server's SoldFish { count, coins, bagFull? } (My Fish SELL EXTRA and the sell stand). Total ~1.6 s, never blocks
-- input. A newer sale replaces the card. Reduced motion: no burst, the card just fades in and out.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local screen = Ui.screen("SoldPopup", 16) -- over panels (5) and the reveal (15), under toasts (20)
local current: CanvasGroup? = nil

local function burst(parent: Instance, n: number)
	for i = 1, n do
		local coin = Ui.icon("coin", 40)
		coin.Position = UDim2.fromScale(0.5, 0.5)
		coin.ZIndex = 1
		coin.Parent = parent
		local scale = Ui.make("UIScale", { Scale = 0.4, Parent = coin })
		local angle = (i / n) * math.pi * 2 + math.random() * 0.4
		local dist = 150 + math.random() * 60
		local info = TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		TweenService:Create(coin, info, {
			Position = UDim2.new(0.5, math.cos(angle) * dist, 0.5, math.sin(angle) * dist * 0.7),
		}):Play()
		TweenService:Create(scale, info, { Scale = 1.1 }):Play()
		task.delay(0.55, function()
			TweenService
				:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 })
				:Play()
		end)
	end
end

local function show(count: number, coins: number, bagFull: boolean?)
	if current then
		current:Destroy()
	end
	local calm = Ui.calm()
	local card = Ui.make("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(480, 380), -- room for the coin ring around the 340x150 plate
		BackgroundTransparency = 1,
		GroupTransparency = if calm then 1 else 0,
		Parent = screen,
	})
	current = card
	Ui.fit(card) -- phone 0.6: 288x228 px, inside every test size (667x375 smallest)
	local pop = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = card })
	local plate = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(340, 150),
		BackgroundColor3 = Ui.colors.panel,
		ZIndex = 2,
		Parent = pop,
	}, { Ui.corner(22), Ui.stroke(Ui.colors.accent, 5), Ui.shine() })
	local plateScale = Ui.make("UIScale", { Scale = if calm then 1 else 0.5, Parent = plate })
	Ui.label(if bagFull then `BAG FULL: SOLD {count}` else `SOLD {count} FISH`, {
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.new(1, -28, 0, 40),
		ZIndex = 3,
		Parent = plate,
	})
	local amount = Ui.label("+0", {
		Position = UDim2.fromOffset(14, 56),
		Size = UDim2.new(1, -28, 0, 80),
		TextColor3 = Ui.colors.money,
		ZIndex = 3,
		Parent = plate,
	})
	Ui.leadIcon(amount, "moneybag")
	local amountStroke = amount:FindFirstChildOfClass("UIStroke") :: UIStroke
	amountStroke.Thickness = 4

	Sfx.play("pop", 1.15)
	if calm then
		amount.Text = `+{NumberFormat.short(coins)}`
		TweenService:Create(card, TweenInfo.new(0.1), { GroupTransparency = 0 }):Play()
	else
		TweenService:Create(plateScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		burst(pop, math.clamp(math.floor(math.log10(coins + 1) * 2.5), 6, 12))
		-- count up 0.7 s (Quad Out), a tick every few steps, a punch when it lands
		task.spawn(function()
			local start, lastTick = os.clock(), 0
			while card.Parent do
				local t = math.min(1, (os.clock() - start) / 0.7)
				local eased = 1 - (1 - t) * (1 - t)
				amount.Text = `+{NumberFormat.short(math.floor(coins * eased))}`
				if os.clock() - lastTick > 0.07 and t < 1 then
					lastTick = os.clock()
					Sfx.play("tick", 1.3 + eased * 0.5)
				end
				if t >= 1 then
					plateScale.Scale = 1.12
					TweenService:Create(plateScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
					Sfx.play("pop", 1.4)
					break
				end
				task.wait()
			end
		end)
	end
	task.delay(1.3, function()
		if card.Parent then
			TweenService:Create(card, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				GroupTransparency = 1,
			}):Play()
			task.delay(0.3, function()
				card:Destroy()
			end)
		end
	end)
end

local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SoldFish") :: RemoteEvent
remote.OnClientEvent:Connect(function(info: any)
	if typeof(info) == "table" and typeof(info.count) == "number" and typeof(info.coins) == "number" then
		show(info.count, info.coins, info.bagFull == true)
	end
end)

return {}
