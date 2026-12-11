-- M1 graybox layout. X and Z only: the server snaps Y to the ground.
-- The player spawns at the origin. Oni enter at the first waypoint and the gate sits at the last.
local V = Vector3.new

return {
	lane = {
		V(-40, 0, -90),
		V(-40, 0, -50),
		V(20, 0, -50),
		V(20, 0, -10),
		V(-10, 0, -10),
		V(-10, 0, 25),
	},
	laneWidth = 6,
	pads = {
		{ id = "A", pos = V(8, 0, -30), cost = 8 },
		{ id = "B", pos = V(-24, 0, 8), cost = 12 },
	},
}
