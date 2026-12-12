--!strict
-- Dev only: lines up the character looks in front of the spawn so they can be judged.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Build = require(ReplicatedStorage.Shared.Build)
if not Build.LOOKBOOK then
	return
end

local Looks = require(ReplicatedStorage.Shared.Looks)
local Units = require(ReplicatedStorage.Shared.Units)
local UnitLooks = require(ReplicatedStorage.Shared.UnitLooks)
local Rig = require(script.Parent.Parent.Core.Rig)

-- The hero, all 16 ninjas in collection order (m5-spec 13.8 V1), then the oni.
local lineup = { Looks.hero() }
for _, u in Units.list do
	table.insert(lineup, UnitLooks.get(u.id))
end
for _, o in { { "gaki", "Grunt", "Fire" }, { "kakeri", "Runner", "Wind" }, { "dozan", "Brute", "Water" }, { "boss", "Boss", "Earth" } } do
	table.insert(lineup, Looks.oni(o[1], o[2], o[3]))
end

local folder = Instance.new("Folder")
folder.Name = "Lookbook"
folder.Parent = workspace

local SPACING = 6
local TURN_DEG_PER_S = 30
local Z = -14
local startX = -SPACING * (#lineup - 1) / 2
for i, look in lineup do
	local x = startX + (i - 1) * SPACING
	if look.name == "OniBrute" then
		x += 1.5
	elseif look.name == "OniBoss" then
		x += 5
	end
	task.spawn(function()
		local model = Rig.spawn(look, Vector3.new(x, 0, Z), math.pi, folder)
		-- slow turntable so every side can be judged
		local base = model:GetPivot()
		local t0 = os.clock()
		RunService.Heartbeat:Connect(function()
			model:PivotTo(base * CFrame.Angles(0, (os.clock() - t0) * math.rad(TURN_DEG_PER_S), 0))
		end)
	end)
end

print(`[ShadowClan] lookbook: {#lineup} characters`)
