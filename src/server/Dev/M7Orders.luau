-- M7 S8, S9 and S12 hooks and checks (m7-spec 16.6 to 16.8). The checks run the actions and the
-- board code on plain tables with their own clock; the match path (OR5, RK1) is run by hand.
--   orders state | set <id,id,id> | bump <event> <json> | claim <kind> <id> | claimAll | reroll <id>
--     | inbox <id> | pick <userId> <day>
--   gift claim | state
--   ranks state <board> <scope> | dump <store> | refresh | block <userId> | seed <store> <n>
--     | honor <n> | sync | calls | reset
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

local Checks = require(script.Parent.Checks)
local Core = ServerScriptService.Server.Core
local Quests = require(Core.Quests)
local Ranks = require(Core.Ranks)
local Rewards = require(Core.Rewards)
local Save = require(Core.Save)
local Services = require(Core.Services)
local Schema = require(Core.Profile.Schema)
local Template = require(Core.Profile.Template)
local Data = require(ReplicatedStorage.Shared.Orders)
local OrdersServer = require(ServerScriptService.Server.Lobby.Orders)
local Board = require(ServerScriptService.Server.Lobby.RanksBoard)

local line = Checks.line
local api, checks = {}, {}
local Actions = OrdersServer.actions

local function me(): Player
	return assert(Players:GetPlayers()[1], "no player")
end

local function mine(): any
	return assert(Save.of(me()), "no profile")
end

-- Runs an action on the local profile, without the lobby scene check.
local function act(action, ...): any
	local prof = mine()
	local ok, a, b, c = action(prof.data, prof.userId, Quests.now(), ...)
	Save.main:touch(prof)
	if ok then
		return { ok = true, got = a }
	end
	return { ok = false, code = a, detail = b, data = c }
end

local function state(): any
	local prof = mine()
	Quests.refresh(me())
	return OrdersServer.state(prof.data, prof.userId, Quests.now())
end

local function rows(ids: { string }): { any }
	local out = {}
	for _, id in ids do
		assert(Data.byId[id], `no Order {id}`)
		table.insert(out, { id = id, n = 0, done = false, claimed = false })
	end
	return out
end

function api.orders(op: string?, a: any, b: any)
	if op == "bump" then
		local ctx = if b then HttpService:JSONDecode(b) else {}
		if ctx.placed == nil then
			ctx.placed = ctx.placedElements ~= nil and #ctx.placedElements > 0
		end
		Quests.bump(me(), a, ctx.n or 1, ctx)
		return state()
	elseif op == "set" then
		Quests.refresh(me())
		local ids = string.split(a, ",")
		local prof = mine()
		local key = if string.sub(ids[1], 1, 2) == "w_" then "weekly" else "daily"
		prof.data.quests[key].list = rows(ids)
		Save.main:touch(prof)
		return state()
	elseif op == "claim" then
		return act(Actions.claim, a, b or "")
	elseif op == "claimAll" then
		return act(Actions.claimAll)
	elseif op == "reroll" then
		return act(Actions.reroll, a)
	elseif op == "inbox" then
		return act(Actions.inbox, a)
	elseif op == "pick" then
		local data = mine().data
		local day = tonumber(b) or Data.day(Quests.now())
		return Data.pickDaily(tonumber(a) or me().UserId, day, Quests.context(data, day), Quests.dailyCount(data))
	end
	return state()
end

function api.gift(op: string?)
	if op == "claim" then
		return act(Actions.gift)
	end
	return state().gift
end

function api.ranks(op: string, a: any, b: any)
	if op == "state" then
		local prof = mine()
		return Board.view(prof.data, prof.userId, a, b or "world")
	elseif op == "dump" then
		return Services.Ordered.dump(a)
	elseif op == "refresh" then
		Board.reset()
		for _, id in { "honor", "renown", "nightwatch" } do
			Board.refresh(id)
		end
		return "refreshed"
	elseif op == "block" then
		Ranks.testBlock[tonumber(a) or me().UserId] = true
		return "blocked"
	elseif op == "seed" then
		for i = 1, tonumber(b) or 60 do
			Services.Ordered.set(a, `u{900000 + i}`, 1000 + i)
		end
		return "seeded"
	elseif op == "honor" then
		local prof = mine()
		prof.data.progress.weekly = { week = Ranks.week(), honor = tonumber(a) or 0 }
		Save.main:touch(prof)
		return prof.data.progress.weekly
	elseif op == "sync" then
		Ranks.sync(mine())
		return "synced"
	elseif op == "calls" then
		return Services.Ordered.calls
	elseif op == "reset" then
		Ranks.reset()
		Board.reset()
		return "reset"
	end
	return "unknown ranks op"
end

---------------------------------------------------------------------------
-- Checks

local UID = 777000
local T0 = 20000 * 86400 + 3600 -- a fixed Friday, one hour in

local function fresh(level: number): any
	local d = Template.new()
	d.clan.level = level
	return d
end

local function set(d: any, key: string, ids: { string })
	d.quests[key].list = rows(ids)
end

local function collect(): ({ string }, (boolean, string, string) -> ())
	local out = {}
	return out, function(ok: boolean, name: string, detail: string)
		table.insert(out, line(ok, name, detail))
	end
end

local function won(extra: any?): any
	local c = { won = true, wavesCleared = 12, mapId = "crow_pine_pass", difficultyId = "normal", teamSize = 1, placed = true, placedElements = { "Fire" } }
	for k, v in extra or {} do
		c[k] = v
	end
	return c
end

function checks.m7orders()
	local out, add = collect()

	-- OR1, OR8: three Orders, one per group, the same on every server.
	local d, d2 = fresh(2), fresh(2)
	Quests.roll(d, UID, T0)
	Quests.roll(d2, UID, T0 + 3600)
	local same, groups, clean = true, {}, true
	for i, row in d.quests.daily.list do
		same = same and d2.quests.daily.list[i].id == row.id
		clean = clean and row.n == 0 and not groups[Data.byId[row.id].group]
		groups[Data.byId[row.id].group] = true
	end
	add(#d.quests.daily.list == 3 and same and clean and #d.quests.weekly.list == 0 and Schema.validate(d), "m7orders/OR1 OR8 pick", `{#d.quests.daily.list} rows, same {same}`)

	-- OR2, OR3: a claim pays once, then the bonus.
	set(d, "daily", { "d_win", "d_waves", "d_call" })
	Quests.bumpData(d, UID, "match_end", 1, won(), T0)
	local k = d.wallet.koban
	local ok1 = Actions.claim(d, UID, T0, "daily", "d_win")
	local ok2, code = Actions.claim(d, UID, T0, "daily", "d_win")
	add(ok1 and d.wallet.koban == k + 150 and not ok2 and code == "CLAIMED", "m7orders/OR2 claim", `koban +{d.wallet.koban - k}, then {code}`)
	Quests.bumpData(d, UID, "match_end", 1, won(), T0) -- 24 waves
	Quests.bumpData(d, UID, "call", 2, nil, T0)
	local _, early = Actions.claim(d, UID, T0, "daily_bonus", "")
	Actions.claim(d, UID, T0, "daily", "d_waves")
	Actions.claim(d, UID, T0, "daily", "d_call")
	local xp, k2 = d.clan.totalXp, d.wallet.koban
	local ok3 = Actions.claim(d, UID, T0, "daily_bonus", "")
	add(early == "NOT_DONE" and ok3 and d.wallet.koban == k2 + 150 and d.clan.totalXp == xp + 30, "m7orders/OR3 bonus", `early {early}, then +{d.wallet.koban - k2}`)

	-- OR4: earned and unclaimed goes to the inbox at the roll.
	local e = fresh(2)
	Quests.roll(e, UID, T0)
	set(e, "daily", { "d_win", "d_waves", "d_call" })
	Quests.bumpData(e, UID, "match_end", 1, won(), T0)
	Quests.roll(e, UID, T0 + 86400)
	local id = e.inbox[1] and e.inbox[1].id or ""
	local k3 = e.wallet.koban
	local ok4 = Actions.inbox(e, UID, T0 + 86400, id)
	local ok5, code5 = Actions.inbox(e, UID, T0 + 86400, id)
	add(id == "o20000_d_win" and e.quests.daily.day == 20001 and ok4 and e.wallet.koban == k3 + 150 and not ok5 and code5 == "NO_ITEM", "m7orders/OR4 inbox", `{id}, then {code5}`)

	-- OR6, OR7: one reroll a day from level 7, two with the Patron, never a done row.
	local r = fresh(7)
	Quests.roll(r, UID, T0)
	set(r, "daily", { "d_win", "d_waves", "d_call" })
	local a1 = Actions.reroll(r, UID, T0, "d_win")
	local new = r.quests.daily.list[1].id
	local _, c2 = Actions.reroll(r, UID, T0, "d_waves")
	r.shop.passes.patron = true
	local a3 = Actions.reroll(r, UID, T0, "d_waves")
	add(a1 and new ~= "d_win" and new ~= "d_waves" and new ~= "d_call" and c2 == "NO_REROLL" and a3 and Schema.validate(r), "m7orders/OR6 reroll", `d_win to {new}, then {c2}, patron {a3}`)
	r.quests.daily.list[3].n, r.quests.daily.list[3].done = 2, true
	local _, c7 = Actions.reroll(r, UID, T0, r.quests.daily.list[3].id)
	add(c7 == "DONE", "m7orders/OR7 done row", tostring(c7))

	-- OR9: weekly progress survives the daily roll and ends with the week.
	local w = fresh(4)
	Quests.roll(w, UID, T0)
	set(w, "weekly", { "w_wins", "w_waves", "w_lords" })
	Quests.bumpData(w, UID, "match_end", 1, won(), T0)
	Quests.bumpData(w, UID, "match_end", 1, won(), T0 + 86400)
	local two = w.quests.weekly.list[1].n
	Quests.roll(w, UID, T0 + 8 * 86400)
	local after = 0
	for _, row in w.quests.weekly.list do
		after += row.n
	end
	add(two == 2 and after == 0 and w.quests.weekly.week == Data.week(20008), "m7orders/OR9 weekly", `{two} wins, then {after}`)

	-- OR10: one merged bundle.
	local m = fresh(2)
	Quests.roll(m, UID, T0)
	set(m, "daily", { "d_win", "d_waves", "d_call" })
	Quests.bumpData(m, UID, "match_end", 1, won({ wavesCleared = 20 }), T0)
	local _, got = Actions.claimAll(m, UID, T0)
	-- the two Orders, and the Clan Path "Win your first mission" is not true on a bare bump
	add(got.koban == 270 and m.quests.daily.list[1].claimed and m.quests.daily.list[2].claimed, "m7orders/OR10 claim all", `koban {got.koban}`)

	-- OR11: already true on first load.
	local o = fresh(2)
	o.progress.maps.bamboo_marsh = { normal = { wins = 1, losses = 0, bestWave = 12, bestTime = 500, firstWin = 1 } }
	Quests.roll(o, UID, T0)
	Quests.story(o)
	local p2 = o.quests.story.p_map2
	add(p2 ~= nil and p2.n == 1 and not p2.claimed, "m7orders/OR11 path", `p_map2 {p2 and p2.n}`)

	-- OR12, OR13.
	local _, bad = Actions.claim(o, UID, T0, "daily", "d_nothing")
	add(bad == "NO_ORDER", "m7orders/OR12 unknown id", tostring(bad))
	local s = fresh(2)
	Quests.roll(s, UID, T0)
	set(s, "daily", { "d_team", "d_win", "d_waves" })
	Quests.bumpData(s, UID, "match_end", 1, won(), T0)
	local solo = s.quests.daily.list[1].n
	Quests.bumpData(s, UID, "match_end", 1, won({ teamSize = 2 }), T0)
	add(solo == 0 and s.quests.daily.list[1].n == 1, "m7orders/OR13 team", `solo {solo}, pair {s.quests.daily.list[1].n}`)

	-- OR5: the real grant counts a match once.
	local g = fresh(4)
	Quests.roll(g, UID, Quests.now())
	set(g, "weekly", { "w_wins", "w_waves", "w_lords" })
	local info = { matchId = "m7orders-1", mapId = "crow_pine_pass", difficultyId = "normal", wavesCleared = 12, waveMax = 12, won = true, placed = { u1 = 1 }, userId = UID, teamSize = 1 }
	Rewards.grant(g, table.clone(info))
	Rewards.grant(g, table.clone(info))
	add(g.quests.weekly.list[1].n == 1 and g.quests.weekly.list[2].n == 12, "m7orders/OR5 once", `{g.quests.weekly.list[1].n} win, {g.quests.weekly.list[2].n} waves`)

	-- OA6, the Orders half: the Fourth Order art. Also the same day it is bought (A368).
	local q = fresh(2)
	Quests.roll(q, UID, T0)
	q.upgrades.art_order = 1
	Quests.roll(q, UID, T0)
	local sameDay = #q.quests.daily.list
	Quests.roll(q, UID, T0 + 86400)
	add(sameDay == 4 and #q.quests.daily.list == 4 and Schema.validate(q), "m7orders/OA6 fourth Order", `{sameDay} rows, next day {#q.quests.daily.list}`)

	-- GF1 to GF5, GF7.
	local f = fresh(1)
	local kg = f.wallet.koban
	Actions.gift(f, UID, T0)
	local _, again, _, ends = Actions.gift(f, UID, T0 + 60)
	add(f.wallet.koban == kg + 100 and f.quests.gift.day == 1 and f.quests.gift.streak == 1, "m7orders/GF1 first stamp", `+{f.wallet.koban - kg}`)
	add(again == "NOT_YET" and ends.endsAt == 20001 * 86400, "m7orders/GF2 once a day", tostring(again))
	Actions.gift(f, UID, T0 + 86400)
	add(f.items.stacks.iron == 20 and f.quests.gift.streak == 2, "m7orders/GF3 streak", `streak {f.quests.gift.streak}`)
	Actions.gift(f, UID, T0 + 4 * 86400)
	add(f.quests.gift.day == 3 and f.quests.gift.streak == 1, "m7orders/GF4 missed days", `stamp {f.quests.gift.day}, streak {f.quests.gift.streak}`)
	for i = 5, 8 do
		Actions.gift(f, UID, T0 + i * 86400)
	end
	local drum = f.shop.boosts.drum and f.shop.boosts.drum.charges
	local k7 = f.wallet.koban
	Actions.gift(f, UID, T0 + 9 * 86400)
	add(drum == 1 and f.wallet.koban == k7 + 100 and f.quests.gift.day == 1 and Schema.validate(f), "m7orders/GF5 strip", `drum {drum}, then +{f.wallet.koban - k7}`)
	local h = fresh(1)
	h.upgrades.art_gift = 2
	local kh = h.wallet.koban
	Actions.gift(h, UID, T0)
	add(h.wallet.koban == kh + 120, "m7orders/GF7 Open Hand", `+{h.wallet.koban - kh}`)
	return out
end

function checks.m7ranks()
	local out, add = collect()
	Ranks.reset()
	Board.reset()
	Services.Ordered.reset()
	local now = Services.Clock.now()
	local week = Ranks.week()
	local honorStore = Ranks.store("honor")
	local key = `u{UID}`

	local d = fresh(5)
	local result = { won = true, mapId = "bamboo_marsh", difficultyId = "hard" }
	Ranks.afterMatch(d, { placed = { u1 = 1 }, userId = UID, now = now }, result)
	Ranks.afterMatch(d, { placed = { u1 = 1 }, userId = UID, now = now }, { won = false, mapId = "bamboo_marsh", difficultyId = "hard" })
	Ranks.afterMatch(d, { placed = {}, userId = UID, now = now }, result)
	Ranks.afterMatch(d, { placed = { u1 = 1 }, userId = UID, now = now, tainted = true }, result)
	add(d.progress.weekly.honor == 3 and d.progress.weekly.week == week, "m7ranks/RK1 RK2 honor", `{d.progress.weekly.honor}`)

	local prof = { userId = UID, data = d }
	Ranks.sync(prof)
	add(Services.Ordered.dump(honorStore)[key] == nil, "m7ranks/RK11 tainted", "nothing written")
	Ranks.afterMatch(d, { placed = {}, userId = UID, now = now }, result)
	Ranks.sync(prof)
	local first = Services.Ordered.dump(honorStore)[key]
	d.progress.weekly.honor = 6
	Ranks.sync(prof)
	local held = Services.Ordered.dump(honorStore)[key]
	Ranks.sync(prof, true)
	local flushed = Services.Ordered.dump(honorStore)[key]
	add(first == 3 and held == 3 and flushed == 6, "m7ranks/RK3 throttle", `{first}, {held}, {flushed}`)

	Ranks.reset()
	d.progress.weekly.honor = 20000
	Ranks.sync(prof, true)
	add(Services.Ordered.dump(honorStore)[key] == 6 and d.flags.lbReview == true, "m7ranks/RK8 bound", `held at {Services.Ordered.dump(honorStore)[key]}`)

	Services.Ordered.failNext(1)
	d.progress.weekly.honor = 7
	d.flags.lbReview = nil
	Ranks.sync(prof, true)
	local failed = Services.Ordered.dump(honorStore)[key]
	Ranks.sync(prof, true)
	add(failed == 6 and Services.Ordered.dump(honorStore)[key] == 7, "m7ranks/RK9 retry", `{failed}, then {Services.Ordered.dump(honorStore)[key]}`)

	Services.Ordered.reset()
	for i = 1, 60 do
		Services.Ordered.set(honorStore, `u{900000 + i}`, 1000 + i)
	end
	d.progress.weekly.honor = 7
	local v = Board.view(d, UID, "honor", "world")
	local calls = Services.Ordered.calls
	Board.view(d, UID, "honor", "world")
	add(#v.rows == 50 and v.rows[1].score == 1060 and v.rows[1].rank == 1 and v.own.rank == nil and v.own.score == 7 and Services.Ordered.calls == calls, "m7ranks/RK4 RK5 world", `{#v.rows} rows, top {v.rows[1] and v.rows[1].score}, own {v.own.score}`)

	Ranks.testBlock[900060] = true
	local b = Board.view(d, UID, "honor", "world")
	add(b.rows[1].userId == 900059, "m7ranks/RK7 blocked", `top is {b.rows[1].userId}`)

	local ids = {}
	for i = 1, 40 do
		table.insert(ids, 900000 + i)
	end
	Services.Social.setFriendList(UID, ids)
	calls = Services.Ordered.calls
	local friends = Board.view(d, UID, "honor", "friends")
	local reads = Services.Ordered.calls - calls
	Board.view(d, UID, "honor", "friends")
	add(reads == 30 and Services.Ordered.calls == calls + 30 and #friends.rows == 31 and friends.own.rank == 31, "m7ranks/RK12 friends", `{reads} reads, {#friends.rows} rows, own {friends.own.rank}`)
	Services.Social.setFriendList(UID, {})

	add(Ranks.store("honor", week) ~= Ranks.store("honor", week + 1), "m7ranks/RK6 week store", Ranks.store("honor", week + 1))

	Services.Ordered.reset()
	Ranks.reset()
	Board.reset()
	return out
end

return { api = api, checks = checks, order = { "m7orders", "m7ranks" } }
