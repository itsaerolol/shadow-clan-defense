-- Daily and weekly Orders and the Clan Path: the roll, the pick and the counting (m7-spec 7.3 to
-- 7.6). Only server code calls bump: no client ever reports progress. Nothing here yields.
--   quests.daily  = { day, list = { { id, n, done, claimed } }, rerolls, bonus }
--   quests.weekly = { week, list, rerolls, bonus }
--   quests.story[id] = { n, claimed }
-- roll() is lazy: it runs before every read, bump and claim (7.1).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Clan = require(Shared.Clan)
local Difficulties = require(Shared.Difficulties)
local Maps = require(Shared.Maps)
local Orders = require(Shared.Orders)
local Progress = require(Shared.Progress)
local Recruit = require(Shared.Recruit)
local Squad = require(Shared.Squad)
local Units = require(Shared.Units)
local Services = require(script.Parent.Services)
local Save = require(script.Parent.Save)
local Rewards = require(script.Parent.Rewards)

local Quests = {}

local NEW_MAPS = { bamboo_marsh = true, ember_pass = true }
local HARD = { hard = true, nightfall = true }

function Quests.now(): number
	return Services.Clock.now()
end

-- Stored unlocks stay after Renew the Oath; the level covers a profile with none written yet.
function Quests.unlocked(data: any, id: string): boolean
	return (data.clan.unlocks or {})[id] == true or data.clan.level >= Clan.byId[id].level
end

-- The element of the Calling Scroll open on `day`.
function Quests.element(day: number): string
	local _, element = Recruit.scrollAt(day * Orders.DAY)
	return element
end

-- What Orders.qualifies needs for this player on `day`.
function Quests.context(data: any, day: number): any
	local element = Quests.element(day)
	local owns = false
	for _, u in data.units.owned do
		local def = Units.get(u.id)
		if def and def.element == element then
			owns = true
			break
		end
	end
	local maps = data.progress.maps
	local hard, map2 = false, false
	for i, m in Maps.list do
		if Progress.unlocked(maps, m.id, Difficulties.byId.hard) then
			hard = true
		end
		if i > 1 and Progress.mapOpen(maps, m.id) then
			map2 = true
		end
	end
	return { element = element, ownsElement = owns, forgeSeen = data.flags.forgeSeen == true, hard = hard, map2 = map2 }
end

function Quests.dailyCount(data: any): number
	return Orders.DAILY_COUNT + (if (data.upgrades.art_order or 0) > 0 then 1 else 0)
end

local function fresh(id: string): any
	return { id = id, n = 0, done = false, claimed = false }
end

local function freshList(ids: { string }): { any }
	local out = {}
	for _, id in ids do
		table.insert(out, fresh(id))
	end
	return out
end

-- What was earned and not claimed when a list is replaced goes to the inbox (7.3). The bonus
-- goes too when every Order was done (A361).
local function keepEarned(data: any, l: any, tag: string, bonus: any, element: string, now: number)
	local all = #l.list > 0
	for _, row in l.list do
		local def = Orders.byId[row.id]
		if not row.done then
			all = false
		elseif not row.claimed and def then
			Rewards.keep(data, `{tag}_{row.id}`, "order", Orders.resolve(def.reward, element), now)
		end
	end
	if all and not l.bonus then
		Rewards.keep(data, `{tag}_bonus`, "order", Orders.resolve(bonus, element), now)
	end
end

-- Replaces an old day's or week's list. Returns whether anything changed.
function Quests.roll(data: any, userId: number, now: number): boolean
	local q = data.quests
	local day = Orders.day(now)
	local week = Orders.week(day)
	local changed = false
	if Quests.unlocked(data, "orders_daily") then
		local d = q.daily
		local count = Quests.dailyCount(data)
		if d.day ~= day or #d.list == 0 then
			local old = d.day
			keepEarned(data, d, `o{old}`, Orders.DAILY_BONUS, Quests.element(old), now)
			d.day, d.rerolls, d.bonus = day, 0, false
			d.list = freshList(Orders.pickDaily(userId, day, Quests.context(data, day), count))
			changed = true
		elseif #d.list < count then -- the Fourth Order art, bought today
			local ids = {}
			for _, row in d.list do
				table.insert(ids, row.id)
			end
			local id = Orders.reroll(userId, day, Quests.context(data, day), ids, "", 100)
			if id then
				table.insert(d.list, fresh(id))
				changed = true
			end
		end
	end
	if Quests.unlocked(data, "orders_weekly") then
		local w = q.weekly
		if w.week ~= week or #w.list == 0 then
			-- A week's horns are those of its last day.
			keepEarned(data, w, `w{w.week}`, Orders.WEEKLY_BONUS, Quests.element(w.week * 7 + 3), now)
			w.week, w.rerolls, w.bonus = week, 0, false
			w.list = freshList(Orders.pickWeekly(userId, week, Quests.context(data, day)))
			changed = true
		end
	end
	return changed
end

-- What one event adds to a row. match_end reads ctx; every other event adds n.
local function gain(def: any, n: number, ctx: any, element: string): number
	if def.event ~= "match_end" then
		return n
	end
	local c = ctx or {}
	local id = def.id
	local won = c.won == true
	-- A rejoined match (QL-1) was already counted as a team match when they dropped.
	local team = (c.teamSize or 1) >= 2 and c.placed == true and not c.resumed
	if id == "d_win" or id == "w_wins" then
		return if won then 1 else 0
	elseif id == "d_waves" or id == "w_waves" then
		return c.wavesCleared or 0
	elseif id == "d_slay" then
		return c.slainTeam or 0
	elseif id == "d_element" then
		return if won and table.find(c.placedElements or {}, element) then 1 else 0
	elseif id == "d_lord" or id == "w_lords" then
		return c.lordsKilled or 0
	elseif id == "d_gate" then
		return c.fortifies or 0
	elseif id == "d_team" or id == "w_team" then
		return if team then 1 else 0
	elseif id == "d_hard" or id == "w_hard" then
		return if won and HARD[c.difficultyId] then 1 else 0
	elseif id == "d_new_map" then
		return if won and NEW_MAPS[c.mapId] then 1 else 0
	end
	return 0
end

local function wins(data: any, mapId: string, difficultyId: string?): number
	local n = 0
	for id, row in data.progress.maps[mapId] or {} do
		if difficultyId == nil or id == difficultyId then
			n += row.wins or 0
		end
	end
	return n
end

-- Clan Path progress read from the profile, so a condition already true is done on first load
-- (7.5). p_team only comes from match_end.
local function fromState(data: any): { [string]: number }
	local stats = data.progress.stats
	local ranks, stars, hard, night = 0, 0, 0, 0
	for id, n in data.upgrades do
		if string.sub(id, 1, 4) ~= "art_" then
			ranks += n
		end
	end
	for _, u in data.units.owned do
		stars = math.max(stars, u.stars or 0)
	end
	for _, m in Maps.list do
		hard += wins(data, m.id, "hard")
		night += wins(data, m.id, "nightfall")
	end
	local newcomer = 0
	for _, uid in data.loadout.slots do
		local u = uid ~= "" and data.units.owned[uid]
		if u and not table.find(Squad.STARTERS, u.id) then
			newcomer = 1
		end
	end
	return {
		p_first_win = stats.wins or 0,
		p_call = stats.calls or 0,
		p_squad = newcomer,
		p_map1 = wins(data, "crow_pine_pass"),
		p_map2 = wins(data, "bamboo_marsh"),
		p_map3 = wins(data, "ember_pass"),
		p_forge = stats.crafts or 0,
		p_hard = hard,
		p_night = night,
		p_train = ranks,
		p_star = stars,
		p_gift7 = data.quests.gift.streak,
		p_gift30 = data.quests.gift.streak,
		p_summit = wins(data, "ember_pass", "nightfall"),
		p_oath = data.clan.prestige or 0,
		p_recruiter = data.social.referrals or 0,
		p_thanks = stats.thanked or 0, -- counted by the team feed (S17)
	}
end

-- Moves the Clan Path forward, never back. Returns whether anything changed.
function Quests.story(data: any, event: string?, ctx: any): boolean
	local s = data.quests.story
	local values = fromState(data)
	if event == "match_end" and ctx and ctx.won and ctx.placed and (ctx.teamSize or 1) >= 2 then
		values.p_team = 1
	end
	local changed = false
	for id, v in values do
		v = math.min(Orders.byId[id].need, v)
		if v > 0 then
			local row = s[id]
			if not row then
				row = { n = 0, claimed = false }
				s[id] = row
			end
			if v > row.n then
				row.n = v
				changed = true
			end
		end
	end
	return changed
end

-- One event on a profile table. Returns whether anything changed.
function Quests.bumpData(data: any, userId: number, event: string, n: number?, ctx: any, now: number): boolean
	local changed = Quests.roll(data, userId, now)
	local element = Quests.element(Orders.day(now))
	for _, l in { data.quests.daily, data.quests.weekly } do
		for _, row in l.list do
			local def = Orders.byId[row.id]
			if def and not row.done and (def.event == event or def.also == event) then
				local add = gain(def, n or 1, ctx, element)
				if add > 0 then
					row.n = math.min(def.need, row.n + add)
					row.done = row.n >= def.need
					changed = true
				end
			end
		end
	end
	if Quests.story(data, event, ctx) then
		changed = true
	end
	return changed
end

local function live(entry: Instance): any
	local prof = Save.of(entry)
	if not prof or prof.released or prof.lost then
		return nil
	end
	return prof
end

-- A player or Studio bot did something (7.6). Never errors into the caller.
function Quests.bump(entry: Instance, event: string, n: number?, ctx: any)
	local prof = live(entry)
	if not prof then
		return
	end
	local ok, changed = pcall(Quests.bumpData, prof.data, prof.userId, event, n, ctx, Quests.now())
	if not ok then
		warn(`[quests] user {prof.userId} {event}: {changed}`)
	elseif changed then
		Save.main:touch(prof)
	end
end

-- On load: today's lists, and Clan Path rows that are already true.
function Quests.refresh(entry: Instance)
	local prof = live(entry)
	if not prof then
		return
	end
	local rolled = Quests.roll(prof.data, prof.userId, Quests.now())
	if Quests.story(prof.data) or rolled then
		Save.main:touch(prof)
	end
end

-- match_end, from Rewards.afterMatch: behind the match ledger, so it counts once (7.6).
function Quests.afterMatch(data: any, info: any, result: any)
	if not info.userId then
		return
	end
	Quests.bumpData(data, info.userId, "match_end", 1, {
		won = info.won == true,
		wavesCleared = result.wavesCleared,
		mapId = result.mapId,
		difficultyId = result.difficultyId,
		teamSize = info.teamSize,
		placed = next(info.placed or {}) ~= nil,
		placedElements = info.placedElements,
		lordsKilled = info.lordsKilled,
		slainTeam = info.slainTeam,
		fortifies = info.fortifies,
		resumed = info.resumed,
	}, info.now or Quests.now())
end

return Quests
