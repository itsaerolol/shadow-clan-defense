-- World pass stream A: the winding roads (world-pass-spec 5: WD1 to WD7, D2; D3 is m6maps).
-- `run worldroad` is pure and quick. `run wp2` walks one Gaki down every lane at real speed
-- (about 2 minutes, run it at timeScale 1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local Checks = require(script.Parent.Checks)
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Maps = require(Shared.Maps)
local Placement = require(Shared.Placement)
local Road = require(Shared.Road)
local Match = ServerScriptService.Server.Match
local Debug = require(Match.Debug)
local Enemies = require(Match.Enemies)

local V = Vector3.new
local line = Checks.line
local api, checks = {}, {}

local LENGTHS = { crow_pine_pass = { main = 245 }, bamboo_marsh = { main = 284 }, ember_pass = { west = 200, east = 200 } }
local FORK = 115 -- Ember Pass: where the two branches join
-- The starter spot list of the reference build (2.10): { lane, d, side, off }. Side -1 is left.
local SPOTS = {
	crow_pine_pass = { { "main", 70, 1, 7 }, { "main", 72, -1, 7 }, { "main", 110, -1, 8 }, { "main", 132, -1, 7 },
		{ "main", 158, -1, 7 }, { "main", 178, 1, 8 }, { "main", 196, 1, 8 }, { "main", 214, -1, 8 } },
	bamboo_marsh = { { "main", 66, 1, 8 }, { "main", 60, -1, 10 }, { "main", 262, -1, 9 }, { "main", 240, 1, 9 }, { "main", 262, 1, 8 } },
	ember_pass = { { "west", 44, -1, 8 }, { "east", 44, 1, 8 }, { "west", 100, -1, 8 }, { "east", 100, 1, 8 },
		{ "west", 119, 1, 9 }, { "west", 150, -1, 8 } },
}
-- Map 1's lane as of b6122a5, four square corners. Its only home: the input that proves the check.
local OLD_CROW = { V(-40, 0, -90), V(-40, 0, -50), V(20, 0, -50), V(20, 0, -10), V(-10, 0, -10), V(-10, 0, 25) }

local function f(x: number): string
	return string.format("%.2f", x)
end

local function flat(v: Vector3): Vector3
	return V(v.X, 0, v.Z)
end

local function headingOf(dir: Vector3): number
	return math.deg(math.atan2(dir.Z, dir.X))
end

local function angleBetween(a: Vector3, b: Vector3): number
	return math.deg(math.acos(math.clamp(a.Unit:Dot(b.Unit), -1, 1)))
end

-- A polyline cut into about 2 stud steps, every corner kept.
local function resample(pts: { Vector3 }): { Vector3 }
	local out = { pts[1] }
	for i = 2, #pts do
		local a, b = pts[i - 1], pts[i]
		local n = math.floor((b - a).Magnitude / Config.ROAD.step + 0.5)
		for k = 1, n do
			table.insert(out, a:Lerp(b, k / n))
		end
	end
	return out
end

-- Largest turn between samples and smallest radius through three of them.
local function sharpest(points: { Vector3 }): (number, number)
	local turn, radius = 0, math.huge
	for i = 2, #points - 1 do
		local a, b = flat(points[i] - points[i - 1]), flat(points[i + 1] - points[i])
		local cross = math.abs(a:Cross(b).Y)
		turn = math.max(turn, angleBetween(a, b))
		if cross > 1e-4 then
			radius = math.min(radius, a.Magnitude * b.Magnitude * (a + b).Magnitude / (2 * cross))
		end
	end
	return turn, radius
end

-- Where two passes of the lanes cross: { pos, angle, passes = { { lane, d }, { lane, d } } }.
local function crossings(lanes: { any }): { any }
	local out = {}
	for li = 1, #lanes do
		for lj = li, #lanes do
			local a, b = lanes[li], lanes[lj]
			for i = 1, #a.points - 1 do
				for j = if li == lj then i + 2 else 1, #b.points - 1 do
					local p, q = a.points[i], b.points[j]
					local r, s = a.points[i + 1] - p, b.points[j + 1] - q
					local den = r.X * s.Z - r.Z * s.X
					-- The road two lanes share is collinear, not a crossing.
					if math.abs(den) < 1e-4 then
						continue
					end
					local w = q - p
					local t = (w.X * s.Z - w.Z * s.X) / den
					local u = (w.X * r.Z - w.Z * r.X) / den
					if t >= -1e-4 and t < 1 - 1e-4 and u >= -1e-4 and u < 1 - 1e-4 then
						local angle = angleBetween(r, s)
						table.insert(out, {
							pos = p + r * t,
							angle = math.min(angle, 180 - angle),
							passes = { { lane = a.id, d = (i - 1 + t) * a.step }, { lane = b.id, d = (j - 1 + u) * b.step } },
						})
					end
				end
			end
		end
	end
	return out
end

-- The crossing rules (2.6): angle, and clear of every gate line on either pass.
local function crossingFault(c: any, gates: { any }): (boolean, number)
	local clear = math.huge
	for _, pass in c.passes do
		for _, g in gates do
			if g.lane == nil or g.lane == pass.lane then
				clear = math.min(clear, math.abs(g.d - pass.d))
			end
		end
	end
	return c.angle < Config.ROAD.minCrossDeg or clear < Config.ROAD.crossGateClear, clear
end

local function laneById(data: any, id: string?): any
	for _, l in data.lanes do
		if l.id == id then
			return l
		end
	end
	return data.lanes[1]
end

function api.starterSpots()
	return SPOTS
end

function checks.worldroad()
	local out = {}
	local R = Config.ROAD

	-- WD1 no lane turns too sharply
	local rows, wd1 = {}, true
	for _, m in Maps.list do
		for _, l in Maps.data(m.id).lanes do
			local ok = Road.check(l)
			local turn, radius = sharpest(l.points)
			wd1 = wd1 and ok and turn <= R.maxTurnDeg and radius >= R.minRadius - 0.05
			table.insert(rows, `{m.id}/{l.id}: {#l.points} points, turn {f(turn)}, radius {f(radius)}`)
		end
	end
	table.insert(out, line(wd1, "worldroad/WD1 turns", table.concat(rows, "; ")))

	-- WD2 the check bites on the old square map 1
	local old = resample(OLD_CROW)
	local ok2, faults = Road.check({ points = old, step = R.step })
	local square = 0
	for _, x in faults do
		if x.why == "turn" and math.abs(x.turnDeg - 90) < 0.5 then
			square += 1
		end
	end
	table.insert(out, line(not ok2 and square == 4 and #faults == 4, "worldroad/WD2 old map 1", `refused {not ok2}, {square} turns of 90 degrees, {#faults} faults`))

	-- WD3 lengths, gates on the road and on a straight, shrine
	rows = {}
	local wd3 = true
	for _, m in Maps.list do
		local data = Maps.data(m.id)
		for _, l in data.lanes do
			local want = LENGTHS[m.id][l.id]
			local endPos, endDir = Road.pose(l, l.total)
			local ok = math.abs(l.total - want) <= 0.5 and (flat(endPos) - flat(data.base.pos)).Magnitude <= 0.1 and math.abs(headingOf(endDir) - 90) <= 0.5
			wd3 = wd3 and ok
			table.insert(rows, `{m.id}/{l.id} {f(l.total)}`)
		end
		for _, g in data.gates do
			local l = laneById(data, g.lane)
			local pos, dir = Road.pose(l, g.d)
			local off = (flat(pos) - flat(g.pos)).Magnitude
			local bend = 0
			for d = g.d - R.gateStraightBefore, g.d + R.gateStraightAfter, 0.5 do
				local _, at = Road.pose(l, d)
				bend = math.max(bend, angleBetween(dir, at))
			end
			wd3 = wd3 and off <= 0.1 and bend <= 0.5
			table.insert(rows, `{g.id} off {f(off)} bend {f(bend)}`)
		end
	end
	table.insert(out, line(wd3, "worldroad/WD3 lengths and gates", table.concat(rows, "; ")))

	-- WD4 the Ember merge, and D2 the lengths after it
	local ember = Maps.data("ember_pass")
	local west, east = ember.lanes[1], ember.lanes[2]
	local shared, differ = 0, 0
	for i = 1, math.max(#west.points, #east.points) do
		if (i - 1) * west.step >= FORK then
			shared += 1
			differ += if west.points[i] ~= east.points[i] then 1 else 0
		end
	end
	local forkW, dirW = Road.pose(west, FORK)
	local forkE, dirE = Road.pose(east, FORK)
	local turnAt = angleBetween(dirW, dirE)
	table.insert(out, line(shared > 0 and differ == 0 and turnAt <= 0.1 and (forkW - forkE).Magnitude <= 0.1, "worldroad/WD4 merge",
		`{shared} shared samples from d {FORK}, {differ} differ; headings at the fork {f(turnAt)} apart`))

	local _, branchW = Road.nearest(west, ember.roads.tail.start)
	local _, branchE = Road.nearest(east, ember.roads.tail.start)
	local bamboo = Maps.data("bamboo_marsh").lanes[1].total
	table.insert(out, line(math.abs(bamboo - 284) <= 0.5 and math.abs(west.total - 200) <= 0.5 and math.abs(east.total - 200) <= 0.5
		and math.abs(branchW - FORK) <= 0.5 and math.abs(branchE - FORK) <= 0.5 and differ == 0,
		"worldroad/D2 lanes", `bamboo {f(bamboo)}; ember {f(west.total)}, {f(east.total)}; branches {f(branchW)}, {f(branchE)}`))

	-- WD5 crossings
	rows = {}
	local wd5, found = true, {}
	for _, m in Maps.list do
		local data = Maps.data(m.id)
		local cs = crossings(data.lanes)
		found[m.id] = cs
		for _, c in cs do
			local bad, clear = crossingFault(c, data.gates)
			wd5 = wd5 and not bad
			table.insert(rows, `{m.id} at ({f(c.pos.X)}, {f(c.pos.Z)}) d {f(c.passes[1].d)} and {f(c.passes[2].d)}, {f(c.angle)} deg, {f(clear)} from a gate`)
		end
	end
	local knot = found.crow_pine_pass[1]
	wd5 = wd5 and #found.crow_pine_pass == 1 and #found.bamboo_marsh == 0 and #found.ember_pass == 0
		and knot ~= nil and (flat(knot.pos) - V(3.37, 0, -26)).Magnitude <= 0.1
		and math.abs(knot.passes[1].d - 100.84) <= 0.1 and math.abs(knot.passes[2].d - 189.16) <= 0.1 and math.abs(knot.angle - 90) <= 0.5
	-- and a 40 degree crossing is refused
	local a = Road.build({ start = V(0, 0, 0), heading = 0, pieces = { { 20, 0 } } })
	local lean = math.rad(40)
	local b = Road.build({ start = V(10 - 10 * math.cos(lean), 0, -10 * math.sin(lean)), heading = 40, pieces = { { 20, 0 } } })
	local test = crossings({ { id = "a", points = a.points, step = a.step }, { id = "b", points = b.points, step = b.step } })
	local refused = #test == 1 and crossingFault(test[1], {})
	table.insert(out, line(wd5 and refused, "worldroad/WD5 crossings", `{table.concat(rows, "; ")}; a {test[1] and f(test[1].angle)} degree test crossing refused {refused}`))

	-- WD6 every starter spot takes a ninja
	rows = {}
	local wd6, total = true, 0
	for _, m in Maps.list do
		local data = Maps.data(m.id)
		for _, spot in SPOTS[m.id] do
			local pos = Road.beside(laneById(data, spot[1]), spot[2], spot[3], spot[4])
			local ok, code = Placement.check(data, pos, {})
			total += 1
			if not ok then
				wd6 = false
				table.insert(rows, `{m.id} {spot[1]} {spot[2]} {if spot[3] < 0 then "L" else "R"} {spot[4]}: {code}`)
			end
		end
	end
	table.insert(out, line(wd6, "worldroad/WD6 starter spots", `{total} spots; refused: {if #rows > 0 then table.concat(rows, "; ") else "none"}`))

	-- WD7 the Knot: build ground inside it, on a 3 stud grid from the bounds' corner
	local crow = Maps.data("crow_pine_pass")
	local lane = crow.lanes[1]
	local centre = V(16.53, 0, -39.16)
	local loop = {}
	if knot then
		local d0, d1 = knot.passes[1].d, knot.passes[2].d
		for k = 0, 60 do
			local p = Road.pose(lane, d0 + (d1 - d0) * k / 60)
			table.insert(loop, p)
		end
	end
	local function inLoop(p: Vector3): boolean
		local hit = false
		for i = 1, #loop do
			local s, t = loop[i], loop[if i == 1 then #loop else i - 1]
			if (s.Z > p.Z) ~= (t.Z > p.Z) and p.X < s.X + (p.Z - s.Z) / (t.Z - s.Z) * (t.X - s.X) then
				hit = not hit
			end
		end
		return hit
	end
	local studs = {}
	for d = 0.5, lane.total, 1 do
		local p = Road.pose(lane, d)
		table.insert(studs, flat(p))
	end
	local queues = {}
	for _, g in crow.gates do
		local q = {}
		for d = g.d - 10, g.d - 2.5, 0.5 do
			local p = Road.pose(lane, d)
			table.insert(q, flat(p))
		end
		table.insert(queues, q)
	end
	local bounds = crow.bounds or Config.PLACE.bounds
	local inside, best, atCentre, both = 0, 0, 0, 0
	for x = bounds.minX, bounds.maxX, 3 do
		for z = bounds.minZ, bounds.maxZ, 3 do
			local p = V(x, 0, z)
			if not Placement.check(crow, p, {}) then
				continue
			end
			inside += if inLoop(p) then 1 else 0
			atCentre += if (p - centre).Magnitude < 4.5 then 1 else 0
			local cover = 0
			for _, s in studs do
				cover += if (s - p).Magnitude <= 16 then 1 else 0
			end
			best = math.max(best, cover)
			local near = 0
			for _, q in queues do
				for _, s in q do
					if (s - p).Magnitude <= 16 then
						near += 1
						break
					end
				end
			end
			both += if near == #queues then 1 else 0
		end
	end
	table.insert(out, line(math.abs(inside - 17) <= 2 and best >= 60 and best <= 66 and atCentre == 0 and both >= 9, "worldroad/WD7 the Knot",
		`{inside} legal spots inside the loop (17), best spot covers {best} studs (60 to 66), {atCentre} under the pine, {both} see both gate queues (9 or more)`))
	return out
end

-- WP2: a Gaki on each lane, gates down. It takes length / speed, never leaves its pass, and
-- turns smoothly.
function checks.wp2()
	local out = {}
	local A = Checks.api
	for _, m in Maps.list do
		A.scene("Match", m.id, "normal")
		local data = Maps.data(m.id)
		for _, l in data.lanes do
			for _, g in data.gates do
				Debug.damageGate(g.id, 1e6)
			end
			local e = Debug.hooks.spawn("gaki", "Fire", 100, nil, l.id)
			local t0, speed = Enemies.time, Enemies.speed(e)
			local took, jump, snap = 0, 0, 0
			local pos, dir, t = Enemies.position(e), nil, t0
			local c = RunService.Heartbeat:Connect(function()
				if not e.alive or Enemies.time <= t then
					return
				end
				local dt = Enemies.time - t
				local at, look = Enemies.position(e), flat(e.model:GetPivot().LookVector)
				jump = math.max(jump, (at - pos).Magnitude - speed * dt)
				if dir then -- degrees per 1/30 s; a long frame turns further
					snap = math.max(snap, angleBetween(dir, look) / math.max(1, dt * 30))
				end
				pos, dir, t, took = at, look, Enemies.time, Enemies.time - t0
			end)
			Checks.helpers.waitFor(function()
				return not e.alive
			end, Checks.helpers.realTime(l.total / speed + 10))
			c:Disconnect()
			local want = l.total / speed
			table.insert(out, line(not e.alive and math.abs(took - want) <= want * 0.02 and jump <= 0.2 and snap <= 12, `worldroad/WP2 {m.id}/{l.id}`,
				`{f(took)} s (want {f(want)}), furthest jump past its step {f(jump)}, sharpest turn {f(snap)} deg per frame`))
		end
	end
	A.scene("Match")
	return out
end

return { api = api, checks = checks, order = { "worldroad" } }
