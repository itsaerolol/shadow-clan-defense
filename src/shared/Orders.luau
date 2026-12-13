-- Daily and weekly Orders, the Clan Path and the Daily Gift (m7-spec 7). Pure data, the clock
-- math and the picker. Counting progress is server code (Core/Quests, slice S8).
--
-- A reward is a bundle (Core/Rewards.give) that may also carry `horns = n`: n horns of the
-- element of today's Calling Scroll. Orders.resolve turns it into material ids.
local Forge = require(script.Parent.Forge)
local Strings = require(script.Parent.Strings)

local O = {}

O.DAY = 86400
O.DAILY_COUNT = 3 -- 4 with the Fourth Order art
O.WEEKLY_COUNT = 3
O.REROLLS = 1 -- free a day from the `reroll` unlock, +1 for a Clan Patron

function O.day(now: number): number
	return math.floor(now / O.DAY)
end

-- Weeks start Monday 00:00 UTC. Day 0 was a Thursday.
function O.week(day: number): number
	return math.floor((day + 3) / 7)
end

function O.dayEnds(day: number): number
	return (day + 1) * O.DAY
end

function O.weekEnds(week: number): number
	return ((week + 1) * 7 - 3) * O.DAY
end

-- `group`: at most one per group in a day. `event` is the Quests.bump event that feeds the row;
-- `also` is a second one.
-- `when` names a condition of O.qualifies.
O.DAILY = {
	{ id = "d_win", need = 1, group = "win", event = "match_end", reward = { koban = 150 } },
	{ id = "d_waves", need = 20, group = "play", event = "match_end", reward = { koban = 120 } },
	{ id = "d_slay", need = 150, group = "play", event = "match_end", reward = { koban = 100 } },
	{ id = "d_element", need = 1, group = "win", event = "match_end", reward = { koban = 150 }, when = "element" },
	{ id = "d_lord", need = 2, group = "boss", event = "match_end", reward = { koban = 80, horns = 1 } },
	{ id = "d_gate", need = 3, group = "gate", event = "match_end", reward = { koban = 100, mats = { iron = 10 } } },
	{ id = "d_team", need = 1, group = "social", event = "match_end", reward = { koban = 150 } },
	{ id = "d_call", need = 2, group = "lobby", event = "call", reward = { koban = 100 } },
	{ id = "d_forge", need = 1, group = "lobby", event = "craft", also = "temper", reward = { koban = 60, mats = { iron = 20 } }, when = "forge" },
	{ id = "d_hard", need = 1, group = "win", event = "match_end", reward = { koban = 200 }, when = "hard" },
	{ id = "d_new_map", need = 1, group = "win", event = "match_end", reward = { koban = 180 }, when = "map2" },
}
O.DAILY_BONUS = { koban = 150, clanXp = 30 } -- every Order of the day claimed

O.WEEKLY = {
	{ id = "w_wins", need = 10, group = "w_wins", event = "match_end", reward = { koban = 600 } },
	{ id = "w_waves", need = 150, group = "w_waves", event = "match_end", reward = { koban = 500 } },
	{ id = "w_daily", need = 12, group = "w_daily", event = "order_claim", reward = { koban = 300, boosts = { drum = 1 } } },
	{ id = "w_lords", need = 10, group = "w_lords", event = "match_end", reward = { mats = { horn_earth = 1, horn_fire = 1, horn_wind = 1, horn_water = 1 } } },
	{ id = "w_team", need = 3, group = "w_team", event = "match_end", reward = { koban = 500 } },
	{ id = "w_temper", need = 3, group = "w_temper", event = "temper", reward = { mats = { iron = 60 } }, when = "forge" },
	{ id = "w_hard", need = 3, group = "w_hard", event = "match_end", reward = { koban = 400, horns = 2 }, when = "hard" },
}
O.WEEKLY_BONUS = { koban = 500, clanXp = 100, boosts = { wind = 1 } }

-- 7.5, one time each.
O.PATH = {
	{ id = "p_first_win", need = 1, reward = { koban = 200 } },
	{ id = "p_call", need = 1, reward = { koban = 100 } },
	{ id = "p_squad", need = 1, reward = { koban = 100 } },
	{ id = "p_map1", need = 1, reward = { looks = { "title_passkeeper" } } },
	{ id = "p_map2", need = 1, reward = { koban = 300, looks = { "dye_reed" } } },
	{ id = "p_map3", need = 1, reward = { koban = 400, looks = { "dye_cinder" } } },
	{ id = "p_forge", need = 1, reward = { mats = { iron = 40 } } },
	{ id = "p_team", need = 1, reward = { koban = 200, looks = { "title_comrade" } } },
	{ id = "p_hard", need = 1, reward = { koban = 400, looks = { "mark_brush" } } },
	{ id = "p_night", need = 1, reward = { koban = 600, looks = { "crest_newmoon" } } },
	{ id = "p_train", need = 5, reward = { koban = 300 } },
	{ id = "p_star", need = 1, reward = { boosts = { bell = 1 } } },
	{ id = "p_gift7", need = 7, reward = { boosts = { drum = 1 }, looks = { "title_faithful" } } },
	{ id = "p_gift30", need = 30, reward = { looks = { "crest_dawns" } } },
	{ id = "p_summit", need = 1, reward = { looks = { "crest_summit", "title_nightwalker" } } },
	{ id = "p_oath", need = 1, reward = { looks = { "mark_oathseal" } } },
	{ id = "p_thanks", need = 10, reward = { looks = { "title_benefactor" } } },
	{ id = "p_recruiter", need = 3, reward = { looks = { "title_recruiter" } } },
}

-- 7.2: seven stamps, one claim a day, a missed day never resets the strip.
O.GIFT = {
	{ koban = 100 },
	{ mats = { iron = 20 } },
	{ koban = 150 },
	{ horns = 2 },
	{ koban = 200 },
	{ mats = { iron = 40 } },
	{ koban = 400, boosts = { drum = 1 } },
}

O.byId = {} :: { [string]: any }
for _, list in { O.DAILY, O.WEEKLY, O.PATH } do
	for _, row in list do
		O.byId[row.id] = row
		row.text = Strings[`order.{row.id}`] -- the words live in Strings (m7-spec 12)
	end
end

-- A copy of the reward with `horns` turned into today's horn. element: "Fire", "Wind", ...
function O.resolve(reward: any, element: string): any
	local out = {}
	for k, v in reward do
		if k ~= "horns" then
			out[k] = if type(v) == "table" then table.clone(v) else v
		end
	end
	if reward.horns then
		out.mats = out.mats or {}
		local id = Forge.horn(element)
		out.mats[id] = (out.mats[id] or 0) + reward.horns
	end
	return out
end

-- ctx: { element = today's scroll element, ownsElement = bool, forgeSeen = bool, hard = a Hard
-- difficulty is unlocked, map2 = a second map is unlocked }.
function O.qualifies(row: any, ctx: any): boolean
	local w = row.when
	if w == nil then
		return true
	elseif w == "element" then
		return ctx.ownsElement == true
	elseif w == "forge" then
		return ctx.forgeSeen == true
	elseif w == "hard" then
		return ctx.hard == true
	elseif w == "map2" then
		return ctx.map2 == true
	end
	return false
end

-- Draws up to `count` rows with `rng`, at most one per group, skipping ids in `skip`.
local function draw(pool: { any }, ctx: any, rng: Random, count: number, skip: { [string]: boolean }, groups: { [string]: boolean }): { string }
	local out = {}
	local left = {}
	for _, row in pool do
		if not skip[row.id] and O.qualifies(row, ctx) then
			table.insert(left, row)
		end
	end
	while #out < count do
		local open = {}
		for _, row in left do
			if not groups[row.group] and not skip[row.id] then
				table.insert(open, row)
			end
		end
		if #open == 0 then
			break
		end
		local row = open[rng:NextInteger(1, #open)]
		table.insert(out, row.id)
		skip[row.id] = true
		groups[row.group] = true
	end
	return out
end

-- The same player gets the same list on every server (7.3).
function O.pickDaily(userId: number, day: number, ctx: any, count: number?): { string }
	return draw(O.DAILY, ctx, Random.new(userId + day * 7919), count or O.DAILY_COUNT, {}, {})
end

function O.pickWeekly(userId: number, week: number, ctx: any): { string }
	return draw(O.WEEKLY, ctx, Random.new(userId + week * 7919), O.WEEKLY_COUNT, {}, {})
end

-- The row that replaces `id` in today's `list`, or nil when nothing else qualifies.
-- index: 1 for the first reroll of the day.
function O.reroll(userId: number, day: number, ctx: any, list: { string }, id: string, index: number): string?
	local skip, groups = {}, {}
	for _, other in list do
		skip[other] = true
		if other ~= id and O.byId[other] then
			groups[O.byId[other].group] = true
		end
	end
	local rng = Random.new(userId + day * 7919 + index * 104729)
	local got = draw(O.DAILY, ctx, rng, 1, table.clone(skip), groups)
	-- the old row's group is free again; if nothing fits one per group, any unlisted row
	return got[1] or draw(O.DAILY, ctx, rng, 1, skip, {})[1]
end

return O
