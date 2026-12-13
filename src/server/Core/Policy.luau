-- Policy info per player (m5-spec 6.8), cached. M5 has no paid path and does not act on it; any
-- future paid random item must check `paidRandomRestricted` first. Never errors.
local Players = game:GetService("Players")
local Services = require(script.Parent.Services)

local Policy = {}

local cache: { [Player]: { paidRandomRestricted: boolean, ok: boolean } } = setmetatable({}, { __mode = "k" }) :: any

-- Looks the player up once. On failure the answer is "restricted" (the safe side) and ok = false.
function Policy.get(p: Player): { paidRandomRestricted: boolean, ok: boolean }
	-- The mock can be changed by a check at any time, so only real answers are kept.
	local hit = not Services.mock.rest and cache[p]
	if hit then
		return hit
	end
	local ok, info = pcall(Services.Policy.get, p)
	local row = { paidRandomRestricted = true, ok = false }
	if ok and type(info) == "table" then
		row = { paidRandomRestricted = info.ArePaidRandomItemsRestricted == true, ok = true }
	end
	cache[p] = row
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
