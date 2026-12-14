-- M4 S12 hooks and checks (m4-spec 12.1 `travel`, `joinData`; 12.4 T1 to T12): mock travel,
-- the arrival checks, RETURN, auto return, party re-form, AGAIN.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Server = ServerScriptService.Server
local Save = require(Server.Core.Save)
local Services = require(Server.Core.Services)
local Scene = require(Server.Core.Scene)
local Travel = require(Server.Core.Travel)
local Mock = require(Server.Core.Travel.Mock)
local Guard = require(Server.Core.Guard)
local Arrival = require(Server.Match.Arrival)
local Roster = require(Server.Match.Roster)
local Towers = require(Server.Match.Towers)
local Debug = require(Server.Match.Debug)
local Progression = require(Server.Match.Progression)
local Party = require(Server.Lobby.Party)
local Welcome = require(Server.Lobby.Welcome)
local LobbyRemotes = require(Server.Lobby.Remotes)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Difficulties = require(ReplicatedStorage.Shared.Difficulties)
local Progress = require(ReplicatedStorage.Shared.Progress)

local line = Checks.line
local H = Checks.helpers
local api, checks = {}, {}
local Clock = Services.Clock

-- travel fail <n> | travel delay <s> | travel dropTicket [strict] | travel reset | travel trips
-- | travel drop (QL-1: what a disconnect does in a mission, without ending the Studio session)
function api.travel(op: string, a: any)
	if op == "fail" then
		Mock.failNext = tonumber(a) or 1
		return `next {Mock.failNext} fail`
	elseif op == "delay" then
		Mock.delay = tonumber(a) or 0
		return `delay {Mock.delay}`
	elseif op == "dropTicket" then
		Mock.dropTicket = true
		Arrival.studioDefault = a ~= "strict"
		return `drop, studio default {Arrival.studioDefault}`
	elseif op == "reset" then
		Mock.reset()
		Arrival.studioDefault = true
		return "reset"
	elseif op == "trips" then
		return Mock.trips
	elseif op == "drop" then
		local p = assert(Checks.player(), "no player")
		assert(Scene.get(p) == "Match", "not in a mission")
		Save.main:leave(p) -- the leave handlers, as PlayerRemoving runs them
		Scene.set(p, "Lobby")
		task.spawn(function()
			Save.main:join(p)
		end)
		return "dropped"
	end
	error(`travel {op}?`)
end

-- joinData <json>: the next arrival's join data, whoever it is.
function api.joinData(json: string)
	Services.JoinData.forgeNext(HttpService:JSONDecode(json))
	return "forged"
end

-- Checks ------------------------------------------------------------------

local function me(): Player
	return assert(Checks.player(), "no player")
end

local function scene(e: Instance): string
	return e:GetAttribute("Scene") or "?"
end

local function waitIn(e: Instance, name: string, t: number?): boolean
	return H.waitFor(function()
		return scene(e) == name and Save.of(e) ~= nil and not Arrival.gathering
	end, t or 15)
end

-- Straight into the match for the local player (refusals come back to the lobby).
local function go(map: string?, diff: string?)
	local p = me()
	return Travel.toMatch({ party = "", map = map or Maps.first, diff = diff or "normal", leader = p.UserId, entries = { p } })
end

local function home()
	local p = me()
	if scene(p) ~= "Lobby" then
		Arrival.toLobby({ p })
	end
	waitIn(p, "Lobby")
	task.wait(0.5) -- the return party (clan-map-spec 7.2) forms once the profile is in
	if Party.of(p) then
		Party.leave(p, "check")
	end
	Party.cooldown[p.UserId] = nil
end

local function lastForged(): any
	local item = Guard.log[#Guard.log]
	return item and item.code == "BAD_TICKET" and item or nil
end

local function startParty(): any
	local p = me()
	local ok = Checks.api.me("PartyCreate")[1]
	local party = Party.of(p)
	return ok and party
end

-- The party leaves (START, 3 s on the clock at 10x), and the call waits for the arrival.
local function depart(entries: { Instance }): boolean
	local okS, code = table.unpack(Checks.api.me("PartyStart"))
	if not okS then
		warn(`[travel] START refused {code}`)
		return false
	end
	Clock.setScale(10)
	local ok = H.waitFor(function()
		for _, e in entries do
			if scene(e) ~= "Match" or not Save.of(e) then
				return false
			end
		end
		return not Arrival.gathering
	end, 20)
	Clock.setScale(1)
	return ok
end

local function fresh(p: Instance)
	local prof = assert(Save.of(p), "no profile")
	prof.data.wallet.koban = 200
	prof.data.progress.maps = {}
	prof.data.ledger.matches = {}
	prof.data.ledger.last = nil
	Save.main:touch(prof)
end

function checks.travel()
	local out = {}
	local p = me()
	local uid = p.UserId
	Mock.reset()
	Welcome.reset()
	Arrival.studioDefault = true
	Checks.api.bot("clear")
	home()
	local keep = HttpService:JSONEncode({ w = Save.of(p).data.wallet, m = Save.of(p).data.progress.maps, l = Save.of(p).data.ledger })

	-- T1 solo loop and T2 ticket.
	fresh(p)
	local lock0 = Save.of(p).lockId
	local party = startParty()
	local arrived = party and depart({ p })
	local prof = Save.of(p)
	local hot = Progression.loadoutOf(p)
	local hotN, slotsN = 0, 0
	for _ in (if type(hot) == "table" then hot else {}) do
		hotN += 1
	end
	for _, s in (prof and prof.data.loadout.slots or {}) do
		if s ~= "" then
			slotsN += 1
		end
	end
	local t = Arrival.ticket
	table.insert(out, line(arrived and scene(p) == "Match" and Roster.has(p) and prof ~= nil and prof.lockId ~= lock0 and hotN == slotsN and hotN > 0,
		"travel/T1 arrive", `scene {scene(p)}, roster {Roster.has(p)}, lock changed {prof ~= nil and prof.lockId ~= lock0}, hotbar {hotN}/{slotsN}`))
	table.insert(out, line(t ~= nil and workspace:GetAttribute("MapId") == t.map and workspace:GetAttribute("Difficulty") == t.diff and workspace:GetAttribute("TeamSize") == 1 and Party.of(p) == nil,
		"travel/T2 ticket", `map {workspace:GetAttribute("MapId")}, diff {workspace:GetAttribute("Difficulty")}, TeamSize {workspace:GetAttribute("TeamSize")}, party gone {Party.of(p) == nil}`))
	Checks.api.endMatch("won")
	local res = Progression.last[uid]
	local shown = res ~= nil and res.matchId == workspace:GetAttribute("MatchId") and res.won
	local okR = Arrival.handlers.ReturnToLobby(p)
	waitIn(p, "Lobby")
	task.wait(0.5)
	local d = Difficulties.byId.normal
	local want = 200 + Progress.reward(Maps.get(Maps.first).waves, true, d.reward, 0).koban + Progress.firstClear(d.reward)
	prof = Save.of(p)
	local koban = prof and prof.data.wallet.koban
	local welcome = Welcome.shown[uid]
	table.insert(out, line(shown and okR and scene(p) == "Lobby" and koban == want and welcome == nil and Party.of(p) ~= nil and prof ~= nil and prof.data.ledger.last.shown == true,
		"travel/T1 return", `results {shown}, RETURN {okR}, scene {scene(p)}, koban {koban} want {want}, party {Party.of(p) ~= nil}, welcome "{welcome}"`))
	Party.leave(p, "check")

	-- T3 party of 2 with a bot, then T12 auto return and the re-form.
	local benId = Checks.api.bot("add", "Ben", "friend")
	local ben = assert(LobbyRemotes.botById(benId), "Ben")
	H.waitFor(function()
		return Save.of(ben) ~= nil
	end, 5)
	party = startParty()
	if party then
		Party.join(party, ben, true)
		Checks.api.bot("ready", "Ben")
	end
	local both = party and depart({ p, ben })
	local teamSize = workspace:GetAttribute("TeamSize")
	Checks.api.endMatch("won")
	local rP, rB = Progression.last[uid], Progression.last[ben:GetAttribute("UserId")]
	local mid = workspace:GetAttribute("MatchId")
	table.insert(out, line(both and Roster.has(ben) and teamSize == 2 and rP ~= nil and rB ~= nil and rP.matchId == mid and rB.matchId == mid,
		"travel/T3 party of 2", `arrived {both}, bot in roster {Roster.has(ben)}, TeamSize {teamSize}, rewards {rP ~= nil}/{rB ~= nil}`))
	task.wait(0.5)
	local before = scene(p)
	Clock.advance(Arrival.returnAt and (Arrival.returnAt - Clock.now() + 1) or 91)
	local back = H.waitFor(function()
		return scene(p) == "Lobby" and scene(ben) == "Lobby" and Save.of(p) ~= nil and Save.of(ben) ~= nil
	end, 10)
	local trip = Mock.trips[#Mock.trips]
	table.insert(out, line(before == "Match" and back and trip.kind == "toLobby" and trip.count == 2,
		"travel/T12 auto return", `before {before}, both back {back}, last trip {trip.kind} x{trip.count}`))
	H.waitFor(function()
		return Party.of(p) ~= nil
	end, 3)
	local re = Party.of(p)
	table.insert(out, line(re ~= nil and re.reformed ~= true and table.find(re.members, ben:GetAttribute("UserId")) ~= nil,
		"travel/re-form", `party {re ~= nil}, island {re and re.island}, with Ben {re ~= nil and table.find(re.members, ben:GetAttribute("UserId")) ~= nil}`))
	if re then
		Party.leave(ben, "check")
	end
	Checks.api.bot("clear")
	home()

	-- T4 travel fails 10 times: back to Forming, ready cleared, the lobby keeps the profile.
	Mock.failNext = 10
	party = startParty()
	local lockL = Save.of(p) and Save.of(p).lockId
	Checks.api.me("PartyStart")
	Clock.setScale(10)
	H.waitFor(function()
		return party.state == "Traveling"
	end, 5)
	Clock.setScale(1)
	local failed = H.waitFor(function()
		return party.state == "Forming"
	end, 12)
	local env = Services.Store:dump(Save.key(uid))
	table.insert(out, line(failed and scene(p) == "Lobby" and Party.of(p) == party and Save.of(p) ~= nil and env and env.lock and env.lock.id == lockL,
		"travel/T4 fails", `forming {failed}, scene {scene(p)}, profile {Save.of(p) ~= nil}, lock kept {env and env.lock and env.lock.id == lockL}`))
	Mock.failNext = 0

	-- T5 one retry: through on the second try.
	Mock.failNext = 1
	local okT5 = depart({ p })
	local trip5 = Mock.trips[#Mock.trips]
	table.insert(out, line(okT5 and scene(p) == "Match" and trip5.tries == 2, "travel/T5 one retry", `arrived {okT5}, tries {trip5.tries}`))
	home()

	-- T6 no ticket: strict path sends back; Studio default plays solo.
	Mock.dropTicket = true
	Arrival.studioDefault = false
	go()
	task.wait(0.2)
	waitIn(p, "Lobby")
	local why6 = Arrival.refused[#Arrival.refused]
	local strictBack = scene(p) == "Lobby" and why6 ~= nil and why6.why == "no ticket"
	Arrival.studioDefault = true
	Mock.dropTicket = true
	go()
	waitIn(p, "Match")
	local t6 = Arrival.ticket
	table.insert(out, line(strictBack and scene(p) == "Match" and t6 ~= nil and t6.map == Maps.first and t6.diff == "normal",
		"travel/T6 no ticket", `strict back {strictBack}, studio default {scene(p)} {t6 and t6.map} {t6 and t6.diff}`))
	home()

	-- T7 not a member, T8 three bad tickets: each refused and logged forged.
	local function forged(ticket: any): (boolean, string)
		local n0 = Guard.logged
		Services.JoinData.forgeNext(ticket)
		go()
		task.wait(0.2)
		waitIn(p, "Lobby")
		local f = lastForged()
		return scene(p) == "Lobby" and Guard.logged > n0 and f ~= nil, (Arrival.refused[#Arrival.refused] or {}).why or "?"
	end
	local function ticket(over: any): any
		local tk = { v = 1, id = HttpService:GenerateGUID(false), party = "", map = Maps.first, diff = "normal", leader = uid, members = { uid } }
		for k, v in over do
			tk[k] = v
		end
		return tk
	end
	local ok7, why7 = forged(ticket({ leader = 1, members = { 1 } }))
	table.insert(out, line(ok7 and why7 == "not a member", "travel/T7 not a member", `refused {ok7}, why {why7}`))
	local okA, whyA = forged(ticket({ map = 42 }))
	local okB, whyB = forged(ticket({ members = { uid, 2, 3, 4, 5, 6, 7, 8, 9 } }))
	local okC, whyC = forged(ticket({ v = 7 }))
	table.insert(out, line(okA and okB and okC, "travel/T8 bad tickets", `map 42 {okA} ({whyA}), 9 members {okB} ({whyB}), v 7 {okC} ({whyC})`))

	-- T9 a locked difficulty in the ticket: played on the best the leader has.
	fresh(p)
	Services.JoinData.forgeNext(ticket({ diff = "nightfall" }))
	local n9 = Guard.logged
	go()
	waitIn(p, "Match")
	local f9 = lastForged()
	table.insert(out, line(scene(p) == "Match" and workspace:GetAttribute("Difficulty") == "normal" and Guard.logged > n9 and f9 ~= nil,
		"travel/T9 locked difficulty", `scene {scene(p)}, difficulty {workspace:GetAttribute("Difficulty")}, forged {f9 and f9.detail}`))
	home()

	-- T10 slow profile: the arrival waits on ProfileReady; placing before that is refused.
	Services.Store:setLatency(3)
	go()
	task.wait() -- the roster follows Scene a frame later
	local early = p:GetAttribute("ProfileReady")
	local spot = H.spots()[1]
	local place = Checks.api.place(spot.X, spot.Z)
	local ready = H.waitFor(function()
		return p:GetAttribute("ProfileReady") == true
	end, 15)
	Services.Store:setLatency(0)
	waitIn(p, "Match")
	table.insert(out, line(scene(p) == "Match" and early == false and place.code == "NO_PROFILE" and ready,
		"travel/T10 slow profile", `ready at arrival {early}, place {place.code}, ready later {ready}`))

	-- T11 AGAIN: a new match id, a second reward, the first clear paid once.
	Checks.api.newMatch()
	fresh(p)
	Checks.api.endMatch("won")
	local r1 = Progression.last[uid]
	Debug.call(p, "Vote", "Replay")
	H.waitFor(function()
		return workspace:GetAttribute("MatchState") == "Vote"
	end, 5)
	local id2 = workspace:GetAttribute("MatchId")
	Checks.api.endMatch("won")
	local r2 = Progression.last[uid]
	table.insert(out, line(r1 ~= nil and r2 ~= nil and r1.matchId ~= r2.matchId and r2.matchId == id2 and (r1.firstClear or 0) > 0 and (r2.firstClear or 0) == 0,
		"travel/T11 AGAIN", `ids differ {r1 ~= nil and r2 ~= nil and r1.matchId ~= r2.matchId}, first clear {r1 and r1.firstClear} then {r2 and r2.firstClear}`))

	-- S13: the real adapter with Config.PLACES at 0 refuses START cleanly, the party stays.
	home()
	local RealTravel = require(Server.Core.Real.Travel)
	local mockAdapter = Travel.adapter()
	local okErr, codeS13, stateS13 = pcall(function()
		Travel.setAdapter(RealTravel)
		local pty = startParty()
		local r = Checks.api.me("PartyStart")
		return r[2], pty and pty.state
	end)
	Travel.setAdapter(mockAdapter)
	local avail, availText = RealTravel.available()
	table.insert(out, line(okErr and codeS13 == "NO_TRAVEL" and stateS13 == "Forming" and avail == false and availText == "Missions are not open yet" and scene(p) == "Lobby",
		"travel/S13 places at 0", `no error {okErr}, START {codeS13}, text "{availText}", party {stateS13}, scene {scene(p)}`))

	-- Leave things as they were: the old wallet and progress, back in the match for later checks.
	home()
	local old = HttpService:JSONDecode(keep)
	prof = Save.of(p)
	if prof then
		prof.data.wallet = old.w
		prof.data.progress.maps = old.m
		prof.data.ledger = old.l
		Save.main:touch(prof)
	end
	Mock.reset()
	local _ = Towers
	Checks.api.scene("Match")
	return out
end

return { api = api, checks = checks, order = { "travel" } }
