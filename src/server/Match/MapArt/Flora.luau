-- Trees, grass tufts, ground patches and pebbles.
local M = Enum.Material
local rad = math.rad
local V = Vector3.new

local Common = require(script.Parent.Common)
local part, DISC, PAL = Common.part, Common.DISC, Common.PAL

local function pebble(f: Instance, it, y: number)
	local rng = Random.new(math.floor(it.x * 31 + it.z * 17))
	local s = it.scale
	part(f, V(s, s * 0.8, s * 0.9), CFrame.new(it.x, y + s * 0.2, it.z) * CFrame.Angles(rad(rng:NextNumber(0, 360)), rad(it.rot), rad(rng:NextNumber(0, 360))), if rng:NextNumber() < 0.3 then (it.colors and it.colors[2] or PAL.rock2) else (it.colors and it.colors[1] or PAL.rock1), M.SmoothPlastic, { name = "Pebble", shadow = false })
end

local function tree(f: Instance, it, y: number)
	local rng = Random.new(math.floor(it.x * 11 + it.z * 3))
	local s = it.scale
	local base = CFrame.new(it.x, y, it.z) * CFrame.Angles(0, rad(it.rot), 0)
	local t1 = part(f, V(1.6, 5, 1.6) * s, base * CFrame.new(0, 2.5 * s, 0), PAL.trunk, M.Wood, { name = "Trunk", collide = true })
	local t2 = part(f, V(1.3, 4, 1.3) * s, t1.CFrame * CFrame.new(0, 2.5 * s, 0) * CFrame.Angles(0, 0, rad(12)) * CFrame.new(0, 2 * s, 0), PAL.trunk, M.Wood, { name = "Trunk" })
	local t3 = part(f, V(1.0, 3.5, 1.0) * s, t2.CFrame * CFrame.new(0, 2 * s, 0) * CFrame.Angles(0, 0, rad(-22)) * CFrame.new(0, 1.75 * s, 0), PAL.trunk, M.Wood, { name = "Trunk" })
	local top = t3.CFrame * CFrame.new(0, 1.75 * s, 0)
	if it.kind == "pine" then
		-- Japanese black pine: three flat cloud layers.
		for k, d in { 7, 5.5, 4 } do
			local off = top * CFrame.new(rng:NextNumber(-1.5, 1.5), (k - 1) * 1.4 - 1, rng:NextNumber(-1.5, 1.5))
			part(f, V(0.9, d * s, d * s), CFrame.new(off.Position) * DISC, PAL.pine, M.LeafyGrass, { shape = "Cylinder", name = "PineLayer", shadow = true })
		end
		return
	end
	for k = 1, 2 do
		local b = part(f, V(0.7, 4, 0.7) * s, top * CFrame.Angles(0, rad(k * 160), 0) * CFrame.Angles(rad(rng:NextNumber(50, 65)), 0, 0) * CFrame.new(0, 2 * s, 0), PAL.trunk, M.Wood, { name = "Branch" })
		b.CastShadow = false
	end
	for k = 1, 6 do
		local d = rng:NextNumber(5, 9) * s
		local off = top * CFrame.new(rng:NextNumber(-3, 3) * s, rng:NextNumber(0, 3) * s, rng:NextNumber(-3, 3) * s)
		part(f, V(d, d, d), CFrame.new(off.Position), if k <= 2 then PAL.leafShade else PAL.leafSun, M.LeafyGrass, { shape = "Ball", name = "Leaves" })
	end
end

local function tuft(f: Instance, it, y: number)
	local rng = Random.new(math.floor(it.x * 23 + it.z * 29))
	local base = CFrame.new(it.x, y, it.z) * CFrame.Angles(0, rad(it.rot), 0)
	for k = 1, 5 do
		local h = rng:NextNumber(1.2, 2) * it.scale
		part(f, V(0.15, h, 0.5), base * CFrame.Angles(0, rad(k * 72), 0) * CFrame.Angles(rad(rng:NextNumber(10, 25)), 0, 0) * CFrame.new(0, h / 2, 0), it.color or PAL.tuft, M.SmoothPlastic, { kind = "Wedge", name = "Tuft", shadow = false })
	end
end

local function patch(f: Instance, it, y: number)
	part(f, V(0.05, it.scale, it.scale * 0.8), CFrame.new(it.x, y + 0.02, it.z) * CFrame.Angles(0, rad(it.rot), 0) * DISC, if it.tone == 2 then PAL.grassDark else PAL.grassLight, M.Grass, { shape = "Cylinder", name = "Patch", shadow = false })
end

return { pebble = pebble, tree = tree, tuft = tuft, patch = patch }
