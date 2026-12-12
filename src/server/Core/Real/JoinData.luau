--!strict
-- Real join data (R14): server side GetJoinData cannot be edited by the client (R25).
local JoinData = {}
function JoinData.get(player: Player): any
	local ok, data = pcall(function()
		return player:GetJoinData()
	end)
	return if ok then data else {}
end
return JoinData
