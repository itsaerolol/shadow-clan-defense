-- Arrival on the match server (m4-spec 9.1 steps 6 and 7, 9.3, 9.5). Checks A1 to A7 on every
-- ticket, starts the match from the first valid one, waits for the team, then settles the
-- difficulty from the leader's own profile. Also the way back: RETURN, and the 90 s auto return.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Islands = require(ReplicatedStorage.Shared.Islands)
local Difficulties = require(ReplicatedStorage.Shared.Difficulties)
local Progress = require(ReplicatedStorage.Shared.Progress)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Core = script.Parent.Parent.Core
local Services = require(Core.Services)
local Guard = require(Core.Guard)
local Remotes = require(Core.Remotes)
local Save = require(Core.Save)
local Scene = require(Core.Scene)
local Travel = require(Core.Travel)
local Rejoin = require(Core.Rejoin)
local Roster = require(script.Parent.Roster)
local Waves = require(script.Parent.Waves)

local C = Config.TRAVEL
local Arrival = {}
Arrival.ticket = nil :: any -- this server's ticket (A3)
Arrival.studioDefault = RunService:IsStudio() -- A7: Studio with no ticket plays a solo default
Arrival.gathering = false
Arrival.refused = {} :: { any } -- last 20: { userId, why }

-- Match/Muster listens: who landed, and when the team is gathered.
Arrival.onArrived = function(_entry: Instance) end
Arrival.onGathered = function() end

local Toast = Remotes.event("Toast")

local function refuse(entry: Instance, why: string, forged: boolean)
	table.insert(Arrival.refused, { userId = Travel.userIdOf(entry), why = why })
	if #Arrival.refused > 20 then
		table.remove(Arrival.refused, 1)
	end
	if forged then
		Guard.note(entry, "Arrival", "BAD_TICKET", why)
	else
		print(`[arrival] sent back user={Travel.userIdOf(entry)} {why}`)
	end
	-- Review M5: out of the roster at once (no vote, no seat, no pay) and kept out until it leaves.
	entry:SetAttribute("Refused", true)
	Roster.remove(entry)
	task.defer(function()
		local n = Travel.toLobby({ entry }, { v = 1, kind = "refused" })
		if n == 0 and entry:IsA("Player") and entry.Parent and entry:GetAttribute("Scene") == "Match" then
			(entry :: Player):Kick(Strings["travel.refused"] or "That match is closed")
		end
	end)
	return false
end

local function shortString(v: any): boolean
	return type(v) == "string" and #v > 0 and #v < 64
end

local function whole(v: any): boolean
	return type(v) == "number" and v == v and v % 1 == 0 and math.abs(v) < 2 ^ 53
end

-- A2: the shape of a ticket. Returns ok, why.
function Arrival.valid(t: any): (boolean, string?)
	if type(t) ~= "table" then
		return false, "not a table"
	end
	if t.v ~= 1 then
		return false, "version"
	end
	for _, k in { "id", "map", "diff" } do
		if not shortString(t[k]) then
			return false, `field {k}`
		end
	end
	if t.party ~= nil and not (type(t.party) == "string" and #t.party < 64) then
		return false, "field party"
	end
	if t.island ~= nil and not shortString(t.island) then
		return false, "field island"
	end
	if t.mode ~= nil and t.mode ~= "endless" then
		return false, "field mode"
	end
	if t.from ~= nil and not (type(t.from) == "string" and #t.from < 64) then
		return false, "field from"
	end
	if not whole(t.leader) then
		return false, "field leader"
	end
	local m = t.members
	if type(m) ~= "table" then
		return false, "members"
	end
	local n = 0
	for _ in m do
		n += 1
	end
	if n < 1 or n > 4 or n ~= #m then
		return false, `members {n}`
	end
	for _, uid in m do
		if not whole(uid) then
			return false, "member id"
		end
	end
	return true, nil
end

-- The ticket out of join data: the real GetJoinData has it in TeleportData, the mock stores it bare.
local function ticketOf(data: any): (any, any)
	if type(data) == "table" and data.TeleportData ~= nil then
		return data.TeleportData, data
	end
	if type(data) == "table" and next(data) == nil then
		return nil, nil
	end
	return data, nil
end

-- Somebody is in the running match: a player, or a lobby bot that travelled (M2 test bots do not count).
-- Reads Scene, not roster membership: the roster follows Scene a frame later (deferred signals).
function Arrival.occupied(): boolean
	for _, e in Roster.list do
		if e:GetAttribute("Scene") == "Match" then
			return true
		end
	end
	return false
end

-- The stale-ticket test in check: the arriving entry never counts against itself. Mock travel
-- flips Scene to Match before the check runs, so the traveller is already rostered then.
-- Counting him would keep the last match's ticket and refuse every fresh trip after a lobby
-- return as "another ticket".
local function occupiedPast(entry: Instance): boolean
	for _, e in Roster.list do
		if e ~= entry and e:GetAttribute("Scene") == "Match" then
			return true
		end
	end
	return false
end

local function matchSpawn(): CFrame
	for _, s in workspace:GetChildren() do
		if s:IsA("SpawnLocation") then
			return s.CFrame + Vector3.new(0, 4, 0)
		end
	end
	return CFrame.new(0, 6, 20)
end

local function entryFor(uid: number): Instance?
	for _, e in Roster.list do
		if Roster.userId(e) == uid then
			return e
		end
	end
	return nil
end

-- A6, once the leader's profile is in: the leader must have the difficulty unlocked on the map.
-- A6b first (m6-spec 10.1): the map itself must be open, else the highest open map by order.
local function settleDifficulty(t: any)
	local leader = entryFor(t.leader)
	local prof = leader and Save.of(leader)
	if not prof then
		return
	end
	if not Progress.mapOpen(prof.data.progress.maps, t.island) then
		local best = Progress.furthest(prof.data.progress.maps)
		local island = Islands.get(best) :: any
		Guard.note(leader :: Instance, "Arrival", "BAD_TICKET", `island {t.island} locked, now {best}`)
		t.island = best
		if island.map ~= t.map then
			t.map = island.map
			Arrival.loadMap(t.map)
			workspace:SetAttribute("MapId", t.map)
		end
		workspace:SetAttribute("IslandId", best)
		Waves.reset()
		for _, e in Roster.list do
			if e:IsA("Player") then
				Toast:FireClient(e, "team", string.format(Strings["map.fallback"], island.name))
			end
		end
	end
	local d = Difficulties.get(workspace:GetAttribute("Difficulty"))
	if d and Progress.unlocked(prof.data.progress.maps, t.island, d) then
		return
	end
	local best = Difficulties.byId.normal
	for _, row in Difficulties.list do
		if Progress.unlocked(prof.data.progress.maps, t.island, row) then
			best = row
		end
	end
	Guard.note(leader :: Instance, "Arrival", "BAD_TICKET", `diff {d and d.id} locked, now {best.id}`)
	workspace:SetAttribute("Difficulty", best.id)
	for _, e in Roster.list do
		if e:IsA("Player") then
			Toast:FireClient(e, "info", string.format(Strings["travel.lowered"] or "Playing on %s", best.name))
		end
	end
end

-- 9.1 step 7: the vote waits for every ticket member (arrived and loaded) or gatherSeconds.
local gatherToken = 0
local function gather(t: any)
	gatherToken += 1
	local token = gatherToken
	Arrival.gathering = true
	Waves.gathering = true
	workspace:SetAttribute("Gathering", true) -- the vote card greys READY (review M1)
	Waves.hold = true
	task.spawn(function()
		local ends = Services.Clock.now() + C.gatherSeconds
		local settled = false
		while token == gatherToken do
			local all = true
			for _, uid in t.members do
				local e = entryFor(uid)
				if not (e and Save.of(e)) then
					all = false
				end
			end
			if not settled then
				local leader = entryFor(t.leader)
				if leader and Save.of(leader) then
					settleDifficulty(t)
					settled = true
				end
			end
			if (all and settled) or Services.Clock.now() >= ends then
				break
			end
			task.wait(0.1)
		end
		if token ~= gatherToken then
			return
		end
		if not settled then
			settleDifficulty(t)
		end
		if Waves.state() == "Vote" then -- never rewrite the team size of a running wave (M2 rule)
			workspace:SetAttribute("TeamSize", math.clamp(Roster.count(), 1, 4))
		end
		Waves.hold = false
		Waves.gathering = false
		workspace:SetAttribute("Gathering", false)
		Arrival.gathering = false
		Arrival.onGathered() -- clan-map-spec 7.4: the pre-battle hold
	end)
end

-- A fresh match from the first valid ticket (the reserved server, 9.4).
Arrival.loadMap = function(_id: string): boolean -- set by Match/Start: builds the ticket's map
	return false
end
local function open(t: any)
	Arrival.ticket = t
	Arrival.loadMap(t.map)
	workspace:SetAttribute("Mode", t.mode or "") -- "endless" (EN-1); Waves.reset reads it
	workspace:SetAttribute("MapId", t.map)
	workspace:SetAttribute("Difficulty", if t.mode == "endless" then "normal" else t.diff)
	workspace:SetAttribute("IslandId", t.island)
	Waves.reset() -- Progression gives it a new MatchId
	gather(t)
end

-- Arrival narrows nothing for a returner; Match/Progression pays them the rest at the end.
Arrival.onRejoin = function(_entry: Instance) end

-- Every arriving player or travelling bot. false: refused and on the way back to the lobby.
function Arrival.check(entry: Instance, data: any): boolean
	local uid = Travel.userIdOf(entry)
	entry:SetAttribute("Refused", nil)
	local t, full = ticketOf(data)
	-- QL-1: a returner only ever joins the match they left, never starts one.
	local back = type(t) == "table" and t.rejoin == true
	if Arrival.ticket and not occupiedPast(entry) and not (back and t.id == Arrival.ticket.id) then
		Arrival.ticket = nil -- the last match emptied: this is a new server (9.5 "it closes on its own")
	end
	-- A1, published only: the same game, and a reserved server.
	if not RunService:IsStudio() then
		if full and full.SourceGameId ~= nil and full.SourceGameId ~= game.GameId then
			return refuse(entry, "other game", true)
		end
		if game.PrivateServerId == "" then
			return refuse(entry, "not a reserved server", false)
		end
	end
	-- A7: Studio with no ticket.
	if t == nil then
		if not Arrival.studioDefault then
			return refuse(entry, "no ticket", false)
		end
		if Arrival.ticket then
			t = Arrival.ticket
			if not table.find(t.members, uid) and #t.members < 4 then
				table.insert(t.members, uid)
			end
		else
			t = { v = 1, id = HttpService:GenerateGUID(false), party = "", map = Maps.first, diff = "normal", leader = uid, members = { uid }, from = "", t = os.time() }
		end
	end
	-- A2: shape.
	local ok, why = Arrival.valid(t)
	if not ok then
		return refuse(entry, `bad ticket: {why}`, true)
	end
	if back then
		local st = workspace:GetAttribute("MatchState")
		if not Arrival.ticket or Arrival.ticket.id ~= t.id or st == "Won" or st == "Lost" then
			return refuse(entry, "mission over", false)
		end
		Arrival.onRejoin(entry)
	end
	-- A3: one ticket per server.
	if Arrival.ticket and Arrival.ticket.id ~= t.id then
		return refuse(entry, "another ticket", true)
	end
	-- A4: on the list.
	if not table.find(t.members, uid) then
		return refuse(entry, "not a member", true)
	end
	-- A5: map and difficulty exist.
	if not Maps.get(t.map) or not Difficulties.get(t.diff) then
		Guard.note(entry, "Arrival", "BAD_TICKET", `map {t.map} diff {t.diff}`)
		t.map = if Maps.get(t.map) then t.map else Maps.first
		t.diff = if Difficulties.get(t.diff) then t.diff else "normal"
	end
	-- A5 (clan-map-spec 7.3): the island exists and sits on the ticket's map.
	local island = t.island ~= nil and Islands.get(t.island)
	if t.island ~= nil and not (island and island.map == t.map) then
		Guard.note(entry, "Arrival", "BAD_TICKET", `island {t.island} on {t.map}`)
		t.island = nil
	end
	t.island = t.island or (Islands.of(t.map) :: any).id
	if not Arrival.ticket then
		open(t)
	end
	-- In. Players go to the match spawn; a bot joins the roster by hand (players follow Scene).
	if entry:IsA("Player") then
		local char = (entry :: Player).Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if char and root then
			char:PivotTo(matchSpawn())
			root.AssemblyLinearVelocity = Vector3.zero
		end
	else
		entry:SetAttribute("Position", matchSpawn().Position)
		Roster.add(entry)
	end
	Arrival.onArrived(entry)
	return true
end

-- The hint a return carries (9.5): the lobby re-forms the party from it.
function Arrival.hint(): any
	local t = Arrival.ticket
	return {
		v = 1,
		kind = "return",
		party = t and t.party or "",
		members = t and t.members or {},
		leader = if t and table.find(t.members, t.leader) then t.leader else nil,
		island = workspace:GetAttribute("IslandId"),
		map = t and t.map or Maps.first,
		diff = workspace:GetAttribute("Difficulty") or "normal",
		mode = t and t.mode,
	}
end

-- Everyone who travelled here and is still in the match.
function Arrival.present(): { Instance }
	local out = {}
	for _, e in Roster.list do
		if e:GetAttribute("Scene") == "Match" then
			table.insert(out, e)
		end
	end
	return out
end

local function leaveEntry(e: Instance)
	if not e:IsA("Player") then
		Roster.remove(e)
	end
end

function Arrival.toLobby(entries: { Instance })
	local hint = Arrival.hint()
	local n = Travel.toLobby(entries, hint)
	for _, e in entries do
		leaveEntry(e)
	end
	return n
end

-- 9.5: nobody acts for autoReturn seconds after results: everyone back in one call.
local returnToken = 0
function Arrival.scheduleReturn()
	returnToken += 1
	local token = returnToken
	local id = workspace:GetAttribute("MatchId")
	local ends = Services.Clock.now() + C.autoReturn
	Arrival.returnAt = ends
	task.spawn(function()
		while token == returnToken do
			task.wait(0.25)
			local st = workspace:GetAttribute("MatchState")
			if workspace:GetAttribute("MatchId") ~= id or (st ~= "Won" and st ~= "Lost") then
				return
			end
			if Services.Clock.now() >= ends then
				local all = Arrival.present()
				if #all > 0 then
					Arrival.toLobby(all)
				end
				return
			end
		end
	end)
end

function Arrival.start()
	Travel.hooks.arriveMatch = Arrival.check
	-- Escape in the match (review M6): back to the lobby.
	local escapeBase = Travel.hooks.escape
	Travel.hooks.escape = function(p: Player)
		if p:GetAttribute("Scene") ~= "Match" then
			return escapeBase(p)
		end
		Travel.curtain({ p }, false)
		Arrival.toLobby({ p })
	end
	-- Review M5: rewards only for the ticket's members (any entry while no ticket is open).
	local Progression = require(script.Parent.Progression)
	Progression.mayGrant = function(e: Instance): boolean
		local t = Arrival.ticket
		if e:GetAttribute("Refused") then
			return false
		end
		if not e:IsA("Player") then
			return true -- Studio bots: the M2 test bots never hold a ticket seat
		end
		return t == nil or table.find(t.members, Travel.userIdOf(e)) ~= nil
	end
	Travel.hooks.matchFree = function()
		return not Arrival.occupied()
	end
	local prev = Waves.onFinished
	Waves.onFinished = function(result: string)
		prev(result)
		for _, e in Arrival.present() do
			Rejoin.clear(e) -- nothing left to return to (QL-1)
		end
		Arrival.scheduleReturn()
	end
	Arrival.onRejoin = Progression.rejoined
	-- QL-1: a disconnect mid-match starts the rejoin window, but only while somebody else keeps
	-- this server up. An empty server closes and takes its match with it.
	table.insert(Save.beforeRelease, function(profile: any, entry: Instance?)
		if not entry or entry:GetAttribute("Scene") ~= "Match" then
			return
		end
		local others = false
		for _, e in Arrival.present() do
			others = others or Travel.userIdOf(e) ~= profile.userId
		end
		local st = Waves.state()
		if others and st ~= "Won" and st ~= "Lost" then
			Rejoin.touch(profile)
		else
			Rejoin.clearProfile(profile)
		end
	end)
	-- RETURN on results (or the close seal): that player, alone, at once.
	-- L5: one return at a time per player; a second tap while the first is in flight is refused.
	local returning: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	Arrival.returning = returning
	local handler = Guard.wrap("ReturnToLobby", { args = {}, states = { Won = true, Lost = true } }, function(p: Instance)
		if returning[p] then
			return false, "BAD_STATE", "already returning"
		end
		returning[p] = true
		task.spawn(function()
			local n = Arrival.toLobby({ p })
			if n == 0 then
				returning[p] = nil -- failed: RETURN works again
			end
		end)
		return true
	end)
	Scene.changed:Connect(function(e)
		returning[e] = nil
	end)
	-- LEAVE MISSION in Settings (ui-system 4.12): that player alone, mid-match. Nothing extra is
	-- settled here: leaving releases the profile, and that grants the loss rate for the waves cleared
	-- (m4-spec 7.1, Progression). Their ninjas stay and their bank is kept (m2-spec, A22).
	local leave = Guard.wrap("LeaveMission", { args = {}, states = { Vote = true, Wave = true, Break = true } }, function(p: Instance)
		if returning[p] then
			return false, "BAD_STATE", "already returning"
		end
		returning[p] = true
		task.spawn(function()
			local n = Arrival.toLobby({ p })
			if n == 0 then
				returning[p] = nil
			else
				task.delay(15, function() -- a teleport can still fail after it was accepted
					returning[p] = nil
				end)
			end
		end)
		return true
	end)
	Arrival.handlers = { ReturnToLobby = handler, LeaveMission = leave } -- checks call these as the remotes would
	Remotes.func("LeaveMission").OnServerInvoke = function(p, ...)
		local ok, _, text = leave(p, ...)
		return ok, text
	end
	Remotes.func("ReturnToLobby").OnServerInvoke = function(p, ...)
		local ok, _, text = handler(p, ...)
		return ok, text
	end
	-- Match build: real players arrive by joining this server.
	local Place = require(Core.Place)
	if Place.role() == "Match" then
		local function arrive(p: Player)
			Arrival.check(p, Services.JoinData.get(p))
		end
		Players.PlayerAdded:Connect(arrive)
		for _, p in Players:GetPlayers() do
			task.spawn(arrive, p)
		end
	end
	local _ = Scene
end

return Arrival
