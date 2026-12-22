--!strict
-- Shop: Robux developer products granting timed boosts, and game passes.
-- Robux purchases are granted in ProcessReceipt, once per PurchaseId (data.receipts).
-- Items with productId 0 have no product yet: in Studio, BuyItem grants them for free so the
-- flow can be tested; on live servers they do nothing.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Progress = require(ReplicatedStorage.Shared.Game.Progress)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local NumberFormat = require(ReplicatedStorage.Shared.Util.NumberFormat)
local AnalyticsService = require(script.Parent.AnalyticsService)
local DataService = require(script.Parent.DataService)
local AquariumService = require(script.Parent.AquariumService)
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

-- Does the player own the pass, asked of Roblox: up to 3 tries, a few seconds apart. A failed call is always asked
-- again (one error at join must not drop a paid pass for the session). retryNo: a "no" is asked again too, because
-- ownership can lag a purchase made a moment ago.
local function ownsPass(player: Player, passId: number, retryNo: boolean): boolean
	for attempt = 1, 3 do
		local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
		if ok and (owns or not retryNo) then
			return owns == true
		end
		if attempt < 3 then
			task.wait(2 * attempt)
			if player.Parent ~= Players then
				return false
			end
		end
	end
	return false
end

local function checkPasses(player: Player)
	-- Roblox gives a pass's creator the pass for free; ignore it so the owner plays like a new player (user call 2026-12-20)
	-- (a local test file has no creator: CreatorId 0)
	if game.CreatorId == 0 or (game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId) then
		return
	end
	for _, item in Shop.passes do
		if item.gamePassId ~= 0 and ownsPass(player, item.gamePassId, false) then
			setPass(player, item)
		end
	end
end

-- Paid random items (Shop item.paidRandom). Player attribute PaidRandomRestricted: false = may
-- be offered; true = the player's region restricts them, or Roblox gave no answer (not offered then: never sold
-- unchecked). Unset = still asking. The shop hides the item unless it is false. Asked once per join.
local function checkPolicy(player: Player)
	local restricted = true
	for attempt = 1, 3 do
		local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
		if ok and type(info) == "table" then
			restricted = info.ArePaidRandomItemsRestricted ~= false
			break
		end
		task.wait(2 * attempt)
		if player.Parent ~= Players then
			return
		end
	end
	player:SetAttribute("PaidRandomRestricted", restricted)
end

local byProduct: { [number]: any } = {}
for _, item in Shop.robux do
	if item.productId and item.productId ~= 0 then
		byProduct[item.productId] = item
	end
end

local SAVE_WAIT = 8 -- seconds ProcessReceipt waits for the save that holds the receipt

local ShopService = {}

-- receiptKey: a Robux receipt, marked in the same block as the grant.
local function grantItem(player: Player, data: any, item: any, receiptKey: string?)
	-- validate, then mutate: everything that can fail runs before the first write, and the writes (plain table
	-- sets, no yield) end with the receipt mark. An error after that never leaves a grant without its mark, so a
	-- ProcessReceipt retry cannot grant twice.
	for id, n in item.grants do
		assert(type(id) == "string" and type(n) == "number" and n == n, `bad grant in {item.id}`)
	end
	assert(type(data.boosts) == "table" and type(data.receipts) == "table", "save has no boosts/receipts")
	local reach = if item.reach then Progress.reachPack(data, item) else 0 -- share of the Reach right now
	assert(reach == reach and reach < math.huge, `bad reach in {item.id}`)
	AquariumService.accrue(player) -- coin boost starts from now, not from the last accrual
	local now = os.time()
	Progress.grant(data, item.grants, now)
	local opened = Progress.addReach(data, reach)
	if item.perk then -- permanent perk bought as a (discounted) developer product
		if receiptKey and data.receipts[`perk:{item.perk}`] then
			-- the client never offers an owned perk; if it still happens, support needs the id for a refund
			warn(`[Shop] {player.UserId} paid again for {item.id}, already owned: {receiptKey}`)
		end
		data.receipts[`perk:{item.perk}`] = now
	end
	if receiptKey then
		data.receipts[receiptKey] = now
		if item.limited and not item.perk then -- perk offers use the perk flag above
			-- Robux was spent, so it is granted even if the window just closed; the flag makes the offer one-time
			data.receipts[`offer:{item.id}`] = now
		end
	end
	DataService.markDirty(player)
	if item.perk then
		player:SetAttribute(item.perk, true)
		Net.fire(player, "Notify", { kind = "good", text = `{item.icon} {item.name} unlocked forever!` })
		return
	end
	if item.reach then
		Net.fire(player, "Notify", { kind = "good", text = `{item.icon} +{NumberFormat.meters(reach)} Reach!` })
		for _, egg in opened do
			Net.fire(player, "Notify", { kind = "good", text = `{egg.name} unlocked! Go fish there!` })
		end
		return
	end
	local state = if item.grants.prismaticEggs or item.grants.christmasEggs then "ready to hatch!" else "active!"
	Net.fire(player, "Notify", { kind = "good", text = `{item.icon} {Progress.describeGrants(item.grants)} {state}` })
	if item.grants.prismaticEggs then
		-- the client goes to the dock and hatches them in a row (CastGame); each hatch is still a checked
		-- HatchPrismaticEgg, and the count is already in the save, so a missed event loses nothing
		Net.fire(player, "PrismaticEggs", { count = data.prismaticEggs })
	end
	if item.grants.christmasEggs then
		Net.fire(player, "ChristmasEggs", { count = data.christmasEggs })
	end
end

local function onBuy(player: Player, id: string)
	local data = DataService.get(player)
	local item = Progress.shopItem[id]
	if data == nil or item == nil then
		return
	end
	AnalyticsService.buyPressed(player, item.id) -- step 1 of the RobuxPurchase funnel
	if item.gamePassId then
		if item.gamePassId == 0 and RunService:IsStudio() and not player:GetAttribute(`Pass_{item.id}`) then
			setPass(player, item) -- Studio test grant, this session only
			Net.fire(player, "Notify", { kind = "good", text = `{item.icon} {item.name}: {passText(item)}` })
		end
		return
	end
	if not Progress.onSale(item, os.time()) then -- the event is over (a paid receipt is still granted)
		return
	end
	-- a paid random item is never handed out where it may not be sold. (A paid receipt is always granted:
	-- processReceipt does not look at this.)
	if item.paidRandom and player:GetAttribute("PaidRandomRestricted") ~= false then
		return
	end
	if item.perk and player:GetAttribute(item.perk) then
		return -- already owned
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
		-- grantItem marks the receipt together with the grant: no mark = nothing given, so Roblox may retry;
		-- a mark = given, even if a later step (attribute, toast) failed (QA 2026-12-21)
		-- shortcut: a limited offer (first hour, one-time) is granted whenever its receipt arrives: an exploit
		-- client can prompt the product outside the window or twice, and a paid receipt cannot be refused.
		-- Upgrade if it matters: one product per price, or refund through support.
		local granted, err = pcall(grantItem, player, data, item, key)
		if not granted then
			warn(`[ShopService] grant {item.id} for {receipt.PlayerId} failed: {err}`)
			if data.receipts[key] == nil then
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end
		end
		pcall(AnalyticsService.purchase, player, item.id, item.robux or 0) -- once per grant, not per receipt call
	end
	-- The mark is in memory before this yield, so a second call for the same PurchaseId lands here and never
	-- grants again. PurchaseGranted only once the DataStore holds the mark: Roblox does not retry after it, and
	-- a crash before the write would lose the item. No confirmation (failed write, timeout, player left): the
	-- item stays granted in this session and Roblox sends the receipt again; that retry only confirms the save.
	local stored = DataService.saveAndWait(player, SAVE_WAIT, function(saved)
		return type(saved.receipts) == "table" and saved.receipts[key] ~= nil
	end)
	return if stored then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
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
	Players.PlayerAdded:Connect(checkPolicy)
	for _, player in Players:GetPlayers() do
		task.spawn(checkPasses, player)
		task.spawn(checkPolicy, player)
	end
	-- An exploit client can fire this signal itself, so it only starts an ownership check with Roblox; the pass is
	-- granted on a "yes". One check per player and pass at a time, so a spammed signal costs one.
	local checking: { [string]: boolean } = {}
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
		for _, item in Shop.passes do
			local key = `{player.UserId}:{passId}`
			if
				bought
				and item.gamePassId == passId
				and passId ~= 0
				and not checking[key]
				and not player:GetAttribute(`Pass_{item.id}`)
			then
				checking[key] = true
				local owns = ownsPass(player, passId, true)
				checking[key] = nil
				if owns and player.Parent == Players then
					setPass(player, item)
					Net.fire(player, "Notify", { kind = "good", text = `{item.icon} {item.name}: {passText(item)}` })
					pcall(AnalyticsService.purchase, player, item.id, item.robux or 0)
				end
			end
		end
	end)
end

return ShopService
