-- M0 smoke test: proves the client folder synced and can read the server's stamp.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Build = require(ReplicatedStorage.Shared.Build)

print(`[ShadowClan] client up, build {Build.VERSION}, server says {workspace:GetAttribute("BuildVersion")}`)
