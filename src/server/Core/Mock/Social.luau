--!strict
-- Mock friends (m4-spec 6.5): a table of pairs. failing(true) makes every check throw, as a
-- web call can.
local Social = { failingAll = false }
local pairsOf: { [string]: boolean } = {}

local function key(a: number, b: number): string
	return if a < b then `{a}:{b}` else `{b}:{a}`
end

function Social.isFriend(a: number, b: number): boolean
	if Social.failingAll then
		error("mock friend check failed", 0)
	end
	return pairsOf[key(a, b)] == true
end

function Social.setFriends(a: number, b: number, on: boolean)
	pairsOf[key(a, b)] = if on then true else nil
end

function Social.failing(on: boolean)
	Social.failingAll = on
end

function Social.canInvite(_player: Player): boolean
	return false -- the Roblox invite prompt needs a published place
end

function Social.promptInvite(_player: Player, _launchData: string): boolean
	return false
end

function Social.reset()
	table.clear(pairsOf)
	Social.failingAll = false
end

return Social
