-- Match loop: Build (countdown) -> Wave -> Won or Lost -> Replay.
-- The server owns enemies, units, coins, the gate pad, gate HP and the result.
local Players = game:GetService("Players")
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
local Dev = require(script.Parent.Dev.Checks) -- Studio-only test API; inert in a live game

-- Remotes: events for effects, functions for requests that answer ok or a reason.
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
local Hits = event("Hits") -- ({ { pos, amount, matchup } }), at most 10 per second
local Shot = event("Shot") -- (from, targetModel, element)
local Pay = event("Pay") -- (player, padPos)
local BaseHit = event("BaseHit") -- (gatePos)
local Placed = event("Placed") -- (pos)
local Fortified = event("Fortified") -- (gatePos)
local Replay = event("Replay") -- client asks to restart after a result
local PlaceUnit = func("PlaceUnit") -- (unitId, pos, facing) -> ok, reason
local UpgradeUnit = func("UpgradeUnit") -- (towerId) -> ok, reason
local SellUnit = func("SellUnit") -- (towerId) -> ok, reason
local TargetUnit = func("TargetUnit") -- (towerId) -> ok, reason

local map = Map.build()
Enemies.setPath(map.path)
local oniFolder = Instance.new("Folder")
oniFolder.Name = "Oni"
oniFolder.Parent = map.folder
Enemies.setup(oniFolder)
map.gatePad.active = true
Economy.setPads({ map.gatePad })
workspace:SetAttribute("GroundY", map.ground)
Towers.setup(map.towers, map.ground)
remotes.Parent = ReplicatedStorage

local function state(): string
	return workspace:GetAttribute("MatchState")
end
local function baseHP(): number
	return workspace:GetAttribute("BaseHP")
end
local function live(): boolean
	return state() == "Build" or state() == "Wave"
end

-- Damage numbers go out in batches, at most HITS_PER_SECOND times a second.
local hitBatch = {}
Enemies.onHit = function(pos, amount, matchup)
	table.insert(hitBatch, { pos, amount, matchup })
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
	Economy.award("kill", e.reward)
	workspace:SetAttribute("Kills", (workspace:GetAttribute("Kills") or 0) + 1)
end
Enemies.onLeak = function(e)
	if baseHP() > 0 then
		workspace:SetAttribute("BaseHP", math.max(0, baseHP() - e.leak))
		BaseHit:FireAllClients(map.gate.Position)
	end
end
Towers.onShot = function(from, target, element)
	Shot:FireAllClients(from, target, element)
end
Towers.onPlaced = function(pos)
	Placed:FireAllClients(pos)
end
Economy.onPay = function(p, to)
	Pay:FireAllClients(p, to)
end
map.gatePad.draw = Map.drawPad
map.gatePad.onComplete = function(pad)
	local cfg = Config.GATE_PAD
	local max = workspace:GetAttribute("BaseMax") + cfg.addHp
	workspace:SetAttribute("BaseMax", max)
	workspace:SetAttribute("BaseHP", max)
	pad.paid = 0
	pad.cost = math.floor(pad.cost * cfg.priceGrowth / 10 + 0.5) * 10
	Map.drawPad(pad)
	Fortified:FireAllClients(map.gate.Position)
end

local LIVE = { Build = true, Vote = true, Wave = true, Break = true }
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

Roster.onAdded = function(e)
	Economy.setup(e)
	e:SetAttribute("UnitCount", 0)
	e:SetAttribute("Forged", 0)
end
Roster.onRemoved = function(e)
	Economy.forget(e)
end
Roster.start()

RunService.Heartbeat:Connect(function(dt)
	dt *= Dev.timeScale()
	if live() then
		Economy.update(dt, true)
		Enemies.update(dt)
		Towers.update(dt)
	end
end)

local restart = Instance.new("BindableEvent")
Replay.OnServerEvent:Connect(function()
	if state() == "Won" or state() == "Lost" then
		restart:Fire()
	end
end)

local function reset()
	Enemies.clear()
	Towers.clear()
	Economy.reset()
	Guard.reset()
	for _, e in Roster.list do
		e:SetAttribute("UnitCount", 0)
	end
	local pad = map.gatePad
	pad.paid = 0
	pad.cost = Config.GATE_PAD.cost
	Map.drawPad(pad)
	workspace:SetAttribute("BaseHP", Config.BASE_HP)
	workspace:SetAttribute("BaseMax", Config.BASE_HP)
	workspace:SetAttribute("EnemiesLeft", Config.WAVE.count)
	workspace:SetAttribute("Kills", 0)
	workspace:SetAttribute("Playtime", 0)
	workspace:SetAttribute("MapName", "Graybox lane")
end

local matchGen = 0
local dev = Dev.flags -- skipBuild, holdBuild, abort: only ever set by Dev in Studio

-- Returns false if a dev abort ended the match early (no result, start again at once).
local function runMatch(): boolean
	reset()
	matchGen += 1
	local gen = matchGen
	local started = os.clock()
	workspace:SetAttribute("MatchState", "Build")
	local t = Config.BUILD_SECONDS
	while t > 0 and not dev.skipBuild and not dev.abort do
		workspace:SetAttribute("Countdown", t)
		task.wait(1 / Dev.timeScale())
		if not dev.holdBuild then
			t -= 1
		end
	end
	dev.skipBuild = false
	workspace:SetAttribute("Countdown", 0)
	if dev.abort then
		dev.abort = false
		return false
	end
	workspace:SetAttribute("MatchState", "Wave")

	local spawned = 0
	task.spawn(function()
		while spawned < Config.WAVE.count and state() == "Wave" and gen == matchGen do
			spawned += 1
			task.spawn(Enemies.spawn, { type = "gaki", element = "Wind", hp = 50 })
			task.wait(Config.WAVE.gap / Dev.timeScale())
		end
	end)

	local result
	while not result do
		task.wait(0.1)
		workspace:SetAttribute("EnemiesLeft", Config.WAVE.count - spawned + Enemies.count())
		if dev.abort then
			dev.abort = false
			Enemies.clear()
			return false
		elseif baseHP() <= 0 then
			result = "Lost"
		elseif spawned >= Config.WAVE.count and Enemies.count() == 0 then
			result = "Won"
		end
	end
	workspace:SetAttribute("Playtime", math.floor(os.clock() - started))
	workspace:SetAttribute("MatchState", result)
	Enemies.clear()
	return true
end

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

Dev.attach({
	map = map,
	handlers = handlers,
	restart = function()
		restart:Fire()
	end,
})

while true do
	if runMatch() then
		restart.Event:Wait()
	end
end
