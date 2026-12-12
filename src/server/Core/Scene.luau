--!strict
-- Where a player is (m4-spec 3.4): "Lobby" or "Match", as the player attribute `Scene`.
-- Lobby build: always Lobby. Match build: always Match. Dev: starts at Config.DEV.startScene.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Place = require(script.Parent.Place)

local Scene = {}
local changed = Instance.new("BindableEvent")
Scene.changed = changed.Event -- (player, scene)

function Scene.start(): string
	local role = Place.role()
	if role == "Lobby" or role == "Match" then
		return role
	end
	local s = if RunService:IsStudio() then Config.DEV.startScene else "Lobby"
	return s
end

function Scene.get(player: Instance): string
	return player:GetAttribute("Scene") or Scene.start()
end

function Scene.set(player: Instance, scene: string)
	if player:GetAttribute("Scene") == scene then
		return
	end
	player:SetAttribute("Scene", scene)
	changed:Fire(player, scene)
end

-- Every player gets the start scene as they join (Boot calls this first).
function Scene.watch()
	local function give(p: Player)
		if p:GetAttribute("Scene") == nil then
			p:SetAttribute("Scene", Scene.start())
		end
	end
	Players.PlayerAdded:Connect(give)
	for _, p in Players:GetPlayers() do
		give(p)
	end
end

return Scene
