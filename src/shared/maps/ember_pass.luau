-- Map 3, Ember Pass (m6-spec 5.2, world-pass-spec 2.7). Two rifts feed two 115 stud branches that
-- bow out and join at the fork, then one 85 stud tail runs to the shrine: every lane is 200 studs.
-- Branch gates stop only their own lane; the Last Gate stops both. Lava (`ground.deny`) is refused
-- LAVA. `Maps.data` fills each lane's `points` from the named roads.
local V = Vector3.new

-- One branch: 115 studs, heading south at both ends. `turn` 1 bows west first, -1 east first.
local function branch(x: number, turn: number)
	return {
		start = V(x, 0, -92.86),
		heading = 90,
		pieces = {
			{ 6, 0 }, -- out of the rift
			{ 20, 90 * turn }, -- bow out
			{ 20, -90 * turn },
			{ 13, 0 }, -- branch gate at d 55
			{ 28, -120 * turn }, -- swing in
			{ 28, 120 * turn }, -- onto the fork
		},
	}
end

return {
	id = "ember_pass",
	name = "Ember Pass",
	roads = {
		west = branch(-22.08, 1),
		east = branch(7.20, -1),
		tail = {
			start = V(-7.44, 0, -25.24), -- the fork, d 115
			heading = 90,
			pieces = {
				{ 19, 0 }, -- Last Gate at d 130
				{ 5, 17 },
				{ 28, -127 },
				{ 24, 110 },
				{ 9, 0 }, -- Clan Shrine at d 200
			},
		},
	},
	lanes = {
		{ id = "west", road = { "west", "tail" } },
		{ id = "east", road = { "east", "tail" } },
	},
	laneWidth = 6,
	spawn = V(0, 0, 26),
	bounds = { minX = -70, maxX = 60, minZ = -100, maxZ = 55 },
	gates = {
		{ id = "west", name = "West Gate", lane = "west", d = 55, pos = V(-47.54, 0, -52.40), startHp = 300, fortifyAdd = 100, fortifyPrice = 250, rebuildPrice = 300 },
		{ id = "east", name = "East Gate", lane = "east", d = 55, pos = V(32.66, 0, -52.40), startHp = 300, fortifyAdd = 100, fortifyPrice = 250, rebuildPrice = 300 },
		{ id = "last", name = "Last Gate", d = 130, pos = V(-7.44, 0, -10.24), startHp = 450, fortifyAdd = 150, fortifyPrice = 400, rebuildPrice = 500 },
	},
	gate = { levels = 5, fortifyGrowth = 1.4, rebuildGrowth = 1.25 },
	base = { name = "Clan Shrine", pos = V(25, 0, 35) },
	noBuild = {
		{ pos = V(25, 0, 39), radius = 9 },
		{ pos = V(-22.08, 0, -94.86), radius = 6 },
		{ pos = V(7.20, 0, -94.86), radius = 6 },
	},
	ground = {
		deny = {
			{ shape = { kind = "rect", minX = -11.44, maxX = -3.44, minZ = -100, maxZ = -58 }, code = "LAVA" }, -- lava run, between the rifts
			{ shape = { kind = "disc", x = -7.44, z = -58, r = 6 }, code = "LAVA" }, -- its pool
			{ shape = { kind = "disc", x = -22.5, z = -22.5, r = 6 }, code = "LAVA" },
			{ shape = { kind = "disc", x = 7.6, z = -22.5, r = 6 }, code = "LAVA" },
		},
	},
	chevrons = { west = { 12, 44, 88, 119, 150, 185 }, east = { 12, 44, 88 } }, -- the tail once
	camera = { focus = V(-2, 0, -30), offset = V(0, 44, 52) },
}
