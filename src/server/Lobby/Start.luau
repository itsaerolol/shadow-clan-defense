-- Lobby scene start (m4-spec 3.4, 4): builds Crow Pine Hold and puts every player whose Scene is
-- Lobby on a spawn point. The party (S8) and travel (S12) plug in here.
local Players = game:GetService("Players")

local Core = script.Parent.Parent.Core
local Scene = require(Core.Scene)
local World = require(script.Parent.World)
local Party = require(script.Parent.Party)
local Zones = require(script.Parent.Zones)
local LobbyRemotes = require(script.Parent.Remotes)

local Lobby = {}
World.build()

local slot = 0
function Lobby.toSpawn(p: Player)
	local char = p.Character
	if not char then
		return
	end
	slot = slot % 4 + 1
	char:PivotTo(World.spawnCFrame(slot))
end

local function watch(p: Player)
	p.CharacterAdded:Connect(function(char)
		if Scene.get(p) == "Lobby" then
			-- After the default spawn has placed the character.
			char:WaitForChild("HumanoidRootPart", 5)
			task.defer(Lobby.toSpawn, p)
		end
	end)
	if p.Character and Scene.get(p) == "Lobby" then
		Lobby.toSpawn(p)
	end
end
Players.PlayerAdded:Connect(watch)
for _, p in Players:GetPlayers() do
	watch(p)
end
Scene.changed:Connect(function(p: Instance, scene: string)
	if scene == "Lobby" and p:IsA("Player") then
		Lobby.toSpawn(p)
	elseif scene ~= "Lobby" then
		Party.forget(p)
	end
end)

-- Parties (S8): the gate zones, the remotes, cleanup on leave.
Lobby.Party = Party
Lobby.Zones = Zones
Lobby.Remotes = LobbyRemotes
LobbyRemotes.start()
Zones.start()
Players.PlayerRemoving:Connect(function(p)
	Party.forget(p)
end)

return Lobby
