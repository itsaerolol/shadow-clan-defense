--!strict
-- Trims a Hits batch to Config.FX_BATCH.maxHits (m3 review M1): strong hits first, newest first,
-- then the newest of the rest. Entries are { pos, amount, matchup, element, oniId }.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local HitBatch = {}

function HitBatch.trim(batch: { any }): { any }
	local max = Config.FX_BATCH.maxHits
	if #batch <= max then
		return batch
	end
	local keep, rest = {}, {}
	for i = #batch, 1, -1 do -- newest first
		local h = batch[i]
		if h[3] == "strong" and #keep < max then
			table.insert(keep, h)
		else
			table.insert(rest, h)
		end
	end
	for _, h in rest do
		if #keep >= max then
			break
		end
		table.insert(keep, h)
	end
	return keep
end

return HitBatch
