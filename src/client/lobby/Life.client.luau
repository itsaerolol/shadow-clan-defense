-- Lobby courtyard life (world-pass 3.8): leaves fall from the trees past the wall, the same
-- leaves as map 1 (core/Leaves). Runs only while the lobby is the scene: in the Dev build the
-- match's Life takes over when a Match folder exists. None in Low detail or with Reduce motion.
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Parent.Core.Ui)
local Prefs = require(script.Parent.Parent.Core.Prefs)
local Leaves = require(script.Parent.Parent.Core.Leaves)

local C = Color3.fromRGB
local COLOURS = { C(150, 206, 60), C(96, 170, 64) } -- map 1's leaf greens (Life LEAF)

local folder = Instance.new("Folder")
folder.Name = "LobbyLife"
folder.Parent = workspace

local leafRun = Leaves.new({
	folder = folder,
	root = function()
		return workspace:FindFirstChild("Lobby")
	end,
	colours = function()
		return COLOURS
	end,
})

local function on(): boolean
	return Prefs.get("lowDetail") ~= true and not Ui.reducedMotion()
end

local acc, nextLeaf, was = 0, 0, false
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 1 / 30 then
		return
	end
	acc = 0
	local now = os.clock()
	local live = on() and workspace:FindFirstChild("Lobby") ~= nil and workspace:FindFirstChild("Match") == nil
	if not live then
		if was then
			leafRun:clear()
		end
		was = false
		return
	end
	was = true
	if now >= nextLeaf then
		nextLeaf = now + 2.5
		leafRun:drop(now, Ui.input() == "Touch")
	end
	leafRun:step(now)
end)

-- Studio only: how many leaves are falling, for the tester.
if RunService:IsStudio() then
	local dev = Instance.new("BindableFunction")
	dev.Name = "DevLobbyLife"
	dev.OnInvoke = function()
		return { leaves = leafRun:count(), on = on(), lobby = workspace:FindFirstChild("Lobby") ~= nil }
	end
	dev.Parent = script
end
