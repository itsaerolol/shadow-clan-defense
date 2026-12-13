-- Ember Pass, 15 waves, lanes west and east (m6-spec 5.4). Solo counts.
-- Group: { type, element, count, gap, delay, lane? }. lane defaults to the map's first lane.
-- Boss rows add aura, shield, shieldRegenDelay, gateHitMult (m6-spec 6.2 to 6.4).
local function g(type: string, element: string, count: number, gap: number, delay: number, lane: string?)
	return { type = type, element = element, count = count, gap = gap, delay = delay, lane = lane }
end

return {
	{ hp = 1.00, timer = 45, bonus = 80, groups = {
		g("gaki", "Fire", 6, 1.6, 0, "west"),
		g("gaki", "Earth", 5, 1.6, 4, "east"),
	} },
	{ hp = 1.00, timer = 45, bonus = 90, groups = {
		g("gaki", "Earth", 7, 1.4, 0, "east"),
		g("kakeri", "Fire", 6, 1.0, 6, "west"),
	} },
	{ hp = 1.05, timer = 50, bonus = 105, groups = {
		g("gaki", "Fire", 8, 1.3, 0, "west"),
		g("gaki", "Wind", 6, 1.3, 2, "east"),
		g("kanabo", "Earth", 1, 0, 10, "west"),
	} },
	{ hp = 1.10, timer = 50, bonus = 115, groups = {
		g("kakeri", "Wind", 8, 0.9, 0, "east"),
		g("gaki", "Fire", 9, 1.2, 4, "west"),
		g("kanabo", "Fire", 2, 6, 8, "east"),
	} },
	{ hp = 1.20, timer = 80, bonus = 195, groups = {
		g("gaki", "Earth", 9, 1.2, 0, "east"),
		{ type = "boss", boss = "gan", element = "Earth", count = 1, gap = 0, delay = 12, hp = 1400, reward = 325, leak = "half", lane = "west", gateHitMult = 2 },
		g("kanabo", "Earth", 2, 5, 14, "west"),
		g("kakeri", "Earth", 8, 0.9, 18, "east"),
	} },
	{ hp = 1.30, timer = 50, bonus = 130, groups = {
		g("gaki", "Fire", 11, 1.1, 0, "west"),
		g("gaki", "Water", 10, 1.1, 0, "east"),
		g("dozan", "Fire", 2, 6, 8, "west"),
		g("tobi", "Wind", 5, 1.5, 10, "east"),
	} },
	{ hp = 1.45, timer = 50, bonus = 145, groups = {
		g("gaki", "Fire", 12, 1.0, 0, "west"),
		g("kakeri", "Wind", 12, 0.7, 4, "east"),
		g("dozan", "Water", 2, 5, 8, "east"),
		g("kanabo", "Fire", 2, 5, 10, "west"),
	} },
	{ hp = 1.60, timer = 55, bonus = 155, groups = {
		g("kakeri", "Fire", 14, 0.6, 0, "west"),
		g("gaki", "Water", 12, 1.0, 2, "east"),
		g("tobi", "Wind", 8, 1.2, 8, "west"),
		g("dozan", "Earth", 3, 4, 10, "east"),
	} },
	{ hp = 1.75, timer = 55, bonus = 170, groups = {
		g("gaki", "Earth", 14, 0.9, 0, "west"),
		g("gaki", "Fire", 12, 0.9, 0, "east"),
		g("kanabo", "Earth", 3, 4, 8, "east"),
		g("dozan", "Fire", 2, 4, 10, "west"),
	} },
	{ hp = 1.95, timer = 85, bonus = 235, groups = {
		g("gaki", "Water", 14, 0.9, 0, "west"),
		{ type = "boss", boss = "uzu", element = "Water", count = 1, gap = 0, delay = 12, hp = 2000, reward = 390, leak = "half", lane = "east", shield = 400, shieldRegenDelay = 4.0 },
		g("tobi", "Water", 8, 1.0, 14, "west"),
		g("kakeri", "Water", 12, 0.7, 18, "east"),
		g("dozan", "Water", 2, 4, 22, "west"),
	} },
	{ hp = 2.15, timer = 55, bonus = 180, groups = {
		g("gaki", "Fire", 16, 0.8, 0, "west"),
		g("gaki", "Wind", 14, 0.8, 2, "east"),
		g("dozan", "Earth", 3, 4, 8, "west"),
		g("kanabo", "Wind", 3, 3.5, 10, "east"),
	} },
	{ hp = 2.40, timer = 60, bonus = 195, groups = {
		g("kakeri", "Fire", 18, 0.5, 0, "east"),
		g("dozan", "Fire", 4, 3.5, 4, "west"),
		g("gaki", "Earth", 14, 0.8, 8, "west"),
		g("tobi", "Wind", 10, 0.9, 10, "east"),
	} },
	{ hp = 2.65, timer = 60, bonus = 210, groups = {
		g("gaki", "Water", 16, 0.8, 0, "east"),
		g("kanabo", "Earth", 4, 3, 4, "west"),
		g("kakeri", "Wind", 16, 0.5, 8, "west"),
		g("dozan", "Water", 4, 3.5, 10, "east"),
	} },
	{ hp = 2.85, timer = 60, bonus = 220, groups = {
		g("dozan", "Fire", 3, 3.5, 0, "west"),
		g("dozan", "Wind", 2, 3.5, 2, "east"),
		g("gaki", "Fire", 14, 0.8, 6, "west"),
		g("gaki", "Wind", 14, 0.8, 6, "east"),
		g("kanabo", "Fire", 3, 3, 14, "west"),
		g("tobi", "Wind", 8, 0.9, 14, "east"),
	} },
	{ hp = 3.30, timer = nil, bonus = 0, groups = {
		g("gaki", "Fire", 14, 0.9, 0, "west"),
		g("gaki", "Wind", 14, 0.9, 0, "east"),
		g("dozan", "Fire", 3, 4, 6, "west"),
		{ type = "boss", boss = "homura", element = "Fire", count = 1, gap = 0, delay = 12, hp = 3600, reward = 0, leak = "all", lane = "west" },
		g("kanabo", "Fire", 3, 4, 16, "west"),
		{ type = "boss", boss = "arashi", element = "Wind", count = 1, gap = 0, delay = 24, hp = 2600, reward = 0, leak = "all", lane = "east", aura = { kind = "haste", radius = 14, factor = 1.3 } },
		g("kakeri", "Wind", 14, 0.6, 28, "east"),
	} },
}
