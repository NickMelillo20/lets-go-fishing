--!strict
-- Server entry. Services start in this order; a service may only depend on ones above it.

local ORDER = {
	"DataService",
	"WorldService",
	"AnalyticsService",
	"AquariumService",
	"FriendService",
	"FeedbackService",
	"ChristmasWorld",
	"FishingService",
	"EconomyService",
	"ShopService",
	"QuestService",
	"LeaderboardService",
	"HeldRodService",
}

local services = {}
for _, name in ORDER do
	services[name] = require(script.Services[name]) :: any
end
for _, name in ORDER do
	local service = services[name]
	if service.start then
		service.start()
	end
end
