--!strict
-- AnalyticsService (m7-spec 15). Core/Telemetry is the only caller. A bot has no Player and is
-- skipped. A failed log never reaches the game.
local AnalyticsService = game:GetService("AnalyticsService")

local Analytics = {}

local function custom(fields: { any }?): { [string]: string }?
	if not fields then
		return nil
	end
	local out = {}
	for i, v in fields do
		local key = (Enum.AnalyticsCustomFieldKeys :: any)[`CustomField0{i}`]
		if key then
			out[key.Name] = tostring(v)
		end
	end
	return out
end

local function send(player: any, fn: () -> ())
	if typeof(player) == "Instance" and player:IsA("Player") then
		local ok, err = pcall(fn)
		if not ok then
			warn(`[analytics] {err}`)
		end
	end
end

function Analytics.onboarding(player: any, step: number, name: string)
	send(player, function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
	end)
end

function Analytics.funnel(player: any, funnel: string, session: string, step: number, name: string)
	send(player, function()
		AnalyticsService:LogFunnelStepEvent(player, funnel, session, step, name)
	end)
end

-- flow: "source" | "sink". transaction: the name of an AnalyticsEconomyTransactionType.
function Analytics.economy(player: any, flow: string, currency: string, amount: number, balance: number, transaction: string, sku: string)
	send(player, function()
		local f = if flow == "sink" then Enum.AnalyticsEconomyFlowType.Sink else Enum.AnalyticsEconomyFlowType.Source
		AnalyticsService:LogEconomyEvent(player, f, currency, amount, balance, transaction, sku)
	end)
end

-- status: "Start" | "Complete" | "Fail".
function Analytics.progression(player: any, path: string, status: string, level: number)
	send(player, function()
		AnalyticsService:LogProgressionEvent(player, path, (Enum.AnalyticsProgressionType :: any)[status], level, `wave {level}`)
	end)
end

function Analytics.custom(player: any, name: string, value: number?, fields: { any }?)
	send(player, function()
		AnalyticsService:LogCustomEvent(player, name, value or 1, custom(fields))
	end)
end

return Analytics
