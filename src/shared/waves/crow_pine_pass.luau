-- Map 1 waves (solo counts). m2-spec §7.4.
-- Group: { type, element, count, gap (s between spawns), delay (s after the wave starts) }.
-- Boss group: { type = "boss", boss = id, hp = solo HP, reward, leak = "half" | "all", delay }.
local function g(type: string, element: string, count: number, gap: number, delay: number)
	return { type = type, element = element, count = count, gap = gap, delay = delay }
end

return {
	{ hp = 1.00, timer = 50, bonus = 80, groups = { g("gaki", "Wind", 10, 1.6, 0) } },
	{ hp = 1.05, timer = 50, bonus = 90, groups = { g("gaki", "Earth", 12, 1.4, 0) } },
	{ hp = 1.10, timer = 50, bonus = 105, groups = { g("gaki", "Wind", 8, 1.4, 0), g("kakeri", "Water", 8, 0.9, 8) } },
	{ hp = 1.20, timer = 55, bonus = 115, groups = { g("gaki", "Fire", 14, 1.2, 0), g("dozan", "Earth", 2, 6, 6) } },
	{
		hp = 1.30,
		timer = 55,
		bonus = 130,
		groups = { g("kakeri", "Wind", 12, 0.8, 0), g("gaki", "Water", 10, 1.2, 6), g("dozan", "Fire", 2, 6, 10) },
	},
	{
		hp = 1.45,
		timer = 85,
		bonus = 195,
		groups = {
			g("gaki", "Earth", 10, 1.2, 0),
			{ type = "boss", boss = "gan", element = "Earth", count = 1, gap = 0, delay = 12, hp = 1600, reward = 325, leak = "half" },
			g("kakeri", "Earth", 8, 0.9, 16),
		},
	},
	{
		hp = 1.60,
		timer = 55,
		bonus = 155,
		groups = { g("gaki", "Water", 16, 1.0, 0), g("kakeri", "Fire", 8, 0.8, 6), g("dozan", "Wind", 3, 5, 10) },
	},
	{ hp = 1.80, timer = 55, bonus = 170, groups = { g("kakeri", "Earth", 20, 0.6, 0), g("dozan", "Water", 4, 4, 8) } },
	{
		hp = 2.00,
		timer = 60,
		bonus = 180,
		groups = { g("gaki", "Fire", 18, 0.9, 0), g("kakeri", "Wind", 12, 0.7, 6), g("dozan", "Earth", 4, 4, 10) },
	},
	{
		hp = 2.20,
		timer = 60,
		bonus = 195,
		groups = { g("dozan", "Fire", 3, 4, 0), g("gaki", "Wind", 16, 0.9, 4), g("dozan", "Water", 3, 4, 12) },
	},
	{
		hp = 2.50,
		timer = 65,
		bonus = 210,
		groups = {
			g("gaki", "Earth", 10, 0.9, 0),
			g("kakeri", "Fire", 16, 0.6, 4),
			g("gaki", "Water", 10, 0.9, 10),
			g("dozan", "Wind", 5, 3.5, 14),
		},
	},
	{
		hp = 2.80,
		timer = nil, -- last wave: no timer, no skip
		bonus = 0,
		groups = {
			g("gaki", "Fire", 16, 0.9, 0),
			g("dozan", "Fire", 4, 4, 6),
			{ type = "boss", boss = "homura", element = "Fire", count = 1, gap = 0, delay = 12, hp = 3600, reward = 0, leak = "all" },
			g("kakeri", "Fire", 10, 0.7, 18),
		},
	},
}
