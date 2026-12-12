-- M4 S7 hooks and checks (m4-spec 12.1 `scene`, 12.3 L1): the lobby world and the scene switch.
-- Until mock travel (S12), `scene` flips the attribute, moves the character and starts a match.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Server = ServerScriptService.Server
local Scene = require(Server.Core.Scene)
local Roster = require(Server.Match.Roster)
local L = require(ReplicatedStorage.Shared.LobbyData)
local Config = require(ReplicatedStorage.Shared.Config)

local line = Checks.line
local api, checks = {}, {}

local function matchSpawn(): CFrame
	for _, s in workspace:GetChildren() do
		if s:IsA("SpawnLocation") then
			return s.CFrame + Vector3.new(0, 4, 0)
		end
	end
	return CFrame.new(0, 6, 20)
end

-- scene Lobby | scene Match [map] [difficulty]
function api.scene(name: string, map: string?, difficulty: string?)
	local p = assert(Checks.player(), "no player")
	if name == "Match" then
		Scene.set(p, "Match")
		task.wait() -- the roster follows the attribute a frame later (deferred signals)
		if p.Character then
			p.Character:PivotTo(matchSpawn())
		end
		workspace:SetAttribute("Difficulty", difficulty or "normal")
		if map then
			workspace:SetAttribute("MapId", map)
		end
		Checks.api.newMatch()
		return "Match"
	end
	Scene.set(p, "Lobby")
	task.wait()
	return "Lobby"
end

-- Checks from M1 to M3 run in the match: move there first (T15).
Checks.beforeRun = function()
	local p = Checks.player()
	if p and Scene.get(p) ~= "Match" then
		api.scene("Match")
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
	table.insert(out, line(Config.DEV.startScene == "Lobby" and gatesOk == 3 and arcsOk and marksOk, "lobby/L1 world", `start {Config.DEV.startScene}, gates {gatesOk}/3 Empty, arcs {arcsOk}, marks {marksOk}`))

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
