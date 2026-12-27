-- Match/Start (was Main.server.luau before M4 S0; m4-spec calls it Match/Init, A85). Required once by Boot; the body runs then.
-- Wires the match modules and remotes. The wave director (Match/Waves) runs the match:
-- Vote > Wave > Break > ... > Won or Lost. The server owns oni, units, coins, gates, votes and the result.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local EarlyCall = require(ReplicatedStorage.Shared.EarlyCall)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Match = script.Parent
local Map = require(Match.Map)
local Enemies = require(Match.Enemies)
local HitBatch = require(Match.HitBatch)
local Economy = require(Match.Economy)
local Towers = require(Match.Towers)
local Roster = require(Match.Roster)
local Guard = require(Match.Guard)
local Debug = require(Match.Debug)
local Waves = require(Match.Waves)
local Votes = require(Match.Votes)
local Speed = require(Match.Speed)
local Gates = require(Match.Gates)
local GateRequests = require(Match.GateRequests)
local GatePowers = require(Match.GatePowers)
local Dev = require(script.Parent.Parent.Dev.Checks) -- Studio-only test API; inert in a live game

-- Remotes: events for effects and state, functions for requests that answer ok or a reason.
local Remotes = require(script.Parent.Parent.Core.Remotes) -- shared with Core and Lobby (M4)
local Settings = require(script.Parent.Parent.Core.Settings)
local remotes = Remotes.folder()
-- Reused by name: in a place with both halves the lobby already made Toast.
local event, func = Remotes.event, Remotes.func
local Hits = event("Hits") -- ({ { pos, amount, matchup, attackerElement, oniId } }), at most 10 per second
local Shot = event("Shot") -- ({ { from, targetModel, element } }), at most FX_BATCH.shotsPerSecond per second
local BaseHit = event("BaseHit") -- (pos, amount)
local Placed = event("Placed") -- (pos)
local GateHit = event("GateHit") -- (gateId), at most 5 per second per gate
local GatePower = event("GatePower") -- (gateId, "flare" | "gust")
local GateBroken = event("GateBroken") -- (gateId)
local GateRebuilt = event("GateRebuilt") -- (gateId, player?)
local Fortified = event("Fortified") -- (gateId, player?)
local BossWarn = event("BossWarn") -- (bossId, element, spawnsAt, lane?) lane nil: the first lane
local Toast = event("Toast") -- (kind, text)
local Vote = event("Vote") -- (kind) Start, Skip or Replay
for _, name in { "PlaceUnit", "UpgradeUnit", "SellUnit", "TargetUnit", "MoveUnit", "RallyUnits", "GateAction", "PlaceGate", "SpeedSet" } do
	func(name)
end

local Maps = require(ReplicatedStorage.Shared.Maps)
local Shop = require(ReplicatedStorage.Shared.Shop)
local map = Map.build()
local oniFolder = Instance.new("Folder")
oniFolder.Name = "Oni"
oniFolder.Parent = map.folder
Enemies.setup(oniFolder)
-- Template builds call a web service. A failure must not stop the remotes below from existing.
local towersOk, towersErr = pcall(Towers.setup, map.towers, map.ground)
if not towersOk then
	warn(`[main] Towers.setup failed, units may be missing: {towersErr}`)
end

-- The map in play reaches every module through here (m6-spec 14 S2): path, gates, wave
-- table, spawn point. A change of map happens only between matches (Arrival.open, Dev scene).
local spawnHome: CFrame? = nil
Gates.build = Map.gateView
local function applyMap(m)
	map = m
	Enemies.setLanes(m.lanes)
	workspace:SetAttribute("GroundY", m.ground)
	Gates.setup(m, m.data)
	Waves.setMap(m.data, Maps.waves(m.data.id))
	for _, s in workspace:GetChildren() do
		if s:IsA("SpawnLocation") then
			spawnHome = spawnHome or s.CFrame
			local sp = m.data.spawn
			s.CFrame = if sp then CFrame.new(sp.X, (spawnHome :: CFrame).Y, sp.Z) else spawnHome :: CFrame
		end
	end
end
applyMap(map)
-- Builds another map in place of this one. false: it is already the map in play.
local function loadMap(id: string): boolean
	if Map.id == id or not Maps.get(id) then
		return false
	end
	Enemies.clear()
	Towers.clear()
	applyMap(Map.build(id))
	return true
end

-- How fast match time runs against the clock: Studio's dev speed times the 2x Speed pass.
Waves.timeScale = function(): number
	return Debug.timeScale() * Speed.steps(Waves.state())
end

-- Sends a toast to one player (bots have no screen).
local function toastTo(e: Instance, kind: string, text: string)
	if e:IsA("Player") then
		Toast:FireClient(e, kind, text)
	end
end
local function toastAll(kind: string, text: string)
	Toast:FireAllClients(kind, text)
end

-- Damage numbers go out in batches, at most HITS_PER_SECOND times a second, and at most
-- Config.FX_BATCH.maxHits entries a batch (m3 review M1): strong hits first, then the newest.
local hitBatch = {}
Enemies.onHit = function(pos, amount, matchup, element, oniId)
	table.insert(hitBatch, { pos, amount, matchup, element or "", oniId or 0 })
end
task.spawn(function()
	while true do
		task.wait(1 / Config.HITS_PER_SECOND)
		if #hitBatch > 0 then
			local batch = hitBatch
			hitBatch = {}
			Hits:FireAllClients(HitBatch.trim(batch))
		end
	end
end)

Enemies.onDeath = function(e)
	workspace:SetAttribute("Kills", (workspace:GetAttribute("Kills") or 0) + 1)
	if e.boss then
		if e.reward > 0 then
			local paid = Economy.award("bonus", e.reward)
			for who, n in paid do
				toastTo(who, "reward", `{e.name} defeated  +{n}`)
			end
		end
	else
		Economy.award("kill", e.reward)
	end
end
Enemies.onLeak = function(e)
	if (workspace:GetAttribute("BaseHP") or 0) > 0 then
		local dmg = Waves.leak(e)
		BaseHit:FireAllClients(map.shrine.Position, dmg)
	end
end
-- Shots: one batch per 1/shotsPerSecond s; past maxShots in a batch the throw is not drawn.
local shotBatch = {}
Towers.onShot = function(from, target, element)
	if #shotBatch < Config.FX_BATCH.maxShots then
		table.insert(shotBatch, { from, target, element })
	end
end
task.spawn(function()
	while true do
		task.wait(1 / Config.FX_BATCH.shotsPerSecond)
		if #shotBatch > 0 then
			local batch = shotBatch
			shotBatch = {}
			Shot:FireAllClients(batch)
		end
	end
end)
Towers.onPlaced = function(pos)
	Placed:FireAllClients(pos)
end
Waves.onBonus = function(w, paid)
	for who, n in paid do
		toastTo(who, "reward", `Wave {w} cleared  +{n}`)
	end
end
Waves.onBossWarn = function(boss, element, spawnsAt, lane)
	BossWarn:FireAllClients(boss.id, element, spawnsAt, lane)
end

-- The live boss drives BossName, BossElement, BossHP and BossMax for the boss bar.
local boss = nil
local function clearBoss()
	boss = nil
	workspace:SetAttribute("BossName", "")
	workspace:SetAttribute("BossElement", "")
	workspace:SetAttribute("BossHP", 0)
	workspace:SetAttribute("BossMax", 0)
	workspace:SetAttribute("BossShield", 0)
	workspace:SetAttribute("BossShieldMax", 0)
end
clearBoss()
Waves.onBossSpawned = function(e)
	boss = e
	workspace:SetAttribute("BossName", e.bossDef.title)
	workspace:SetAttribute("BossElement", e.element)
	workspace:SetAttribute("BossMax", e.maxHp)
	workspace:SetAttribute("BossHP", e.hp)
	workspace:SetAttribute("BossShieldMax", e.shieldMax)
	workspace:SetAttribute("BossShield", math.ceil(e.shield))
end
RunService.Heartbeat:Connect(function()
	if boss then
		if boss.alive then
			local hp = math.max(0, math.ceil(boss.hp))
			if workspace:GetAttribute("BossHP") ~= hp then
				workspace:SetAttribute("BossHP", hp)
			end
			local sh = math.max(0, math.ceil(boss.shield))
			if workspace:GetAttribute("BossShield") ~= sh then
				workspace:SetAttribute("BossShield", sh)
			end
		else
			clearBoss()
			-- Two bosses in one wave (m6-spec 5.4): the bar moves to the one still standing.
			for _, e in Enemies.list do
				if e.boss and e.alive and e.bossDef then
					Waves.onBossSpawned(e)
					break
				end
			end
		end
	elseif workspace:GetAttribute("BossName") ~= "" and not Enemies.bossAlive() then
		clearBoss()
	end
end)
local function publishGates()
	for _, e in Roster.list do
		Gates.publish(e)
	end
end
Waves.onTeamApplied = function(size)
	Gates.teamSize = size
	-- Preset gates scale like the oni count. Placed gates grow in number, so each grows less.
	Gates.applyFactor(if Gates.placed then Config.GATES.teamHp[size] else Waves.countFactor(size))
	-- A smaller share sends anyone's extra gates back, in full (the vote only).
	for userId, n in Gates.trim(Roster.list) do
		Economy.refundId(userId, n)
	end
	publishGates()
end
Gates.onPlaced = function(g)
	toastAll("team", Strings["gate.placed"]:format(g.ownerName, g.name))
end
Gates.onRecalled = function(g)
	toastAll("team", Strings["gate.recalled"]:format(g.ownerName, g.name))
end
Gates.onHit = function(g)
	local now = os.clock()
	if now - g.lastHitFx >= 0.2 then
		g.lastHitFx = now
		GateHit:FireAllClients(g.id)
	end
end
Gates.onBroken = function(g)
	GateBroken:FireAllClients(g.id)
	toastAll("team", `The {g.name} has fallen`)
end
Gates.onRebuilt = function(g, by)
	GateRebuilt:FireAllClients(g.id, if by and by:IsA("Player") then by else nil)
	toastAll("team", `{Gates.who(by)} rebuilt the {g.name}`)
end
Gates.onFortified = function(g, by)
	Fortified:FireAllClients(g.id, if by and by:IsA("Player") then by else nil, g.repaired == true)
	toastAll("team", `{Gates.who(by)} {if g.repaired then "repaired" else "fortified"} the {g.name}`)
end

Gates.onPower = function(g, kind: string)
	GatePower:FireAllClients(g.id, kind)
end

Waves.onReset = function()
	Speed.reset()
	Gates.reset()
	GatePowers.reset()
	Towers.clear()
	-- The gate mode is read at match start: a change rebuilds the map's gates.
	if (Config.GATES.mode == "placed") ~= Gates.placed then
		applyMap(Map.build(Map.id))
	end
	publishGates()
	Economy.reset()
	Guard.reset()
	for _, e in Roster.list do
		e:SetAttribute("UnitCount", 0)
		e:SetAttribute("FlagAt", nil)
	end
end

-- Requests. Guard runs C1 to C4, then the handler.
local LIVE = { Vote = true, Wave = true, Break = true }
local handlers = {
	PlaceUnit = Guard.wrap("PlaceUnit", { args = { "string", "Vector3", "number" }, states = LIVE }, Towers.place),
	UpgradeUnit = Guard.wrap("UpgradeUnit", { args = { "number" }, states = LIVE }, Towers.upgrade),
	SellUnit = Guard.wrap("SellUnit", { args = { "number" }, states = LIVE }, Towers.sell),
	TargetUnit = Guard.wrap("TargetUnit", { args = { "number" }, states = LIVE }, Towers.cycleTarget),
	-- (towerId, groundPoint, facing) and ("All" or an element, roadPoint), MV-1
	MoveUnit = Guard.wrap("MoveUnit", { args = { "number", "Vector3", "number" }, states = LIVE }, Towers.move),
	RallyUnits = Guard.wrap("RallyUnits", { args = { "string", "Vector3" }, states = LIVE }, Towers.rally),
	-- (gateId, "fortify" | "repair" | "rebuild"), world-pass 3.5.1
	GateAction = Guard.wrap("GateAction", { args = { "string", "string" }, states = LIVE }, GateRequests.act),
	-- (rackSlot, groundPoint), gate-system-spec 7.1
	PlaceGate = Guard.wrap("PlaceGate", { args = { "number", "Vector3" }, states = LIVE }, GateRequests.place),
	-- (on): a 2x Speed pass holder switches the whole match (A460).
	SpeedSet = Guard.wrap("SpeedSet", { args = { "boolean" }, states = LIVE }, Speed.request),
}
table.insert(Speed.onChanged, function(on: boolean, by: Instance?)
	Waves.sync()
	Enemies.retime()
	local what = `{Shop.SPEED}x Speed {if on then "on" else "off"}`
	toastAll("team", if by then `{Roster.name(by)} turned {what}` else what)
end)
Debug.handlers = handlers
for name, h in handlers do
	(remotes:FindFirstChild(name) :: RemoteFunction).OnServerInvoke = function(p, ...)
		local ok, code, text, data = h(p, ...)
		if name == "GateAction" then
			local gate = (...)
			return { ok = ok, code = code, text = text, gate = gate }
		elseif name == "PlaceGate" then
			return { ok = ok, code = code, text = text, gate = data }
		end
		return ok, text
	end
end

handlers.Vote = Guard.wrap("Vote", { args = { "string" } }, Votes.cast)
Vote.OnServerEvent:Connect(function(p, ...)
	handlers.Vote(p, ...)
end)

-- Which vote is open follows the match state and the skip window.
Waves.onStateChanged = function(s)
	Gates.resync()
	if s == "Vote" then
		Votes.open("Start")
	elseif s == "Won" or s == "Lost" then
		Votes.open("Replay")
	elseif s == "Wave" then
		Votes.close()
	end
end
Waves.onSkipWindow = function(open)
	if open then
		if Votes.current() ~= "Skip" then
			Votes.open("Skip")
			toastAll("info", "Next wave can be called early")
		end
	else
		Votes.close("Skip")
	end
end
Settings.onSet = function(_entry, key)
	if key == "autoSkip" then
		Votes.standingChanged()
	end
end
Votes.onPass = function(kind)
	if kind == "Start" then
		Waves.startWave(1)
	elseif kind == "Skip" then
		-- Early call: only when called during a wave with oni alive. 1 coin per full second left, capped.
		if Waves.state() == "Wave" and Enemies.count() > 0 then
			local amount = EarlyCall.gross(Waves.timeLeft() or 0)
			if amount > 0 then
				local paid = Economy.award("bonus", amount)
				for who, n in paid do
					toastTo(who, "reward", `Early call  +{n}`)
				end
			end
		end
		Waves.advance()
	elseif kind == "Replay" then
		Waves.reset()
	end
end

Roster.onAdded = function(e)
	Economy.setup(e) -- a rejoin in the same match gets its bank back
	Towers.rebind(e) -- and its units and caps
	e:SetAttribute("Forged", 0)
	Waves.applyTeam()
	Gates.publish(e)
	Votes.recount()
end
Roster.onRemoved = function(e)
	local st = Waves.state()
	if st == "Wave" or st == "Break" or st == "Vote" then
		toastAll("team", `{Roster.name(e)} left. Their ninjas stay`)
	end
	Economy.forget(e)
	Guard.forget(e)
	Waves.applyTeam()
	Votes.recount()
	Speed.recheck(Roster.list)
end
Roster.start()

RunService.Heartbeat:Connect(function(dt)
	-- Nobody in the match scene (Dev, everyone in the lobby): the match waits where it is.
	if Roster.count() == 0 then
		return
	end
	dt *= Debug.timeScale()
	-- 2x Speed runs the frame twice rather than doubling dt, so every step is a 1x step.
	for _ = 1, Speed.steps(Waves.state()) do
		local s = Waves.state()
		if s == "Vote" or s == "Wave" or s == "Break" then
			Enemies.update(dt)
			Gates.update()
			GatePowers.update(dt)
			Towers.update(dt)
		end
		Waves.update(dt)
	end
end)

-- Studio test hooks.
local Oni = require(ReplicatedStorage.Shared.Oni)
Debug.hooks.spawn = function(typeId: string, element: string, hpScale: number?, d: number?, lane: string?)
	local def = Oni.types[typeId]
	local base = if def.boss then 1600 else def.hp
	local e = Enemies.spawn({ type = typeId, element = element, hp = math.floor(base * (hpScale or 1) + 0.5), name = if def.boss then "Gan" else nil, lane = lane })
	if d then
		e.d = d
	end
	return e
end
-- A boss from a wave row of the map in play, as the wave would spawn it (shell, aura, gate mult).
Debug.hooks.spawnBoss = function(w: number, bossId: string, d: number?)
	local spec = assert(Waves.bossSpec(w, bossId), `no {bossId} in wave {w}`)
	local e = Enemies.spawn(spec)
	e.leakRule = spec.leakRule
	e.bossDef = spec.boss
	if d then
		e.d = d
	end
	Waves.onBossSpawned(e)
	return e
end
-- bossState (m6-spec 13.1): boss HP, shell, shell max, seconds since last damage, hasted oni.
Debug.hooks.bossState = function()
	local out = { bosses = {}, hasted = 0 }
	for _, e in Enemies.list do
		if e.alive and e.boss then
			table.insert(out.bosses, { name = e.name, hp = e.hp, max = e.maxHp, shell = e.shield, shellMax = e.shieldMax, idle = Enemies.time - e.lastHurt, d = e.d, lane = e.lane })
		end
		if e.alive and e.hasted then
			out.hasted += 1
		end
	end
	return out
end
Debug.hooks.killAll = function()
	for i = #Enemies.list, 1, -1 do
		local e = Enemies.list[i]
		Enemies.damage(e, e.hp)
	end
end
Debug.hooks.startMatch = function()
	if Waves.state() == "Vote" then
		Votes.close()
		Votes.onPass("Start")
	end
end
Debug.hooks.gotoWave = Waves.gotoWave
Debug.hooks.finish = Waves.finishNow
Debug.hooks.gateLevel = function(id: string, level: number)
	local g = Gates.byId[id]
	assert(g, `no gate {id}`)
	while g.level < level do
		Gates.fortify(g, nil)
	end
	return g.level
end
Debug.hooks.rebuildGate = function(id: string)
	local g = Gates.byId[id]
	assert(g and g.broken, `gate {id} is not broken`)
	Gates.rebuildDone(g, nil)
	return g.hp
end
-- Scales how long dead oni and sold units stay (X1, X2 slow-motion captures). 1 restores.
local LINGER0 = table.clone(Config.DEATH_LINGER)
local SELL0 = Config.SELL_LINGER
Debug.hooks.linger = function(scale: number)
	for k, v in LINGER0 do
		Config.DEATH_LINGER[k] = v * scale
	end
	Config.SELL_LINGER = SELL0 * scale
	return Config.DEATH_LINGER
end
Debug.hooks.damageGate = function(id: string, n: number)
	local g = Gates.byId[id]
	assert(g, `no gate {id}`)
	Gates.damage(g, n)
	return g.hp
end
Debug.hooks.state = function()
	local banks = {}
	for _, e in Roster.list do
		table.insert(banks, { name = Roster.name(e), coins = Economy.coins(e), earned = e:GetAttribute("Earned"), gatePaid = e:GetAttribute("GatePaid") })
	end
	return {
		state = Waves.state(),
		wave = Waves.wave(),
		teamSize = workspace:GetAttribute("TeamSize"),
		banks = banks,
		shrine = { hp = workspace:GetAttribute("BaseHP"), max = workspace:GetAttribute("BaseMax") },
		gates = (function()
			local out = {}
			for _, g in Gates.list do
				out[g.id] = { hp = g.hp, max = g.max, level = g.level, broken = g.broken, price = g.fortify.cost, rebuildPrice = g.rebuild.cost }
			end
			return out
		end)(),
		oni = Enemies.count(),
		units = #Towers.list,
		timeLeft = Waves.timeLeft(),
		vote = { kind = workspace:GetAttribute("VoteKind"), yes = workspace:GetAttribute("VoteYes"), need = workspace:GetAttribute("VoteNeed") },
	}
end

local Progression = require(Match.Progression) -- M4: saved squad, levels, rewards (m4-spec 7.5, 7.6)
Progression.start()
require(Match.Banner).start() -- M7: wraps the roster and wave hooks above
require(Match.Feed).start() -- M7 (m7-spec 11): wraps Waves hooks after Progression
Debug.hooks.progression = Progression
-- world-pass 3.5.1: remember who has been shown the gate coach line.
local hit = Gates.onHit
Gates.onHit = function(g)
	hit(g)
	if g.hp < g.max * Config.GATE_TAP.coachBelow then
		Progression.gateTip()
	end
end
local Arrival = require(Match.Arrival) -- M4: tickets, RETURN, auto return (m4-spec 9.3, 9.5)
Arrival.start()
require(Match.Muster).start() -- clan-map-spec 7.4: the pre-battle screen's server side
Debug.hooks.arrival = Arrival
require(Match.Analytics).start() -- m7-spec 15: after Progression and Arrival have their hooks
require(Match.Social).start() -- m7-spec 9.3, 9.5

Arrival.loadMap = loadMap
Dev.attach({ map = map, handlers = handlers, waves = Waves, loadMap = function(id: string)
	local changed = loadMap(id)
	return changed
end, mapNow = function()
	return map
end })
Waves.reset()
workspace:SetAttribute("MatchReady", true) -- the map is built (the curtain waits for this, T3)

return {}
