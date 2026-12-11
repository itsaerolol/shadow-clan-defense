-- M0 smoke test: proves Rojo synced this file and the server ran it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Build = require(ReplicatedStorage.Shared.Build)

print(`[ShadowClan] server up, build {Build.VERSION}`)
workspace:SetAttribute("BuildVersion", Build.VERSION)
