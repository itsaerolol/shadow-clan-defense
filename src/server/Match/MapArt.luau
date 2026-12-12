-- Map 1 art (m3-spec 4, art-direction 2.2 and 2.4): ground, path with rounded bends, chevrons,
-- cliff ring, dressing from MapArtData, torii, shrine yard and hut, oni portal, and the gates
-- with their fortify pieces, rubble and pads. Gameplay data (lane, pads, gates) is unchanged:
-- this only lays art on top. All dressing is anchored with CanTouch and CanQuery off;
-- CastShadow is off for anything under 2 studs tall.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local MapData = require(ReplicatedStorage.Shared.MapData)
local MapArtData = require(ReplicatedStorage.Shared.MapArtData)
local LightingData = require(ReplicatedStorage.Shared.LightingData)

local MapArt = {}

local C = Color3.fromRGB
local M = Enum.Material
local rad = math.rad
local V = Vector3.new

local PAL = {
	grass = C(58, 158, 52),
	grassLight = C(84, 178, 58),
	grassDark = C(40, 132, 50),
	tuft = C(120, 210, 60),
	path = C(196, 188, 170),
	pathEdge = C(150, 144, 132),
	chevron = C(70, 230, 255),
	rock1 = C(122, 144, 184),
	rock2 = C(98, 118, 160),
	-- Cliffs alternate blue-grey and grey blocks: all blue-grey read as sky in the top quarter
	-- (gap.py sky_frac 0.73, band to 0.693), all grey dropped it to 0.42 (band from 0.472).
	-- The mix scores 0.52 (pass 8).
	cliffBlue = C(112, 122, 148),
	cliffGrey = C(122, 126, 140),
	cliffTop = C(100, 104, 118),
	trunk = C(112, 74, 50),
	leafSun = C(150, 206, 60),
	leafShade = C(56, 136, 60),
	pine = C(44, 118, 66),
	fence = C(206, 160, 110),
	stake = C(214, 170, 120),
	bamboo = C(148, 168, 78),
	tie = C(38, 34, 30),
	stone = C(128, 132, 142),
	joint = C(92, 96, 108),
	plaster = C(236, 232, 222),
	door = C(74, 52, 40),
	iron = C(52, 54, 60),
	beam = C(60, 42, 34),
	roof = C(46, 50, 62),
	vermilion = C(206, 52, 40),
	black = C(34, 32, 36),
	yard = C(214, 204, 184),
	frame = C(60, 44, 36),
	paper = C(246, 240, 224),
	lanternGlow = C(255, 214, 150),
	gold = C(232, 186, 60),
	charcoal = C(44, 40, 48),
	bone = C(226, 214, 190),
	rift = C(150, 70, 220),
	riftBack = C(60, 20, 100),
	scorch = C(50, 44, 58),
	shard = C(70, 40, 110),
}

local stats = { parts = 0, shadows = 0, lights = 0 }

-- One anchored Part. opts: shape ("Ball" | "Cylinder"), kind ("Part" | "Wedge" | "CornerWedge"),
-- collide (hero collision), shadow (force on or off), transparency, name.
local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, opts: { [string]: any }?): BasePart
	opts = opts or {}
	local p: BasePart
	if opts.kind == "Wedge" then
		p = Instance.new("WedgePart")
	elseif opts.kind == "CornerWedge" then
		p = Instance.new("CornerWedgePart")
	else
		local q = Instance.new("Part")
		if opts.shape == "Ball" then
			q.Shape = Enum.PartType.Ball
		elseif opts.shape == "Cylinder" then
			q.Shape = Enum.PartType.Cylinder
		end
		p = q
	end
	p.Name = opts.name or "Art"
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = opts.collide == true
	p.CanTouch = false
	p.CanQuery = opts.query == true
	if opts.transparency then
		p.Transparency = opts.transparency
	end
	-- Tall things cast shadows, small things do not (art-direction 2.3, m3-spec 4.5).
	local tall = math.max(size.X, size.Y, size.Z) >= 2 and (size.Y >= 2 or opts.shape == "Ball")
	if opts.shadow ~= nil then
		tall = opts.shadow
	end
	p.CastShadow = tall
	p.Parent = parent
	stats.parts += 1
	if tall then
		stats.shadows += 1
	end
	return p
end

local function light(parent: Instance, color: Color3, range: number, brightness: number): PointLight
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
	stats.lights += 1
	return l
end

local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local DISC = CFrame.Angles(0, 0, rad(90)) -- a Cylinder lying flat (its axis turned to Y)

-- ── Lighting ───────────────────────────────────────────────────────────────
function MapArt.applyLighting(name: string?)
	local d = LightingData[name or "map1"]
	for k, v in d.lighting do
		(Lighting :: any)[k] = v
	end
	for k, v in d.style do
		pcall(function()
			(Lighting :: any)[k] = if k == "LightingStyle" then (Enum :: any).LightingStyle[v] else v
		end)
	end
	local function one(class: string): Instance
		local o = Lighting:FindFirstChildOfClass(class)
		if not o then
			o = Instance.new(class)
			o.Parent = Lighting
		end
		return o
	end
	for k, v in d.atmosphere do
		(one("Atmosphere") :: any)[k] = v
	end
	for k, v in d.sky do
		(one("Sky") :: any)[k] = v
	end
	for k, v in d.colorCorrection do
		(one("ColorCorrectionEffect") :: any)[k] = v
	end
	for k, v in d.bloom do
		(one("BloomEffect") :: any)[k] = v
	end
	for k, v in d.sunRays do
		(one("SunRaysEffect") :: any)[k] = v
	end
	-- No depth of field in a match (art-direction 2.2).
	for _, c in Lighting:GetChildren() do
		if c:IsA("DepthOfFieldEffect") then
			c.Enabled = false
		end
	end
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	for k, v in d.clouds do
		(clouds :: any)[k] = v
	end
	clouds.Parent = workspace.Terrain
end

-- ── Ground ─────────────────────────────────────────────────────────────────
local function ground(f: Instance, y: number)
	part(f, V(200, 4, 220), CFrame.new(-10, y - 2, -30), PAL.grass, M.Grass, { name = "Plateau", collide = true, shadow = false, query = true })
	-- The old grey baseplate and spawn pad stay for collision and spawning, out of sight.
	local base = workspace:FindFirstChild("Baseplate")
	if base and base:IsA("BasePart") then
		base.Transparency = 1
		base.CanCollide = true -- Bamboo Marsh turns it off so the hero wades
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

-- ── Path ───────────────────────────────────────────────────────────────────
-- Straight runs between rounded bends. Each bend is a radius 4 fillet of 5 short runs; the
-- gameplay polyline stays sharp (gap at the corner 1.66 studs, inside the half width). M3-4.
local PATH_W, EDGE_W, FILLET_R, FILLET_RUNS = 7, 8, 4, 5
local function run(f: Instance, a: Vector3, b: Vector3, y: number, width: number?)
	local len = (b - a).Magnitude
	if len < 0.05 then
		return
	end
	local mid = (a + b) / 2
	local look = CFrame.lookAt(V(mid.X, y, mid.Z), V(b.X, y, b.Z))
	local w = width or PATH_W
	part(f, V(w, 0.3, len + 0.6), look * CFrame.new(0, 0.12 - 0.15, 0), PAL.path, M.Cobblestone, { name = "Path" })
	part(f, V(w + 1, 0.3, len + 0.8), look * CFrame.new(0, 0.06 - 0.15, 0), PAL.pathEdge, M.Slate, { name = "PathEdge" })
end

local function path(f: Instance, pts: { Vector3 }, y: number)
	local n = #pts
	local starts, ends = {}, {}
	for i = 1, n do
		starts[i], ends[i] = pts[i], pts[i]
	end
	local arcs = {}
	for i = 2, n - 1 do
		local a, b, c = pts[i - 1], pts[i], pts[i + 1]
		local u1, u2 = (b - a).Unit, (c - b).Unit
		local turn = math.acos(math.clamp(u1:Dot(u2), -1, 1))
		local t = FILLET_R * math.tan(turn / 2)
		local p1, p2 = b - u1 * t, b + u2 * t
		ends[i] = p1 -- the leg into this bend stops at p1
		starts[i] = p2 -- the leg out of it starts at p2
		local side = if u1:Cross(u2).Y > 0 then 1 else -1
		local normal = V(-u1.Z, 0, u1.X) * -side -- towards the inside of the turn
		local centre = p1 + normal * FILLET_R
		local arc = {}
		for k = 0, FILLET_RUNS do
			local frac = k / FILLET_RUNS
			-- rotate (p1 - centre) about Y by frac * turn, the way the lane turns
			local r0 = p1 - centre
			local ang = -side * turn * frac
			local cs, sn = math.cos(ang), math.sin(ang)
			table.insert(arc, centre + V(r0.X * cs - r0.Z * sn, 0, r0.X * sn + r0.Z * cs))
		end
		arcs[i] = arc
	end
	for i = 2, n do
		run(f, starts[i - 1], ends[i], y)
		local arc = arcs[i]
		if arc then
			for k = 2, #arc do
				run(f, arc[k - 1], arc[k], y)
			end
		end
	end
	-- Entry and exit widen to 10 for the last 8 studs (portal and shrine).
	local u0 = (pts[2] - pts[1]).Unit
	run(f, pts[1], pts[1] + u0 * 8, y + 0.01, 10)
	local un = (pts[n] - pts[n - 1]).Unit
	run(f, pts[n] - un * 8, pts[n] + un * 2, y + 0.01, 10)
end

-- Chevron sets: 3 Neon Vs pointing along the lane (client pulses them, S9).
local function chevrons(f: Instance, pts: { Vector3 }, y: number)
	local function at(d: number): (Vector3, Vector3)
		local acc = 0
		for i = 2, #pts do
			local seg = (pts[i] - pts[i - 1]).Magnitude
			if acc + seg >= d then
				local u = (pts[i] - pts[i - 1]).Unit
				return pts[i - 1] + u * (d - acc), u
			end
			acc += seg
		end
		return pts[#pts], (pts[#pts] - pts[#pts - 1]).Unit
	end
	local set = 0
	for _, d in { 20, 60, 77, 120, 142, 185 } do
		set += 1
		for k = 0, 2 do
			local p, u = at(d + k * 1.5)
			local look = CFrame.lookAt(V(p.X, y + 0.14, p.Z), V(p.X + u.X, y + 0.14, p.Z + u.Z))
			for _, s in { -1, 1 } do
				local c = part(f, V(0.5, 0.05, 2.6), look * CFrame.Angles(0, rad(35 * s), 0) * CFrame.new(0, 0, 1.1), PAL.chevron, M.Neon, { name = "Chevron", shadow = false })
				c:SetAttribute("Set", set)
				c:SetAttribute("Step", k)
			end
		end
	end
end

-- ── Cliff ring ─────────────────────────────────────────────────────────────
local function cliffs(f: Instance, y: number, bounds: any?, tones: { Color3 }?)
	local rng = Random.new(7)
	local b = bounds or Config.PLACE.bounds
	local blue, grey, top = PAL.cliffBlue, PAL.cliffGrey, PAL.cliffTop
	if tones then
		blue, grey, top = tones[1], tones[2], tones[3]
	end
	local x0, x1, z0, z1 = b.minX - 8, b.maxX + 8, b.minZ - 8, b.maxZ + 8
	-- Each side: inner face on the ring line, blocks stepping along it, overlapping 25%.
	local sides = {
		{ a = V(x0, 0, z0), b = V(x1, 0, z0), out = V(0, 0, -1) },
		{ a = V(x1, 0, z0), b = V(x1, 0, z1), out = V(1, 0, 0) },
		{ a = V(x1, 0, z1), b = V(x0, 0, z1), out = V(0, 0, 1) },
		{ a = V(x0, 0, z1), b = V(x0, 0, z0), out = V(-1, 0, 0) },
	}
	local blocks = 0
	for si, s in sides do
		local len = (s.b - s.a).Magnitude
		local u = (s.b - s.a).Unit
		local d = -6
		while d < len + 6 do
			local w = rng:NextNumber(20, 30)
			local h = rng:NextNumber(24, 40)
			-- The near side (behind the evaluation camera) stays lower so it never fills the view.
			if si == 3 then
				h = rng:NextNumber(12, 18)
			end
			local depth = rng:NextNumber(14, 20)
			local p = s.a + u * (d + w / 2) + s.out * (depth / 2)
			local face = CFrame.lookAt(V(p.X, y + h / 2 - 2, p.Z), V(p.X, y + h / 2 - 2, p.Z) - s.out)
			local tilt = CFrame.Angles(rad(-rng:NextNumber(4, 12)), rad(rng:NextNumber(-6, 6)), rad(rng:NextNumber(-4, 4)))
			blocks += 1
			local tone = if blocks % 2 == 0 then grey else blue
			local core = part(f, V(w, h, depth), face * tilt, tone, M.SmoothPlastic, { name = "Cliff", collide = true })
			-- A wedge on top breaks the skyline.
			local ww = w * rng:NextNumber(0.5, 0.8)
			part(f, V(ww, h * rng:NextNumber(0.2, 0.35), depth * 0.8), core.CFrame * CFrame.new(rng:NextNumber(-w / 4, w / 4), h / 2 + h * 0.12, 0) * CFrame.Angles(0, rad(rng:NextNumber(-30, 30)), 0), top, M.SmoothPlastic, { kind = "Wedge", name = "CliffTop" })
			d += w * 0.75
		end
	end
end

-- ── Dressing ───────────────────────────────────────────────────────────────
local function boulder(f: Instance, it, y: number)
	local rng = Random.new(math.floor(it.x * 13 + it.z * 7))
	local s = it.scale
	-- `it.colors` = { tone 1, tone 2 } lets another map tint its rocks (Bamboo Marsh teal-grey).
	local r1, r2 = PAL.rock1, PAL.rock2
	if it.colors then
		r1, r2 = it.colors[1], it.colors[2]
	end
	local tone = if it.tone == 2 then r2 else r1
	local base = CFrame.new(it.x, (it.y or y) + s * 0.22, it.z) * CFrame.Angles(0, rad(it.rot), 0)
	local core = part(f, V(s, s * 0.7, s * 0.85), base * CFrame.Angles(rad(rng:NextNumber(10, 20)), 0, rad(rng:NextNumber(-12, 12))), tone, M.SmoothPlastic, { name = "Boulder", collide = s * 0.7 > 2 })
	for k = 1, 3 do
		local kind = if k == 3 then "CornerWedge" else "Wedge"
		local ws = s * rng:NextNumber(0.45, 0.7)
		local off = V(rng:NextNumber(-0.4, 0.4) * s, rng:NextNumber(-0.1, 0.25) * s, rng:NextNumber(-0.4, 0.4) * s)
		part(f, V(ws, ws * 0.8, ws), core.CFrame * CFrame.new(off) * CFrame.Angles(rad(rng:NextNumber(-25, 25)), rad(rng:NextNumber(20, 50) * (if k % 2 == 0 then 1 else -1)), rad(rng:NextNumber(-20, 20))), if k == 2 then (if tone == r1 then r2 else r1) else tone, M.SmoothPlastic, { kind = kind, name = "BoulderFacet" })
	end
	if it.moss then
		part(f, V(s * 0.7, 0.4, s * 0.6), core.CFrame * CFrame.new(0, s * 0.35 + 0.15, 0), PAL.grass, M.Grass, { name = "Moss", shadow = false })
	end
end

local function ledge(f: Instance, it, y: number)
	local base = CFrame.new(it.x, y + 1.2, it.z) * CFrame.Angles(0, rad(it.rot), 0)
	local slab = part(f, V(10, 3, 12), base * CFrame.Angles(rad(4), 0, rad(-3)), PAL.rock1, M.SmoothPlastic, { name = "Ledge", collide = true })
	part(f, V(9.4, 0.5, 11.2), slab.CFrame * CFrame.new(0, 1.6, 0), PAL.grass, M.Grass, { name = "LedgeGrass", shadow = false })
	part(f, V(5, 2.4, 6), slab.CFrame * CFrame.new(3, -0.4, -3) * CFrame.Angles(0, rad(30), 0), PAL.rock2, M.SmoothPlastic, { kind = "Wedge", name = "LedgeFacet" })
end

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

local function fence(f: Instance, it, y: number)
	local rng = Random.new(math.floor(it.x * 5 + it.z * 19))
	local len = it.scale
	local rot = CFrame.new(it.x, y, it.z) * CFrame.Angles(0, rad(it.rot), 0)
	local style = it.style
	if style == "rail" then
		local n = math.floor(len / 4) + 1
		for k = 0, n - 1 do
			local x = (k / (n - 1) - 0.5) * len
			part(f, V(0.5, 3, 0.5), rot * CFrame.new(x, 1.5, 0) * CFrame.Angles(rad(rng:NextNumber(-6, 6)), 0, rad(rng:NextNumber(-6, 6))), PAL.fence, M.Wood, { name = "FencePost", collide = true })
			if k > 0 then
				for _, h in { 1.1, 2.3 } do
					part(f, V(len / (n - 1) + 0.2, 0.35, 0.3), rot * CFrame.new(x - len / (n - 1) / 2, h, 0) * CFrame.Angles(rad(rng:NextNumber(-3, 3)), 0, rad(rng:NextNumber(-2, 2))), PAL.fence, M.Wood, { name = "FenceRail", shadow = false })
				end
			end
		end
	elseif style == "picket" then
		local n = math.floor(len / 0.8)
		for k = 0, n - 1 do
			local x = (k / math.max(1, n - 1) - 0.5) * len
			part(f, V(0.4, 3.4, 0.25), rot * CFrame.new(x, 1.7, 0) * CFrame.Angles(0, 0, rad(rng:NextNumber(-3, 3))), PAL.fence, M.Wood, { name = "Picket", collide = true })
		end
		part(f, V(len, 0.3, 0.2), rot * CFrame.new(0, 2.2, 0.22), PAL.fence, M.Wood, { name = "FenceRail", shadow = false })
	elseif style == "bamboo" then
		local n = math.floor(len / 0.6)
		for k = 0, n - 1 do
			local x = (k / math.max(1, n - 1) - 0.5) * len
			local h = 3.2 + rng:NextNumber(-0.2, 0.2)
			part(f, V(h, 0.5, 0.5), rot * CFrame.new(x, h / 2, 0) * DISC, PAL.bamboo, M.SmoothPlastic, { shape = "Cylinder", name = "Bamboo", collide = true })
		end
		for _, h in { 1.0, 2.4 } do
			part(f, V(len + 0.2, 0.2, 0.2), rot * CFrame.new(0, h, 0.3), PAL.tie, M.SmoothPlastic, { name = "BambooTie", shadow = false })
		end
	else -- spike barricade
		part(f, V(len, 0.9, 0.9), rot * CFrame.new(0, 0.6, 0), PAL.trunk, M.Wood, { shape = "Cylinder", name = "Log", shadow = false })
		local n = 7
		for k = 0, n - 1 do
			local x = (k / (n - 1) - 0.5) * (len - 1)
			local lean = rng:NextNumber(40, 55) * (if k % 2 == 0 then 1 else -1)
			part(f, V(0.35, 5, 0.35), rot * CFrame.new(x, 1.4, 0) * CFrame.Angles(rad(lean), 0, 0), PAL.stake, M.Wood, { name = "Stake", collide = true })
		end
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

local BUILD = { boulder = boulder, ledge = ledge, pebble = pebble, tree = tree, pine = tree, fence = fence, tuft = tuft, patch = patch }

-- ── Roofs, torii, shrine, portal ───────────────────────────────────────────
-- Two wedges back to back with a ridge and upturned eave ends.
local function roof(f: Instance, cf: CFrame, width: number, depth: number, color: Color3, name: string?): { BasePart }
	local out = {}
	local h = 2.6
	-- A WedgePart is full height at its +Z edge: each half keeps that edge at the ridge.
	table.insert(out, part(f, V(width, h, depth / 2), cf * CFrame.new(0, h / 2, -depth / 4), color, M.Slate, { kind = "Wedge", name = name or "Roof" }))
	table.insert(out, part(f, V(width, h, depth / 2), cf * CFrame.new(0, h / 2, depth / 4) * CFrame.Angles(0, rad(180), 0), color, M.Slate, { kind = "Wedge", name = name or "Roof" }))
	table.insert(out, part(f, V(width, 0.8, 0.8), cf * CFrame.new(0, h, 0) * DISC * CFrame.Angles(0, 0, rad(-90)), color, M.Slate, { shape = "Cylinder", name = "Ridge" }))
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			table.insert(out, part(f, V(0.8, 0.5, 1.2), cf * CFrame.new(sx * width / 2, 0.3, sz * depth / 2) * CFrame.Angles(rad(20 * sz), 0, 0), color, M.Slate, { kind = "Wedge", name = "Eave", shadow = false }))
		end
	end
	return out
end

local function torii(f: Instance, cf: CFrame, scale: number, color: Color3, material: Enum.Material, broken: boolean?)
	local s = scale
	local spread = 6.5 * s
	for _, sx in { -1, 1 } do
		local pcf = cf * CFrame.new(sx * spread, 5.5 * s, 0) * CFrame.Angles(0, 0, rad(3 * sx))
		if broken and sx == 1 then
			-- One pillar cracked: two pieces with a 6 degree offset.
			part(f, V(5.5 * s, 1.3 * s, 1.3 * s), (cf * CFrame.new(spread, 2.75 * s, 0)) * DISC, color, material, { shape = "Cylinder", name = "Pillar", collide = true })
			part(f, V(5.3 * s, 1.3 * s, 1.3 * s), (cf * CFrame.new(spread + 0.2, 8.3 * s, 0) * CFrame.Angles(0, 0, rad(6))) * DISC, color, material, { shape = "Cylinder", name = "Pillar" })
		else
			part(f, V(11 * s, 1.3 * s, 1.3 * s), pcf * DISC, color, material, { shape = "Cylinder", name = "Pillar", collide = true })
		end
		part(f, V(1.5 * s, 1.6 * s, 1.6 * s), cf * CFrame.new(sx * spread, 0.75 * s, 0) * DISC, PAL.black, M.SmoothPlastic, { shape = "Cylinder", name = "Sleeve", shadow = false })
	end
	local tilt = if broken then CFrame.Angles(0, 0, rad(5)) else CFrame.new()
	part(f, V(13 * s, 0.9 * s, 0.9 * s), cf * CFrame.new(0, 8.5 * s, 0), color, material, { name = "TieBeam" })
	part(f, V(14.5 * s, 0.6 * s, 1.1 * s), cf * CFrame.new(0, 10.3 * s, 0) * tilt, if broken then color else PAL.vermilion, material, { name = "Lintel2" })
	local top = part(f, V(16 * s, 0.9 * s, 1.4 * s), cf * CFrame.new(0, 11.1 * s, 0) * tilt, if broken then PAL.charcoal else PAL.black, material, { name = "Lintel" })
	for _, sx in { -1, 1 } do
		part(f, V(1.4 * s, 0.6 * s, 1.4 * s), top.CFrame * CFrame.new(sx * 8 * s, 0.4 * s, 0) * CFrame.Angles(0, rad(90 * sx), rad(5 * sx)), top.Color, material, { kind = "Wedge", name = "LintelTip", shadow = false })
	end
	part(f, V(0.7 * s, 1.6 * s, 0.7 * s), cf * CFrame.new(0, 9.4 * s, 0), color, material, { name = "Strut", shadow = false })
	if broken then
		for _, sx in { -1, 1 } do
			part(f, V(0.8, 2.6, 1.2), top.CFrame * CFrame.new(sx * 4, 1.6, 0) * CFrame.Angles(0, rad(90 * sx), rad(-15 * sx)), PAL.bone, M.SmoothPlastic, { kind = "Wedge", name = "Horn" })
		end
	end
end

local function stoneLantern(f: Instance, pos: Vector3, y: number): BasePart
	local base = CFrame.new(pos.X, y, pos.Z)
	part(f, V(1.6, 0.5, 1.6), base * CFrame.new(0, 0.25, 0), PAL.stone, M.Slate, { name = "LanternBase", collide = true })
	part(f, V(0.6, 2.2, 0.6), base * CFrame.new(0, 1.6, 0), PAL.stone, M.Slate, { name = "LanternPost" })
	local box = part(f, V(1.2, 1.2, 1.2), base * CFrame.new(0, 3.3, 0), PAL.stone, M.Slate, { name = "LanternBox", shadow = false })
	local glow = part(f, V(0.9, 0.7, 1.25), base * CFrame.new(0, 3.3, 0), PAL.lanternGlow, M.Neon, { name = "LanternGlow", transparency = 0.4, shadow = false })
	for k = 0, 3 do
		part(f, V(1.6, 0.6, 0.8), base * CFrame.new(0, 4.2, 0) * CFrame.Angles(0, rad(90 * k), 0) * CFrame.new(0, 0, -0.4), PAL.roof, M.Slate, { kind = "Wedge", name = "LanternCap", shadow = false })
	end
	light(box, PAL.lanternGlow, 8, 0.4)
	return glow
end

local function shrine(f: Instance, y: number, basePos: Vector3?): BasePart
	local yard = basePos or MapData.base.pos
	local centre = V(yard.X, y, yard.Z + 12) -- (-10, 37)
	part(f, V(30, 0.3, 24), CFrame.new(centre + V(0, 0.15, 0)), PAL.yard, M.Sand, { name = "Yard", shadow = false })
	-- Low wall on three sides (the lane side stays open).
	local walls = {
		{ V(30, 0, 0.8), V(0, 0, 12) },
		{ V(0.8, 0, 24), V(-15, 0, 0) },
		{ V(0.8, 0, 24), V(15, 0, 0) },
	}
	for _, w in walls do
		local size, off = w[1], w[2]
		local sx, sz = math.max(size.X, 0.8), math.max(size.Z, 0.8)
		part(f, V(sx, 1, sz), CFrame.new(centre + off + V(0, 0.5, 0)), PAL.stone, M.Slate, { name = "WallBase", collide = true, shadow = false })
		part(f, V(sx - 0.2, 1.6, sz - 0.2), CFrame.new(centre + off + V(0, 1.8, 0)), PAL.plaster, M.Plaster, { name = "WallBody", collide = true })
		part(f, V(sx + 0.4, 0.4, sz + 0.4), CFrame.new(centre + off + V(0, 2.8, 0)), PAL.roof, M.Slate, { name = "WallCap", shadow = false })
	end
	-- Shoji hut 10 x 7 x 8 at (-10, 42), facing the lane (-Z).
	local hutCf = CFrame.lookAt(V(yard.X, y, yard.Z + 17), V(yard.X, y, yard.Z))
	local hut = part(f, V(10, 7, 8), hutCf * CFrame.new(0, 3.5, 0), PAL.paper, M.SmoothPlastic, { name = "Shrine", collide = true, query = true })
	for _, sx in { -5, 5 } do
		for _, sz in { -4, 4 } do
			part(f, V(0.4, 7, 0.4), hutCf * CFrame.new(sx, 3.5, sz), PAL.frame, M.Wood, { name = "Post" })
		end
	end
	-- Front lattice: 4 x 3 thin dark strips over the paper.
	for k = 1, 3 do
		part(f, V(0.12, 6.6, 0.1), hutCf * CFrame.new(-5 + k * 2.5, 3.5, -4.06), PAL.frame, M.Wood, { name = "Lath", shadow = false })
	end
	for k = 1, 2 do
		part(f, V(9.6, 0.12, 0.1), hutCf * CFrame.new(0, k * 2.33, -4.06), PAL.frame, M.Wood, { name = "Lath", shadow = false })
	end
	part(f, V(3, 5.5, 0.15), hutCf * CFrame.new(0, 2.75, -4.1), PAL.door, M.WoodPlanks, { name = "HutDoor", shadow = false })
	roof(f, hutCf * CFrame.new(0, 7, 0) * CFrame.Angles(0, rad(90), 0), 11, 10.4, PAL.roof, "HutRoof")
	light(hut, PAL.lanternGlow, 12, 0.5)
	for _, sx in { -9, 9 } do
		stoneLantern(f, V(yard.X + sx, 0, yard.Z + 9), y)
	end
	return hut
end

-- `ring`: "reeds" draws a ring of dead reeds (Bamboo Marsh) in place of the scorch and shards.
local function portal(f: Instance, pts: { Vector3 }, y: number, ring: string?)
	local start = pts[1]
	local dirIn = (pts[2] - pts[1]).Unit
	local p = start - dirIn * 2
	local cf = CFrame.lookAt(V(p.X, y, p.Z), V(p.X, y, p.Z) + dirIn)
	torii(f, cf, 1.2, PAL.charcoal, M.Slate, true)
	local rift = part(f, V(0.2, 8, 8), cf * CFrame.new(0, 6, 0) * CFrame.Angles(0, rad(90), 0), PAL.rift, M.Neon, { shape = "Cylinder", name = "Rift", transparency = 0.25, shadow = false })
	part(f, V(0.2, 6.5, 6.5), cf * CFrame.new(0, 6, -0.3) * CFrame.Angles(0, rad(90), 0), PAL.riftBack, M.SmoothPlastic, { shape = "Cylinder", name = "RiftBack", shadow = false })
	local rng = Random.new(5)
	if ring == "reeds" then
		for k = 1, 12 do
			local a = rad(k * 30 + rng:NextNumber(-8, 8))
			local r = rng:NextNumber(5, 6.5)
			local h = rng:NextNumber(2.2, 3.6)
			part(f, V(0.2, h, 0.7), CFrame.new(p.X + math.cos(a) * r, y + h / 2 - 0.2, p.Z + math.sin(a) * r) * CFrame.Angles(0, -a, rad(rng:NextNumber(10, 30))), C(96, 86, 70), M.SmoothPlastic, { kind = "Wedge", name = "DeadReed", shadow = false })
		end
		local l = light(rift, C(170, 90, 255), 18, 1.2)
		l.Name = "PortalLight"
		rift:SetAttribute("Portal", true)
		return
	end
	part(f, V(0.08, 14, 14), CFrame.new(p.X, y + 0.05, p.Z) * DISC, PAL.scorch, M.Basalt, { shape = "Cylinder", name = "Scorch", shadow = false })
	for k = 1, 7 do
		local a = rad(k * 51 + rng:NextNumber(-10, 10))
		local r = rng:NextNumber(5, 6.5)
		local h = rng:NextNumber(3, 5)
		part(f, V(1, h, 1), CFrame.new(p.X + math.cos(a) * r, y + h / 2 - 0.5, p.Z + math.sin(a) * r) * CFrame.Angles(0, -a, rad(rng:NextNumber(12, 25))), PAL.shard, M.SmoothPlastic, { kind = "Wedge", name = "Shard" })
	end
	local l = light(rift, C(170, 90, 255), 18, 1.2)
	l.Name = "PortalLight"
	rift:SetAttribute("Portal", true)
end

-- ── Gates (m3-spec 4.3) ────────────────────────────────────────────────────
-- Returns { model, standing, rubble, fortify = { [level] = { parts } }, banners }.
function MapArt.gate(model: Model, look: CFrame, inner: boolean)
	local standing = folder(model, "Standing")
	local rubble = folder(model, "Rubble")
	local towerH = if inner then 5.5 else 4
	local overhang = if inner then 1.6 else 1.2
	local pieces = { [1] = {}, [2] = {}, [3] = {}, [4] = {}, [5] = {} }
	local function piece(level: number, p: BasePart)
		p:SetAttribute("FortifyLevel", level)
		table.insert(pieces[level], p)
		return p
	end
	-- Stone bases flanking a 7 stud opening, sloped fronts, joint lines.
	for _, sx in { -1, 1 } do
		local bx = sx * 4.5
		part(standing, V(2, 3.4, 4.6), look * CFrame.new(bx, 1.7, 0), PAL.stone, M.Slate, { name = "Base", collide = true })
		part(standing, V(2, 3.4, 0.8), look * CFrame.new(bx, 1.7, -2.7), PAL.stone, M.Slate, { kind = "Wedge", name = "BaseSlope", shadow = false })
		part(standing, V(2.05, 0.08, 4.65), look * CFrame.new(bx, 1.2, 0), PAL.joint, M.Slate, { name = "Joint", shadow = false })
		part(standing, V(2.05, 0.08, 4.65), look * CFrame.new(bx, 2.4, 0), PAL.joint, M.Slate, { name = "Joint", shadow = false })
		part(standing, V(2, towerH, 4), look * CFrame.new(bx, 3.4 + towerH / 2, 0), PAL.plaster, M.Plaster, { name = "Tower", collide = true })
		-- Banner with a white bar.
		local banner = part(standing, V(1.4, 5, 0.1), look * CFrame.new(bx, 3.4 + towerH - 2.3, -2.08), PAL.vermilion, M.Fabric, { name = "Banner", shadow = false })
		banner:SetAttribute("Sway", true)
		part(standing, V(1.42, 0.3, 0.12), banner.CFrame * CFrame.new(0, 1.6, 0), C(240, 236, 228), M.Fabric, { name = "BannerBar", shadow = false })
		-- Level 1: iron corner plates.
		piece(1, part(standing, V(0.15, 1.2, 1.2), look * CFrame.new(bx + sx * 1.05, 3.4 + towerH - 0.6, -1.4), PAL.iron, M.Metal, { name = "CornerPlate", shadow = false }))
		piece(1, part(standing, V(0.15, 1.2, 1.2), look * CFrame.new(bx + sx * 1.05, 0.8, -1.4), PAL.iron, M.Metal, { name = "CornerPlate", shadow = false }))
		-- Level 5: gold bar on each banner.
		piece(5, part(standing, V(1.44, 0.35, 0.14), banner.CFrame * CFrame.new(0, -1.8, 0), PAL.gold, M.Metal, { name = "GoldBar", shadow = false }))
		-- Level 4: two lanterns.
		local lantern = piece(4, part(standing, V(0.8, 1.1, 0.8), look * CFrame.new(bx + sx * 1.5, 3.4 + towerH - 0.8, -1.6), PAL.lanternGlow, M.Neon, { name = "GateLantern", transparency = 0.2, shadow = false }))
		light(lantern, C(255, 196, 120), 10, 0.6)
	end
	-- Doors with iron bands; level 2 doubles the bands.
	local doorTop = 3.4 + towerH - 0.6
	for _, sx in { -1, 1 } do
		local door = part(standing, V(3.5, doorTop, 0.6), look * CFrame.new(sx * 1.75, doorTop / 2, 0), PAL.door, M.WoodPlanks, { name = "Door", collide = true })
		for k = 1, 3 do
			part(standing, V(3.55, 0.3, 0.7), door.CFrame * CFrame.new(0, -doorTop / 2 + k * doorTop / 4, 0), PAL.iron, M.Metal, { name = "Band", shadow = false })
			piece(2, part(standing, V(3.55, 0.2, 0.7), door.CFrame * CFrame.new(0, -doorTop / 2 + k * doorTop / 4 + 0.45, 0), PAL.iron, M.Metal, { name = "Band2", shadow = false }))
		end
	end
	-- Lintel beam: the HP bar hangs above it (Gates.client reads Standing.Wall).
	local lintelY = 3.4 + towerH + 0.5
	part(standing, V(11, 1, 1.4), look * CFrame.new(0, lintelY, 0), PAL.beam, M.Wood, { name = "Wall" })
	local roofs = roof(standing, look * CFrame.new(0, lintelY + 0.5, 0), 11 + overhang * 2, 4 + overhang * 2, PAL.roof)
	-- Level 3: second roof tier.
	for _, p in roof(standing, look * CFrame.new(0, lintelY + 3.4, 0), 7, 3.2, PAL.roof, "Roof2") do
		piece(3, p)
	end
	-- Level 5: gold ridge caps.
	for _, sx in { -1, 1 } do
		piece(5, part(standing, V(1, 1, 1), roofs[3].CFrame * CFrame.new(sx * (5.5 + overhang), 0, 0), PAL.gold, M.Metal, { shape = "Ball", name = "GoldCap", shadow = false }))
	end
	-- Rubble: the two bases at half height, three leaning beams, three planks on the path.
	for _, sx in { -1, 1 } do
		part(rubble, V(2, 1.7, 4.6), look * CFrame.new(sx * 4.5, 0.85, 0), PAL.stone, M.Slate, { name = "RubbleBase" })
	end
	local rng = Random.new(if inner then 2 else 1)
	for k = 1, 3 do
		part(rubble, V(0.8, 0.8, 5), look * CFrame.new(rng:NextNumber(-3, 3), 1, rng:NextNumber(-1.5, 1.5)) * CFrame.Angles(rad(rng:NextNumber(15, 35)), rad(rng:NextNumber(-60, 60)), 0), PAL.beam, M.Wood, { name = "RubbleBeam", shadow = false })
		part(rubble, V(3, 0.3, 1.2), look * CFrame.new(rng:NextNumber(-3, 3), 0.2, rng:NextNumber(-2.5, 2.5)) * CFrame.Angles(0, rad(rng:NextNumber(0, 180)), rad(rng:NextNumber(-6, 6))), PAL.door, M.WoodPlanks, { name = "RubblePlank", shadow = false })
	end
	for _, p in rubble:GetChildren() do
		(p :: BasePart).CanCollide = false
	end
	return { standing = standing, rubble = rubble, fortify = pieces }
end

-- Pad disc with a rim and a gold fill disc that grows as it is paid (m3-spec 4.3).
function MapArt.pad(parent: Instance, name: string, pos: Vector3, rim: Color3)
	local s = Config.PAD_SIZE
	local tile = part(parent, V(0.2, s, s), CFrame.new(pos + V(0, 0.1, 0)) * DISC, PAL.yard, M.SmoothPlastic, { shape = "Cylinder", name = name, shadow = false })
	local ring = part(tile, V(0.18, s + 0.8, s + 0.8), CFrame.new(pos + V(0, 0.08, 0)) * DISC, rim, M.SmoothPlastic, { shape = "Cylinder", name = "Rim", shadow = false })
	local fill = part(tile, V(0.05, 0.05, 0.05), CFrame.new(pos + V(0, 0.23, 0)) * DISC, PAL.gold, M.SmoothPlastic, { shape = "Cylinder", name = "Fill", transparency = 1, shadow = false })
	return tile, fill, ring
end

-- ── Build ──────────────────────────────────────────────────────────────────
-- Everything except the gates and pads (Map.luau builds those through MapArt.gate / pad).
-- Returns the hut Part (named "Shrine") and the counts.
function MapArt.build(parent: Instance, pts: { Vector3 }, y: number)
	stats.parts, stats.shadows, stats.lights = 0, 0, 0
	local art = folder(parent, "Art")
	ground(folder(art, "Ground"), y)
	local pf = folder(art, "Path")
	path(pf, pts, y)
	chevrons(folder(art, "Chevrons"), pts, y)
	cliffs(folder(art, "Cliffs"), y)
	local df = folder(art, "Dressing")
	for _, it in MapArtData.items do
		local fn = BUILD[it.kind]
		if fn then
			fn(df, it, y)
		end
	end
	-- Clan torii across the last leg at (-10, 14).
	torii(folder(art, "Torii"), CFrame.lookAt(V(-10, y, 14), V(-10, y, 20)), 1, PAL.vermilion, M.SmoothPlastic, false)
	local hut = shrine(folder(art, "Shrine"), y)
	hut.Parent = parent -- workspace.Match.Shrine for the shrine effects
	portal(folder(art, "Portal"), pts, y)
	return hut, stats
end

function MapArt.stats()
	return stats
end

-- The recipes, for the other maps' art modules (m6-spec 4.3, 5.3).
MapArt.kit = {
	part = part, light = light, folder = folder, DISC = DISC, PAL = PAL, BUILD = BUILD, stats = stats,
	roof = roof, torii = torii, stoneLantern = stoneLantern, cliffs = cliffs, shrine = shrine, portal = portal,
	ground = ground,
}

return MapArt
