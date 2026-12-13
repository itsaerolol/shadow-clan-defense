-- Map 2, Bamboo Marsh (m6-spec 4.2, world-pass-spec 2.7). One winding lane of 284 studs on a plank walkway over shallow
-- water. Ninjas stand only on the banks, the isles and the reed bars (`ground.allow`); elsewhere a
-- placement is refused WATER. Path distance d: Reed Gate 73, Mist Gate 163, shrine 284.
local V = Vector3.new

return {
	id = "bamboo_marsh",
	name = "Bamboo Marsh",
	road = {
		start = V(-47.70, 0, -85.16), -- portal
		heading = 90,
		pieces = {
			{ 6, 0 }, { 8, 25 }, { 26, -115 }, { 14, -12 }, { 10, 12 }, -- north bank, out over the water
			{ 13, 0 }, -- Reed Gate at d 73
			{ 12, 0 }, { 42, 180 }, -- east hairpin
			{ 6, -8 }, { 11, 16 }, { 6, -8 }, -- weave
			{ 16, 0 }, -- Mist Gate at d 163
			{ 55, -180 }, -- west hairpin
			{ 8, 35 }, { 16, -70 }, { 8, 35 }, -- S on the south leg
			{ 20, 90 }, { 7, 0 }, -- Clan Shrine at d 284
		},
	},
	laneWidth = 6,
	spawn = V(-10, 0, 24),
	bounds = { minX = -70, maxX = 55, minZ = -104, maxZ = 46 },
	gates = {
		{ id = "reed", name = "Reed Gate", d = 73, pos = V(-4.85, 0, -55.49), startHp = 320, fortifyAdd = 100, fortifyPrice = 250, rebuildPrice = 300 },
		{ id = "mist", name = "Mist Gate", d = 163, pos = V(-20.78, 0, -28.75), startHp = 420, fortifyAdd = 150, fortifyPrice = 350, rebuildPrice = 450 },
	},
	gate = { levels = 5, fortifyGrowth = 1.4, rebuildGrowth = 1.25 },
	base = { name = "Clan Shrine", pos = V(15, 0, 26) },
	-- Same rule as map 1: no building on the shrine roof or the portal mouth.
	noBuild = {
		{ pos = V(15, 0, 30), radius = 9 },
		{ pos = V(-47.70, 0, -87.16), radius = 6 },
	},
	ground = {
		allow = {
			{ kind = "rect", minX = -70, maxX = 55, minZ = -104, maxZ = -62.5 }, -- north bank
			{ kind = "rect", minX = -35, maxX = 11, minZ = -48.5, maxZ = -35.5 }, -- Twin Gate Isle
			{ kind = "rect", minX = -30, maxX = 14, minZ = -21.75, maxZ = -0.75 }, -- Heron Isle
			{ kind = "rect", minX = -70, maxX = 55, minZ = 11, maxZ = 46 }, -- south bank
			{ kind = "disc", x = 38, z = -42, r = 8 }, -- east reed bar
			{ kind = "disc", x = -56, z = -11.25, r = 8 }, -- west reed bar
		},
	},
	chevrons = { main = { 12, 44, 62, 100, 140, 152, 190, 232 } },
	camera = { focus = V(-8, 0, -30), offset = V(0, 44, 52) },
}
