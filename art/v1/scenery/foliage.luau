-- The leaf clumps, as code: original art, made of plain parts joined by solid modelling in Studio and
-- saved as shared/SceneryLeaves.rbxm (bake.luau). No asset upload. Run in Edit mode:
--   local build = loadstring(source)()
--   local union = build("clumpA", Color3.fromRGB(72, 160, 66))
-- Seeds are fixed, so a rebuild gives the same shape. A union keeps each leaf's own colour, so the
-- shading (dark cool underside, light warm top) is baked in and every map colour is its own union.
--
-- A clump is a few flat-bottomed lumps with pointed leaves all over them: a broken, layered edge,
-- never a ball. Each leaf is a thin solid of four triangles.
local GeometryService = game:GetService("GeometryService")
local V = Vector3.new

local UNIT = 10 -- built ten times size, so leaf thickness stays well over the smallest part

-- A box with planes cut off it: each cut is { a point on the plane, the way out of the solid }.
local function carve(size: Vector3, cuts: { { Vector3 } }): PartOperation
	local box = Instance.new("Part")
	box.Size = size
	box.CFrame = CFrame.new()
	local cutters = {}
	for i, c in cuts do
		local at, out = c[1], c[2].Unit
		local p = Instance.new("Part")
		p.Size = V(40, 40, 40)
		p.CFrame = CFrame.lookAt(at + out * 20, at + out * 40)
		cutters[i] = p
	end
	return GeometryService:SubtractAsync(box, cutters, { SplitApart = false })[1]
end

-- The leaf: tip toward -Z, sides lifted off the midrib. Its size is 1.1 wide, 0.12 thick, 2 long.
local function leafShape(): PartOperation
	local B, T, L, R = V(0, 0, 1), V(0, 0, -1), V(-0.55, 0.12, 0.12), V(0.55, 0.12, 0.12)
	local centre = (B + T + L + R) / 4
	local cuts = {}
	for i, f in { { B, L, T }, { B, T, R }, { B, R, L }, { L, R, T } } do
		local out = (f[2] - f[1]):Cross(f[3] - f[1]).Unit
		if out:Dot((f[1] + f[2] + f[3]) / 3 - centre) < 0 then
			out = -out
		end
		cuts[i] = { (f[1] + f[2] + f[3]) / 3, out }
	end
	return carve(V(1.3, 0.3, 2.1), cuts)
end

-- The core of a lump: a faceted gem, 2 wide, 1.5 tall.
local function gemShape(): PartOperation
	local cuts = {}
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		local side = V(math.cos(a), 0, math.sin(a))
		table.insert(cuts, { side * 0.82 + V(0, 0.2, 0), side + V(0, 0.75, 0) })
		table.insert(cuts, { side * 0.85 - V(0, 0.2, 0), side - V(0, 0.9, 0) })
	end
	return carve(V(2, 1.5, 2), cuts)
end

local function with(base, extra)
	local t = table.clone(base)
	for k, v in extra do
		t[k] = v
	end
	return t
end

local function lump(x, y, z, rx, ry, rz, leaves)
	return { at = V(x, y, z), r = V(rx, ry, rz), leaves = leaves }
end

-- Broadleaf crowns come in two shapes, so neighbours differ. Sizes are about 1 stud wide.
local CLUMP = {
	bottom = -0.14, top = 0.3, low = 0.66, flat = 0.55, underside = -0.4,
	len = 0.29, width = 0.31, hang = 0.5, lift0 = 0.05, lift1 = 0.7, tip = 0.08,
}

local SHAPES = {
	clumpA = with(CLUMP, { seed = 11, lumps = {
		lump(-0.02, 0.02, 0, 0.3, 0.22, 0.28, 19),
		lump(0.27, -0.05, 0.1, 0.2, 0.14, 0.18, 9),
		lump(-0.23, -0.02, -0.14, 0.21, 0.16, 0.18, 9),
	} }),
	clumpB = with(CLUMP, { seed = 29, lumps = {
		lump(0.06, 0.05, -0.04, 0.27, 0.21, 0.25, 15),
		lump(-0.26, -0.06, 0.08, 0.22, 0.13, 0.21, 10),
		lump(0.14, -0.04, 0.23, 0.18, 0.13, 0.15, 7),
		lump(0.25, -0.02, -0.18, 0.15, 0.11, 0.14, 6),
	} }),
	-- A pine's cloud pad: long, low and ragged, tufts of needles standing up and out.
	pad = with(CLUMP, {
		seed = 47, bottom = -0.05, top = 0.15, low = 0.62, tip = 0.14, flat = 0.34, underside = -0.15,
		len = 0.22, width = 0.23, hang = 0.14, lift0 = 0.35, lift1 = 1.0,
		lumps = {
			lump(-0.02, 0.01, 0, 0.3, 0.11, 0.24, 17),
			lump(0.27, -0.015, -0.05, 0.19, 0.08, 0.17, 9),
			lump(-0.3, -0.02, 0.04, 0.18, 0.075, 0.16, 8),
			lump(0.08, 0.075, 0.09, 0.16, 0.08, 0.14, 7),
		},
	}),
}

local function build(key: string, colour: Color3): PartOperation
	local leafBase, gemBase = leafShape(), gemShape()
	local parts = {}

	local function tint(v: number, warm: number): Color3
		return Color3.new(
			math.clamp(colour.R * v * (0.94 + 0.14 * warm), 0, 1),
			math.clamp(colour.G * v * (1 + 0.06 * warm), 0, 1),
			math.clamp(colour.B * v * (1.08 - 0.2 * warm), 0, 1)
		)
	end

	local function place(base: PartOperation, size: Vector3, cf: CFrame, color: Color3)
		local p = base:Clone()
		p.Size = size * UNIT
		p.CFrame = cf.Rotation + cf.Position * UNIT
		p.Color = color
		p.UsePartColor = true
		table.insert(parts, p)
	end

	-- A leaf from `from` along `along`, its upper face toward `up`.
	local function leaf(from: Vector3, along: Vector3, up: Vector3, len: number, half: number, color: Color3)
		local side = along:Cross(up)
		side = if side.Magnitude > 1e-4 then side.Unit else along:Cross(Vector3.xAxis).Unit
		local nrm = side:Cross(along).Unit
		local thick = half * 0.34
		place(leafBase, V(half * 2, thick, len), CFrame.fromMatrix(from + along * len / 2 + nrm * thick / 2, side, nrm, -along), color)
	end

	if key == "sprig" then
		-- A few leaves fanned from one point, pointing -Z (the hinge of a flutter).
		local rng = Random.new(61)
		for k = 1, 6 do
			local a = math.rad(-62 + (k - 1) * 25 + rng:NextNumber(-8, 8))
			local along = V(math.sin(a), rng:NextNumber(-0.25, 0.35), -math.cos(a)).Unit
			local len = rng:NextNumber(0.6, 0.9)
			local v = rng:NextNumber(0.9, 1.08)
			leaf(V(math.sin(a) * 0.08, rng:NextNumber(-0.04, 0.06), 0), along, Vector3.yAxis, len, len * 0.2, tint(v, 0.8))
		end
	else
		local spec = SHAPES[key]
		assert(spec, "no foliage " .. tostring(key))
		local rng = Random.new(spec.seed)
		local lumps = spec.lumps

		local function shade(y: number, extra: number): Color3
			local h = math.clamp((y - spec.bottom) / (spec.top - spec.bottom), 0, 1)
			return tint(spec.low + (1.04 - spec.low) * h ^ 0.8 + extra, h)
		end
		local function inside(p: Vector3, skip: number): boolean
			for i, l in lumps do
				if i ~= skip then
					local d = p - l.at
					local ry = if d.Y < 0 then l.r.Y * spec.flat else l.r.Y
					if (d.X / l.r.X) ^ 2 + (d.Y / ry) ^ 2 + (d.Z / l.r.Z) ^ 2 < 0.7 then
						return true
					end
				end
			end
			return false
		end

		for _, l in lumps do
			local size = V(l.r.X * 1.5, l.r.Y * 1.15, l.r.Z * 1.5)
			local turn = CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), math.rad(rng:NextNumber(0, 60)), math.rad(rng:NextNumber(-8, 8)))
			place(gemBase, size, CFrame.new(l.at + V(0, l.r.Y * 0.08, 0)) * turn, shade(l.at.Y, -0.1))
		end

		for i, l in lumps do
			local count = l.leaves
			local turn = rng:NextNumber(0, 6.28)
			for k = 1, count do
				-- A golden-angle spread from the crown down to just under the rim.
				local y = 1 - (k - 0.5) / count * (1 - spec.underside)
				local r = math.sqrt(math.max(0, 1 - y * y))
				local a = turn + k * 2.39996 + rng:NextNumber(-0.25, 0.25)
				local dir = V(math.cos(a) * r, y, math.sin(a) * r)
				local ry = if dir.Y < 0 then l.r.Y * spec.flat else l.r.Y
				local p = l.at + V(dir.X * l.r.X, dir.Y * ry, dir.Z * l.r.Z) * rng:NextNumber(0.86, 1.02)
				if inside(p, i) then
					continue
				end
				local normal = V(dir.X / l.r.X, dir.Y / math.max(ry, 0.02), dir.Z / l.r.Z).Unit
				-- The leaf points out and away from the crown, hanging a little at the rim.
				local outward = V(dir.X, 0, dir.Z)
				outward = if outward.Magnitude > 1e-3 then outward.Unit else V(math.cos(a), 0, math.sin(a))
				local down = V(0, -1, 0) + normal * normal.Y
				down = if down.Magnitude > 0.2 then down.Unit else outward
				local jitter = V(rng:NextNumber(-0.35, 0.35), rng:NextNumber(-0.1, 0.25), rng:NextNumber(-0.35, 0.35))
				local along = (down * spec.hang + outward * 0.5 + normal * rng:NextNumber(spec.lift0, spec.lift1) + jitter).Unit
				local len = spec.len * rng:NextNumber(0.75, 1.25)
				local from = p - along * len * 0.25
				local tipY = (from + along * len).Y
				leaf(from, along, normal, len, len * spec.width, shade((from.Y + tipY) / 2 + 0.02, rng:NextNumber(-0.09, 0.07) + spec.tip))
			end
		end
	end

	-- A union takes its axes from the first part, so the first is a speck with none turned.
	local first = Instance.new("Part")
	first.Size = V(0.02, 0.02, 0.02) * UNIT
	first.CFrame = CFrame.new(if key == "sprig" then V(0, 0, -0.01) * UNIT else SHAPES[key].lumps[1].at * UNIT)
	first.Color = tint(0.8, 0.5)
	local union = GeometryService:UnionAsync(first, parts, {
		SplitApart = false,
		RenderFidelity = Enum.RenderFidelity.Precise,
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})[1] :: PartOperation
	union.UsePartColor = false
	union.Anchored = true
	union.CanCollide = false
	union.CanTouch = false
	union.CanQuery = false
	union.Material = Enum.Material.SmoothPlastic
	union.Size /= UNIT
	union.CFrame = CFrame.new()
	return union
end

return build
