-- Match sounds driven by server events and attributes (m3-spec 6.2). UI sounds (click, panel,
-- hotbar, invalid, upgrade, sell, results, vote) are played where the UI acts: Ui, Deploy, Hud.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(script.Parent.Parent.Core.Audio)
local Scene = require(script.Parent.Parent.Core.Scene)
local Oni = require(ReplicatedStorage.Shared.Oni)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local match = workspace:WaitForChild("Match")

local ATTACK = { Fire = "attackFire", Wind = "attackWind", Earth = "attackEarth", Water = "attackWater" }

-- Gate models by id, for positions.
local gates = {}
local function gatePos(id: string): Vector3?
	local m = gates[id]
	return m and m:GetPivot().Position
end
local function addGate(m: Instance)
	if m:IsA("Model") then
		task.spawn(function()
			if not m:GetAttribute("GateId") then
				m:GetAttributeChangedSignal("GateId"):Wait()
			end
			gates[m:GetAttribute("GateId")] = m
		end)
	end
end
-- Map.build throws the Gates folder away and makes another, so the Match folder is watched.
local gateFolder: Instance? = nil
local function watchGates(folder: Instance)
	if folder == gateFolder then
		return
	end
	gateFolder = folder
	table.clear(gates)
	for _, m in folder:GetChildren() do
		addGate(m)
	end
	folder.ChildAdded:Connect(addGate)
end
match.ChildAdded:Connect(function(c)
	if c.Name == "Gates" then
		watchGates(c)
	end
end)
watchGates(match:WaitForChild("Gates"))

remotes:WaitForChild("BaseHit").OnClientEvent:Connect(function()
	Audio.play("shrineHit")
end)

remotes:WaitForChild("Shot").OnClientEvent:Connect(function(batch)
	for _, shot in batch do
		local name = ATTACK[shot[3]]
		if name then
			Audio.play(name, shot[1])
		end
	end
end)

remotes:WaitForChild("Hits").OnClientEvent:Connect(function(batch)
	for _, h in batch do
		if h[3] == "strong" then
			Audio.play("strongHit", h[1])
		end
	end
end)

remotes:WaitForChild("Placed").OnClientEvent:Connect(function(pos: Vector3)
	Audio.play("place", pos)
end)

remotes:WaitForChild("GateHit").OnClientEvent:Connect(function(id)
	Audio.play("gateHit", gatePos(id))
end)
remotes:WaitForChild("GateBroken").OnClientEvent:Connect(function(id)
	Audio.play("gateBreak", gatePos(id))
end)
remotes:WaitForChild("Fortified").OnClientEvent:Connect(function(id)
	Audio.play("fortify", gatePos(id))
end)
remotes:WaitForChild("GateRebuilt").OnClientEvent:Connect(function(id)
	Audio.play("rebuild", gatePos(id))
end)
remotes:WaitForChild("BossWarn").OnClientEvent:Connect(function()
	Audio.play("bossBanner")
end)

-- Upgrades: any unit's Level going up (everyone hears it at the unit).
local towers = match:WaitForChild("Towers")
local function watchTower(m: Instance)
	local level = m:GetAttribute("Level") or 1
	m:GetAttributeChangedSignal("Level"):Connect(function()
		local now = m:GetAttribute("Level") or 1
		if now > level and m:IsA("Model") then
			Audio.play("upgrade", m:GetPivot().Position)
		end
		level = now
	end)
end
for _, m in towers:GetChildren() do
	watchTower(m)
end
towers.ChildAdded:Connect(watchTower)

-- Oni deaths: HP reaching 0 (a leak removes the model with HP left). The boss has its own sound.
local function watchOni(m: Instance)
	if not m:IsA("Model") or m:GetAttribute("Boss") then
		return
	end
	local done = false
	m:GetAttributeChangedSignal("Hp"):Connect(function()
		if done or (m:GetAttribute("Hp") or 1) > 0 then
			return
		end
		done = true
		local def = Oni.types[m:GetAttribute("Type") or ""]
		Audio.play(if def and def.brute then "bruteDeath" else "oniDeath", m:GetPivot().Position)
	end)
end
for _, m in CollectionService:GetTagged("Oni") do
	watchOni(m)
end
CollectionService:GetInstanceAddedSignal("Oni"):Connect(watchOni)

-- Coins in my bank: a rising tick for each gain.
local coins = player:GetAttribute("Coins") or 0
player:GetAttributeChangedSignal("Coins"):Connect(function()
	local now = player:GetAttribute("Coins") or 0
	if now > coins and workspace:GetAttribute("MatchState") ~= "Vote" then
		Audio.play("coinGain")
	end
	coins = now
end)

-- Gate low HP loop: any standing gate under 30%.
local function checkLow()
	local low = false
	for _, m in gates do
		local hp, max = m:GetAttribute("Hp") or 0, m:GetAttribute("Max") or 0
		if not m:GetAttribute("Broken") and max > 0 and hp < max * 0.3 then
			low = true
		end
	end
	local st = workspace:GetAttribute("MatchState")
	Audio.loop("gateLow", low and (st == "Wave" or st == "Break"))
end
task.spawn(function()
	while true do
		task.wait(0.5)
		checkLow()
	end
end)

-- Match flow and music.
local lastState = workspace:GetAttribute("MatchState")
local function music()
	if Scene.current() == "Lobby" then
		return -- the lobby HUD owns the music there (Dev place runs both)
	end
	local st = workspace:GetAttribute("MatchState")
	if (workspace:GetAttribute("BossName") or "") ~= "" and st == "Wave" then
		Audio.music("musicBoss")
	elseif st == "Vote" or st == "Wave" or st == "Break" then
		Audio.music("musicMatch")
	else
		Audio.music(nil)
	end
end
workspace:GetAttributeChangedSignal("MatchState"):Connect(function()
	local st = workspace:GetAttribute("MatchState")
	if st == "Break" and lastState == "Wave" then
		Audio.play("waveClear")
	elseif st == "Won" then
		Audio.play("victory")
	elseif st == "Lost" then
		Audio.play("defeat")
	end
	lastState = st
	music()
end)
workspace:GetAttributeChangedSignal("Wave"):Connect(function()
	if (workspace:GetAttribute("Wave") or 0) > 0 then
		Audio.play("waveStart")
	end
end)

local bossLive = (workspace:GetAttribute("BossName") or "") ~= ""
workspace:GetAttributeChangedSignal("BossName"):Connect(function()
	local live = (workspace:GetAttribute("BossName") or "") ~= ""
	if live and not bossLive then
		Audio.play("bossArrival")
	elseif bossLive and not live and workspace:GetAttribute("MatchState") ~= "Lost" and workspace:GetAttribute("MatchState") ~= "Vote" then
		Audio.play("bossDeath")
	end
	bossLive = live
	music()
end)
music()
Scene.when("Match", music)
