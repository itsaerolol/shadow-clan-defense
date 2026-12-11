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
local Hit = event("Hit") -- (pos, amount)
local Shot = event("Shot") -- (from, targetModel)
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
Economy.setup(map.gatePad)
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

Enemies.onHit = function(pos, amount)
	Hit:FireAllClients(pos, amount)
end
Enemies.onDeath = function(_pos)
	Economy.award(Config.ENEMY.reward)
	workspace:SetAttribute("Kills", (workspace:GetAttribute("Kills") or 0) + 1)
end
Enemies.onLeak = function()
	if baseHP() > 0 then
		workspace:SetAttribute("BaseHP", math.max(0, baseHP() - Config.ENEMY.leak))
		BaseHit:FireAllClients(map.gate.Position)
	end
end
Towers.onShot = function(from, target)
	Shot:FireAllClients(from, target)
end
Towers.onPlaced = function(pos)
	Placed:FireAllClients(pos)
end
Economy.onPay = function(p, to)
	Pay:FireAllClients(p, to)
end
Economy.onPadComplete = function(pad)
	local cfg = Config.GATE_PAD
	local max = workspace:GetAttribute("BaseMax") + cfg.addHp
	workspace:SetAttribute("BaseMax", max)
	workspace:SetAttribute("BaseHP", max)
	pad.paid = 0
	pad.cost = math.floor(pad.cost * cfg.priceGrowth / 10 + 0.5) * 10
	Map.drawPad(pad)
	Fortified:FireAllClients(map.gate.Position)
end

local function guard(fn)
	return function(p: Player, ...)
		if not live() then
			return false, "The match is over"
		end
		return fn(p, ...)
	end
end
PlaceUnit.OnServerInvoke = guard(Towers.place)
UpgradeUnit.OnServerInvoke = guard(Towers.upgrade)
SellUnit.OnServerInvoke = guard(Towers.sell)
TargetUnit.OnServerInvoke = guard(Towers.cycleTarget)

Players.PlayerAdded:Connect(function(p)
	p:SetAttribute("Coins", Config.START_COINS)
	p:SetAttribute("Earned", 0)
end)

RunService.Heartbeat:Connect(function(dt)
	if live() then
		Economy.update(dt)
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

local function runMatch()
	reset()
	local started = os.clock()
	workspace:SetAttribute("MatchState", "Build")
	for t = Config.BUILD_SECONDS, 1, -1 do
		workspace:SetAttribute("Countdown", t)
		task.wait(1)
	end
	workspace:SetAttribute("Countdown", 0)
	workspace:SetAttribute("MatchState", "Wave")

	local spawned = 0
	task.spawn(function()
		while spawned < Config.WAVE.count and state() == "Wave" do
			spawned += 1
			task.spawn(Enemies.spawn, map.folder)
			task.wait(Config.WAVE.gap)
		end
	end)

	local result
	while not result do
		task.wait(0.1)
		workspace:SetAttribute("EnemiesLeft", Config.WAVE.count - spawned + Enemies.count())
		if baseHP() <= 0 then
			result = "Lost"
		elseif spawned >= Config.WAVE.count and Enemies.count() == 0 then
			result = "Won"
		end
	end
	workspace:SetAttribute("Playtime", math.floor(os.clock() - started))
	workspace:SetAttribute("MatchState", result)
	Enemies.clear()
end

while true do
	runMatch()
	restart.Event:Wait()
end
