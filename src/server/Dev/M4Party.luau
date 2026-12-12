-- M4 S8 hooks and checks (m4-spec 12.1 `bot`, `party`; 12.3 L2 to L15; 12.2 P19), by server state.
-- Lobby bots are Folders with a UserId and a mock profile; they act through the same Guard
-- handlers as the remotes.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Checks = require(script.Parent.Checks)
local Server = ServerScriptService.Server
local Core = Server.Core
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Services = require(Core.Services)
local Lobby = Server:FindFirstChild("Lobby")
if not Lobby then
	return { api = {}, checks = {}, order = {} }
end
local Party = require(Lobby.Party)
local Zones = require(Lobby.Zones)
local LobbyRemotes = require(Lobby.Remotes)
local L = require(ReplicatedStorage.Shared.LobbyData)

local line = Checks.line
local api, checks = {}, {}
local H = LobbyRemotes.handlers

local folder: Folder? = nil
local bots: { [string]: Instance } = {}
local nextId = 0

function LobbyRemotes.botById(uid: number): Instance?
	for _, b in bots do
		if b:GetAttribute("UserId") == uid then
			return b
		end
	end
	return nil
end

local function call(e: Instance, name: string, ...)
	Guard.refill(e)
	local ok, code = H[name](e, ...)
	return ok, code
end

local function me(): Player
	return assert(Checks.player(), "no player")
end

-- bot add <name> [friend] | bot gate <name> <A|B|C> | bot ready <name> | bot leave <name>
-- | bot remove <name> | bot invites <name> <Everyone|Friends|Nobody> | bot invite <name> <userId>
-- | bot answer <name> [false] | bot clear
function api.bot(op: string, name: string?, arg: any?)
	if op == "clear" then
		for n in table.clone(bots) do
			api.bot("remove", n)
		end
		return "cleared"
	end
	assert(name, "bot name")
	if op == "add" then
		if bots[name] then
			return bots[name]:GetAttribute("UserId")
		end
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = "LobbyBots"
			folder.Parent = ServerStorage
		end
		nextId += 1
		local b = Instance.new("Folder")
		b.Name = name
		b:SetAttribute("UserId", -2000 - nextId)
		b:SetAttribute("Scene", "Lobby")
		b.Parent = folder
		bots[name] = b
		if arg == true or arg == "friend" then
			Services.Social.setFriends(me().UserId, -2000 - nextId, true)
		end
		if arg ~= "noprofile" then
			Save.main:join(b)
		end
		return b:GetAttribute("UserId")
	end
	local b = assert(bots[name], `no bot {name}`)
	if op == "gate" then
		return { Zones.enter(b, arg or "A") }
	elseif op == "ready" then
		return { call(b, "PartyReady", arg ~= false) }
	elseif op == "leave" then
		return { call(b, "PartyLeave") }
	elseif op == "invite" then -- bot invite <name> <userId>
		return { call(b, "PartyInvite", tonumber(arg)) }
	elseif op == "answer" then -- bot answer <name> [false]
		return { call(b, "PartyAnswer", b:GetAttribute("Invited") or "", arg ~= false) }
	elseif op == "invites" then
		local prof = Save.of(b)
		prof.data.social.partyInvites = arg
		return arg
	elseif op == "remove" then
		Party.forget(b)
		Guard.forget(b) -- what PlayerRemoving does for a player (review M7)
		Save.main:leave(b)
		Services.Social.setFriends(me().UserId, b:GetAttribute("UserId"), false)
		bots[name] = nil
		b:Destroy()
		return "removed"
	end
	error(`bot {op}?`)
end

-- me <remote> [args]: a lobby remote as the local player, through its Guard handler.
function api.me(remote: string, ...)
	local fn = H[remote]
	assert(fn, `no lobby remote {remote}`)
	return { call(me(), remote, ...) }
end

-- stand <x> <z>: the local player's root, anchored, at a lobby position (relative to the
-- origin); `stand free` lets it go.
function api.stand(x: any, z: number?)
	local r = me().Character and me().Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if x == "free" then
		if r then
			r.Anchored = false
		end
		return "free"
	end
	if r then
		r.Anchored = true
	end
	me().Character:PivotTo(CFrame.new(L.world(Vector3.new(tonumber(x) or 0, 0, z or 0)) + Vector3.new(0, 3, 0)))
	return "ok"
end

function api.party(name: string?)
	local e = if name and bots[name] then bots[name] else me()
	local party = Party.of(e)
	return if party then Party.view(party) else "no party"
end

local function gateModel(id: string): Model
	return workspace.Lobby:FindFirstChild("Gate" .. id)
end

local function root(): BasePart?
	local c = me().Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- The root is anchored while the check moves it, so client physics updates still in flight
-- cannot pull it back (a minimized Studio client runs slowly).
local function standAt(rel: Vector3)
	local p = L.world(rel) + Vector3.new(0, 3, 0)
	local r = root()
	if r then
		r.Anchored = true
	end
	me().Character:PivotTo(CFrame.new(p))
end

local function release()
	local r = root()
	if r then
		r.Anchored = false
	end
end

local function forgedCount(code: string): number
	local n = 0
	for _, item in Guard.log do
		if item.code == code and item.level == "forged" then
			n += 1
		end
	end
	return n
end

function checks.party()
	local out = {}
	local p = me()
	local Clock = Services.Clock
	Checks.api.scene("Lobby")
	task.wait(0.3)
	Party.forget(p)
	local A = L.gate("A")

	-- L3 run through: in and out inside 0.6 s.
	standAt(A.pos)
	task.wait(0.3)
	standAt(Vector3.new(0, 0, 30))
	task.wait(0.6)
	table.insert(out, line(Party.of(p) == nil and gateModel("A"):GetAttribute("State") == "Empty", "party/L3 run through", `party {Party.of(p) ~= nil}`))

	-- L2 walk in.
	Party.cooldown[p.UserId] = nil
	standAt(A.pos)
	task.wait(1.0)
	local party = Party.of(p)
	local hum = p.Character:FindFirstChildOfClass("Humanoid")
	local r = root()
	local onMark = false
	if r and party then
		for _, m in L.marks(A) do
			local w = L.world(m)
			if (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(w.X, 0, w.Z)).Magnitude < 1 then
				onMark = true
			end
		end
	end
	local gm = gateModel("A")
	table.insert(out, line(party ~= nil and party.leader == p.UserId and party.gate == "A" and onMark and hum.WalkSpeed == 0 and gm:GetAttribute("State") == "Forming" and gm:GetAttribute("Count") == 1,
		"party/L2 walk in", `leader {party and party.leader == p.UserId}, on mark {onMark}, speed {hum.WalkSpeed}, gate {gm:GetAttribute("State")} {gm:GetAttribute("Count")}/4`))

	-- L4 leave.
	local okL = call(p, "PartyLeave")
	release()
	r = root()
	local outside = r ~= nil and not L.inRing(A, r.Position)
	table.insert(out, line(okL and Party.of(p) == nil and outside and hum.WalkSpeed > 0 and gm:GetAttribute("State") == "Empty", "party/L4 leave", `party gone {Party.of(p) == nil}, outside {outside}, speed {hum.WalkSpeed}, gate {gm:GetAttribute("State")}`))

	-- L5 DEPLOY.
	local okD = call(p, "PartyCreate")
	party = Party.of(p)
	table.insert(out, line(okD and party ~= nil and party.gate == nil and party.privacy == "Friends" and hum.WalkSpeed == 0, "party/L5 deploy", `gate {party and tostring(party.gate)}, privacy {party and party.privacy}`))
	local _, again = call(p, "PartyCreate")
	call(p, "PartyLeave")

	-- L6 bot joins.
	Party.cooldown[p.UserId] = nil
	Zones.enter(p, "A")
	api.bot("add", "Aki")
	api.bot("gate", "Aki", "A")
	party = Party.of(p)
	local can1, why1 = Party.canStart(party)
	api.bot("ready", "Aki")
	local can2 = Party.canStart(party)
	table.insert(out, line(#party.members == 2 and not can1 and why1 == "NOT_READY" and can2 and again == "IN_PARTY", "party/L6 bot joins", `{#party.members}/4, start before ready {can1} ({why1}), after {can2}`))

	-- L7 difficulty locked, then unlocked by a Normal win; a change clears ready.
	local data = Save.of(p).data
	local savedMaps = data.progress.maps.crow_pine_pass -- earlier checks may have won Normal
	data.progress.maps.crow_pine_pass = nil
	local f0 = forgedCount("LOCKED")
	local okH, codeH = call(p, "PartySetDifficulty", "hard")
	data.progress.maps.crow_pine_pass = { normal = { wins = 1, losses = 0, bestWave = 12, bestTime = 0, firstWin = 0 } }
	local okH2 = call(p, "PartySetDifficulty", "hard")
	table.insert(out, line(not okH and codeH == "LOCKED" and forgedCount("LOCKED") == f0 + 1 and okH2 and party.difficulty == "hard" and not party.ready[api.bot("add", "Aki")],
		"party/L7 difficulty", `locked {codeH}, after a win {okH2}, Aki ready {party.ready[api.bot("add", "Aki")] == true}`))
	data.progress.maps.crow_pine_pass = savedMaps
	call(p, "PartySetDifficulty", "normal")

	-- L8 not leader.
	local _, c8 = call(bots.Aki, "PartySetDifficulty", "normal")
	table.insert(out, line(c8 == "NOT_LEADER", "party/L8 not leader", `-> {c8}`))

	-- L9 full.
	api.bot("add", "Ben")
	api.bot("add", "Cid")
	api.bot("gate", "Ben", "A")
	api.bot("gate", "Cid", "A")
	api.bot("add", "Dan")
	local r9 = api.bot("gate", "Dan", "A")
	table.insert(out, line(#party.members == 4 and r9[1] == false and r9[2] == "PARTY_FULL" and gm:GetAttribute("State") == "Full" and gm:GetAttribute("Count") == 4, "party/L9 full", `{#party.members}/4, fifth {r9[2]}, gate {gm:GetAttribute("State")}`))

	-- Kick two, then L10 friends only.
	local okK = call(p, "PartyKick", bots.Ben:GetAttribute("UserId"))
	call(p, "PartyKick", bots.Cid:GetAttribute("UserId"))
	call(p, "PartySetPrivacy", "Friends")
	local r10a = api.bot("gate", "Dan", "A")
	api.bot("add", "Eve", "friend")
	local r10b = api.bot("gate", "Eve", "A")
	table.insert(out, line(okK and r10a[2] == "FRIENDS_ONLY" and r10b[1] == true and #party.members == 3 and gm:GetAttribute("Privacy") == "Friends", "party/L10 friends only", `kick {okK}, stranger {r10a[2]}, friend {r10b[1]}, {#party.members}/4`))

	-- L11 invite: arrives, accepted; a repeat inside 10 s is RATE; invites off is BAD_TARGET.
	api.bot("add", "Gus")
	api.bot("invites", "Gus", "Everyone") -- the default, Friends, would refuse a stranger
	local gus = bots.Gus
	local okI = call(p, "PartyInvite", gus:GetAttribute("UserId"))
	local invited = gus:GetAttribute("Invited") == party.id
	local _, cRate = call(p, "PartyInvite", gus:GetAttribute("UserId"))
	local okA = call(gus, "PartyAnswer", party.id, true)
	api.bot("add", "Hal")
	api.bot("invites", "Hal", "Nobody")
	local _, cOff = call(p, "PartyInvite", bots.Hal:GetAttribute("UserId"))
	table.insert(out, line(okI and invited and cRate == "RATE" and okA and #party.members == 4 and cOff == "BAD_TARGET", "party/L11 invite", `sent {okI}, card {invited}, repeat {cRate}, accepted {okA}, invites off {cOff}`))

	-- L12 leader leaves a party of 4: the longest waiting member leads.
	call(p, "PartyLeave")
	local akiId = bots.Aki:GetAttribute("UserId")
	table.insert(out, line(Party.list[party.id] ~= nil and party.leader == akiId and #party.members == 3, "party/L12 leader leaves", `leader Aki {party.leader == akiId}, {#party.members} left`))

	-- L13 idle leader: all ready, the leader idle 60 s on the clock.
	api.bot("ready", "Eve")
	api.bot("ready", "Gus")
	Clock.advance(61)
	task.wait(0.5)
	local eveId = bots.Eve:GetAttribute("UserId")
	table.insert(out, line(party.leader == eveId, "party/L13 idle leader", `leader Eve {party.leader == eveId}`))

	-- START without travel: NO_TRAVEL. L14 with a stub travel: a member unreadies while Departing.
	local realTravel = Party.travel
	Party.travel = nil
	local _, cNo = call(bots.Eve, "PartyStart")
	local travelled = 0
	Party.travel = function()
		travelled += 1
		return true
	end
	api.bot("ready", "Aki")
	api.bot("ready", "Gus")
	local okS = call(bots.Eve, "PartyStart")
	local dep = party.state
	local depGate = gm:GetAttribute("State")
	api.bot("ready", "Gus", false)
	Clock.setScale(10)
	Clock.sleep(4)
	Clock.setScale(1)
	table.insert(out, line(cNo == "NO_TRAVEL" and okS and dep == "Departing" and depGate == "Departing" and party.state == "Forming" and travelled == 0,
		"party/L14 cancel", `no travel {cNo}, start {okS}, {dep} -> {party.state}, travelled {travelled}`))
	Party.travel = realTravel

	-- L15 forged: wrong types, unknown map, 300 characters, a missing invite, kicking a non-member.
	api.bot("leave", "Eve")
	api.bot("leave", "Aki")
	api.bot("leave", "Gus")
	Party.cooldown[p.UserId] = nil
	call(p, "PartyCreate")
	local before = Guard.logged
	local codes = {}
	for _, t in {
		{ "PartyReady", "yes" },
		{ "PartySetMap", "atlantis" },
		{ "PartySetMap", string.rep("x", 300) },
		{ "PartyAnswer", "nope", true },
		{ "PartyKick", 12345 },
		{ "PartySetPrivacy", "Everyone" },
	} do
		local _, c = call(p, table.unpack(t))
		table.insert(codes, c)
	end
	local logged = Guard.logged - before
	local want = { "BAD_ARGS", "BAD_MAP", "BAD_ARGS", "NO_INVITE", "BAD_TARGET", "BAD_ARGS" }
	local match = true
	for i, c in want do
		match = match and codes[i] == c
	end
	table.insert(out, line(match and logged == #want, "party/L15 forged", `{table.concat(codes, ", ")}; logged {logged}`))
	call(p, "PartyLeave")

	-- P19: a request before the profile is ready is refused NO_PROFILE.
	api.bot("add", "Ivy", "noprofile")
	local _, c19 = call(bots.Ivy, "PartyCreate")
	table.insert(out, line(c19 == "NO_PROFILE", "party/P19 requests before ready", `-> {c19}`))

	api.bot("clear")
	Checks.api.scene("Match")
	local _ = HttpService
	return out
end

return { api = api, checks = checks, order = { "party" } }
