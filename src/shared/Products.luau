-- Every Robux thing by key (m7-spec 10.3, 10.5). This is the only file that holds Roblox ids.
-- All ids are 0 until the owner creates the passes, products and badges: a card with id 0 is
-- never shown. A row is never deleted and an id is never reused: retired rows keep their bundle
-- so an old receipt still resolves.
local P = {}

export type Row = { key: string, kind: string, id: number, bundle: any?, retired: boolean? }

-- kind "pass" or "product". `bundle` is what a product grants (Core/Rewards.give).
local rows: { Row } = {
	{ key = "patron", kind = "pass", id = 0 },
	{ key = "looks_ink", kind = "pass", id = 0 },
	{ key = "looks_storm", kind = "pass", id = 0 },
	{ key = "drum_1", kind = "product", id = 0, bundle = { boosts = { drum = 1 } } },
	{ key = "drum_3", kind = "product", id = 0, bundle = { boosts = { drum = 3 } } },
	{ key = "wind_1", kind = "product", id = 0, bundle = { boosts = { wind = 1 } } },
	{ key = "wind_3", kind = "product", id = 0, bundle = { boosts = { wind = 3 } } },
	{ key = "bell_1", kind = "product", id = 0, bundle = { boosts = { bell = 1 } } },
	{ key = "bell_3", kind = "product", id = 0, bundle = { boosts = { bell = 3 } } },
	{ key = "koban_s", kind = "product", id = 0, bundle = { koban = 1000 } },
	{ key = "koban_m", kind = "product", id = 0, bundle = { koban = 3500 } },
	{ key = "koban_l", kind = "product", id = 0, bundle = { koban = 8000 } },
	{ key = "reroll_5", kind = "product", id = 0, bundle = { rerolls = 5 } },
	-- The owner's passes (MON-2). Kept at the end so the older mock ids do not move.
	{ key = "luck", kind = "pass", id = 0 },
	{ key = "koban_2x", kind = "pass", id = 0 },
	{ key = "speed_2x", kind = "pass", id = 0 },
}

P.list = rows
P.byKey = {} :: { [string]: Row }
for _, r in rows do
	P.byKey[r.key] = r
end

-- Badge ids (9.5). A key with id 0 does nothing.
P.BADGES = {
	first_win = 0,
	map2 = 0,
	map3 = 0,
	hard = 0,
	nightfall = 0,
	summit = 0,
	oath = 0,
	full_roster = 0,
}

return P
