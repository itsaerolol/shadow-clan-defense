-- When the curtain comes up and goes down (m4-spec 8): T1 on join, T3 and T4 around travel, T6
-- when travel fails. It hides once this scene is ready: the profile is loaded, the character
-- exists, and the lobby HUD is built (lobby) or the match is ready (match). After a travel
-- curtain it waits for the scene to change, unless the server says Curtain(false).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)
local Strings = require(ReplicatedStorage.Shared.Strings)

local player = Players.LocalPlayer
local Curtain = Ui.curtain
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local tips = {}
for i = 1, 20 do
	local t = Strings[`tip.{i}`]
	if t then
		table.insert(tips, t)
	end
end
local function tip(): string
	return if #tips > 0 then tips[math.random(1, #tips)] else ""
end
Curtain.strings.still = Strings["curtain.still"] or Curtain.strings.still
Curtain.strings.escape = Strings["curtain.return"] or Curtain.strings.escape

Curtain.adopt()
Curtain.setTip(tip())

local fromScene: string? = nil -- set while a travel curtain waits for the scene to change

local function sceneReady(): boolean
	if player:GetAttribute("ProfileReady") ~= true or not player.Character then
		return false
	end
	local scene = player:GetAttribute("Scene")
	if fromScene and scene == fromScene then
		return false
	end
	local pg = player:FindFirstChild("PlayerGui")
	if scene == "Lobby" then
		local hud = pg and pg:FindFirstChild("HudLobby")
		return hud ~= nil and hud:FindFirstChild("ClanPlate", true) ~= nil
	elseif scene == "Match" then
		return workspace:GetAttribute("MatchReady") == true and pg ~= nil and pg:FindFirstChild("HudMatch") ~= nil
	end
	return false
end

task.spawn(function()
	while true do
		if Curtain.isUp() and sceneReady() then
			fromScene = nil
			Curtain.hide()
		end
		task.wait(0.1)
	end
end)

remotes:WaitForChild("Curtain").OnClientEvent:Connect(function(on: boolean, t: string?)
	if on then
		fromScene = player:GetAttribute("Scene")
		Curtain.show(t or tip())
		-- A real teleport shows this picture instead of Roblox's grey card (R12). Scripts inside
		-- a teleport gui do not run, so it is a still frame of the curtain.
		local g = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild("Curtain")
		if g then
			pcall(function()
				game:GetService("TeleportService"):SetTeleportGui(g:Clone())
			end)
		end
	else
		-- Travel failed (T6) or was cancelled: down after its minimum, wherever we are.
		fromScene = nil
		task.spawn(Curtain.hide)
	end
end)

Curtain.onEscape = function()
	local esc = remotes:WaitForChild("CurtainEscape", 5)
	if esc then
		(esc :: RemoteEvent):FireServer()
	end
end

-- Studio only: the show and hide log, for T14.
if RunService:IsStudio() then
	local dev = Instance.new("BindableFunction")
	dev.Name = "DevCurtain"
	dev.OnInvoke = function(op: string)
		if op == "log" then
			return { up = Curtain.isUp(), log = Curtain.log }
		elseif op == "show" then
			fromScene = nil
			Curtain.show(tip())
			return true
		end
		return nil
	end
	dev.Parent = script
end
