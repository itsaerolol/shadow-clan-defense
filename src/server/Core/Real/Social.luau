--!strict
-- Real friends and invites (m4-spec 5.2, 7.1; R14, R23). Callers wrap isFriend in pcall.
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local UserService = game:GetService("UserService")

local Social = {}

-- M7: up to 200 friend ids. Throws as the web call does.
function Social.friends(userId: number): { number }
	local out = {}
	local pages = Players:GetFriendsAsync(userId)
	while true do
		for _, f in pages:GetCurrentPage() do
			table.insert(out, f.Id)
		end
		if pages.IsFinished or #out >= 200 then
			break
		end
		pages:AdvanceToNextPageAsync()
	end
	return out
end

-- Display names by user id. Ids Roblox does not know are left out. Throws.
function Social.names(ids: { number }): { [number]: string }
	local out = {}
	for _, info in UserService:GetUserInfosByUserIdsAsync(ids) do
		out[info.Id] = info.DisplayName
	end
	return out
end

function Social.isFriend(a: number, b: number): boolean
	local pa = Players:GetPlayerByUserId(a)
	if pa then
		return pa:IsFriendsWithAsync(b)
	end
	local pb = Players:GetPlayerByUserId(b)
	if pb then
		return pb:IsFriendsWithAsync(a)
	end
	return false
end

function Social.canInvite(player: Player): boolean
	local ok, can = pcall(function()
		return SocialService:CanSendGameInviteAsync(player)
	end)
	return ok and can == true
end

function Social.promptInvite(player: Player, launchData: string): boolean
	if not Social.canInvite(player) then
		return false
	end
	local options = Instance.new("ExperienceInviteOptions")
	options.LaunchData = launchData
	local ok = pcall(function()
		SocialService:PromptGameInvite(player, options)
	end)
	return ok
end

return Social
