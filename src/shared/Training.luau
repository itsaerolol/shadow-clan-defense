-- Training and the War Banner (m7-spec 4, 5). Pure data and math.
local T = {}

T.PER_RANK = 0.01 -- every rank is worth 1% of something
T.BASE = { field = 300, hold = 200 } -- koban for the first rank
T.GROWTH = 1.10

-- group "field" acts in the match and goes through the ceiling and the War Banner.
-- group "hold" acts on the buyer's own rewards only.
T.TRACKS = {
	{ id = "steel", name = "Sharper Steel", group = "field", unlock = "train_1", text = "damage for every ninja" },
	{ id = "purse", name = "Full Purse", group = "hold", unlock = "train_1", text = "koban from matches" },
	{ id = "gates", name = "Stout Gates", group = "field", unlock = "train_2", text = "max HP for every gate" },
	{ id = "study", name = "Quick Study", group = "hold", unlock = "train_2", text = "unit XP from matches" },
	{ id = "chest", name = "War Chest", group = "field", unlock = "train_3", text = "start coins" },
	{ id = "tithe", name = "Iron Tithe", group = "hold", unlock = "train_3", text = "Iron Sand from matches" },
}
T.byId = {} :: { [string]: any }
for _, t in T.TRACKS do
	T.byId[t.id] = t
end
T.FIELD = { "steel", "gates", "chest" }

-- Field ranks counted per difficulty. nil: no ceiling (Nightfall).
T.CEILING = { normal = 10, hard = 25 } :: { [string]: number }

local function round10(x: number): number
	return math.floor(x / 10 + 0.5) * 10
end

-- Koban to go from `rank` to rank + 1. thrift: the price factor from the Thrift art (1 = none).
function T.cost(trackId: string, rank: number, thrift: number?): number
	local t = T.byId[trackId]
	return round10(T.BASE[t.group] * T.GROWTH ^ rank * (thrift or 1))
end

function T.ceil(rank: number, difficultyId: string): number
	local c = T.CEILING[difficultyId]
	return if c then math.min(rank, c) else rank
end

-- F2: every player uses the same Field ranks: the team's best per track, then the ceiling.
-- team: an array of { name: string?, upgrades: { [trackId]: number } }.
-- Returns { steel, gates, chest, from = { [trackId] = name }, ceiling = number? }.
function T.banner(team: { any }, difficultyId: string): any
	local out = { from = {}, ceiling = T.CEILING[difficultyId] } :: any
	for _, id in T.FIELD do
		local best, who = 0, nil
		for _, p in team do
			local r = (p.upgrades and p.upgrades[id]) or 0
			if r > best then
				best, who = r, p.name
			end
		end
		out[id] = T.ceil(best, difficultyId)
		out.from[id] = who
	end
	return out
end

return T
