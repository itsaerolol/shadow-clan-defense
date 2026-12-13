-- Studio-only test API and scripted acceptance checks. See docs/testing.md.
--
-- Main requires this module and calls Checks.attach. In Studio, attach creates
-- ServerStorage.DevChecks, a BindableFunction. Studio MCP `execute_luau` runs in
-- its own Luau VM (a fresh `require` cache), so it cannot reach the live match
-- modules directly; it calls the BindableFunction instead, and the handler runs
-- here, inside the game's VM, on the same Towers/Enemies/Economy tables.
--
--   return game.ServerStorage.DevChecks:Invoke("help")
--
-- Outside Studio (a published live game) attach does nothing, timeScale() is
-- always 1, and the flags are never set.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MapData = require(ReplicatedStorage.Shared.MapData)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Placement = require(ReplicatedStorage.Shared.Placement)
local Road = require(ReplicatedStorage.Shared.Road)
local Match = script.Parent.Parent.Match
local Enemies = require(Match.Enemies)
local Towers = require(Match.Towers)
local Guard = require(Match.Guard)
local Debug = require(Match.Debug)
local Roster = require(Match.Roster)
local Units = require(ReplicatedStorage.Shared.Units)
local Gates = require(Match.Gates)
local Rig = require(script.Parent.Parent.Core.Rig)
local HitBatch = require(Match.HitBatch)
local EarlyCall = require(ReplicatedStorage.Shared.EarlyCall)
local WaveData = require(ReplicatedStorage.Shared.Waves) -- map 1: bonuses, timers, boss rows

local ENABLED = RunService:IsStudio()

local Checks = {}

function Checks.timeScale(): number
	return Debug.timeScale()
end

local ctx -- { map, handlers, waves }, from Main

-- The boss group of a map 1 wave (v1-balance-spec 8: checks read numbers from shared).
local function bossRow(wave: number): any
	for _, g in WaveData[wave].groups do
		if g.type == "boss" then
			return g
		end
	end
	error(`no boss in wave {wave}`)
end

-- A spot inside the lane's second bend, about 12 studs from two lane segments.
-- A plain valid spot used by the economy checks: lane d, side and offset (world-pass 2.10).
local SPOT = Road.beside(MapData.lanes[1], 60, 1, 7)

-- Every legal spot on a 4 stud grid, nearest to `near` first.
local function spots(near: Vector3?): { Vector3 }
	local out = {}
	local b = Config.PLACE.bounds
	for x = b.minX + 2, b.maxX - 2, 4 do
		for z = b.minZ + 2, b.maxZ - 2, 4 do
			local v = Vector3.new(x, 0, z)
			if Placement.check(v, {}) then
				table.insert(out, v)
			end
		end
	end
	if near then
		table.sort(out, function(a, c)
			return (a - near).Magnitude < (c - near).Magnitude
		end)
	end
	return out
end

---------------------------------------------------------------------------
-- Helpers

local function player(name: string?): Player?
	if name then
		return Players:FindFirstChild(name) :: Player?
	end
	return Players:GetPlayers()[1]
end

local function coins(p: Player): number
	return p:GetAttribute("Coins") or 0
end

local function state(): string
	return workspace:GetAttribute("MatchState")
end

-- Waits (real seconds) until fn() is truthy. Returns whether it happened.
local function waitFor(fn: () -> boolean, timeout: number): boolean
	local t0 = os.clock()
	while not fn() do
		if os.clock() - t0 > timeout then
			return false
		end
		task.wait(0.05)
	end
	return true
end

-- Real seconds for `game` seconds of match time, plus slack.
local function realTime(gameSeconds: number): number
	return gameSeconds / Checks.timeScale() + 5
end

-- Waits `gameSeconds` of match time.
local function gameWait(gameSeconds: number)
	task.wait(gameSeconds / Checks.timeScale())
end

local function towerFor(id: number)
	for _, t in Towers.list do
		if t.id == id then
			return t
		end
	end
	return nil
end

local function newest()
	return Towers.list[#Towers.list]
end

local function unitDef(id: string)
	return require(ReplicatedStorage.Shared.Units).get(id)
end

---------------------------------------------------------------------------
-- API (each also reachable through the BindableFunction)

local api = {}

function api.snapshot()
	local towers = {}
	for _, t in Towers.list do
		table.insert(towers, {
			id = t.id,
			unit = t.unit.id,
			level = t.level,
			damage = t.damage,
			spent = t.spent,
			owner = t.ownerId,
			target = Config.TARGET_MODES[t.target],
			x = math.floor(t.pos.X * 10 + 0.5) / 10,
			z = math.floor(t.pos.Z * 10 + 0.5) / 10,
		})
	end
	local st = Debug.state()
	st.timeScale = Checks.timeScale()
	st.hold = ctx.waves.hold
	st.towers = towers
	return st
end

function api.timeScale(n: number)
	assert(type(n) == "number" and n > 0 and n <= 20, "timeScale must be in (0, 20]")
	Config.DEV.timeScale = n
	return n
end

-- Keep the start vote timer from running down (true) or let it run (false).
function api.hold(on: boolean)
	ctx.waves.hold = on and true or false
	return ctx.waves.hold
end

-- Passes the start vote now.
function api.skipBuild()
	ctx.waves.hold = false
	Debug.startMatch()
	return state() == "Wave"
end

-- Ends whatever is running and starts a fresh match, held in the start vote.
function api.newMatch(): boolean
	Enemies.frozen = false
	Debug.godUnits(false)
	ctx.waves.hold = true
	ctx.waves.reset()
	return state() == "Vote" and #Towers.list == 0
end

function api.coins(amount: number, name: string?)
	local p = assert(player(name), "no player")
	p:SetAttribute("Coins", amount)
	return amount
end

-- Same code path as the PlaceUnit remote (guard + Towers.place).
function api.place(x: number, z: number, facing: number?, unitId: string?, name: string?)
	local p = assert(player(name), "no player")
	local ok, code, reason = Debug.call(p, "PlaceUnit", unitId or "kaen", Vector3.new(x, 0, z), facing or 0)
	return { ok = ok, code = code, reason = reason, id = if ok then newest().id else nil }
end

function api.upgrade(id: number, name: string?)
	local ok, code, reason = Debug.call(assert(player(name), "no player"), "UpgradeUnit", id)
	return { ok = ok, code = code, reason = reason }
end

function api.sell(id: number, name: string?)
	local ok, code, reason = Debug.call(assert(player(name), "no player"), "SellUnit", id)
	return { ok = ok, code = code, reason = reason }
end

function api.target(id: number, name: string?)
	local ok, code, reason = Debug.call(assert(player(name), "no player"), "TargetUnit", id)
	return { ok = ok, code = code, reason = reason }
end

-- One GateAction, as a tap on the panel's button sends it (world-pass 3.5.1; it replaces walking
-- onto a pad). `who` is a player name or a roster entry such as a bot.
function api.gate(id: string, action: string, who: any, ...)
	-- Placed gates (Dev/GtCore): gate spot|place|act|list|legal ...
	if id == "act" then
		id, action, who = action, who, (...)
	elseif api["gate_" .. id] then
		return api["gate_" .. id](action, who, ...)
	end
	local e = if typeof(who) == "Instance" then who else assert(player(who), "no player")
	local ok, code = Debug.call(e, "GateAction", id, action)
	return { ok = ok, code = code }
end

-- Moves the player's character to (x, z), or back to spawn.
function api.moveTo(x: number?, z: number?, name: string?)
	local p = assert(player(name), "no player")
	local char = assert(p.Character, "no character")
	local y = workspace:GetAttribute("GroundY") or 0
	char:PivotTo(CFrame.new(Vector3.new(x or 0, y + 3, z or 0)))
	return true
end

---------------------------------------------------------------------------
-- Scripted checks. Each returns a list of "PASS ..." / "FAIL ..." lines.

local checks = {}
local clearBots -- defined with the co-op checks
local ORDER = { "boot", "unaffordable", "onPath", "upgradeSell", "prewave", "forged", "rate", "units", "types", "looks", "waves", "votes", "gates", "boss", "coop", "review", "m3review", "won", "lost" }

local function line(ok: boolean, name: string, detail: string): string
	return `{if ok then "PASS" else "FAIL"} {name}: {detail}`
end

-- A1: boot state. A2: the start vote passes by its timer.
function checks.boot()
	local p = assert(player(), "no player")
	api.newMatch()
	local st = Debug.state()
	local out = {
		line(st.state == "Vote" and st.wave == 0 and st.shrine.hp == 25 and st.shrine.max == 25 and coins(p) == Config.START_COINS, "boot/A1",
			`state {st.state}, wave {st.wave}, shrine {st.shrine.hp}/{st.shrine.max}, bank {coins(p)}`),
	}
	ctx.waves.hold = false
	local started = waitFor(function()
		return state() == "Wave"
	end, realTime(Config.START_VOTE_SECONDS + 2))
	table.insert(out, line(started and workspace:GetAttribute("Wave") == 1, "boot/A2 start by timer", `state {state()}, wave {workspace:GetAttribute("Wave")}`))
	return out
end

-- A15: clear advances to a break, then the next wave after BREAK_SECONDS; the bonus is paid.
-- A16: the wave timer starts the next wave with oni still alive.
function checks.waves()
	local p = assert(player(), "no player")
	local out = {}
	api.newMatch()
	api.skipBuild()
	local bank = coins(p)
	-- wait for the last spawn of wave 1, then kill everything
	waitFor(function()
		return (workspace:GetAttribute("EnemiesLeft") or 0) == Enemies.count() and Enemies.count() > 0
	end, realTime(30))
	local before = coins(p)
	Debug.killAll()
	local kills = coins(p) - before
	local broke = waitFor(function()
		return state() == "Break"
	end, realTime(2))
	local bonus = coins(p) - before - kills
	table.insert(out, line(broke and bonus == WaveData[1].bonus, "waves/A15 clear -> break", `state {state()}, bonus +{bonus}, kill coins {kills}, bank {bank} -> {coins(p)}`))
	local t0 = ctx.waves.clock()
	local next = waitFor(function()
		return state() == "Wave" and workspace:GetAttribute("Wave") == 2
	end, realTime(Config.BREAK_SECONDS + 2))
	local took = ctx.waves.clock() - t0
	table.insert(out, line(next and math.abs(took - Config.BREAK_SECONDS) < 0.3, "waves/A15 break length", `wave 2 after {string.format("%.2f", took)} s`))

	-- A16: no units, oni held off the shrine; wave 1's timer starts wave 2.
	api.newMatch()
	Enemies.frozen = true
	api.skipBuild()
	local w0 = ctx.waves.clock()
	-- Read the director's clock at the moment wave 2 starts (polling adds up to 0.25 s at scale 5).
	local startedAt
	local oldStart = ctx.waves.onWaveStart
	ctx.waves.onWaveStart = function(w)
		if w == 2 and not startedAt then
			startedAt = ctx.waves.clock()
		end
		oldStart(w)
	end
	local adv = waitFor(function()
		return startedAt ~= nil
	end, realTime(WaveData[1].timer + 5))
	ctx.waves.onWaveStart = oldStart
	local t = (startedAt or ctx.waves.clock()) - w0
	table.insert(out, line(adv and math.abs(t - WaveData[1].timer) < 0.3 and Enemies.count() > 0, "waves/A16 timer", `wave 2 at {string.format("%.2f", t)} s, {Enemies.count()} oni still alive`))
	Enemies.frozen = false
	return out
end

-- A20: a full match with god units and 2 Kaen is won. A21: no units, the match is lost.
local function fullRun(withUnits: boolean, speed: number)
	api.newMatch()
	local prev = Config.DEV.timeScale
	Config.DEV.timeScale = speed
	if withUnits then
		Debug.godUnits(true)
		api.coins(5000)
		api.place(27, -30, 0, "kaen")
		api.place(-33, -70, 0, "kaen")
		api.place(-3, -57, 0, "kaen")
		api.place(-3, 12, 0, "kaen")
	end
	local t0 = os.clock()
	api.skipBuild()
	local ended = waitFor(function()
		return state() == "Won" or state() == "Lost"
	end, 12 * 75 / speed + 30)
	Config.DEV.timeScale = prev
	Debug.godUnits(false)
	return ended, os.clock() - t0
end

function checks.won()
	local ended, secs = fullRun(true, 10)
	local st = Debug.state()
	return { line(ended and st.state == "Won", "won/A20", `{st.state} at wave {st.wave}, shrine {st.shrine.hp}/{st.shrine.max}, {string.format("%.0f", secs)} s real`) }
end

function checks.lost()
	local ended, secs = fullRun(false, 10)
	local st = Debug.state()
	return { line(ended and st.state == "Lost", "lost/A21", `{st.state} at wave {st.wave}, shrine {st.shrine.hp}/{st.shrine.max}, {string.format("%.0f", secs)} s real`) }
end

---------------------------------------------------------------------------
-- A23 / M11: the reference build (m2-spec §13.1) played through Debug.call at real speed.
-- Not in ORDER: each run takes 8 to 10 real minutes. Use `start reference 1` and poll `report`.

local REF = {
	{ "place", "kaen" }, { "place", "kaen" }, { "place", "soyo" }, { "up", "kaen", 1 }, { "place", "iwao" },
	{ "up", "kaen", 2 }, { "place", "shizuku" }, { "up", "kaen", 1 }, { "place", "kaen" }, { "up", "kaen", 2 },
	{ "up", "iwao", 1 }, { "up", "soyo", 1 }, { "place", "soyo" }, { "up", "kaen", 3 }, { "up", "kaen", 1 },
	{ "up", "kaen", 2 }, { "place", "iwao" }, { "up", "kaen", 3 }, { "up", "shizuku", 1 },
}
local PARK = Vector3.new(-30, 0, 5) -- where the real player waits during a reference run

-- The map in play (Map.build sets the attribute).
local function mapData(): any
	return Maps.data(workspace:GetAttribute("MapId") or Maps.first)
end

-- One lane's samples every 2 studs with a weight: the approach and stop rows of the lane's first
-- gate count 3, of any later gate 2, the rest 1. On map 1 that is d 60 to 86 and 180 to 206.
local laneSamples: { [any]: { { any } } } = {}
local function lanePoints(data: any, lane: any)
	if laneSamples[lane] then
		return laneSamples[lane]
	end
	local gates = {}
	for _, g in data.gates do
		if g.lane == nil or g.lane == lane.id then
			table.insert(gates, g)
		end
	end
	table.sort(gates, function(a, b)
		return a.d < b.d
	end)
	local out = {}
	for d = 0, lane.total - 0.01, 2 do
		local w = 1
		for i, g in gates do
			if d >= g.d - 25 and d <= g.d + 1 then
				w = math.max(w, if i == 1 then 3 else 2)
			end
		end
		table.insert(out, { Road.pose(lane, d), w })
	end
	laneSamples[lane] = out
	return out
end

-- Every legal spot on a 2 stud grid, best coverage of one lane for `range` first ("best legal
-- spots near the gates"). A map with several lanes is ranked per lane and placed in turn.
local spotCache = {}
local function rankedSpots(data: any, range: number, lane: any)
	local key = `{data.id} {lane.id} {range}`
	if spotCache[key] then
		return spotCache[key]
	end
	local out = {}
	local b = data.bounds or Config.PLACE.bounds
	for x = b.minX + 1, b.maxX - 1, 2 do
		for z = b.minZ + 1, b.maxZ - 1, 2 do
			local v = Vector3.new(x, 0, z)
			if Placement.check(data, v, {}) then
				local score = 0
				for _, sm in lanePoints(data, lane) do
					if (sm[1] - v).Magnitude <= range then
						score += sm[2]
					end
				end
				table.insert(out, { v, score })
			end
		end
		task.wait()
	end
	table.sort(out, function(a, c)
		return a[2] > c[2]
	end)
	spotCache[key] = out
	return out
end

-- A ninja that targets Strongest is the boss killer: its spot must reach every row where oni
-- stop at the lane's first gate (Gates.stopAt), or a boss standing there is out of its range (A352).
local function reachesStopRows(data: any, lane: any, v: Vector3, range: number): boolean
	local first = nil
	for _, g in data.gates do
		if (g.lane == nil or g.lane == lane.id) and (not first or g.d < first) then
			first = g.d
		end
	end
	local cfg = Config.GATE_STOP
	for row = 0, cfg.rows - 1 do
		local at = Road.pose(lane, first - cfg.distance - row * cfg.rowDepth)
		if Vector2.new(at.X - v.X, at.Z - v.Z).Magnitude > range then
			return false
		end
	end
	return true
end

local function unitSpots(): { Vector3 }
	local o = {}
	for _, t in Towers.list do
		table.insert(o, t.pos)
	end
	return o
end

-- Places one ninja on the best free spot, taking the map's lanes in turn.
local function refPlace(r, unitId: string): boolean
	local def = Units.get(unitId)
	if coins(r.e) < def.cost then
		return false
	end
	local data = mapData()
	local lanes = Maps.lanes(data)
	local others = unitSpots()
	local lane = lanes[r.placed % #lanes + 1]
	local range = def.levels[1].range
	for _, c in rankedSpots(data, range, lane) do
		if (def.target ~= "Strongest" or reachesStopRows(data, lane, c[1], range)) and Placement.check(data, c[1], others) then
			local ok, code = Debug.call(r.e, "PlaceUnit", unitId, c[1], 0)
			if ok then
				r.units[unitId] = r.units[unitId] or {}
				table.insert(r.units[unitId], newest().id)
				table.insert(r.order, newest().id)
				r.placed += 1
				return true
			end
			r.refused[code] = (r.refused[code] or 0) + 1
			return false
		end
	end
	r.refused.NO_SPOT = (r.refused.NO_SPOT or 0) + 1
	return false
end

-- Past the end of the build (opts.squad): upgrade the oldest ninja still below the top tier,
-- else place the next of the squad in turn, up to the team limit.
local function refMore(r): boolean
	for _, id in r.order do
		local t = towerFor(id)
		local nxt = t and t.unit.levels[t.level + 1]
		if nxt then
			if coins(r.e) < nxt.cost then
				return false
			end
			local ok = Debug.call(r.e, "UpgradeUnit", id)
			r.extra += if ok then 1 else 0
			return ok
		end
	end
	if r.placed >= Config.TEAM_LIMIT or not refPlace(r, r.squad[r.placed % #r.squad + 1]) then
		return false
	end
	r.extra += 1
	return true
end

-- Buys the runner's next step if it can. Returns true when a step was taken.
local function refStep(r): boolean
	local s = r.build[r.step]
	if not s then
		return r.squad ~= nil and refMore(r)
	end
	r.units[s[2]] = r.units[s[2]] or {}
	local def = Units.get(s[2])
	if s[1] == "place" then
		if not refPlace(r, s[2]) then
			return false
		end
		r.step += 1
		return true
	end
	local id = r.units[s[2]][s[3]]
	if s[1] == "sell" then -- { "sell", unitId, n }: an opener that the end state does not keep
		local ok, code = Debug.call(r.e, "SellUnit", id)
		if ok then
			r.step += 1
		else
			r.refused[code] = (r.refused[code] or 0) + 1
		end
		return ok
	end
	local t = id and towerFor(id)
	local nxt = t and def.levels[t.level + 1]
	if not nxt then
		r.step += 1 -- nothing to upgrade (should not happen)
		return true
	end
	if coins(r.e) < nxt.cost then
		return false
	end
	local ok, code = Debug.call(r.e, "UpgradeUnit", id)
	if ok then
		r.step += 1
	else
		r.refused[code] = (r.refused[code] or 0) + 1
	end
	return ok
end

-- Which gate the runners should buy now: a broken one at any time, a hurt one (under half HP)
-- between waves.
local function gateJob(): any
	for _, g in Gates.list do
		if g.broken then
			return g
		end
	end
	if state() == "Break" then
		for _, g in Gates.list do
			if g.hp < g.max * 0.5 then
				return g
			end
		end
	end
	return nil
end

local function parkRunner(r)
	if Roster.isBot(r.e) then
		Debug.moveBot(r.e, nil)
	else
		local char = r.e.Character
		if char then
			local data = mapData()
			local at = if data.id == Maps.first then PARK else data.spawn
			char:PivotTo(CFrame.new(at.X, (workspace:GetAttribute("GroundY") or 0) + 3, at.Z))
		end
	end
end

-- opts (M5 balance, m5-spec 13.6): build (steps like REF), stopWave (stop once this wave is
-- over), stopOnLeak (stop at the first gate or shrine damage), noGates (never buy at a gate),
-- squad (ids: keep buying once the build is done, see refMore).
-- Also reports the waves a gate took damage in, the first break, and the final boss.
local function referenceRun(size: number, opts: any?)
	opts = opts or {}
	local build = opts.build or REF
	clearBots()
	api.newMatch()
	if opts.coins then
		api.coins(opts.coins)
	end
	local p = assert(player(), "no player")
	local entries = { p }
	for i = 1, size - 1 do
		table.insert(entries, Debug.addBot(`Ref{i}`))
	end
	local runners = {}
	for _, e in entries do
		local r = { e = e, step = 1, build = build, units = {}, refused = {}, order = {}, placed = 0, extra = 0, squad = opts.squad }
		table.insert(runners, r)
		parkRunner(r)
	end
	ctx.waves.hold = false
	local W = ctx.waves
	local startClock, endClock
	local breaks, wasBroken = {}, {}
	for _, g in Gates.list do
		breaks[g.id] = 0
	end
	local gatePaid, maxAlive = 0, 0
	local deadline = os.clock() + 30 * 60 / Checks.timeScale()
	local gateHp, damagedWaves, firstBreak, leakWave = {}, {}, nil, nil
	local boss = { seen = nil, died = nil, reachedGate = false }
	for _, g in Gates.list do
		gateHp[g.id] = g.hp
	end
	local shrine0 = Debug.state().shrine.hp
	while os.clock() < deadline do
		local st = state()
		if st == "Won" or st == "Lost" then
			break
		end
		if st == "Wave" and not startClock then
			startClock = W.clock()
		end
		local ds = Debug.state()
		maxAlive = math.max(maxAlive, Enemies.count())
		for _, g in Gates.list do
			if g.hp < (gateHp[g.id] or g.hp) and st == "Wave" then
				damagedWaves[ds.wave] = true
				leakWave = leakWave or ds.wave
			end
			if g.broken and not firstBreak then
				firstBreak = ds.wave
			end
			gateHp[g.id] = g.hp
		end
		if ds.shrine.hp < shrine0 then
			leakWave = leakWave or ds.wave
		end
		local bossNow = false
		for _, e in Enemies.list do
			if e.boss and e.alive then
				bossNow = true
				boss.seen = boss.seen or W.clock()
				boss.d = e.d
				if e.stopped then
					boss.reachedGate = true
				end
			end
		end
		if boss.seen and not bossNow and not boss.died then
			boss.died = W.clock()
		end
		if opts.stopOnLeak and leakWave then
			break
		end
		if opts.stopWave and (ds.wave > opts.stopWave or (ds.wave == opts.stopWave and st ~= "Wave" and startClock)) then
			break
		end
		for _, r in runners do
			-- Asked again per runner: the gate changes as soon as one of them buys.
			local g = if opts.noGates then nil else gateJob()
			if g then
				-- A runner with a gate to pay for saves until it can; no build steps meanwhile.
				local price = if g.broken then g.rebuild.cost else g.fortify.cost
				if coins(r.e) >= price then
					api.gate(g.id, if g.broken then "rebuild" elseif g.model:GetAttribute("Repair") then "repair" else "fortify", r.e)
				end
			else
				for _ = 1, 3 do
					if not refStep(r) then
						break
					end
				end
			end
			if st == "Vote" and r.step > math.min(2, #r.build) and not r.e:GetAttribute("Voted") and workspace:GetAttribute("VoteKind") == "Start" then
				Debug.call(r.e, "Vote", "Start")
			end
		end
		for _, g in Gates.list do
			if g.broken and not wasBroken[g.id] then
				breaks[g.id] += 1
			end
			wasBroken[g.id] = g.broken
		end
		task.wait(0.2)
	end
	endClock = W.clock()
	for _, e in entries do
		gatePaid += e:GetAttribute("GatePaid") or 0
	end
	local st = Debug.state()
	local minutes = if startClock then (endClock - startClock) / 60 else 0
	local steps, refused = {}, {}
	for i, r in runners do
		table.insert(steps, `{Roster.name(r.e)} {r.step - 1}/{#r.build}{if r.extra > 0 then ` +{r.extra}` else ""}`)
		for code, n in r.refused do
			table.insert(refused, `{code} x{n}`)
		end
	end
	for _, e in entries do
		if Roster.isBot(e) then
			Debug.removeBot(e)
		end
	end
	parkRunner(runners[1])
	local dw = {}
	for w in damagedWaves do
		table.insert(dw, w)
	end
	table.sort(dw)
	return st, minutes, breaks, gatePaid, steps, refused, {
		damagedWaves = dw, firstBreak = firstBreak, leakWave = leakWave, boss = boss,
		bossSecs = if boss.seen and boss.died then boss.died - boss.seen else nil, maxAlive = maxAlive,
	}
end
Checks.REF = REF
Checks.runBuild = referenceRun

local function refLine(name: string, size: number)
	local st, minutes, breaks, gatePaid, steps, refused = referenceRun(size)
	local ok = st.state == "Won" and minutes >= 8 and minutes <= 10
	return line(ok, name,
		`{st.state} at wave {st.wave}, team {size}, {string.format("%.2f", minutes)} min of waves, shrine {st.shrine.hp}/{st.shrine.max},`
			.. ` gate breaks outer {breaks.outer} inner {breaks.inner}, gate coins {gatePaid}, build steps {table.concat(steps, ", ")}`
			.. (if #refused > 0 then `, refused {table.concat(refused, " ")}` else ""))
end

function checks.reference()
	return { refLine("reference/A23 solo", 1) }
end

function checks.coopReference()
	return { refLine("coopReference/M11 team of 4", 4) }
end

-- (c) A placement the player can't afford is refused and costs nothing.
function checks.unaffordable()
	local p = assert(player(), "no player")
	api.newMatch()
	local cost = unitDef("kaen").cost
	api.coins(cost - 1)
	local r = api.place(SPOT.X, SPOT.Z)
	local ok = not r.ok and r.reason == "Short on coins" and coins(p) == cost - 1 and #Towers.list == 0
	local out = { line(ok, "unaffordable", `{cost - 1} coins, cost {cost} -> {r.reason or "placed"}`) }
	api.coins(cost)
	local r2 = api.place(SPOT.X, SPOT.Z)
	table.insert(out, line(r2.ok and coins(p) == 0, "unaffordable/exact", `{cost} coins -> {if r2.ok then "placed, 0 left" else r2.reason}`))
	return out
end

-- A25: in the start vote, place a Kaen and sell it: the bank is back to the start.
function checks.prewave()
	local p = assert(player(), "no player")
	api.newMatch()
	local r = api.place(SPOT.X, SPOT.Z, 0, "kaen")
	local mid = coins(p)
	local s = api.sell(r.id)
	return { line(r.ok and s.ok and mid == Config.START_COINS - unitDef("kaen").cost and coins(p) == Config.START_COINS, "prewave/A25 full refund", `{Config.START_COINS} -> {mid} -> {coins(p)}`) }
end

-- (d) Placements on the lane (and inside its clearance) are refused; just outside is allowed.
function checks.onPath()
	local p = assert(player(), "no player")
	api.newMatch()
	local lane = MapData.lanes[1] -- d 198 is the straight into the Inner Gate
	local clear = MapData.laneWidth / 2 + Config.PLACE.laneClearance
	local before = coins(p)
	local out = {}
	for _, case in
		{
			{ "centre", 0, false },
			{ "inside clearance", clear - 0.5, false },
			{ "just outside", clear + 0.5, true },
		}
	do
		local pos = Road.beside(lane, 198, 1, case[2])
		local r = api.place(pos.X, pos.Z)
		local want = case[3]
		local ok = if want then r.ok else (not r.ok and r.reason == "Can't place on the path")
		table.insert(out, line(ok, `onPath/{case[1]}`, `{case[2]} studs off the lane -> {if r.ok then "placed" else r.reason}`))
	end
	local cost = unitDef("kaen").cost
	table.insert(
		out,
		line(coins(p) == before - cost and #Towers.list == 1, "onPath/coins", `charged only for the allowed one: {before} -> {coins(p)}`)
	)
	return out
end

-- (e) Upgrade and sell move coins by exactly the configured amounts.
function checks.upgradeSell()
	local p = assert(player(), "no player")
	api.newMatch()
	local unit = unitDef("kaen")
	local start = 2000
	api.coins(start)
	local out = {}
	local r = api.place(SPOT.X, SPOT.Z)
	local expect = start - unit.cost
	table.insert(out, line(r.ok and coins(p) == expect, "upgradeSell/place", `-{unit.cost} -> {coins(p)}`))
	if not r.ok then
		return out
	end
	local spent = unit.cost
	for lvl = 2, #unit.levels do
		local u = api.upgrade(r.id)
		local c = unit.levels[lvl].cost
		expect -= c
		spent += c
		local t = towerFor(r.id)
		table.insert(
			out,
			line(u.ok and coins(p) == expect and t.level == lvl and t.model:GetAttribute("Level") == lvl, `upgradeSell/L{lvl}`, `-{c} -> {coins(p)}, level {t.level}`)
		)
	end
	local u = api.upgrade(r.id)
	table.insert(out, line(not u.ok and u.reason == "Max level" and coins(p) == expect, "upgradeSell/max", `-> {u.reason}`))
	local tg = api.target(r.id)
	local mode = towerFor(r.id).model:GetAttribute("Target")
	table.insert(out, line(tg.ok and mode == Config.TARGET_MODES[2], "upgradeSell/target", `First -> {mode}`))
	-- Selling after wave 1 has started refunds half of everything spent.
	api.skipBuild()
	local model = towerFor(r.id).model
	local refund = math.floor(spent * Config.SELL_REFUND)
	local s = api.sell(r.id)
	expect += refund
	-- The model lingers with Sold for the sell effect (A63), then goes.
	local sold = model:GetAttribute("Sold") == true
	task.wait(Config.SELL_LINGER + 0.1) -- real seconds, like the linger itself
	table.insert(
		out,
		line(
			s.ok and coins(p) == expect and #Towers.list == 0 and sold and model.Parent == nil,
			"upgradeSell/sell",
			`+{refund} (half of {spent}) -> {coins(p)}, Sold {sold}, removed {model.Parent == nil}`
		)
	)
	local again = api.sell(r.id)
	table.insert(out, line(not again.ok and coins(p) == expect, "upgradeSell/sell-twice", `-> {again.reason}`))
	return out
end

-- Forged and refused requests (m2-spec §15.3). Each must return false, change nothing,
-- and add one Guard.log entry with the given code.
function checks.forged()
	local p = assert(player(), "no player")
	api.newMatch()
	api.coins(5000)
	local out = {}
	local good = SPOT
	local function snap()
		return { coins = coins(p), units = #Towers.list, log = #Guard.log }
	end
	local function expect(id: string, want: string, fn: () -> (boolean, string?, string?))
		local before = snap()
		local ok, code = fn()
		local after = snap()
		local last = Guard.log[#Guard.log]
		local logged = after.log == before.log + 1 and last and last.code == want
			or (before.log == 200 and last and last.code == want)
		local same = after.coins == before.coins and after.units == before.units
		table.insert(out, line(not ok and code == want and same and logged, `forged/{id}`, `-> {code or "ACCEPTED"}{if same then "" else ", state changed"}{if logged then "" else ", not logged"}`))
	end
	local call = Debug.call
	expect("F1 unknown unit", "UNKNOWN_UNIT", function() return call(p, "PlaceUnit", "dragon", good, 0) end)
	expect("F2 pos string", "BAD_ARGS", function() return call(p, "PlaceUnit", "kaen", "here", 0) end)
	expect("F3 pos NaN", "BAD_ARGS", function() return call(p, "PlaceUnit", "kaen", Vector3.new(0 / 0, 0, 0), 0) end)
	expect("F4 out of bounds", "OUT_OF_BOUNDS", function() return call(p, "PlaceUnit", "kaen", Vector3.new(9999, 0, 0), 0) end)
	expect("F5 lane centre", "ON_PATH", function() return call(p, "PlaceUnit", "kaen", Road.beside(MapData.lanes[1], 198, 1, 0), 0) end)
	api.coins(0)
	expect("F7 no coins", "NO_COINS", function() return call(p, "PlaceUnit", "kaen", good, 0) end)
	expect("F19 extra arg", "BAD_ARGS", function() return call(p, "PlaceUnit", "kaen", good, 0, string.rep("x", 5000)) end)
	expect("F10 unknown tower", "UNKNOWN_TOWER", function() return call(p, "UpgradeUnit", 99999) end)
	expect("tower id as string", "BAD_ARGS", function() return call(p, "SellUnit", "1") end)

	-- Team limit (v1 grill Q2): 30 of one ninja go down, the 31st is refused.
	api.coins(1e6)
	local free = spots(Vector3.new(-20, 0, -20))
	local used = 0
	local function nextSpot(): Vector3
		while true do
			used += 1
			local v = free[used]
			if not v then
				return Vector3.new(0, 0, 0)
			end
			if Placement.check(v, (function()
				local o = {}
				for _, t in Towers.list do
					table.insert(o, t.pos)
				end
				return o
			end)()) then
				return v
			end
		end
	end
	for _ = 1, Config.TEAM_LIMIT do
		call(p, "PlaceUnit", "kaen", nextSpot(), 0)
	end
	table.insert(out, line(#Towers.list == Config.TEAM_LIMIT, "forged/team placed", `{#Towers.list} units`))
	expect("F9 31st unit", "TOTAL_CAP", function() return call(p, "PlaceUnit", "iwao", nextSpot(), 0) end)

	-- Max level.
	local t1 = Towers.list[1]
	for _ = 2, 4 do
		call(p, "UpgradeUnit", t1.id)
	end
	table.insert(out, line(t1.level == 4, "forged/level 4", `level {t1.level}`))
	expect("F13 upgrade at 4", "MAX_LEVEL", function() return call(p, "UpgradeUnit", t1.id) end)

	-- A bot's unit.
	local bot = Debug.addBot("Aki")
	Debug.setCoins(bot, 1000)
	local ok = call(bot, "PlaceUnit", "kaen", nextSpot(), 0)
	local bt = Towers.list[#Towers.list]
	table.insert(out, line(ok and bt.ownerId == Roster.userId(bot), "forged/bot placed", `owner {bt and bt.ownerId}`))
	expect("F11 upgrade bot's", "NOT_OWNER", function() return call(p, "UpgradeUnit", bt.id) end)
	expect("F12 sell bot's", "NOT_OWNER", function() return call(p, "SellUnit", bt.id) end)
	expect("target bot's", "NOT_OWNER", function() return call(p, "TargetUnit", bt.id) end)
	table.insert(out, line(bt.model.Parent ~= nil, "forged/F12 bot unit kept", "still there"))
	Debug.removeBot(bot)
	expect("not in match", "NOT_IN_MATCH", function() return call(bot, "TargetUnit", 1) end)

	-- F18: any request in an ended match.
	local st = workspace:GetAttribute("MatchState")
	workspace:SetAttribute("MatchState", "Won")
	expect("F18 request in Won", "BAD_STATE", function() return call(p, "TargetUnit", t1.id) end)
	workspace:SetAttribute("MatchState", st)

	-- Logging: forged lines are warn level, normal ones print level; Forged counts only forged.
	local forgedSeen, infoSeen = false, false
	for _, item in Guard.log do
		if item.code == "NOT_OWNER" and item.level == "forged" then
			forgedSeen = true
		elseif item.code == "NO_COINS" and item.level == "info" then
			infoSeen = true
		end
	end
	table.insert(out, line(forgedSeen and infoSeen, "forged/log levels", `forged {forgedSeen}, info {infoSeen}`))
	local nForged = 0
	for code, n in Guard.counts do
		if Guard.FORGED[code] then
			nForged += n
		end
	end
	table.insert(out, line((p:GetAttribute("Forged") or 0) >= nForged - 1, "forged/Forged attribute", `attr {p:GetAttribute("Forged")}, forged codes {nForged} (1 from the bot)`))
	return out
end

-- F17: a flood of 40 calls in one frame is rate limited.
function checks.rate()
	local p = assert(player(), "no player")
	api.newMatch()
	Guard.refill(p)
	local refused, done = 0, 0
	local before = Guard.counts.RATE or 0
	local logBefore = 0
	for _, item in Guard.log do
		if item.code == "RATE" then
			logBefore += 1
		end
	end
	for _ = 1, 40 do
		task.spawn(function()
			local _, code = Debug.callRaw(p, "TargetUnit", 12345)
			if code == "RATE" then
				refused += 1
			end
			done += 1
		end)
	end
	waitFor(function()
		return done == 40
	end, 5)
	local logged = 0
	for _, item in Guard.log do
		if item.code == "RATE" then
			logged += 1
		end
	end
	logged -= logBefore
	return {
		line(refused >= 28 and (Guard.counts.RATE or 0) - before == refused, "rate/F17 refused", `{refused} of 40 refused`),
		line(logged <= 2, "rate/F17 log lines", `{logged} RATE lines`),
	}
end

-- Reads hits on the server as they are batched for clients: { amount, matchup, oni }.
local function watchHits(fn)
	local old = Enemies.onHit
	local hits = {}
	Enemies.onHit = function(pos, amount, matchup, ...)
		table.insert(hits, { amount = amount, matchup = matchup })
		old(pos, amount, matchup, ...)
	end
	local ok, err = pcall(fn, hits)
	Enemies.onHit = old
	if not ok then
		error(err)
	end
	return hits
end

-- A spot outside the Knot: units here reach d about 110 to 130, one pass of the road.
local LANE3 = Road.beside(MapData.lanes[1], 120, 1, 8)

-- A4 to A8: four units, the wheel, splash, slow, boss slow.
function checks.units()
	local p = assert(player(), "no player")
	api.newMatch()
	local out = {}
	-- A4: place all four.
	api.coins(5000)
	local spotsList = spots(Vector3.new(-25, 0, -70))
	local placed = {}
	local four = 0
	for i, id in Units.STARTERS do
		four += Units.get(id).cost
		local r = api.place(spotsList[i * 3].X, spotsList[i * 3].Z, 0, id)
		placed[id] = r
	end
	local elementsOk = true
	for id, r in placed do
		local t = r.ok and towerFor(r.id)
		if not t or t.model:GetAttribute("Element") ~= Units.get(id).element then
			elementsOk = false
		end
	end
	table.insert(out, line(#Towers.list == 4 and coins(p) == 5000 - four and elementsOk, "units/A4 place four", `{#Towers.list} units, bank {coins(p)}, elements {elementsOk}`))

	-- A5: one Kaen L1, a Gaki of each element held still in range.
	api.newMatch()
	api.coins(5000)
	Enemies.frozen = true
	local k = api.place(LANE3.X, LANE3.Z, 0, "kaen")
	local got = {}
	for _, el in { "Wind", "Fire", "Earth", "Water" } do
		local e = Debug.spawn("gaki", el, 10000, 120)
		local hits = watchHits(function(h)
			waitFor(function()
				return #h > 0
			end, realTime(3))
		end)
		got[el] = hits[1] and hits[1].amount
		Enemies.remove(e)
	end
	-- From M4 the saved Level scales damage (7.6); earlier wins may have levelled this Kaen.
	local kt = towerFor(k.id)
	local f = require(ReplicatedStorage.Shared.Progress).power(kt and kt.ownerLevel or 1, kt and kt.ownerStars or 0)
	local function want(m: number): number
		return math.floor(20 * f * m + 0.5)
	end
	table.insert(out, line(got.Wind == want(1.5) and got.Fire == want(1) and got.Earth == want(1) and got.Water == want(0.75), "units/A5 wheel",
		`Wind {got.Wind}, Fire {got.Fire}, Earth {got.Earth}, Water {got.Water} (Level {kt and kt.ownerLevel or 1})`))
	api.sell(k.id)

	-- A6: five Gaki piled at one spot inside one Iwao's range; one hit lowers all five.
	local iw = api.place(LANE3.X, LANE3.Z, 0, "iwao")
	local pile = {}
	for i = 1, 5 do
		table.insert(pile, Debug.spawn("gaki", "Fire", 100, 118 + i * 0.5))
	end
	waitFor(function()
		return towerFor(iw.id).damage > 0
	end, realTime(4))
	gameWait(0.3)
	local hurt = 0
	for _, e in pile do
		if e.hp < e.maxHp then
			hurt += 1
		end
	end
	table.insert(out, line(hurt == 5, "units/A6 splash", `{hurt} of 5 hurt by one Iwao`))
	Debug.killAll()
	api.sell(iw.id)
	Enemies.frozen = false

	-- A7 and A8: slow. Measure speed before the first hit, while slowed, and 3.5 s after the last hit.
	local function slowCase(typeId: string, name: string, want: number)
		Debug.damageGate("outer", 1e6)
		Debug.damageGate("inner", 1e6)
		local sz = api.place(LANE3.X, LANE3.Z, 0, "shizuku")
		local e = Debug.spawn(typeId, "Fire", 1000, 70)
		local base = e.def.speed
		local function speedOver(sec: number): number
			local d0, t0 = e.d, Enemies.time
			gameWait(sec)
			return (e.d - d0) / (Enemies.time - t0)
		end
		local before = speedOver(1)
		local hit = waitFor(function()
			return Enemies.slowed(e)
		end, realTime(10))
		api.sell(sz.id) -- no more hits
		local during = speedOver(1)
		gameWait(2.6)
		local after = speedOver(1)
		local expect = base * (1 - want)
		local ok = hit and math.abs(before - base) / base < 0.05 and math.abs(during - expect) / expect < 0.05 and math.abs(after - base) / base < 0.05
		table.insert(out, line(ok, name, `{string.format("%.2f", before)} -> {string.format("%.2f", during)} (want {string.format("%.2f", expect)}) -> {string.format("%.2f", after)}`))
		Enemies.remove(e)
	end
	slowCase("gaki", "units/A7 slow", 0.35)
	slowCase("boss", "units/A8 boss slow", 0.175)
	return out
end

-- A9: one of each type. HP, speed and Type match the data; Kakeri reaches the Outer Gate first.
function checks.types()
	api.newMatch()
	local Oni = require(ReplicatedStorage.Shared.Oni)
	local out = {}
	local list = {}
	for _, id in { "gaki", "kakeri", "dozan" } do
		local e = Debug.spawn(id, "Fire", 1)
		list[id] = e
		local def = Oni.types[id]
		local m = e.model
		local ok = e.hp == def.hp and m:GetAttribute("MaxHp") == def.hp and m:GetAttribute("Type") == id and Enemies.speed(e) == def.speed
		table.insert(out, line(ok, `types/A9 {id}`, `hp {e.hp}, speed {Enemies.speed(e)}, Type {m:GetAttribute("Type")}`))
	end
	local first
	waitFor(function()
		for id, e in list do
			if e.d >= MapData.gates[1].d and not first then
				first = id
			end
		end
		return first ~= nil
	end, realTime(20))
	table.insert(out, line(first == "kakeri", "types/A9 first to the Outer Gate", tostring(first)))
	Debug.killAll()
	return out
end

-- V10 (m3-spec 8.5): Part pieces per built look, 14 or fewer, boss 24 or fewer, counted on the
-- live templates. V8: every catalog id is 0 until the owner approves the shortlist (A4).
function checks.looks()
	local Looks = require(ReplicatedStorage.Shared.Looks)
	local Rarity = require(ReplicatedStorage.Shared.Rarity)
	local out = {}
	local worst, over = 0, {}
	local count = 0
	local function scan(folder: Instance?)
		for _, m in if folder then folder:GetChildren() else {} do
			local n = m:GetAttribute("Pieces")
			if typeof(n) == "number" then
				count += 1
				-- M5-17: Epic and Legendary looks may add 9 and 12 pieces past the 14 rule.
				local unit = Units.get(m.Name)
				local extra = if unit and (unit.rarity == "Epic" or unit.rarity == "Legendary") then Rarity.PIECES[unit.rarity] else 0
				local cap = if string.find(m.Name, "^boss") then 24 else 14 + extra
				if n > cap then
					table.insert(over, `{m.Name} {n}/{cap}`)
				end
				worst = math.max(worst, n)
			end
		end
	end
	scan(ReplicatedStorage:FindFirstChild("UnitTemplates"))
	scan(ServerStorage:FindFirstChild("OniTemplates"))
	table.insert(out, line(count == #Units.list + 24 and #over == 0, "looks/V10 piece budget", `{count} templates, most {worst}, over: {table.concat(over, ", ")}`))
	local ids = 0
	local all = { Looks.hero() }
	for _, el in { "Fire", "Wind", "Earth", "Water" } do
		table.insert(all, Looks.ninja(el, el))
		for _, t in { "gaki", "kakeri", "dozan", "boss" } do
			table.insert(all, Looks.oni(t, t, el))
		end
	end
	for _, l in all do
		ids += l.shirt + l.pants + l.face
		for _, w in l.wear do
			ids += w.id
		end
	end
	table.insert(out, line(ids == 0, "looks/V8 no catalog ids", `sum of ids {ids} over {#all} looks`))
	return out
end

-- F14 to F16, A17 (skip with early call), A22 (replay resets everything).
function checks.votes()
	local p = assert(player(), "no player")
	local out = {}
	api.newMatch()
	local call = Debug.call
	local function refused(id: string, want: string, ok: boolean, code: string?)
		table.insert(out, line(not ok and code == want, `votes/{id}`, `-> {code or "ACCEPTED"}`))
	end
	refused("F14 skip in Vote", "VOTE_CLOSED", call(p, "Vote", "Skip"))
	refused("F16 bad kind", "BAD_KIND", call(p, "Vote", "Nuke"))
	local bot = Debug.addBot("Ren")
	call(p, "Vote", "Start")
	refused("F15 twice", "ALREADY_VOTED", call(p, "Vote", "Start"))
	table.insert(out, line(workspace:GetAttribute("VoteYes") == 1 and workspace:GetAttribute("VoteNeed") == 2 and state() == "Vote", "votes/F15 counted once", `yes {workspace:GetAttribute("VoteYes")}/{workspace:GetAttribute("VoteNeed")}, {state()}`))
	Debug.removeBot(bot)
	table.insert(out, line(state() == "Wave", "votes/leaver passes the vote", `need drops to 1 -> {state()}`))

	-- A17: wave 2, wait for the skip window, vote.
	api.newMatch()
	api.skipBuild()
	Debug.gotoWave(2)
	local opened = waitFor(function()
		return workspace:GetAttribute("VoteKind") == "Skip"
	end, realTime(40))
	local left = math.floor(ctx.waves.timeLeft() or 0)
	local alive = Enemies.count()
	local before = coins(p)
	local ok = call(p, "Vote", "Skip")
	local gained = coins(p) - before
	local want = if alive > 0 then math.min(40, left) else 0
	local bonus = WaveData[2].bonus -- the skipped wave's bonus is paid too
	table.insert(out, line(opened and ok and workspace:GetAttribute("Wave") == 3 and gained == want + bonus, "votes/A17 skip",
		`opened {opened}, wave {workspace:GetAttribute("Wave")}, +{gained} (early call {want} for {left} s left, plus wave bonus {bonus})`))

	-- No skip during wave 12.
	Debug.gotoWave(12)
	gameWait(1)
	table.insert(out, line(workspace:GetAttribute("VoteKind") == "", "votes/no skip on the last wave", `VoteKind "{workspace:GetAttribute("VoteKind")}"`))

	-- A22: lose, then replay.
	api.coins(1000)
	api.place(27, -30, 0, "kaen")
	Debug.killAll()
	workspace:SetAttribute("BaseHP", 0)
	waitFor(function()
		return state() == "Lost"
	end, realTime(2))
	local unitsBefore = #Towers.list
	local r = call(p, "Vote", "Replay")
	local st = Debug.state()
	table.insert(out, line(r and st.state == "Vote" and st.wave == 0 and coins(p) == Config.START_COINS and st.shrine.hp == st.shrine.max and st.units == 0 and st.oni == 0,
		"votes/A22 replay", `{st.state}, wave {st.wave}, bank {coins(p)}, shrine {st.shrine.hp}/{st.shrine.max}, units {unitsBefore} -> {st.units}, oni {st.oni}`))
	return out
end

local function gate(id: string)
	return Debug.state().gates[id]
end

-- A10 to A14: gates block, break, rebuild, fortify at the whole price; leaks by type.
function checks.gates()
	local p = assert(player(), "no player")
	local out = {}
	local outer = MapData.gates[1]
	api.newMatch()
	-- A10: three Gaki stop at d 82.5 and hit the Outer Gate for 12 per second.
	local list = {}
	for i = 1, 3 do
		table.insert(list, Debug.spawn("gaki", "Fire", 1, 70 + i * 0.4))
	end
	waitFor(function()
		for _, e in list do
			if not e.stopped then
				return false
			end
		end
		return true
	end, realTime(6))
	local ds = {}
	for _, e in list do
		table.insert(ds, string.format("%.1f", e.d))
	end
	local hp0, t0 = gate("outer").hp, Enemies.time
	-- 6 s, not 3: hits land on a tick, and one tick at the window edge moved a 3 s rate to 14.2.
	gameWait(6)
	local rate = (hp0 - gate("outer").hp) / (Enemies.time - t0)
	local shrine = workspace:GetAttribute("BaseHP")
	table.insert(out, line(list[1].d == outer.d - 2.5 and list[3].d == outer.d - 2.5 and math.abs(rate - 12) < 1.5 and shrine == 25, "gates/A10 block",
		`stopped at {table.concat(ds, ", ")}, gate loses {string.format("%.1f", rate)}/s, shrine {shrine}`))

	-- A11: break it. The pile walks on to the Inner Gate.
	Debug.damageGate("outer", 300)
	local g = gate("outer")
	local moved = waitFor(function()
		for _, e in list do
			if not (e.alive and e.stopped == "inner") then
				return false
			end
		end
		return true
	end, realTime(22)) -- the gates are 120 studs of road apart
	table.insert(out, line(g.broken and moved, "gates/A11 break", `broken {g.broken}, pile at the Inner Gate {moved}`))
	Debug.killAll()

	-- A12: rebuild from the gate panel with 1000 coins.
	api.coins(1000)
	local rebuilt = api.gate("outer", "rebuild").ok
	g = gate("outer")
	table.insert(out, line(rebuilt and not g.broken and coins(p) == 700 and g.hp == g.max and g.rebuildPrice == 380, "gates/A12 rebuild",
		`bank 1000 -> {coins(p)}, hp {g.hp}/{g.max}, rebuild price {g.rebuildPrice}`))

	-- A13: the whole price or nothing: 100 coins buy nothing, 500 buy level 1 for 250.
	api.coins(100)
	local first = api.gate("outer", "fortify")
	local early, why = first.ok, first.code
	local short = coins(p)
	api.coins(500)
	local paid = api.gate("outer", "fortify").ok
	g = gate("outer")
	table.insert(out, line(not early and why == "NO_COINS" and short == 100 and paid and g.level == 1 and g.max == 400 and g.hp == 400 and g.price == 350 and coins(p) == 250, "gates/A13 whole price",
		`with 100: {why}, bank {short}; then level {g.level}, max {g.max}, price {g.price}, bank {coins(p)}`))

	-- A14: both gates down, one Gaki and one Dozan leak: shrine 20 -> 16.
	Debug.damageGate("outer", 1e6)
	Debug.damageGate("inner", 1e6)
	local before = workspace:GetAttribute("BaseHP")
	Debug.spawn("gaki", "Fire", 100, 230) -- the shrine is at d 245
	Debug.spawn("dozan", "Fire", 100, 235)
	waitFor(function()
		return Enemies.count() == 0
	end, realTime(8))
	table.insert(out, line(before == 25 and workspace:GetAttribute("BaseHP") == 21, "gates/A14 leak", `shrine {before} -> {workspace:GetAttribute("BaseHP")}`))
	return out
end

-- A18: no skip while the boss lives. A19: the banner fires 10 s before the boss walks out.
function checks.boss()
	local out = {}
	api.newMatch()
	api.skipBuild()
	local W = ctx.waves
	local warnAt, spawnAt, spawned
	local oldWarn, oldSpawn = W.onBossWarn, W.onBossSpawned
	W.onBossWarn = function(...)
		warnAt = W.clock()
		oldWarn(...)
	end
	W.onBossSpawned = function(e)
		spawnAt = W.clock()
		spawned = e
		oldSpawn(e)
	end
	Debug.gotoWave(6)
	local ok = pcall(function()
		waitFor(function()
			return spawned ~= nil
		end, realTime(16))
	end)
	W.onBossWarn, W.onBossSpawned = oldWarn, oldSpawn
	local gap = if warnAt and spawnAt then spawnAt - warnAt else -1
	table.insert(out, line(ok and math.abs(gap - Config.BOSS_WARN_SECONDS) <= 0.2, "boss/A19 banner timing", `warn to spawn {string.format("%.2f", gap)} s`))
	table.insert(out, line(spawned and spawned.hp == bossRow(6).hp and workspace:GetAttribute("BossName") == "Gan, the Stone Lord" and workspace:GetAttribute("BossMax") == bossRow(6).hp, "boss/Gan",
		`hp {spawned and spawned.hp}, BossName "{workspace:GetAttribute("BossName")}"`))
	-- A18: watch the vote slot until 35 s into the wave.
	local skipSeen = false
	local t0 = W.clock()
	while W.clock() - t0 < 23 and spawned and spawned.alive do
		if workspace:GetAttribute("VoteKind") == "Skip" then
			skipSeen = true
		end
		task.wait(0.1)
	end
	table.insert(out, line(not skipSeen and spawned.alive, "boss/A18 no skip while alive", `skip seen {skipSeen}, boss alive {spawned and spawned.alive}`))
	-- Killing the boss pays its reward and clears the bar.
	local p = assert(player(), "no player")
	local before = coins(p)
	Enemies.damage(spawned, spawned.hp)
	gameWait(0.3)
	table.insert(out, line(coins(p) - before == bossRow(6).reward and workspace:GetAttribute("BossName") == "", "boss/reward", `+{coins(p) - before}, bar cleared {workspace:GetAttribute("BossName") == ""}`))
	return out
end

-- Removes every Studio bot from the roster.
function clearBots()
	for i = #Roster.list, 1, -1 do
		local e = Roster.list[i]
		if Roster.isBot(e) then
			Debug.removeBot(e)
		end
	end
end

local function team(n: number): { Instance }
	clearBots()
	api.newMatch()
	local bots = {}
	for i = 1, n - 1 do
		table.insert(bots, Debug.addBot(`Bot{i}`))
	end
	return bots
end

-- M1 to M10: co-op scaling, shares, votes, shared pads, ownership, caps, leavers.
function checks.coop()
	local p = assert(player(), "no player")
	local out = {}
	local W = ctx.waves
	-- M1: team size, wave 1 oni count, gates and shrine.
	local wantGates = { { 480, 640, 40 }, { 660, 880, 55 }, { 840, 1120, 70 } } -- shrine 25 solo (A373)
	local wantCount = { 16, 22, 28 }
	for n = 2, 4 do
		team(n)
		local st = Debug.state()
		local g = wantGates[n - 1]
		local gatesOk = st.gates.outer.max == g[1] and st.gates.inner.max == g[2] and st.shrine.max == g[3]
		-- count wave 1 spawns
		Enemies.frozen = true
		api.skipBuild()
		waitFor(function()
			return (workspace:GetAttribute("EnemiesLeft") or 0) == Enemies.count() and Enemies.count() > 0
		end, realTime(30))
		local count = Enemies.count()
		Enemies.frozen = false
		table.insert(out, line(workspace:GetAttribute("TeamSize") == n and count == wantCount[n - 1] and gatesOk, `coop/M1 team of {n}`,
			`TeamSize {workspace:GetAttribute("TeamSize")}, wave 1 oni {count}, gates {st.gates.outer.max}/{st.gates.inner.max}, shrine {st.shrine.max}`))
	end

	-- M2: Gan with 4 players.
	team(4)
	api.skipBuild()
	local gan
	local old = W.onBossSpawned
	W.onBossSpawned = function(e)
		gan = e
		old(e)
	end
	Debug.gotoWave(6)
	waitFor(function()
		return gan ~= nil
	end, realTime(15))
	W.onBossSpawned = old
	table.insert(out, line(gan and gan.maxHp == math.floor(bossRow(6).hp * W.bossFactor(4) + 0.5), "coop/M2 boss scaling", `Gan HP {gan and gan.maxHp}`))

	-- M3: kill share. Team of 4, 50 Gaki killed, each bank gets its share.
	team(4)
	local banks = {}
	for _, e in Roster.list do
		banks[e] = coins(e :: any)
	end
	Enemies.frozen = true
	for _ = 1, 50 do
		local e = Debug.spawn("gaki", "Fire", 1, 10)
		Enemies.damage(e, e.hp)
	end
	Enemies.frozen = false
	local share = 50 * require(ReplicatedStorage.Shared.Oni).types.gaki.reward * math.floor(Config.COOP.killShare[4] * 100 + 0.5) // 100
	local gains = {}
	local allOk = true
	for _, e in Roster.list do
		local d = coins(e :: any) - banks[e]
		table.insert(gains, tostring(d))
		if d ~= share then
			allOk = false
		end
	end
	table.insert(out, line(allOk, "coop/M3 kill share", `gains {table.concat(gains, ", ")}`))

	-- M4: bonus share. Team of 2, clear wave 1: each gets its share of the bonus.
	local bots = team(2)
	api.skipBuild()
	waitFor(function()
		return (workspace:GetAttribute("EnemiesLeft") or 0) == Enemies.count() and Enemies.count() > 0
	end, realTime(30))
	local beforeKill = {}
	for _, e in Roster.list do
		beforeKill[e] = coins(e :: any)
	end
	local killShare = 0
	for _, e in Enemies.list do
		killShare += e.reward
	end
	Debug.killAll()
	waitFor(function()
		return state() == "Break"
	end, realTime(2))
	local bonusOk = true
	local bonusGains = {}
	for _, e in Roster.list do
		local d = coins(e :: any) - beforeKill[e]
		table.insert(bonusGains, tostring(d))
		-- kill coins at half share: killShare * 0.5 (whole coins, remainders kept)
		if d - math.floor(killShare * 50 / 100) ~= WaveData[1].bonus * math.floor(Config.COOP.bonusShare[2] * 100 + 0.5) // 100 then
			bonusOk = false
		end
	end
	table.insert(out, line(bonusOk, "coop/M4 bonus share", `gains {table.concat(bonusGains, ", ")} (kills {math.floor(killShare * 50 / 100)} + bonus {WaveData[1].bonus * math.floor(Config.COOP.bonusShare[2] * 100 + 0.5) // 100})`))

	-- M5: votes needed 2, 2, 3 for teams of 2, 3, 4.
	local passAt = {}
	for n = 2, 4 do
		local tb = team(n)
		local voters = { p }
		for _, b in tb do
			table.insert(voters, b)
		end
		local passed = 0
		for i, v in voters do
			Debug.call(v, "Vote", "Start")
			if state() == "Wave" then
				passed = i
				break
			end
		end
		table.insert(passAt, tostring(passed))
	end
	table.insert(out, line(table.concat(passAt, ",") == "2,2,3", "coop/M5 vote counts", `passed at {table.concat(passAt, ", ")} votes for 2, 3, 4 players`))

	-- M6: team of 3, one bot votes, a non-voter leaves: need 2 of 2, passes on the last vote.
	local b3 = team(3)
	Debug.call(b3[1], "Vote", "Start")
	Debug.removeBot(b3[2])
	local needNow = workspace:GetAttribute("VoteNeed")
	local stillVote = state() == "Vote"
	Debug.call(p, "Vote", "Start")
	table.insert(out, line(needNow == 2 and stillVote and state() == "Wave", "coop/M6 voter leaves", `need {needNow}, still open {stillVote}, then {state()}`))

	-- M7: two taps, one after the other. Each payer pays the whole price of the level they bought.
	local b7 = team(2)[1]
	api.coins(1000)
	Debug.setCoins(b7, 1000)
	local first = api.gate("outer", "fortify", b7).ok
	local second = api.gate("outer", "fortify").ok
	table.insert(out, line(first and second and coins(b7 :: any) == 750 and coins(p) == 650 and b7:GetAttribute("GatePaid") == 250 and p:GetAttribute("GatePaid") == 350, "coop/M7 one payer each",
		`teammate {first}, then {second}; banks {coins(b7 :: any)} and {coins(p)}, level {Debug.state().gates.outer.level}`))

	-- M8: bot places a Kaen; the player cannot sell it.
	Debug.setCoins(b7, 1000)
	local okb = Debug.call(b7, "PlaceUnit", "kaen", LANE3, 0)
	local bt = Towers.list[#Towers.list]
	local ok8, code8 = Debug.call(p, "SellUnit", bt.id)
	table.insert(out, line(okb and not ok8 and code8 == "NOT_OWNER" and bt.model.Parent ~= nil, "coop/M8 ownership", `-> {code8}`))

	-- M9: a team of 4 still has the full team limit each (v1 grill Q2).
	team(4)
	api.coins(1e6)
	local free = spots(Vector3.new(-20, 0, -20))
	local placed, last = 0, nil
	for _, v in free do
		local ok, code = Debug.call(p, "PlaceUnit", "kaen", v, 0)
		if ok then
			placed += 1
		elseif code == "TOTAL_CAP" then
			last = code
			break
		end
	end
	table.insert(out, line(placed == Config.TEAM_LIMIT and last == "TOTAL_CAP", "coop/M9 team limit", `{placed} placed, then {last}`))

	-- M10: team of 2, the bot places 2 units, leaves mid wave. Units keep shooting; TeamSize stays 2.
	local b10 = team(2)[1]
	Debug.setCoins(b10, 1000)
	Debug.call(b10, "PlaceUnit", "kaen", LANE3, 0)
	Debug.call(b10, "PlaceUnit", "kaen", Road.beside(MapData.lanes[1], 130, 1, 8), 0)
	local mine = {}
	for _, t in Towers.list do
		if t.ownerId == Roster.userId(b10) then
			table.insert(mine, t)
		end
	end
	api.skipBuild()
	Debug.removeBot(b10)
	local dmg0 = mine[1].damage + mine[2].damage
	waitFor(function()
		return mine[1].damage + mine[2].damage > dmg0
	end, realTime(25))
	table.insert(out, line(#mine == 2 and mine[1].model.Parent ~= nil and mine[1].damage + mine[2].damage > dmg0 and workspace:GetAttribute("TeamSize") == 2, "coop/M10 leaver",
		`units kept {#mine}, damage after leaving {mine[1].damage + mine[2].damage - dmg0}, TeamSize {workspace:GetAttribute("TeamSize")}`))
	clearBots()
	return out
end

---------------------------------------------------------------------------
-- M3 performance (m3-spec 7.3, 8.7)

local function gatesHuge()
	for _, g in Gates.list do
		g.max = 1000000
		g.hp = 1000000
		g.broken = false
		if g.model then
			g.model:SetAttribute("Hp", g.hp)
			g.model:SetAttribute("Max", g.max)
		end
	end
end

-- Server heartbeat sampler: mean and max of Stats.HeartbeatTimeMs, read every second.
local function heartbeatSampler()
	local Stats = game:GetService("Stats")
	local samples = {}
	local running = true
	task.spawn(function()
		while running do
			table.insert(samples, Stats.HeartbeatTimeMs)
			task.wait(1)
		end
	end)
	return function()
		running = false
		local sum, max = 0, 0
		for _, v in samples do
			sum += v
			max = math.max(max, v)
		end
		return { mean = if #samples > 0 then sum / #samples else 0, max = max, n = #samples }
	end
end

-- stress oni units seconds: a pile of oni at the Outer Gate under fire from max-level units
-- that deal 0 damage. Runs in the background; poll `report`.
local stressJob = { running = false, text = "" }
local stressCap: number? = nil -- set by stressWO2 for the run it starts
local stressScene: any = nil -- set by vp1 for the run it starts: { team, each, tier }
local stressTypes: { string }? = nil -- set by stressProof: the oni types the run spawns
-- R1 to R5: the tests the M2 review asked for (docs/reviews/m2-review.md).
function checks.review()
	local p = assert(player(), "no player")
	local out = {}
	local W = ctx.waves

	-- R1 (M1): a rejoin keeps its bank, units and caps; the units answer to the new instance.
	local bots = team(2)
	local bot = bots[1]
	Debug.setCoins(bot, 1000)
	local placed = Debug.call(bot, "PlaceUnit", "kaen", SPOT, 0)
	local tid = placed and newest().id
	Debug.setCoins(bot, 37)
	local again = Roster.rejoinBot(bot) :: Instance
	local up = again and Debug.call(again, "TargetUnit", tid)
	table.insert(out, line(placed and again ~= nil and coins(again :: any) == 37 and again:GetAttribute("UnitCount") == 1 and up == true,
		"review/R1 rejoin keeps bank and units",
		`coins {again and coins(again :: any)} (left with 37), units {again and again:GetAttribute("UnitCount")}, target own unit {up}`))
	api.newMatch()
	table.insert(out, line(again ~= nil and coins(again :: any) == Config.START_COINS, "review/R1 new match drops kept banks", `coins {again and coins(again :: any)}`))

	-- R2 (H1): a 5th entry is refused; team values stay at 4.
	team(4)
	local fifth = Debug.addBot("Fifth")
	table.insert(out, line(fifth == nil and Roster.count() == 4 and workspace:GetAttribute("TeamSize") == 4 and workspace:GetAttribute("VoteNeed") == 3,
		"review/R2 fifth player refused",
		`added {fifth ~= nil}, roster {Roster.count()}, TeamSize {workspace:GetAttribute("TeamSize")}, vote need {workspace:GetAttribute("VoteNeed")}`))

	-- R3 (M2): template builds and oni spawns that throw do not stall anything.
	Rig.failNext = 3
	local model, err = Rig.trySpawn(require(ReplicatedStorage.Shared.Looks).ninja("Test", "Fire"), Vector3.zero, 0, ServerStorage, { still = true, label = false })
	Rig.failNext = 0
	table.insert(out, line(model == nil and err ~= nil, "review/R3 template build failure is caught", `model {model ~= nil}, error {err}`))
	team(1)
	Enemies.failNext = 3
	api.skipBuild()
	local allOut = waitFor(function()
		return W.toCome() == 0
	end, realTime(60))
	Enemies.failNext = 0
	Debug.killAll()
	local ended = waitFor(function()
		return state() == "Break"
	end, realTime(10))
	table.insert(out, line(allOut and ended, "review/R3 wave ends after failed spawns", `all spawns done {allOut}, wave cleared {ended} ({state()})`))

	-- R4 (M4): a full gate at the last level takes nothing; once hurt it takes the repair price.
	bots = team(2)
	bot = bots[1]
	local g = Gates.byId.outer
	while g.level < MapData.gate.levels do
		Gates.fortify(g, bot)
	end
	Debug.setCoins(bot, 3000)
	local atFull = api.gate("outer", "repair", bot)
	local okFull, why4 = atFull.ok, atFull.code
	local full = coins(bot :: any)
	Gates.damage(g, 50)
	local price = g.fortify.cost
	local okHurt = api.gate("outer", "repair", bot).ok
	local hurt = coins(bot :: any)
	table.insert(out, line(not okFull and why4 == "MAX_LEVEL" and full == 3000 and okHurt and hurt == 3000 - price and g.hp == g.max, "review/R4 repair at full HP",
		`level {g.level}, full gate: {why4}, hurt gate: {3000 - hurt} taken`))

	-- R5 (L2): early call in a team of 4 pays what the card shows (EarlyCall.each).
	team(4)
	Enemies.frozen = true
	api.skipBuild()
	Debug.gotoWave(2)
	local opened = waitFor(function()
		return workspace:GetAttribute("VoteKind") == "Skip"
	end, realTime(40))
	local bonus = 0
	local oldBonus = W.onBonus
	W.onBonus = function(w, paid)
		bonus = paid[p] or 0
		oldBonus(w, paid)
	end
	local before = coins(p)
	local left = W.timeLeft() or 0
	local want = EarlyCall.each(left, 4)
	for _, e in Roster.list do
		Debug.call(e, "Vote", "Skip")
	end
	W.onBonus = oldBonus
	Enemies.frozen = false
	local early = coins(p) - before - bonus
	table.insert(out, line(opened and want > 0 and early == want, "review/R5 early call share",
		`{math.floor(left)} s left, card {want}, paid {early} (+{bonus} wave bonus)`))

	clearBots()
	api.newMatch()
	return out
end

-- stress oni units seconds [damage] [rigs]: damage "on" lets the units kill oni (normal hp, so
-- death effects run all through); rigs (default 3) are extra player-like R15 rigs with their
-- accessories beside the hero, so the scene holds 4 player characters (m3 review H1).
-- kit: comma list of unit ids to field in turn (default the four Commons; M5 review R7).
function api.stress(oni: number?, units: number?, seconds: number?, damage: string?, rigs: number?, kit: string?)
	if stressJob.running then
		return "already running"
	end
	oni, units, seconds = oni or 60, units or 28, seconds or 40
	local lethal = damage == "on"
	local extraRigs = rigs or 3
	local rigModels = {}
	stressJob.running = true
	stressJob.text = ""
	ctx.waves.capOverride = stressCap
	stressCap = nil
	local scene = stressScene
	stressScene = nil
	local onlyTypes = stressTypes
	stressTypes = nil
	task.spawn(function()
		local ok, err = pcall(function()
			clearBots()
			api.newMatch()
			local p = assert(player(), "no player")
			local owners = { p }
			for i = 1, (if scene then scene.team else 4) - 1 do
				table.insert(owners, Debug.addBot(`Stress{i}`))
			end
			for _, e in owners do
				e:SetAttribute("Coins", 100000)
			end
			-- Place before the match so caps follow the team of 4.
			local ids = if kit then string.split(kit, ",") else { "kaen", "soyo", "iwao", "shizuku" }
			local placed = 0
			local near = Gates.list[1].data.pos
			if scene then
				-- VP1: every owner fields `each` of the four starters at one tier, packed round
				-- the Outer Gate (devPlace skips prices and the team limit).
				local free = spots(near)
				for oi, owner in owners do
					local id = if owner:IsA("Player") then (owner :: Player).UserId else -oi
					for n = 1, scene.each do
						local spot = free[placed + 1]
						if not spot then
							break
						end
						Towers.devPlace(id, ids[(n - 1) % #ids + 1], spot, scene.tier)
						placed += 1
					end
				end
			elseif kit then
				-- Stress bots field only the default hotbar, so a kit goes in through devPlace at
				-- tier 4. Each owner fields up to units / owners, round robin over the kit, within
				-- devPlace skips the team limit.
				local queue = {}
				local per = math.ceil(units / #owners)
				for oi, owner in owners do
					local n = 0
					local progress = true
					while n < per and progress do
						progress = false
						for _, kind in ids do
							if n < per and Units.get(kind) then
								n += 1
								progress = true
								table.insert(queue, { owner = if owner:IsA("Player") then (owner :: Player).UserId else -oi, kind = kind })
							end
						end
					end
				end
				for _, spot in spots(near) do
					local q = queue[placed + 1]
					if not q or placed >= units then
						break
					end
					Towers.devPlace(q.owner, q.kind, spot, 4)
					placed += 1
				end
			else
				for _, spot in spots(near) do
					if placed >= units then
						break
					end
					-- Each owner gets one of each unit in turn.
					local owner = owners[(placed % #owners) + 1]
					local kind = ids[((placed + placed // #owners) % #ids) + 1]
					local ok2 = Debug.call(owner, "PlaceUnit", kind, spot, 0)
					if ok2 then
						placed += 1
						local t = newest()
						for _ = 1, 3 do
							Debug.call(owner, "UpgradeUnit", t.id)
						end
					end
				end
			end
			Debug.noDamage = not lethal
			ctx.waves.hold = true
			Debug.startMatch()
			Enemies.clear()
			gatesHuge()
			-- Three more player characters near the hero (they stand where players gather).
			local Looks = require(ReplicatedStorage.Shared.Looks)
			local char = p.Character
			local base = if char and char.PrimaryPart then char.PrimaryPart.Position else Vector3.new(5, 0, -30)
			for i = 1, extraRigs do
				local m = Rig.trySpawn(Looks.hero(), Vector3.new(base.X + i * 4, 0, base.Z + 3), math.pi, workspace)
				if m then
					m.Name = `StressPlayer{i}`
					Rig.animate(m)
					table.insert(rigModels, m)
				end
			end
			local done = heartbeatSampler()
			local types = onlyTypes or { "gaki", "gaki", "gaki", "gaki", "gaki", "gaki", "kakeri", "kakeri", "kakeri", "dozan" }
			local elements = { "Fire", "Wind", "Earth", "Water" }
			local spawned, maxAlive = 0, 0
			local kills0 = workspace:GetAttribute("Kills") or 0
			local t0 = os.clock()
			while os.clock() - t0 < seconds do
				-- With damage on, keep the field topped up: new oni replace the dead all run long.
				if (spawned < oni or lethal) and Enemies.count() < ctx.waves.oniCap() then
					Debug.spawn(types[(spawned % #types) + 1], elements[(spawned % 4) + 1], if lethal then 3 else 1000)
					spawned += 1
				end
				maxAlive = math.max(maxAlive, Enemies.count())
				gatesHuge()
				task.wait(0.25)
			end
			local hb = done()
			local fielded = {}
			for _, t in Towers.list do
				fielded[t.unit.id] = (fielded[t.unit.id] or 0) + 1
			end
			stressJob.text = HttpService:JSONEncode({ units = placed, fielded = fielded, oniSpawned = spawned, maxAlive = maxAlive, heartbeatMs = hb, seconds = seconds, kills = (workspace:GetAttribute("Kills") or 0) - kills0, rigs = #rigModels, lethal = lethal })
		end)
		Debug.noDamage = false
		for _, m in rigModels do
			m:Destroy()
		end
		clearBots()
		api.newMatch()
		ctx.waves.hold = false
		ctx.waves.capOverride = nil
		if not ok then
			stressJob.text = `error: {err}`
		end
		stressJob.running = false
	end)
	return "started"
end

-- WO2 (world-pass 3.7.1) asks for 60 oni against A148's scene. That scene is a team of 4, which
-- caps at 45 (A82), so this run alone lifts the cap to 60. 120 s: the pile is full from about
-- 15 s, then DevClient oniPerf (about 20 s) or triSplit (about 55 s) has time to finish.
function api.stressWO2()
	if stressJob.running then
		return "already running"
	end
	stressCap = 60
	return api.stress(60, 28, 120, "off", 3)
end

-- VP1 (v1-balance-spec 7): "solo" is 30 ninjas at Tier 4 with 60 oni, "team" is four players with
-- 30 each at Tier 2 and 45 oni. 90 s; from 20 s in, run `DevClient vp1`.
function api.vp1(which: string?)
	if stressJob.running then
		return "already running"
	end
	if which ~= "solo" and which ~= "team" then
		return "vp1 solo | vp1 team"
	end
	if Checks.beforeRun then
		Checks.beforeRun() -- map 1, in the match
	end
	local team = which == "team"
	stressScene = { team = if team then 4 else 1, each = 30, tier = if team then 2 else 4 }
	return api.stress(if team then 45 else 60, if team then 120 else 30, 90, "off", if team then 3 else 0)
end

-- Character proof (ART-2): 80 Kaen (the ninja cap, PF-1) and 60 gaki, for draw calls and
-- triangles with the painted clothing and generated meshes. 120 s by default.
function api.stressProof(seconds: number?)
	if stressJob.running then
		return "already running"
	end
	stressCap = 60
	stressTypes = { "gaki" }
	return api.stress(60, 80, seconds or 120, "off", 3, "kaen")
end

function api.stressReport()
	return { running = stressJob.running, text = stressJob.text }
end

-- M3 review R2, R3, R4: forged tower ids, a missing template costs nothing, Hits batches capped.
function checks.m3review()
	local p = assert(player(), "no player")
	local out = {}
	local call = Debug.call
	api.newMatch()
	api.coins(5000)

	-- R2: a real sold id is an honest double tap; fractional, negative, NaN and huge ids are forged.
	local placed = call(p, "PlaceUnit", "kaen", SPOT, 0)
	local sold = placed and newest().id
	if sold then
		call(p, "SellUnit", sold)
	end
	local function forged(): number
		return p:GetAttribute("Forged") or 0
	end
	local f0 = forged()
	local _, codeGone = call(p, "SellUnit", sold)
	table.insert(out, line(codeGone == "GONE_TOWER" and forged() == f0, "m3review/R2 sold id is not forged", `-> {codeGone}, forged +{forged() - f0}`))
	for _, case in { { "UpgradeUnit", 2.5 }, { "SellUnit", -1 }, { "TargetUnit", 1e9 }, { "UpgradeUnit", 0 / 0 }, { "SellUnit", (sold or 1) + 0.5 } } do
		local before = forged()
		local ok, code = call(p, case[1], case[2])
		table.insert(out, line(not ok and forged() == before + 1, `m3review/R2 {case[1]} {case[2]}`, `-> {code or "ACCEPTED"}, forged +{forged() - before}`))
	end

	-- R3: with the Kaen template gone, PlaceUnit refuses NO_TEMPLATE and the bank is untouched.
	local folder = ReplicatedStorage:FindFirstChild("UnitTemplates")
	local tpl = folder and folder:FindFirstChild("kaen")
	if tpl then
		api.coins(1000)
		tpl.Parent = nil
		task.wait(Config.SELL_LINGER + 0.1)
		local ok, code = call(p, "PlaceUnit", "kaen", SPOT, 0)
		local after = coins(p)
		tpl.Parent = folder
		table.insert(out, line(not ok and code == "NO_TEMPLATE" and after == 1000, "m3review/R3 no template costs nothing", `-> {code or "ACCEPTED"}, coins {after} (had 1000)`))
	else
		table.insert(out, line(false, "m3review/R3 no template costs nothing", "no kaen template to hide"))
	end

	-- R4: a 60 hit batch keeps maxHits entries, every strong hit first, then the newest.
	local batch = {}
	for i = 1, 60 do
		table.insert(batch, { Vector3.zero, i, if i % 6 == 0 then "strong" else "normal", "Fire", i })
	end
	local kept = HitBatch.trim(batch)
	local strong, newestOk = 0, true
	for _, h in kept do
		if h[3] == "strong" then
			strong += 1
		elseif h[2] < 60 - Config.FX_BATCH.maxHits then
			newestOk = false
		end
	end
	table.insert(out, line(#kept == Config.FX_BATCH.maxHits and strong == 10 and newestOk, "m3review/R4 Hits batch capped", `kept {#kept} of 60, strong {strong} of 10, rest newest {newestOk}`))
	api.newMatch()
	return out
end


-- F4: team of 4, wave 11, gates hold everything: never more than the cap alive, and
-- every oni of the wave still spawns (once room is made by killing the pile).
function checks.oniCap()
	team(4)
	local W = ctx.waves
	local capF4 = W.oniCap()
	W.hold = true
	Debug.startMatch()
	local count11 = 0
	local oldSpawn = Enemies.spawn
	Enemies.spawn = function(spec)
		if spec.wave == 11 then
			count11 += 1
		end
		return oldSpawn(spec)
	end
	Debug.gotoWave(11)
	gatesHuge()
	local expected = W.toCome()
	local maxAlive = 0
	local function watch(seconds: number, untilFn)
		local t0 = os.clock()
		while os.clock() - t0 < seconds do
			gatesHuge()
			maxAlive = math.max(maxAlive, Enemies.count())
			if untilFn and untilFn() then
				return true
			end
			task.wait(0.05)
		end
		return false
	end
	-- Phase 1: the pile reaches the cap and the spawner waits.
	watch(realTime(60), function()
		return W.capWaits > 2
	end)
	local waited = W.capWaits
	local atCap = maxAlive
	-- Phase 2: clear the pile now and then until the whole wave has spawned.
	local ok = false
	for _ = 1, 200 do
		Debug.killAll()
		if watch(realTime(1.5) - 5, function()
			return count11 >= expected
		end) then
			ok = true
			break
		end
	end
	Enemies.spawn = oldSpawn
	local out = {
		line(atCap == capF4 and maxAlive <= capF4 and capF4 == Config.PERF.maxOniAlive[4] and waited > 0, "oniCap/F4 cap", `max alive {maxAlive}, pile reached {atCap} (cap {capF4} for a team of 4), spawner waited {string.format("%.1f", waited)} s`),
		line(ok and count11 == expected and expected == 115, "oniCap/F4 all spawn", `{count11} of {expected} wave 11 oni spawned (want 115)`),
	}
	clearBots()
	return out
end

-- Runs the named checks (or all of them) and returns their lines.
-- scale: optional timeScale for this run; the previous one comes back afterwards.
function api.run(which: string?, scale: number?): string
	local prevScale = Config.DEV.timeScale
	if scale then
		api.timeScale(scale)
	end
	local names = if which == nil or which == "all" then ORDER else string.split(which, ",")
	if Checks.beforeRun then
		Checks.beforeRun()
	end
	local out = {}
	local t0 = os.clock()
	-- The gt checks play placed gates; every other check was written for the preset ones.
	local gateMode = Config.GATES.mode
	for _, name in names do
		local fn = checks[name]
		if not fn then
			table.insert(out, `FAIL {name}: no such check`)
			continue
		end
		Config.GATES.mode = if string.sub(name, 1, 2) == "gt" then "placed" else "preset"
		if Gates.placed ~= (Config.GATES.mode == "placed") then
			api.newMatch()
		end
		local ok, lines = pcall(fn)
		if ok then
			for _, l in lines do
				table.insert(out, l)
			end
		else
			table.insert(out, `FAIL {name}: error {lines}`)
		end
	end
	-- Leave a normal match running.
	Config.GATES.mode = gateMode
	api.newMatch()
	ctx.waves.hold = false
	local usedScale = Checks.timeScale()
	Config.DEV.timeScale = prevScale
	local pass, fail = 0, 0
	for _, l in out do
		if string.sub(l, 1, 4) == "PASS" then
			pass += 1
		else
			fail += 1
		end
	end
	table.insert(out, `SUMMARY {pass} passed, {fail} failed, timeScale {usedScale}, {string.format("%.1f", os.clock() - t0)} s real`)
	return table.concat(out, "\n")
end

-- Long runs: start in the background, then poll `report`.
local job = { running = false, text = "" }
function api.start(which: string?, scale: number?)
	if job.running then
		return "already running"
	end
	job.running = true
	job.text = ""
	task.spawn(function()
		local ok, text = pcall(api.run, which, scale)
		job.text = if ok then text else `FAIL run: error {text}`
		job.running = false
	end)
	return "started"
end

function api.report()
	return { running = job.running, text = job.text }
end

-- Any Debug hook by name, for MCP calls: debug("addBot", "Aki").
function api.debug(name: string, ...)
	local fn = Debug[name]
	assert(type(fn) == "function", `no Debug.{name}`)
	local r = fn(...)
	if typeof(r) == "Instance" then
		return r:GetFullName()
	end
	return r
end

function api.help()
	return "snapshot | timeScale n | hold bool | skipBuild (start vote passes) | newMatch | coins n [player] | place x z [facing unit player]"
		.. " | upgrade id | sell id | target id | gate id fortify|repair|rebuild [player] | moveTo x z | debug name ... | run [all|boot,waves,...] [timeScale] | start [..] [timeScale] | report"
		.. " | checks: "
		.. table.concat(ORDER, ",")
		.. " | long (not in all): reference, coopReference (8 to 10 real min each at timeScale 1), oniCap"
		.. " | stress oni units seconds, stressWO2 (60 oni alive, for DevClient oniPerf), stressProof (80 Kaen, 60 gaki), stressReport"
		.. " | vp1 solo|team (render scene, then DevClient vp1 60|45) | bench S0..S5|restore, refrun map difficulty [timeScale], start m6b1..m6b12 [timeScale]"
end

---------------------------------------------------------------------------

-- M4 slices keep their commands and checks in their own modules (Dev/M4*.luau, m4-spec 13):
-- each returns { api = {...}, checks = {...}, order = { names } }. Their checks run before won/lost.
Checks.line = line
Checks.player = player
Checks.api = api
Checks.helpers = {
	state = state, waitFor = waitFor, realTime = realTime, towerFor = towerFor, newest = newest,
	watchHits = watchHits, LANE3 = LANE3, team = team, spots = spots, coins = coins, SPOT = SPOT,
	clearBots = function()
		clearBots()
	end,
	gates = function()
		return checks.gates()
	end,
}
-- The match context from Match/Start ({ map, mapNow, loadMap, handlers, waves }).
function Checks.context()
	return ctx
end

function Checks.extend(mod)
	for k, fn in mod.api or {} do
		api[k] = fn
	end
	for k, fn in mod.checks or {} do
		checks[k] = fn
	end
	local at = table.find(ORDER, "won") or (#ORDER + 1)
	for _, name in mod.order or {} do
		if not table.find(ORDER, name) then
			table.insert(ORDER, at, name)
			at += 1
		end
	end
end

function Checks.attach(context)
	if not ENABLED then
		return
	end
	ctx = context
	for _, m in script.Parent:GetChildren() do
		if m:IsA("ModuleScript") and (string.sub(m.Name, 1, 2) == "M4" or string.sub(m.Name, 1, 2) == "M5" or string.sub(m.Name, 1, 2) == "M6" or string.sub(m.Name, 1, 2) == "M7" or string.sub(m.Name, 1, 2) == "V1" or string.sub(m.Name, 1, 2) == "CM" or string.sub(m.Name, 1, 2) == "Gt" or string.sub(m.Name, 1, 5) == "World") then
			local ok, mod = pcall(require, m)
			if ok then
				Checks.extend(mod)
			else
				warn(`[checks] {m.Name}: {mod}`)
			end
		end
	end
	local old = ServerStorage:FindFirstChild("DevChecks")
	if old then
		old:Destroy()
	end
	local bf = Instance.new("BindableFunction")
	bf.Name = "DevChecks"
	-- Strings and numbers come back as is; tables come back as JSON text.
	bf.OnInvoke = function(cmd: string, ...)
		local fn = api[cmd]
		if not fn then
			return `unknown command "{tostring(cmd)}". {api.help()}`
		end
		local ok, result = pcall(fn, ...)
		if not ok then
			return `error: {result}`
		end
		if type(result) == "table" then
			return HttpService:JSONEncode(result)
		end
		return result
	end
	bf.Parent = ServerStorage
end

return Checks
