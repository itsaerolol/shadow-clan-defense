-- M1 match loop: Build (countdown) -> Wave -> Won or Lost -> Play again.
-- The server owns enemies, towers, coins, pads, base HP and the result.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Match = script.Parent.Match
local Map = require(Match.Map)
local Enemies = require(Match.Enemies)
local Towers = require(Match.Towers)
local Economy = require(Match.Economy)

-- Remotes: server to client effects, plus one request from the client.
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function remote(name: string): RemoteEvent
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end
local Hit = remote("Hit") -- (pos, amount)
local Shot = remote("Shot") -- (from, targetModel)
local CoinFly = remote("CoinFly") -- (player, fromPos)
local Pay = remote("Pay") -- (player, padPos)
local BaseHit = remote("BaseHit") -- (gatePos)
local PlayAgain = remote("PlayAgain") -- client asks to restart after a result
remotes.Parent = ReplicatedStorage

local map = Map.build()
Enemies.setPath(map.path)
Economy.setup(map.folder, map.pads)

local function setState(state: string)
	workspace:SetAttribute("MatchState", state)
end
local function baseHP(): number
	return workspace:GetAttribute("BaseHP")
end

Enemies.onHit = function(pos, amount)
	Hit:FireAllClients(pos, amount)
end
Enemies.onDeath = function(pos)
	Economy.dropCoin(pos)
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
Economy.onCoinFly = function(p, from)
	CoinFly:FireAllClients(p, from)
end
Economy.onPay = function(p, to)
	Pay:FireAllClients(p, to)
end
Economy.onPadComplete = function(pad)
	task.spawn(Towers.build, pad, map.folder)
end

for _, p in Players:GetPlayers() do
	Economy.watch(p)
end
Players.PlayerAdded:Connect(function(p)
	Economy.watch(p)
	p:SetAttribute("Coins", Config.START_COINS)
end)

RunService.Heartbeat:Connect(function(dt)
	local state = workspace:GetAttribute("MatchState")
	if state == "Build" or state == "Wave" then
		Economy.update(dt)
		Enemies.update(dt)
		Towers.update(dt)
	end
end)

local restart = Instance.new("BindableEvent")
PlayAgain.OnServerEvent:Connect(function()
	local state = workspace:GetAttribute("MatchState")
	if state == "Won" or state == "Lost" then
		restart:Fire()
	end
end)

local function reset()
	Enemies.clear()
	Towers.clear()
	Economy.reset()
	for _, pad in map.pads do
		pad.paid = 0
		pad.done = false
		Map.drawPad(pad)
	end
	workspace:SetAttribute("BaseHP", Config.BASE_HP)
	workspace:SetAttribute("BaseMax", Config.BASE_HP)
	workspace:SetAttribute("EnemiesLeft", Config.WAVE.count)
end

local function runMatch()
	reset()
	setState("Build")
	for t = Config.BUILD_SECONDS, 1, -1 do
		workspace:SetAttribute("Countdown", t)
		task.wait(1)
	end
	workspace:SetAttribute("Countdown", 0)
	setState("Wave")

	local spawned = 0
	task.spawn(function()
		while spawned < Config.WAVE.count and workspace:GetAttribute("MatchState") == "Wave" do
			spawned += 1
			task.spawn(Enemies.spawn, map.folder)
			task.wait(Config.WAVE.gap)
		end
	end)

	while true do
		task.wait(0.1)
		workspace:SetAttribute("EnemiesLeft", Config.WAVE.count - spawned + Enemies.count())
		if baseHP() <= 0 then
			setState("Lost")
			break
		end
		if spawned >= Config.WAVE.count and Enemies.count() == 0 then
			setState("Won")
			break
		end
	end
	Enemies.clear()
end

while true do
	runMatch()
	restart.Event:Wait()
end
