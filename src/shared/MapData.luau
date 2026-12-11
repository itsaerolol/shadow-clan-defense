-- Graybox layout. X and Z only: the server snaps Y to the ground.
-- The player spawns at the origin. Oni enter at the first waypoint and the gate sits at the last.
local V = Vector3.new

return {
	name = "Graybox lane",
	lane = {
		V(-40, 0, -90),
		V(-40, 0, -50),
		V(20, 0, -50),
		V(20, 0, -10),
		V(-10, 0, -10),
		V(-10, 0, 25),
	},
	laneWidth = 6,
	-- The gate's pad sits beside the gate.
	gatePad = V(2, 0, 22),
}
