--!strict
-- More gold while a Roblox friend is in the same server (Economy.friends). One friend is enough, more friends do not add
-- up. The player attribute "WithFriend" drives both the income (AquariumService.accrue) and the shown rate (Hud).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Net = require(script.Parent.Parent.Net)
local AquariumService = require(script.Parent.AquariumService)
local DataService = require(script.Parent.DataService)

local FriendService = {}

local friendsOf: { [Player]: { [Player]: boolean } } = {}

local function update(player: Player)
	local on = next(friendsOf[player] or {}) ~= nil
	if (player:GetAttribute("WithFriend") == true) == on then
		return
	end
	AquariumService.accrue(player) -- the seconds before the change are paid at the old rate
	player:SetAttribute("WithFriend", on)
	if on then
		Net.fire(player, "Notify", {
			kind = "info",
			text = `👥 Playing with a friend: +{math.floor((Economy.friends.coins - 1) * 100 + 0.5)}% gold!`,
		})
	end
end

-- Asked of Roblox: up to 3 tries, a failed call counts as "no".
local function areFriends(a: Player, b: Player): boolean
	for attempt = 1, 3 do
		local ok, friends = pcall(a.IsFriendsWithAsync, a, b.UserId)
		if ok then
			return friends == true
		end
		task.wait(2 * attempt)
	end
	return false
end

-- shortcut: checked once when the later of the two joins; two players who become friends mid-game rejoin to get it
local function check(a: Player, b: Player)
	if areFriends(a, b) and friendsOf[a] and friendsOf[b] then -- both still here
		friendsOf[a][b], friendsOf[b][a] = true, true
		update(a)
		update(b)
	end
end

function FriendService.start()
	DataService.onLoaded(function(player)
		if player.Parent ~= Players then
			return
		end
		friendsOf[player] = {}
		for other in friendsOf do
			if other ~= player then
				task.spawn(check, player, other)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		local friends = friendsOf[player] or {}
		friendsOf[player] = nil
		for other in friends do
			if friendsOf[other] then
				friendsOf[other][player] = nil
				update(other)
			end
		end
	end)
end

return FriendService
