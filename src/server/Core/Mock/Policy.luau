--!strict
-- Mock policy: a table per user. Nothing is restricted until a check says so.
local Policy = {}

local rows: { [number]: { [string]: any } } = {}
local failing = false

function Policy.get(player: any): any
	if failing then
		error("mock policy failed", 0)
	end
	local id = if player:IsA("Player") then player.UserId else (player:GetAttribute("UserId") or 0)
	local out: { [string]: any } = { ArePaidRandomItemsRestricted = false }
	for k, v in rows[id] or {} do
		out[k] = v
	end
	return out
end

function Policy.set(userId: number, field: string, value: boolean)
	rows[userId] = rows[userId] or {}
	rows[userId][field] = value
end

function Policy.fail(on: boolean)
	failing = on
end

function Policy.reset()
	table.clear(rows)
	failing = false
end

return Policy
