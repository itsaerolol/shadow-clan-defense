-- M6 maps in play (m6-spec 13.2 D3, 13.3 P1 to P3) and the `spots` hook (13.1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Shared = ReplicatedStorage.Shared
local Maps = require(Shared.Maps)
local Placement = require(Shared.Placement)
local Config = require(Shared.Config)
local Match = ServerScriptService.Server.Match
local Debug = require(Match.Debug)
local Guard = require(ServerScriptService.Server.Core.Guard)

local line = Checks.line
local api, checks = {}, {}

local function me(): Player
	return assert(Checks.player(), "no player")
end

-- The point at path distance d on a point list (XZ, Y 0).
local function at(points: { Vector3 }, d: number): Vector3
	local acc = 0
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local seg = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Magnitude
		if acc + seg >= d then
			local t = (d - acc) / seg
			local p = a:Lerp(b, t)
			return Vector3.new(p.X, 0, p.Z)
		end
		acc += seg
	end
	local last = points[#points]
	return Vector3.new(last.X, 0, last.Z)
end

-- Sample points every stud along a lane from d0 to d1.
local function stretch(points: { Vector3 }, d0: number, d1: number): { Vector3 }
	local out = {}
	for d = d0, d1, 1 do
		table.insert(out, at(points, d))
	end
	return out
end

local function nearest(p: Vector3, pts: { Vector3 }): number
	local best = math.huge
	for _, q in pts do
		best = math.min(best, Vector3.new(p.X - q.X, 0, p.Z - q.Z).Magnitude)
	end
	return best
end

-- A gate's queue: the lane where its oni stand (gate.d - rows x rowDepth - stop distance to gate.d - stop distance).
local function queueOf(data, gate): { Vector3 }
	local lanes = Maps.lanes(data)
	local pts = lanes[1].points
	for _, l in lanes do
		if l.id == gate.lane then
			pts = l.points
		end
	end
	local S = Config.GATE_STOP
	return stretch(pts, gate.d - S.distance - S.rowDepth * (S.rows - 1), gate.d - S.distance)
end

-- spots <mapId>: legal placement spots on a 3 stud grid (13.1), in total and per kill zone.
function api.spots(mapId: string?)
	local id = mapId or Maps.first
	local data = Maps.data(id)
	local b = data.bounds or Config.PLACE.bounds
	local legal = {}
	for x = math.ceil(b.minX / 3) * 3, b.maxX, 3 do
		for z = math.ceil(b.minZ / 3) * 3, b.maxZ, 3 do
			local p = Vector3.new(x, 0, z)
			if Placement.check(data, p, {}) then
				table.insert(legal, p)
			end
		end
	end
	local out = { map = id, total = #legal, zones = {} }
	local function count(name: string, fn: (Vector3) -> boolean)
		local n = 0
		for _, p in legal do
			if fn(p) then
				n += 1
			end
		end
		out.zones[name] = n
	end
	local wet = 0
	for _, p in legal do
		local pp = Vector2.new(p.X, p.Z)
		if data.ground and data.ground.allow then
			local inside = false
			for _, sh in data.ground.allow do
				inside = inside or Placement.inShape(pp, sh)
			end
			wet += if inside then 0 else 1
		end
		for _, d in (data.ground and data.ground.deny) or {} do
			wet += if Placement.inShape(pp, d.shape) then 1 else 0
		end
	end
	out.zones.badGround = wet
	if id == "bamboo_marsh" then
		local reed, mist = queueOf(data, data.gates[1]), queueOf(data, data.gates[2])
		local back = stretch(data.lane, 163, 284)
		count("reed16", function(p) return nearest(p, reed) <= 16 end)
		count("mist16", function(p) return nearest(p, mist) <= 16 end)
		count("both18", function(p) return nearest(p, reed) <= 18 and nearest(p, mist) <= 18 end)
		count("both16", function(p) return nearest(p, reed) <= 16 and nearest(p, mist) <= 16 end)
		count("back16", function(p) return nearest(p, back) <= 16 end)
	elseif id == "ember_pass" then
		local lanes = Maps.lanes(data)
		local west, east = stretch(lanes[1].points, 0, 115), stretch(lanes[2].points, 0, 115)
		count("anvil", function(p) return p.X >= -13 and p.X <= 3 and p.Z >= -48 and p.Z <= -27 end)
		count("bothBranches16", function(p) return nearest(p, west) <= 16 and nearest(p, east) <= 16 end)
		count("last16", function(p) return nearest(p, queueOf(data, data.gates[3])) <= 16 end)
		count("west16", function(p) return nearest(p, queueOf(data, data.gates[1])) <= 16 end)
		count("east16", function(p) return nearest(p, queueOf(data, data.gates[2])) <= 16 end)
	end
	-- The player spawn stands on legal ground (not water, not lava).
	local sp = data.spawn or Vector3.zero
	local spOk = true
	local pp = Vector2.new(sp.X, sp.Z)
	if data.ground and data.ground.allow then
		local inside = false
		for _, sh in data.ground.allow do
			inside = inside or Placement.inShape(pp, sh)
		end
		spOk = inside
	end
	for _, d in (data.ground and data.ground.deny) or {} do
		spOk = spOk and not Placement.inShape(pp, d.shape)
	end
	out.spawnOnGround = spOk
	return out
end

function checks.m6maps()
	local out = {}
	local p = me()
	local A = Checks.api

	-- D3 ground (before dressing: the new maps have none yet)
	local bm, ep = api.spots("bamboo_marsh"), api.spots("ember_pass")
	local z, e = bm.zones, ep.zones
	local d3 = z.reed16 >= 30 and z.mist16 >= 18 and z.both18 >= 10 and z.back16 >= 100 and z.badGround == 0
		and e.anvil >= 36 and e.bothBranches16 >= 8 and e.last16 >= 12 and e.west16 >= 18 and e.east16 >= 18 and e.badGround == 0
		and bm.spawnOnGround and ep.spawnOnGround
	table.insert(out, line(d3, "m6maps/D3 ground",
		`bamboo {bm.total} legal: reed {z.reed16}, mist {z.mist16}, both at 18 {z.both18} (at 16 {z.both16}), back {z.back16}, in water {z.badGround}; ember {ep.total}: anvil {e.anvil}, both branches at 16 {e.bothBranches16}, last {e.last16}, west {e.west16}, east {e.east16}, in lava {e.badGround}; spawns on ground {bm.spawnOnGround} {ep.spawnOnGround}`))

	-- P1 boot each map
	local rows = {}
	local p1 = true
	for _, m in Maps.list do
		A.scene("Match", m.id, "normal")
		local st = Debug.state()
		local gates = 0
		local hpOk = true
		local data = Maps.data(m.id)
		for _, g in data.gates do
			local s = st.gates[g.id]
			gates += if s then 1 else 0
			hpOk = hpOk and s ~= nil and s.hp == g.startHp
		end
		local ok = workspace:GetAttribute("MapId") == m.id and workspace:GetAttribute("WaveMax") == m.waves and gates == #data.gates and hpOk
			and workspace:GetAttribute("MapName") == m.name and st.state == "Vote"
		p1 = p1 and ok
		table.insert(rows, `{m.id}: waves {workspace:GetAttribute("WaveMax")}, gates {gates} at start HP {hpOk}`)
	end
	table.insert(out, line(p1 and #Maps.list == 3, "m6maps/P1 boot each map", table.concat(rows, "; ")))

	-- P2 water (Bamboo Marsh)
	A.scene("Match", "bamboo_marsh", "normal")
	A.coins(5000)
	local f0 = p:GetAttribute("Forged") or 0
	local okA = Debug.call(p, "PlaceUnit", "kaen", Vector3.new(0, 0, -46), 0)
	local okB = Debug.call(p, "PlaceUnit", "kaen", Vector3.new(0, 0, -10), 0)
	local okC, codeC = Debug.call(p, "PlaceUnit", "kaen", Vector3.new(20, 0, -46), 0)
	local last = Guard.log[#Guard.log]
	table.insert(out, line(okA and okB and not okC and codeC == "WATER" and last and last.level == "info" and (p:GetAttribute("Forged") or 0) == f0,
		"m6maps/P2 water", `isle {okA}, Heron Isle {okB}, water {codeC} logged {last and last.level}`))

	-- P3 lava (Ember Pass)
	A.scene("Match", "ember_pass", "normal")
	A.coins(5000)
	local okD = Debug.call(p, "PlaceUnit", "kaen", Vector3.new(-5, 0, -38), 0)
	local okE, codeE = Debug.call(p, "PlaceUnit", "kaen", Vector3.new(-5, 0, -70), 0)
	table.insert(out, line(okD and not okE and codeE == "LAVA", "m6maps/P3 lava", `Anvil {okD}, lava run {codeE}`))

	A.scene("Match")
	return out
end

return { api = api, checks = checks, order = { "m6maps" } }
