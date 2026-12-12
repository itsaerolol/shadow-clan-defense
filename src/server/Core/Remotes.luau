--!strict
-- One ReplicatedStorage.Remotes folder for every scene (M4: Core, Lobby and Match all add to it).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

function Remotes.folder(): Folder
	local f = ReplicatedStorage:FindFirstChild("Remotes")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Remotes"
		f.Parent = ReplicatedStorage
	end
	return f :: Folder
end

function Remotes.event(name: string): RemoteEvent
	local f = Remotes.folder()
	local r = f:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = f
	end
	return r :: RemoteEvent
end

function Remotes.func(name: string): RemoteFunction
	local f = Remotes.folder()
	local r = f:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteFunction")
		r.Name = name
		r.Parent = f
	end
	return r :: RemoteFunction
end

return Remotes
