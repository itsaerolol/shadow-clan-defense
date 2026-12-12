-- Map 2, Bamboo Marsh (m6-spec 4.2). One folded lane of 284 studs on a plank walkway over shallow
-- water. Ninjas stand only on the banks, the isles and the reed bars (`ground.allow`); elsewhere a
-- placement is refused WATER. Path distance d: Reed Gate 73, Mist Gate 163, shrine 284.
local V = Vector3.new

return {
	id = "bamboo_marsh",
	name = "Bamboo Marsh",
	lane = {
		V(-45, 0, -88), -- portal, d 0
		V(-45, 0, -60), -- d 28
		V(25, 0, -60), -- d 98
		V(25, 0, -32), -- d 126
		V(-30, 0, -32), -- d 181
		V(-30, 0, 4), -- d 217
		V(15, 0, 4), -- d 262
		V(15, 0, 26), -- Clan Shrine, d 284
	},
	laneWidth = 6,
	spawn = V(-10, 0, 24),
	bounds = { minX = -70, maxX = 55, minZ = -104, maxZ = 46 },
	gates = {
		{ id = "reed", name = "Reed Gate", d = 73, pos = V(0, 0, -60), fortifyPad = V(0, 0, -70), rebuildPad = V(12, 0, -70), startHp = 320, fortifyAdd = 100, fortifyPrice = 250, rebuildPrice = 300 },
		{ id = "mist", name = "Mist Gate", d = 163, pos = V(-12, 0, -32), fortifyPad = V(-12, 0, -22), rebuildPad = V(0, 0, -22), startHp = 420, fortifyAdd = 150, fortifyPrice = 350, rebuildPrice = 450 },
	},
	gate = { levels = 5, fortifyGrowth = 1.4, rebuildGrowth = 1.25 },
	base = { name = "Clan Shrine", pos = V(15, 0, 26) },
	-- Same rule as map 1: no building on the shrine roof or the portal mouth.
	noBuild = {
		{ pos = V(15, 0, 30), radius = 9 },
		{ pos = V(-45, 0, -90), radius = 6 },
	},
	ground = {
		allow = {
			{ kind = "rect", minX = -70, maxX = 55, minZ = -104, maxZ = -67 }, -- north bank
			{ kind = "rect", minX = -32, maxX = 14, minZ = -53, maxZ = -39 }, -- Twin Gate Isle
			{ kind = "rect", minX = -22, maxX = 18, minZ = -25, maxZ = -3 }, -- Heron Isle
			{ kind = "rect", minX = -70, maxX = 55, minZ = 11, maxZ = 46 }, -- south bank
			{ kind = "disc", x = 38, z = -46, r = 8 }, -- east reed bar
			{ kind = "disc", x = -43, z = -14, r = 8 }, -- west reed bar
		},
	},
	camera = { focus = V(-8, 0, -30), offset = V(0, 44, 52) },
}
