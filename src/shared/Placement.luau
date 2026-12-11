-- Placement rules shared by the server (validates) and the client (colours the ghost).
-- Works on X and Z only.
local Config = require(script.Parent.Config)
local MapData = require(script.Parent.MapData)

local Placement = {}

local function distToSegment(p: Vector2, a: Vector2, b: Vector2): number
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
	return (p - (a + ab * t)).Magnitude
end

local function xz(v: Vector3): Vector2
	return Vector2.new(v.X, v.Z)
end

-- others: list of Vector3 positions of units already placed.
-- Returns true, or false and a short reason for the player.
function Placement.check(pos: Vector3, others: { Vector3 }): (boolean, string?)
	local p = xz(pos)
	local b = Config.PLACE.bounds
	if p.X < b.minX or p.X > b.maxX or p.Y < b.minZ or p.Y > b.maxZ then
		return false, "Out of bounds"
	end
	local lane = MapData.lane
	local clear = MapData.laneWidth / 2 + Config.PLACE.laneClearance
	for i = 2, #lane do
		if distToSegment(p, xz(lane[i - 1]), xz(lane[i])) < clear then
			return false, "Can't place on the path"
		end
	end
	if (p - xz(MapData.gatePad)).Magnitude < Config.PAD_SIZE then
		return false, "Can't place on the gate pad"
	end
	for _, o in others do
		if (p - xz(o)).Magnitude < Config.PLACE.unitSpacing then
			return false, "Too close to another unit"
		end
	end
	return true, nil
end

function Placement.unit(id: string)
	for _, u in Config.UNITS do
		if u.id == id then
			return u
		end
	end
	return nil
end

return Placement
