--!strict
-- Dev only: lines up the character looks in front of the spawn so they can be judged.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Build = require(ReplicatedStorage.Shared.Build)
if not Build.LOOKBOOK then
	return
end

local Looks = require(ReplicatedStorage.Shared.Looks)
local Rig = require(script.Parent.Rig)

local E = Looks.Element
local lineup = {
	Looks.ninja("Hero", Looks.Colors.CRIMSON, true),
	Looks.ninja("Fire", E.Fire),
	Looks.ninja("Wind", E.Wind),
	Looks.ninja("Earth", E.Earth),
	Looks.ninja("Water", E.Water),
	Looks.oni("Oni", Color3.fromRGB(176, 52, 46), E.Fire),
	Looks.oni("Oni Brute", Color3.fromRGB(70, 82, 150), E.Water, true),
}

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
