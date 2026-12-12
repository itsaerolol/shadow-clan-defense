-- M6 difficulties, omens and unlocks (m6-spec 13.2 D8, 13.4 U1 to U6) and the `unlock`, `omens`
-- hooks (13.1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Server = ServerScriptService.Server
local Core = Server.Core
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Scene = require(Core.Scene)
local Travel = require(Core.Travel)
local Rewards = require(Core.Rewards)
local Template = require(Core.Profile.Template)
local Match = Server.Match
local Debug = require(Match.Debug)
local Enemies = require(Match.Enemies)
local Arrival = require(Match.Arrival)
local Lobby = Server:FindFirstChild("Lobby")
local Party = require(Lobby.Party)
local LobbyRemotes = require(Lobby.Remotes)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Difficulties = require(ReplicatedStorage.Shared.Difficulties)
local Progress = require(ReplicatedStorage.Shared.Progress)

local line = Checks.line
local H = Checks.helpers
local api, checks = {}, {}
local seq = 0

local function me(): Player
	return assert(Checks.player(), "no player")
end

local function placedAll(data)
	local placed = {}
	for _, uid in data.loadout.slots do
		if uid ~= "" then
			placed[uid] = 100
		end
	end
	return placed
end

-- unlock <mapId> <difficultyId> [player]: a full win through the real grant path.
function api.unlock(mapId: string, diffId: string?, name: string?)
	local p = assert(Checks.player(name), "no player")
	local prof = assert(Save.of(p), "no profile")
	local row = assert(Maps.row(mapId), mapId)
	seq += 1
	local r = Rewards.grant(prof.data, {
		matchId = `unlock-{seq}-{os.clock()}`, mapId = mapId, difficultyId = diffId or "normal",
		wavesCleared = row.waves, waveMax = row.waves, won = true, friends = 0, placed = placedAll(prof.data), playtime = 600,
	})
	Save.main:touch(prof)
	return r and { koban = r.koban, wins = prof.data.progress.maps[mapId][diffId or "normal"].wins } or "nothing"
end

-- omens: the active omen ids.
function api.omens()
	return workspace:GetAttribute("Omens") or ""
end

local function call(e: Instance, name: string, ...)
	Guard.refill(e)
	return LobbyRemotes.handlers[name](e, ...)
end

-- Lock table of a progress.maps: "map:diff" for every open cell.
local function openCells(maps): string
	local out = {}
	for _, m in Maps.list do
		for _, d in Difficulties.list do
			if Progress.unlocked(maps, m.id, d) then
				table.insert(out, `{m.id}:{d.id}`)
			end
		end
	end
	return table.concat(out, " ")
end

function checks.m6unlock()
	local out = {}
	local A = Checks.api
	local p = me()

	-- D8 rewards: a full win in all 9 cells against the 7.4 table (koban without first clear,
	-- clan XP, unit XP, first clear).
	local WANT = {
		crow_pine_pass = { { 600, 100, 180, 300 }, { 900, 150, 270, 450 }, { 1350, 225, 405, 675 } },
		bamboo_marsh = { { 713, 127, 230, 345 }, { 1070, 190, 345, 518 }, { 1604, 285, 518, 776 } },
		ember_pass = { { 819, 150, 273, 390 }, { 1229, 224, 410, 585 }, { 1843, 336, 614, 878 } },
	}
	local d8, bad = true, {}
	for mapId, rows in WANT do
		for i, d in Difficulties.list do
			local data = Template.new()
			local r = Rewards.grant(data, { matchId = `d8-{mapId}-{d.id}`, mapId = mapId, difficultyId = d.id, wavesCleared = 99, won = true, friends = 0, placed = placedAll(data), playtime = 500 })
			local w = rows[i]
			local got = { r.kobanBase, r.clan.xp, r.units[1] and r.units[1].xp or -1, r.firstClear }
			if got[1] ~= w[1] or got[2] ~= w[2] or got[3] ~= w[3] or got[4] ~= w[4] or r.wavesCleared ~= Maps.row(mapId).waves then
				d8 = false
				table.insert(bad, `{mapId} {d.id} {table.concat(got, "/")} want {table.concat(w, "/")}`)
			end
		end
	end
	table.insert(out, line(d8, "m6unlock/D8 rewards", if d8 then "all 9 cells match 7.4 (waves capped at the map's count)" else table.concat(bad, "; ")))

	-- U1 fresh profile, U2 chain. The profile's maps are put back afterwards.
	A.scene("Lobby")
	local data = Save.of(p).data
	local saved = data.progress.maps
	data.progress.maps = {}
	if not Party.of(p) then
		call(p, "PartyCreate")
	end
	local party = Party.of(p)
	local fresh = openCells(data.progress.maps)
	local logged0 = Guard.logged
	local okM, codeM = call(p, "PartySetMap", "bamboo_marsh")
	local last = Guard.log[#Guard.log]
	local forged = Guard.logged == logged0 + 1 and last and last.level == "forged" and last.code == "LOCKED"
	table.insert(out, line(fresh == "crow_pine_pass:normal" and not okM and codeM == "LOCKED" and forged and party and party.map == Maps.first,
		"m6unlock/U1 fresh profile", `open: {fresh}; PartySetMap bamboo_marsh {codeM}, logged {last and last.level}`))

	api.unlock("crow_pine_pass", "normal")
	local after1 = openCells(data.progress.maps)
	local okM2 = call(p, "PartySetMap", "bamboo_marsh")
	api.unlock("bamboo_marsh", "normal")
	local after2 = openCells(data.progress.maps)
	local want1 = "crow_pine_pass:normal crow_pine_pass:hard bamboo_marsh:normal"
	local want2 = "crow_pine_pass:normal crow_pine_pass:hard bamboo_marsh:normal bamboo_marsh:hard ember_pass:normal"
	table.insert(out, line(after1 == want1 and after2 == want2 and okM2 == true, "m6unlock/U2 chain", `after map 1 Normal: {after1}; after map 2 Normal: {after2}; PartySetMap bamboo_marsh then {okM2}`))
	call(p, "PartySetMap", Maps.first)
	call(p, "PartyLeave")

	-- U6 forged ticket: a fresh leader's ticket names Ember Pass Nightfall.
	data.progress.maps = {}
	A.scene("Lobby")
	local logged6 = Guard.logged
	local ok6 = Travel.toMatch({ party = "", map = "ember_pass", diff = "nightfall", leader = p.UserId, entries = { p } })
	H.waitFor(function()
		return Scene.get(p) == "Match" and Save.of(p) ~= nil and not Arrival.gathering
	end, 20)
	local lines = {}
	for i = math.max(1, #Guard.log - (Guard.logged - logged6) + 1), #Guard.log do
		local g = Guard.log[i]
		if g and g.code == "BAD_TICKET" then
			table.insert(lines, `{g.level} {g.detail}`)
		end
	end
	local mapLine = false
	for _, l in lines do
		mapLine = mapLine or (string.find(l, "^forged map ember_pass locked") ~= nil)
	end
	table.insert(out, line(ok6 and workspace:GetAttribute("MapId") == Maps.first and workspace:GetAttribute("Difficulty") == "normal" and mapLine,
		"m6unlock/U6 forged ticket", `runs {workspace:GetAttribute("MapId")} {workspace:GetAttribute("Difficulty")}; log: {table.concat(lines, "; ")}`))
	data.progress.maps = saved

	-- U3 Hard numbers on Crow Pine Pass.
	A.scene("Match", "crow_pine_pass", "hard")
	local g3 = Debug.hooks.spawn("gaki", "Fire")
	local v3 = Enemies.speed(g3)
	table.insert(out, line(g3.maxHp == 70 and workspace:GetAttribute("BaseMax") == 15 and api.omens() == "swift" and math.abs(v3 - 8.05) < 0.01,
		"m6unlock/U3 Hard numbers", `Gaki HP {g3.maxHp}, speed {string.format("%.2f", v3)}, shrine {workspace:GetAttribute("BaseMax")}, omens {api.omens()}`))

	-- U4 Nightfall numbers on Ember Pass.
	A.scene("Match", "ember_pass", "nightfall")
	local g4 = Debug.hooks.spawn("gaki", "Fire")
	local dz = Debug.hooks.spawn("dozan", "Earth")
	local v4 = Enemies.speed(g4)
	local hit4 = g4.def.gateHit * g4.gateHitMult
	local shell4 = dz.shieldMax
	table.insert(out, line(g4.maxHp == 90 and math.abs(v4 - 7.7) < 0.01 and workspace:GetAttribute("BaseMax") == 10 and api.omens() == "siege,ironhide"
		and shell4 == math.floor(dz.maxHp * 0.2 + 0.5) and dz.shieldRegrow == nil and hit4 == 6 and g4.shieldMax == 0,
		"m6unlock/U4 Nightfall numbers", `Gaki HP {g4.maxHp}, speed {string.format("%.2f", v4)}, gate hit {hit4}; shrine {workspace:GetAttribute("BaseMax")}; omens {api.omens()}; Dozan HP {dz.maxHp} shell {shell4}`))

	-- U5 Mending on Bamboo Marsh Hard: a dummy at half HP heals 2% per second after 3 s alone.
	A.scene("Match", "bamboo_marsh", "hard")
	local dm = A.dummy("gaki", "Water", 1000)
	Enemies.damage(dm, 500)
	local t0 = Enemies.time
	local function at(s: number): number
		H.waitFor(function()
			return Enemies.time - t0 >= s
		end, H.realTime(s + 3))
		return dm.hp
	end
	local h29 = at(2.4) -- the poll can overshoot by a few tenths at timeScale 4
	local h4 = at(4)
	local t4 = Enemies.time
	local h6 = at(6)
	local rate = (h6 - h4) / (Enemies.time - t4) -- the poll lands a little after each mark
	Enemies.damage(dm, 10)
	t0 = Enemies.time
	local hHit = dm.hp
	local h25 = at(2.5)
	local h45 = at(4.5)
	local p5 = h29 == 500 and math.abs(rate - 20) <= 1 and h25 == hHit and h45 > hHit
	table.insert(out, line(p5, "m6unlock/U5 Mending", `held at {h29} to 2.4 s, then {string.format("%.1f", rate)} HP per second (20); after a hit {hHit} held to 2.5 s ({h25}), healing again by 4.5 s ({string.format("%.1f", h45)})`))

	A.scene("Match")
	return out
end

return { api = api, checks = checks, order = { "m6unlock" } }
