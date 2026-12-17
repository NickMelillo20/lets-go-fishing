--!strict
-- Shop: coin items (priced from income) and Robux developer products, both granting timed boosts.
-- Robux purchases are granted in ProcessReceipt, once per PurchaseId (data.receipts).
-- Items with productId 0 have no product yet: in Studio, BuyItem grants them for free so the
-- flow can be tested; on live servers they do nothing.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local DataService = require(script.Parent.DataService)
local ZooService = require(script.Parent.ZooService)
local Net = require(script.Parent.Parent.Net)

-- Owned game passes live in player attributes (Pass_<id> = true, PassLuck = product of luckMult):
-- re-checked with Roblox on every join, so nothing is saved. Perk passes also set item.attribute.
local function setPass(player: Player, item: any)
	player:SetAttribute(`Pass_{item.id}`, true)
	if item.attribute then
		player:SetAttribute(item.attribute, true)
	end
	local mult = 1
	for _, p in Shop.passes do
		if player:GetAttribute(`Pass_{p.id}`) then
			mult *= p.luckMult or 1
		end
	end
	player:SetAttribute("PassLuck", mult)
end

local function passText(item: any): string
	return if item.luckMult then `x{item.luckMult} luck forever!` else `{item.desc or "unlocked"} forever!`
end

local function checkPasses(player: Player)
	for _, item in Shop.passes do
		if item.gamePassId ~= 0 then
			local ok, owns =
				pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, item.gamePassId)
			if ok and owns then
				setPass(player, item)
			end
		end
	end
end

local byProduct: { [number]: any } = {}
for _, item in Shop.robux do
	if item.productId and item.productId ~= 0 then
		byProduct[item.productId] = item
	end
end

local ShopService = {}

local function grantItem(player: Player, data: any, item: any)
	ZooService.accrue(player) -- coin boost starts from now, not from the last accrual
	Progress.grant(data, item.grants, os.time())
	DataService.markDirty(player)
	Net.fire(player, "Notify", { kind = "good", text = `{item.icon} {Progress.describeGrants(item.grants)} active!` })
end

local function onBuy(player: Player, id: string)
	local data = DataService.get(player)
	local item = Progress.shopItem[id]
	if data == nil or item == nil then
		return
	end
	if item.gamePassId then
		if item.gamePassId == 0 and RunService:IsStudio() and not player:GetAttribute(`Pass_{item.id}`) then
			setPass(player, item) -- Studio test grant, this session only
			Net.fire(player, "Notify", { kind = "good", text = `{item.icon} {item.name}: {passText(item)}` })
		end
		return
	end
	if item.robux then
		if item.productId == 0 and RunService:IsStudio() then
			grantItem(player, data, item)
		end
		return
	end
	local price = Progress.shopPrice(data, item)
	ZooService.accrue(player)
	if data.coins < price then
		Net.fire(player, "Notify", { kind = "bad", text = `Need {NumberFormat.short(price)} coins.` })
		return
	end
	data.coins -= price
	grantItem(player, data, item)
end

local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local item = byProduct[receipt.ProductId]
	local data = player and DataService.get(player)
	if player == nil or item == nil or data == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox retries on the next join
	end
	local key = tostring(receipt.PurchaseId)
	if data.receipts[key] == nil then
		-- shortcut: granted to the in-memory save; ProfileStore writes it at the next autosave or
		-- on leave. A server crash in between loses the grant. Save right away if that matters.
		data.receipts[key] = os.time()
		grantItem(player, data, item)
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function ShopService.start()
	Net.on("BuyItem", 4, function(id)
		return type(id) == "string" and Progress.shopItem[id] ~= nil
	end, onBuy)
	MarketplaceService.ProcessReceipt = processReceipt
	Players.PlayerAdded:Connect(checkPasses)
	for _, player in Players:GetPlayers() do
		task.spawn(checkPasses, player)
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
		for _, item in Shop.passes do
			if bought and item.gamePassId == passId then
				setPass(player, item)
				Net.fire(player, "Notify", { kind = "good", text = `{item.icon} {item.name}: {passText(item)}` })
			end
		end
	end)
end

return ShopService
