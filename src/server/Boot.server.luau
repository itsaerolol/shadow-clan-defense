-- Server entry (m4-spec 3.2): starts saves, then the lobby, the match, or both, by place role.
-- Core never requires Lobby or Match; this file requires their Start only if the folder exists.
-- (The spec says Init.luau; Rojo reads Init.luau as the folder's own script, so it is Start.luau. A85.)
local Core = script.Parent.Core
local Place = require(Core.Place)
local Guard = require(Core.Guard)
local Save = require(Core.Save)

local role = Place.role()
print(`[ShadowClan] boot, role {role}`)

require(Core.Scene).watch()
Guard.ready = Save.ready
Save.start()
require(Core.Telemetry).start() -- m7-spec 15: before any remote or receipt handler is bound
require(Core.Mail).start() -- m7-spec 9.3: invite welcome, mail, welcome back
require(Core.Badges).start()
require(Core.Settings).start()
require(Core.Remotes).event("Curtain") -- (on, tip?) server to client (m4-spec 8)
require(Core.Travel).start() -- CurtainEscape (review M6)
-- M7 market (m7-spec 10.5 to 10.7): one receipt handler on every place, pass checks, BoostLight.
require(Core.Market.Receipts).start()
require(Core.Market.Passes).start()
require(Core.Boosts).start()

local lobby = script.Parent:FindFirstChild("Lobby")
if lobby and Place.hasLobby() and lobby:FindFirstChild("Start") then
	require(lobby.Start)
end

local match = script.Parent:FindFirstChild("Match")
if match and Place.hasMatch() then
	require(match.Start)
end
