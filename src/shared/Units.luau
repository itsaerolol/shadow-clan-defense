-- The four ninjas. Level 1 is bought with `cost`; each later level lists its upgrade cost.
-- m2-spec §4.2. Tune here, never in logic.
local Units = {}

Units.list = {
	{
		id = "kaen",
		name = "Kaen",
		element = "Fire",
		role = "Striker",
		rarity = "Common",
		cost = 250,
		cap = 6,
		levels = {
			{ damage = 20, range = 16, cooldown = 0.90 },
			{ damage = 30, range = 18, cooldown = 0.80, cost = 200 },
			{ damage = 45, range = 20, cooldown = 0.70, cost = 350 },
			{ damage = 68, range = 22, cooldown = 0.60, cost = 650 },
		},
	},
	{
		id = "soyo",
		name = "Soyo",
		element = "Wind",
		role = "Rapid",
		rarity = "Common",
		cost = 300,
		cap = 6,
		levels = {
			{ damage = 8, range = 14, cooldown = 0.30 },
			{ damage = 11, range = 15, cooldown = 0.27, cost = 250 },
			{ damage = 15, range = 16, cooldown = 0.24, cost = 400 },
			{ damage = 21, range = 17, cooldown = 0.20, cost = 700 },
		},
	},
	{
		id = "iwao",
		name = "Iwao",
		element = "Earth",
		role = "Splash",
		rarity = "Common",
		cost = 400,
		cap = 4,
		levels = {
			{ damage = 26, range = 15, cooldown = 1.60, splash = 7.0 },
			{ damage = 38, range = 16, cooldown = 1.50, splash = 7.5, cost = 300 },
			{ damage = 54, range = 17, cooldown = 1.40, splash = 8.0, cost = 450 },
			{ damage = 78, range = 18, cooldown = 1.30, splash = 9.0, cost = 750 },
		},
	},
	{
		id = "shizuku",
		name = "Shizuku",
		element = "Water",
		role = "Slow",
		rarity = "Common",
		cost = 350,
		cap = 3,
		levels = {
			{ damage = 12, range = 18, cooldown = 1.00, slow = 0.35, slowTime = 3.0 },
			{ damage = 17, range = 19, cooldown = 0.95, slow = 0.40, slowTime = 3.0, cost = 250 },
			{ damage = 24, range = 20, cooldown = 0.90, slow = 0.45, slowTime = 3.5, cost = 400 },
			{ damage = 34, range = 22, cooldown = 0.80, slow = 0.50, slowTime = 4.0, cost = 650 },
		},
	},
}

Units.byId = {}
for _, u in Units.list do
	Units.byId[u.id] = u
end

function Units.get(id: any)
	return if type(id) == "string" then Units.byId[id] else nil
end

return Units
