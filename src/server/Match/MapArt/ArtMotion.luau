-- Marks the map 2 and 3 art for the world motion runner (world-pass-spec 3.1).
local CollectionService = game:GetService("CollectionService")

local ArtMotion = {}

-- Call once the instance's parts are in it.
function ArtMotion.ambient(inst: Instance, kind: string)
	inst:SetAttribute("Kind", kind)
	CollectionService:AddTag(inst, "Ambient")
end

-- A model that streams whole and moves as one piece about `pivot`.
function ArtMotion.model(parent: Instance, name: string, pivot: CFrame): Model
	local m = Instance.new("Model")
	m.Name = name
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	m.WorldPivot = pivot
	m:SetAttribute("Pivot", pivot)
	m.Parent = parent
	return m
end

return ArtMotion
