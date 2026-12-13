-- The catalog (m7-spec 10) and the fair-play rules as a check on it (10.2). Every row says what
-- it does in `effects`; Shop.validate() refuses anything that could touch a match.
local Products = require(script.Parent.Products)
local Boosts = require(script.Parent.Boosts)
local Cosmetics = require(script.Parent.Cosmetics)

local S = {}

-- The one switch with policy weight (10.9). On (MON-1): koban packs are sold, so a ninja call is a
-- paid random item. Odds are shown in full, restricted players are not offered a pack (Core/Policy,
-- a failed lookup counts as restricted), and RecruitCall refuses them once they hold bought koban.
S.PAID_KOBAN = true

S.SPEED = 2 -- the match speed with the 2x Speed pass on
S.KOBAN_FACTOR = 2 -- match reward koban with the 2x Koban pass

local KINDS = { reward_bonus = true, boost_charges = true, look_bundle = true, reroll = true, seal = true, luck = true, koban_double = true, match_speed = true }
-- The owner's passes (MON-2) may do what FP1, FP4 and FP5 forbid, each only its own thing, on its
-- own row. Every other row keeps the rules.
local ONLY = { luck = "luck", koban_double = "koban_2x", match_speed = "speed_2x" }
local FIELDS = { clanXp = true, unitXp = true, iron = true, mapMat = true } -- plus koban with the switch on

-- tab: "passes" | "boosts". dataOnly: in the data, not offered. paidKoban: offered only with the
-- switch on. paidRandom: it changes the odds. Neither is offered to a player whose paid random
-- items are restricted (policyGated).
S.rows = {
	{ key = "patron", name = "Clan Patron", tab = "passes",
		text = "A Patron seal. Your whole team gets +10% clan XP and unit XP. One more Order reroll a day. Patron looks",
		effects = {
			{ kind = "seal" },
			{ kind = "reward_bonus", field = "clanXp", value = 0.10, team = true },
			{ kind = "reward_bonus", field = "unitXp", value = 0.10, team = true },
			{ kind = "reroll", n = 1 },
			{ kind = "look_bundle", pass = "patron" },
		} },
	{ key = "looks_ink", name = "Ink Master Looks", tab = "passes",
		text = "4 crests, 3 scarf dyes, 2 deploy marks, 2 titles",
		effects = { { kind = "look_bundle", pass = "looks_ink" } } },
	{ key = "looks_storm", name = "Storm Looks", tab = "passes", dataOnly = true,
		text = "A second set of looks",
		effects = { { kind = "look_bundle", pass = "looks_storm" } } },
	{ key = "luck", name = "Luck", tab = "passes", paidRandom = true,
		text = "Better Epic and Legendary odds on your calls",
		effects = { { kind = "luck" } } },
	{ key = "koban_2x", name = "2x Koban", tab = "passes", paidKoban = true,
		text = "Double koban from match rewards. Koban calls ninjas at random",
		effects = { { kind = "koban_double" } } },
	{ key = "speed_2x", name = "2x Speed", tab = "passes",
		text = "Run the match at 2x for your whole team. Switch it on and off",
		effects = { { kind = "match_speed" } } },
	{ key = "drum_1", tab = "boosts", effects = { { kind = "boost_charges", boost = "drum", n = 1 } } },
	{ key = "drum_3", tab = "boosts", effects = { { kind = "boost_charges", boost = "drum", n = 3 } } },
	{ key = "wind_1", tab = "boosts", effects = { { kind = "boost_charges", boost = "wind", n = 1 } } },
	{ key = "wind_3", tab = "boosts", effects = { { kind = "boost_charges", boost = "wind", n = 3 } } },
	-- The Bell stays unsold (A289): a teammate's bought Bell would hand bought koban to a player
	-- who may not be sold it.
	{ key = "bell_1", tab = "boosts", paidKoban = true, dataOnly = true, effects = { { kind = "boost_charges", boost = "bell", n = 1 } } },
	{ key = "bell_3", tab = "boosts", paidKoban = true, dataOnly = true, effects = { { kind = "boost_charges", boost = "bell", n = 3 } } },
	{ key = "koban_s", name = "Koban Pouch", tab = "boosts", paidKoban = true, effects = { { kind = "reward_bonus", field = "koban", value = 1000 } } },
	{ key = "koban_m", name = "Koban Sack", tab = "boosts", paidKoban = true, effects = { { kind = "reward_bonus", field = "koban", value = 3500 } } },
	{ key = "koban_l", name = "Koban Chest", tab = "boosts", paidKoban = true, effects = { { kind = "reward_bonus", field = "koban", value = 8000 } } },
	{ key = "reroll_5", name = "Fresh Orders x5", tab = "boosts", dataOnly = true, effects = { { kind = "reroll", n = 5 } } },
}
S.byKey = {} :: { [string]: any }
for _, r in S.rows do
	S.byKey[r.key] = r
	-- A boost product is named after its boost (Strings, through Boosts).
	local effect = r.effects[1]
	local boost = effect.kind == "boost_charges" and Boosts.byId[effect.boost]
	if boost then
		r.name = if effect.n > 1 then `{boost.name} x{effect.n}` else boost.name
	end
end

-- Hidden from a player whose paid random items are restricted.
function S.policyGated(row: any): boolean
	return row.paidKoban == true or row.paidRandom == true
end

-- Is the row offered (before the live-id check)? paid overrides the switch (Studio checks).
function S.sold(row: any, paid: boolean?): boolean
	local on = if paid == nil then S.PAID_KOBAN else paid
	return not row.dataOnly and (not row.paidKoban or on)
end

local function givesKoban(row: any): boolean
	for _, e in row.effects do
		if e.field == "koban" or e.kind == "koban_double" then
			return true
		end
		if e.kind == "boost_charges" then
			local b = Boosts.byId[e.boost]
			if b and b.bonus.bell then
				return true
			end
		end
	end
	local p = Products.byKey[row.key]
	return p ~= nil and p.bundle ~= nil and p.bundle.koban ~= nil
end

-- ok, problems. rows and paid default to the shipped data and the switch.
function S.validate(rows: { any }?, paid: boolean?): (boolean, { string })
	local on = if paid == nil then S.PAID_KOBAN else paid
	local bad = {}
	for _, row in rows or S.rows do
		for _, e in row.effects or {} do
			if not KINDS[e.kind] then
				table.insert(bad, `{row.key}: effect kind {tostring(e.kind)}`)
			elseif ONLY[e.kind] and row.key ~= ONLY[e.kind] then
				table.insert(bad, `{row.key}: {e.kind} belongs to {ONLY[e.kind]} only`)
			elseif e.kind == "luck" and S.sold(row, on) and not row.paidRandom then
				table.insert(bad, `{row.key}: odds sold without the paid random flag`)
			elseif e.kind == "reward_bonus" and not FIELDS[e.field] and not (e.field == "koban" and (on or not S.sold(row, on))) then
				table.insert(bad, `{row.key}: reward bonus on {tostring(e.field)}`)
			elseif e.kind == "boost_charges" and not Boosts.byId[e.boost] then
				table.insert(bad, `{row.key}: unknown boost {tostring(e.boost)}`)
			end
		end
		-- FP4: a sold row may give koban only behind the switch and its policy flag.
		if S.sold(row, on) and givesKoban(row) and not (on and row.paidKoban) then
			table.insert(bad, `{row.key}: sold while it touches koban, outside the paid koban switch`)
		end
		if not Products.byKey[row.key] then
			table.insert(bad, `{row.key}: no product row`)
		end
	end
	for _, look in Cosmetics.list do
		if look.source == "pass" and not S.byKey[look.pass] then
			table.insert(bad, `{look.id}: pass {tostring(look.pass)} is not in the catalog`)
		end
	end
	return #bad == 0, bad
end

return S
