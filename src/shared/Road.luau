--!strict
-- Roads (world-pass-spec 2.2 to 2.5). A road is a start point, a heading and a list of straight
-- or arc pieces. Pure: no Instances, no services. Server, client and checks call the same code.
--
-- Angles: heading 0 is +X, 90 is +Z. A positive turn is to the walker's right. Sides: -1 is the
-- walker's left, 1 the right. `d` is distance along the road in studs.
--
-- A built lane is { points, step, total, segs }: points `step` studs of road apart, and the exact
-- pieces they were sampled from. A hand typed polyline ({ points }, maybe with `step`) also works.
local Config = require(script.Parent.Config)
local R = Config.ROAD

local Road = {}

export type Def = { start: Vector3, heading: number, pieces: { { number } } } -- { length, turn in degrees }
export type Seg = { d: number, x: number, z: number, th: number, len: number, turn: number }
export type Lane = { points: { Vector3 }, step: number?, total: number?, segs: { Seg }? }
export type Fault = { d: number, turnDeg: number, radius: number, why: string } -- "turn" | "spacing" | "piece"

local JOIN_GAP, JOIN_DEG = 0.05, 0.1 -- a join is clean within this (starts are kept to 2 decimals)

-- Where `len` studs turning `turn` radians ends, from (x, z) heading th.
local function advance(x: number, z: number, th: number, len: number, turn: number): (number, number, number)
	if turn == 0 then
		return x + len * math.cos(th), z + len * math.sin(th), th
	end
	local radius = len / turn
	return x + radius * (math.sin(th + turn) - math.sin(th)), z + radius * (math.cos(th) - math.cos(th + turn)), th + turn
end

local function poseOnSegs(segs: { Seg }, total: number, d: number): (number, number, number)
	d = math.clamp(d, 0, total)
	local i = #segs
	while i > 1 and d < segs[i].d do
		i -= 1
	end
	local s = segs[i]
	local part = d - s.d
	return advance(s.x, s.z, s.th, part, s.turn * part / s.len)
end

-- One road, or a list of roads joined end to end. Each road is laid from its own `start`, so two
-- lanes that share a road share its samples exactly.
function Road.build(road: any): Lane
	local list: { Def } = if road.pieces then { road } else road
	local segs: { Seg } = {}
	local d = 0
	local endX, endZ, endTh = 0, 0, 0
	for i, def in list do
		local x, z, th = def.start.X, def.start.Z, math.rad(def.heading)
		if i > 1 then
			local gap = math.sqrt((x - endX) ^ 2 + (z - endZ) ^ 2)
			local bend = math.abs(math.deg(math.atan2(math.sin(th - endTh), math.cos(th - endTh))))
			assert(gap <= JOIN_GAP and bend <= JOIN_DEG, `road {i} does not join: gap {gap}, turn {bend}`)
		end
		for _, piece in def.pieces do
			local len, turn = piece[1], math.rad(piece[2])
			table.insert(segs, { d = d, x = x, z = z, th = th, len = len, turn = turn })
			x, z, th = advance(x, z, th, len, turn)
			d += len
		end
		endX, endZ, endTh = x, z, th
	end
	local n = math.max(1, math.floor(d / R.step + 0.5))
	local step = d / n
	local y = list[1].start.Y
	local points: { Vector3 } = table.create(n + 1)
	for i = 0, n do
		local x, z = poseOnSegs(segs, d, i * step)
		points[i + 1] = Vector3.new(x, y, z)
	end
	return { points = points, step = step, total = d, segs = segs }
end

-- Position and direction from the samples, as oni walk them: constant time when the lane has a
-- `step`. The direction turns smoothly: it blends into the neighbour segment nearer to d.
function Road.sample(lane: Lane, d: number): (Vector3, Vector3)
	local p = lane.points
	local n = #p - 1
	local i, t = 1, 0
	local step = lane.step
	if step then
		i = math.clamp(math.floor(d / step) + 1, 1, n)
		t = d / step - (i - 1)
	else
		local walked = 0
		for k = 1, n do
			local len = (p[k + 1] - p[k]).Magnitude
			i, t = k, (d - walked) / len
			if d <= walked + len then
				break
			end
			walked += len
		end
	end
	t = math.clamp(t, 0, 1)
	local a, b = p[i], p[i + 1]
	local dir = (b - a).Unit
	local j = if t < 0.5 then i - 1 else i + 1
	if j >= 1 and j <= n then
		dir = dir:Lerp((p[j + 1] - p[j]).Unit, math.abs(t - 0.5)).Unit
	end
	return a:Lerp(b, t), dir
end

-- The exact point and unit direction at d (from the pieces when the lane has them). Y is the
-- lane's own, so a lane lifted to the ground stays there.
function Road.pose(lane: Lane, d: number): (Vector3, Vector3)
	local segs = lane.segs
	if segs then
		local x, z, th = poseOnSegs(segs, lane.total :: number, d)
		return Vector3.new(x, lane.points[1].Y, z), Vector3.new(math.cos(th), 0, math.sin(th))
	end
	return Road.sample(lane, d)
end

-- The turn check (2.5). It reads the samples, so it also catches a lane typed in by hand.
function Road.check(lane: Lane): (boolean, { Fault })
	local p = lane.points
	local step = lane.step or R.step
	local faults: { Fault } = {}
	for i = 2, #p do
		local ax, az = p[i].X - p[i - 1].X, p[i].Z - p[i - 1].Z
		local la = math.sqrt(ax * ax + az * az)
		if la > step * 1.05 or la < step * 0.95 then
			table.insert(faults, { d = (i - 2) * step, turnDeg = 0, radius = math.huge, why = "spacing" })
		end
		if i < #p then
			local bx, bz = p[i + 1].X - p[i].X, p[i + 1].Z - p[i].Z
			local cross = ax * bz - az * bx
			local turnDeg = math.deg(math.abs(math.atan2(cross, ax * bx + az * bz)))
			local radius = math.huge -- of the circle through the three samples
			if math.abs(cross) > 1e-6 then
				local lb = math.sqrt(bx * bx + bz * bz)
				local lc = math.sqrt((ax + bx) ^ 2 + (az + bz) ^ 2)
				radius = la * lb * lc / (2 * math.abs(cross))
			end
			if turnDeg > R.maxTurnDeg or radius < R.minRadius - 0.05 then
				table.insert(faults, { d = (i - 1) * step, turnDeg = turnDeg, radius = radius, why = "turn" })
			end
		end
	end
	for _, s in lane.segs or {} do
		if s.turn ~= 0 and s.len / math.abs(s.turn) < R.minRadius then
			table.insert(faults, { d = s.d, turnDeg = math.abs(math.deg(s.turn)), radius = s.len / math.abs(s.turn), why = "piece" })
		end
	end
	return #faults == 0, faults
end

-- Distance from a point to the lane (XZ), and the d of the nearest point. On a loop, the nearer pass.
function Road.nearest(lane: Lane, pos: Vector3): (number, number)
	local p = lane.points
	local step = lane.step
	local best, bestD, walked = math.huge, 0, 0
	for i = 2, #p do
		local ax, az = p[i - 1].X, p[i - 1].Z
		local ex, ez = p[i].X - ax, p[i].Z - az
		local len2 = ex * ex + ez * ez
		local t = if len2 > 0 then math.clamp(((pos.X - ax) * ex + (pos.Z - az) * ez) / len2, 0, 1) else 0
		local dx, dz = pos.X - (ax + ex * t), pos.Z - (az + ez * t)
		local off = dx * dx + dz * dz
		local len = step or math.sqrt(len2)
		if off < best then
			best, bestD = off, walked + len * t
		end
		walked += len
	end
	return math.sqrt(best), bestD
end

-- A point `off` studs to the left (-1) or right (1) of the road at d.
function Road.beside(lane: Lane, d: number, side: number, off: number): Vector3
	local pos, dir = Road.pose(lane, d)
	return pos + dir:Cross(Vector3.yAxis) * (side * off)
end

return Road
