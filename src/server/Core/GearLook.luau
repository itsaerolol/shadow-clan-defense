-- Worn gear on a placed ninja (m6-spec 9.3): the weapon recolours the ninja's trim parts (iron
-- grey for plain, the element colour otherwise); a charm adds one small Part at the belt. No new
-- silhouettes. Also writes the OwnerGear* attributes the client panel reads.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gear = require(ReplicatedStorage.Shared.Gear)
local Looks = require(ReplicatedStorage.Shared.Looks)

local GearLook = {}

local IRON = Color3.fromRGB(128, 132, 142)
local PAPER = Color3.fromRGB(244, 236, 220)

local function colour(piece: Gear.Piece, plain: Color3): Color3
	return if piece.element then Looks.Element[piece.element] else plain
end

local function charm(model: Model, color: Color3)
	local torso = model:FindFirstChild("LowerTorso") :: BasePart?
	if not torso then
		return
	end
	local p = Instance.new("Part")
	p.Name = "GearCharm"
	p.Size = Vector3.new(0.34, 0.5, 0.14)
	-- In front of the belt, off to the left hand side, so it reads from the camera's usual side.
	p.CFrame = torso.CFrame * CFrame.new(-torso.Size.X * 0.3, -0.1, -(torso.Size.Z / 2 + 0.1))
	p.Color = color
	p.Material = Enum.Material.Fabric
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.Massless = true
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = torso
	weld.Part1 = p
	weld.Parent = p
	p.Parent = model
end

-- gear: { damage, range, tag } from the owner's profile, or nil (bots, no profile).
function GearLook.apply(model: Model, unitId: string, gear: any)
	model:SetAttribute("OwnerGearDamage", if gear then gear.damage else 0)
	model:SetAttribute("OwnerGearRange", if gear then gear.range else 0)
	model:SetAttribute("OwnerGear", if gear then gear.tag else "")
	if not gear then
		return
	end
	for _, w in Gear.parse(gear.tag) do
		if w.piece.slot == "weapon" then
			local c = colour(w.piece, IRON)
			for _, name in Gear.TRIM[unitId] or {} do
				local part = model:FindFirstChild(name)
				if part and part:IsA("BasePart") then
					part.Color = c
				end
			end
		else
			charm(model, colour(w.piece, PAPER))
		end
	end
end

return GearLook
