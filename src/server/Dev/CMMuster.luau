-- Match arrival and the pre-battle (clan-map-spec 11.4, T22 to T31): `run cmmuster`. Needs the Dev
-- place (lobby and match on one server, mock travel).
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Server = ServerScriptService.Server
local Save = require(Server.Core.Save)
local Services = require(Server.Core.Services)
local Travel = require(Server.Core.Travel)
local Guard = require(Server.Core.Guard)
local Arrival = require(Server.Match.Arrival)
local Muster = require(Server.Match.Muster)
local Progression = require(Server.Match.Progression)
local Waves = require(Server.Match.Waves)
local Enemies = require(Server.Match.Enemies)
local Debug = require(Server.Match.Debug)
local Party = require(Server.Lobby.Party)
local LobbyRemotes = require(Server.Lobby.Remotes)
local Config = require(ReplicatedStorage.Shared.Config)
local Difficulties = require(ReplicatedStorage.Shared.Difficulties)

local line = Checks.line
local H = Checks.helpers
local api, checks = {}, {}
local Clock = Services.Clock

local C, B, E = "crow_pine_pass", "bamboo_marsh", "ember_pass"

local function me(): Player
	return assert(Checks.player(), "no player")
end

local function setProgress(e: Instance, ...)
	local prof = assert(Save.of(e), "no profile")
	local maps = {}
	for _, id in { ... } do
		maps[id] = { normal = { wins = 1, losses = 0, bestWave = 12, bestTime = 500, firstWin = 1 } }
	end
	prof.data.progress.maps = maps
	prof.data.ledger.last = nil
	Save.main:touch(prof)
	return prof
end

local function scene(e: Instance): string
	return e:GetAttribute("Scene") or "?"
end

local function home()
	local p = me()
	if scene(p) ~= "Lobby" then
		Arrival.toLobby({ p })
	end
	H.waitFor(function()
		return scene(p) == "Lobby" and Save.of(p) ~= nil
	end, 15)
	task.wait(0.5)
	if Party.of(p) then
		Party.leave(p, "check")
	end
	Party.cooldown[p.UserId] = nil
end

-- Travels the local player (and any others) and waits out the gather. `over`: island and map.
local function go(over: any, others: { Instance }?): boolean
	local p = me()
	home()
	local entries: { Instance } = { p }
	for _, e in others or {} do
		table.insert(entries, e)
	end
	Travel.toMatch({ party = "", map = over.map or C, island = over.island, diff = "normal", leader = p.UserId, entries = entries })
	task.wait(0.2)
	return H.waitFor(function()
		for _, e in entries do
			if scene(e) ~= "Match" or not Save.of(e) then
				return false
			end
		end
		return not Arrival.gathering
	end, 15)
end

local function call(e: Instance, remote: string, ...): (boolean, string?)
	Guard.forget(e) -- a fresh rate bucket: these calls come faster than a finger
	local ok, code = Muster.handlers[remote](e, ...)
	return ok, code
end

local function codes(e: Instance, remote: string, list: { any }): string
	local out = {}
	for _, args in list do
		local ok, code = call(e, remote, table.unpack(args))
		table.insert(out, if ok then "ok" else tostring(code))
	end
	return table.concat(out, ",")
end

function checks.cmmuster()
	local out = {}
	local function add(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, `cmmuster/{name}`, detail))
	end
	Checks.api.bot("clear")
	home()
	local p = me()
	local uid = p.UserId

	-- T22 attributes, T23 the twist in play.
	setProgress(p, C, B)
	local in22 = go({ island = "marsh_ford", map = B })
	local a = function(name: string): any
		return workspace:GetAttribute(name)
	end
	add(in22 and a("IslandId") == "marsh_ford" and a("MapId") == B and a("MapName") == "Reedbreak Ford" and a("Omens") == "siege",
		"T22 attributes", `{a("IslandId")} on {a("MapId")}, "{a("MapName")}", omens "{a("Omens")}"`)
	local oni = Debug.hooks.spawn("gaki", "Earth")
	add(oni.gateHitMult == 1.5, "T23 twist", `gate hit x{oni.gateHitMult}`)
	Enemies.clear()

	-- T24 forged island, T25 locked island.
	setProgress(p, C, B)
	local n24 = Guard.logged
	go({ island = "crow_mossback", map = E })
	local moved, logged = a("IslandId") == E, Guard.logged > n24
	local refused0 = #Arrival.refused
	home()
	Services.JoinData.forgeNext({ v = 1, id = HttpService:GenerateGUID(false), party = "", map = C, island = 5, diff = "normal", leader = uid, members = { uid } })
	Travel.toMatch({ party = "", map = C, diff = "normal", leader = uid, entries = { p } })
	task.wait(0.3)
	H.waitFor(function()
		return scene(p) == "Lobby" and Save.of(p) ~= nil
	end, 15)
	local last = Arrival.refused[#Arrival.refused]
	add(moved and logged and #Arrival.refused > refused0 and last ~= nil and last.why == "bad ticket: field island", "T24 forged ticket",
		`wrong map -> {E}: {moved}, logged {logged}; island 5 refused "{last and last.why}"`)
	setProgress(p)
	local n25 = Guard.logged
	go({ island = "crow_mossback", map = C })
	add(a("IslandId") == C and a("MapName") == "Crow Pine Pass" and Guard.logged > n25, "T25 locked island", `now {a("IslandId")} "{a("MapName")}"`)

	-- T26 the hold, T28 deploy refusals.
	setProgress(p, C)
	go({})
	task.wait(0.3)
	local held = a("Muster") == true and p:GetAttribute("Mustering") == true
	local t0 = Waves.timeLeft() or 0
	Clock.advance(5)
	task.wait(0.5)
	local t1 = Waves.timeLeft() or 0
	local ok26 = call(p, "MusterDeploy")
	task.wait(0.6)
	local t2 = Waves.timeLeft() or 0
	add(held and math.abs(t1 - t0) < 0.1 and ok26 and p:GetAttribute("Mustering") == false and t2 < t1 and Waves.state() == "Vote", "T26 hold",
		`held {held}: {t0} then {t1}; after DEPLOY {string.format("%.1f", t2)}, state {Waves.state()}`)
	local _, again = call(p, "MusterDeploy")
	p:SetAttribute("Mustering", true)
	Debug.startMatch()
	task.wait(0.2)
	local _, inWave = call(p, "MusterDeploy")
	add(again == "BAD_STATE" and inWave == "BAD_STATE", "T28 deploy refusals", `twice {again}, in a wave {inWave}`)

	-- T27 nobody deploys.
	setProgress(p, C)
	go({})
	task.wait(0.3)
	local before = a("Muster")
	Clock.advance(Config.MUSTER.holdSeconds + 1)
	task.wait(0.6)
	local after, ran = a("Muster"), (Waves.timeLeft() or 0) < Config.START_VOTE_SECONDS
	Debug.startMatch()
	task.wait(0.2)
	add(before == true and after == false and ran and p:GetAttribute("Mustering") == false, "T27 hold cap",
		`held {before}, at {Config.MUSTER.holdSeconds} s {after}, timer ran {ran}, at wave 1 mustering {p:GetAttribute("Mustering")}`)

	-- T29 swap.
	setProgress(p, C)
	local prof = Save.of(p)
	local keep = table.clone(prof.data.loadout.slots)
	go({})
	task.wait(0.3)
	prof = assert(Save.of(p))
	local slots = prof.data.loadout.slots
	local s2, s4 = slots[2], slots[4]
	local okClear = call(p, "MusterSwap", 4, "")
	local okPut = call(p, "MusterSwap", 2, s4)
	local sent = Progression.lastLoadout[uid]
	local changed = okClear and okPut and prof.data.loadout.slots[2] == s4 and s2 ~= s4 and sent ~= nil and sent[2] and sent[2].uid == s4 and sent[4] == false
	local bad = codes(p, "MusterSwap", { { 0, s2 }, { 6, s2 }, { 1.5, s2 }, { 3, "nope" }, { 3, s4 } })
	Config.MUSTER.swap = false
	local _, off = call(p, "MusterSwap", 4, s2)
	Config.MUSTER.swap = true
	call(p, "MusterDeploy")
	local _, late = call(p, "MusterSwap", 4, s2)
	add(changed and bad == "BAD_ARGS,BAD_ARGS,BAD_ARGS,NOT_OWNED,DUPLICATE" and off == "BAD_STATE" and late == "BAD_STATE", "T29 swap",
		`changed {changed}; {bad}; off {off}; after DEPLOY {late}`)
	prof.data.loadout.slots = keep
	Save.main:touch(prof)

	-- T30 exit.
	setProgress(p, C)
	go({})
	task.wait(0.3)
	local ledger0 = #Save.of(p).data.ledger.matches
	local ok30 = call(p, "ExitToMap")
	local back = H.waitFor(function()
		return scene(p) == "Lobby" and Save.of(p) ~= nil
	end, 10)
	task.wait(0.5)
	local after30 = Save.of(p).data.ledger
	local clean = ok30 and back and #after30.matches == ledger0 and after30.last == nil and Party.of(p) ~= nil
	go({})
	task.wait(0.3)
	call(p, "MusterDeploy")
	local _, deployed = call(p, "ExitToMap")
	p:SetAttribute("Mustering", true)
	Debug.startMatch()
	task.wait(0.2)
	local _, waving = call(p, "ExitToMap")
	add(clean and deployed == "BAD_STATE" and waving == "BAD_STATE", "T30 exit", `clean return {clean}; deployed {deployed}; in a wave {waving}`)

	-- T31 one of two leaves.
	home()
	local id = Checks.api.bot("add", "Kit", "friend")
	local kit = assert(LobbyRemotes.botById(id), "Kit")
	H.waitFor(function()
		return Save.of(kit) ~= nil
	end, 5)
	setProgress(p, C)
	go({}, { kit })
	task.wait(0.3)
	local two = a("TeamSize")
	call(kit, "ExitToMap")
	H.waitFor(function()
		return scene(kit) == "Lobby"
	end, 10)
	task.wait(0.3)
	local solo = math.floor(Difficulties.byId.normal.shrine * Waves.countFactor(1) + 0.5)
	add(two == 2 and a("TeamSize") == 1 and a("BaseMax") == solo and Waves.state() == "Vote" and scene(p) == "Match", "T31 exit in a party",
		`team {two} then {a("TeamSize")}, shrine {a("BaseMax")} want {solo}`)

	if Party.of(kit) then
		Party.leave(kit, "check")
	end
	Checks.api.bot("clear")
	setProgress(p)
	home()
	return out
end

return { api = api, checks = checks, order = { "cmmuster" } }
