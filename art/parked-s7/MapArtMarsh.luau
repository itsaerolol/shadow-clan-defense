-- Bamboo Marsh art (m6-spec 4.3): banks and isles over shallow water, a plank walkway on posts,
-- bamboo groves and fences, teal-grey rocks, reeds, lily pads, a teal cliff ring, gate wings and
-- pad docks, and map 1's shrine, torii and portal (dead reeds in place of the scorch). Parts only.
-- Dressing positions come from shared/mapart/bamboo_marsh (generated, Random(6)).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapArt = require(script.Parent.MapArt)
local Dressing = require(ReplicatedStorage.Shared.mapart.bamboo_marsh)

local K = MapArt.kit
local part, folder, DISC, PAL, BUILD = K.part, K.folder, K.DISC, K.PAL, K.BUILD
local C = Color3.fromRGB
local M = Enum.Material
local V = Vector3.new
local rad = math.rad

local Marsh = {}

local COL = {
	moss = C(86, 150, 78),
	reedPatch = C(110, 168, 96),
	mud = C(96, 110, 84),
	water = C(70, 170, 190),
	floor = C(60, 96, 96),
	plank = C(170, 128, 86),
	seam = C(92, 66, 44),
	rope = C(38, 34, 30),
	stalk = C(148, 190, 84),
	leaf = C(120, 176, 72),
	rock1 = C(104, 140, 150),
	rock2 = C(86, 120, 132),
	reed = C(140, 180, 90),
	lily = C(70, 150, 80),
	flower = C(240, 200, 210),
	cliffA = C(98, 132, 140),
	cliffB = C(112, 140, 146),
	cliffTop = C(84, 112, 118),
}
Marsh.COL = COL

local PLANK_W, POST_STEP, POST_SIDE = 7, 8, 3.7

-- ── Ground: water, floor, banks, isles, mud rims ───────────────────────────
local function ground(f: Instance, data: any, y: number)
	local b = data.bounds
	local cx, cz = (b.minX + b.maxX) / 2, (b.minZ + b.maxZ) / 2
	part(f, V(140, 0.4, 160), CFrame.new(cx, y - 0.6, cz), COL.water, M.Glass, { name = "Water", transparency = 0.5, shadow = false })
	part(f, V(190, 1, 210), CFrame.new(cx, y - 2.4, cz), COL.floor, M.Mud, { name = "Floor", collide = true, query = true, shadow = false })
	for i, sh in data.ground.allow do
		if sh.kind == "rect" then
			local sx, sz = sh.maxX - sh.minX, sh.maxZ - sh.minZ
			local c = V((sh.minX + sh.maxX) / 2, 0, (sh.minZ + sh.maxZ) / 2)
			part(f, V(sx, 2, sz), CFrame.new(c.X, y - 1, c.Z), COL.moss, M.Grass, { name = "Land" .. i, collide = true, query = true, shadow = false })
			part(f, V(sx + 3, 1.7, sz + 3), CFrame.new(c.X, y - 1.0, c.Z), COL.mud, M.Mud, { name = "Rim", shadow = false })
		else
			part(f, V(2, sh.r * 2, sh.r * 2), CFrame.new(sh.x, y - 1, sh.z) * DISC, COL.moss, M.Grass, { shape = "Cylinder", name = "Land" .. i, collide = true, query = true, shadow = false })
			part(f, V(1.7, sh.r * 2 + 3, sh.r * 2 + 3), CFrame.new(sh.x, y - 1.0, sh.z) * DISC, COL.mud, M.Mud, { shape = "Cylinder", name = "Rim", shadow = false })
		end
	end
	-- The hero wades: the baseplate (Y 0) would hold him on the water's surface.
	local base = workspace:FindFirstChild("Baseplate")
	if base and base:IsA("BasePart") then
		base.Transparency = 1
		base.CanCollide = false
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

-- ── Walkway ────────────────────────────────────────────────────────────────
local function onLand(data: any, x: number, z: number): boolean
	for _, sh in data.ground.allow do
		if sh.kind == "rect" and x >= sh.minX and x <= sh.maxX and z >= sh.minZ and z <= sh.maxZ then
			return true
		end
	end
	return false
end

local function walkway(f: Instance, data: any, pts: { Vector3 }, y: number)
	local top = y + 0.12
	for i = 2, #pts do
		local a, b = pts[i - 1], pts[i]
		local len = (b - a).Magnitude
		local u = (b - a).Unit
		local look = CFrame.lookAt(V((a.X + b.X) / 2, top - 0.2, (a.Z + b.Z) / 2), V(b.X, top - 0.2, b.Z))
		part(f, V(PLANK_W, 0.4, len), look, COL.plank, M.WoodPlanks, { name = "Walkway", collide = true, shadow = false })
		-- Seams on the first and last 12 studs.
		for s = 4, 12, 4 do
			for _, d in { s, len - s } do
				if d > 0 and d < len then
					local p = a + u * d
					part(f, V(PLANK_W + 0.02, 0.05, 0.1), CFrame.lookAt(V(p.X, top + 0.01, p.Z), V(p.X + u.X, top + 0.01, p.Z + u.Z)), COL.seam, M.Wood, { name = "Seam", shadow = false })
				end
			end
		end
		-- Gaps for the gates on this leg (their bases stand where posts would).
		local gaps = {}
		for _, g in data.gates do
			local t = (V(g.pos.X, a.Y, g.pos.Z) - a):Dot(u)
			local off = ((a + u * t) - V(g.pos.X, a.Y, g.pos.Z)).Magnitude
			if t > 0 and t < len and off < 1 then
				table.insert(gaps, t)
			end
		end
		local function free(d: number): boolean
			for _, t in gaps do
				if math.abs(d - t) < 7 then
					return false
				end
			end
			return d > 2.5 and d < len - 2.5
		end
		local side = V(-u.Z, 0, u.X)
		for _, sgn in { -1, 1 } do
			-- Posts every 8 studs, and a rope rail along each run of posts between gaps.
			local runStart: number? = nil
			local last = 0
			local d = 4
			local function rail(d0: number, d1: number)
				if d1 - d0 < 4 then
					return
				end
				local p0 = a + u * d0 + side * sgn * POST_SIDE
				local p1 = a + u * d1 + side * sgn * POST_SIDE
				local mid = (p0 + p1) / 2
				part(f, V(0.2, 0.2, d1 - d0), CFrame.lookAt(V(mid.X, top + 1.25, mid.Z), V(p1.X, top + 1.25, p1.Z)), COL.rope, M.Fabric, { name = "Rail", shadow = false })
			end
			while d < len do
				if free(d) then
					local p = a + u * d + side * sgn * POST_SIDE
					part(f, V(0.6, 2.4, 0.6), CFrame.new(p.X, top + 0.2, p.Z), COL.plank, M.Wood, { name = "Post", shadow = false })
					runStart = runStart or d
					last = d
				elseif runStart then
					rail(runStart, last)
					runStart = nil
				end
				d += POST_STEP
			end
			if runStart then
				rail(runStart, last)
			end
		end
		-- Over land: an edge band under the planks.
		local landA, landB = onLand(data, a.X, a.Z), onLand(data, b.X, b.Z)
		if landA or landB then
			-- The part of the leg over land: walk in from the land end until the water starts.
			local from, to = 0, 0
			local step = 1
			if landA then
				while to < len and onLand(data, a.X + u.X * to, a.Z + u.Z * to) do
					to += step
				end
			else
				from = len
				while from > 0 and onLand(data, a.X + u.X * from, a.Z + u.Z * from) do
					from -= step
				end
				from, to = from, len
			end
			local l = to - from
			if l > 1 then
				local p = a + u * ((from + to) / 2)
				part(f, V(PLANK_W + 1.4, 0.3, l), CFrame.lookAt(V(p.X, y + 0.02, p.Z), V(p.X + u.X, y + 0.02, p.Z + u.Z)), COL.mud, M.Mud, { name = "WalkEdge", shadow = false })
			end
		end
	end
	-- Corner decks.
	for i = 2, #pts - 1 do
		local p = pts[i]
		part(f, V(8, 0.4, 8), CFrame.new(p.X, top - 0.19, p.Z), COL.plank, M.WoodPlanks, { name = "CornerDeck", collide = true, shadow = false })
	end
end

-- ── Dressing ───────────────────────────────────────────────────────────────
local function grove(f: Instance, it, y: number)
	local rng = Random.new(math.floor(it.x * 13 + it.z * 7))
	if it.mound then
		part(f, V(2, 9, 9), CFrame.new(it.x, y - 0.9, it.z) * DISC, COL.mud, M.Mud, { shape = "Cylinder", name = "Mound", shadow = false })
	end
	for k = 1, it.stalks or 8 do
		local a = rad(k * (360 / (it.stalks or 8)) + rng:NextNumber(-20, 20))
		local r = rng:NextNumber(0.6, 2.6)
		local h = rng:NextNumber(22, 30)
		local base = V(it.x + math.cos(a) * r, y, it.z + math.sin(a) * r)
		local tilt = CFrame.Angles(rad(rng:NextNumber(2, 5)) * (if k % 2 == 0 then 1 else -1), rad(rng:NextNumber(0, 360)), rad(rng:NextNumber(2, 5)))
		local root = CFrame.new(base) * tilt
		part(f, V(h, 0.5, 0.5), root * CFrame.new(0, h / 2, 0) * DISC, COL.stalk, M.SmoothPlastic, { shape = "Cylinder", name = "Stalk", shadow = false })
		part(f, V(3.2, 0.7, 4.2), root * CFrame.new(0, h - 0.4, 0) * CFrame.Angles(rad(rng:NextNumber(-15, 15)), rad(rng:NextNumber(0, 360)), rad(rng:NextNumber(-20, 20))), COL.leaf, M.LeafyGrass, { kind = "Wedge", name = "Leaves", shadow = true })
	end
end

local function lily(f: Instance, it, y: number)
	local s = it.scale
	local pad = part(f, V(0.1, s, s), CFrame.new(it.x, y - 0.33, it.z) * CFrame.Angles(0, rad(it.rot), 0) * DISC, COL.lily, M.SmoothPlastic, { shape = "Cylinder", name = "Lily", shadow = false })
	if it.flower then
		part(f, V(0.8, 0.8, 0.8), pad.CFrame * CFrame.new(0.3, 0, 0), COL.flower, M.SmoothPlastic, { shape = "Ball", name = "Flower", shadow = false })
	end
end

local function patch(f: Instance, it, y: number)
	part(f, V(0.05, it.scale, it.scale * 0.8), CFrame.new(it.x, y + 0.02, it.z) * CFrame.Angles(0, rad(it.rot), 0) * DISC, COL.reedPatch, M.Grass, { shape = "Cylinder", name = "Patch", shadow = false })
end

local function dressing(f: Instance, y: number)
	for _, src in Dressing.items do
		local it = table.clone(src)
		if it.kind == "grove" then
			grove(f, it, y)
		elseif it.kind == "lily" then
			lily(f, it, y)
		elseif it.kind == "patch" then
			patch(f, it, y)
		elseif it.kind == "boulder" or it.kind == "pebble" then
			it.colors = { COL.rock1, COL.rock2 }
			if it.water then
				it.y = y - 1.4 -- stepping stones stand in the water
			end
			BUILD[it.kind](f, it, y)
		elseif it.kind == "tuft" then
			it.color = COL.reed
			BUILD.tuft(f, it, y)
		elseif it.kind == "fence" then
			BUILD.fence(f, it, y)
		end
	end
end

-- Gate wings and pad docks. One bamboo wing per gate, on the side away from its pads: each gate's
-- pads stand right behind it on the other side (4.2), where a wing would cut into them.
local function gateDressing(f: Instance, data: any, y: number)
	for _, g in data.gates do
		local padSide = if g.fortifyPad.Z > g.pos.Z then 1 else -1
		local z = g.pos.Z - padSide * 6.75
		BUILD.fence(f, { x = g.pos.X, z = z, rot = 90, scale = 2.5, style = "bamboo" }, y)
		for _, p in { g.fortifyPad, g.rebuildPad } do
			part(f, V(10, 0.3, 10), CFrame.new(p.X, y - 0.13, p.Z), COL.plank, M.WoodPlanks, { name = "Dock", shadow = false })
		end
	end
end

-- Everything but the gates and pads (Map.luau builds those). Returns the hut Part and the counts.
function Marsh.build(parent: Instance, data: any, lanes: { any }, y: number)
	local stats = K.stats
	stats.parts, stats.shadows, stats.lights = 0, 0, 0
	local art = folder(parent, "Art")
	ground(folder(art, "Ground"), data, y)
	local pts = lanes[1].points
	walkway(folder(art, "Walkway"), data, pts, y)
	K.cliffs(folder(art, "Cliffs"), y, data.bounds, { COL.cliffA, COL.cliffB, COL.cliffTop })
	dressing(folder(art, "Dressing"), y)
	gateDressing(folder(art, "GateDressing"), data, y)
	-- Clan torii across the last leg, 11 studs before the shrine (map 1's spacing).
	local base = data.base.pos
	K.torii(folder(art, "Torii"), CFrame.lookAt(V(base.X, y, base.Z - 11), V(base.X, y, base.Z - 5)), 1, PAL.vermilion, M.SmoothPlastic, false)
	local hut = K.shrine(folder(art, "Shrine"), y, base)
	hut.Parent = parent
	K.portal(folder(art, "Portal"), pts, y, "reeds")
	return hut, stats
end

return Marsh
