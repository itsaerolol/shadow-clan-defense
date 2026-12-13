--!strict
-- Mock badges: what was asked for, per user.
local Badges = {}

local asked: { [string]: { [string]: boolean } } = {}

function Badges.award(player: any, key: string)
	local id = if typeof(player) == "Instance" then (if player:IsA("Player") then (player :: any).UserId else player:GetAttribute("UserId")) else player
	local k = tostring(id)
	asked[k] = asked[k] or {}
	asked[k][key] = true
end

function Badges.dump(): { [string]: { [string]: boolean } }
	return asked
end

function Badges.reset()
	table.clear(asked)
end

return Badges
