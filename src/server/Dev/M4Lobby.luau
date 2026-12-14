-- M4 S7 hooks and checks (m4-spec 12.1 `scene`, 12.3 L1): the lobby world and the scene switch.
-- From S12 `scene` travels through the mock (m4-spec 9.4).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Server = ServerScriptService.Server
local Scene = require(Server.Core.Scene)
local Roster = require(Server.Match.Roster)
local Arrival = require(Server.Match.Arrival)
local Travel = require(Server.Core.Travel)
local Save = require(Server.Core.Save)
local Maps = require(ReplicatedStorage.Shared.Maps)
local L = require(ReplicatedStorage.Shared.LobbyData)
local Config = require(ReplicatedStorage.Shared.Config)

local line = Checks.line
local H = Checks.helpers
local api, checks = {}, {}

-- scene Lobby | scene Match [map] [difficulty]: mock travel for the local player (12.1). Checks
-- from M1 to M3 call `scene Match` first. Already in the match: the map is built if it changed
-- (m6-spec 13.1), then the attributes and a reset.
function api.scene(name: string, map: string?, difficulty: string?)
	local p = assert(Checks.player(), "no player")
	if name == "Match" then
		if Scene.get(p) ~= "Match" then
			local ok, code = Travel.toMatch({
				party = "",
				map = map or Maps.first,
				diff = difficulty or "normal",
				leader = p.UserId,
				entries = { p },
			})
			assert(ok, `travel {code}`)
			H.waitFor(function()
				return Save.of(p) ~= nil and not Arrival.gathering
			end, 15)
		end
		local c = Checks.context()
		if c and c.loadMap then
			c.loadMap(map or Maps.first) -- no map named: map 1, as M2 to M5 checks expect
		end
		workspace:SetAttribute("Difficulty", difficulty or "normal")
		if map then
			workspace:SetAttribute("MapId", map)
		end
		workspace:SetAttribute("IslandId", map or Maps.first) -- never a side island left by an earlier match
		Checks.api.newMatch()
		return "Match"
	end
	if Scene.get(p) ~= "Lobby" then
		Arrival.toLobby({ p })
		H.waitFor(function()
			return Save.of(p) ~= nil
		end, 15)
		-- A return lands in a party (clan-map-spec 7.2); this command promises a free player.
		task.wait(0.5)
		local lobby = ServerScriptService.Server:FindFirstChild("Lobby")
		local Party = lobby and require(lobby:FindFirstChild("Party") :: ModuleScript) :: any
		if Party and Party.of(p) then
			Party.leave(p, "check")
			Party.cooldown[p.UserId] = nil
		end
	end
	return "Lobby"
end

-- Checks from M1 to M3 run in the match: move there first (T15).
Checks.beforeRun = function()
	local p = Checks.player()
	if p and Scene.get(p) ~= "Match" then
		api.scene("Match")
	elseif p and workspace:GetAttribute("MapId") ~= Maps.first then
		api.scene("Match") -- an M6 check left another map in play
	end
end

function checks.lobby()
	local out = {}
	local p = assert(Checks.player(), "no player")
	local f = workspace:FindFirstChild("Lobby")
	local gatesOk, arcsOk, marksOk = 0, true, true
	for _, g in L.GATES do
		local m = f and f:FindFirstChild("Gate" .. g.id)
		if m and m:GetAttribute("State") == "Empty" and m:GetAttribute("Max") == 4 then
			gatesOk += 1
		end
		local arcs, marks = 0, 0
		for _, d in (if m then m:GetChildren() else {}) do
			if d:GetAttribute("Ring") then
				arcs += 1
			elseif string.match(d.Name, "^Mark%d") then
				marks += 1
			end
		end
		arcsOk = arcsOk and arcs == L.RING_ARCS
		marksOk = marksOk and marks == 4
	end
	table.insert(out, line(Config.DEV.startScene == "Lobby" and gatesOk == #L.GATES and arcsOk and marksOk, "lobby/L1 world", `start {Config.DEV.startScene}, gates {gatesOk}/{#L.GATES} Empty, arcs {arcsOk}, marks {marksOk}`))

	api.scene("Lobby")
	task.wait(0.2)
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local rel = root and (root.Position - L.ORIGIN)
	local nearSpawn = rel ~= nil and math.abs(rel.Z - 40) < 3 and math.abs(rel.X) <= 10
	table.insert(out, line(p:GetAttribute("Scene") == "Lobby" and not Roster.has(p) and nearSpawn, "lobby/L1 spawn",
		`scene {p:GetAttribute("Scene")}, in match roster {Roster.has(p)}, at {rel and string.format("%.0f, %.0f", rel.X, rel.Z) or "?"}`))
	-- The match waits while nobody is in it.
	local wave0 = workspace:GetAttribute("Wave")
	task.wait(0.5)
	table.insert(out, line(workspace:GetAttribute("Wave") == wave0 and Roster.count() == 0, "lobby/match idles", `roster {Roster.count()}, wave {wave0}`))

	api.scene("Match")
	table.insert(out, line(p:GetAttribute("Scene") == "Match" and Roster.has(p) and workspace:GetAttribute("MatchState") == "Vote", "lobby/scene Match", `roster {Roster.has(p)}, state {workspace:GetAttribute("MatchState")}`))
	return out
end

return { api = api, checks = checks, order = { "lobby" } }
