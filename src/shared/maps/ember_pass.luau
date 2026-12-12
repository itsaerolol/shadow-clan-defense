-- Map 3, Ember Pass (m6-spec 5.2). Two rifts feed two 115 stud branches that join at the fork,
-- then one 85 stud tail runs to the shrine: every lane is 200 studs. Branch gates stop only their
-- own lane; the Last Gate stops both. Lava (`ground.deny`) is refused LAVA.
local V = Vector3.new
local tail = { V(-5, 0, -20), V(-5, 0, 10), V(25, 0, 10), V(25, 0, 35) } -- fork d 115, 145, 175, shrine 200

return {
	id = "ember_pass",
	name = "Ember Pass",
	lanes = {
		{ id = "west", points = { V(-50, 0, -90), V(-50, 0, -50), V(-20, 0, -50), V(-20, 0, -20), tail[1], tail[2], tail[3], tail[4] } }, -- d 0, 40, 70, 100
		{ id = "east", points = { V(40, 0, -90), V(40, 0, -55), V(10, 0, -55), V(10, 0, -20), tail[1], tail[2], tail[3], tail[4] } }, -- d 0, 35, 65, 100
	},
	laneWidth = 6,
	spawn = V(0, 0, 26),
	bounds = { minX = -70, maxX = 60, minZ = -100, maxZ = 55 },
	gates = {
		{ id = "west", name = "West Gate", lane = "west", d = 55, pos = V(-35, 0, -50), fortifyPad = V(-35, 0, -40), rebuildPad = V(-35, 0, -60), startHp = 300, fortifyAdd = 100, fortifyPrice = 250, rebuildPrice = 300 },
		{ id = "east", name = "East Gate", lane = "east", d = 55, pos = V(20, 0, -55), fortifyPad = V(20, 0, -45), rebuildPad = V(20, 0, -65), startHp = 300, fortifyAdd = 100, fortifyPrice = 250, rebuildPrice = 300 },
		{ id = "last", name = "Last Gate", d = 130, pos = V(-5, 0, -5), fortifyPad = V(5, 0, -5), rebuildPad = V(-15, 0, -5), startHp = 450, fortifyAdd = 150, fortifyPrice = 400, rebuildPrice = 500 },
	},
	gate = { levels = 5, fortifyGrowth = 1.4, rebuildGrowth = 1.25 },
	base = { name = "Clan Shrine", pos = V(25, 0, 35) },
	noBuild = {
		{ pos = V(25, 0, 39), radius = 9 },
		{ pos = V(-50, 0, -92), radius = 6 },
		{ pos = V(40, 0, -92), radius = 6 },
	},
	ground = {
		deny = {
			{ shape = { kind = "rect", minX = -9, maxX = -1, minZ = -100, maxZ = -52 }, code = "LAVA" }, -- lava run
			{ shape = { kind = "disc", x = -5, z = -55, r = 6 }, code = "LAVA" }, -- its pool
			{ shape = { kind = "disc", x = -42, z = -22, r = 7 }, code = "LAVA" },
			{ shape = { kind = "disc", x = 34, z = -28, r = 7 }, code = "LAVA" },
		},
	},
	camera = { focus = V(-2, 0, -30), offset = V(0, 44, 52) },
}
