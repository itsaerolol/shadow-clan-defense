-- Gate call tables and pure functions (gate-system-spec 9). The roll and the ODDS sheet both read
-- these, so what the player is shown is what the server rolls. Scrolls, rarity weights, prices and
-- guarantee sizes are the ninja ones, read from Recruit and never copied.
local GateRoster = require(script.Parent.GateRoster)
local Rarity = require(script.Parent.Rarity)
local Recruit = require(script.Parent.Recruit)

local GateDraft = {}

GateDraft.PRICE = Recruit.PRICE
GateDraft.OATH_SIZE = Recruit.OATH_SIZE
GateDraft.LEGEND_SIZE = Recruit.LEGEND_SIZE
GateDraft.advance = Recruit.advance -- the same two counters, kept in gates.pity

-- The featured Epic and Legendary gate of a scroll.
function GateDraft.featured(scrollId: string): { epic: string?, legendary: string? }
	local element = Recruit.ELEMENT[scrollId]
	local out = {}
	for _, g in GateRoster.POOL do
		if g.element == element then
			if g.rarity == "Epic" then
				out.epic = g.id
			elseif g.rarity == "Legendary" then
				out.legendary = g.id
			end
		end
	end
	return out
end

-- Which table the next gate call uses: first gate call, then Legend Oath, then Oath sealed.
function GateDraft.tableFor(pity: { oath: number?, legend: number? }, flags: { [string]: any }): string
	return Recruit.tableFor(pity, { firstCall = flags.firstGateCall })
end

local function pool(rarity: string, scrollId: string): ({ { id: string, w: number } }, number)
	local element = Recruit.ELEMENT[scrollId]
	local list, sum = {}, 0
	for _, g in GateRoster.POOL do
		if g.rarity == rarity then
			local w = if Recruit.FEATURED[rarity] and g.element == element then Recruit.FEATURED_WEIGHT else 1
			table.insert(list, { id = g.id, w = w })
			sum += w
		end
	end
	return list, sum
end

-- Per gate odds for a table on a scroll, in basis points, in roster order by rarity.
function GateDraft.oddsList(tableId: string, scrollId: string): { { gateId: string, bp: number } }
	local weights = Recruit.TABLES[tableId]
	local out = {}
	for _, rarity in Rarity.ORDER do
		local list, sum = pool(rarity, scrollId)
		for _, x in list do
			table.insert(out, { gateId = x.id, bp = weights[rarity] * x.w / sum })
		end
	end
	return out
end

-- Percentages to 2 places that sum to exactly 100.00: Recruit's rounding on gate rows.
function GateDraft.percentList(odds: { { gateId: string, bp: number } }): { { gateId: string, hundredths: number, text: string } }
	local rows = {}
	for i, o in odds do
		rows[i] = { unitId = o.gateId, bp = o.bp }
	end
	local out = {}
	for i, r in Recruit.percentList(rows) do
		out[i] = { gateId = r.unitId, hundredths = r.hundredths, text = r.text }
	end
	return out
end

local function pick(rng: Random, rarity: string, scrollId: string): string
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

-- One roll: rarity from the table, then the gate inside the rarity. Returns gateId, rarity.
function GateDraft.roll(rng: Random, tableId: string, scrollId: string): (string, string)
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
	return pick(rng, rarity, scrollId), rarity
end

-- Pure simulation for checks: n calls from a fresh state (first call already made).
function GateDraft.simulate(rng: Random, n: number, guarantees: boolean, scrollId: string)
	local pity = { oath = 0, legend = 0 }
	local flags = { firstGateCall = true }
	local byGate, byRarity, byTable = {}, {}, {}
	for _ = 1, n do
		local t = if guarantees then GateDraft.tableFor(pity, flags) else "standard"
		local id, rarity = GateDraft.roll(rng, t, scrollId)
		byGate[id] = (byGate[id] or 0) + 1
		byRarity[rarity] = (byRarity[rarity] or 0) + 1
		byTable[t] = (byTable[t] or 0) + 1
		GateDraft.advance(pity, rarity)
	end
	return { byGate = byGate, byRarity = byRarity, byTable = byTable, n = n }
end

return GateDraft
