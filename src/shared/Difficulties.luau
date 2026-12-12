--!strict
-- Difficulties (m4-spec 5.3). Factors are a first pass; M6 retunes them. Gate HP, shrine HP,
-- income and prices never change with difficulty. `unlock` is the id that must be won first,
-- on the same map, by the party leader.
export type Difficulty = { id: string, name: string, hp: number, speed: number, reward: number, unlock: string?, seal: string, order: number }

local rows: { Difficulty } = {
	{ id = "normal", name = "Normal", hp = 1.0, speed = 1.0, reward = 1.0, unlock = nil, seal = "steel", order = 1 },
	{ id = "hard", name = "Hard", hp = 1.6, speed = 1.0, reward = 1.5, unlock = "normal", seal = "ember", order = 2 },
	{ id = "nightfall", name = "Nightfall", hp = 2.4, speed = 1.1, reward = 2.25, unlock = "hard", seal = "crimson", order = 3 },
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
