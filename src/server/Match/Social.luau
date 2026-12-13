-- What a win sets off besides the reward (m7-spec 9.3, 9.5): the inviter's mail on a new
-- member's first win, and the badges.
local Core = script.Parent.Parent.Core
local Mail = require(Core.Mail)
local Badges = require(Core.Badges)
local Save = require(Core.Save)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Referral = require(ReplicatedStorage.Shared.Referral)
local Progression = require(script.Parent.Progression)

local Social = {}

local function won(e: Instance)
	local prof = Save.of(e)
	if not prof then
		return
	end
	Badges.check(e)
	local data = prof.data
	local by = data.social.referredBy or 0
	if by <= 0 or data.flags.refSent then
		return
	end
	-- Marked in the grant's frame, so its checkpoint carries it. A failed send clears it again
	-- and the next win tries once more; the mail id stops a double.
	data.flags.refSent = true
	task.spawn(function()
		if not Mail.send(by, `ref_{prof.userId}`, "referral", Referral.REFERRAL) then
			data.flags.refSent = nil
		end
	end)
end

local started = false
function Social.start()
	if started then
		return
	end
	started = true
	local grant = Progression.grant
	Progression.grant = function(e: Instance, isWin: boolean, playtime: number?)
		local result, why = grant(e, isWin, playtime)
		if result and isWin then
			local ok, err = pcall(won, e)
			if not ok then
				warn(`[social] win: {err}`)
			end
		end
		return result, why
	end
end

return Social
