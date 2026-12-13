-- Wraps every request handler (m2-spec §11). Checks, in order:
--   C1 rate limit, C2 argument count and types, C3 caller in the roster, C4 match state.
-- Then the handler runs. Every refusal is logged once: forged ones with warn, normal ones with print.
-- Handlers return ok, code?, detail?, text?. Guard returns ok, code, text to the caller.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
-- Who the caller is and whether it may call: set by the scene that owns the remotes
-- (Match/Guard sets them to the roster). Core never requires Match or Lobby (m4-spec 3.2).
local Roster = {
	userId = function(entry: Instance): number
		if entry:IsA("Player") then
			return entry.UserId
		end
		return entry:GetAttribute("UserId") or 0 -- Studio bots
	end,
	has = function(_entry: Instance): boolean
		return true
	end,
}

local Guard = {}

Guard.FORGED = {
	RATE = true,
	BAD_ARGS = true,
	NOT_IN_MATCH = true,
	UNKNOWN_UNIT = true,
	UNKNOWN_TOWER = true,
	UNKNOWN_GATE = true,
	NOT_OWNER = true,
	BAD_KIND = true,
	BAD_MAP = true,
	BAD_DIFF = true,
	NOT_LEADER = true,
	BAD_TARGET = true,
	NO_INVITE = true,
	LOCKED = true,
	-- M7 (m7-spec 13.2): the Orders and Ranks panels cannot build these
	NO_ORDER = true,
	BAD_BOARD = true,
	BAD_SCOPE = true,
	BAD_KEY = true,
	BAD_TICKET = true,
	-- M5 (m5-spec 11.1): the panels cannot build these
	NOT_OWNED = true,
	DUPLICATE = true,
	BAD_SCROLL = true,
	-- M6 (m6-spec 10.1): the Forge panel cannot build these
	BAD_GEAR = true,
	BAD_SLOT = true,
	WRONG_ELEMENT = true,
	-- M7 (m7-spec 13.2): no panel button can build these
	BAD_TRACK = true,
	BAD_ART = true,
	BAD_NAME = true,
	-- M7 (m7-spec 13.1): the panels and the feed cannot build these
	BAD_LOOK = true,
	NOT_FOR_SALE = true,
	SELF = true,
	-- M7 market (m7-spec 13.2): no button can send these
	BAD_BOOST = true,
}

-- Short lines for the toast. `%d` takes the number in the detail when the handler gives one.
Guard.TEXT = {
	RATE = "Slow down",
	BAD_ARGS = "Bad request",
	NOT_IN_MATCH = "Not in this match",
	BAD_STATE = "Not right now",
	UNKNOWN_UNIT = "Unknown unit",
	UNKNOWN_TOWER = "Unknown unit",
	UNKNOWN_GATE = "Unknown gate",
	GATE_CHANGED = Strings["code.GATE_CHANGED"],
	NOT_OWNER = "Not your unit",
	OUT_OF_BOUNDS = "Out of bounds",
	ON_PATH = "Can't place on the path",
	TOO_CLOSE = "Too close to another unit",
	BLOCKED = "Something is in the way", -- also MapArtData blockers (m3-spec 4.2)
	GONE_TOWER = "That unit is gone",
	NO_TEMPLATE = "This ninja is not ready yet",
	TOTAL_CAP = Strings["code.TOTAL_CAP"],
	FIELD_CAP = Strings["code.FIELD_CAP"],
	NO_COINS = "Short on coins",
	-- Moving ninjas (MV-1). The waits send their own text with the seconds left.
	MOVING = Strings["code.MOVING"],
	MOVE_WAIT = Strings["move.wait"]:format(1),
	FLAG_WAIT = Strings["move.wait"]:format(1),
	OFF_ROAD = Strings["code.OFF_ROAD"],
	NO_NINJAS = Strings["code.NO_NINJAS"],
	NO_ROOM = Strings["code.NO_ROOM"],
	MAX_LEVEL = "Max level",
	BAD_KIND = "Bad request",
	VOTE_CLOSED = "No vote open",
	NO_PROFILE = "Still loading your clan",
	BAD_KEY = "Bad request",
	ALREADY_VOTED = "Already voted",
	-- Lobby (m4-spec 5.5).
	IN_PARTY = "Already in a party",
	NOT_IN_PARTY = "Not in a party",
	NOT_LEADER = "Only the leader can do that",
	PARTY_FULL = "Party is full",
	FRIENDS_ONLY = "Friends only",
	LEAVING = "This party is leaving",
	NOT_READY = "Not everyone is ready",
	NO_TRAVEL = "Can't start a mission right now",
	LOCKED = "Locked",
	BAD_MAP = "Bad request",
	BAD_DIFF = "Bad request",
	BAD_TARGET = "Can't invite that player",
	NO_INVITE = "That invite has expired",
	-- M5 (m5-spec 9.6)
	NO_KOBAN = "Not enough koban",
	STALE_SCROLL = "The scroll has changed",
	BUSY = "One call at a time",
	EMPTY_SQUAD = "Your squad needs at least one ninja.",
	NO_STARTER = Strings["code.NO_STARTER"],
	NOT_OWNED = "You do not have that ninja",
	DUPLICATE = "A ninja can only be in the squad once",
	BAD_SCROLL = "That scroll is not open",
	-- M6 (m6-spec 10.1)
	BAD_GEAR = "Bad request",
	BAD_SLOT = "Bad request",
	WRONG_ELEMENT = "That gear fits another element",
	GEAR_CAP = "Your forge is full",
	NO_MATS = "Short on materials",
	MAX_TEMPER = "Already at +5",
	-- M7 (m7-spec 13.1)
	BAD_TRACK = "Bad request",
	BAD_ART = "Bad request",
	BAD_NAME = "Bad request",
	NO_MARKS = "Not enough Oath Marks",
	MAXED = "Already at the top",
	LOW_LEVEL = "Clan Level 20 needed",
	STALE = "That has changed. Look again",
	-- M7 boosts (m7-spec 13.1)
	BAD_BOOST = "Bad request",
	NO_CHARGE = "No charges left",
	ALREADY_LIT = "A teammate already lit that one",
	MAX_TIME = "Lit for two hours already",
	NOT_LIVE = "Not in the market yet",
	OWNED = "You already have that",
	BANK_FULL = "Your stores are full",
	POLICY = "Not available for your account",
	RESTRICTED = "Calls are not open for your account",
	NOT_RESTRICTED = "Use CALL for gates",
	EMPTY_RACK = "Your rack needs at least one gate.",
	ERROR = "Something went wrong. Nothing was spent.",
	-- M7 Gift, Orders, inbox and Ranks (m7-spec 13.2)
	NOT_YET = "Come back tomorrow",
	CLAIMED = "Already claimed",
	NOT_DONE = "Not done yet",
	DONE = "That Order is already done",
	NO_ORDER = "Bad request",
	NO_REROLL = "No rerolls left today",
	NO_ITEM = "Nothing to claim",
	BAD_BOARD = "Bad request",
	BAD_SCOPE = "Bad request",
}

Guard.roster = Roster
-- Core/Telemetry listens here (m7-spec 15). watch(entry, remote, args) runs before a handler
-- that passed every check and may return done(ok, data). onForged runs after a forged refusal.
Guard.watch = nil :: any
Guard.onForged = nil :: any
-- C3 for remotes outside the match (m4-spec 5.5): the caller has a loaded profile. Boot points it at Save.
Guard.ready = function(_entry: Instance): boolean
	return true
end

Guard.log = {} -- last 200: { level, t, userId, remote, code, detail }
Guard.logged = 0 -- every entry ever logged; checks count growth on this, the log is capped
Guard.counts = {} -- [code] = n, for this match
Guard.state = function(): string
	return workspace:GetAttribute("MatchState") or ""
end

local LOG_MAX = 200
local buckets = setmetatable({}, { __mode = "k" }) -- [entry] = { tokens, at }
local lastLog = setmetatable({}, { __mode = "k" }) -- [entry] = { [remote .. code] = time of the last logged line }

local function now(): number
	return os.clock()
end

local function record(entry: Instance, remote: string, code: string, detail: string?)
	Guard.counts[code] = (Guard.counts[code] or 0) + 1
	local forged = Guard.FORGED[code] == true
	if forged then
		entry:SetAttribute("Forged", (entry:GetAttribute("Forged") or 0) + 1)
	end
	-- Output gets one line per player, remote and code each second (RATE is also kept out
	-- of the log past that). Guard.counts and Guard.log still see every other refusal.
	local seen = lastLog[entry]
	if not seen then
		seen = {}
		lastLog[entry] = seen
	end
	local key = remote .. code
	local quiet = seen[key] ~= nil and now() - seen[key] < 1
	if quiet and code == "RATE" then
		return
	end
	if not quiet then
		seen[key] = now()
	end
	local t = math.floor(workspace.DistributedGameTime * 10 + 0.5) / 10
	local uid = Roster.userId(entry)
	local item = { level = if forged then "forged" else "info", t = t, userId = uid, remote = remote, code = code, detail = detail or "" }
	table.insert(Guard.log, item)
	Guard.logged += 1
	if #Guard.log > LOG_MAX then
		table.remove(Guard.log, 1)
	end
	if quiet then
		return
	end
	local line = `[refuse] {item.level} t={t} user={uid} remote={remote} code={code} detail={item.detail}`
	if forged then
		warn(line)
		if Guard.onForged then
			pcall(Guard.onForged, entry, remote, code)
		end
	else
		print(line)
	end
end

local function rateOk(entry: Instance): boolean
	local cfg = Config.RATE_LIMIT
	local b = buckets[entry]
	local t = now()
	if not b then
		b = { tokens = cfg.burst, at = t }
		buckets[entry] = b
	end
	b.tokens = math.min(cfg.burst, b.tokens + (t - b.at) * cfg.perSecond)
	b.at = t
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

-- Logs a refusal that did not come through a remote (arrival checks, m4-spec 9.3).
Guard.note = record

-- The entry left: drop its rate bucket and log times.
function Guard.forget(entry: Instance)
	buckets[entry] = nil
	lastLog[entry] = nil
end

-- Review M7: the lobby has no roster, so every player is forgotten on leave here too.
game:GetService("Players").PlayerRemoving:Connect(function(p)
	Guard.forget(p)
end)

-- Entries Guard holds state for (the lobby memory check reads it).
function Guard.size(): number
	local n = 0
	for _ in buckets do
		n += 1
	end
	for e in lastLog do
		if not buckets[e] then
			n += 1
		end
	end
	return n
end

-- Debug.call refills before each call so scripted tests do not trip the limit.
function Guard.refill(entry: Instance)
	buckets[entry] = nil
end

local function finite(n: number): boolean
	return n == n and n ~= math.huge and n ~= -math.huge
end

local function argOk(v: any, want: string): boolean
	if string.find(want, "|", 1, true) then -- a union such as "boolean|number"
		for _, w in string.split(want, "|") do
			if argOk(v, w) then
				return true
			end
		end
		return false
	end
	-- "string64": a string under 64 characters (GUIDs are 36).
	local cap = 32
	local n = string.match(want, "^string(%d+)$")
	if n then
		want, cap = "string", tonumber(n) :: number
	end
	local t = typeof(v)
	if t ~= want then
		return false
	end
	if t == "number" then
		return finite(v)
	elseif t == "Vector3" then
		return finite(v.X) and finite(v.Y) and finite(v.Z)
	elseif t == "string" then
		return #v < cap
	end
	return true
end

local function textFor(code: string, text: string?): string
	return text or Guard.TEXT[code] or code
end

-- opts: { args = { typeName }, states = { [state] = true }?, member = false?, profile = true? }.
-- member false skips C3's roster check (lobby and core remotes); profile true checks a loaded
-- profile instead (NO_PROFILE). A type may be a union: "boolean|number".
-- Returns handler(entry, ...) -> ok, code, text, data (on a refusal data is the handler's fifth value).
function Guard.wrap(remote: string, opts, fn)
	return function(entry: Instance, ...)
		local n = select("#", ...)
		local args = { ... }
		if not rateOk(entry) then
			record(entry, remote, "RATE", nil)
			return false, "RATE", textFor("RATE")
		end
		if n > #opts.args then
			record(entry, remote, "BAD_ARGS", `{n} args, want {#opts.args}`)
			return false, "BAD_ARGS", textFor("BAD_ARGS")
		end
		for i, want in opts.args do
			if not argOk(args[i], want) then
				local v = args[i]
				local shown = if typeof(v) == "string" then `string({#v})` elseif typeof(v) == want then `{want} not finite or too long` else typeof(v)
				record(entry, remote, "BAD_ARGS", `arg {i} {shown}, want {want}`)
				return false, "BAD_ARGS", textFor("BAD_ARGS")
			end
		end
		if opts.member ~= false and not Roster.has(entry) then
			record(entry, remote, "NOT_IN_MATCH", nil)
			return false, "NOT_IN_MATCH", textFor("NOT_IN_MATCH")
		end
		if opts.profile and not Guard.ready(entry) then
			record(entry, remote, "NO_PROFILE", nil)
			return false, "NO_PROFILE", textFor("NO_PROFILE")
		end
		local st = Guard.state()
		if opts.states and not opts.states[st] then
			record(entry, remote, "BAD_STATE", `state {st}`)
			return false, "BAD_STATE", textFor("BAD_STATE")
		end
		local done = nil
		if Guard.watch then
			local watching, result = pcall(Guard.watch, entry, remote, args)
			done = if watching then result else nil
		end
		local ok, code, detail, text, data = fn(entry, table.unpack(args, 1, #opts.args))
		if done then
			local fine, err = pcall(done, ok, data)
			if not fine then
				warn(`[telemetry] {remote}: {err}`)
			end
		end
		if ok then
			return true, nil, nil, data -- M5: a handler may return data as its fifth value
		end
		code = code or "BAD_ARGS"
		record(entry, remote, code, detail)
		return false, code, textFor(code, text), data
	end
end

function Guard.reset()
	table.clear(Guard.counts)
end

return Guard
