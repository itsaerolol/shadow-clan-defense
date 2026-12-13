-- Policy info per player (m5-spec 6.8, m7-spec 10.9), cached. Koban can be bought, so every paid
-- random item checks `paidRandomRestricted` first. Never errors.
local Players = game:GetService("Players")
local Services = require(script.Parent.Services)

local Policy = {}

local cache: { [Player]: { paidRandomRestricted: boolean, ok: boolean } } = setmetatable({}, { __mode = "k" }) :: any

-- Only a clear "false" from Roblox opens the paid path. A failed or odd reply is "restricted"
-- (the safe side) with ok = false, and is asked again next time.
function Policy.get(p: Player): { paidRandomRestricted: boolean, ok: boolean }
	-- The mock can be changed by a check at any time, so only real answers are kept.
	local hit = not Services.mock.rest and cache[p]
	if hit then
		return hit
	end
	local ok, info = pcall(Services.Policy.get, p)
	local row = { paidRandomRestricted = true, ok = false }
	if ok and type(info) == "table" and type(info.ArePaidRandomItemsRestricted) == "boolean" then
		row = { paidRandomRestricted = info.ArePaidRandomItemsRestricted, ok = true }
		cache[p] = row
	end
	return row
end

function Policy.paidRandomRestricted(p: Player): boolean
	return Policy.get(p).paidRandomRestricted
end

function Policy.start()
	Players.PlayerAdded:Connect(function(p)
		task.spawn(Policy.get, p)
	end)
	for _, p in Players:GetPlayers() do
		task.spawn(Policy.get, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		cache[p] = nil
	end)
end

return Policy
