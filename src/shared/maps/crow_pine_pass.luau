-- Map 1, Crow Pine Pass: the Crow's Knot (world-pass-spec 2.7). X and Z only: the server snaps Y
-- to the ground. One lane with one loop that crosses itself once, round a pine, with build ground
-- inside. Path distance d: portal 0, Outer Gate 85, crossing 100.84 and 189.16, Inner Gate 205,
-- shrine 245. `Maps.data` fills `lane` and `lanes` from `road`: read those, do not type points.
local V = Vector3.new

return {
	id = "crow_pine_pass",
	name = "Crow Pine Pass",
	road = {
		start = V(-59.40, 0, -60.69),
		heading = 90, -- degrees: 0 is +X, 90 is +Z. A positive turn is to the walker's right
		pieces = { -- { length in studs, turn in degrees }
			{ 10, 0 }, -- out of the portal
			{ 10, 25 }, -- swing right
			{ 28, -115 }, -- the bowl
			{ 15, -20 }, -- drift left
			{ 13, 20 }, -- back to east
			{ 13, 0 }, -- Outer Gate at d 85
			{ 25, 0 }, -- the run-in
			{ 62, -270 }, -- the Knot
			{ 33, 0 }, -- across the run-in, Inner Gate at d 205
			{ 14, 60 },
			{ 14, -60 },
			{ 8, 0 }, -- Clan Shrine
		},
	},
	laneWidth = 6,
	spawn = V(22, 0, 10),
	gates = {
		{ id = "outer", name = "Outer Gate", d = 85, pos = V(-12.47, 0, -26.00), startHp = 300, fortifyAdd = 100, fortifyPrice = 250, rebuildPrice = 300 },
		{ id = "inner", name = "Inner Gate", d = 205, pos = V(3.37, 0, -10.16), startHp = 400, fortifyAdd = 150, fortifyPrice = 350, rebuildPrice = 450 },
	},
	gate = { levels = 5, fortifyGrowth = 1.4, rebuildGrowth = 1.25 },
	base = { name = "Clan Shrine", pos = V(-10, 0, 25) },
	-- No-build circles over the shrine (lane end + 4 studs, 14 x 9 roof), the portal (2 studs
	-- before the first point, 10 wide) and the pine at the centre of the Knot.
	noBuild = {
		{ pos = V(-10, 0, 29), radius = 9 },
		{ pos = V(-59.40, 0, -62.69), radius = 6 },
		{ pos = V(16.53, 0, -39.16), radius = 4.5 },
	},
	chevrons = { main = { 20, 60, 77, 120, 150, 172, 228 } }, -- d of each set, clear of the crossing
	camera = { focus = V(-14, 0, -18), offset = V(0, 44, 52) },
}
