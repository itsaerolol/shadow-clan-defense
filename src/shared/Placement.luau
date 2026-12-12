-- Placement rules shared by the server (validates) and the client (colours the ghost).
-- Works on X and Z only.
local Config = require(script.Parent.Config)
local MapData = require(script.Parent.MapData)
local MapArtData = require(script.Parent.MapArtData)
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

-- Every pad position on a map (fortify and rebuild pads of each gate), cached per map table.
local padCache = setmetatable({}, { __mode = "k" }) :: any
local function padsOf(map: any): { Vector3 }
	local out = padCache[map]
	if not out then
		out = {}
		for _, g in map.gates do
			table.insert(out, g.fortifyPad)
			table.insert(out, g.rebuildPad)
		end
		padCache[map] = out
	end
	return out
end
function Placement.pads(map: any?): { Vector3 }
	return padsOf(map or MapData)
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
	ON_PAD = "ON A PAD",
	TOO_CLOSE = "TOO CLOSE",
	BLOCKED = "BLOCKED",
	OUT_OF_BOUNDS = "OUT OF BOUNDS",
	WATER = "IN WATER",
	LAVA = "LAVA",
	NO_COINS = "NO COINS",
	UNIT_CAP = "UNIT LIMIT",
	TEAM_CAP = "TEAM LIMIT",
}

Placement.TEXT = {
	OUT_OF_BOUNDS = "Out of bounds",
	ON_PATH = "Can't place on the path",
	ON_PAD = "Can't place on a pad",
	TOO_CLOSE = "Too close to another unit",
	BLOCKED = "Something is in the way",
	WATER = "Ninjas can't stand in water",
	LAVA = "Too hot to stand on",
}

-- Placement.check(map, pos, others), or Placement.check(pos, others) for map 1 (M2's checks pass
-- no map). others: positions of units already placed. Order (m6-spec 10.2): bounds, ground,
-- lanes, pads, shrine and portal circles, dressing, gates, spacing.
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
	for _, pad in padsOf(map) do
		if (p - xz(pad)).Magnitude < Config.PAD_SIZE then
			return false, "ON_PAD", Placement.TEXT.ON_PAD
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
	for _, g in map.gates do
		if (p - xz(g.pos)).Magnitude < Config.GATE_CLEAR then
			return false, "ON_PATH", Placement.TEXT.ON_PATH
		end
	end
	for _, o in others do
		if (p - xz(o)).Magnitude < Config.PLACE.unitSpacing then
			return false, "TOO_CLOSE", Placement.TEXT.TOO_CLOSE
		end
	end
	return true, nil, nil
end

function Placement.unit(id: any)
	return Units.get(id)
end

return Placement
