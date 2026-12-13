-- Renew the Oath (m7-spec 6): Oath Marks, the Oath Arts and what a renewal keeps. Pure.
local Training = require(script.Parent.Training)

local O = {}

O.MIN_LEVEL = 20
O.BASE_MARKS = 5 -- at level 20, one more per level past it
O.KOBAN_PER_OATH = 0.02 -- koban from matches
O.KOBAN_CAP = 0.20
O.MAX_RINGS = 5 -- crest rings

-- Stored in `upgrades` beside the Training tracks. kept: a renewal does not reset them.
O.ARTS = {
	{ id = "art_thrift", name = "Thrift", text = "Training costs 4% less", max = 5, costs = { 3, 5, 8, 12, 17 }, per = 0.04, kept = true },
	{ id = "art_memory", name = "Lasting Memory", text = "Keeps 10% of each Training rank", max = 5, costs = { 4, 6, 9, 13, 18 }, per = 0.10, kept = true },
	{ id = "art_lore", name = "Clan Lore", text = "5% more clan XP from matches", max = 5, costs = { 3, 5, 8, 12, 17 }, per = 0.05, kept = true },
	{ id = "art_gift", name = "Open Hand", text = "10% more koban from the Daily Gift", max = 5, costs = { 2, 3, 4, 5, 6 }, per = 0.10, kept = true },
	{ id = "art_order", name = "Fourth Order", text = "A fourth daily Order", max = 1, costs = { 10 }, per = 1, kept = true },
}
O.byId = {} :: { [string]: any }
for _, a in O.ARTS do
	O.byId[a.id] = a
end

function O.marks(level: number): number
	return O.BASE_MARKS + math.max(0, level - O.MIN_LEVEL)
end

-- Marks to buy the next rank, or nil at the maximum or for an unknown art.
function O.artCost(artId: string, rank: number): number?
	local a = O.byId[artId]
	if not a or rank >= a.max then
		return nil
	end
	return a.costs[rank + 1]
end

local function rankOf(upgrades: any, id: string): number
	return math.min(O.byId[id].max, (upgrades and upgrades[id]) or 0)
end

-- The Training price factor from Thrift.
function O.thrift(upgrades: any): number
	return 1 - O.byId.art_thrift.per * rankOf(upgrades, "art_thrift")
end

function O.lore(upgrades: any): number
	return O.byId.art_lore.per * rankOf(upgrades, "art_lore")
end

function O.openHand(upgrades: any): number
	return O.byId.art_gift.per * rankOf(upgrades, "art_gift")
end

-- Daily Order slots on top of the usual count (Fourth Order).
function O.extraOrders(upgrades: any): number
	return rankOf(upgrades, "art_order")
end

function O.kobanBonus(prestige: number): number
	return math.min(O.KOBAN_CAP, O.KOBAN_PER_OATH * math.max(0, prestige))
end

-- The `upgrades` table after a renewal: Arts stay, each Training rank keeps what Lasting Memory
-- holds (rounded down). Unknown keys survive (schema rule 9).
function O.reset(upgrades: { [string]: number }): { [string]: number }
	local keep = O.byId.art_memory.per * rankOf(upgrades, "art_memory")
	local out = {}
	for id, rank in upgrades do
		if Training.byId[id] then
			local n = math.floor(rank * keep + 1e-9)
			if n > 0 then
				out[id] = n
			end
		else
			out[id] = rank
		end
	end
	return out
end

return O
