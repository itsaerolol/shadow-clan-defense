-- Bamboo Marsh art (world-pass-spec 6.1 C1, m6-spec 4.3): banks and isles over shallow water,
-- mud rims, teal-grey rocks and stepping stones, reeds, lily pads, plank jetties, water glints,
-- a teal cliff ring, gate wings, and map 1's torii, shrine and portal (dead reeds in place of the
-- scorch). Parts only. Ground and water follow the map data. Dressing positions come from
-- shared/mapart/bamboo_marsh (art/studio-world/gen_marsh_art.py).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dressing = require(ReplicatedStorage.Shared.mapart.bamboo_marsh)
local Placement = require(ReplicatedStorage.Shared.Placement)
local Common = require(script.Parent.Common)
local Flora = require(script.Parent.Flora)
local Clan = require(script.Parent.Clan)
local ArtLane = require(script.Parent.ArtLane)

local part, folder, DISC, PAL = Common.part, Common.folder, Common.DISC, Common.PAL
local C = Color3.fromRGB
local M = Enum.Material
local V = Vector3.new
local rad = math.rad

local COL = {
	moss = C(86, 150, 78),
	reedPatch = C(110, 168, 96),
	mud = C(96, 110, 84),
	water = C(70, 170, 190),
	floor = C(60, 96, 96),
	plank = C(170, 128, 86),
	seam = C(92, 66, 44),
	rock1 = C(104, 140, 150),
	rock2 = C(86, 120, 132),
	reed = C(140, 180, 90),
	lily = C(70, 150, 80),
	flower = C(240, 200, 210),
	glint = C(180, 226, 232),
	cliffA = C(98, 132, 140),
	cliffB = C(112, 140, 146),
	cliffTop = C(84, 112, 118),
}

-- Heights from the ground line. The bed is 1.5 under it, so the hero wades and can step back out
-- over the rim.
local WATER_TOP, BED_TOP, RIM_TOP = -0.4, -1.5, -0.15
local TORII_BACK = 5 -- studs before the shrine, along the lane
local BANK_OVER = 10 -- banks run past the bounds to the cliffs

local Marsh = {}

local function overLand(data: any, x: number, z: number): boolean
	for _, sh in data.ground.allow do
		if Placement.inShape(Vector2.new(x, z), sh) then
			return true
		end
	end
	return false
end

local function hideBase()
	local base = workspace:FindFirstChild("Baseplate")
	if base and base:IsA("BasePart") then
		base.Transparency = 1
		base.CanCollide = false -- it would hold the hero on the water's surface
		for _, t in base:GetChildren() do
			if t:IsA("Texture") or t:IsA("Decal") then
				t:Destroy()
			end
		end
	end
	for _, s in workspace:GetChildren() do
		if s:IsA("SpawnLocation") then
			s.Transparency = 1
			for _, t in s:GetChildren() do
				if t:IsA("Decal") then
					t:Destroy()
				end
			end
		end
	end
end

-- ── Ground: water, bed, banks, isles, mud rims ─────────────────────────────
local function ground(f: Instance, data: any, y: number)
	hideBase()
	local b = data.bounds
	local cx, cz = (b.minX + b.maxX) / 2, (b.minZ + b.maxZ) / 2
	local w, l = b.maxX - b.minX + 44, b.maxZ - b.minZ + 44
	part(f, V(w, 0.4, l), CFrame.new(cx, y + WATER_TOP - 0.2, cz), COL.water, M.Glass, { name = "Water", transparency = 0.5, shadow = false, query = true })
	part(f, V(w, 1, l), CFrame.new(cx, y + BED_TOP - 0.5, cz), COL.floor, M.Mud, { name = "Bed", collide = true, query = true, shadow = false })
	for i, sh in data.ground.allow do
		if sh.kind == "rect" then
			local x0 = if sh.minX <= b.minX then sh.minX - BANK_OVER else sh.minX
			local x1 = if sh.maxX >= b.maxX then sh.maxX + BANK_OVER else sh.maxX
			local z0 = if sh.minZ <= b.minZ then sh.minZ - BANK_OVER else sh.minZ
			local z1 = if sh.maxZ >= b.maxZ then sh.maxZ + BANK_OVER else sh.maxZ
			local mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
			part(f, V(x1 - x0, 2, z1 - z0), CFrame.new(mx, y - 1, mz), COL.moss, M.Grass, { name = "Land" .. i, collide = true, query = true, shadow = false })
			part(f, V(x1 - x0 + 3, 1.7, z1 - z0 + 3), CFrame.new(mx, y + RIM_TOP - 0.85, mz), COL.mud, M.Mud, { name = "Rim", collide = true, shadow = false })
		else
			part(f, V(2, sh.r * 2, sh.r * 2), CFrame.new(sh.x, y - 1, sh.z) * DISC, COL.moss, M.Grass, { shape = "Cylinder", name = "Land" .. i, collide = true, query = true, shadow = false })
			part(f, V(1.7, sh.r * 2 + 3, sh.r * 2 + 3), CFrame.new(sh.x, y + RIM_TOP - 0.85, sh.z) * DISC, COL.mud, M.Mud, { shape = "Cylinder", name = "Rim", collide = true, shadow = false })
		end
	end
end

-- ── Dressing ───────────────────────────────────────────────────────────────
local function group(f: Instance, name: string, pivot: Vector3): Model
	local m = Instance.new("Model")
	m.Name = name
	m.WorldPivot = CFrame.new(pivot)
	m.Parent = f
	return m
end

local function reed(f: Instance, data: any, it: any, y: number)
	local root = if overLand(data, it.x, it.z) then y else y - 0.5
	local m = group(f, "Reed", V(it.x, root, it.z))
	it.color = COL.reed
	Flora.tuft(m, it, root)
	ArtLane.ambient(m, "reed")
end

local function lily(f: Instance, it: any, y: number)
	local s = it.scale
	local top = y + WATER_TOP + 0.07
	local m = group(f, "Lily", V(it.x, top, it.z))
	local pad = part(m, V(0.1, s, s), CFrame.new(it.x, top, it.z) * CFrame.Angles(0, rad(it.rot), 0) * DISC, COL.lily, M.SmoothPlastic, { shape = "Cylinder", name = "Pad", shadow = false })
	if it.flower then
		part(m, V(0.8, 0.8, 0.8), pad.CFrame * CFrame.new(0.3, 0, 0), COL.flower, M.SmoothPlastic, { shape = "Ball", name = "Flower", shadow = false })
	end
	ArtLane.ambient(m, "lily")
end

-- A plank jetty from a bank edge out over the water, `len` studs along `rot` (degrees, 0 = +X).
local function dock(f: Instance, it: any, y: number)
	local dir = V(math.cos(rad(it.rot)), 0, math.sin(rad(it.rot)))
	local from = V(it.x, y, it.z)
	local cf = CFrame.lookAt(from, from + dir) -- -Z runs out along the jetty
	local len = it.len
	part(f, V(4, 0.3, len + 1), cf * CFrame.new(0, -0.09, -(len - 1) / 2), COL.plank, M.WoodPlanks, { name = "Deck", collide = true, query = true, shadow = false })
	for k = 1, 3 do
		part(f, V(4.02, 0.05, 0.1), cf * CFrame.new(0, 0.07, -k * len / 4), COL.seam, M.Wood, { name = "Seam", shadow = false })
	end
	for _, sx in { -1.9, 1.9 } do
		for _, along in { len * 0.5, len } do
			part(f, V(0.6, 2.2, 0.6), cf * CFrame.new(sx, -0.7, -along), COL.plank, M.Wood, { name = "Post", shadow = false })
		end
	end
end

local function dressing(f: Instance, data: any, y: number)
	for _, src in Dressing.items do
		local it = table.clone(src) :: any
		if it.kind == "boulder" then
			it.colors = { COL.rock1, COL.rock2 }
			if it.water then
				it.y = y + BED_TOP -- stepping stones stand on the bed
			end
			Common.boulder(f, it, y)
		elseif it.kind == "pebble" then
			it.colors = { COL.rock1, COL.rock2 }
			Flora.pebble(f, it, y)
		elseif it.kind == "tuft" then
			reed(f, data, it, y)
		elseif it.kind == "lily" then
			lily(f, it, y)
		elseif it.kind == "patch" then
			part(f, V(0.05, it.scale, it.scale * 0.8), CFrame.new(it.x, y + 0.02, it.z) * CFrame.Angles(0, rad(it.rot), 0) * DISC, COL.reedPatch, M.Grass, { shape = "Cylinder", name = "Patch", shadow = false })
		elseif it.kind == "dock" then
			dock(f, it, y)
		elseif it.kind == "glint" then
			local p = part(f, V(6, 0.02, 0.5), CFrame.new(it.x, y + WATER_TOP + 0.02, it.z) * CFrame.Angles(0, rad(it.rot), 0), COL.glint, M.SmoothPlastic, { name = "Glint", transparency = 0.8, shadow = false })
			ArtLane.ambient(p, "glint")
		end
	end
end

-- A short bamboo wing each side of a gate, over the water only (the isles are build ground).
local function wings(f: Instance, data: any, lanes: { any }, y: number)
	for _, g in data.gates do
		local points = lanes[1].points
		local dir = ArtLane.dirAt(points, g.pos)
		local side = V(-dir.Z, 0, dir.X)
		local rng = Random.new(math.floor(g.d))
		for _, sgn in { -1, 1 } do
			local first: Vector3? = nil
			local last: Vector3? = nil
			for off = 5.8, 9.5, 0.6 do
				local p = V(g.pos.X, y, g.pos.Z) + side * (sgn * off)
				if not overLand(data, p.X, p.Z) then
					local h = 4.1 + rng:NextNumber(-0.2, 0.2)
					part(f, V(h, 0.5, 0.5), CFrame.new(p.X, y + BED_TOP + h / 2, p.Z) * DISC, PAL.bamboo, M.SmoothPlastic, { shape = "Cylinder", name = "Stake", collide = true })
					first = first or p
					last = p
				end
			end
			if first and last then
				local mid = (first + last) / 2
				local len = (last - first).Magnitude + 0.6
				for _, h in { 0.8, 2.0 } do
					local at = V(mid.X, y + h, mid.Z)
					part(f, V(0.2, 0.2, len), CFrame.lookAt(at, at + side), PAL.tie, M.SmoothPlastic, { name = "Tie", shadow = false })
				end
			end
		end
	end
end

-- Everything but the gates (Map.luau builds those). Returns the hut Part.
function Marsh.build(parent: Instance, data: any, lanes: { any }, y: number): BasePart
	local art = folder(parent, "Art")
	ground(folder(art, "Ground"), data, y)
	local pts = lanes[1].points
	ArtLane.strip(folder(art, "Walkway"), pts, y + 0.12, 7, COL.plank, M.WoodPlanks, true)
	Common.cliffs(folder(art, "Cliffs"), y, data.bounds, { COL.cliffA, COL.cliffB, COL.cliffTop })
	dressing(folder(art, "Dressing"), data, y)
	wings(folder(art, "GateDressing"), data, lanes, y)
	local at, dir = ArtLane.pose(pts, ArtLane.length(pts) - TORII_BACK)
	local foot = V(at.X, y, at.Z)
	Clan.torii(folder(art, "Torii"), CFrame.lookAt(foot, foot + dir), 1, PAL.vermilion, M.SmoothPlastic, false)
	local hut = Clan.shrine(folder(art, "Shrine"), y, data.base.pos)
	Clan.portal(folder(art, "Portal"), pts, y, "reeds")
	return hut
end

return Marsh
