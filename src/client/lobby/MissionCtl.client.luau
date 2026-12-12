-- Mission screen controller (m4-spec 4.4, 5; ui-system 4.13). Builds the screen on the Lobby
-- scene layers; it opens on PartyState and closes when the party is gone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Core = script.Parent.Parent.Core
local Ui = require(Core.Ui)
local ProfileView = require(Core.ProfileView)
local UIFolder = script.Parent.Parent.Parent:WaitForChild("UI")
local Mission = require(UIFolder:WaitForChild("panels"):WaitForChild("Mission"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local m = Mission.build(Ui, ProfileView, remotes, "Lobby")
Ui.panels = Ui.panels or {}
Ui.panels.mission = m -- DEPLOY opens a re-formed party's screen (m4-spec 9.5)

-- Studio only: press the screen's buttons through the same handlers, and read it back.
if RunService:IsStudio() then
	local dev = Instance.new("BindableFunction")
	dev.Name = "DevMission"
	dev.OnInvoke = function(op: string, a: any, b: any)
		if op == "state" then
			local texts = {}
			for _, d in m.sheet:GetDescendants() do
				if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and d.Visible then
					table.insert(texts, d.Name .. "=" .. d.Text)
				end
			end
			return { open = m.open, visible = m.sheet.Visible, reason = m.reason, party = m.state and m.state.state, card = m.card.Visible, texts = texts }
		elseif op == "press" then
			local fn = m.actions[a]
			assert(fn, `no action {a}`)
			return fn(b)
		end
		return nil
	end
	dev.Parent = script
end
