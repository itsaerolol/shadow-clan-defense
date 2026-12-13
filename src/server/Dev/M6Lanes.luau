-- M6 lanes (m6-spec 13.3 P5, P6, P12, P13): oni carry a lane, gates filter by lane, two
-- portals, two bosses in one wave and the win rule.
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local Checks = require(script.Parent.Checks)
local Match = ServerScriptService.Server.Match
local Debug = require(Match.Debug)
local Enemies = require(Match.Enemies)
local Waves = require(Match.Waves)
local Gates = require(Match.Gates)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local line = Checks.line
local H = Checks.helpers
local checks = {}

-- Runs fn on every Heartbeat until the returned stop function is called.
local function every(fn: () -> ()): () -> ()
	local c = RunService.Heartbeat:Connect(fn)
	return function()
		c:Disconnect()
	end
end

-- Gate HP the test can lean on without a break (P9 uses 100,000 too). The team is locked first:
-- a roster change (bots leaving in the suite) would otherwise reset gate HP to the map's own.
local function strongGates(hp: number)
	Waves.lockTeam()
	for _, g in Gates.list do
		g.max, g.hp = hp, hp
	end
end

local function killSmall()
	for i = #Enemies.list, 1, -1 do
		local e = Enemies.list[i]
		if e and e.alive and not e.boss then
			Enemies.damage(e, e.hp)
		end
	end
end

function checks.m6lanes()
	local out = {}
	local A = Checks.api

	-- P5 two lanes: Ember Pass wave 1, 6 Gaki west and 5 east. Where each one stops.
	A.scene("Match", "ember_pass", "normal")
	local seen = {} -- [oni id] = { lane, stops = { [gate] = true } }
	local function sample()
		for _, e in Enemies.list do
			if e.wave ~= 1 then
				continue -- the wave 1 timer may start wave 2 before the end
			end
			local s = seen[e.id]
			if not s then
				s = { lane = e.lane, attr = e.model and e.model:GetAttribute("Lane"), stops = {}, d0 = e.d, t0 = Enemies.time, type = e.def and e.def.id or "?" }
				seen[e.id] = s
			end
			if e.stopped then
				s.stops[e.stopped] = true
			end
		end
	end
	local stopWatch = every(sample)
	Debug.hooks.gotoWave(1)
	strongGates(100000) -- after gotoWave: it locks the team, which sets gate HP
	-- All 11 out and standing at their branch gates.
	H.waitFor(function()
		local n, stopped = 0, 0
		for _, e in Enemies.list do
			if e.wave == 1 then
				n += 1
				stopped += if e.stopped then 1 else 0
			end
		end
		-- Sampled here too, so a stop is never missed between the watcher's ticks.
		sample()
		local own = 0
		for _, s in seen do
			own += if s.stops[s.lane] then 1 else 0
		end
		return n == 11 and stopped == 11 and own == 11
	end, H.realTime(60))
	-- Break both branch gates; every oni must then stop at the Last Gate.
	local tBroke = Enemies.time
	Debug.hooks.damageGate("west", 1e6)
	Debug.hooks.damageGate("east", 1e6)
	H.waitFor(function()
		sample()
		local n = 0
		for _, e in Enemies.list do
			if e.wave == 1 then
				if e.stopped ~= "last" then
					return false
				end
				n += 1
			end
		end
		return n == 11
	end, H.realTime(40))
	stopWatch()
	local west, east, wrong, attrOk, atLast = 0, 0, 0, true, 0
	for _, s in seen do
		if s.lane == "west" then
			west += 1
			wrong += if s.stops.east then 1 else 0
		elseif s.lane == "east" then
			east += 1
			wrong += if s.stops.west then 1 else 0
		end
		attrOk = attrOk and s.attr == s.lane
		atLast += if s.stops.last then 1 else 0
	end
	local ownGate, missed = 0, {}
	for _, s in seen do
		ownGate += if s.stops[s.lane] then 1 else 0
		if not s.stops[s.lane] then
			local keys = {}
			for k in s.stops do
				table.insert(keys, k)
			end
			table.insert(missed, `{s.type} {s.lane} first seen d {math.floor(s.d0)} t {string.format("%.1f", s.t0 - tBroke)} stops {table.concat(keys, "+")}`)
		end
	end
	local now = {}
	for _, e in Enemies.list do
		if e.wave == 1 and e.stopped ~= "last" then
			table.insert(now, `{e.lane}:{e.stopped or "-"}@{math.floor(e.d)}`)
		end
	end
	local gs = {}
	for _, g in Gates.list do
		table.insert(gs, `{g.data.id}={math.floor(g.hp)}`)
	end
	table.insert(out, line(west == 6 and east == 5 and wrong == 0 and attrOk and ownGate == 11 and atLast == 11, "m6lanes/P5 two lanes",
		`west {west}, east {east}, Lane attribute set {attrOk}, stopped at own branch gate {ownGate}, at the other {wrong}, at the Last Gate {atLast}{if #missed > 0 then `; missed own gate: {table.concat(missed, "; ")}` else ""}{if atLast < 11 then `; still out {table.concat(now, " ")}; gates {table.concat(gs, " ")}` else ""}`))

	-- P6 fork timing: one Gaki per lane at the same tick, gates broken. Both reach d 115 together.
	A.scene("Match", "ember_pass", "normal")
	for _, id in { "west", "east", "last" } do
		Debug.hooks.damageGate(id, 1e6)
	end
	local a = Debug.hooks.spawn("gaki", "Fire", 1, nil, "west")
	local b = Debug.hooks.spawn("gaki", "Fire", 1, nil, "east")
	local at = {}
	local forkWatch = every(function()
		for _, e in { a, b } do
			if not at[e] and e.d >= 115 then
				at[e] = Enemies.time
			end
		end
	end)
	H.waitFor(function()
		return at[a] ~= nil and at[b] ~= nil
	end, H.realTime(30))
	forkWatch()
	local gap = if at[a] and at[b] then math.abs(at[a] - at[b]) else math.huge
	local pa, pb = Enemies.position(a), Enemies.position(b)
	table.insert(out, line(gap <= 0.2 and (pa - pb).Magnitude < 1, "m6lanes/P6 fork timing", `gap {string.format("%.3f", gap)} s, apart {string.format("%.2f", (pa - pb).Magnitude)} studs past the fork`))

	-- P12 two bosses: Ember Pass wave 15. Two warnings, each BOSS_WARN_SECONDS before its boss.
	A.scene("Match", "ember_pass", "normal")
	local warns, spawns = {}, {}
	local oldWarn, oldSpawned = Waves.onBossWarn, Waves.onBossSpawned
	Waves.onBossWarn = function(boss, element, spawnsAt, lane)
		warns[boss.id] = Waves.clock()
		oldWarn(boss, element, spawnsAt, lane)
	end
	Waves.onBossSpawned = function(e)
		spawns[e.bossDef.id] = { t = Waves.clock(), e = e }
		oldSpawned(e)
	end
	local skipOpen = false
	local small = every(function()
		killSmall()
		if Enemies.bossAlive() and (Waves.skipWindowOpen() or workspace:GetAttribute("VoteKind") == "Skip") then
			skipOpen = true
		end
	end)
	Debug.hooks.gotoWave(15)
	H.waitFor(function()
		return spawns.homura ~= nil and spawns.arashi ~= nil
	end, H.realTime(40))
	local warnGaps = {}
	local warnOk = true
	for _, id in { "homura", "arashi" } do
		local gapT = if warns[id] and spawns[id] then spawns[id].t - warns[id] else -1
		table.insert(warnGaps, `{id} {string.format("%.2f", gapT)} s`)
		warnOk = warnOk and math.abs(gapT - Config.BOSS_WARN_SECONDS) <= 0.2
	end
	local lanesOk = spawns.homura and spawns.homura.e.lane == "west" and spawns.arashi and spawns.arashi.e.lane == "east"
	-- Kill Homura: the bar moves to Arashi and the match goes on.
	if spawns.homura then
		Enemies.damage(spawns.homura.e, spawns.homura.e.hp)
	end
	task.wait(0.3)
	local barMoved = workspace:GetAttribute("BossName") == "Arashi, the Gale Lord"
	local stillWave = Waves.state() == "Wave"
	if spawns.arashi then
		Enemies.damage(spawns.arashi.e, spawns.arashi.e.hp)
	end
	H.waitFor(function()
		return Waves.state() ~= "Wave"
	end, H.realTime(80))
	small()
	table.insert(out, line(warnOk and lanesOk and barMoved and stillWave and not skipOpen and Waves.state() == "Won", "m6lanes/P12 two bosses",
		`warn to spawn {table.concat(warnGaps, ", ")}, lanes west/east {lanesOk}, bar moved to Arashi {barMoved}, wave went on after one {stillWave}, skip opened {skipOpen}, result {Waves.state()}`))

	-- P13 final leak: wave 15, kill Homura, let Arashi leak.
	A.scene("Match", "ember_pass", "normal")
	table.clear(spawns)
	small = every(killSmall)
	Debug.hooks.gotoWave(15)
	H.waitFor(function()
		return spawns.homura ~= nil and spawns.arashi ~= nil
	end, H.realTime(40))
	if spawns.homura then
		Enemies.damage(spawns.homura.e, spawns.homura.e.hp)
	end
	if spawns.arashi then
		spawns.arashi.e.d = Enemies.length() - 1 -- past the Last Gate, a step from the shrine
	end
	H.waitFor(function()
		return Waves.state() ~= "Wave"
	end, H.realTime(20))
	small()
	Waves.onBossWarn, Waves.onBossSpawned = oldWarn, oldSpawned
	table.insert(out, line(Waves.state() == "Lost", "m6lanes/P13 final leak", `result {Waves.state()}, shrine {workspace:GetAttribute("BaseHP")}`))

	A.scene("Match")
	return out
end

return { checks = checks, order = { "m6lanes" } }
