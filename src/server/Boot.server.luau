-- Server entry (m4-spec 3.2): starts the lobby, the match, or both, by place role.
-- Core never requires Lobby or Match; this file requires their Start only if the folder exists.
-- (The spec says Init.luau; Rojo reads Init.luau as the folder's own script, so it is Start.luau. A85.)
local Place = require(script.Parent.Core.Place)

local role = Place.role()
print(`[ShadowClan] boot, role {role}`)

local lobby = script.Parent:FindFirstChild("Lobby")
if lobby and Place.hasLobby() and lobby:FindFirstChild("Start") then
	require(lobby.Start)
end

local match = script.Parent:FindFirstChild("Match")
if match and Place.hasMatch() then
	require(match.Start)
end
