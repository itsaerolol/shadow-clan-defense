-- The team feed log (m7-spec 11) and Thanks (9.2). Core knows no scene: the lobby and the match
-- each say who a player's team is (Feed.teams), and post lines here.
--   Feed.post(kind, userId, args)   userId is who the line is about: the buyer of a boost.
--     "boost"  { boost = id, minutes = n }   on lighting, and at match start
--     "bought" { boost = id, n = count }     on a boost receipt
-- Returns the line's seq, or nil when it was dropped.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = require(ReplicatedStorage.Shared.Feed)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Boosts = require(script.Parent.Boosts)
local Receipts = require(script.Parent.Market.Receipts)
local Guard = require(script.Parent.Guard)
local Remotes = require(script.Parent.Remotes)
local Save = require(script.Parent.Save)

local Feed = {}

-- [scene] = fn(userId) -> entries (players and Studio bots), team key
Feed.teams = {} :: { [string]: (number) -> ({ Instance }, string) }
-- Studio bots carry no Scene attribute: the match says whether a user id is on its roster.
Feed.inMatch = function(_userId: number): boolean
	return false
end
-- Called when a boost line is posted, so the HUD chip updates at once.
Feed.onBoost = function() end
Feed.sent = {} :: { any } -- newest last, at most Shared.KEEP (checks read it)
-- Orders count a thanks here (the Clan Path `thanked` event). fn(profile)
Feed.onThanked = function(_profile: any) end

local seq = 0
local lines: { [number]: any } = {} -- [seq] = line, for Thanks
local windows: { [string]: { number } } = {} -- [team] = send times
local queues: { [string]: { any } } = {}

local function entryOf(userId: number): Instance?
	local profile = Save.main and Save.main.profiles[userId]
	return Players:GetPlayerByUserId(userId) or (profile and profile.entry) or nil
end

-- Everyone who sees a line about `userId`, and the key its rate limit runs on.
local function teamOf(userId: number): ({ Instance }, string)
	local e = entryOf(userId)
	local scene = e and (e:GetAttribute("Scene") or (if Feed.inMatch(userId) then "Match" else "Lobby"))
	local fn = scene and Feed.teams[scene]
	if fn then
		return fn(userId)
	end
	return if e then { e } else {}, `solo:{userId}`
end

local function recent(team: string): number
	local w = windows[team] or {}
	windows[team] = w
	local now = os.clock()
	while w[1] and now - w[1] >= Shared.RATE_SECONDS do
		table.remove(w, 1)
	end
	return #w
end

local remote: RemoteEvent

local function send(line: any, members: { Instance })
	table.insert(windows[line.team], os.clock())
	table.insert(Feed.sent, line)
	while #Feed.sent > Shared.KEEP do
		table.remove(Feed.sent, 1)
	end
	local wire = { seq = line.seq, kind = line.kind, userId = line.userId, args = line.args, thanks = line.kind == "boost" }
	for _, e in members do
		if e:IsA("Player") and e.Parent then
			remote:FireClient(e, wire)
		end
	end
end

local function drain(team: string)
	local q = queues[team]
	while q and q[1] do
		if recent(team) >= Shared.RATE_LINES then
			local first = windows[team][1]
			task.delay(Shared.RATE_SECONDS - (os.clock() - first) + 0.05, drain, team)
			return
		end
		local item = table.remove(q, 1)
		item.line.t = os.clock() -- thanks runs from when the line was shown
		send(item.line, item.members)
	end
	queues[team] = nil
end

function Feed.post(kind: string, userId: number, args: any?): number?
	if not table.find(Shared.KINDS, kind) then
		warn(`[feed] unknown kind {kind}`)
		return nil
	end
	Feed.start()
	local members, team = teamOf(userId)
	if kind == "boost" then
		task.defer(Feed.onBoost)
	end
	seq += 1
	local line = { seq = seq, kind = kind, userId = userId, args = args or {}, team = team, t = os.clock(), thanked = {} }
	local full = recent(team) >= Shared.RATE_LINES or queues[team] ~= nil
	if full and kind == "thanks" then
		return nil
	end
	lines[seq] = line
	for old in lines do
		if old <= seq - 100 then
			lines[old] = nil
		end
	end
	if not full then
		send(line, members)
		return seq
	end
	local q = queues[team]
	if not q then
		q = {}
		queues[team] = q
		task.defer(drain, team)
	end
	if #q >= Shared.QUEUE_MAX then
		return nil
	end
	table.insert(q, { line = line, members = members })
	return seq
end

-- A new match: the old team's lines and limits are gone.
function Feed.clear()
	table.clear(lines)
	table.clear(windows)
	table.clear(queues)
end

-- FeedThanks(seq): one tap per line per player, never your own.
local function thanks(entry: Instance, n: number): (boolean, string?, string?, string?)
	local line = if n == math.floor(n) then lines[n] else nil
	local uid = Save.userIdOf(entry)
	local _, mine = teamOf(uid)
	if not line or line.kind ~= "boost" or line.team ~= mine or os.clock() - line.t > Shared.THANKS_SECONDS then
		return false, "NO_LINE", `seq {n}`, Strings["code.NO_LINE"]
	end
	if line.userId == uid then
		return false, "SELF", `seq {n}`, Strings["code.SELF"]
	end
	if line.thanked[uid] then
		return false, "DONE", `seq {n}`, Strings["code.DONE"]
	end
	line.thanked[uid] = true
	local buyer = Save.main.profiles[line.userId]
	if buyer then
		local stats = buyer.data.progress.stats
		stats.thanked = (stats.thanked or 0) + 1
		Save.main:touch(buyer)
		local ok, err = pcall(Feed.onThanked, buyer)
		if not ok then
			warn(`[feed] onThanked: {err}`)
		end
	end
	Feed.post("thanks", uid, { to = line.userId })
	return true
end

Feed.handler = Guard.wrap("FeedThanks", { args = { "number" }, member = false, profile = true }, thanks)

local started = false
function Feed.start()
	if started then
		return
	end
	started = true
	remote = Remotes.event("TeamFeed")
	-- A boost lit (BoostLight), and one bought while in a party or match (a receipt).
	table.insert(Boosts.onLit, function(profile: any, id: string, _entry: Instance)
		Feed.post("boost", profile.userId, { boost = id, minutes = math.ceil(Boosts.left(profile.data, id) / 60) })
	end)
	table.insert(Receipts.onGranted, function(profile: any, _key: string, got: any, _entry: Instance?)
		for id, n in (got and got.boosts) or {} do
			Feed.post("bought", profile.userId, { boost = id, n = n })
		end
	end)
	Remotes.func("FeedThanks").OnServerInvoke = function(player, ...)
		local ok, code, text = Feed.handler(player, ...) -- all of them: extras are BAD_ARGS (FG1)
		return ok, code, text
	end
end

return Feed
