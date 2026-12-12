--!strict
-- Mock join data (m4-spec 6.5): what mock travel stored for a player, or a forged table.
local JoinData = {}
local byUser: { [number]: any } = {}
local nextForged: any = nil

function JoinData.get(player: Instance): any
	local uid = if player:IsA("Player") then player.UserId else (player:GetAttribute("UserId") or 0)
	if nextForged ~= nil then
		local f = nextForged
		nextForged = nil
		return f
	end
	return byUser[uid] or {}
end

function JoinData.set(player: Player | number, data: any)
	local uid = if type(player) == "number" then player else (player :: Player).UserId
	byUser[uid] = data
end

-- The next get() returns this, whoever asks (test `joinData <json>`).
function JoinData.forgeNext(data: any)
	nextForged = data
end

function JoinData.reset()
	table.clear(byUser)
	nextForged = nil
end

return JoinData
