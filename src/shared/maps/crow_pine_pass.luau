-- Map 1, Crow Pine Pass. X and Z only: the server snaps Y to the ground.
-- The player spawns at the origin. Oni enter at the portal (first waypoint); the Clan Shrine is the last.
-- Path distance d: portal 0, Outer Gate 85, Inner Gate 150, shrine 205. m2-spec §3.
local V = Vector3.new

return {
	id = "crow_pine_pass",
	name = "Crow Pine Pass",
	lane = {
		V(-40, 0, -90),
		V(-40, 0, -50),
		V(20, 0, -50),
		V(20, 0, -10),
		V(-10, 0, -10),
		V(-10, 0, 25),
	},
	laneWidth = 6,
	gates = {
		{ id = "outer", name = "Outer Gate", d = 85, pos = V(5, 0, -50), fortifyPad = V(5, 0, -40), rebuildPad = V(5, 0, -60), startHp = 300, fortifyAdd = 100, fortifyPrice = 250, rebuildPrice = 300 },
		{ id = "inner", name = "Inner Gate", d = 150, pos = V(10, 0, -10), fortifyPad = V(10, 0, -20), rebuildPad = V(10, 0, 0), startHp = 400, fortifyAdd = 150, fortifyPrice = 350, rebuildPrice = 450 },
	},
	gate = { levels = 5, fortifyGrowth = 1.4, rebuildGrowth = 1.25 },
	base = { name = "Clan Shrine", pos = V(-10, 0, 25) },
	-- No-build circles over the shrine (lane end + 4 studs, 14 x 9 roof) and the portal
	-- (2 studs before the first point, 10 wide). Keep in step with Map.build.
	noBuild = {
		{ pos = V(-10, 0, 29), radius = 9 },
		{ pos = V(-40, 0, -92), radius = 6 },
	},
}
