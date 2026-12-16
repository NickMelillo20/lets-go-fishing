--!strict
-- Thin wrapper over Roblox AnalyticsService. Never let analytics break gameplay.

local AnalyticsService = game:GetService("AnalyticsService")

local Analytics = {}

-- Onboarding funnel. Call each step once per player (callers check stats first).
function Analytics.onboarding(player: Player, step: number, name: string)
	local ok, err = pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
	end)
	if not ok then
		warn(`[Analytics] {name}: {err}`)
	end
end

return Analytics
