-- What the clan built: fences, roofs, torii, stone lanterns, the shrine, the oni portal, the
-- gates and their pads.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapData = require(ReplicatedStorage.Shared.MapData)

local C = Color3.fromRGB
local M = Enum.Material
local rad = math.rad
local V = Vector3.new

local Common = require(script.Parent.Common)
local part, light, folder, DISC, PAL, ambient = Common.part, Common.light, Common.folder, Common.DISC, Common.PAL, Common.ambient

local ROPE = C(196, 170, 120)

-- A sagging rope with three paper strips under a clan torii's tie beam (world-pass 3.4).
local function ropeStrips(f: Instance, cf: CFrame, s: number)
	for _, sx in { -1, 1 } do
		local a, b = (cf * CFrame.new(sx * 5.4 * s, 8.0 * s, 0)).Position, (cf * CFrame.new(0, 7.55 * s, 0)).Position
		part(f, V(0.22 * s, 0.22 * s, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), ROPE, M.Fabric, { name = "Rope", shadow = false })
	end
	for _, x in { -3, 0, 3 } do
		local top = cf * CFrame.new(x * s, (7.55 + 0.45 * math.abs(x) / 5.4) * s, 0)
		local strip = part(f, V(0.7 * s, 1.8 * s, 0.06), top * CFrame.new(0, -0.9 * s, 0), PAL.paper, M.Fabric, { name = "PaperStrip", shadow = false })
		ambient(strip, "strip", top)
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
	if not broken then
		ropeStrips(f, cf, s)
	end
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
	ambient(box, "lantern") -- the light and the glow flicker together: one phase, one place
	ambient(glow, "lantern")
	return glow
end

-- A clan banner on a pole (art-direction 2.6, clan props). `at` is the foot.
local function banner(f: Instance, at: Vector3)
	part(f, V(0.35, 8, 0.35), CFrame.new(at + V(0, 4, 0)), PAL.beam, M.Wood, { name = "BannerPole" })
	part(f, V(2.6, 0.2, 0.2), CFrame.new(at + V(0, 7.6, 0)), PAL.beam, M.Wood, { name = "BannerBar", shadow = false })
	local top = CFrame.new(at + V(0, 7.5, -0.25))
	local cloth = part(f, V(2.2, 4.2, 0.08), top * CFrame.new(0, -2.1, 0), PAL.vermilion, M.Fabric, { name = "BannerCloth" })
	ambient(cloth, "cloth", top)
	local band = part(f, V(2.22, 0.6, 0.1), top * CFrame.new(0, -1.2, 0), PAL.paper, M.Fabric, { name = "BannerBand", shadow = false })
	ambient(band, "cloth", top)
end

-- A spear rack: two posts, two rails and four spears leaning in it.
local function rack(f: Instance, at: CFrame)
	for _, x in { -2, 2 } do
		part(f, V(0.35, 3, 0.35), at * CFrame.new(x, 1.5, 0), PAL.beam, M.Wood, { name = "RackPost" })
	end
	for _, h in { 1, 2.6 } do
		part(f, V(4.4, 0.2, 0.2), at * CFrame.new(0, h, 0), PAL.beam, M.Wood, { name = "RackRail", shadow = false })
	end
	for k = -1, 2 do
		local foot = at * CFrame.new(k * 0.9 - 0.45, 0, -0.35) * CFrame.Angles(rad(8), 0, 0)
		part(f, V(0.14, 4.6, 0.14), foot * CFrame.new(0, 2.3, 0), PAL.fence, M.Wood, { name = "Spear", shadow = false })
		part(f, V(0.1, 0.7, 0.3), foot * CFrame.new(0, 4.9, 0), PAL.iron, M.Metal, { kind = "Wedge", name = "SpearHead", shadow = false })
	end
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
	-- A border of flat stones along the open side, broken where the road comes in.
	for x = -13.5, 13.5, 3 do
		if math.abs(x) > 5 then
			part(f, V(2.6, 0.45, 1.2), CFrame.new(centre + V(x, 0.22, -12)) * CFrame.Angles(0, rad((x * 37) % 9 - 4), 0), PAL.stone, M.Slate, { name = "YardStone", shadow = false })
		end
	end
	-- Clan props: a banner each side of the way in, a spear rack by the hut.
	for _, x in { -13, 13 } do
		banner(f, centre + V(x, 0, -10))
	end
	rack(f, CFrame.new(centre + V(-10.5, 0.3, 5)) * CFrame.Angles(0, rad(20), 0))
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
	-- A split door cloth that sways out from the door.
	for _, sx in { -1, 1 } do
		local top = hutCf * CFrame.new(sx * 0.76, 5.6, -4.27)
		local cloth = part(f, V(1.46, 2.2, 0.06), top * CFrame.new(0, -1.1, 0), PAL.vermilion, M.Fabric, { name = "DoorCloth", shadow = false })
		ambient(cloth, "cloth", top)
	end
	roof(f, hutCf * CFrame.new(0, 7, 0) * CFrame.Angles(0, rad(90), 0), 11, 10.4, PAL.roof, "HutRoof")
	light(hut, PAL.lanternGlow, 12, 0.5)
	ambient(hut, "lantern") -- only its light: the paper is not Neon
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
			local reed = part(f, V(0.2, h, 0.7), CFrame.new(p.X + math.cos(a) * r, y + h / 2 - 0.2, p.Z + math.sin(a) * r) * CFrame.Angles(0, -a, rad(rng:NextNumber(10, 30))), C(96, 86, 70), M.SmoothPlastic, { kind = "Wedge", name = "DeadReed", shadow = false })
			ambient(reed, "reed", reed.CFrame * CFrame.new(0, -h / 2, 0))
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
		local shard = part(f, V(1, h, 1), CFrame.new(p.X + math.cos(a) * r, y + h / 2 - 0.5, p.Z + math.sin(a) * r) * CFrame.Angles(0, -a, rad(rng:NextNumber(12, 25))), PAL.shard, M.SmoothPlastic, { kind = "Wedge", name = "Shard", shadow = false })
		ambient(shard, "shard")
	end
	local l = light(rift, C(170, 90, 255), 18, 1.2)
	l.Name = "PortalLight"
	rift:SetAttribute("Portal", true)
end

-- ── Gates (m3-spec 4.3) ────────────────────────────────────────────────────
-- Returns { model, standing, rubble, fortify = { [level] = { parts } }, banners }.
local function gate(model: Model, look: CFrame, inner: boolean)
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
		-- Banner with a white bar. The cloth, its bar and the level 5 gold bar sway as one.
		local banner = part(standing, V(1.4, 5, 0.1), look * CFrame.new(bx, 3.4 + towerH - 2.3, -2.08), PAL.vermilion, M.Fabric, { name = "Banner", shadow = false })
		local hang = banner.CFrame * CFrame.new(0, 2.5, 0)
		local side = if sx < 0 then "bannerL" else "bannerR"
		ambient(banner, "banner", hang, side)
		ambient(part(standing, V(1.42, 0.3, 0.12), banner.CFrame * CFrame.new(0, 1.6, 0), C(240, 236, 228), M.Fabric, { name = "BannerBar", shadow = false }), "banner", hang, side)
		-- Level 1: iron corner plates.
		piece(1, part(standing, V(0.15, 1.2, 1.2), look * CFrame.new(bx + sx * 1.05, 3.4 + towerH - 0.6, -1.4), PAL.iron, M.Metal, { name = "CornerPlate", shadow = false }))
		piece(1, part(standing, V(0.15, 1.2, 1.2), look * CFrame.new(bx + sx * 1.05, 0.8, -1.4), PAL.iron, M.Metal, { name = "CornerPlate", shadow = false }))
		-- Level 5: gold bar on each banner.
		ambient(piece(5, part(standing, V(1.44, 0.35, 0.14), banner.CFrame * CFrame.new(0, -1.8, 0), PAL.gold, M.Metal, { name = "GoldBar", shadow = false })), "banner", hang, side)
		-- Level 4: two lanterns.
		local lantern = piece(4, part(standing, V(0.8, 1.1, 0.8), look * CFrame.new(bx + sx * 1.5, 3.4 + towerH - 0.8, -1.6), PAL.lanternGlow, M.Neon, { name = "GateLantern", transparency = 0.2, shadow = false }))
		light(lantern, C(255, 196, 120), 10, 0.6)
		lantern:SetAttribute("Fade", "lantern") -- it swings and flickers
		ambient(lantern, "gateLantern", lantern.CFrame * CFrame.new(0, 0.55, 0))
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

return {
	fence = fence, roof = roof, torii = torii, stoneLantern = stoneLantern, shrine = shrine,
	portal = portal, gate = gate,
}
