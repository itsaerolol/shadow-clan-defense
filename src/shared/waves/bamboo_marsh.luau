-- Bamboo Marsh, 14 waves (m6-spec 4.4). Solo counts.
-- Group: { type, element, count, gap, delay, lane? }. lane defaults to the map's first lane.
-- Boss rows add aura, shield, shieldRegenDelay, gateHitMult (m6-spec 6.2 to 6.4).
local function g(type: string, element: string, count: number, gap: number, delay: number, lane: string?)
	return { type = type, element = element, count = count, gap = gap, delay = delay, lane = lane }
end

return {
	{ hp = 1.00, timer = 50, bonus = 80, groups = {
		g("gaki", "Water", 10, 1.5, 0),
	} },
	{ hp = 1.05, timer = 50, bonus = 90, groups = {
		g("gaki", "Wind", 8, 1.4, 0),
		g("kakeri", "Wind", 6, 1.0, 8),
	} },
	{ hp = 1.15, timer = 50, bonus = 105, groups = {
		g("gaki", "Water", 12, 1.3, 0),
		g("tobi", "Wind", 4, 2.0, 8),
	} },
	{ hp = 1.25, timer = 50, bonus = 115, groups = {
		g("kakeri", "Water", 12, 0.8, 0),
		g("gaki", "Earth", 10, 1.2, 5),
		g("dozan", "Water", 1, 0, 10),
	} },
	{ hp = 1.35, timer = 55, bonus = 130, groups = {
		g("gaki", "Wind", 14, 1.1, 0),
		g("tobi", "Wind", 8, 1.5, 6),
		g("dozan", "Wind", 2, 6, 10),
	} },
	{ hp = 1.50, timer = 55, bonus = 145, groups = {
		g("kakeri", "Water", 16, 0.7, 0),
		g("gaki", "Fire", 12, 1.1, 6),
		g("dozan", "Water", 3, 5, 10),
	} },
	{ hp = 1.60, timer = 80, bonus = 210, groups = {
		g("gaki", "Wind", 12, 1.1, 0),
		{ type = "boss", boss = "arashi", element = "Wind", count = 1, gap = 0, delay = 12, hp = 2000, reward = 325, leak = "half", aura = { kind = "haste", radius = 14, factor = 1.3 } },
		g("kakeri", "Wind", 14, 0.8, 16),
		g("tobi", "Wind", 6, 1.5, 22),
	} },
	{ hp = 1.80, timer = 55, bonus = 155, groups = {
		g("gaki", "Water", 18, 1.0, 0),
		g("tobi", "Water", 10, 1.2, 6),
		g("dozan", "Earth", 3, 5, 10),
	} },
	{ hp = 2.00, timer = 55, bonus = 170, groups = {
		g("kakeri", "Wind", 22, 0.6, 0),
		g("dozan", "Water", 4, 4, 8),
		g("gaki", "Water", 8, 1.0, 12),
	} },
	{ hp = 2.20, timer = 55, bonus = 180, groups = {
		g("gaki", "Earth", 18, 0.9, 0),
		g("tobi", "Wind", 12, 1.0, 6),
		g("dozan", "Wind", 4, 4, 10),
	} },
	{ hp = 2.45, timer = 60, bonus = 195, groups = {
		g("dozan", "Water", 4, 4, 0),
		g("gaki", "Water", 18, 0.9, 4),
		g("kakeri", "Fire", 14, 0.6, 10),
		g("dozan", "Wind", 2, 5, 14),
	} },
	{ hp = 2.70, timer = 60, bonus = 210, groups = {
		g("gaki", "Wind", 14, 0.9, 0),
		g("tobi", "Wind", 14, 0.9, 4),
		g("kakeri", "Water", 16, 0.6, 10),
		g("dozan", "Water", 5, 3.5, 14),
	} },
	{ hp = 3.00, timer = 60, bonus = 220, groups = {
		g("gaki", "Water", 16, 0.8, 0),
		g("dozan", "Earth", 4, 4, 4),
		g("tobi", "Water", 12, 1.0, 10),
		g("kakeri", "Wind", 16, 0.6, 14),
		g("dozan", "Water", 3, 4, 18),
	} },
	{ hp = 3.40, timer = nil, bonus = 0, groups = {
		g("gaki", "Water", 18, 0.9, 0),
		g("dozan", "Water", 4, 4, 6),
		{ type = "boss", boss = "uzu", element = "Water", count = 1, gap = 0, delay = 14, hp = 4200, reward = 0, leak = "all", shield = 600, shieldRegenDelay = 4.0 },
		g("tobi", "Water", 10, 1.0, 18),
		g("kakeri", "Water", 14, 0.7, 22),
	} },
}
