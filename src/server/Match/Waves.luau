-- Wave director (m2-spec §7): Vote > Wave > Break > Wave ... > Won or Lost.
-- Runs on match time: update(dt) gets the scaled frame time, so Studio speed-ups move everything.
-- State the HUD reads lives in workspace attributes: MatchState, Wave, WaveMax, TimerEnds,
-- EnemiesLeft, BaseHP, BaseMax, TeamSize, Kills, Playtime, MapName, NextElements (break only).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local WaveData = require(ReplicatedStorage.Shared.Waves) -- the map in play's table (Waves.setMap)
local Oni = require(ReplicatedStorage.Shared.Oni)
local MapData = require(ReplicatedStorage.Shared.MapData) -- the map in play (Waves.setMap)
local Enemies = require(script.Parent.Enemies)
local Difficulties = require(ReplicatedStorage.Shared.Difficulties)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Islands = require(ReplicatedStorage.Shared.Islands)
local Economy = require(script.Parent.Economy)
local Roster = require(script.Parent.Roster)
local Endless = require(ReplicatedStorage.Shared.Endless)

local Waves = {}
Waves.hold = false -- Studio tests: freeze the start vote timer
Waves.muster = false -- the pre-battle screen holds it (Match/Muster)
Waves.gathering = false -- M4: the team is still arriving (Arrival); the start vote stays closed (review M1)
Waves.onStateChanged = function(_state: string) end
Waves.onWaveStart = function(_wave: number) end
Waves.onBossWarn = function(_boss, _element: string, _spawnsAt: number, _lane: string?) end
Waves.onBossSpawned = function(_e) end
Waves.onBonus = function(_wave: number, _paid: { [Instance]: number }) end
Waves.onReset = function() end
Waves.onFinished = function(_result: string) end -- M4: rewards (Match/Progression)
Waves.cleared = 0 -- waves whose bonus was paid this match (m4-spec 7.1 wavesCleared)
Waves.timeScale = function(): number
	return 1
end
-- Set by the vote module: is a skip allowed right now, and close votes on a wave start.
Waves.onSkipWindow = function(_open: boolean) end

local clock = 0 -- match time
local state = "Vote"
local wave = 0
local timerEnd: number? = nil
local waveStart = 0
local queue = {} -- pending spawns of the current wave: { at, spec, warnAt? }
Waves.capWaits = 0 -- game seconds the spawner has waited on the oni cap (checks read it)
local pendingSpawns = 0 -- spawns started but not yet in Enemies.list
local spawnGen = 0 -- bumped by reset; spawns from an older match do not touch the count
local skipWasOpen = false
local bonusPaid = false
local matchStart = 0
local teamLocked = false
local endless = false -- an Endless run (EN-1): the `Mode` attribute, read at reset

-- The match's last wave: an Endless run has none.
local function lastWave(): number
	return if endless then math.huge else #WaveData
end
local function rowOf(w: number): any
	return if endless then Endless.row(WaveData, w) else WaveData[w]
end

local function set(name: string, value: any)
	workspace:SetAttribute(name, value)
end

-- Oni alive at once for the current team size (Config.PERF.maxOniAlive, A82).
-- Studio perf runs only (DevChecks stressWO2): hold this many oni whatever the team size.
Waves.capOverride = nil :: number?

function Waves.oniCap(): number
	if Waves.capOverride and game:GetService("RunService"):IsStudio() then
		return Waves.capOverride
	end
	local caps = Config.PERF.maxOniAlive
	return caps[math.clamp(Roster.count(), 1, #caps)]
end

function Waves.state(): string
	return state
end
function Waves.wave(): number
	return wave
end
function Waves.clock(): number
	return clock
end

-- Seconds left on the current timer (match time), or nil.
function Waves.timeLeft(): number?
	if timerEnd then
		return math.max(0, timerEnd - clock)
	end
	return nil
end

local function syncTimer()
	if timerEnd then
		set("TimerEnds", workspace:GetServerTimeNow() + (timerEnd - clock) / Waves.timeScale())
	else
		set("TimerEnds", 0)
	end
end
Waves.sync = syncTimer -- the match speed changed: the clients' countdown follows at once

-- The elements of the next wave, in spawn group order, for the break's preview: "Water,Wind".
function Waves.nextElements(): string
	local row = WaveData[wave + 1]
	local seen, list = {}, {}
	for _, g in (if row then row.groups else {}) do
		if g.element and not seen[g.element] then
			seen[g.element] = true
			table.insert(list, g.element)
		end
	end
	return table.concat(list, ",")
end

local function setState(s: string)
	state = s
	set("NextElements", if s == "Break" then Waves.nextElements() else "")
	set("MatchState", s)
	Waves.onStateChanged(s)
end

local function teamSize(): number
	return math.clamp(Roster.count(), 1, 4)
end

function Waves.countFactor(size: number): number
	return 1 + Config.COOP.countPer * (size - 1)
end
function Waves.bossFactor(size: number): number
	return 1 + Config.COOP.bossPer * (size - 1)
end

-- Shrine HP and team size follow the roster until wave 1 starts, then lock.
function Waves.applyTeam()
	if teamLocked then
		return
	end
	local size = teamSize()
	set("TeamSize", size)
	-- Shrine HP by difficulty (m6-spec 7.2), scaled by the co-op factor as in M2.
	local diff = Difficulties.get(workspace:GetAttribute("Difficulty")) or Difficulties.byId.normal
	local max = math.floor(diff.shrine * Waves.countFactor(size) + 0.5)
	set("BaseMax", max)
	set("BaseHP", max)
	Waves.onTeamApplied(size)
end
Waves.onTeamApplied = function(_size: number) end

-- Omens of the map and difficulty in play (m6-spec 7.3): the `Omens` attribute ("swift,siege")
-- and the set Enemies reads at spawn and on its tick.
function Waves.applyOmens()
	local mapId = workspace:GetAttribute("MapId") or Maps.first
	local island = Islands.get(workspace:GetAttribute("IslandId"))
	local id = if island and island.map == mapId then island.id else mapId
	local ids = Islands.omens(id, workspace:GetAttribute("Difficulty") or "normal")
	table.clear(Enemies.omens)
	for _, id in ids do
		Enemies.omens[id] = true
	end
	set("Omens", table.concat(ids, ","))
end
-- A new difficulty or map before wave 1 resizes the shrine and changes the omens.
for _, name in { "Difficulty", "MapId" } do
	workspace:GetAttributeChangedSignal(name):Connect(function()
		Waves.applyOmens()
		Waves.applyTeam()
	end)
end

function Waves.lockTeam()
	Waves.applyTeam()
	teamLocked = true
end

-- Builds the spawn list for wave `w` with the locked team size.
local function buildQueue(w: number)
	local row = rowOf(w)
	local size = workspace:GetAttribute("TeamSize") or 1
	local factor = Waves.countFactor(size)
	local q = {}
	for _, g in row.groups do
		if g.type == "boss" then
			local b = Oni.bosses[g.boss]
			local hp = math.floor(g.hp * Waves.bossFactor(size) + 0.5)
			local shield = if g.shield then math.floor(g.shield * Waves.bossFactor(size) + 0.5) else nil
			table.insert(q, {
				at = g.delay,
				warnAt = g.delay - Config.BOSS_WARN_SECONDS,
				spec = { type = "boss", element = g.element, hp = hp, reward = g.reward, leakRule = g.leak, name = b.name, boss = b, wave = w, lane = g.lane,
					shield = shield, shieldRegenDelay = g.shieldRegenDelay, aura = g.aura, gateHitMult = g.gateHitMult },
			})
		else
			local def = Oni.types[g.type]
			local count = math.floor(g.count * factor + 0.5)
			local gap = if count > 0 then g.gap * g.count / count else g.gap
			local hp = math.floor(def.hp * row.hp + 0.5)
			for i = 0, count - 1 do
				table.insert(q, { at = g.delay + i * gap, spec = { type = g.type, element = g.element, hp = hp, wave = w, lane = g.lane } })
			end
		end
	end
	table.sort(q, function(a, b)
		return a.at < b.at
	end)
	return q
end

-- A boss row of wave w as its spawn spec (Studio hooks spawn one without the wave).
function Waves.bossSpec(w: number, bossId: string): any
	for _, item in buildQueue(w) do
		if item.spec.boss and item.spec.boss.id == bossId then
			return item.spec
		end
	end
	return nil
end

-- Oni of this wave still to come.
local function toCome(): number
	return pendingSpawns + #queue
end

Waves.toCome = function()
	return toCome()
end

local function payBonus()
	if bonusPaid or wave < 1 then
		return
	end
	bonusPaid = true
	if not endless then
		Waves.cleared += 1 -- Endless counts the dead, not the timer (countCleared)
	end
	local amount = rowOf(wave).bonus
	if amount > 0 then
		Waves.onBonus(wave, Economy.award("bonus", amount))
	end
end

function Waves.startWave(w: number)
	if w == 1 then
		Waves.lockTeam()
	end
	if wave >= 1 and not bonusPaid and state == "Wave" then
		payBonus()
	end
	wave = w
	set("Wave", w)
	bonusPaid = false
	-- Spawns still waiting from the last wave (held by the oni cap) come first, in order.
	local leftover = if state == "Wave" then queue else {}
	waveStart = clock
	queue = buildQueue(w)
	if #leftover > 0 then
		local base = leftover[1].at
		local shift = 0
		for _, item in leftover do
			item.at = math.max(0, item.at - base)
			if item.warnAt then
				item.warnAt = math.max(0, item.warnAt - base)
			end
			shift = item.at
		end
		for _, item in queue do
			item.at += shift
			if item.warnAt then
				item.warnAt += shift
			end
		end
		for i = #leftover, 1, -1 do
			table.insert(queue, 1, leftover[i])
		end
	end
	local row = rowOf(w)
	timerEnd = if row.timer then clock + row.timer else nil
	syncTimer()
	setState("Wave")
	syncTimer() -- again: from the vote the match speed only counts once the state is Wave
	Waves.onSkipWindow(false)
	Waves.onWaveStart(w)
end

local function enterBreak()
	payBonus()
	timerEnd = clock + Config.BREAK_SECONDS
	syncTimer()
	setState("Break")
	Waves.onSkipWindow(true)
end

local function finish(result: string)
	timerEnd = nil
	syncTimer()
	queue = {}
	set("Playtime", math.floor(clock - matchStart))
	if result == "Won" then
		Waves.cleared = #WaveData -- the last wave is cleared by winning; its bonus is not paid
	end
	setState(result)
	Waves.onSkipWindow(false)
	Waves.onFinished(result)
end

-- Studio tests: end the match now ("Won" or "Lost"), to look at the results screen.
function Waves.finishNow(result: string)
	assert(result == "Won" or result == "Lost", "Won or Lost")
	finish(result)
end

-- The next wave, early (skip vote) or by timer.
function Waves.advance()
	if state == "Wave" or state == "Break" then
		if wave < lastWave() then
			Waves.startWave(wave + 1)
		end
	end
end

-- The map in play and its wave table (m6-spec 3). The next reset uses them.
function Waves.setMap(data: any, waves: any)
	MapData, WaveData = data, waves
end
function Waves.rows(): any
	return WaveData
end

-- The Clan Map node in play (clan-map-spec 7.3). An id that does not sit on the loaded map falls
-- back to that map's main island.
function Waves.applyIsland()
	local mapId = workspace:GetAttribute("MapId") or Maps.first
	local island = Islands.get(workspace:GetAttribute("IslandId"))
	if not island or island.map ~= mapId then
		island = Islands.of(mapId)
	end
	if island then
		set("IslandId", island.id)
		set("IslandName", island.name)
		set("Theme", island.theme or "")
	end
	set("MapName", if island and island.kind ~= "main" then island.name else MapData.name)
end

-- A new match, in the start vote.
function Waves.reset()
	Enemies.clear()
	teamLocked = false
	queue = {}
	pendingSpawns = 0
	spawnGen += 1
	skipWasOpen = false
	set("EnemiesLeft", 0)
	Waves.capWaits = 0
	wave = 0
	bonusPaid = false
	Waves.cleared = 0
	matchStart = clock
	endless = workspace:GetAttribute("Mode") == "endless"
	set("Wave", 0)
	set("WaveMax", if endless then 0 else #WaveData) -- 0: no last wave
	set("Cleared", 0)
	set("Kills", 0)
	set("Playtime", 0)
	Waves.applyIsland()
	Waves.applyOmens()
	Waves.onReset()
	Waves.applyTeam()
	timerEnd = clock + Config.START_VOTE_SECONDS
	syncTimer()
	setState("Vote")
end

function Waves.skipWindowOpen(): boolean
	if state == "Break" then
		return true
	end
	if state ~= "Wave" or wave >= lastWave() then
		return false
	end
	return #queue == 0 and pendingSpawns == 0 and clock - waveStart >= Config.EARLY_CALL.minWaveSeconds and not Enemies.bossAlive()
end

local function spawnNow(item)
	pendingSpawns += 1
	local gen = spawnGen
	task.spawn(function()
		local spec = item.spec
		-- A failed spawn is logged and dropped; the count always comes down so the wave can end.
		local ok, e = pcall(Enemies.spawn, spec)
		if gen == spawnGen then
			pendingSpawns = math.max(0, pendingSpawns - 1)
		end
		if not ok then
			warn(`[waves] oni spawn failed ({spec.type} {spec.element}): {e}`)
			return
		end
		if spec.boss then
			e.leakRule = spec.leakRule
			e.bossDef = spec.boss
			Waves.onBossSpawned(e)
		end
	end)
end

local lastSync = 0

-- Endless: a wave counts once no oni of it or of any earlier wave is left, so calling waves early
-- or letting the timer stack them never raises the score by itself.
local function countCleared()
	if pendingSpawns > 0 then
		return -- oni on their way into Enemies.list are in neither list
	end
	local oldest = wave + 1
	for _, item in queue do
		oldest = math.min(oldest, item.spec.wave)
	end
	for _, e in Enemies.list do
		if e.alive and e.wave then
			oldest = math.min(oldest, e.wave)
		end
	end
	if oldest - 1 > Waves.cleared then
		Waves.cleared = oldest - 1
		set("Cleared", Waves.cleared)
	end
end

function Waves.update(dt: number)
	clock += dt
	if os.clock() - lastSync > 0.5 then
		lastSync = os.clock()
		syncTimer()
	end
	if state == "Vote" then
		if Waves.hold or Waves.muster then
			timerEnd = clock + Config.START_VOTE_SECONDS
		elseif timerEnd and clock >= timerEnd then
			Waves.startWave(1)
		end
		return
	end
	if state ~= "Wave" and state ~= "Break" then
		return
	end

	if (workspace:GetAttribute("BaseHP") or 0) <= 0 then
		finish("Lost")
		return
	end
	if endless then
		countCleared()
	end

	if state == "Wave" then
		local t = clock - waveStart
		for _, item in queue do
			if item.warnAt and not item.warned and t >= item.warnAt then
				item.warned = true
				local spawnsAt = workspace:GetServerTimeNow() + (item.at - t) / Waves.timeScale()
				Waves.onBossWarn(item.spec.boss, item.spec.element, spawnsAt, item.spec.lane)
			end
		end
		-- Oni cap (m3-spec 7.2, M3-6): while the cap is reached the spawner waits.
		-- The schedule slides later; order and totals do not change.
		local cap = Waves.oniCap()
		if queue[1] and queue[1].at <= t and Enemies.count() + pendingSpawns >= cap then
			for _, item in queue do
				item.at += dt
				if item.warnAt and not item.warned then
					item.warnAt += dt
				end
			end
			Waves.capWaits += dt
		end
		while queue[1] and queue[1].at <= t and Enemies.count() + pendingSpawns < cap do
			spawnNow(table.remove(queue, 1))
		end
		set("EnemiesLeft", toCome() + Enemies.count())

		local allOut = #queue == 0 and pendingSpawns == 0
		if allOut and Enemies.count() == 0 then
			if wave >= lastWave() then
				finish("Won")
			else
				enterBreak()
			end
			return
		end
		if timerEnd and clock >= timerEnd then
			payBonus()
			Waves.startWave(wave + 1)
			return
		end
		local open = Waves.skipWindowOpen()
		if open ~= skipWasOpen then
			skipWasOpen = open
			Waves.onSkipWindow(open)
		end
	elseif state == "Break" then
		set("EnemiesLeft", Enemies.count())
		skipWasOpen = true
		if timerEnd and clock >= timerEnd then
			Waves.startWave(wave + 1)
			return
		end
	end
end

-- Studio: clear the lane and start wave n.
function Waves.gotoWave(n: number)
	Enemies.clear()
	queue = {}
	if n >= 1 then
		Waves.lockTeam()
	end
	bonusPaid = true
	Waves.startWave(n)
end

-- Final boss leak ends the match; the mid boss takes half the shrine's max.
function Waves.leak(e)
	local hp = workspace:GetAttribute("BaseHP") or 0
	local max = workspace:GetAttribute("BaseMax") or 1
	local dmg = e.leak
	if e.leakRule == "all" then
		dmg = hp
	elseif e.leakRule == "half" then
		dmg = math.floor(max / 2 + 0.5)
	end
	set("BaseHP", math.max(0, hp - dmg))
	return dmg
end

return Waves
