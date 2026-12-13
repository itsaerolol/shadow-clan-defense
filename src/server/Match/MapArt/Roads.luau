-- The lane: path strips with rounded bends, and the chevrons on it (world-pass-spec 6.0).
local M = Enum.Material
local rad = math.rad
local V = Vector3.new

local Common = require(script.Parent.Common)
local part, PAL = Common.part, Common.PAL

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
	-- A sampled road: one run per 4 samples and no fillets, until the curved strips of A3.
	if #pts > 20 then
		for i = 1, #pts - 1, 4 do
			run(f, pts[i], pts[math.min(i + 4, #pts)], y + (i % 8) * 0.001)
		end
		return
	end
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

return { run = run, path = path, chevrons = chevrons }
