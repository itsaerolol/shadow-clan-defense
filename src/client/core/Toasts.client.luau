-- Server toasts: rewards, team news, party and travel messages. In core so every place shows
-- them (a lobby-only place has no match client), and only once where a place has both halves.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ui = require(script.Parent.Ui)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
remotes:WaitForChild("Toast").OnClientEvent:Connect(function(kind: string, text: string)
	Ui.toast(text, kind)
end)
