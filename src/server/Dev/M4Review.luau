-- M4 review fixes (docs/reviews/m4-review.md): checks for M1, M2, M4, M5, M6, M7, M9 and M10. The
-- save fixes (H1, M3) are in M4Save, H2 in M4Match, the pixel sizes (M8) on the client (DevMission).
local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Server = ServerScriptService.Server
local Save = require(Server.Core.Save)
local Services = require(Server.Core.Services)
local Guard = require(Server.Core.Guard)
local Travel = require(Server.Core.Travel)
local Mock = require(Server.Core.Travel.Mock)
local Arrival = require(Server.Match.Arrival)
local Roster = require(Server.Match.Roster)
local Waves = require(Server.Match.Waves)
local Debug = require(Server.Match.Debug)
local Progression = require(Server.Match.Progression)
local Party = require(Server.Lobby.Party)
local Welcome = require(Server.Lobby.Welcome)
local LobbyRemotes = require(Server.Lobby.Remotes)

local line = Checks.line
local H = Checks.helpers
local api, checks = {}, {}
local Clock = Services.Clock
local Store = Services.Store

local function me(): Player
	return assert(Checks.player(), "no player")
end

local function scene(e: Instance): string
	return e:GetAttribute("Scene") or "?"
end

local function home()
	local p = me()
	Checks.api.scene("Lobby")
	task.wait(0.5) -- a return party (clan-map-spec 7.2) forms once the profile is in
	if Party.of(p) then
		Party.leave(p, "check")
	end
	Party.cooldown[p.UserId] = nil
end

local function bot(name: string, friend: boolean?): Instance
	local id = Checks.api.bot("add", name, if friend then "friend" else nil)
	local b = assert(LobbyRemotes.botById(id), name)
	H.waitFor(function()
		return Save.of(b) ~= nil
	end, 5)
	return b
end

local function count(t: any): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

function checks.m4review()
	local out = {}
	local p = me()
	Mock.reset()
	Checks.api.bot("clear")
	home()

	-- M1 (R6): staggered arrival. Ben's profile loads 3 s after the leader's; READY is closed
	-- while the team gathers, and TeamSize is 2 when it opens.
	local ben = bot("Ben", true)
	Checks.api.me("PartyCreate")
	local party = Party.of(p)
	Party.join(party, ben, true)
	Checks.api.bot("ready", "Ben")
	Store:setKeyLatency(Save.key(ben:GetAttribute("UserId")), 3)
	Checks.api.me("PartyStart")
	Clock.setScale(10)
	H.waitFor(function()
		return scene(p) == "Match" and Save.of(p) ~= nil
	end, 20)
	Clock.setScale(1)
	H.waitFor(function()
		return Roster.has(p) -- the roster follows the scene a frame later
	end, 3)
	local gatheringEarly = Arrival.gathering and workspace:GetAttribute("Gathering") == true
	local okVote, codeVote = Debug.call(p, "Vote", "Start")
	local done = H.waitFor(function()
		return not Arrival.gathering
	end, 15)
	Store:setKeyLatency(Save.key(ben:GetAttribute("UserId")), nil)
	table.insert(out, line(gatheringEarly and not okVote and codeVote == "VOTE_CLOSED" and done and workspace:GetAttribute("TeamSize") == 2 and workspace:GetAttribute("Gathering") == false,
		"m4review/M1 vote waits for the team", `gathering at first arrival {gatheringEarly}, READY {codeVote}, then TeamSize {workspace:GetAttribute("TeamSize")}`))
	Arrival.toLobby({ p, ben })
	H.waitFor(function()
		return scene(p) == "Lobby" and Save.of(p) ~= nil and Save.of(ben) ~= nil
	end, 10)
	task.wait(0.5)
	if Party.of(p) then
		Party.leave(p, "check")
	end
	if Party.of(ben) then
		Party.leave(ben, "check")
	end
	Checks.api.bot("clear")
	home()

	-- M4 (R8): join races with a yielding friend check. Two friends walk into a 3 of 4 party in the
	-- same tick: one gets in. A friend joining as the party goes Departing is refused and left free.
	local f1, f2, f3, f4, f5 = bot("Fa", true), bot("Fb", true), bot("Fc", true), bot("Fd", true), bot("Fe", true)
	Checks.api.me("PartyCreate") -- DEPLOY: privacy Friends
	party = Party.of(p)
	Party.join(party, f1)
	Party.join(party, f2)
	local results = {}
	for _, b in { f3, f4 } do
		task.spawn(function()
			table.insert(results, { Party.join(party, b) })
		end)
	end
	H.waitFor(function()
		return #results == 2
	end, 3)
	local okN = (if results[1] and results[1][1] then 1 else 0) + (if results[2] and results[2][1] then 1 else 0)
	local sizeOk = #party.members == 4 and okN == 1
	Party.leave(if Party.of(f3) then f3 else f4, "check")
	local late = nil
	task.spawn(function()
		late = { Party.join(party, f5) }
	end)
	party.state = "Departing"
	H.waitFor(function()
		return late ~= nil
	end, 3)
	party.state = "Forming"
	local free5 = Party.of(f5) == nil and f5:GetAttribute("PartyId") == nil and Party.byUser[f5:GetAttribute("UserId")] == nil
	table.insert(out, line(sizeOk and late ~= nil and late[1] == false and late[2] == "LEAVING" and free5,
		"m4review/M4 join race", `two at once: {okN} joined, size {#party.members}; joining as it leaves: {late and late[2]}, left free {free5}`))
	Party.leave(p, "check")
	Checks.api.bot("clear")
	home()

	-- M9 (R9): kick refused while Departing; a member who drops while Traveling is not in the ticket.
	local gus, kai = bot("Gus", true), bot("Kai", true)
	Checks.api.me("PartyCreate")
	party = Party.of(p)
	Party.join(party, gus)
	Party.join(party, kai)
	Checks.api.bot("ready", "Gus")
	Checks.api.bot("ready", "Kai")
	Mock.delay = 1
	Checks.api.me("PartyStart")
	local kick = Checks.api.me("PartyKick", kai:GetAttribute("UserId"))
	Clock.setScale(10)
	H.waitFor(function()
		return party.state == "Traveling"
	end, 5)
	Clock.setScale(1)
	Party.forget(kai) -- Kai drops while the teleport is under way
	local arrived = H.waitFor(function()
		return scene(p) == "Match" and Save.of(p) ~= nil and Save.of(gus) ~= nil and not Arrival.gathering
	end, 10)
	Mock.delay = 0
	local t = Arrival.ticket
	local members = t and HttpService:JSONEncode(t.members) or "?"
	local kaiIn = t ~= nil and table.find(t.members, kai:GetAttribute("UserId")) ~= nil
	table.insert(out, line(kick[1] == false and kick[2] == "BAD_STATE" and arrived and not kaiIn and t and #t.members == 2 and t.leader == p.UserId and scene(kai) == "Lobby",
		"m4review/M9 ticket follows the party", `kick while Departing {kick[2]}, arrived {arrived}, ticket members {members}, Kai stayed {scene(kai)}`))

	-- M5 (R7): a refused arrival is out of the roster, the vote and the pay.
	local stray = bot("Stray")
	stray:SetAttribute("Scene", "Match")
	local need0 = workspace:GetAttribute("VoteNeed")
	local admitted = Arrival.check(stray, { v = 7 })
	local outOfRoster = not Roster.has(stray) and stray:GetAttribute("Refused") == true
	local readd = Roster.add(stray)
	local paid = Progression.mayGrant(stray)
	table.insert(out, line(admitted == false and outOfRoster and readd == false and paid == false and workspace:GetAttribute("VoteNeed") == need0,
		"m4review/M5 refused arrival", `admitted {admitted}, out of roster {outOfRoster}, re-add {readd}, may be paid {paid}, vote need {need0} -> {workspace:GetAttribute("VoteNeed")}`))
	H.waitFor(function()
		return scene(stray) == "Lobby"
	end, 5)

	-- M2 (R3): the early-leave reward whichever PlayerRemoving handler runs first.
	Checks.api.newMatch()
	local b1, b2 = Debug.addBot("Early"), Debug.addBot("Late")
	local s1 = Save.main:load(b1:GetAttribute("UserId"), b1)
	local s2 = Save.main:load(b2:GetAttribute("UserId"), b2)
	Waves.startWave(1)
	Waves.cleared = 3
	local k1, k2 = s1.data.wallet.koban, s2.data.wallet.koban
	Roster.remove(b1) -- roster first, then the save hook
	Save.main:leave(b1)
	Save.main:leave(b2) -- save hook first, then the roster
	Roster.remove(b2)
	local e1, e2 = Store:dump(s1.key), Store:dump(s2.key)
	local d1, d2 = e1.data.wallet.koban - k1, e2.data.wallet.koban - k2
	table.insert(out, line(d1 > 0 and d1 == d2 and e1.lock == nil and e2.lock == nil,
		"m4review/M2 early leave in either order", `roster first +{d1}, save first +{d2}`))
	Debug.removeBot(b1)
	Debug.removeBot(b2)
	Checks.api.newMatch()

	-- M6 (R10): the curtain escape. Refused while the curtain is fresh; after 45 s the match sends
	-- the player to the lobby and the lobby drops the curtain.
	Travel.curtainUp[p] = os.clock()
	local fresh = { Travel.escapeHandler(p) }
	Travel.curtainUp[p] = os.clock() - 50
	local inMatch = { Travel.escapeHandler(p) }
	local back = H.waitFor(function()
		return scene(p) == "Lobby" and Save.of(p) ~= nil
	end, 10)
	Travel.curtainUp[p] = os.clock() - 50
	local inLobby = { Travel.escapeHandler(p) }
	table.insert(out, line(fresh[1] == false and fresh[2] == "BAD_STATE" and inMatch[1] == true and back and inLobby[1] == true and Travel.curtainUp[p] == nil,
		"m4review/M6 curtain escape", `fresh {fresh[2]}, after 50 s in the match {inMatch[1]} -> {scene(p)}, in the lobby {inLobby[1]}`))
	if scene(gus) == "Match" then
		Arrival.toLobby({ gus })
		H.waitFor(function()
			return scene(gus) == "Lobby"
		end, 5)
	end
	Checks.api.bot("clear")
	home()

	-- M7 (R11): the lobby forgets players. 20 visitors call remotes, invite each other and leave.
	local g0, s0, en0 = Guard.size(), count(Party.inviteSent), count(Party.entries)
	local visitors = {}
	for i = 1, 20 do
		table.insert(visitors, bot(`V{i}`))
	end
	for i, b in visitors do
		Checks.api.bot("invites", `V{i}`, "Everyone")
		LobbyRemotes.handlers.PartyCreate(b)
	end
	for i, b in visitors do
		local nextBot = visitors[i % #visitors + 1]
		LobbyRemotes.handlers.PartyLeave(nextBot)
		Party.invite(Party.of(b) or Party.create(b, nil), b, nextBot)
	end
	local g1, s1 = Guard.size(), count(Party.inviteSent)
	Checks.api.bot("clear")
	local g2, s2n, en2 = Guard.size(), count(Party.inviteSent), count(Party.entries)
	table.insert(out, line(g1 > g0 and g2 == g0 and s1 > s0 and s2n == s0 and en2 == en0,
		"m4review/M7 lobby memory", `Guard {g0} -> {g1} -> {g2}, invite keys {s0} -> {s1} -> {s2n}, entries {en0} -> {en2}`))

	-- M10: INVITE FRIENDS LaunchData. A non-friend cannot use it on a Friends party, a friend joins,
	-- junk is refused. The return hint must name the arriving user (review L6).
	Checks.api.me("PartyCreate")
	party = Party.of(p)
	local kit, fred = bot("Kit"), bot("Fred", true)
	local okKit, cKit = Welcome.launch(kit, "party:" .. party.id)
	local okFred = Welcome.launch(fred, "party:" .. party.id)
	local okJunk, cJunk = Welcome.launch(kit, "party:../../x")
	local hintMine = Welcome.validHint({ v = 1, kind = "return", party = "x", map = "m", diff = "d", members = { 5 } }, 5)
	local hintNot = Welcome.validHint({ v = 1, kind = "return", party = "x", map = "m", diff = "d", members = { 5 } }, 6)
	table.insert(out, line(okKit == false and cKit == "FRIENDS_ONLY" and okFred == true and Party.of(fred) == party and okJunk == false and cJunk == "BAD_ARGS" and hintMine and not hintNot,
		"m4review/M10 invite link and hint", `stranger {cKit}, friend {okFred}, junk {cJunk}, hint mine {hintMine} other {hintNot}`))
	Party.leave(p, "check")
	Checks.api.bot("clear")
	home()

	-- L8: a unit named in two slots is refused by validate and earns once in grant.
	local Schema = require(Server.Core.Profile.Schema)
	local prof = Save.of(p)
	local copy = Schema.copy(prof.data)
	local first = copy.loadout.slots[1]
	copy.loadout.slots[2] = first
	local okDup, whyDup = Schema.validate(copy)
	table.insert(out, line(first ~= "" and okDup == false and string.find(whyDup or "", "repeats") ~= nil,
		"m4review/L8 one unit, one slot", `validate {okDup}: {whyDup}`))

	-- L5: RETURN twice in a row: the second is refused while the first is under way.
	Checks.api.scene("Match")
	workspace:SetAttribute("MatchState", "Won")
	Mock.delay = 1
	local r1 = { Arrival.handlers.ReturnToLobby(p) }
	local r2 = { Arrival.handlers.ReturnToLobby(p) }
	H.waitFor(function()
		return scene(p) == "Lobby" and Save.of(p) ~= nil and Arrival.returning[p] == nil -- the flag clears a moment after the scene
	end, 10)
	Mock.delay = 0
	table.insert(out, line(r1[1] == true and r2[1] == false and r2[2] == "BAD_STATE" and scene(p) == "Lobby" and Arrival.returning[p] == nil,
		"m4review/L5 one return at a time", `first {r1[1]}, second {r2[2]}, now {scene(p)}, returning {Arrival.returning[p] ~= nil}`))
	home()
	Mock.reset()
	local inMatch = {}
	for _, e in Roster.list do
		table.insert(inMatch, `{e.Name}:{scene(e)}`)
	end
	local ok, err = pcall(Checks.api.scene, "Match")
	if not ok then
		table.insert(out, line(false, "m4review/cleanup", `{err}; roster {table.concat(inMatch, ", ")}`))
	end
	return out
end

return { api = api, checks = checks, order = { "m4review" } }
