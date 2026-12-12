--!strict
-- Recruit tables and pure functions (m5-spec 6). The roll and the ODDS sheet both read these, so
-- what the player is shown is what the server rolls (6.8, test Q2). No state lives here: the
-- server passes its generator, the counters and the flags in.
local Units = require(script.Parent.Units)
local Rarity = require(script.Parent.Rarity)

local Recruit = {}

Recruit.PRICE = { [1] = 100, [5] = 450 } -- koban; CALL 5 is 10% off
Recruit.COUNTS = { 1, 5 }
Recruit.DAY = 86400

-- One scroll per element, a new one every day at 00:00 UTC (6.3).
Recruit.ORDER = { "Fire", "Wind", "Earth", "Water" }
Recruit.SCROLLS = { "scroll_fire", "scroll_wind", "scroll_earth", "scroll_water" }
Recruit.ELEMENT = { scroll_fire = "Fire", scroll_wind = "Wind", scroll_earth = "Earth", scroll_water = "Water" }

-- Rarity weights out of 10,000 (6.4), in Rarity.ORDER.
Recruit.TABLES = {
	standard = { Common = 6000, Rare = 2800, Epic = 900, Legendary = 300 },
	first = { Common = 0, Rare = 7000, Epic = 2250, Legendary = 750 },
	oath = { Common = 0, Rare = 0, Epic = 7500, Legendary = 2500 },
	legend = { Common = 0, Rare = 0, Epic = 0, Legendary = 10000 },
}
Recruit.TABLE_IDS = { "standard", "first", "oath", "legend" }
Recruit.TOTAL = 10000

-- Inside a rarity: the scroll's featured Epic and Legendary weigh 3, the rest 1 (6.4).
Recruit.FEATURED_WEIGHT = 3
Recruit.FEATURED = { Epic = true, Legendary = true }

-- Guarantees (6.5). Oath Card: 10 stamps, the 10th call is Epic or better. Legend Oath: the 50th.
Recruit.OATH_SIZE = 10
Recruit.LEGEND_SIZE = 50

-- The scroll open at `now` (server seconds), its element and when it closes.
function Recruit.scrollAt(now: number): (string, string, number)
	local day = math.floor(now / Recruit.DAY)
	local i = (day % 4) + 1
	return Recruit.SCROLLS[i], Recruit.ORDER[i], (day + 1) * Recruit.DAY
end

-- The featured Epic and Legendary of a scroll.
function Recruit.featured(scrollId: string): { epic: string?, legendary: string? }
	local element = Recruit.ELEMENT[scrollId]
	local out = {}
	for _, u in Units.list do
		if u.element == element then
			if u.rarity == "Epic" then
				out.epic = u.id
			elseif u.rarity == "Legendary" then
				out.legendary = u.id
			end
		end
	end
	return out
end

-- Which table the next call uses: first call, then Legend Oath, then Oath sealed, then standard.
function Recruit.tableFor(pity: { oath: number?, legend: number? }, flags: { [string]: any }): string
	if not flags.firstCall then
		return "first"
	elseif (pity.legend or 0) >= Recruit.LEGEND_SIZE - 1 then
		return "legend"
	elseif (pity.oath or 0) >= Recruit.OATH_SIZE - 1 then
		return "oath"
	end
	return "standard"
end

-- Units of one rarity with their weights on a scroll, in collection order.
local function pool(rarity: string, scrollId: string): ({ { id: string, w: number } }, number)
	local element = Recruit.ELEMENT[scrollId]
	local list, sum = {}, 0
	for _, u in Units.list do
		if u.rarity == rarity then
			local w = if Recruit.FEATURED[rarity] and u.element == element then Recruit.FEATURED_WEIGHT else 1
			table.insert(list, { id = u.id, w = w })
			sum += w
		end
	end
	return list, sum
end

-- Per-ninja odds for a table on a scroll, in basis points (may be fractional), collection order.
function Recruit.oddsList(tableId: string, scrollId: string): { { unitId: string, bp: number } }
	local weights = Recruit.TABLES[tableId]
	local out = {}
	for _, rarity in Rarity.ORDER do
		local list, sum = pool(rarity, scrollId)
		for _, x in list do
			table.insert(out, { unitId = x.id, bp = weights[rarity] * x.w / sum })
		end
	end
	return out
end

-- Percentages to 2 places that sum to exactly 100.00 (largest remainder, 6.8). Rows with the
-- same odds are one group and move together, so equal chances always show the same digits
-- (review L7): groups take their +0.01 by largest remainder while they fit in what is left;
-- only if no group fits does one group split (none of the 16 tables needs that today).
-- Each row gets `hundredths` (a whole number) and `text` such as "4.50%".
function Recruit.percentList(odds: { { unitId: string, bp: number } }): { { unitId: string, hundredths: number, text: string } }
	local out, used = {}, 0
	local groups, byKey = {}, {}
	for i, o in odds do
		local whole = math.floor(o.bp + 1e-9)
		out[i] = { unitId = o.unitId, hundredths = whole, text = "" }
		used += whole
		local key = string.format("%.6f", o.bp)
		local g = byKey[key]
		if not g then
			g = { r = o.bp - whole, rows = {}, first = i, done = false }
			byKey[key] = g
			table.insert(groups, g)
		end
		table.insert(g.rows, i)
	end
	table.sort(groups, function(a, b)
		if math.abs(a.r - b.r) > 1e-9 then
			return a.r > b.r
		end
		return a.first < b.first
	end)
	local left = Recruit.TOTAL - used
	for _, g in groups do -- whole groups first, by largest remainder
		if left > 0 and g.r > 1e-9 and #g.rows <= left then
			for _, i in g.rows do
				out[i].hundredths += 1
			end
			left -= #g.rows
			g.done = true
		end
	end
	for _, g in groups do -- what is left splits one group: unavoidable when equal odds are thirds
		if g.done then
			continue
		end
		for _, i in g.rows do
			if left > 0 and g.r > 1e-9 then
				out[i].hundredths += 1
				left -= 1
			end
		end
	end
	for _, row in out do
		row.text = string.format("%d.%02d%%", row.hundredths // 100, row.hundredths % 100)
	end
	return out
end

-- The ninja inside a rarity, by the scroll's weights.
function Recruit.pick(rng: Random, rarity: string, scrollId: string): string
	local list, sum = pool(rarity, scrollId)
	local k = rng:NextInteger(1, sum)
	for _, x in list do
		k -= x.w
		if k <= 0 then
			return x.id
		end
	end
	return list[#list].id
end

-- One roll: rarity from the table, then the ninja inside the rarity. `rng` is a Random.
function Recruit.roll(rng: Random, tableId: string, scrollId: string): (string, string)
	local weights = Recruit.TABLES[tableId]
	local r = rng:NextInteger(1, Recruit.TOTAL)
	local rarity = "Common"
	for _, name in Rarity.ORDER do
		r -= weights[name]
		if r <= 0 then
			rarity = name
			break
		end
	end
	return Recruit.pick(rng, rarity, scrollId), rarity
end

-- Counters after a result (6.5): Epic or Legendary clears the Oath Card, Legendary clears both.
-- Capped at one below the size so a forced run can never pass the guarantee.
function Recruit.advance(pity: { oath: number, legend: number }, rarity: string)
	if rarity == "Legendary" then
		pity.oath, pity.legend = 0, 0
	elseif rarity == "Epic" then
		pity.oath = 0
		pity.legend = math.min(pity.legend + 1, Recruit.LEGEND_SIZE - 1)
	else
		pity.oath = math.min(pity.oath + 1, Recruit.OATH_SIZE - 1)
		pity.legend = math.min(pity.legend + 1, Recruit.LEGEND_SIZE - 1)
	end
end

-- Pure simulation for checks (13.1 `recruit sim`): n calls from a fresh state (first call
-- already made). Counts per unit, per rarity and per table.
function Recruit.simulate(rng: Random, n: number, guarantees: boolean, scrollId: string)
	local pity = { oath = 0, legend = 0 }
	local flags = { firstCall = true }
	local byUnit, byRarity, byTable = {}, {}, {}
	for _ = 1, n do
		local t = if guarantees then Recruit.tableFor(pity, flags) else "standard"
		local id, rarity = Recruit.roll(rng, t, scrollId)
		byUnit[id] = (byUnit[id] or 0) + 1
		byRarity[rarity] = (byRarity[rarity] or 0) + 1
		byTable[t] = (byTable[t] or 0) + 1
		Recruit.advance(pity, rarity)
	end
	return { byUnit = byUnit, byRarity = byRarity, byTable = byTable, n = n }
end

return Recruit
