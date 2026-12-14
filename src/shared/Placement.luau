-- Placement rules shared by the server (validates) and the client (colours the ghost).
-- Works on X and Z only.
local Config = require(script.Parent.Config)
local MapData = require(script.Parent.MapData)
local MapArtData = require(script.Parent.MapArtData)
local Road = require(script.Parent.Road)
local Units = require(script.Parent.Units)

local Placement = {}

local function distToSegment(p: Vector2, a: Vector2, b: Vector2): number
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
	return (p - (a + ab * t)).Magnitude
end

local function xz(v: Vector3): Vector2
	return Vector2.new(v.X, v.Z)
end

local function inShape(p: Vector2, sh: any): boolean
	if sh.kind == "rect" then
		return p.X >= sh.minX and p.X <= sh.maxX and p.Y >= sh.minZ and p.Y <= sh.maxZ
	end
	return (p - Vector2.new(sh.x, sh.z)).Magnitude <= sh.r
end
Placement.inShape = inShape

-- Lanes with the default filled (m6-spec 3): `lanes`, or one lane from `lane`.
local function lanesOf(map: any): { any }
	return map.lanes or { { id = "main", points = map.lane } }
end
Placement.lanes = lanesOf

-- How far `pos` is from the nearest lane, the `d` there and the lane's id (world-pass 2.10).
function Placement.laneDistance(map: any, pos: Vector3): (number, number, string?)
	local best, bestD, id = math.huge, 0, nil :: string?
	for _, l in lanesOf(map) do
		local off, d = Road.nearest(l, pos)
		if off < best then
			best, bestD, id = off, d, l.id
		end
	end
	return best, bestD, id
end

-- Dressing that blocks (m3-spec 4.2): map 1 reads MapArtData; another map its `blockers`, if any
-- (S7 and S8 fill them from shared/mapart).
function Placement.blockers(map: any): { any }
	if map == MapData or map.id == MapData.id then
		return MapArtData.blockers
	end
	if map.blockers then
		return map.blockers
	end
	-- Generated dressing for the map (m6-spec 4.3, 5.3): shared/mapart/<id>.
	local folder = script.Parent:FindFirstChild("mapart")
	local mod = folder and map.id and folder:FindFirstChild(map.id)
	if mod then
		map.blockers = (require(mod) :: any).blockers
		return map.blockers
	end
	return {}
end

-- PLACE button labels while the spot is bad (m3-spec 2.5).
Placement.SHORT = {
	ON_PATH = "ON THE PATH",
	TOO_CLOSE = "TOO CLOSE",
	BLOCKED = "BLOCKED",
	OUT_OF_BOUNDS = "OUT OF BOUNDS",
	WATER = "IN WATER",
	LAVA = "LAVA",
	NO_COINS = "NO COINS",
	TEAM_CAP = "TEAM FULL",
	FIELD_CAP = "FIELD FULL",
}

Placement.TEXT = {
	OUT_OF_BOUNDS = "Out of bounds",
	ON_PATH = "Can't place on the path",
	TOO_CLOSE = "Too close to another unit",
	BLOCKED = "Something is in the way",
	WATER = "Ninjas can't stand in water",
	LAVA = "Too hot to stand on",
}

-- Placement.check(map, pos, others), or Placement.check(pos, others) for map 1 (M2's checks pass
-- no map). others: positions of units already placed. Order (m6-spec 10.2): bounds, ground,
-- lanes, shrine and portal circles, dressing, gates, spacing.
-- Returns true, or false, a refusal code and a short line for the player.
function Placement.check(a: any, b: any, c: any?): (boolean, string?, string?)
	local map, pos, others
	if typeof(a) == "Vector3" then
		map, pos, others = MapData, a, b
	else
		map, pos, others = a or MapData, b, c or {}
	end
	local p = xz(pos)
	local bd = map.bounds or Config.PLACE.bounds
	if p.X < bd.minX or p.X > bd.maxX or p.Y < bd.minZ or p.Y > bd.maxZ then
		return false, "OUT_OF_BOUNDS", Placement.TEXT.OUT_OF_BOUNDS
	end
	local ground = map.ground
	if ground then
		if ground.allow then
			local inside = false
			for _, sh in ground.allow do
				if inShape(p, sh) then
					inside = true
					break
				end
			end
			if not inside then
				return false, "WATER", Placement.TEXT.WATER
			end
		end
		for _, d in ground.deny or {} do
			if inShape(p, d.shape) then
				return false, d.code, Placement.TEXT[d.code] or d.code
			end
		end
	end
	local clear = map.laneWidth / 2 + Config.PLACE.laneClearance
	for _, l in lanesOf(map) do
		local lane = l.points
		for i = 2, #lane do
			if distToSegment(p, xz(lane[i - 1]), xz(lane[i])) < clear then
				return false, "ON_PATH", Placement.TEXT.ON_PATH
			end
		end
	end
	for _, zone in map.noBuild or {} do
		if (p - xz(zone.pos)).Magnitude < zone.radius then
			return false, "BLOCKED", Placement.TEXT.BLOCKED
		end
	end
	-- Map dressing: rocks, trees, fence posts (m3-spec 4.2). Keep block + 1 stud away.
	for _, bl in Placement.blockers(map) do
		if (p - Vector2.new(bl[1], bl[2])).Magnitude < bl[3] + 1 then
			return false, "BLOCKED", Placement.TEXT.BLOCKED
		end
	end
	-- Preset gates only. A placed gate fits inside the strip no ninja can stand on.
	if Config.GATES.mode == "preset" then
		for _, g in map.gates do
			if (p - xz(g.pos)).Magnitude < Config.GATE_CLEAR then
				return false, "ON_PATH", Placement.TEXT.ON_PATH
			end
		end
	end
	for _, o in others do
		if (p - xz(o)).Magnitude < Config.PLACE.unitSpacing then
			return false, "TOO_CLOSE", Placement.TEXT.TOO_CLOSE
		end
	end
	return true, nil, nil
end

-- Is `pos` a road the rally flag can take (MV-1)? A little off the edge still counts.
function Placement.onRoad(map: any, pos: Vector3): boolean
	return (Placement.laneDistance(map, pos)) <= Config.MOVE.flagReach
end

-- Up to `count` legal spots around `point`, nearest first, each clear of `others` and of each
-- other by the placing rules (the rally flag). Fewer than `count` when the ground runs out.
function Placement.around(map: any, point: Vector3, others: { Vector3 }, count: number): { Vector3 }
	local step, radius = Config.MOVE.flagStep, Config.MOVE.flagRadius
	local reach = math.floor(radius / step)
	local tries = {}
	for i = -reach, reach do
		for j = -reach, reach do
			local d = math.sqrt(i * i + j * j) * step
			if d <= radius then
				table.insert(tries, { d = d, i = i, j = j })
			end
		end
	end
	-- i and j break ties, so the same flag gives the same spots every time.
	table.sort(tries, function(a, b)
		if a.d ~= b.d then
			return a.d < b.d
		end
		if a.i ~= b.i then
			return a.i < b.i
		end
		return a.j < b.j
	end)
	local taken = table.clone(others)
	local spots = {}
	for _, c in tries do
		if #spots >= count then
			break
		end
		local pos = point + Vector3.new(c.i * step, 0, c.j * step)
		if (Placement.check(map, pos, taken)) then
			table.insert(taken, pos)
			table.insert(spots, pos)
		end
	end
	return spots
end

function Placement.unit(id: any)
	return Units.get(id)
end

return Placement
