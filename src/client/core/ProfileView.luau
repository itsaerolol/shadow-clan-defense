--!strict
-- The client's copy of its profile view (m4-spec 6.7): wallet, clan, units, loadout, progress,
-- settings, flags. Never the envelope, ledger or receipts. Panels read it and listen to changed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProfileView = {}
ProfileView.data = nil :: any
local changed = Instance.new("BindableEvent")
ProfileView.changed = changed.Event

local remotes = ReplicatedStorage:WaitForChild("Remotes")
remotes:WaitForChild("ProfileSync").OnClientEvent:Connect(function(view)
	ProfileView.data = view
	changed:Fire(view)
end)

return ProfileView
