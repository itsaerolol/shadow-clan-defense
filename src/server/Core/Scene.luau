--!strict
-- Where a player is (m4-spec 3.4): "Lobby" or "Match", as the player attribute `Scene`.
-- Lobby build: always Lobby. Match build: always Match. Dev: starts at Config.DEV.startScene.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Place = require(script.Parent.Place)

local Scene = {}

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
	player:SetAttribute("Scene", scene)
end

return Scene
