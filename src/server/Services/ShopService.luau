--!strict
-- Shop: Robux developer products granting timed boosts, and game passes.
-- Robux purchases are granted in ProcessReceipt, once per PurchaseId (data.receipts).
-- Items with productId 0 have no product yet: in Studio, BuyItem grants them for free so the
-- flow can be tested; on live servers they do nothing.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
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
	DataService.markDirty(player) -- resync: an owned perk hides its limited offer
end

local function passText(item: any): string
	return if item.luckMult then `x{item.luckMult} luck forever!` else `{item.desc or "unlocked"} forever!`
end

local function checkPasses(player: Player)
	-- Roblox gives a pass's creator the pass for free; ignore it so the owner plays like a new player (user call 2026-12-20)
	-- (a local test file has no creator: CreatorId 0)
	if game.CreatorId == 0 or (game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId) then
		return
	end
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
	if item.perk then -- permanent perk bought as a (discounted) developer product
		data.receipts[`perk:{item.perk}`] = os.time()
		player:SetAttribute(item.perk, true)
		Net.fire(player, "Notify", { kind = "good", text = `{item.icon} {item.name} unlocked forever!` })
		return
	end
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
	if item.productId == 0 and RunService:IsStudio() and not item.limited then -- the limited offer is never granted free
		grantItem(player, data, item)
	end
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
		-- shortcut: the save starts right away but is not waited for; a server crash in those seconds loses
		-- the grant. Return NotProcessedYet until the write is confirmed if that ever happens.
		data.receipts[key] = os.time()
		if item.limited and not item.perk then -- perk offers use the perk flag set in grantItem
			-- Robux was spent, so it is granted even if the window just closed; the flag makes the offer one-time
			data.receipts[`offer:{item.id}`] = os.time()
		end
		grantItem(player, data, item)
		DataService.saveNow(player)
		local ok, Analytics = pcall(function()
			return require(script.Parent.AnalyticsService) -- lazy: may not exist yet
		end)
		if ok and Analytics and Analytics.purchase then
			pcall(Analytics.purchase, player, item.id, item.robux or 0)
		end
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function ShopService.start()
	Net.on("BuyItem", 4, function(id)
		return type(id) == "string" and Progress.shopItem[id] ~= nil
	end, onBuy)
	MarketplaceService.ProcessReceipt = processReceipt
	DataService.onLoaded(function(player, data) -- perks bought as a limited product persist in data.receipts
		for key in data.receipts do
			local perk = string.match(key, "^perk:(.+)$")
			if perk then
				player:SetAttribute(perk, true)
			end
		end
	end)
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
