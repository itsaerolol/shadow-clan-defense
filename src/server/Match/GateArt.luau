-- A placed gate's own look (gate-system-spec S7): the shared Clan Gate body, its banners in the
-- element's colour, plus the kit and frame pieces from shared/GateLooks. Everything goes into
-- Standing, so it hides with the gate when broken and fades while it raises.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GateLooks = require(ReplicatedStorage.Shared.GateLooks)

local GateArt = {}

function GateArt.decorate(standing: Instance, look: CFrame, row: any)
	local tone = GateLooks.TONE[row.element] or GateLooks.TONE.None
	for _, p in standing:GetChildren() do
		if p:IsA("BasePart") and p.Name == "Banner" then
			p.Color = tone
		end
	end
	GateLooks.make(standing, look, GateLooks.parts(row))
end

return GateArt
