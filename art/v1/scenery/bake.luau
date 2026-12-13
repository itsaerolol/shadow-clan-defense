-- Bakes every leaf union the trees ask for (one per shape and map colour) into one Folder, and posts
-- it to save.py as the bytes of src/shared/SceneryLeaves.rbxm. Nothing is uploaded.
--   python art/v1/scenery/save.py        (serves the sources and takes the file)
-- then in Studio Edit mode, with HttpService reachable:
--   loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:8771/art/v1/scenery/bake.luau", true))()
local H = game:GetService("HttpService")
local root = "http://127.0.0.1:8771/"
local build = loadstring(H:GetAsync(root .. "art/v1/scenery/foliage.luau", true))()

-- The tree data is read fresh from disk, so the list of unions follows it.
local holder = Instance.new("ModuleScript")
holder.Source = H:GetAsync(root .. "src/shared/Trees.luau", true)
local Trees = require(holder)

local wanted = {}
for mapId, variants in Trees.maps do
	for _, v in variants do
		for _, p in v.pieces do
			if p.leaf then
				wanted[Trees.leafName(mapId, p.leaf, p.colour)] = { p.leaf, Trees.palette[mapId][p.colour] }
			end
		end
	end
end
local names = {}
for name in wanted do
	table.insert(names, name)
end
table.sort(names)

local folder = Instance.new("Folder")
folder.Name = "SceneryLeaves"
local report = {}
for _, name in names do
	local union = build(wanted[name][1], wanted[name][2])
	union.Name = name
	union.Parent = folder
	table.insert(report, `{name} {union.TriangleCount} {union.Size}`)
	task.wait()
end

local bytes = game:GetService("SerializationService"):SerializeInstancesAsync({ folder })
H:RequestAsync({ Url = root .. "src/shared/SceneryLeaves.rbxm", Method = "POST", Body = buffer.tostring(bytes), Headers = { ["Content-Type"] = "application/octet-stream" } })
local old = game.ReplicatedStorage.Shared:FindFirstChild("SceneryLeaves")
if old then
	old:Destroy()
end
folder.Parent = game.ReplicatedStorage.Shared
table.insert(report, `{#names} unions, {buffer.len(bytes)} bytes`)
return table.concat(report, "\n")
