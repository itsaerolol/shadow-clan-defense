-- One still template per ninja in ReplicatedStorage.UnitTemplates (m5-spec 4, 12). Built in the
-- lobby and the match, so Ninjas and Recruit portraits work in the Lobby place too. The client
-- clones these for portraits, the placement ghost and the manage panel.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Units = require(ReplicatedStorage.Shared.Units)
local UnitLooks = require(ReplicatedStorage.Shared.UnitLooks)
local Rig = require(script.Parent.Rig)

local UnitTemplates = {}
local folder: Folder? = nil

-- Builds the folder once; later calls return it.
function UnitTemplates.build(): Folder
	if folder then
		return folder
	end
	local f = Instance.new("Folder")
	f.Name = "UnitTemplates"
	folder = f
	for _, u in Units.list do
		local model = Rig.trySpawn(UnitLooks.get(u.id), Vector3.zero, 0, f, { label = false, still = true })
		if not model then
			warn(`[units] no template for {u.id}; it cannot be placed or shown on this server`)
			continue
		end
		model.Name = u.id
		model:SetAttribute("StandY", model:GetPivot().Y)
		model:SetAttribute("Rarity", u.rarity)
		-- Tap target under every placed unit. Invisible: the client draws the cyan ring on it
		-- (Fx.client, art-direction 4.2 unit ring) so it can fade in, flash and shrink.
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
		local ring = Instance.new("Part")
		ring.Name = "Ring"
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.1, 4.4, 4.4)
		ring.CFrame = CFrame.new(0, 0.06, 0) * CFrame.Angles(0, 0, math.pi / 2)
		ring.Color = Color3.fromRGB(70, 230, 255)
		ring.Material = Enum.Material.SmoothPlastic
		ring.Transparency = 1
		ring.CastShadow = false
		ring.CanCollide = false
		ring.CanTouch = false
		ring.Massless = true
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = ring
		w.Parent = ring
		ring.Parent = model
	end
	f.Parent = ReplicatedStorage
	return f
end

return UnitTemplates
