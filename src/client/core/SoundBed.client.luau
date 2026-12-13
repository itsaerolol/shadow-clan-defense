-- The world's sound bed, in every place: the light wind loop. It also fetches the big one-off
-- hits ahead of time, so the first boss or fortify of a match is not late.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(script.Parent.Audio)
local Sounds = require(ReplicatedStorage.Shared.Sounds)

Audio.loop("wind", true)

-- PreloadAsync needs Sound instances: a bare id string is fetched as the wrong asset type.
local fetch = {}
for _, name in { "gong", "demonRoar" } do
	local sound = Instance.new("Sound")
	sound.SoundId = Sounds[name].id
	table.insert(fetch, sound)
end
ContentProvider:PreloadAsync(fetch)
for _, sound in fetch do
	sound:Destroy()
end
