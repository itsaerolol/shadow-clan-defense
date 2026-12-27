-- Trees as data (world-pass 4): every variant is a list of pieces, in studs around the tree's foot,
-- with the motion groups they belong to. No Ball and no Cylinder in any tree (4.1).
-- Trunks and branches are blocks. Foliage is our own leaf clumps (shared/SceneryLeaves.rbxm, baked by
-- art/v1/scenery); each leaf piece carries the Part pieces it stands in for, which are built instead
-- when its clump is not there.
-- +X of a tree is its lean: a variant with `downwind` is turned so +X points down the wind.
--
-- Trees.get(mapId, variant)  -> variant data. Letters are per map (4.2); the landmarks have names:
--   crow_pine_pass  A crown broadleaf, B wind-leaned, C sapling, meadow_pine
--   bamboo_marsh    A tall clump, B young clump, C leaning pair, marsh_pine
--   ember_pass      A ember maple, B charred snag, C maple sapling, ember_pine, dead_tree
-- Trees.build(parent, mapId, variant, base, scale, makePart) puts one in the world. `makePart` is
-- MapArt's part helper (or one with the same arguments); Ambient moves what build tags.
local CollectionService = game:GetService("CollectionService")

local C = Color3.fromRGB
local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local rad = math.rad

export type Piece = {
	name: string,
	kind: string, -- "Part" | "Wedge" | "CornerWedge"
	size: Vector3,
	cf: CFrame,
	colour: string,
	material: string,
	cast: boolean,
	group: string?,
	collide: boolean?,
	leaf: string?, -- a shape in M.shapes, looked up in shared/SceneryLeaves by M.leafName
	parts: { any }?, -- what to build when that clump is not there
}
export type Group = { kind: string, pivot: CFrame, amp: number?, lag: number?, parent: string? }
export type Variant = { pieces: { Piece }, groups: { [string]: Group }, order: { string }, downwind: boolean?, landmark: boolean? }

local M = {}

-- ── Colours (4.2) ──────────────────────────────────────────────────────────
M.palette = {
	crow_pine_pass = {
		trunk = C(112, 74, 50), trunkRed = C(130, 70, 48),
		leafShade = C(56, 136, 60), leafSun = C(150, 206, 60),
		pine = C(44, 118, 66), pineTop = C(150, 206, 60),
		crownLow = C(72, 160, 66), crownHigh = C(150, 208, 62), needle = C(60, 150, 82),
	},
	bamboo_marsh = {
		trunk = C(86, 70, 58), trunkRed = C(104, 72, 56),
		stalk = C(148, 190, 84), leaf = C(120, 176, 72),
		pine = C(74, 128, 96), pineTop = C(120, 176, 72),
		needle = C(92, 160, 112),
	},
	ember_pass = {
		trunk = C(60, 44, 36), trunkRed = C(84, 46, 34), ash = C(92, 86, 96),
		leafShade = C(214, 84, 48), leafSun = C(232, 170, 60),
		pine = C(150, 58, 40), pineTop = C(232, 170, 60),
		crownLow = C(226, 82, 44), crownHigh = C(250, 164, 54), needle = C(196, 70, 42),
	},
} :: { [string]: { [string]: Color3 } }

-- ── Building blocks ────────────────────────────────────────────────────────
local function new(): Variant
	return { pieces = {}, groups = {}, order = {} }
end

local function group(v: Variant, name: string, kind: string, pivot: CFrame, amp: number?, lag: number?, parent: string?)
	v.groups[name] = { kind = kind, pivot = pivot, amp = amp, lag = lag, parent = parent }
	table.insert(v.order, name) -- parents are always added before what rides them
end

local function add(v: Variant, name: string, kind: string, size: Vector3, cf: CFrame, colour: string, material: string, cast: boolean, groupName: string?): Piece
	local p: Piece = { name = name, kind = kind, size = size, cf = cf, colour = colour, material = material, cast = cast, group = groupName }
	table.insert(v.pieces, p)
	return p
end

-- A trunk block from the foot `at` (a frame whose Y is up the trunk). Returns the frame at its top.
local function limb(v: Variant, at: CFrame, width: number, height: number, colour: string, groupName: string?, name: string?): (CFrame, Piece)
	local p = add(v, name or "Trunk", "Part", V(width, height, width), at * CF(0, height / 2, 0), colour, "Wood", true, groupName)
	return at * CF(0, height, 0), p
end

-- A leaf clump: the boulder recipe in leaf colours, flattened (4.1). One tilted core with two
-- wedges and a corner wedge sunk into it, no two faces parallel.
local function clump(v: Variant, rng: Random, centre: Vector3, w: number, colour: string, groupName: string)
	local core = CF(centre) * ANG(rad(rng:NextNumber(10, 20)), rad(rng:NextNumber(0, 360)), rad(rng:NextNumber(-12, 12)))
	add(v, "Leaves", "Part", V(w, w * 0.55, w * 0.85), core, colour, "LeafyGrass", true, groupName)
	for k = 1, 3 do
		local ws = w * rng:NextNumber(0.5, 0.7)
		local a = k * math.pi * 2 / 3 + rng:NextNumber(-0.4, 0.4)
		local off = V(math.cos(a) * w * 0.36, w * rng:NextNumber(-0.02, 0.14), math.sin(a) * w * 0.3)
		local turn = rad(rng:NextNumber(20, 50) * (if k % 2 == 0 then 1 else -1))
		add(v, "Leaves", if k == 3 then "CornerWedge" else "Wedge", V(ws, ws * 0.55, ws), core * CF(off) * ANG(rad(rng:NextNumber(-18, 18)), turn, rad(rng:NextNumber(-18, 18))), colour, "SmoothPlastic", false, groupName)
	end
end

-- A leaf tuft: two thin wedges making one point, hinged on the inner edge. `at` is the hinge, its
-- -Z pointing out from the clump.
local function tuftParts(v: Variant, name: string, at: CFrame, colour: string)
	for _, side in { 1, -1 } do
		add(v, "Tuft", "Wedge", V(0.2, 0.7, 1.4), at * CF(side * 0.35, 0, -0.7) * ANG(0, 0, rad(-90 * side)), colour, "SmoothPlastic", false, name)
	end
end

-- ── The leaf clumps ────────────────────────────────────────────────────────
-- Each shape's own size in studs, as art/v1/scenery/foliage.luau builds it: the ratio it keeps.
M.shapes = {
	clumpA = V(1.155, 0.589, 0.969),
	clumpB = V(1.175, 0.587, 1.039),
	pad = V(1.173, 0.403, 0.728),
	sprig = V(1.324, 0.286, 0.785),
} :: { [string]: Vector3 }

-- The clump's name in shared/SceneryLeaves: its colours are baked in, one per map colour.
function M.leafName(mapId: string, shape: string, colour: string): string
	return `{shape}_{mapId}_{colour}`
end

-- One leaf piece. `recipe` writes the Part pieces it replaces into the list it is given.
local function leafPiece(v: Variant, name: string, shape: string, size: Vector3, cf: CFrame, colour: string, cast: boolean, groupName: string?, recipe: (Variant) -> ())
	local p = add(v, name, "Leaf", size, cf, colour, "SmoothPlastic", cast, groupName)
	p.leaf = shape
	local stand = { pieces = {}, groups = {}, order = {} }
	recipe(stand)
	p.parts = stand.pieces
end

-- A foliage clump `w` studs wide, in either of the two shapes, turned by `yaw`.
local function foliage(v: Variant, rng: Random, shape: string, centre: Vector3, w: number, colour: string, partColour: string, cast: boolean, groupName: string)
	local natural = M.shapes[shape]
	local at = CF(centre) * ANG(0, rad(rng:NextNumber(0, 360)), 0) * ANG(rad(rng:NextNumber(-7, 7)), 0, rad(rng:NextNumber(-7, 7)))
	leafPiece(v, "Leaves", shape, natural * (w / natural.X), at, colour, cast, groupName, function(stand)
		clump(stand, rng, centre, w * 0.86, partColour, groupName)
	end)
end

-- A hinge on a clump's edge: `centre` of the clump, `out` studs toward the angle `deg`.
local function edge(centre: Vector3, deg: number, out: number, up: number): CFrame
	local d = V(math.cos(rad(deg)), 0, math.sin(rad(deg)))
	local p = centre + d * out + V(0, up, 0)
	return CF(p, p + d) * ANG(rad(8), 0, 0)
end

local CANOPY_AMP = { 1.5, 2.2, 3.0 } -- degrees, lowest clump first (3.2)

local function canopy(v: Variant, rng: Random, i: number, top: Vector3, shape: string, centre: Vector3, w: number, colour: string, partColour: string): string
	local name = "c" .. i
	group(v, name, "canopy", CF(top), CANOPY_AMP[i], (i - 1) * 0.5)
	foliage(v, rng, shape, centre, w, colour, partColour, i < 3, name)
	return name
end

-- A tuft of loose leaves that flutters about its hinge.
local function tuft(v: Variant, name: string, at: CFrame, colour: string, partColour: string, parent: string?, k: number?)
	group(v, name, "tuft", at, nil, nil, parent)
	local scale = k or 1.25
	local size = M.shapes.sprig * scale
	leafPiece(v, "Tuft", "sprig", size, at * CF(0, 0, -size.Z / 2), colour, false, name, function(stand)
		tuftParts(stand, name, at, partColour)
	end)
end

-- A branch from one point to another.
local function bough(v: Variant, from: Vector3, to: Vector3, width: number)
	add(v, "Branch", "Part", V(width, width, (to - from).Magnitude), CF((from + to) / 2, to), "trunk", "Wood", false)
end

-- ── Broadleaf (variants A, B, C) ───────────────────────────────────────────
-- A: a crown of three clumps held apart on boughs, so the sky shows between them. 11 pieces.
local function crown(): Variant
	local v = new()
	local rng = Random.new(41)
	local at, foot = limb(v, CF(0, 0, 0), 1.4, 2.6, "trunk")
	foot.collide = true
	at = limb(v, at * CF(0, -0.2, 0) * ANG(0, 0, rad(12)), 1.1, 2.4, "trunk")
	local fork = at.Position
	at = limb(v, at * CF(0, -0.2, 0) * ANG(0, 0, rad(-24)), 0.9, 2.2, "trunk")
	local top = at.Position
	local low, mid, high = fork + V(-3.0, 1.2, 0.7), top + V(1.5, 0.7, -0.6), top + V(-0.6, 2.7, 0.3)
	bough(v, fork, low + V(0.6, -0.2, 0), 0.55)
	bough(v, top - V(0, 0.4, 0), high + V(0, -0.3, 0), 0.6)
	local c1 = canopy(v, rng, 1, top, "clumpB", low, 6.5, "crownLow", "leafShade")
	local c2 = canopy(v, rng, 2, top, "clumpA", mid, 8.0, "crownLow", "leafShade")
	local c3 = canopy(v, rng, 3, top, "clumpA", high, 6.2, "crownHigh", "leafSun")
	tuft(v, "t1", edge(low, 165, 2.1, -0.2), "crownHigh", "leafSun", c1)
	tuft(v, "t2", edge(mid, 15, 2.6, -0.4), "crownHigh", "leafSun", c2)
	tuft(v, "t3", edge(high, 285, 2.0, -0.2), "crownHigh", "leafSun", c3)
	return v
end

-- B: the crown pushed down the wind, two tiers. 10 pieces.
local function leaned(): Variant
	local v = new()
	v.downwind = true
	local rng = Random.new(53)
	local at, foot = limb(v, CF(0, 0, 0) * ANG(0, 0, rad(-6)), 1.4, 2.5, "trunk")
	foot.collide = true
	at = limb(v, at * CF(0, -0.2, 0) * ANG(0, 0, rad(-14)), 1.1, 2.4, "trunk")
	local fork = at.Position
	at = limb(v, at * CF(0, -0.2, 0) * ANG(0, 0, rad(-14)), 0.85, 2.2, "trunk")
	local top = at.Position
	local low, high = fork + V(2.9, 0.6, -0.4), top + V(1.3, 1.4, 0.3)
	bough(v, fork, low + V(-0.6, -0.2, 0), 0.55)
	bough(v, top - V(0, 0.4, 0), high + V(-0.3, -0.3, 0), 0.55)
	local c1 = canopy(v, rng, 1, top, "clumpB", low, 6.7, "crownLow", "leafShade")
	local c2 = canopy(v, rng, 2, top, "clumpA", high, 8.0, "crownHigh", "leafSun")
	tuft(v, "t1", edge(low, 10, 2.2, -0.2), "crownHigh", "leafSun", c1)
	tuft(v, "t2", edge(high, -35, 2.6, -0.3), "crownHigh", "leafSun", c2)
	tuft(v, "t3", edge(high, 125, 2.5, -0.2), "crownHigh", "leafSun", c2)
	return v
end

-- C: a sapling. 4 pieces.
local function sapling(colourLow: string, colourHigh: string, partLow: string, partHigh: string): Variant
	local v = new()
	local rng = Random.new(67)
	local at, foot = limb(v, CF(0, 0, 0) * ANG(0, 0, rad(7)), 0.75, 4.0, "trunk")
	foot.collide = true
	local top = at.Position
	local low, high = top + V(0.3, 0.2, 0), top + V(-0.4, 1.7, 0.3)
	canopy(v, rng, 1, top, "clumpB", low, 5.0, colourLow, partLow)
	local c2 = canopy(v, rng, 2, top, "clumpA", high, 4.0, colourHigh, partHigh)
	tuft(v, "t1", edge(high, 40, 1.2, -0.1), colourHigh, partHigh, c2, 0.9)
	return v
end

-- ── The landmark pine (4.1.1) and the great dead tree ──────────────────────
-- Five blocks, each thinner than the one below, leaning a different way and turned about their
-- own axis: an S that twists. Returns the frame at the top of each.
local function twisted(v: Variant): { CFrame }
	local tops = {}
	local foot = CF(0, 0, 0)
	local widths = { 1.8, 1.55, 1.32, 1.1, 0.9 }
	local leans = { { 0, 15 }, { 25, 12 }, { 190, 18 }, { 165, 14 }, { 40, 16 } } -- yaw, degrees
	for i, w in widths do
		local lean = leans[i]
		local at = CF(foot.Position) * ANG(0, rad(lean[1]), 0) * ANG(0, 0, rad(-lean[2])) * ANG(0, rad(25 * i), 0)
		local top, p = limb(v, at, w, 2.75, if i == 3 then "trunkRed" else "trunk")
		if i == 1 then
			p.collide = true
		end
		foot = top * CF(0, -0.25, 0) -- the blocks overlap so the bends stay closed
		tops[i] = top
	end
	for _, side in { 1, -1 } do
		local out = V(side, 0, side * 0.35).Unit
		-- A wedge is full height at its +Z face: point that face at the trunk.
		add(v, "Root", "Wedge", V(0.9, 1.3, 1.6), CF(out * 1.45 + V(0, 0.65, 0), out * 3 + V(0, 0.65, 0)), "trunk", "Wood", false)
	end
	return tops
end

local ARMS = { { seg = 3, deg = 10, len = 5 }, { seg = 4, deg = 195, len = 4 } }

local function arms(v: Variant, tops: { CFrame }): { Vector3 }
	local ends = {}
	for i, a in ARMS do
		local from = tops[a.seg].Position - V(0, 1, 0)
		local d = V(math.cos(rad(a.deg)), 0, math.sin(rad(a.deg)))
		add(v, "Arm", "Part", V(0.6, 0.6, a.len), CF(from + d * (a.len / 2), from + d * a.len), "trunk", "Wood", false)
		ends[i] = from + d * a.len
	end
	return ends
end

-- A cloud pad: a long flat block, a wedge at each end, a smaller second step off centre.
local function padParts(v: Variant, name: string, at: CFrame, long: number, wide: number)
	add(v, "Pad", "Part", V(long, 0.8, wide), at, "pine", "LeafyGrass", true, name)
	for _, side in { 1, -1 } do
		-- The wedge lies on its side (its X is up) so the end of the pad comes to a slant.
		local turn = ANG(0, rad(-90 * side), 0) * ANG(0, 0, rad(90))
		add(v, "PadEnd", "Wedge", V(0.8, wide, 1.5), at * CF(side * (long / 2 + 0.75), 0, 0) * turn, "pine", "SmoothPlastic", false, name)
	end
	add(v, "PadStep", "Part", V(long * 0.55, 0.6, wide * 0.65), at * CF(long * 0.12, 0.68, -wide * 0.08) * ANG(0, rad(12), 0), "pineTop", "LeafyGrass", false, name)
end

local function pad(v: Variant, i: number, pivot: Vector3, centre: Vector3, long: number, wide: number, yaw: number, tilt: number)
	local name = "p" .. i
	group(v, name, "pad", CF(pivot), nil, (i - 1) * 0.4)
	local at = CF(centre) * ANG(0, rad(yaw), 0) * ANG(rad(tilt), 0, 0)
	leafPiece(v, "Pad", "pad", V(long * 1.45, long * 0.44, wide * 1.55), at * CF(0, long * 0.08, 0), "needle", i % 2 == 1, name, function(stand)
		padParts(stand, name, at, long, wide)
	end)
end

local function pine(lean: number?): Variant
	local v = new()
	v.landmark = true
	local tops = twisted(v)
	local ends = arms(v, tops)
	local t4, t5 = tops[4].Position, tops[5].Position
	-- Two arm ends, two on the upper trunk, one crown.
	local places = {
		{ pivot = V(tops[3].X, ends[1].Y, tops[3].Z), at = ends[1] + V(0, 0.4, 0), long = 5.6, wide = 3.6, yaw = 14, tilt = 3 },
		{ pivot = V(tops[4].X, ends[2].Y, tops[4].Z), at = ends[2] + V(0, 0.4, 0), long = 5.0, wide = 3.2, yaw = 200, tilt = -2 },
		{ pivot = t4, at = t4 + V(-1.8, 0.6, 1.6), long = 5.4, wide = 3.4, yaw = -35, tilt = 2 },
		{ pivot = t4 + V(0, 1.4, 0), at = t4 + V(1.9, 2.0, -1.2), long = 5.2, wide = 3.2, yaw = 65, tilt = -3 },
		{ pivot = t5, at = t5 + V(0, 0.7, 0), long = 6.4, wide = 4.0, yaw = -8, tilt = 1 },
	}
	for i, p in places do
		pad(v, i, p.pivot, p.at, p.long, p.wide, p.yaw, p.tilt)
	end
	for i, pi in { 1, 3, 5 } do
		local p = places[pi]
		tuft(v, "t" .. i, edge(p.at, ({ 60, 130, -70 })[i], p.wide * 0.55, 0), "needle", "pineTop", "p" .. pi)
	end
	if lean then
		-- The marsh pine leans over the water: the whole tree tips toward +X about its foot.
		local tip = ANG(0, 0, rad(-lean))
		for _, p in v.pieces do
			p.cf = tip * p.cf
			for _, stand in p.parts or {} do
				stand.cf = tip * stand.cf
			end
		end
		for _, g in v.groups do
			g.pivot = tip * g.pivot
		end
	end
	return v
end

local function deadTree(): Variant
	local v = new()
	v.landmark = true
	local tops = twisted(v)
	arms(v, tops)
	for i, b in { { seg = 3, deg = 110, up = 40, len = 3.6 }, { seg = 4, deg = 300, up = 35, len = 3.2 }, { seg = 5, deg = 40, up = 30, len = 3.0 }, { seg = 5, deg = 210, up = 55, len = 2.6 } } do
		local from = tops[b.seg].Position - V(0, 0.4, 0)
		local at = CF(from) * ANG(0, rad(b.deg), 0) * ANG(rad(b.up), 0, 0)
		group(v, "b" .. i, "snag", CF(from), nil, i * 0.7)
		add(v, "BareBranch", "Part", V(0.35, b.len, 0.35), at * CF(0, b.len / 2, 0), if i == 2 then "ash" else "trunk", "Wood", false, "b" .. i)
	end
	return v
end

-- A charred snag: a short broken trunk, four bare branches, one gold tuft. 9 parts.
local function snag(): Variant
	local v = new()
	local at, foot = limb(v, CF(0, 0, 0), 1.3, 2.8, "trunk")
	foot.collide = true
	at = limb(v, at * ANG(0, 0, rad(13)), 1.0, 2.2, "trunk")
	local fork = at.Position
	at = limb(v, at * ANG(0, 0, rad(-24)), 0.7, 1.6, "trunk")
	local top = at.Position
	for i, b in { { from = fork, deg = 20, up = 55, len = 2.8 }, { from = fork, deg = 200, up = 45, len = 2.2 }, { from = top, deg = 110, up = 35, len = 2.0 }, { from = top, deg = 290, up = 50, len = 2.4 } } do
		local frame = CF(b.from) * ANG(0, rad(b.deg), 0) * ANG(rad(b.up), 0, 0)
		group(v, "b" .. i, "snag", CF(b.from), nil, i * 0.7)
		add(v, "BareBranch", "Part", V(0.35, b.len, 0.35), frame * CF(0, b.len / 2, 0), "trunk", "Wood", false, "b" .. i)
	end
	local tip = (CF(fork) * ANG(0, rad(20), 0) * ANG(rad(55), 0, 0) * CF(0, 2.8, 0)).Position
	tuft(v, "t1", edge(tip, 60, 0, 0), "crownHigh", "leafSun", "b1")
	return v
end

-- ── Bamboo ─────────────────────────────────────────────────────────────────
-- A stalk is two square blocks bent at a node; the upper one and its leaves sway (4.3).
local function stalk(v: Variant, i: number, foot: Vector3, height: number, lean: number, yaw: number, bend: number, leaves: number)
	local base = CF(foot) * ANG(0, rad(yaw), 0) * ANG(0, 0, rad(-lean)) * ANG(0, rad(45), 0)
	local node, lower = limb(v, base, 0.45, height * 0.6, "stalk", nil, "Stalk")
	lower.material = "SmoothPlastic"
	local name = "s" .. i
	group(v, name, "stalk", CF(node.Position), nil, i * 0.3)
	local up = node * ANG(0, 0, rad(-bend))
	local top, upper = limb(v, up, 0.4, height * 0.4, "stalk", name, "Stalk")
	upper.material = "SmoothPlastic"
	upper.cast = false
	for k = 1, leaves do
		local from = up:Lerp(top, if k == 1 then 0.95 else 0.55).Position
		local out = ANG(0, rad(yaw + k * 140 + i * 50), 0) * ANG(rad(-18), 0, 0)
		add(v, "BambooLeaf", "Wedge", V(0.08, 0.55, 1.7), CF(from) * out * CF(0, 0, -0.85) * ANG(0, 0, rad(-90)), "leaf", "SmoothPlastic", false, name)
	end
end

local function bamboo(rows: { { number } }, leaves: number): Variant
	local v = new()
	for i, r in rows do
		stalk(v, i, V(r[1], 0, r[2]), r[3], r[4], r[5], r[6], leaves)
	end
	return v
end

-- x, z, height, lean, lean yaw, bend at the node
local TALL = { { 0, 0, 9.5, 2, 0, 4 }, { 1.1, 0.4, 8.6, 6, 340, 5 }, { -1.0, 0.7, 8.0, 7, 215, 3 }, { 0.3, -1.1, 9.0, 5, 95, 6 }, { -0.8, -0.8, 7.2, 8, 140, 4 }, { 1.3, -0.6, 6.8, 9, 30, 5 }, { -0.2, 1.4, 7.6, 7, 265, 3 } }
local YOUNG = { { 0, 0, 6.4, 3, 0, 4 }, { 0.9, 0.3, 5.6, 7, 340, 5 }, { -0.8, 0.5, 5.0, 8, 215, 3 }, { 0.2, -0.9, 5.8, 6, 95, 6 }, { -0.6, -0.6, 4.4, 9, 140, 4 } }
local PAIR = { { -0.4, 0, 7.4, 12, 180, 5 }, { 0.5, 0.2, 6.6, 14, 10, 4 } }

-- ── The table ──────────────────────────────────────────────────────────────
local broadleafPine = pine()
M.maps = {
	crow_pine_pass = { A = crown(), B = leaned(), C = sapling("crownLow", "crownHigh", "leafShade", "leafSun"), meadow_pine = broadleafPine },
	bamboo_marsh = { A = bamboo(TALL, 2), B = bamboo(YOUNG, 1), C = bamboo(PAIR, 2), marsh_pine = pine(8) },
	ember_pass = { A = leaned(), B = snag(), C = sapling("crownHigh", "crownHigh", "leafSun", "leafSun"), ember_pine = broadleafPine, dead_tree = deadTree() },
} :: { [string]: { [string]: Variant } }

-- Piece counts per variant, for check WT1. A leaf mesh is one piece.
M.counts = {
	crow_pine_pass = { A = 11, B = 10, C = 4, meadow_pine = 17 },
	bamboo_marsh = { A = 28, B = 15, C = 8, marsh_pine = 17 },
	ember_pass = { A = 10, B = 8, C = 4, ember_pine = 17, dead_tree = 13 },
}

function M.get(mapId: string, variant: string): Variant
	local map = M.maps[mapId] or M.maps.crow_pine_pass
	local v = map[variant]
	assert(v, `no tree {variant} on {mapId}`)
	return v
end

-- A frame scaled about the tree's foot: the position grows, the turn stays.
local function scaled(cf: CFrame, s: number): CFrame
	return cf + cf.Position * (s - 1)
end

-- Builds one tree under `parent`, its foot at `base`. Returns the Model.
function M.build(parent: Instance, mapId: string, variant: string, base: CFrame, s: number, makePart: (...any) -> BasePart): Model
	local v = M.get(mapId, variant)
	local palette = M.palette[mapId] or M.palette.crow_pine_pass
	local tree = Instance.new("Model")
	tree.Name = "Tree"
	tree:SetAttribute("Tree", variant)
	tree.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local models: { [string]: Model } = {}
	for _, name in v.order do
		local g = v.groups[name]
		local m = Instance.new("Model")
		m.Name = g.kind
		m:SetAttribute("Kind", g.kind)
		m:SetAttribute("Pivot", base * scaled(g.pivot, s))
		if g.amp then
			m:SetAttribute("Amp", g.amp)
		end
		if g.lag then
			m:SetAttribute("Lag", g.lag)
		end
		m.Parent = if g.parent then models[g.parent] else tree
		models[name] = m
	end
	local leaves = script.Parent:FindFirstChild("SceneryLeaves")
	local function put(p: any, template: Instance?): BasePart
		return makePart(if p.group then models[p.group] else tree, p.size * s, base * scaled(p.cf, s), palette[p.colour], (Enum.Material :: any)[p.material], {
			kind = p.kind, name = p.name, shadow = p.cast, collide = p.collide, template = template,
		})
	end
	for _, p in v.pieces do
		local template: any = p.leaf and leaves and leaves:FindFirstChild(M.leafName(mapId, p.leaf, p.colour))
		-- A union whose geometry did not come with the file draws nothing: use the Part pieces.
		if template and template.TriangleCount == 0 then
			template = nil
		end
		if p.leaf and not template then
			for i, stand in p.parts :: { any } do
				local made = put(stand)
				if i > 1 then
					made:SetAttribute("Extra", true) -- WT1 counts the piece, not its stand-ins
				end
			end
		else
			put(p, template or nil)
		end
	end
	tree.Parent = parent
	for _, m in models do
		CollectionService:AddTag(m, "Ambient")
	end
	return tree
end

return M
