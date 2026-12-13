-- The team feed (m7-spec 11): the numbers and the sentences. Pure data: the server sends
-- { seq, kind, userId, args } and each client writes the line with its own display names.
local Strings = require(script.Parent.Strings)
local Boosts = require(script.Parent.Boosts)
local Islands = require(script.Parent.Islands)
local Difficulties = require(script.Parent.Difficulties)

local Feed = {}

Feed.KINDS = { "banner", "friends", "boost", "patron", "bought", "thanks", "first_clear", "level" }
Feed.RATE_LINES = 4 -- per team ...
Feed.RATE_SECONDS = 10 -- ... per this many seconds. Past it, thanks are dropped, the rest wait.
Feed.QUEUE_MAX = 12
Feed.THANKS_SECONDS = 120 -- a boost line can be thanked this long
Feed.SHOWN = 3 -- lines on screen
Feed.LIFE = 6 -- seconds before a line fades
Feed.KEEP = 20 -- lines the checks can read back

-- "Whole team: XP +50%" for a boost id.
local EFFECT = { drum = "feed.effect.drum", wind = "feed.effect.wind", bell = "feed.effect.bell" }

local function mapName(id: string): string
	local row = Islands.get(id) -- a map id is its main island's id
	return if row then row.name else id
end

local function diffName(id: string): string
	local row = Difficulties.byId[id]
	return if row then row.name else id
end

-- line: { kind, userId, args }. nameOf: user id -> display name. Returns nil for a kind or
-- arguments this client does not know.
function Feed.text(line: any, nameOf: (number) -> string): string?
	local a = line.args or {}
	local who = nameOf(line.userId or 0)
	local kind = line.kind
	if kind == "banner" then
		return string.format(Strings["feed.banner"], a.steel or 0, a.gates or 0, a.chest or 0, a.ceiling or 0)
	elseif kind == "friends" then
		return string.format(Strings["feed.friends"], who, nameOf(a.other or 0), a.percent or 10)
	elseif kind == "boost" then
		local boost = Boosts.byId[a.boost or ""]
		if not boost then
			return nil
		end
		return string.format(Strings["feed.boost"], who, boost.name, Strings[EFFECT[boost.id]] or "", a.minutes or Boosts.MINUTES)
	elseif kind == "patron" then
		return string.format(Strings["feed.patron"], who)
	elseif kind == "bought" then
		local boost = Boosts.byId[a.boost or ""]
		if not boost then
			return nil
		end
		return string.format(Strings["feed.bought"], who, a.n or 1, if (a.n or 1) == 1 then boost.name else boost.name .. "s")
	elseif kind == "thanks" then
		return string.format(Strings["feed.thanks"], who, nameOf(a.to or 0))
	elseif kind == "first_clear" then
		return string.format(Strings["feed.firstClear"], mapName(a.map or ""), diffName(a.difficulty or ""))
	elseif kind == "level" then
		return string.format(Strings["feed.level"], who, a.level or 1)
	end
	return nil
end

return Feed
