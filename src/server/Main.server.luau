-- Wires the match modules and remotes. The wave director (Match/Waves) runs the match:
-- Vote > Wave > Break > ... > Won or Lost. The server owns oni, units, coins, gates, votes and the result.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Match = script.Parent.Match
local Map = require(Match.Map)
local Enemies = require(Match.Enemies)
local Economy = require(Match.Economy)
local Towers = require(Match.Towers)
local Roster = require(Match.Roster)
local Guard = require(Match.Guard)
local Debug = require(Match.Debug)
local Waves = require(Match.Waves)
local Votes = require(Match.Votes)
local Gates = require(Match.Gates)
local Dev = require(script.Parent.Dev.Checks) -- Studio-only test API; inert in a live game

-- Remotes: events for effects and state, functions for requests that answer ok or a reason.
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function event(name: string): RemoteEvent
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end
local function func(name: string): RemoteFunction
	local r = Instance.new("RemoteFunction")
	r.Name = name
	r.Parent = remotes
	return r
end
local Hits = event("Hits") -- ({ { pos, amount, matchup, attackerElement, oniId } }), at most 10 per second
local Shot = event("Shot") -- (from, targetModel, element)
local Pay = event("Pay") -- (player, padPos)
local BaseHit = event("BaseHit") -- (pos, amount)
local Placed = event("Placed") -- (pos)
local GateHit = event("GateHit") -- (gateId), at most 5 per second per gate
local GateBroken = event("GateBroken") -- (gateId)
local GateRebuilt = event("GateRebuilt") -- (gateId, player?)
local Fortified = event("Fortified") -- (gateId, player?)
local BossWarn = event("BossWarn") -- (bossId, element, spawnsAt)
local Toast = event("Toast") -- (kind, text)
local Vote = event("Vote") -- (kind) Start, Skip or Replay
for _, name in { "PlaceUnit", "UpgradeUnit", "SellUnit", "TargetUnit" } do
	func(name)
end

local map = Map.build()
Enemies.setPath(map.path)
local oniFolder = Instance.new("Folder")
oniFolder.Name = "Oni"
oniFolder.Parent = map.folder
Enemies.setup(oniFolder)
workspace:SetAttribute("GroundY", map.ground)
Towers.setup(map.towers, map.ground)
Gates.setup(map.gateViews)
Economy.setPads(Gates.pads())
remotes.Parent = ReplicatedStorage

Waves.timeScale = Debug.timeScale

-- Sends a toast to one player (bots have no screen).
local function toastTo(e: Instance, kind: string, text: string)
	if e:IsA("Player") then
		Toast:FireClient(e, kind, text)
	end
end
local function toastAll(kind: string, text: string)
	Toast:FireAllClients(kind, text)
end

-- Damage numbers go out in batches, at most HITS_PER_SECOND times a second.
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
			Hits:FireAllClients(batch)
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
Towers.onShot = function(from, target, element)
	Shot:FireAllClients(from, target, element)
end
Towers.onPlaced = function(pos)
	Placed:FireAllClients(pos)
end
Economy.onPay = function(p, to)
	if p:IsA("Player") then -- bots have no character to throw from
		Pay:FireAllClients(p, to)
	end
end
Waves.onBonus = function(w, paid)
	for who, n in paid do
		toastTo(who, "reward", `Wave {w} cleared  +{n}`)
	end
end
Waves.onBossWarn = function(boss, element, spawnsAt)
	BossWarn:FireAllClients(boss.id, element, spawnsAt)
end

-- The live boss drives BossName, BossElement, BossHP and BossMax for the boss bar.
local boss = nil
local function clearBoss()
	boss = nil
	workspace:SetAttribute("BossName", "")
	workspace:SetAttribute("BossElement", "")
	workspace:SetAttribute("BossHP", 0)
	workspace:SetAttribute("BossMax", 0)
end
clearBoss()
Waves.onBossSpawned = function(e)
	boss = e
	workspace:SetAttribute("BossName", e.bossDef.title)
	workspace:SetAttribute("BossElement", e.element)
	workspace:SetAttribute("BossMax", e.maxHp)
	workspace:SetAttribute("BossHP", e.hp)
end
RunService.Heartbeat:Connect(function()
	if boss then
		if boss.alive then
			local hp = math.max(0, math.ceil(boss.hp))
			if workspace:GetAttribute("BossHP") ~= hp then
				workspace:SetAttribute("BossHP", hp)
			end
		else
			clearBoss()
		end
	elseif workspace:GetAttribute("BossName") ~= "" and not Enemies.bossAlive() then
		clearBoss()
	end
end)
Waves.onTeamApplied = function(size)
	Gates.applyFactor(Waves.countFactor(size))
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
	Fortified:FireAllClients(g.id, if by and by:IsA("Player") then by else nil)
	toastAll("team", `{Gates.who(by)} {if g.repaired then "repaired" else "fortified"} the {g.name}`)
end

Waves.onReset = function()
	Gates.reset()
	Towers.clear()
	Economy.reset()
	Guard.reset()
	for _, e in Roster.list do
		e:SetAttribute("UnitCount", 0)
	end
end

-- Requests. Guard runs C1 to C4, then the handler.
local LIVE = { Vote = true, Wave = true, Break = true }
local handlers = {
	PlaceUnit = Guard.wrap("PlaceUnit", { args = { "string", "Vector3", "number" }, states = LIVE }, Towers.place),
	UpgradeUnit = Guard.wrap("UpgradeUnit", { args = { "number" }, states = LIVE }, Towers.upgrade),
	SellUnit = Guard.wrap("SellUnit", { args = { "number" }, states = LIVE }, Towers.sell),
	TargetUnit = Guard.wrap("TargetUnit", { args = { "number" }, states = LIVE }, Towers.cycleTarget),
}
Debug.handlers = handlers
for name, h in handlers do
	(remotes:FindFirstChild(name) :: RemoteFunction).OnServerInvoke = function(p, ...)
		local ok, _, text = h(p, ...)
		return ok, text
	end
end

handlers.Vote = Guard.wrap("Vote", { args = { "string" } }, Votes.cast)
Vote.OnServerEvent:Connect(function(p, ...)
	handlers.Vote(p, ...)
end)

-- Which vote is open follows the match state and the skip window.
Waves.onStateChanged = function(s)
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
Votes.onPass = function(kind)
	if kind == "Start" then
		Waves.startWave(1)
	elseif kind == "Skip" then
		-- Early call: only when called during a wave with oni alive. 1 coin per full second left, capped.
		if Waves.state() == "Wave" and Enemies.count() > 0 then
			local left = math.floor(Waves.timeLeft() or 0)
			local amount = math.min(Config.EARLY_CALL.max, left * Config.EARLY_CALL.perSecond)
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
	Economy.setup(e)
	e:SetAttribute("UnitCount", 0)
	e:SetAttribute("Forged", 0)
	Waves.applyTeam()
	Votes.recount()
end
Roster.onRemoved = function(e)
	local st = Waves.state()
	if st == "Wave" or st == "Break" or st == "Vote" then
		toastAll("team", `{Roster.name(e)} left. Their ninjas stay`)
	end
	Economy.forget(e)
	Waves.applyTeam()
	Votes.recount()
end
Roster.start()

RunService.Heartbeat:Connect(function(dt)
	dt *= Debug.timeScale()
	local s = Waves.state()
	if s == "Vote" or s == "Wave" or s == "Break" then
		Economy.update(dt, true)
		Enemies.update(dt)
		Towers.update(dt)
	end
	Waves.update(dt)
end)

-- Studio test hooks.
local Oni = require(ReplicatedStorage.Shared.Oni)
Debug.hooks.spawn = function(typeId: string, element: string, hpScale: number?, d: number?)
	local def = Oni.types[typeId]
	local base = if def.boss then 1600 else def.hp
	local e = Enemies.spawn({ type = typeId, element = element, hp = math.floor(base * (hpScale or 1) + 0.5), name = if def.boss then "Gan" else nil })
	if d then
		e.d = d
	end
	return e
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
				out[g.id] = { hp = g.hp, max = g.max, level = g.level, broken = g.broken, price = g.fortify.cost, paid = g.fortify.paid, rebuildPrice = g.rebuild.cost, rebuildPaid = g.rebuild.paid }
			end
			return out
		end)(),
		oni = Enemies.count(),
		units = #Towers.list,
		timeLeft = Waves.timeLeft(),
		vote = { kind = workspace:GetAttribute("VoteKind"), yes = workspace:GetAttribute("VoteYes"), need = workspace:GetAttribute("VoteNeed") },
	}
end

Dev.attach({ map = map, handlers = handlers, waves = Waves })
Waves.reset()
