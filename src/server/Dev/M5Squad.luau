-- M5 squad hooks and checks (m5-spec 13.1 squad; 13.4 N1 to N16; 13.7 F6, F7 server side).
-- Every check puts the local player's owned ninjas and slots back when it ends.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Checks = require(script.Parent.Checks)
local Server = ServerScriptService.Server
local Core = Server.Core
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Collection = require(Core.Collection)
local Schema = require(Core.Profile.Schema)
local Party = require(Server.Lobby.Party)
local LobbyRemotes = require(Server.Lobby.Remotes)
local Units = require(ReplicatedStorage.Shared.Units)

local line = Checks.line
local H = Checks.helpers
local api, checks = {}, {}

local function me(): Player
	return assert(Checks.player(), "no player")
end

local function call(e: Instance, name: string, ...)
	Guard.refill(e)
	return LobbyRemotes.handlers[name](e, ...)
end

-- Unit ids ("-" for empty) to the player's uids. An id the player lacks stays as given.
local function toUids(e: Instance, list: { string }): { string }
	local prof = Save.of(e)
	local out = {}
	for i, id in list do
		if id == "-" or id == "" then
			out[i] = ""
		else
			out[i] = (prof and Collection.find(prof.data, id)) or id
		end
	end
	return out
end

-- squad: the saved slots as unit ids ("-" empty). squad set a,b,c,d,e: the real LoadoutSet.
function api.squad(op: string?, list: string?)
	local p = me()
	local prof = Save.of(p)
	if not prof then
		return "no profile"
	end
	if op == "set" then
		local ids = string.split(list or "", ",")
		local ok, code, text = call(p, "LoadoutSet", toUids(p, ids))
		return { ok = ok, code = code, text = text }
	end
	local out = {}
	for i, uid in prof.data.loadout.slots do
		local x = uid ~= "" and prof.data.units.owned[uid]
		out[i] = if x then x.id else "-"
	end
	return table.concat(out, ",")
end

-- partyState <state>: the local player's party state, sent to its members (panel lock checks).
function api.partyState(state: string)
	local party = Party.of(me())
	if not party then
		return "no party"
	end
	party.state = state
	Party.send(party)
	return state
end

-- Snapshot and restore of the local profile's collection and squad.
local function keep(p: Player)
	local prof = assert(Save.of(p), "no profile")
	return { owned = Schema.copy(prof.data.units.owned), seen = Schema.copy(prof.data.units.seen), slots = table.clone(prof.data.loadout.slots) }
end
local function restore(p: Player, k)
	local prof = Save.of(p)
	if not prof then
		return
	end
	prof.data.units.owned = k.owned
	prof.data.units.seen = k.seen
	prof.data.loadout.slots = k.slots
	Save.main:touch(prof)
end

local function set(list: string)
	local r = api.squad("set", list)
	return r.ok, r.code
end

local function legendaries(): { string }
	local out = {}
	for _, u in Units.list do
		if u.rarity == "Legendary" then
			table.insert(out, u.id)
		end
	end
	return out
end

-- Lobby side: N1 to N9, F6, F7.
function checks.m5squad()
	local out = {}
	local p = me()
	Checks.api.scene("Lobby")
	local k = keep(p)
	local prof = Save.of(p)
	local A = Checks.api

	A.own("okibi")
	local ok1, c1 = set("kaen,soyo,iwao,shizuku,okibi")
	local s1 = api.squad()
	table.insert(out, line(ok1 and s1 == "kaen,soyo,iwao,shizuku,okibi", "m5squad/N1 add to slot 5", `{ok1} {c1 or ""}: {s1}`))
	local ok2 = set("okibi,kaen,soyo,iwao,shizuku")
	local s2 = api.squad()
	table.insert(out, line(ok2 and s2 == "okibi,kaen,soyo,iwao,shizuku", "m5squad/N2 reorder", s2))
	local ok3 = set("kaen,-,-,-,okibi")
	local s3 = api.squad()
	table.insert(out, line(ok3 and s3 == "kaen,-,-,-,okibi", "m5squad/N3 gaps", s3))
	local ok4, c4 = set("-,-,-,-,-")
	table.insert(out, line(not ok4 and c4 == "EMPTY_SQUAD" and api.squad() == s3, "m5squad/N4 empty", `{c4}, squad kept {api.squad()}`))

	local L = legendaries()
	for _, id in L do
		A.own(id)
	end
	A.own("noroshi")
	local ok5, c5 = set(table.concat(L, ",") .. ",noroshi")
	local ok5b = set(L[1] .. "," .. L[2] .. "," .. L[3] .. "," .. L[4] .. ",kaen")
	table.insert(out, line(not ok5 and c5 == "NO_STARTER" and ok5b, "m5squad/N5 no starter", `four Legendaries and Noroshi {c5}; with Kaen {ok5b}`))

	local f0 = p:GetAttribute("Forged") or 0
	local ok6, c6 = call(p, "LoadoutSet", { "u999", "", "", "", "" })
	local f1 = p:GetAttribute("Forged") or 0
	local u1 = Collection.find(prof.data, "kaen")
	local ok7, c7 = call(p, "LoadoutSet", { u1, u1, "", "", "" })
	local f2 = p:GetAttribute("Forged") or 0
	table.insert(out, line(not ok6 and c6 == "NOT_OWNED" and f1 == f0 + 1 and not ok7 and c7 == "DUPLICATE" and f2 == f1 + 1, "m5squad/N6 N7 not owned, duplicate", `{c6}, {c7}, forged +{f2 - f0}`))

	-- F6 shapes
	local shapes = {
		{ "", "", "", "", "", "" },
		{ u1, "", "", "" },
		{ u1, "", 5, "", "" },
		{ u1, "", { "x" }, "", "" },
		{ u1, "", "", "", "", x = "y" },
		{ string.rep("u", 16), "", "", "", "" },
		{ [1] = u1, [2] = "", [3] = "", [4] = "", [6] = "" },
	}
	local codes = {}
	local allBad = true
	for _, s in shapes do
		local ok, c = call(p, "LoadoutSet", s)
		table.insert(codes, tostring(c))
		allBad = allBad and not ok and c == "BAD_ARGS"
	end
	local okN, cN = call(p, "LoadoutSet", "kaen")
	local okE, cE = call(p, "LoadoutSet", { u1, "", "", "", "" }, "extra")
	table.insert(out, line(allBad and not okN and cN == "BAD_ARGS" and not okE and cE == "BAD_ARGS", "m5squad/F6 bad shapes", `{table.concat(codes, ",")}, string {cN}, extra arg {cE}`))

	-- F7 another player's uid: the bot owns more ninjas than the player, so its top uid is not ours.
	A.bot("add", "Sora")
	local bot = assert(ServerStorage.LobbyBots:FindFirstChild("Sora"))
	local bprof = Save.of(bot)
	local foreign = "-"
	if bprof then
		for _, u in Units.list do
			Collection.own(bprof.data, u.id)
		end
		for uid in bprof.data.units.owned do
			if prof.data.units.owned[uid] == nil then
				foreign = uid
				break
			end
		end
	end
	local ok7b, c7b = call(p, "LoadoutSet", { foreign, "", "", "", "" })
	table.insert(out, line(foreign ~= "-" and not ok7b and c7b == "NOT_OWNED", "m5squad/F7 another player's uid", `{foreign}: {c7b}`))

	-- N8 departing, N9 party view
	A.me("PartyCreate")
	local party = Party.of(p)
	local okF = set("kaen,soyo,iwao,shizuku,okibi")
	local view = party and Party.view(party)
	local row = view and view.members[1].squad
	local n9 = row and row[5] and row[5].unitId == "okibi" and row[5].stars ~= nil
	local before = api.squad()
	if party then
		party.state = "Departing"
	end
	local ok8, c8 = set("okibi,kaen,soyo,iwao,shizuku")
	local still = api.squad() == before
	if party then
		party.state = "Traveling"
	end
	local ok8t, c8t = set("okibi,kaen,soyo,iwao,shizuku")
	if party then
		party.state = "Forming"
	end
	local ok8b = set("okibi,kaen,soyo,iwao,shizuku")
	A.me("PartyLeave")
	A.bot("clear")
	table.insert(out, line(okF and not ok8 and c8 == "BAD_STATE" and still and not ok8t and c8t == "BAD_STATE" and ok8b, "m5squad/N8 departing",
		`Departing {c8}, Traveling {c8t}, kept {still}, Forming {ok8b}`))
	table.insert(out, line(n9 == true, "m5squad/N9 party view", `slot 5 {row and row[5] and row[5].unitId}, stars {row and row[5] and row[5].stars}`))

	-- F8 (server side): LoadoutSet with Scene Match is BAD_STATE.
	p:SetAttribute("Scene", "Match")
	local okS, cS = call(p, "LoadoutSet", { u1, "", "", "", "" })
	p:SetAttribute("Scene", "Lobby")
	table.insert(out, line(not okS and cS == "BAD_STATE", "m5squad/F8 loadout from the match", tostring(cS)))

	restore(p, k)
	Checks.api.scene("Match") -- later checks run in the match
	return out
end

-- Match side: N10, N12, N13, N14, N15, N16.
function checks.m5hotbar()
	local out = {}
	local p = me()
	local A = Checks.api
	A.scene("Lobby")
	local k = keep(p)
	local prof = Save.of(p)
	local Progression = require(Server.Match.Debug).hooks.progression

	-- N10: N1's squad into the match: 5 entries in order with level and stars.
	A.own("okibi", 3, 1)
	set("kaen,soyo,iwao,shizuku,okibi")
	A.scene("Match")
	local pay = Progression.lastLoadout[p.UserId]
	local ids = {}
	local shapeOk = type(pay) == "table" and #pay == 5
	for i = 1, 5 do
		local s = pay and pay[i]
		ids[i] = if type(s) == "table" then s.unitId else "-"
		shapeOk = shapeOk and type(s) == "table" and type(s.level) == "number" and type(s.stars) == "number"
	end
	local last = pay and pay[5]
	table.insert(out, line(shapeOk and table.concat(ids, ",") == "kaen,soyo,iwao,shizuku,okibi" and last.level == 3 and last.stars == 1,
		"m5hotbar/N10 payload", `{table.concat(ids, ",")}; okibi L{last and last.level} {last and last.stars}*`))

	-- R2 server side (review M1): LoadoutGet answers the same five entries, so a client that
	-- missed the Loadout event can rebuild its hotbar.
	local gOk, _, _, gData = Progression.getHandler(p)
	local same = gOk and type(gData) == "table"
	for i = 1, 5 do
		local a1, b1 = gData and gData[i], pay and pay[i]
		same = same and ((a1 == false and b1 == false) or (type(a1) == "table" and type(b1) == "table" and a1.uid == b1.uid and a1.level == b1.level))
	end
	table.insert(out, line(same, "m5hotbar/R2 LoadoutGet", `{gOk} {gData and #gData} entries, same as the Loadout event {same}`))

	-- N11 server side: Okibi placed through PlaceUnit, 350 taken.
	A.coins(2000)
	local r11 = A.place(H.SPOT.X, H.SPOT.Z, 0, "okibi")
	table.insert(out, line(r11.ok and H.coins(p) == 1650, "m5hotbar/N11 deploy Okibi", `{r11.ok} {r11.code or ""}, coins {H.coins(p)}`))

	-- N12: gaps; soyo is not in the squad.
	A.scene("Lobby")
	set("kaen,-,-,-,okibi")
	A.scene("Match")
	pay = Progression.lastLoadout[p.UserId]
	A.coins(2000)
	local r12 = A.place(H.SPOT.X, H.SPOT.Z, 0, "soyo")
	table.insert(out, line(pay and pay[2] == false and pay[3] == false and pay[4] == false and not r12.ok and r12.code == "UNKNOWN_UNIT",
		"m5hotbar/N12 empty cards", `slots 2 to 4 {tostring(pay and pay[2])}, soyo {r12.code}`))

	-- N13: no per-ninja limit, a second Legendary goes down (v1 grill Q2).
	A.scene("Lobby")
	A.own("hinowa")
	set("kaen,hinowa,-,-,-")
	A.scene("Match")
	A.coins(5000)
	local sp = H.spots(H.SPOT)
	local a = A.place(sp[1].X, sp[1].Z, 0, "hinowa")
	local b = A.place(sp[9].X, sp[9].Z, 0, "hinowa")
	table.insert(out, line(a.ok and b.ok, "m5hotbar/N13 no unit limit", `first {a.ok} {a.code or ""}, second {b.ok} {b.code or ""}`))

	-- N16: win with Okibi placed and Soyo never placed: Okibi gains XP, Soyo does not.
	A.scene("Lobby")
	set("kaen,soyo,iwao,shizuku,okibi")
	A.scene("Match")
	prof = Save.of(p) -- Dev travel reloads the profile
	local oUid, oX = Collection.find(prof.data, "okibi")
	local sUid, sX = Collection.find(prof.data, "soyo")
	local o0, s0 = { oX.level, oX.xp }, { sX.level, sX.xp }
	A.coins(2000)
	A.place(H.SPOT.X, H.SPOT.Z, 0, "okibi")
	A.endMatch("won")
	H.waitFor(function()
		local x = Save.of(p) and Save.of(p).data.units.owned[oUid]
		return x ~= nil and (x.level ~= o0[1] or x.xp ~= o0[2])
	end, 8)
	prof = Save.of(p)
	local oA, sA = prof.data.units.owned[oUid], prof.data.units.owned[sUid]
	table.insert(out, line((oA.level ~= o0[1] or oA.xp ~= o0[2]) and sA.level == s0[1] and sA.xp == s0[2], "m5hotbar/N16 XP",
		`okibi L{o0[1]} {o0[2]} xp to L{oA.level} {oA.xp}; soyo L{s0[1]} {s0[2]} to L{sA.level} {sA.xp}`))
	A.newMatch()

	-- N14: stored slots hold a missing uid and one uid twice; rejoin; the match starts with "".
	A.scene("Lobby")
	prof = Save.of(p)
	local data = Schema.copy(prof.data)
	data.loadout.slots = { "u1", "u77", "u2", "u2", "u3" }
	local key = Save.key(p.UserId)
	Save.main:leave(p)
	local env = Checks.api.store("dump", key)
	Checks.api.store("seed", key, HttpService:JSONEncode({ v = 1, data = data, n = (env and env.n or 0) + 1, t = os.time() }))
	Save.main:join(p)
	A.scene("Match")
	local prof14 = Save.of(p)
	local s14 = prof14 and table.concat(prof14.data.loadout.slots, ",")
	table.insert(out, line(s14 == "u1,,u2,,u3" and workspace:GetAttribute("MatchState") ~= nil, "m5hotbar/N14 squad repair", `slots {s14}`))

	-- N15: only Legendaries in the saved slots: the arrival read falls back to the four starters.
	A.scene("Lobby")
	prof = Save.of(p)
	local Lg = legendaries()
	for _, id in Lg do
		Collection.own(prof.data, id)
	end
	local lslots = {}
	for i, id in Lg do
		lslots[i] = (Collection.find(prof.data, id))
	end
	lslots[5] = ""
	prof.data.loadout.slots = lslots
	A.scene("Match")
	local ids15 = {}
	pay = Progression.lastLoadout[p.UserId]
	for i = 1, 5 do
		local s = pay and pay[i]
		ids15[i] = if type(s) == "table" then s.unitId else "-"
	end
	table.insert(out, line(table.concat(ids15, ",") == "kaen,soyo,iwao,shizuku,-", "m5hotbar/N15 repair fallback", table.concat(ids15, ",")))

	A.scene("Lobby")
	restore(p, k)
	A.scene("Match")
	return out
end

-- N17: recruit, add to the squad, play and win, come back: squad unchanged, the new ninja's
-- Level or XP moved, and the lobby's view of the profile carries it (the Ninjas panel reads it).
function checks.m5roundtrip()
	local out = {}
	local p = me()
	local A = Checks.api
	A.scene("Lobby")
	local k = keep(p)
	local prof = Save.of(p)
	-- Start from the four starters only, so the recruit is NEW.
	for uid, x in prof.data.units.owned do
		if not table.find(Units.STARTERS, x.id) then
			prof.data.units.owned[uid] = nil
		end
	end
	prof.data.loadout.slots = { Collection.find(prof.data, "kaen") or "", Collection.find(prof.data, "soyo") or "", Collection.find(prof.data, "iwao") or "", Collection.find(prof.data, "shizuku") or "", "" }
	Save.main:touch(prof)
	A.koban(1000)
	A.recruit("force", "sazanami")
	local r = A.recruit("call", 1)
	local got = r.ok and r.data and r.data.results[1]
	local okAdd = set("kaen,soyo,iwao,shizuku,sazanami")
	local before = A.squad()
	A.scene("Match")
	prof = Save.of(p)
	local uid, x0 = Collection.find(prof.data, "sazanami")
	local l0, xp0 = x0 and x0.level, x0 and x0.xp
	A.coins(2000)
	local placed = A.place(H.SPOT.X, H.SPOT.Z, 0, "sazanami")
	A.endMatch("won")
	H.waitFor(function()
		local x = Save.of(p) and uid and Save.of(p).data.units.owned[uid]
		return x ~= nil and (x.level ~= l0 or x.xp ~= xp0)
	end, 8)
	A.scene("Lobby")
	prof = Save.of(p)
	local after = A.squad()
	local x1 = uid and prof.data.units.owned[uid]
	local view = Schema.view(prof.data)
	local vx = view.units and view.units.owned and view.units.owned[uid]
	local ok = got and got.unitId == "sazanami" and got.kind == "new" and okAdd and placed.ok and before == after
		and x1 and (x1.level ~= l0 or x1.xp ~= xp0) and vx and vx.level == x1.level and vx.xp == x1.xp
	table.insert(out, line(ok, "m5roundtrip/N17 round trip",
		`recruit {got and got.unitId} {got and got.kind}; squad {before} -> {after}; placed {placed.ok};`
			.. ` sazanami L{l0} {xp0} xp -> L{x1 and x1.level} {x1 and x1.xp}; lobby view L{vx and vx.level} {vx and vx.xp}`))
	restore(p, k)
	A.scene("Match")
	return out
end

return { api = api, checks = checks, order = { "m5squad", "m5hotbar", "m5roundtrip" } }
