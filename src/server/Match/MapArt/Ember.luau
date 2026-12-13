-- Ember Pass art (world-pass-spec 2.9 and 6.1 C2, m6-spec 5.3): ash ground with scorch patches,
-- a lava run and three pools in basalt lips, dark flagstone roads with pale edges and kerbs,
-- maples, snags, pines and spike barricades, basalt boulders, columns and vents, a basalt cliff
-- ring, two rifts, map 1's torii and shrine, and braziers at the Last Gate. Parts only. Lava and
-- roads follow the map data. Dressing positions come from shared/mapart/ember_pass
-- (art/studio-world/gen_ember_art.py).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dressing = require(ReplicatedStorage.Shared.mapart.ember_pass)
local Placement = require(ReplicatedStorage.Shared.Placement)
local Road = require(ReplicatedStorage.Shared.Road)
local Common = require(script.Parent.Common)
local Flora = require(script.Parent.Flora)
local Clan = require(script.Parent.Clan)
local Roads = require(script.Parent.Roads)
local ArtMotion = require(script.Parent.ArtMotion)

local part, light, folder, DISC, PAL = Common.part, Common.light, Common.folder, Common.DISC, Common.PAL
local C = Color3.fromRGB
local M = Enum.Material
local V = Vector3.new
local rad = math.rad

local COL = {
	ash = C(196, 176, 150),
	scorch = C(150, 132, 118),
	flag = C(92, 86, 96),
	edge = C(170, 160, 150),
	basalt = C(72, 68, 84),
	basalt2 = C(58, 54, 68),
	lava = C(255, 130, 40),
	lavaGlow = C(255, 150, 70),
	ember = C(255, 170, 80),
	cliffA = C(86, 74, 88),
	cliffB = C(98, 84, 94),
	cliffTop = C(72, 62, 76),
}

local TORII_BACK = 6 -- studs before the shrine, along the tail (d 194)
local LIP_STEP = 5 -- studs per basalt lip block
local HEX = 1 / math.sqrt(3) -- a hexagon is 3 blocks, each `width` x `width * HEX`, turned 60 degrees

local Ember = {}

-- A six sided prism from three blocks. `cf` is its centre.
local function hex(f: Instance, cf: CFrame, width: number, height: number, color: Color3, collide: boolean, shadow: boolean)
	for k = 0, 2 do
		-- The small height step keeps the three top faces from flickering.
		part(f, V(width, height + k * 0.01, width * HEX), cf * CFrame.Angles(0, rad(60 * k), 0), color, M.Basalt, { name = "Basalt", collide = collide, shadow = shadow })
	end
end

-- ── Lava ───────────────────────────────────────────────────────────────────
local function inOther(shapes: { any }, own: any, x: number, z: number): boolean
	for _, sh in shapes do
		if sh ~= own and Placement.inShape(Vector2.new(x, z), sh) then
			return true
		end
	end
	return false
end

-- The basalt edge along one side, left open where another lava shape joins.
local function lip(f: Instance, shapes: { any }, own: any, a: Vector3, b: Vector3, rng: Random)
	local len = (b - a).Magnitude
	local n = math.max(1, math.floor(len / LIP_STEP + 0.5))
	for i = 1, n do
		local mid = a:Lerp(b, (i - 0.5) / n)
		if not inOther(shapes, own, mid.X, mid.Z) then
			local h = 0.4 + rng:NextNumber(0, 0.25)
			local at = V(mid.X, a.Y + h / 2, mid.Z)
			part(f, V(1, h, len / n + 0.3), CFrame.lookAt(at, at + (b - a).Unit) * CFrame.Angles(0, rad(rng:NextNumber(-6, 6)), 0), if i % 2 == 0 then COL.basalt else COL.basalt2, M.Basalt, { name = "Lip", shadow = false })
		end
	end
end

-- CrackedLava alone reads as dark cobble from the match camera. Short Neon strips on it show it is
-- molten (art-direction 2.5: "CrackedLava strips, Neon orange", about 3% of the frame at most).
local function streak(f: Instance, at: Vector3, yaw: number, len: number)
	local p = part(f, V(0.35, 0.05, len), CFrame.new(at) * CFrame.Angles(0, yaw, 0), COL.lava, M.Neon, { name = "LavaStreak", shadow = false })
	ArtMotion.ambient(p, "lava")
end

local function streaks(f: Instance, sh: any, y: number, rng: Random)
	if sh.kind == "rect" then
		local w, l = sh.maxX - sh.minX, sh.maxZ - sh.minZ
		local alongX = w > l
		for d = 3, math.max(w, l) - 3, 6 do
			local across = rng:NextNumber(-0.28, 0.28) * math.min(w, l)
			local at = if alongX then V(sh.minX + d, y + 0.11, (sh.minZ + sh.maxZ) / 2 + across) else V((sh.minX + sh.maxX) / 2 + across, y + 0.11, sh.minZ + d)
			streak(f, at, (if alongX then rad(90) else 0) + rad(rng:NextNumber(-35, 35)), rng:NextNumber(2.2, 3.8))
		end
	else
		for k = 0, 2 do
			local a = k * 2.1 + rng:NextNumber(0, 1)
			local r = rng:NextNumber(0.2, 0.55) * sh.r
			streak(f, V(sh.x + math.cos(a) * r, y + 0.13, sh.z + math.sin(a) * r), rng:NextNumber(0, math.pi), rng:NextNumber(1.8, 3))
		end
	end
end

local function lava(f: Instance, data: any, y: number)
	local rng, glow = Random.new(9), Random.new(19)
	local shapes = {}
	for _, d in data.ground.deny do
		if d.code == "LAVA" then
			table.insert(shapes, d.shape)
		end
	end
	for _, sh in shapes do
		local p: BasePart
		if sh.kind == "rect" then
			p = part(f, V(sh.maxX - sh.minX, 0.3, sh.maxZ - sh.minZ), CFrame.new((sh.minX + sh.maxX) / 2, y - 0.07, (sh.minZ + sh.maxZ) / 2), COL.lava, M.CrackedLava, { name = "Lava", shadow = false })
			local c = { V(sh.minX, y, sh.minZ), V(sh.maxX, y, sh.minZ), V(sh.maxX, y, sh.maxZ), V(sh.minX, y, sh.maxZ) }
			for i = 1, 4 do
				lip(f, shapes, sh, c[i], c[i % 4 + 1], rng)
			end
		else
			-- A pool sits a hair above the run that feeds it.
			p = part(f, V(0.3, sh.r * 2, sh.r * 2), CFrame.new(sh.x, y - 0.05, sh.z) * DISC, COL.lava, M.CrackedLava, { shape = "Cylinder", name = "Lava", shadow = false })
			light(p, COL.lavaGlow, 12, 0.8)
			local n = math.ceil(2 * math.pi * sh.r / LIP_STEP)
			for i = 1, n do
				local a0, a1 = 2 * math.pi * (i - 1) / n, 2 * math.pi * i / n
				lip(f, shapes, sh, V(sh.x + math.cos(a0) * sh.r, y, sh.z + math.sin(a0) * sh.r), V(sh.x + math.cos(a1) * sh.r, y, sh.z + math.sin(a1) * sh.r), rng)
			end
		end
		ArtMotion.ambient(p, "lava")
		streaks(f, sh, y, glow)
	end
end

-- ── Dressing ───────────────────────────────────────────────────────────────
local function column(f: Instance, it: any, y: number)
	local rng = Random.new(math.floor(it.x * 13 + it.z * 7))
	local h = it.scale
	local base = y
	for i, share in { 0.46, 0.34, 0.2 } do
		local seg = h * share
		local cf = CFrame.new(it.x + rng:NextNumber(-0.25, 0.25), base + seg / 2, it.z + rng:NextNumber(-0.25, 0.25)) * CFrame.Angles(0, rad(it.rot + rng:NextNumber(-25, 25)), 0)
		hex(f, cf, 2.4 * (1.12 - i * 0.12), seg, if i == 2 then COL.basalt2 else COL.basalt, i == 1, true)
		base += seg
	end
end

local function vent(f: Instance, it: any, y: number)
	-- the pivot is the mouth: embers rise from there
	local m = ArtMotion.model(f, "Vent", CFrame.new(it.x, y + 1.3, it.z))
	hex(m, CFrame.new(it.x, y + 0.6, it.z) * CFrame.Angles(0, rad(it.rot), 0), 2.4, 1.2, COL.basalt2, true, false)
	part(m, V(0.1, 1.2, 1.2), CFrame.new(it.x, y + 1.23, it.z) * DISC, COL.ember, M.Neon, { shape = "Cylinder", name = "Mouth", shadow = false })
	ArtMotion.ambient(m, "vent")
end

local function dressing(f: Instance, y: number)
	for _, src in Dressing.items do
		local it = table.clone(src) :: any
		if it.kind == "scorch" then
			part(f, V(0.05, it.scale, it.scale * 0.8), CFrame.new(it.x, y + 0.01, it.z) * CFrame.Angles(0, rad(it.rot), 0) * DISC, COL.scorch, M.Sand, { shape = "Cylinder", name = "Scorch", shadow = false })
		elseif it.kind == "boulder" then
			it.colors = { COL.basalt, COL.basalt2 }
			Common.boulder(f, it, y)
		elseif it.kind == "pebble" then
			it.colors = { COL.basalt, COL.basalt2 }
			Flora.pebble(f, it, y)
		elseif it.kind == "column" then
			column(f, it, y)
		elseif it.kind == "vent" then
			vent(f, it, y)
		elseif it.kind == "tree" then
			Flora.tree(f, it, y, "ember_pass")
		elseif it.kind == "fence" then
			Clan.fence(f, it, y)
		end
	end
end

-- ── Rifts ──────────────────────────────────────────────────────────────────
-- The second rift is the first one in a mirror: its cracked pillar faces the other way. Flipping
-- local X as well keeps every CFrame right handed (the portal's shapes are all symmetric in X).
local function mirror(f: Instance, centre: Vector3, dir: Vector3)
	local n = V(-dir.Z, 0, dir.X)
	local function reflect(v: Vector3): Vector3
		return v - n * (2 * v:Dot(n))
	end
	for _, p in f:GetDescendants() do
		if p:IsA("BasePart") then
			local cf = p.CFrame
			p.CFrame = CFrame.fromMatrix(centre + reflect(cf.Position - centre), -reflect(cf.XVector), reflect(cf.YVector), reflect(cf.ZVector))
		end
	end
end

-- Everything but the gates (Map.luau builds those). Returns the hut Part.
function Ember.build(parent: Instance, data: any, lanes: { any }, y: number): BasePart
	local art = folder(parent, "Art")
	local gf = folder(art, "Ground")
	Common.ground(gf, y)
	local plateau = gf:FindFirstChild("Plateau") :: BasePart
	plateau.Color, plateau.Material = COL.ash, M.Sand

	lava(folder(art, "Lava"), data, y)
	Roads.lay(folder(art, "Path"), lanes, y, {
		color = COL.flag,
		material = M.Slate,
		edge = { color = COL.edge, material = M.Slate },
		kerbs = { color = COL.edge, rock = COL.basalt },
	})
	Roads.chevrons(folder(art, "Chevrons"), lanes, data.chevrons, y, PAL.chevron)
	Common.cliffs(folder(art, "Cliffs"), y, data.bounds, { COL.cliffA, COL.cliffB, COL.cliffTop })
	dressing(folder(art, "Dressing"), y)

	local west = lanes[1].points
	local at, dir = Road.pose(lanes[1], lanes[1].total - TORII_BACK)
	local foot = V(at.X, y, at.Z)
	Clan.torii(folder(art, "Torii"), CFrame.lookAt(foot, foot + dir), 1, PAL.vermilion, M.SmoothPlastic, false)
	local hut = Clan.shrine(folder(art, "Shrine"), y, data.base.pos)

	-- Every part marked Portal is a rift the spawn and boss effects use (FxWorld.client), each on its lane.
	Clan.portal(folder(art, "Portal"), west, y)
	local east = folder(art, "PortalEast")
	local pts = lanes[2].points
	Clan.portal(east, pts, y)
	local into = (pts[2] - pts[1]).Unit
	local mouth = pts[1] - into * 2
	mirror(east, V(mouth.X, y, mouth.Z), into)
	return hut
end

-- Flame blades in each brazier: three thin Neon wedges a third of a turn apart, each hinged at
-- the bowl, swaying with the wind (Ambient `flame`) and flickering (`brazier`). Plain parts in
-- Standing, so a broken gate hides them like the rest (Map view.show).
local FLAME = { C(255, 140, 48), C(255, 204, 96), C(255, 112, 40) }

local function brazier(standing: Instance, cf: CFrame)
	part(standing, V(0.5, 2.2, 0.5), cf * CFrame.new(0, 1.1, 0), PAL.iron, M.Metal, { name = "BrazierPost", shadow = false })
	part(standing, V(0.7, 1.8, 1.8), cf * CFrame.new(0, 2.5, 0) * DISC, PAL.iron, M.Metal, { shape = "Cylinder", name = "BrazierBowl", shadow = false })
	local fire = part(standing, V(0.2, 1.3, 1.3), cf * CFrame.new(0, 2.92, 0) * DISC, COL.ember, M.Neon, { shape = "Cylinder", name = "BrazierFire", shadow = false })
	ArtMotion.ambient(fire, "brazier")
	for i, colour in FLAME do
		local foot = cf * CFrame.new(0, 2.98, 0) * CFrame.Angles(0, rad(i * 120 + 15), 0)
		local h = 1.3 - i * 0.18
		local blade = part(standing, V(0.14, h, 0.5), foot * CFrame.new(0, h / 2, 0.14), colour, M.Neon, { kind = "Wedge", name = "BrazierFlame", shadow = false })
		blade:SetAttribute("Pivot", foot)
		blade:SetAttribute("Fade", "brazier")
		ArtMotion.ambient(blade, "flame")
	end
end

-- Runs after Map.luau has built the gates. The branch gates' lanterns are Neon only, which keeps
-- the map at 10 lights (m6-spec 5.3). The Last Gate gets two braziers that fall with it.
function Ember.afterGates(data: any, gates: Instance, y: number)
	for _, g in data.gates do
		local model = gates:FindFirstChild((g.name:gsub(" ", "")))
		if not model then
			continue
		end
		if g.lane then
			for _, d in model:GetDescendants() do
				if d:IsA("Light") then
					d:Destroy()
				end
			end
		else
			local standing = model:FindFirstChild("Standing")
			local wall = standing and standing:FindFirstChild("Wall") :: BasePart?
			if standing and wall then
				local look = CFrame.new(g.pos.X, y, g.pos.Z) * wall.CFrame.Rotation
				for _, x in { -7.5, 7.5 } do
					brazier(standing, look * CFrame.new(x, 0, 0))
				end
			end
		end
	end
end

return Ember
