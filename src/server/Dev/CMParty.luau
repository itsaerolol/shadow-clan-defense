-- Clan Map lobby and party (clan-map-spec 11.3, T12 to T21): `run cmparty`. Needs the Dev place
-- (lobby and match on one server, mock travel).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Server = ServerScriptService.Server
local Save = require(Server.Core.Save)
local Services = require(Server.Core.Services)
local Travel = require(Server.Core.Travel)
local Arrival = require(Server.Match.Arrival)
local Progression = require(Server.Match.Progression)
local Party = require(Server.Lobby.Party)
local Welcome = require(Server.Lobby.Welcome)
local LobbyRemotes = require(Server.Lobby.Remotes)
local Islands = require(ReplicatedStorage.Shared.Islands)

local line = Checks.line
local H = Checks.helpers
local api, checks = {}, {}
local Clock = Services.Clock

local C, B, E = "crow_pine_pass", "bamboo_marsh", "ember_pass"

local function me(): Player
	return assert(Checks.player(), "no player")
end

local function uidOf(e: Instance): number
	return Save.userIdOf(e)
end

-- progress.maps with the named "islandId/diff" rows won once, and no last match.
local function setProgress(e: Instance, ...)
	local prof = assert(Save.of(e), "no profile")
	local maps = {}
	for _, key in { ... } do
		local id, diff = table.unpack(string.split(key, "/"))
		maps[id] = maps[id] or {}
		maps[id][diff] = { wins = 1, losses = 0, bestWave = 12, bestTime = 500, firstWin = 1 }
	end
	prof.data.progress.maps = maps
	prof.data.ledger.last = nil
	prof.data.ledger.matches = {}
	Save.main:touch(prof)
	return prof
end

local function leaveAll(...)
	for _, e in { ... } do
		if Party.of(e) then
			Party.leave(e, "check")
		end
		Party.cooldown[uidOf(e)] = nil
	end
end

local function home()
	local p = me()
	Checks.api.scene("Lobby")
	task.wait(0.5)
	leaveAll(p)
end

local function bot(name: string): Instance
	local id = Checks.api.bot("add", name, "friend")
	local b = assert(LobbyRemotes.botById(id), name)
	H.waitFor(function()
		return Save.of(b) ~= nil
	end, 5)
	return b
end

local function call(e: Instance, remote: string, ...)
	return LobbyRemotes.handlers[remote](e, ...)
end

local function create(): any
	Checks.api.me("PartyCreate")
	return Party.of(me())
end

function checks.cmparty()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `cmparty/{name}`, detail))
	end
	Checks.api.bot("clear")
	home()
	Welcome.reset()
	local p = me()

	-- T12 the default pick.
	setProgress(p)
	local party = create()
	local first = party and party.island
	leaveAll(p)
	local prof = setProgress(p, `{C}/normal`, `{B}/normal`)
	prof.data.ledger.last = { matchId = "t12", islandId = "crow_hollow", shown = true }
	party = create()
	add(first == C and party ~= nil and party.island == "crow_hollow" and party.map == C, "T12 default pick", `fresh {first}, last played {party and party.island}`)
	leaveAll(p)

	-- T13 pick: ok, the arena follows, a ready flag clears.
	setProgress(p, `{C}/normal`)
	party = create()
	local ben = bot("Ben")
	Party.join(party, ben, true)
	Party.setReady(party, ben, true)
	local ok13 = call(p, "PartySetIsland", "crow_mossback")
	add(ok13 == true and party.island == "crow_mossback" and party.map == C and party.ready[uidOf(ben)] == nil, "T13 pick",
		`{ok13}, {party.island} on {party.map}, Ben ready {party.ready[uidOf(ben)]}`)

	-- T14 refusals.
	local codes = {}
	local function try(e: Instance, id: any)
		local ok, code = call(e, "PartySetIsland", id)
		table.insert(codes, if ok then "ok" else tostring(code))
	end
	try(ben, C)
	try(p, "marsh_ford")
	try(p, "nope")
	try(p, 123)
	try(p, string.rep("x", 200))
	party.state = "Departing"
	try(p, C)
	party.state = "Forming"
	add(table.concat(codes, ",") == "NOT_LEADER,LOCKED,BAD_MAP,BAD_ARGS,BAD_ARGS,BAD_STATE" and party.island == "crow_mossback", "T14 refusals",
		`{table.concat(codes, ",")}, still {party.island}`)

	-- T15 the difficulty drops when the new island does not have it.
	Party.setIsland(party, C)
	Party.setDifficulty(party, "hard")
	local before = party.difficulty
	Party.setIsland(party, "crow_mossback")
	add(before == "hard" and party.difficulty == "normal", "T15 difficulty carry", `{before} on Crow, {party.difficulty} on Mossback`)

	-- T16 the nodes the leader's profile gives.
	local view = Party.view(party)
	local open, near, fog, wonNormal = {}, {}, {}, {}
	local count = 0
	for id, n in view.nodes do
		count += 1
		table.insert(if n.open then open elseif n.near then near else fog, id)
		if n.won.normal then
			table.insert(wonNormal, id)
		end
	end
	for _, list in { open, near, fog, wonNormal } do
		table.sort(list)
	end
	add(count == 9 and table.concat(open, ",") == "bamboo_marsh,crow_hollow,crow_mossback,crow_pine_pass"
		and table.concat(near, ",") == "ember_pass,marsh_ford,marsh_still" and table.concat(fog, ",") == "ember_ash,ember_run"
		and table.concat(wonNormal, ",") == C and view.island == "crow_mossback" and view.islandName == "Mossback Trail",
		"T16 state fields", `{count} nodes; open {table.concat(open, " ")}; near {table.concat(near, " ")}; fog {table.concat(fog, " ")}; won {table.concat(wonNormal, " ")}`)

	-- T17 the leader leaves: the map is the next leader's.
	setProgress(p, `{C}/normal`, `{B}/normal`)
	Party.setIsland(party, E)
	local picked = party.island
	Party.leave(p, "check")
	local after = Party.view(party)
	add(picked == E and party.leader == uidOf(ben) and party.island == C and after.nodes[B].open == false, "T17 leader change",
		`was {picked}, now {party.island}, Bamboo open {after.nodes[B].open}`)
	Checks.api.bot("clear")
	Party.cooldown[p.UserId] = nil

	-- T18 the ticket and the curtain card; T19 the return.
	setProgress(p, `{C}/normal`, `crow_mossback/normal`)
	party = create()
	call(p, "PartySetIsland", "crow_mossback")
	call(p, "PartySetDifficulty", "hard")
	Travel.lastCard = nil
	call(p, "PartyStart")
	Clock.setScale(10)
	local arrived = H.waitFor(function()
		return p:GetAttribute("Scene") == "Match" and Save.of(p) ~= nil and not Arrival.gathering
	end, 20)
	Clock.setScale(1)
	local t = Arrival.ticket
	local card = Travel.lastCard
	add(arrived and t ~= nil and t.island == "crow_mossback" and t.map == C and t.diff == "hard" and card ~= nil and card.kind == "island" and card.id == "crow_mossback",
		"T18 ticket", `ticket {t and t.island} on {t and t.map} {t and t.diff}, card {card and card.kind} {card and card.id}`)
	Checks.api.endMatch("won")
	Welcome.shown[p.UserId] = nil
	Party.lastArrival[p.UserId] = nil
	Arrival.handlers.ReturnToLobby(p)
	H.waitFor(function()
		return p:GetAttribute("Scene") == "Lobby" and Save.of(p) ~= nil
	end, 10)
	local quick = H.waitFor(function()
		return Party.of(p) ~= nil
	end, 1)
	local re = Party.of(p)
	local last = Save.of(p).data.ledger.last
	local a = Party.lastArrival[p.UserId]
	add(quick and re ~= nil and re.gate == nil and re.reformed ~= true and a ~= nil and last ~= nil and a.koban == last.koban and a.firstClear == last.firstClear
		and a.won == true and a.island == last.islandId and #a.opened == #last.opened and last.shown == true and Welcome.shown[p.UserId] == nil,
		"T19 return", `party in 1 s {quick}, koban {a and a.koban} of {last and last.koban}, shown {last and last.shown}, toast {Welcome.shown[p.UserId]}`)
	leaveAll(p)

	-- T20 a hint never sets an amount, and a bad one gives the courtyard.
	local function unseen(e: Instance, koban: number)
		local pr = assert(Save.of(e))
		pr.data.ledger.last = {
			matchId = `cm-{koban}`, won = true, mapId = C, difficultyId = "normal", koban = koban, t = 1, shown = false,
			islandId = C, waves = 12, firstClear = 0, opened = {},
		}
		Save.main:touch(pr)
	end
	local function hint(over: any): any
		local h = { v = 1, kind = "return", party = `old-{os.clock()}`, members = { p.UserId }, map = C, diff = "normal" }
		for k, v in over do
			h[k] = v
		end
		return h
	end
	local bad = {}
	for i, over in { { members = { 12345 } }, { island = string.rep("x", 100) } } do
		setProgress(p, `{C}/normal`)
		unseen(p, 10 + i)
		Welcome.shown[p.UserId] = nil
		Welcome.arrive(p, hint(over))
		bad[i] = Party.of(p) == nil and Welcome.shown[p.UserId] ~= nil and p:GetAttribute("MapPending") == nil
		leaveAll(p)
	end
	unseen(p, 123)
	Party.lastArrival[p.UserId] = nil
	Welcome.arrive(p, hint({ koban = 99999 }))
	a = Party.lastArrival[p.UserId]
	add(bad[1] and bad[2] and a ~= nil and a.koban == 123, "T20 forged hint", `other user {bad[1]}, long island {bad[2]}, koban {a and a.koban}`)
	leaveAll(p)

	-- T21 two old members land 5 s apart: one party, the old leader leads.
	Welcome.reset()
	Checks.api.bot("clear")
	local kit = bot("Kit")
	setProgress(p, `{C}/normal`)
	setProgress(kit, `{C}/normal`)
	unseen(p, 111)
	unseen(kit, 222)
	local h = hint({ members = { p.UserId, uidOf(kit) }, leader = p.UserId })
	Welcome.arrive(kit, h)
	local partyK = Party.of(kit)
	Clock.advance(5)
	Welcome.arrive(p, h)
	local mine, theirs = Party.lastArrival[p.UserId], Party.lastArrival[uidOf(kit)]
	add(partyK ~= nil and Party.of(p) == partyK and partyK.leader == p.UserId and #partyK.members == 2 and mine ~= nil and theirs ~= nil
		and mine.koban == 111 and theirs.koban == 222, "T21 return as two",
		`one party {Party.of(p) == partyK}, leader is the old one {partyK ~= nil and partyK.leader == p.UserId}, koban {mine and mine.koban}/{theirs and theirs.koban}`)

	Checks.api.bot("clear")
	leaveAll(p)
	setProgress(p)
	Welcome.reset()
	Progression.last[p.UserId] = nil
	return out
end

return { api = api, checks = checks, order = { "cmparty" } }
