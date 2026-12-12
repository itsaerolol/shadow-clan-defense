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

-- Every pad position on the map (fortify and rebuild pads of each gate). Built once.
local PADS = {}
for _, g in MapData.gates do
	table.insert(PADS, g.fortifyPad)
	table.insert(PADS, g.rebuildPad)
end
function Placement.pads(): { Vector3 }
	return PADS
end

-- PLACE button labels while the spot is bad (m3-spec 2.5).
Placement.SHORT = {
	ON_PATH = "ON THE PATH",
	ON_PAD = "ON A PAD",
	TOO_CLOSE = "TOO CLOSE",
	BLOCKED = "BLOCKED",
	OUT_OF_BOUNDS = "OUT OF BOUNDS",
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
}

-- others: list of Vector3 positions of units already placed.
-- Returns true, or false, a refusal code and a short line for the player.
function Placement.check(pos: Vector3, others: { Vector3 }): (boolean, string?, string?)
	local p = xz(pos)
	local b = Config.PLACE.bounds
	if p.X < b.minX or p.X > b.maxX or p.Y < b.minZ or p.Y > b.maxZ then
		return false, "OUT_OF_BOUNDS", Placement.TEXT.OUT_OF_BOUNDS
	end
	local lane = MapData.lane
	local clear = MapData.laneWidth / 2 + Config.PLACE.laneClearance
	for i = 2, #lane do
		if distToSegment(p, xz(lane[i - 1]), xz(lane[i])) < clear then
			return false, "ON_PATH", Placement.TEXT.ON_PATH
		end
	end
	for _, pad in Placement.pads() do
		if (p - xz(pad)).Magnitude < Config.PAD_SIZE then
			return false, "ON_PAD", Placement.TEXT.ON_PAD
		end
	end
	for _, zone in MapData.noBuild do
		if (p - xz(zone.pos)).Magnitude < zone.radius then
			return false, "BLOCKED", Placement.TEXT.BLOCKED
		end
	end
	-- Map dressing: rocks, trees, fence posts (m3-spec 4.2). Keep block + 1 stud away.
	for _, b in MapArtData.blockers do
		if (p - Vector2.new(b[1], b[2])).Magnitude < b[3] + 1 then
			return false, "BLOCKED", Placement.TEXT.BLOCKED
		end
	end
	for _, g in MapData.gates do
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
