--!strict
-- The place role (m4-spec 3.1): "Dev" (lobby and match together), "Lobby" or "Match".
-- Read from ReplicatedStorage.PlaceRole, never from the place id, so a local build works.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Place = {}

function Place.role(): string
	local m = ReplicatedStorage:FindFirstChild("PlaceRole")
	if m and m:IsA("ModuleScript") then
		return (require(m) :: any) :: string
	end
	return "Dev"
end

function Place.hasLobby(): boolean
	local r = Place.role()
	return r == "Dev" or r == "Lobby"
end

function Place.hasMatch(): boolean
	local r = Place.role()
	return r == "Dev" or r == "Match"
end

return Place
