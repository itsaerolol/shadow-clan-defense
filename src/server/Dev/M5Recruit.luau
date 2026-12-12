-- M5 recruit hooks and checks (m5-spec 13.1 recruit; 13.3 Q5 to Q11, Q16 to Q22; 13.7 F1 to
-- F5, F8, F9, F12 server side). Each check runs on a fresh template profile for the local
-- player and puts the real one back when it ends. The mock clock is put back too.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Server = ServerScriptService.Server
local Core = Server.Core
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Services = require(Core.Services)
local Template = require(Core.Profile.Template)
local Schema = require(Core.Profile.Schema)
local Collection = require(Core.Collection)
local LobbyRemotes = require(Server.Lobby.Remotes)
local RecruitServer = require(Server.Lobby.Recruit)
local Recruit = require(ReplicatedStorage.Shared.Recruit)
local Rarity = require(ReplicatedStorage.Shared.Rarity)

local line = Checks.line
local H = Checks.helpers
local api, checks = {}, {}
local Clock = Services.Clock

local function me(): Player
	return assert(Checks.player(), "no player")
end

local function call(e: Instance, name: string, ...)
	Guard.refill(e)
	return LobbyRemotes.handlers[name](e, ...)
end

-- recruit state | call <1|5> [scrollId] | seed <n> | force <unitId|rarity> [times] |
-- sim <n> [seed] [off] | pity <oath> <legend>
function api.recruit(op: string, a: any, b: any, c: any)
	local p = me()
	local prof = Save.of(p)
	if op == "state" then
		return if prof then RecruitServer.state(prof.data) else "no profile"
	elseif op == "call" then
		RecruitServer.resetFloor(p)
		local scroll = b or Recruit.scrollAt(Clock.now())
		local ok, code, text, data = call(p, "RecruitCall", scroll, tonumber(a) or 1)
		return { ok = ok, code = code, text = text, data = data }
	elseif op == "seed" then
		RecruitServer.rng = Random.new(tonumber(a) or 1)
		return `seeded {a}`
	elseif op == "force" then
		for _ = 1, tonumber(b) or 1 do
			table.insert(RecruitServer.forced, tostring(a))
		end
		return RecruitServer.forced
	elseif op == "sim" then
		local s = Recruit.simulate(Random.new(tonumber(b) or 1), tonumber(a) or 1000, c ~= "off", Recruit.scrollAt(Clock.now()))
		return s
	elseif op == "pity" then
		if not prof then
			return "no profile"
		end
		prof.data.recruit.pity = { oath = tonumber(a) or 0, legend = tonumber(b) or 0 }
		Save.main:touch(prof)
		return prof.data.recruit.pity
	elseif op == "delay" then -- seconds the RecruitCall reply waits after the call is done (R4)
		RecruitServer.replyDelay = tonumber(a)
		return RecruitServer.replyDelay or "off"
	end
	return "recruit state|call|seed|force|sim|pity|delay"
end

-- Fresh template data for the local player; returns a function that puts the real data back.
local function freshProfile(p: Player): () -> ()
	local prof = assert(Save.of(p), "no profile")
	local real = prof.data
	local fresh = Template.new()
	fresh.meta = real.meta
	prof.data = fresh
	Save.main:touch(prof)
	table.clear(RecruitServer.forced)
	RecruitServer.resetFloor(p)
	return function()
		local now = Save.of(p)
		if now then
			now.data = real
			Save.main:touch(now)
		end
		table.clear(RecruitServer.forced)
		RecruitServer.resetFloor(p)
	end
end

local function rc(n: number, scroll: string?)
	return api.recruit("call", n, scroll)
end

local function rank(r: string): number
	return Rarity.rank[r] or 0
end

function checks.m5recruit()
	local out = {}
	local p = me()
	Checks.api.scene("Lobby")
	local done = freshProfile(p)
	local d = function()
		return Save.of(p).data
	end
	local A = Checks.api

	-- Q5 first call
	local r1 = rc(1)
	local res = r1.data and r1.data.results[1]
	local q5 = r1.ok and res and rank(res.rarity) >= 2 and res.kind == "new" and d().flags.firstCall == true and d().wallet.koban == 100 and r1.data.state.next == "standard"
	table.insert(out, line(q5, "m5recruit/Q5 first call", `{res and res.unitId} {res and res.rarity} {res and res.kind}; koban {d().wallet.koban}; next {r1.data and r1.data.state.next}`))
	-- second call on standard: a forced Common shows it can be Common
	api.recruit("force", "common")
	local r2 = rc(1)
	local res2 = r2.data and r2.data.results[1]
	table.insert(out, line(r2.ok and res2 and res2.rarity == "Common" and res2.table == "standard" and d().wallet.koban == 0, "m5recruit/Q5 second call", `{res2 and res2.unitId} {res2 and res2.rarity} on {res2 and res2.table}, koban {d().wallet.koban}`))

	-- Q6 price
	A.koban(1000)
	local r6a = rc(1)
	local k6a = d().wallet.koban
	local r6b = rc(5)
	local k6b = d().wallet.koban
	table.insert(out, line(r6a.ok and k6a == 900 and r6b.ok and k6b == 450 and #r6b.data.results == 5 and r6b.data.spent == 450 and r6b.data.wallet == k6b, "m5recruit/Q6 price",
		`CALL 1 to {k6a}, CALL 5 to {k6b} with {r6b.data and #r6b.data.results} results`))

	-- Q7 cannot afford
	A.koban(99)
	local before = HttpService:JSONEncode(d().units)
	local p0 = d().recruit.pulls
	local r7a = rc(1)
	A.koban(449)
	local r7b = rc(5)
	local same = HttpService:JSONEncode(d().units) == before and d().recruit.pulls == p0 and d().wallet.koban == 449
	A.koban(450)
	local r7c = rc(5)
	table.insert(out, line(not r7a.ok and r7a.code == "NO_KOBAN" and not r7b.ok and r7b.code == "NO_KOBAN" and same and r7c.ok and d().wallet.koban == 0,
		"m5recruit/Q7 cannot afford", `99: {r7a.code} ({r7a.text}), 449: {r7b.code}, unchanged {same}, 450: {r7c.ok} left {d().wallet.koban}`))

	-- Q8 Oath Card
	A.koban(10000)
	api.recruit("pity", 9, 0)
	local r8 = rc(1)
	local e8 = r8.data and r8.data.results[1]
	local o8 = d().recruit.pity.oath
	api.recruit("pity", 8, 0)
	api.recruit("force", "common")
	rc(1)
	local o8b = d().recruit.pity.oath
	table.insert(out, line(e8 and rank(e8.rarity) >= 3 and e8.table == "oath" and o8 == 0 and o8b == 9, "m5recruit/Q8 Oath Card", `at 9: {e8 and e8.rarity} on {e8 and e8.table}, stamps {o8}; 8 plus a Common: {o8b}`))

	-- Q9 Legend Oath
	api.recruit("pity", 0, 49)
	local r9 = rc(1)
	local e9 = r9.data and r9.data.results[1]
	local pi9 = d().recruit.pity
	table.insert(out, line(e9 and e9.rarity == "Legendary" and pi9.oath == 0 and pi9.legend == 0, "m5recruit/Q9 Legend Oath", `{e9 and e9.unitId} {e9 and e9.rarity}, counters {pi9.oath} {pi9.legend}`))

	-- Q10 order: Legend Oath beats Oath sealed; first call beats both
	api.recruit("pity", 9, 49)
	local r10 = rc(1)
	local e10 = r10.data and r10.data.results[1]
	d().flags.firstCall = nil
	api.recruit("pity", 9, 49)
	local nextFirst = api.recruit("state").next
	d().flags.firstCall = true
	table.insert(out, line(e10 and e10.rarity == "Legendary" and e10.table == "legend" and nextFirst == "first", "m5recruit/Q10 order", `9 and 49: {e10 and e10.table} {e10 and e10.rarity}; new profile at 9 and 49: {nextFirst}`))

	-- Q11 batch crosses a guarantee
	api.recruit("pity", 7, 0)
	api.recruit("force", "common", 2)
	local r11 = rc(5)
	local rs = r11.data and r11.data.results or {}
	table.insert(out, line(#rs == 5 and rs[1].rarity == "Common" and rs[2].rarity == "Common" and rank(rs[3].rarity) >= 3 and rs[3].table == "oath",
		"m5recruit/Q11 batch crosses a guarantee", `{rs[1] and rs[1].rarity}, {rs[2] and rs[2].rarity}, {rs[3] and rs[3].rarity} on {rs[3] and rs[3].table}`))

	-- Q12 to Q15 through the real call (force). Earlier calls may own these: start clean.
	for _, id in { "tsumuji", "okibi" } do
		local uid = Collection.find(d(), id)
		if uid then
			d().units.owned[uid] = nil
			d().units.seen[id] = nil
			for i, s in d().loadout.slots do
				if s == uid then
					d().loadout.slots[i] = ""
				end
			end
		end
	end
	Collection.own(d(), "okibi")
	api.recruit("force", "tsumuji")
	local r12 = rc(1)
	local g12 = r12.data and r12.data.results[1]
	local _, x12 = Collection.find(d(), "tsumuji")
	api.recruit("force", "okibi", 3)
	local had = Collection.find(d(), "okibi") ~= nil
	local k13 = {}
	for _ = 1, 3 do
		local r = rc(1)
		local g = r.data and r.data.results[1]
		table.insert(k13, g and `{g.kind} {g.stars}/{g.copies}` or "?")
	end
	Collection.own(d(), "hinowa", 1, 5, 0)
	local kb = d().wallet.koban
	api.recruit("force", "hinowa")
	local r15 = rc(1)
	local g15 = r15.data and r15.data.results[1]
	table.insert(out, line(g12 and g12.kind == "new" and x12 and x12.src == "recruit" and x12.level == 1 and d().units.seen.tsumuji
		and table.concat(k13, ", ") == "star 1/0, copy 1/1, star 2/0" and g15 and g15.kind == "koban" and g15.koban == 200 and d().wallet.koban == kb - 100 + 200,
		"m5recruit/Q12 Q15 through the call", `tsumuji {g12 and g12.kind}; okibi (had {had}): {table.concat(k13, ", ")}; hinowa {g15 and g15.kind} +{g15 and g15.koban}`))

	-- Q19 log: 25 more calls, 20 kept, newest last
	for _ = 1, 5 do
		rc(5)
	end
	local log = d().recruit.log
	local newest = log[#log]
	table.insert(out, line(#log == 20 and newest and newest.t >= log[1].t and type(newest.id) == "string" and type(newest.k) == "string", "m5recruit/Q19 log", `{#log} entries, newest {newest and newest.id} {newest and newest.k}`))

	-- Q20 next table and its odds
	local cases = {}
	local q20 = true
	for _, c in { { nil, 0, 0, "first" }, { true, 0, 0, "standard" }, { true, 9, 0, "oath" }, { true, 0, 49, "legend" } } do
		d().flags.firstCall = c[1]
		api.recruit("pity", c[2], c[3])
		local st = api.recruit("state")
		local want = Recruit.oddsList(c[4], st.scrollId)
		local match = #st.odds == 16
		for i, o in st.odds do
			match = match and o.unitId == want[i].unitId and math.abs(o.bp - want[i].bp) < 1e-9
		end
		q20 = q20 and st.next == c[4] and match
		table.insert(cases, `{st.next}{if match then "" else "(odds differ)"}`)
	end
	d().flags.firstCall = true
	table.insert(out, line(q20, "m5recruit/Q20 next table", table.concat(cases, ", ")))

	-- Q16 to Q18: the scroll clock (mock clock; put back after)
	local offset0 = Clock.offset
	local day = math.floor(Clock.now() / 86400)
	Clock.advance(((4 - day % 4) % 4) * 86400)
	local seen = {}
	local endsOk = true
	for i = 1, 5 do
		local st = api.recruit("state")
		table.insert(seen, st.scrollId)
		endsOk = endsOk and st.endsAt == (math.floor(st.now / 86400) + 1) * 86400
		if i < 5 then
			Clock.advance(86400)
		end
	end
	table.insert(out, line(seen[1] == "scroll_fire" and seen[2] == "scroll_wind" and seen[3] == "scroll_earth" and seen[4] == "scroll_water" and seen[5] == "scroll_fire" and endsOk,
		"m5recruit/Q16 scroll clock", `{table.concat(seen, ", ")}; endsAt next midnight {endsOk}`))
	-- Q17 stale scroll; Q18 counters cross midnight
	local st17 = api.recruit("state")
	api.recruit("pity", 5, 20)
	A.koban(500)
	Clock.advance(st17.endsAt - Clock.now() + 1)
	local r17 = rc(1, st17.scrollId)
	local pi18 = d().recruit.pity
	table.insert(out, line(not r17.ok and r17.code == "STALE_SCROLL" and d().wallet.koban == 500, "m5recruit/Q17 stale scroll", `{r17.code}, koban {d().wallet.koban}`))
	table.insert(out, line(pi18.oath == 5 and pi18.legend == 20, "m5recruit/Q18 shared counters", `after midnight {pi18.oath} {pi18.legend}`))
	Clock.offset = offset0

	-- F1 to F5, F8, F9 through the handler (the client run repeats these on the wire)
	A.koban(1000)
	local scroll = Recruit.scrollAt(Clock.now())
	local f = {}
	local function try(...)
		RecruitServer.resetFloor(p)
		local ok, code = call(p, "RecruitCall", ...)
		return if ok then "ok" else tostring(code)
	end
	f.F1 = try(scroll, 3)
	f.F2 = table.concat({ try(scroll, 1.5), try(scroll, 0 / 0), try(scroll, "5"), try(scroll, -5), try(scroll, 1e9) }, ",")
	f.F3 = table.concat({ try("scroll_gold", 1), try(string.rep("s", 200), 1), try({}, 1) }, ",")
	f.F5 = try(scroll, 1, "kaen", 0)
	local k0 = d().wallet.koban
	RecruitServer.resetFloor(p)
	local okN, nBusy, nOther = 0, 0, 0
	for _ = 1, 30 do
		Guard.refill(p)
		local ok, code = LobbyRemotes.handlers.RecruitCall(p, scroll, 1)
		if ok then
			okN += 1
		elseif code == "BUSY" or code == "RATE" then
			nBusy += 1
		else
			nOther += 1
		end
	end
	local spent = k0 - d().wallet.koban
	p:SetAttribute("Scene", "Match")
	f.F8 = try(scroll, 1)
	p:SetAttribute("Scene", "Lobby")
	table.insert(out, line(f.F1 == "BAD_ARGS" and f.F2 == "BAD_ARGS,BAD_ARGS,BAD_ARGS,BAD_ARGS,BAD_ARGS" and f.F3 == "BAD_SCROLL,BAD_ARGS,BAD_ARGS" and f.F5 == "BAD_ARGS" and f.F8 == "BAD_STATE",
		"m5recruit/F1 F2 F3 F5 F8 forged calls", `F1 {f.F1}; F2 {f.F2}; F3 {f.F3}; F5 {f.F5}; F8 {f.F8}`))
	table.insert(out, line(okN == 1 and spent == 100 and nBusy == 29 and nOther == 0 and d().wallet.koban >= 0, "m5recruit/F4 thirty in a frame", `{okN} ok, {nBusy} BUSY or RATE, {nOther} other; spent {spent}`))

	-- F9 a call before the profile is in: NO_PROFILE (a lobby bot with no profile)
	A.bot("add", "Ghost", "noprofile")
	local ghost = game:GetService("ServerStorage").LobbyBots:FindFirstChild("Ghost")
	Guard.refill(ghost)
	local okG, cG = LobbyRemotes.handlers.RecruitCall(ghost, scroll, 1)
	A.bot("remove", "Ghost")
	table.insert(out, line(not okG and cG == "NO_PROFILE", "m5recruit/F9 before the profile", tostring(cG)))

	-- F12 every refusal above has a log line with the right level
	local levels = {}
	for _, item in Guard.log do
		if item.remote == "RecruitCall" or item.remote == "LoadoutSet" then
			levels[item.code] = item.level
		end
	end
	local f12 = levels.NO_PROFILE == "info" and levels.BAD_ARGS == "forged" and levels.BAD_SCROLL == "forged" and levels.NO_KOBAN == "info" and levels.STALE_SCROLL == "info" and levels.BUSY == "info" and levels.BAD_STATE == "info"
	table.insert(out, line(f12, "m5recruit/F12 guard log", HttpService:JSONEncode(levels)))

	done()
	Checks.api.scene("Match") -- later checks run in the match
	return out
end

-- Q21 and Q22: saves. Run on the real profile with a known change; put back after.
function checks.m5recruitsave()
	local out = {}
	local p = me()
	Checks.api.scene("Lobby")
	local done = freshProfile(p)
	local A = Checks.api
	local key = Save.key(p.UserId)
	A.koban(1000)
	Save.main:saveNow(Save.of(p), "checkpoint")
	local r = rc(1)
	local data = Save.of(p).data
	H.waitFor(function()
		local env = A.store("dump", key)
		return env and env.data and env.data.wallet.koban == data.wallet.koban
	end, 5)
	local env = A.store("dump", key)
	local stored = env and env.data
	local same = stored and stored.wallet.koban == 900 and stored.recruit.pulls == data.recruit.pulls and HttpService:JSONEncode(stored.recruit.pity) == HttpService:JSONEncode(data.recruit.pity)
		and stored.units.seen[r.data.results[1].unitId] == true
	local rj = A.rejoin()
	local back = rj.data and rj.data.wallet.koban == 900 and rj.data.recruit.pulls == data.recruit.pulls
	table.insert(out, line(r.ok and same and back, "m5recruit/Q21 saved", `checkpoint koban {stored and stored.wallet.koban}, pulls {stored and stored.recruit.pulls}; after rejoin {rj.data and rj.data.wallet.koban}`))

	-- Q22 store failing: the call works in memory; once the store recovers the envelope matches
	A.store("fail", 5)
	local r22 = rc(1)
	local mem = Save.of(p).data.wallet.koban
	A.store("fail", 0)
	local saved = Save.main:saveNow(Save.of(p), "checkpoint")
	H.waitFor(function()
		local e = A.store("dump", key)
		return e and e.data and e.data.wallet.koban == mem
	end, 8)
	local e22 = A.store("dump", key)
	table.insert(out, line(r22.ok and mem == 800 and e22 and e22.data.wallet.koban == mem, "m5recruit/Q22 store failing", `call {r22.ok}, memory {mem}, save {saved}, stored {e22 and e22.data.wallet.koban}`))
	done()
	Save.main:saveNow(Save.of(p), "checkpoint")
	Checks.api.scene("Match")
	return out
end

return { api = api, checks = checks, order = { "m5recruit", "m5recruitsave" } }
