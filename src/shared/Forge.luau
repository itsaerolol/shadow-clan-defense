--!strict
-- Forge recipes and drops (m6-spec 9.2, 9.4). Pure: the server and the panel read the same
-- numbers. "Horn" is the horn of the piece's element; "home" is Pine Cord for Fire and Earth
-- pieces, Marsh Reed for Wind and Water pieces.
local Gear = require(script.Parent.Gear)

local F = {}

F.MATERIALS = {
	{ id = "iron", name = "Iron Sand" },
	{ id = "cord", name = "Pine Cord" },
	{ id = "reed", name = "Marsh Reed" },
	{ id = "coal", name = "Ember Coal" },
	{ id = "horn_earth", name = "Stone Horn", element = "Earth", boss = "Gan" },
	{ id = "horn_fire", name = "Cinder Horn", element = "Fire", boss = "Homura" },
	{ id = "horn_wind", name = "Gale Horn", element = "Wind", boss = "Arashi" },
	{ id = "horn_water", name = "Tide Horn", element = "Water", boss = "Uzu" },
}
F.byId = {} :: { [string]: any }
for _, m in F.MATERIALS do
	F.byId[m.id] = m
end

function F.horn(element: string): string
	return "horn_" .. string.lower(element)
end
local function home(element: string): string
	return if element == "Fire" or element == "Earth" then "cord" else "reed"
end

-- Craft and temper rows: { iron, koban, others = { { id, n } } }. `horn` and `home` resolve per piece.
local CRAFT = {
	plainWeapon = { iron = 8, koban = 200, others = {} },
	plainCharm = { iron = 6, koban = 200, others = { { "cord", 4 } } },
	elementWeapon = { iron = 20, koban = 600, others = { { "horn", 2 } } },
	elementCharm = { iron = 14, koban = 500, others = { { "horn", 1 }, { "home", 8 } } },
}
local TEMPER = {
	plain = {
		{ iron = 6, koban = 150, others = {} },
		{ iron = 10, koban = 250, others = {} },
		{ iron = 14, koban = 400, others = { { "cord", 4 } } },
		{ iron = 18, koban = 600, others = { { "reed", 4 } } },
		{ iron = 24, koban = 900, others = { { "coal", 4 } } },
	},
	element = {
		{ iron = 10, koban = 300, others = { { "horn", 1 } } },
		{ iron = 16, koban = 500, others = { { "horn", 2 } } },
		{ iron = 22, koban = 800, others = { { "horn", 3 }, { "reed", 6 } } },
		{ iron = 30, koban = 1200, others = { { "horn", 4 }, { "coal", 6 } } },
		{ iron = 40, koban = 1800, others = { { "horn", 6 }, { "coal", 10 } } },
	},
}
F.CRAFT, F.TEMPER = CRAFT, TEMPER

export type Cost = { mats: { { id: string, n: number } }, koban: number }

-- The cost to reach `level` (0 = craft). Rows in order: iron, the others, then koban last.
function F.cost(gearId: string, level: number): Cost?
	local p = Gear.get(gearId)
	if not p or level < 0 or level > Gear.MAX_LEVEL then
		return nil
	end
	local row
	if level == 0 then
		local kind = (if p.element then "element" else "plain") .. (if p.slot == "weapon" then "Weapon" else "Charm")
		row = CRAFT[kind]
	else
		row = TEMPER[if p.element then "element" else "plain"][level]
	end
	local mats = { { id = "iron", n = row.iron } }
	for _, o in row.others do
		local id = o[1]
		if id == "horn" then
			id = F.horn(p.element :: string)
		elseif id == "home" then
			id = home(p.element :: string)
		end
		table.insert(mats, { id = id, n = o[2] })
	end
	return { mats = mats, koban = row.koban }
end

-- Can these stacks and this wallet pay? Returns ok and the short rows { id, have, need }
-- ("koban" for the wallet).
function F.can(stacks: { [string]: number }, koban: number, cost: Cost): (boolean, { { id: string, have: number, need: number } })
	local short = {}
	for _, m in cost.mats do
		local have = stacks[m.id] or 0
		if have < m.n then
			table.insert(short, { id = m.id, have = have, need = m.n })
		end
	end
	if koban < cost.koban then
		table.insert(short, { id = "koban", have = koban, need = cost.koban })
	end
	return #short == 0, short
end

local function round(x: number): number
	return math.floor(x + 0.5)
end

-- One match's materials (9.2). f: difficulty reward factor; m: map factor; material: the map's
-- material id; horns: horns per boss; bosses: elements of the bosses killed this match.
-- bonus (m7-spec 10.6): extra shares { iron, mapMat }. Horns are never boosted.
function F.drops(wavesCleared: number, won: boolean, f: number, m: number, material: string, horns: number, bosses: { string }, bonus: any?): { [string]: number }
	local extra = bonus or {}
	local out = {}
	if wavesCleared <= 0 then
		return out
	end
	local w = if won then 1 else 0
	out.iron = round((2 * wavesCleared + 6 * w) * f * m * (1 + (extra.iron or 0)))
	out[material] = round((0.5 * wavesCleared + 2 * w) * f * (1 + (extra.mapMat or 0)))
	for _, e in bosses do
		local id = F.horn(e)
		out[id] = (out[id] or 0) + horns
	end
	return out
end

-- Adds to a stack without passing the cap (9.2): what does not fit is not added.
function F.add(stacks: { [string]: number }, id: string, n: number, cap: number): number
	local have = stacks[id] or 0
	local new = math.min(cap, have + n)
	stacks[id] = new
	return new - have
end

return F
