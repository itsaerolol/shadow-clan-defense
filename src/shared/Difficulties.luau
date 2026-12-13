--!strict
-- Difficulties (m6-spec 7.2; replaces m4-spec 5.3's first pass). Counts, timers, income, prices,
-- gate HP, co-op factors and the wave table never change with difficulty.
-- hp: oni HP, bosses and shells too. speed: oni speed. shrine: Clan Shrine HP solo (scaled by the
-- co-op factor as before). omens: how many the map's list gives (Maps.omens). reward (f): koban,
-- XP and materials. horns: horns per boss killed. unlock: the difficulty to win first, on the
-- same map, by the party leader.
export type Difficulty = {
	id: string,
	name: string,
	hp: number,
	speed: number,
	shrine: number,
	omens: number,
	reward: number,
	horns: number,
	unlock: string?,
	seal: string,
	order: number,
	eyes: Color3?, -- oni eye colour (m6-spec 7.2); nil keeps the look's own
}

local rows: { Difficulty } = {
	{ id = "normal", name = "Normal", hp = 1.0, speed = 1.0, shrine = 20, omens = 0, reward = 1.0, horns = 1, unlock = nil, seal = "steel", order = 1 },
	{ id = "hard", name = "Hard", hp = 1.4, speed = 1.0, shrine = 15, omens = 1, reward = 1.5, horns = 2, unlock = "normal", seal = "ember", order = 2 },
	{ id = "nightfall", name = "Nightfall", hp = 1.8, speed = 1.1, shrine = 10, omens = 2, reward = 2.25, horns = 3, unlock = "hard", seal = "crimson", order = 3, eyes = Color3.fromRGB(255, 56, 40) },
}

local D = {}
D.list = rows
D.byId = {} :: { [string]: Difficulty }
for _, r in rows do
	D.byId[r.id] = r
end

function D.get(id: any): Difficulty?
	if type(id) ~= "string" then
		return nil
	end
	return D.byId[id]
end

return D
