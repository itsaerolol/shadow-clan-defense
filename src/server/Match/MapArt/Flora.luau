-- Trees, grass tufts, ground patches and pebbles.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trees = require(ReplicatedStorage.Shared.Trees)

local M = Enum.Material
local rad = math.rad
local V = Vector3.new

local Common = require(script.Parent.Common)
local part, DISC, PAL = Common.part, Common.DISC, Common.PAL

local function pebble(f: Instance, it, y: number)
	local rng = Random.new(math.floor(it.x * 31 + it.z * 17))
	local s = it.scale
	local cf = CFrame.new(it.x, y + s * 0.2, it.z) * CFrame.Angles(rad(rng:NextNumber(0, 360)), rad(it.rot), rad(rng:NextNumber(0, 360)))
	local tone = if rng:NextNumber() < 0.3 then (it.colors and it.colors[2] or PAL.rock2) else (it.colors and it.colors[1] or PAL.rock1)
	-- A wedge, not a block: a turned block still reads as a loose cube.
	local kind = if rng:NextNumber() < 0.6 then "Wedge" else "CornerWedge"
	part(f, V(s, s * 0.8, s * 0.9), cf, tone, M.SmoothPlastic, { kind = kind, name = "Pebble", stone = true, shadow = false })
end

-- The tree a dressing item asks for (shared/Trees). `variant` is the data's; a `tree` with none
-- takes one of A, B, C by where it stands, and a `pine` with none is the map's landmark.
local LANDMARK = { crow_pine_pass = "meadow_pine", bamboo_marsh = "marsh_pine", ember_pass = "ember_pine" }
local function variantOf(it, mapId: string): string
	if it.variant then
		return it.variant
	end
	if it.kind == "pine" then
		return LANDMARK[mapId] or "meadow_pine"
	end
	return ({ "A", "B", "C" })[math.floor(math.abs(it.x * 11 + it.z * 3)) % 3 + 1]
end

-- kit.tree (world-pass 4.1). `mapId` picks the palette and the variant letters; map 1 by default.
local function tree(f: Instance, it, y: number, mapId: string?)
	local id = mapId or it.map or "crow_pine_pass"
	local name = variantOf(it, id)
	local yaw = rad(it.rot or 0)
	if Trees.get(id, name).downwind then
		local wind = workspace.GlobalWind
		if Vector3.new(wind.X, 0, wind.Z).Magnitude > 1e-3 then
			yaw = math.atan2(-wind.Z, wind.X) -- +X of the tree down the wind
		end
	end
	Trees.build(f, id, name, CFrame.new(it.x, it.y or y, it.z) * CFrame.Angles(0, yaw, 0), it.scale or 1, part)
end

-- Five blades that lean together from the root. `it.motion = "reed"` for the taller, slower row.
local function tuft(f: Instance, it, y: number)
	local rng = Random.new(math.floor(it.x * 23 + it.z * 29))
	local base = CFrame.new(it.x, y, it.z) * CFrame.Angles(0, rad(it.rot), 0)
	local model = Instance.new("Model")
	model.Name = "Grass"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Kind", it.motion or "grass")
	model:SetAttribute("Pivot", base)
	for k = 1, 5 do
		local h = rng:NextNumber(1.2, 2) * it.scale
		part(model, V(0.15, h, 0.5), base * CFrame.Angles(0, rad(k * 72), 0) * CFrame.Angles(rad(rng:NextNumber(10, 25)), 0, 0) * CFrame.new(0, h / 2, 0), it.color or PAL.tuft, M.SmoothPlastic, { kind = "Wedge", name = "Tuft", shadow = false })
	end
	model.Parent = f
	CollectionService:AddTag(model, "Ambient")
end

local function patch(f: Instance, it, y: number)
	part(f, V(0.05, it.scale, it.scale * 0.8), CFrame.new(it.x, y + 0.02, it.z) * CFrame.Angles(0, rad(it.rot), 0) * DISC, if it.tone == 2 then PAL.grassDark else PAL.grassLight, M.Grass, { shape = "Cylinder", name = "Patch", shadow = false })
end

return { pebble = pebble, tree = tree, tuft = tuft, patch = patch }
