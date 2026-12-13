--!strict
-- Crow Pine Hold (m4-spec 4.2, 4.3): positions and sizes only, relative to the lobby origin.
-- Studs, Y up, north is -Z. The same offset is used in the Dev and Lobby builds (3.4), outside
-- the match map bounds (x -70 to 50, z -100 to 40).
local L = {}

L.ORIGIN = Vector3.new(600, 0, 0)
L.FLOOR_RADIUS = 60
L.EDGE_HEIGHT = 3
L.EDGE_INVISIBLE = 40 -- invisible wall above the low wall: nobody falls off

-- 4 spawn points in a row, 6 apart, facing north.
L.SPAWNS = { Vector3.new(-9, 0, 40), Vector3.new(-3, 0, 40), Vector3.new(3, 0, 40), Vector3.new(9, 0, 40) }

L.GATES = {
	{ id = "A", pos = Vector3.new(-28, 0, -30) },
	{ id = "B", pos = Vector3.new(0, 0, -38) },
	{ id = "C", pos = Vector3.new(28, 0, -30) },
	{ id = "E", pos = Vector3.new(-40, 0, -2), endless = true }, -- the Endless gate (EN-1)
}
L.RING_RADIUS = 9
L.RING_ARCS = 24
L.RING_GAP = 30 -- degrees, facing the spawn: the way in
L.MARK_RADIUS = 4.5 -- 4 standing stones, one per party slot
L.BANNER_HEIGHT = 12
L.TORII_BACK = 11 -- studs behind the ring centre, away from the spawn

L.WALL = { pos = Vector3.new(0, 0, -56), width = 40, height = 14 }

-- Lobby life (world-pass 3.8). Clouds drift and plants lean with the wind.
L.WIND = Vector3.new(5, 0, 2)
-- Clan banners on the wall's face: x across the wall, one per element.
L.WALL_BANNERS = { { x = -16, element = "Fire" }, { x = -10, element = "Wind" }, { x = 10, element = "Earth" }, { x = 16, element = "Water" } }
L.BANNER_SIZE = Vector3.new(3, 7, 0.08)
-- Two cloth strips under each party gate's tie beam, this far either side of its middle.
L.GATE_STRIPS = 2.6
-- Stone lanterns along the path from the spawn to the gates.
L.LANTERNS = { Vector3.new(-7, 0, -4), Vector3.new(7, 0, -4), Vector3.new(-7, 0, 22), Vector3.new(7, 0, 22) }
-- Trees outside the edge wall, on a grass mound: { pos, variant (map 1's), yaw }.
L.TREES = {
	{ pos = Vector3.new(-50, 0, -42), variant = "meadow_pine", yaw = 30 },
	{ pos = Vector3.new(52, 0, -40), variant = "A", yaw = 200 },
	{ pos = Vector3.new(-64, 0, 14), variant = "B", yaw = 0 },
}

-- The party zone check (4.3, 4.4).
L.ZONE_TICK = 0.2
L.ZONE_DWELL = 0.6
L.LEAVE_COOLDOWN = 1.5
L.LEAVE_OUTSIDE = 3 -- studs past the ring, at the gap

-- World position of a point given relative to the origin.
function L.world(rel: Vector3): Vector3
	return L.ORIGIN + rel
end

function L.gate(id: string): any
	for _, g in L.GATES do
		if g.id == id then
			return g
		end
	end
	return nil
end

-- Unit vector from a gate's centre toward the spawn row (the gap direction), flat.
function L.gapDir(g: any): Vector3
	local d = Vector3.new(0, 0, 40) - g.pos
	return Vector3.new(d.X, 0, d.Z).Unit
end

-- The 4 standing marks of a gate, relative to the origin. Spread across the back of the ring.
function L.marks(g: any): { Vector3 }
	local gap = L.gapDir(g)
	local base = math.atan2(gap.Z, gap.X) + math.pi -- facing away from the gap
	local out = {}
	for i = 1, 4 do
		local a = base + math.rad((i - 2.5) * 40)
		table.insert(out, g.pos + Vector3.new(math.cos(a), 0, math.sin(a)) * L.MARK_RADIUS)
	end
	return out
end

-- True when a world position is inside a gate's ring.
function L.inRing(g: any, worldPos: Vector3): boolean
	local c = L.world(g.pos)
	local d = Vector3.new(worldPos.X - c.X, 0, worldPos.Z - c.Z)
	return d.Magnitude <= L.RING_RADIUS and math.abs(worldPos.Y - c.Y) < 8
end

return L
