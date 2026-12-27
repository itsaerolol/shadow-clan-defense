-- "Return to mission" after a disconnect (QL-1). Core/Rejoin owns the saved record. The client
-- shows the button while the player's RejoinUntil (server time) is ahead; RejoinMission is
-- checked again here against the profile.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Core = script.Parent.Parent.Core
local Guard = require(Core.Guard)
local Remotes = require(Core.Remotes)
local Save = require(Core.Save)
local Scene = require(Core.Scene)
local Travel = require(Core.Travel)
local Rejoin = require(Core.Rejoin)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Party = require(script.Parent.Party)

local RejoinLobby = {}

local LOCKED = { Departing = true, Traveling = true }
local going: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

function RejoinLobby.publish(p: Instance)
	local profile = Save.of(p)
	local left = if profile and Scene.get(p) == "Lobby" then Rejoin.left(profile.data) else 0
	p:SetAttribute("RejoinUntil", if left > 0 then workspace:GetServerTimeNow() + left else nil)
end

function RejoinLobby.go(e: Instance)
	if Scene.get(e) ~= "Lobby" then
		return false, "BAD_STATE", "scene"
	end
	local party = Party.of(e)
	if going[e] or (party and LOCKED[party.state]) then
		return false, "BAD_STATE", "already travelling"
	end
	local profile = Save.of(e)
	if not profile then
		return false, "NO_PROFILE"
	end
	if Rejoin.left(profile.data) <= 0 then
		RejoinLobby.publish(e)
		return false, "NO_MISSION", "window over", Strings["rejoin.gone"]
	end
	local row = profile.data.rejoin
	if party then
		Party.leave(e, "rejoin")
	end
	going[e] = true
	task.spawn(function()
		local ran, ok, why = pcall(Travel.rejoin, e, row.server, row.ticket)
		going[e] = nil
		if not ran or not ok then
			warn(`[rejoin] {tostring(ran and why or ok)}`)
			if e:IsA("Player") and e.Parent then
				Remotes.event("Toast"):FireClient(e, "error", Strings["party.travelFailed"])
			end
		end
		if e.Parent then
			RejoinLobby.publish(e)
		end
	end)
	return true
end

function RejoinLobby.start()
	local handler = Guard.wrap("RejoinMission", { args = {}, member = false, profile = true }, RejoinLobby.go)
	RejoinLobby.handler = handler
	Remotes.func("RejoinMission").OnServerInvoke = function(p)
		local ok, _, text = handler(p)
		return ok, text
	end
	local function watch(p: Player)
		local function publish()
			RejoinLobby.publish(p)
		end
		p:GetAttributeChangedSignal("ProfileReady"):Connect(publish)
		p:GetAttributeChangedSignal("Scene"):Connect(publish)
		publish()
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
end

return RejoinLobby
