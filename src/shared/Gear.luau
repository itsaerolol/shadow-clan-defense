--!strict
-- Gear (m6-spec 9.3). Fixed stats, no rolls. A Weapon adds damage to `power`; a Charm adds range
-- to the Tier's range. Plain gear fits any ninja; element gear fits that element only.
-- stat at temper L = base + step x L (L is 0 to MAX_LEVEL).
export type Piece = { id: string, name: string, slot: string, element: string?, base: number, step: number, order: number }

local G = {}

G.MAX_LEVEL = 5
G.SLOTS = { "weapon", "charm" }

local list: { Piece } = {
	{ id = "iron_kunai", name = "Iron Kunai", slot = "weapon", element = nil, base = 0.03, step = 0.01, order = 1 },
	{ id = "paper_charm", name = "Paper Charm", slot = "charm", element = nil, base = 0.5, step = 0.1, order = 2 },
	{ id = "cinder_blade", name = "Cinder Blade", slot = "weapon", element = "Fire", base = 0.05, step = 0.02, order = 3 },
	{ id = "ember_charm", name = "Ember Charm", slot = "charm", element = "Fire", base = 1.0, step = 0.2, order = 4 },
	{ id = "storm_kunai", name = "Storm Kunai", slot = "weapon", element = "Wind", base = 0.05, step = 0.02, order = 5 },
	{ id = "gale_charm", name = "Gale Charm", slot = "charm", element = "Wind", base = 1.0, step = 0.2, order = 6 },
	{ id = "stone_wraps", name = "Stone Wraps", slot = "weapon", element = "Earth", base = 0.05, step = 0.02, order = 7 },
	{ id = "root_charm", name = "Root Charm", slot = "charm", element = "Earth", base = 1.0, step = 0.2, order = 8 },
	{ id = "tide_needle", name = "Tide Needle", slot = "weapon", element = "Water", base = 0.05, step = 0.02, order = 9 },
	{ id = "tide_charm", name = "Tide Charm", slot = "charm", element = "Water", base = 1.0, step = 0.2, order = 10 },
}

G.list = list
G.byId = {} :: { [string]: Piece }
for _, p in list do
	G.byId[p.id] = p
end

function G.get(id: any): Piece?
	if type(id) ~= "string" then
		return nil
	end
	return G.byId[id]
end

-- The piece's stat at a temper level, rounded to 3 places (no float drift in checks).
function G.value(id: string, level: number?): number
	local p = G.byId[id]
	if not p then
		return 0
	end
	local v = p.base + p.step * math.clamp(level or 0, 0, G.MAX_LEVEL)
	return math.floor(v * 1000 + 0.5) / 1000
end

-- Does this piece fit a ninja of this element?
function G.fits(id: string, element: string?): boolean
	local p = G.byId[id]
	return p ~= nil and (p.element == nil or p.element == element)
end

-- Weapon damage and charm range from a worn pair { weapon = { id, level }?, charm = ... }.
function G.bonus(weapon: { id: string, level: number }?, charm: { id: string, level: number }?): (number, number)
	local dmg = if weapon and G.byId[weapon.id] and G.byId[weapon.id].slot == "weapon" then G.value(weapon.id, weapon.level) else 0
	local range = if charm and G.byId[charm.id] and G.byId[charm.id].slot == "charm" then G.value(charm.id, charm.level) else 0
	return dmg, range
end

-- What a ninja wears, from the profile's items table and the ninja's `gear` field: weapon damage
-- share, charm range in studs, and a tag "id:level,id:level" (weapon first) for attributes.
function G.worn(items: any, unitGear: any): (number, number, string)
	local function piece(slot: string): any
		local uid = type(unitGear) == "table" and unitGear[slot]
		local p = uid and type(items) == "table" and type(items.gear) == "table" and items.gear[uid]
		return if type(p) == "table" and G.byId[p.id] then p else nil
	end
	local weapon, charm = piece("weapon"), piece("charm")
	local dmg, range = G.bonus(weapon, charm)
	local tag = {}
	for _, p in { weapon, charm } :: { any } do
		table.insert(tag, `{p.id}:{p.level}`)
	end
	return dmg, range, table.concat(tag, ",")
end

-- The pieces named in a tag, in order: { { piece = Piece, level = n } }.
function G.parse(tag: any): { { piece: Piece, level: number } }
	local out = {}
	if type(tag) ~= "string" then
		return out
	end
	for id, level in string.gmatch(tag, "([%w_]+):(%d+)") do
		local p = G.byId[id]
		if p then
			table.insert(out, { piece = p, level = tonumber(level) or 0 })
		end
	end
	return out
end

-- "Storm Kunai +2, Gale Charm +1", or "" (the manage panel line, 9.6).
function G.line(tag: any): string
	local out = {}
	for _, w in G.parse(tag) do
		table.insert(out, `{w.piece.name} +{w.level}`)
	end
	return table.concat(out, ", ")
end

-- The parts a worn weapon recolours, per ninja (at most two, no new parts; A173).
G.TRIM = {
	kaen = { "KunaiL", "KunaiR" },
	soyo = { "Fan", "FanRim" },
	iwao = { "BandA", "BandB" },
	shizuku = { "Blade", "BladeTip" },
	okibi = { "Pot", "PotChain" },
	noroshi = { "Baton", "BannerBar" },
	hinowa = { "WheelEdge", "WheelGrip" },
	oroshi = { "BowUpper", "BowLower" },
	tsumuji = { "BladeA", "BladeB" },
	nowaki = { "FanRimR", "FanRimL" },
	tsubute = { "MaulHead", "MaulBand" },
	jinari = { "KnuckleR", "KnuckleL" },
	ishizue = { "SlabBandTop", "SlabBandLow" },
	sazanami = { "GourdCord", "Ladle" },
	mizore = { "CanopyRing", "Tip" },
	yunagi = { "Ring", "Staff" },
}

return G
