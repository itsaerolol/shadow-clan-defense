--!strict
-- BadgeService (m7-spec 9.5). Keys and ids live in Shared.Products. Id 0 does nothing.
local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Shared.Products)

local Badges = {}

function Badges.award(player: any, key: string)
	local id = Products.BADGES[key]
	if not id or id == 0 or typeof(player) ~= "Instance" or not player:IsA("Player") then
		return
	end
	local userId = (player :: Player).UserId
	task.spawn(function()
		local ok, err = pcall(function()
			BadgeService:AwardBadgeAsync(userId, id)
		end)
		if not ok then
			warn(`[badges] {key}: {err}`)
		end
	end)
end

return Badges
