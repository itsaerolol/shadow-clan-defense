--!strict
-- Real friends and invites (m4-spec 5.2, 7.1; R14, R23). Callers wrap isFriend in pcall.
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")

local Social = {}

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
