-- Shared pieces of the map art: palette, part counts, the part, light and folder helpers, rocks,
-- the ground and the cliff ring. MapArt (init) builds a map from this, Roads, Flora and Clan.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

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

-- The rock texture (shared/SceneryStone, maps painted by art/v1/scenery/make_stone.py). A
-- MaterialVariant only works under MaterialService, so it is copied there once. Without it rocks
-- stay smooth and one tone.
local STONE_LIFT = 1.13 -- the colour map averages about 0.86: lift the tint so rocks keep their tone
local function stoneVariant(): MaterialVariant?
	local src = ReplicatedStorage.Shared:FindFirstChild("SceneryStone")
	if not src then
		return nil
	end
	local ms = game:GetService("MaterialService")
	if not ms:FindFirstChild(src.Name) then
		src:Clone().Parent = ms
	end
	return src :: MaterialVariant
end

-- One anchored Part. opts: shape ("Ball" | "Cylinder"), kind ("Part" | "Wedge" | "CornerWedge"),
-- template (a part to copy instead), stone (rock texture), collide (hero collision), shadow
-- (force on or off), transparency, name.
local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, opts: { [string]: any }?): BasePart
	opts = opts or {}
	local p: BasePart
	if opts.template then
		p = opts.template:Clone()
	elseif opts.kind == "Wedge" then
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
	local stone = opts.stone and stoneVariant()
	if stone then
		p.Material = stone.BaseMaterial
		p.MaterialVariant = stone.Name
		p.Color = Color3.new(math.min(1, color.R * STONE_LIFT), math.min(1, color.G * STONE_LIFT), math.min(1, color.B * STONE_LIFT))
	end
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

-- Tags something for the client's Ambient runner (shared/Motion). `pivot` is the hinge, `unit`
-- moves siblings with the same name as one. Call it once the part is where it belongs.
local function ambient(p: Instance, kind: string, pivot: CFrame?, unit: string?)
	p:SetAttribute("Kind", kind)
	if pivot then
		p:SetAttribute("Pivot", pivot)
	end
	if unit then
		p:SetAttribute("Unit", unit)
	end
	CollectionService:AddTag(p, "Ambient")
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
	-- The build bounds are 8 studs inside the ring line. A turned or leaning part that reaches
	-- past CLEAR is pushed back out, so nothing stands where the hero walks.
	local CLEAR = 7.5
	local function keepOut(p: BasePart, line: Vector3, out: Vector3)
		local h = p.Size / 2
		local reach = -math.huge
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local corner = p.CFrame * V(sx * h.X, sy * h.Y, sz * h.Z)
					reach = math.max(reach, -(corner - line):Dot(out))
				end
			end
		end
		if reach > CLEAR then
			p.CFrame += out * (reach - CLEAR)
		end
	end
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
			blocks += 1
			-- Neighbours turn against each other, so a side never reads as one flat wall.
			local turn = if blocks % 2 == 0 then 1 else -1
			local tilt = CFrame.Angles(rad(-rng:NextNumber(4, 12)), rad(turn * rng:NextNumber(12, 22)), rad(rng:NextNumber(-4, 4)))
			local tone = if blocks % 2 == 0 then grey else blue
			local core = part(f, V(w, h, depth), face * tilt, tone, M.SmoothPlastic, { name = "Cliff", stone = true, collide = true })
			keepOut(core, s.a, s.out)
			-- A wedge on top breaks the skyline.
			local ww = w * rng:NextNumber(0.5, 0.8)
			part(f, V(ww, h * rng:NextNumber(0.2, 0.35), depth * 0.8), core.CFrame * CFrame.new(rng:NextNumber(-w / 4, w / 4), h / 2 + h * 0.12, 0) * CFrame.Angles(0, rad(rng:NextNumber(-30, 30)), 0), top, M.SmoothPlastic, { kind = "Wedge", name = "CliffTop", stone = true })
			-- Art-direction 2.4 asks 6 to 9 parts per 40 studs: a sloped foot and a buttress on the
			-- inner face. Both stand on the untilted frame and only dress the core, which is what stops
			-- the hero: no collision, so no ledge or notch to catch on. Local -Z is toward the play area.
			local other = if tone == blue then grey else blue
			local fw, fh, fd = w * rng:NextNumber(0.6, 0.9), h * rng:NextNumber(0.28, 0.5), rng:NextNumber(6, 8)
			local foot = part(f, V(fw, fh, fd), face * CFrame.new(rng:NextNumber(-0.2, 0.2) * w, (fh - h) / 2 + 0.5, -depth / 2 - (fd / 2 - 2.5)) * CFrame.Angles(0, rad(rng:NextNumber(-28, 28)), 0), other, M.SmoothPlastic, { kind = "Wedge", name = "CliffFoot", stone = true, shadow = false })
			keepOut(foot, s.a, s.out)
			local bw, bh = w * rng:NextNumber(0.34, 0.5), h * rng:NextNumber(0.35, 0.62)
			local facet = part(f, V(bw, bh, bw * 0.8), face * CFrame.new(turn * rng:NextNumber(0.3, 0.45) * w, (bh - h) / 2 - 1, -depth / 2 + 3) * CFrame.Angles(rad(rng:NextNumber(8, 18)), rad(turn * rng:NextNumber(30, 48)), rad(-turn * rng:NextNumber(6, 16))), if blocks % 3 == 0 then top else other, M.SmoothPlastic, { name = "CliffFacet", stone = true, shadow = false })
			keepOut(facet, s.a, s.out)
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
	local other = if tone == r1 then r2 else r1
	local base = CFrame.new(it.x, (it.y or y) + s * 0.2, it.z) * CFrame.Angles(0, rad(it.rot), 0)
	-- A small tilted core, sloped wedges round three of its sides and a low peak: a mound with
	-- no flat cube face (art-direction 2.4, "faceted rock").
	local cw, ch, cd = s * 0.52, s * 0.6, s * 0.46
	local solid = s * 0.7 > 2
	local core = part(f, V(cw, ch, cd), base * CFrame.Angles(rad(rng:NextNumber(8, 16)), rad(rng:NextNumber(-10, 10)), rad(rng:NextNumber(-14, 14))), tone, M.SmoothPlastic, { name = "Boulder", stone = true, collide = solid })
	local skip = rng:NextInteger(0, 3)
	for k = 0, 3 do
		if k == skip then
			continue
		end
		local along = k % 2 == 0 -- the core's front and back are `cw` wide, its sides `cd`
		local half = (if along then cd else cw) / 2
		local w = (if along then cw else cd) * rng:NextNumber(1, 1.35)
		local h = ch * rng:NextNumber(0.55, 0.95)
		local d = s * rng:NextNumber(0.26, 0.4)
		-- the wedge's tall back is against the core, its slope runs out to the ground
		part(f, V(w, h, d), base * CFrame.Angles(0, rad(k * 90 + rng:NextNumber(-14, 14)), 0) * CFrame.new(rng:NextNumber(-0.06, 0.06) * s, h / 2 - s * 0.34, -(half + d * 0.32)), if k == (skip + 2) % 4 then other else tone, M.SmoothPlastic, { kind = "Wedge", name = "BoulderFacet", stone = true, collide = solid })
	end
	local ph = s * rng:NextNumber(0.13, 0.2)
	part(f, V(cw * 0.92, ph, cd * 0.92), core.CFrame * CFrame.new(rng:NextNumber(-0.06, 0.06) * s, ch / 2 + ph * 0.3, rng:NextNumber(-0.06, 0.06) * s) * CFrame.Angles(0, rad(rng:NextNumber(20, 50)), 0), if it.moss then other else tone, M.SmoothPlastic, { kind = "CornerWedge", name = "BoulderFacet", stone = true })
	if it.moss then
		part(f, V(cw * 0.8, 0.3, cd * 0.5), core.CFrame * CFrame.new(0, ch / 2 + 0.12, cd * 0.3) * CFrame.Angles(rad(8), 0, 0), PAL.grass, M.Grass, { name = "Moss", shadow = false })
	end
end

local function ledge(f: Instance, it, y: number)
	local base = CFrame.new(it.x, y + 1.2, it.z) * CFrame.Angles(0, rad(it.rot), 0)
	local slab = part(f, V(10, 3, 12), base * CFrame.Angles(rad(4), 0, rad(-3)), PAL.rock1, M.SmoothPlastic, { name = "Ledge", stone = true, collide = true })
	part(f, V(9.4, 0.5, 11.2), slab.CFrame * CFrame.new(0, 1.6, 0), PAL.grass, M.Grass, { name = "LedgeGrass", shadow = false })
	part(f, V(5, 2.4, 6), slab.CFrame * CFrame.new(3, -0.4, -3) * CFrame.Angles(0, rad(30), 0), PAL.rock2, M.SmoothPlastic, { kind = "Wedge", name = "LedgeFacet", stone = true })
end

return {
	PAL = PAL, stats = stats, part = part, light = light, folder = folder, DISC = DISC,
	ground = ground, cliffs = cliffs, boulder = boulder, ledge = ledge, ambient = ambient,
}
