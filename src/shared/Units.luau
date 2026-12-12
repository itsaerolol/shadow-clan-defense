-- The 16 ninjas (m5-spec 3): four per element, one per rarity. Level 1 is bought with `cost`;
-- each later tier lists its upgrade cost. The data key `levels` keeps its name; the screen says
-- Tier (M4-12). Order is the collection order: element in wheel order, then rarity. Tune here,
-- never in logic. M2's four (m2-spec 4.2) are unchanged.
-- Optional row fields: prefer ("unslowed" | "unburned" | "unstunned" | "unsoaked"), target
-- (default target mode), chainFalloff. Optional tier fields: splash, slow + slowTime,
-- burn + burnTime, chain, stun, mark + markTime (soak), aura + auraRadius (rally).
local Units = {}

Units.list = {
	{
		id = "kaen", name = "Kaen", element = "Fire", role = "Striker", rarity = "Common",
		cost = 250, cap = 6,
		levels = {
			{ damage = 20, range = 16, cooldown = 0.90 },
			{ damage = 30, range = 18, cooldown = 0.80, cost = 200 },
			{ damage = 45, range = 20, cooldown = 0.70, cost = 350 },
			{ damage = 68, range = 22, cooldown = 0.60, cost = 650 },
		},
	},
	{
		id = "okibi", name = "Okibi", element = "Fire", role = "Burner", rarity = "Rare",
		cost = 350, cap = 4, prefer = "unburned",
		levels = {
			{ damage = 10, range = 15, cooldown = 1.20, burn = 12, burnTime = 3.00 },
			{ damage = 14, range = 16, cooldown = 1.10, burn = 18, burnTime = 3.00, cost = 250 },
			{ damage = 20, range = 17, cooldown = 1.00, burn = 26, burnTime = 3.50, cost = 400 },
			{ damage = 28, range = 19, cooldown = 0.90, burn = 36, burnTime = 4.00, cost = 700 },
		},
	},
	{
		id = "noroshi", name = "Noroshi", element = "Fire", role = "Rally", rarity = "Epic",
		cost = 600, cap = 1,
		levels = {
			{ damage = 14, range = 16, cooldown = 1.00, aura = 0.10, auraRadius = 10 },
			{ damage = 20, range = 17, cooldown = 0.95, aura = 0.13, auraRadius = 11, cost = 450 },
			{ damage = 28, range = 18, cooldown = 0.90, aura = 0.16, auraRadius = 12, cost = 650 },
			{ damage = 40, range = 20, cooldown = 0.80, aura = 0.20, auraRadius = 14, cost = 950 },
		},
	},
	{
		id = "hinowa", name = "Hinowa", element = "Fire", role = "Inferno", rarity = "Legendary",
		cost = 950, cap = 1,
		levels = {
			{ damage = 40, range = 17, cooldown = 1.50, splash = 7.00, burn = 14, burnTime = 3.00 },
			{ damage = 58, range = 18, cooldown = 1.40, splash = 7.50, burn = 20, burnTime = 3.00, cost = 700 },
			{ damage = 82, range = 19, cooldown = 1.30, splash = 8.00, burn = 28, burnTime = 3.50, cost = 1000 },
			{ damage = 115, range = 21, cooldown = 1.20, splash = 9.00, burn = 38, burnTime = 4.00, cost = 1400 },
		},
	},
	{
		id = "soyo", name = "Soyo", element = "Wind", role = "Rapid", rarity = "Common",
		cost = 300, cap = 6,
		levels = {
			{ damage = 8, range = 14, cooldown = 0.30 },
			{ damage = 11, range = 15, cooldown = 0.27, cost = 250 },
			{ damage = 15, range = 16, cooldown = 0.24, cost = 400 },
			{ damage = 21, range = 17, cooldown = 0.20, cost = 700 },
		},
	},
	{
		id = "oroshi", name = "Oroshi", element = "Wind", role = "Sniper", rarity = "Rare",
		cost = 450, cap = 3, target = "Strongest",
		levels = {
			{ damage = 64, range = 26, cooldown = 2.40 },
			{ damage = 96, range = 28, cooldown = 2.30, cost = 300 },
			{ damage = 146, range = 30, cooldown = 2.20, cost = 450 },
			{ damage = 230, range = 32, cooldown = 2.00, cost = 800 },
		},
	},
	{
		id = "tsumuji", name = "Tsumuji", element = "Wind", role = "Chain", rarity = "Epic",
		cost = 600, cap = 2, chainFalloff = 0.70,
		levels = {
			{ damage = 22, range = 15, cooldown = 0.80, chain = 2 },
			{ damage = 33, range = 16, cooldown = 0.75, chain = 2, cost = 450 },
			{ damage = 46, range = 17, cooldown = 0.70, chain = 3, cost = 650 },
			{ damage = 66, range = 18, cooldown = 0.60, chain = 3, cost = 950 },
		},
	},
	{
		id = "nowaki", name = "Nowaki", element = "Wind", role = "Storm", rarity = "Legendary",
		cost = 900, cap = 1, chainFalloff = 0.60,
		levels = {
			{ damage = 13, range = 16, cooldown = 0.30, chain = 2 },
			{ damage = 19, range = 17, cooldown = 0.27, chain = 2, cost = 650 },
			{ damage = 28, range = 18, cooldown = 0.24, chain = 3, cost = 900 },
			{ damage = 42, range = 19, cooldown = 0.20, chain = 3, cost = 1300 },
		},
	},
	{
		id = "iwao", name = "Iwao", element = "Earth", role = "Splash", rarity = "Common",
		cost = 400, cap = 4,
		levels = {
			{ damage = 26, range = 15, cooldown = 1.60, splash = 7.00 },
			{ damage = 38, range = 16, cooldown = 1.50, splash = 7.50, cost = 300 },
			{ damage = 54, range = 17, cooldown = 1.40, splash = 8.00, cost = 450 },
			{ damage = 78, range = 18, cooldown = 1.30, splash = 9.00, cost = 750 },
		},
	},
	{
		id = "tsubute", name = "Tsubute", element = "Earth", role = "Breaker", rarity = "Rare",
		cost = 400, cap = 4, target = "Strongest",
		levels = {
			{ damage = 62, range = 13, cooldown = 1.70 },
			{ damage = 94, range = 14, cooldown = 1.60, cost = 300 },
			{ damage = 144, range = 15, cooldown = 1.50, cost = 450 },
			{ damage = 224, range = 16, cooldown = 1.40, cost = 750 },
		},
	},
	{
		id = "jinari", name = "Jinari", element = "Earth", role = "Stunner", rarity = "Epic",
		cost = 550, cap = 2, prefer = "unstunned",
		levels = {
			{ damage = 24, range = 15, cooldown = 1.60, stun = 0.60 },
			{ damage = 34, range = 16, cooldown = 1.50, stun = 0.70, cost = 400 },
			{ damage = 48, range = 17, cooldown = 1.40, stun = 0.80, cost = 600 },
			{ damage = 68, range = 18, cooldown = 1.20, stun = 1.00, cost = 900 },
		},
	},
	{
		id = "ishizue", name = "Ishizue", element = "Earth", role = "Quake", rarity = "Legendary",
		cost = 1000, cap = 1,
		levels = {
			{ damage = 44, range = 16, cooldown = 1.80, splash = 8.00, stun = 0.50 },
			{ damage = 64, range = 17, cooldown = 1.70, splash = 8.50, stun = 0.60, cost = 700 },
			{ damage = 92, range = 18, cooldown = 1.60, splash = 9.00, stun = 0.70, cost = 1000 },
			{ damage = 130, range = 19, cooldown = 1.50, splash = 10.00, stun = 0.80, cost = 1400 },
		},
	},
	{
		id = "shizuku", name = "Shizuku", element = "Water", role = "Slow", rarity = "Common",
		cost = 350, cap = 3, prefer = "unslowed",
		levels = {
			{ damage = 12, range = 18, cooldown = 1.00, slow = 0.35, slowTime = 3.00 },
			{ damage = 17, range = 19, cooldown = 0.95, slow = 0.40, slowTime = 3.00, cost = 250 },
			{ damage = 24, range = 20, cooldown = 0.90, slow = 0.45, slowTime = 3.50, cost = 400 },
			{ damage = 34, range = 22, cooldown = 0.80, slow = 0.50, slowTime = 4.00, cost = 650 },
		},
	},
	{
		id = "sazanami", name = "Sazanami", element = "Water", role = "Wave", rarity = "Rare",
		cost = 450, cap = 3,
		levels = {
			{ damage = 18, range = 15, cooldown = 0.90, splash = 5.50 },
			{ damage = 26, range = 16, cooldown = 0.85, splash = 6.00, cost = 300 },
			{ damage = 38, range = 17, cooldown = 0.80, splash = 6.50, cost = 450 },
			{ damage = 56, range = 18, cooldown = 0.70, splash = 7.00, cost = 800 },
		},
	},
	{
		id = "mizore", name = "Mizore", element = "Water", role = "Soak", rarity = "Epic",
		cost = 550, cap = 2, prefer = "unsoaked",
		levels = {
			{ damage = 14, range = 17, cooldown = 1.10, mark = 0.10, markTime = 4.00 },
			{ damage = 20, range = 18, cooldown = 1.00, mark = 0.13, markTime = 4.00, cost = 400 },
			{ damage = 28, range = 19, cooldown = 0.90, mark = 0.16, markTime = 5.00, cost = 600 },
			{ damage = 40, range = 20, cooldown = 0.80, mark = 0.20, markTime = 5.00, cost = 900 },
		},
	},
	{
		id = "yunagi", name = "Yunagi", element = "Water", role = "Stillness", rarity = "Legendary",
		cost = 900, cap = 1,
		levels = {
			{ damage = 20, range = 18, cooldown = 1.20, splash = 7.00, slow = 0.40, slowTime = 3.00 },
			{ damage = 29, range = 19, cooldown = 1.10, splash = 7.50, slow = 0.45, slowTime = 3.50, cost = 650 },
			{ damage = 41, range = 20, cooldown = 1.00, splash = 8.00, slow = 0.50, slowTime = 4.00, cost = 900 },
			{ damage = 58, range = 22, cooldown = 0.90, splash = 9.00, slow = 0.55, slowTime = 4.00, cost = 1300 },
		},
	},
}

Units.byId = {}
for _, u in Units.list do
	Units.byId[u.id] = u
end

-- The four every profile starts with (m4-spec 6.8), in their old hotbar order.
Units.STARTERS = { "kaen", "soyo", "iwao", "shizuku" }

function Units.get(id: any)
	return if type(id) == "string" then Units.byId[id] else nil
end

return Units
