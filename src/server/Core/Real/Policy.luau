--!strict
-- PolicyService (m5-spec 6.8, m7-spec 10.9). Throws as the web call does: Core/Policy wraps it.
local PolicyService = game:GetService("PolicyService")

local Policy = {}

function Policy.get(player: any): any
	return PolicyService:GetPolicyInfoForPlayerAsync(player)
end

return Policy
