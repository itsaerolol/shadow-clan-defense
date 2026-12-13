-- Where a placed gate may stand (gate-system-spec 5). Pure: the server's check and the client's
-- ghost call the same functions. Works on X and Z; the Y of a spot is the lane's own.
--
-- lanes: built lanes (Maps.lanes), each { id, points, step, total, segs }.
-- gates: the gates already down, each { d = number, lanes = { [laneId] = true }, pos = Vector3 }.
-- A spot: { lane = the lane record, d, pos, dir, lanes = { [laneId] = true } }.
local Config = require(script.Parent.Config)
local Road = require(script.Parent.Road)

local G = Config.GATES

local GateRules = {}

local function flat(a: Vector3, b: Vector3): number
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

-- Is any road within `clear` of the point at `at` studs along the gate's own lane? The road the
-- gate stands on does not count: samples within `crossApart` studs of road of `at`, on any lane
-- the gate holds.
local function crossed(lanes, held, point: Vector3, at: number, clear: number): boolean
	for _, l in lanes do
		local step = l.step or Config.ROAD.step
		for i, p in l.points do
			if held[l.id] and math.abs((i - 1) * step - at) <= G.crossApart then
				continue
			end
			if flat(p, point) < clear then
				return true
			end
		end
	end
	return false
end

-- The rules for a gate at `d` on `lane`, without posts or coins. Returns the refusal code (nil:
-- the spot is good) and the spot. Order: PORTAL, SHRINE, CROSSING, TOO_CLOSE (5.1).
function GateRules.check(lanes, lane, d: number, gates): (string?, any)
	local pos, dir = Road.pose(lane, d)
	local spot = { lane = lane, d = d, pos = pos, dir = dir, lanes = { [lane.id] = true } }
	-- A shared stretch: every lane whose own pose at the same d is here.
	for _, l in lanes do
		if l ~= lane and d <= l.total then
			local p = Road.pose(l, d)
			if flat(p, pos) <= G.sameRoad then
				spot.lanes[l.id] = true
			end
		end
	end
	if d < G.portalClear then
		return "PORTAL", spot
	end
	if d > lane.total - G.shrineClear then
		return "SHRINE", spot
	end
	local tail = d - G.queueDepth
	if crossed(lanes, spot.lanes, pos, d, G.crossClear) or crossed(lanes, spot.lanes, (Road.pose(lane, tail)), tail, G.queueClear) then
		return "CROSSING", spot
	end
	for _, g in gates or {} do
		local shares = false
		for id in spot.lanes do
			shares = shares or g.lanes[id] == true
		end
		if (shares and math.abs(g.d - d) < G.spacingRoad) or flat(g.pos, pos) < G.spacingWorld then
			return "TOO_CLOSE", spot
		end
	end
	return nil, spot
end

-- A tap or a cursor to a spot: the nearest lane (on a loop, the nearer pass), d rounded to a
-- whole stud, then the rules. spot is nil only for FAR.
function GateRules.spot(lanes, pos: Vector3, gates): (string?, any)
	local best, bestD, lane = math.huge, 0, nil
	for _, l in lanes do
		local off, d = Road.nearest(l, pos)
		if off < best then
			best, bestD, lane = off, d, l
		end
	end
	if not lane or best > G.snapReach then
		return "FAR", nil
	end
	return GateRules.check(lanes, lane, math.floor(bestD + 0.5), gates)
end

-- Where the first row of oni stands in front of a gate at this spot.
function GateRules.stopPoint(spot): Vector3
	return (Road.pose(spot.lane, spot.d - Config.GATE_STOP.distance))
end

-- Which of `units` ({ pos, range }) reach the oni stopped at this spot.
function GateRules.reach(spot, units): { any }
	local at = GateRules.stopPoint(spot)
	local out = {}
	for _, u in units or {} do
		if flat(u.pos, at) <= u.range then
			table.insert(out, u)
		end
	end
	return out
end

-- The legal stretches of a lane, as { from, to } in whole studs (5.1, GT-8).
function GateRules.legal(lanes, lane): { { number } }
	local out = {}
	local from: number? = nil
	for d = 0, math.floor(lane.total) do
		if GateRules.check(lanes, lane, d, nil) == nil then
			from = from or d
		elseif from then
			table.insert(out, { from, d - 1 })
			from = nil
		end
	end
	if from then
		table.insert(out, { from, math.floor(lane.total) })
	end
	return out
end

-- The smart first spot (5.2): the legal spot most of these units reach, ties to the larger d.
-- With no unit in reach of any spot: the legal spot nearest two thirds along the first lane.
function GateRules.best(lanes, gates, units): any
	local best, count = nil, 0
	for _, lane in lanes do
		for d = G.portalClear, math.floor(lane.total - G.shrineClear) do
			local pos = Road.pose(lane, d - Config.GATE_STOP.distance)
			local n = 0
			for _, u in units or {} do
				if flat(u.pos, pos) <= u.range then
					n += 1
				end
			end
			if n > 0 and (n > count or (n == count and best and d > best.d)) then
				local code, spot = GateRules.check(lanes, lane, d, gates)
				if not code then
					best, count = spot, n
				end
			end
		end
	end
	if best then
		return best
	end
	for _, lane in lanes do
		local want = math.floor(lane.total * 2 / 3)
		for off = 0, math.floor(lane.total) do
			for _, d in { want + off, want - off } do
				if d >= 0 and d <= lane.total then
					local code, spot = GateRules.check(lanes, lane, d, gates)
					if not code then
						return spot
					end
				end
			end
		end
	end
	return nil
end

return GateRules
