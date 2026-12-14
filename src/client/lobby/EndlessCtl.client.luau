-- Endless gate controller (EN-1): its sheet opens while the party is an Endless one and closes
-- when the party is gone. The Clan Map stays shut for it (ui/panels/ClanMap).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Core = script.Parent.Parent.Core
local Ui = require(Core.Ui)
local ProfileView = require(Core.ProfileView)
local UIFolder = script.Parent.Parent.Parent:WaitForChild("UI")
local Endless = require(UIFolder:WaitForChild("panels"):WaitForChild("Endless"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local panel = Endless.build(Ui, ProfileView, remotes, "Lobby")

local token = 0
remotes:WaitForChild("PartyState").OnClientEvent:Connect(function(state)
	token += 1
	if not state or state.mode ~= "endless" then
		panel.close()
		return
	end
	panel.open(state)
	if state.state == "Departing" and state.departIn then
		local mine = token
		local ends = os.clock() + state.departIn
		task.spawn(function()
			while mine == token do
				state.departLeft = math.max(0, ends - os.clock())
				panel.render()
				task.wait(0.25)
			end
		end)
	end
end)
