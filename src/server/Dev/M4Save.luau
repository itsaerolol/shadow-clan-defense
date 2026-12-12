-- M4 S3 test hooks and checks (m4-spec 12.1, 12.2): save sessions on the mock store.
-- Fake profiles use user ids from 900001 up and no entry ("their player is gone"), so they never
-- touch the local player's profile. Lock tests run the mock clock fast (Clock.setScale).
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local Checks = require(script.Parent.Checks)
local Core = ServerScriptService.Server.Core
local Services = require(Core.Services)
local Save = require(Core.Save)
local Template = require(Core.Profile.Template)
local Schema = require(Core.Profile.Schema)

local line = Checks.line
local H = Checks.helpers
local api, checks = {}, {}
local Store, Clock = Services.Store, Services.Clock

local function me(name: string?): Player?
	if name then
		return Players:FindFirstChild(name) :: Player?
	end
	return Players:GetPlayers()[1]
end

local nextFake = 900000
local function fakeId(): number
	nextFake += 1
	return nextFake
end

local function envelope(uid: number, data: any, v: number?, lock: any?)
	return { v = v or 1, data = data, lock = lock, n = 3, t = Clock.now() }
end

local function versions(uid: number): number
	return Store.versions[Save.key(uid)] or 0
end

-- Hooks -------------------------------------------------------------------

function api.profile(name: string?)
	local p = me(name)
	local prof = p and Save.of(p)
	return if prof then prof.data else "no profile"
end

function api.envelope(name: string?)
	local p = me(name)
	return p and Store:dump(Save.key(Save.userIdOf(p)))
end

function api.save(name: string?)
	local p = me(name)
	local prof = p and Save.of(p)
	if not prof then
		return "no profile"
	end
	return Save.main:saveNow(prof, "checkpoint")
end

function api.rejoin(name: string?)
	local p = assert(me(name), "no player")
	local r1 = Save.main:leave(p)
	local env = Store:dump(Save.key(p.UserId))
	local prof, why = Save.main:join(p)
	return { release = r1, lockAfterLeave = env and env.lock, reload = why or "ok", data = prof and prof.data }
end

-- store foreignLock <ageSeconds> [userId]: another server's lock on that key (default a fresh
-- test id with a template profile). Returns the user id.
local baseStore = api.store
function api.storeLock(age: number, uid: number?)
	local id = uid or fakeId()
	local env = Store:dump(Save.key(id)) or envelope(id, Template.new())
	env.lock = { id = "foreign-" .. HttpService:GenerateGUID(false), job = "other", place = "Dev", t = Clock.now() - (tonumber(age) or 0) }
	Store:seed(Save.key(id), env)
	return id
end
local _ = baseStore

-- Checks ------------------------------------------------------------------

local function withScale(k: number, fn)
	Clock.setScale(k)
	local ok, err = pcall(fn)
	Clock.setScale(1)
	if not ok then
		error(err, 0)
	end
end

function checks.save()
	local out = {}
	local main = Save.main
	local p = me()

	-- P1 first join: a fresh test entry (the local player has earned rewards by now).
	local entry1 = Instance.new("Folder")
	entry1.Name = "P1Entry"
	entry1:SetAttribute("UserId", fakeId())
	entry1.Parent = game:GetService("ServerStorage")
	local prof1 = main:join(entry1)
	local env1 = prof1 and Store:dump(prof1.key)
	local d1 = prof1 and prof1.data
	table.insert(out, line(d1 ~= nil and d1.wallet.koban == 200 and d1.units.owned.u4.level == 1 and d1.loadout.slots[1] == "u1" and entry1:GetAttribute("ProfileReady") == true and env1.v == 1 and env1.lock and env1.lock.id == prof1.lockId,
		"save/P1 first join", d1 and `koban {d1.wallet.koban}, ready {entry1:GetAttribute("ProfileReady")}, v {env1 and env1.v}, our lock {env1 and env1.lock and env1.lock.id == prof1.lockId}` or "no profile"))
	if prof1 then
		main:leave(entry1)
	end
	entry1:Destroy()
	local prof = p and Save.of(p)
	local env = prof and Store:dump(prof.key)

	-- P2, P3 save, release on leave, reload.
	if prof then
		prof.data.wallet.koban = 777
		prof.data.ledger.matches = { "m-check" }
		main:touch(prof)
		local oldLock, oldN = prof.lockId, (env and env.n) or 0
		local r = api.rejoin()
		local now = Save.of(p)
		local env2 = now and Store:dump(now.key)
		table.insert(out, line(r.release == "ok" and r.lockAfterLeave == nil, "save/P3 release on leave", `release {r.release}, lock after leave {HttpService:JSONEncode(r.lockAfterLeave)}`))
		table.insert(out, line(now ~= nil and now.data.wallet.koban == 777 and now.data.ledger.matches[1] == "m-check" and now.lockId ~= oldLock and env2.n > oldN,
			"save/P2 save and reload", `koban {now and now.data.wallet.koban}, new lock {now and now.lockId ~= oldLock}, n {oldN} -> {env2 and env2.n}`))
		if now then
			now.data.ledger.matches = {}
			main:touch(now)
		end
	end

	withScale(30, function()
		-- P4 lock respected, then taken after 40 s.
		local uid = api.storeLock(10)
		local v0 = versions(uid)
		local r0 = main.releaseRequests
		local prof4, why4, tr = main:load(uid, nil)
		table.insert(out, line(prof4 ~= nil and prof4.status == "stolen" and versions(uid) == v0 + 1 and tr.published == tr.tries - 1 and main.releaseRequests - r0 == tr.published,
			"save/P4 lock respected", `{tr.tries} tries, {tr.published} release requests, writes {versions(uid) - v0}, status {prof4 and prof4.status or why4}`))
		if prof4 then
			main:release(prof4)
		end

		-- P5 fast hand-off: the other server's player is gone, the bus message frees it.
		local other = main:otherServer()
		local uid5 = fakeId()
		local held = other:load(uid5, nil)
		local p5, w5, t5 = main:load(uid5, nil)
		table.insert(out, line(held ~= nil and p5 ~= nil and t5.tries <= 2 and held.released, "save/P5 fast hand-off", `tries {t5.tries}, other released {held and held.released}, {w5 or "ok"}`))
		if p5 then
			main:release(p5)
		end

		-- P6 take-over with the bus dropping: 40 s, then the old server's save is cancelled.
		local uid6 = fakeId()
		local held6 = other:load(uid6, nil)
		local lostFired = false
		other:onLost(function(pr)
			if pr == held6 then
				lostFired = true
			end
		end)
		Services.Bus.drop(true)
		local p6, _, t6 = main:load(uid6, nil)
		Services.Bus.drop(false)
		local v6 = versions(uid6)
		local r6 = other:saveNow(held6, "checkpoint")
		task.wait(0.1)
		local r6b = other:saveNow(held6, "checkpoint")
		table.insert(out, line(p6 ~= nil and p6.status == "stolen" and r6 == "lost" and r6b == "lost" and lostFired and versions(uid6) == v6,
			"save/P6 take-over", `tries {t6.tries}, old save {r6} then {r6b}, onLost {lostFired}, writes after {versions(uid6) - v6}`))
		if p6 then
			main:release(p6)
		end

		-- P7 dead lock taken on the first try.
		local uid7 = api.storeLock(601)
		local p7, _, t7 = main:load(uid7, nil)
		table.insert(out, line(p7 ~= nil and t7.tries == 1 and p7.status == "dead", "save/P7 dead lock", `tries {t7.tries}, status {p7 and p7.status}`))
		if p7 then
			main:release(p7)
		end

		-- P12 load failure: kicked at 60 s, nothing written.
		local uid12 = fakeId()
		Store:failNext(1000, "502")
		local p12, w12, t12 = main:load(uid12, nil)
		Store:failNext(0)
		table.insert(out, line(p12 == nil and w12 == "timeout" and main.kicks[uid12] ~= nil and Store:dump(Save.key(uid12)) == nil,
			"save/P12 load failure", `{w12}, {t12.tries} tries, kick "{main.kicks[uid12]}", stored {Store:dump(Save.key(uid12)) ~= nil}`))

		-- P13 autosave retry: fails 3 times, succeeds on the 4th, waits near 1, 2, 4.
		local uid13 = fakeId()
		local p13 = main:load(uid13, nil)
		Store:failNext(3, "502", Save.key(uid13))
		local r13 = main:saveNow(p13, "autosave")
		local w = p13.waits
		local near = #w == 3 and math.abs(w[1] - 1) <= 0.25 and math.abs(w[2] - 2) <= 0.5 and math.abs(w[3] - 4) <= 1
		table.insert(out, line(r13 == "ok" and near and p13.saveState == "ok", "save/P13 autosave retry", `{r13}, waits {string.format("%.2f, %.2f, %.2f", w[1] or 0, w[2] or 0, w[3] or 0)}`))
		main:release(p13)

		-- P14 budget: the autosave waits and never calls the store; a release still goes through.
		local uid14 = fakeId()
		local p14 = main:load(uid14, nil)
		local v14 = versions(uid14)
		Store:setBudget(2)
		local job = main:enqueue(p14, "autosave")
		Clock.sleep(25)
		local waitedNoCall = versions(uid14) == v14 and (p14.budgetWaits or 0) >= 1
		local rel = main:release(p14)
		Store:setBudget(nil)
		local env14 = Store:dump(Save.key(uid14))
		table.insert(out, line(waitedNoCall and job.result == "superseded" and rel == "ok" and env14.lock == nil,
			"save/P14 budget", `budget waits {p14.budgetWaits}, autosave {job.result}, release {rel}`))

		-- P17 JSON safety: NaN refused, SaveState retrying, stored data intact.
		local uid17 = fakeId()
		local p17 = main:load(uid17, nil)
		p17.data.wallet.koban = 321
		main:saveNow(p17)
		p17.data.flags.bad = 0 / 0
		local r17 = main:saveNow(p17, "checkpoint")
		local stored = Store:dump(Save.key(uid17))
		p17.data.flags.bad = nil
		table.insert(out, line(r17 == "failed" and p17.saveState == "retrying" and stored.data.wallet.koban == 321 and stored.data.flags.bad == nil,
			"save/P17 JSON safety", `{r17}, state {p17.saveState}, stored koban {stored.data.wallet.koban}, last error {p17.lastError and string.sub(p17.lastError, 1, 40)}`))
		main:release(p17)
	end)

	-- P8 migration from version 0.
	local uid8 = fakeId()
	local v0 = Template.new()
	v0.coins = 350
	v0.wallet, v0.lifetime, v0.clan = nil, nil, nil
	Store:seed(Save.key(uid8), envelope(uid8, v0, 0))
	local p8 = main:load(uid8, nil)
	local e8 = Store:dump(Save.key(uid8))
	table.insert(out, line(p8 ~= nil and p8.data.wallet.koban == 350 and p8.data.clan.level == 1 and e8.v == 1, "save/P8 migration", `koban {p8 and p8.data.wallet.koban}, v {e8.v}`))
	if p8 then
		main:release(p8)
	end

	-- P9 unknown keys survive load and save; flags filled.
	local uid9 = fakeId()
	local d9 = Template.new()
	d9.future = { x = 1 }
	d9.flags = nil
	Store:seed(Save.key(uid9), envelope(uid9, d9))
	local p9 = main:load(uid9, nil)
	main:saveNow(p9)
	local e9 = Store:dump(Save.key(uid9))
	table.insert(out, line(e9.data.future and e9.data.future.x == 1 and type(e9.data.flags) == "table", "save/P9 reconcile keeps unknown keys", `future.x {e9.data.future and e9.data.future.x}`))
	main:release(p9)

	-- P10 newer version, P11 broken data: no write, kick, envelope unchanged.
	local uid10 = fakeId()
	Store:seed(Save.key(uid10), envelope(uid10, Template.new(), 99))
	local before10 = HttpService:JSONEncode(Store:dump(Save.key(uid10)))
	local p10, w10 = main:load(uid10, nil)
	table.insert(out, line(p10 == nil and w10 == "newer" and main.kicks[uid10] == "Shadow Clan Defense was updated. Please rejoin." and HttpService:JSONEncode(Store:dump(Save.key(uid10))) == before10,
		"save/P10 newer version", `{w10}, kick "{main.kicks[uid10]}"`))
	local uid11 = fakeId()
	local d11 = Template.new()
	d11.wallet = "lots"
	Store:seed(Save.key(uid11), envelope(uid11, d11))
	local before11 = HttpService:JSONEncode(Store:dump(Save.key(uid11)))
	local p11, w11 = main:load(uid11, nil)
	table.insert(out, line(p11 == nil and w11 == "unreadable" and string.find(main.kicks[uid11] or "", "P-" .. uid11, 1, true) ~= nil and HttpService:JSONEncode(Store:dump(Save.key(uid11))) == before11,
		"save/P11 broken data", `{w11}, kick "{main.kicks[uid11]}"`))

	-- P15 order: one request at a time per key; the newest value lands last.
	local uid15 = fakeId()
	local p15 = main:load(uid15, nil)
	Store.stats.maxInFlight = 0
	Store:setLatency(0.5)
	local jobs = {}
	for i = 1, 3 do
		p15.data.wallet.koban = 1000 + i
		table.insert(jobs, main:enqueue(p15, "checkpoint"))
		task.wait(0.05)
	end
	main:wait(jobs[3])
	Store:setLatency(0)
	local e15 = Store:dump(Save.key(uid15))
	table.insert(out, line(Store.stats.maxInFlight <= 1 and e15.data.wallet.koban == 1003, "save/P15 order", `max in flight {Store.stats.maxInFlight}, stored {e15.data.wallet.koban}, superseded {jobs[2].superseded == true}`))
	main:release(p15)

	-- P16 shutdown: 3 profiles on another server, latency 1, all unlocked within 25 s.
	local other = main:otherServer()
	local ids = { fakeId(), fakeId(), fakeId() }
	for _, id in ids do
		other:load(id, nil)
	end
	Store:setLatency(1)
	local t0 = os.clock()
	local pending = other:closeAll()
	local took = os.clock() - t0
	Store:setLatency(0)
	local unlocked = 0
	for _, id in ids do
		local e = Store:dump(Save.key(id))
		if e and e.lock == nil then
			unlocked += 1
		end
	end
	table.insert(out, line(pending == 0 and unlocked == 3 and took < 25, "save/P16 shutdown", `{unlocked} of 3 unlocked in {string.format("%.1f", took)} s`))

	-- M3 (review R4): data that would not load is never stored. A save is refused with SaveState
	-- failing; the release gives the lock back over the last good data.
	local uidV = fakeId()
	local pV = main:load(uidV, nil)
	pV.data.wallet.koban = 321
	main:saveNow(pV)
	local goodEnv = HttpService:JSONEncode(Store:dump(Save.key(uidV)))
	pV.data.wallet.koban = 12.5
	pV.data.loadout.slots[5] = "u999"
	local rV = main:saveNow(pV)
	local afterEnv = HttpService:JSONEncode(Store:dump(Save.key(uidV)))
	local stateV = pV.saveState
	local relV = main:release(pV)
	local envV = Store:dump(Save.key(uidV))
	local reload = Schema.load(envV.data, envV.v)
	table.insert(out, line(rV == "invalid" and afterEnv == goodEnv and stateV == "failing" and relV == "ok" and envV.lock == nil and envV.data.wallet.koban == 321 and reload ~= nil,
		"save/M3 write validation", `save {rV}, store unchanged {afterEnv == goodEnv}, SaveState {stateV}, release {relV}, stored koban {envV.data.wallet.koban}, loads {reload ~= nil}`))

	-- L1: a release whose data the store can never take (NaN, error 104) gives the lock back over
	-- the last good save after the retry ladder instead of retrying until the server closes.
	local uidN = fakeId()
	local pN = main:load(uidN, nil)
	pN.data.wallet.koban = 432
	main:saveNow(pN)
	pN.data.flags.bad = 0 / 0
	Clock.setScale(40)
	local tN = os.clock()
	local relN = main:release(pN)
	Clock.setScale(1)
	local envN = Store:dump(Save.key(uidN))
	table.insert(out, line(relN == "ok" and envN.lock == nil and envN.data.wallet.koban == 432 and main.profiles[uidN] == nil,
		"save/L1 release that can never store", `release {relN} after {#pN.waits} waits ({string.format("%.1f", os.clock() - tN)} s real), unlocked {envN.lock == nil}, stored koban {envN.data.wallet.koban}`))

	-- R1 (review H1) shutdown order, case 1: PlayerRemoving queued all three releases first (latency
	-- 1 s); closeAll must still wait for those writes before it returns.
	local other1 = main:otherServer()
	local ids1 = { fakeId(), fakeId(), fakeId() }
	local profs1 = {}
	for _, id in ids1 do
		table.insert(profs1, (other1:load(id, nil)))
	end
	Store:setLatency(1)
	for _, pr in profs1 do
		task.spawn(function()
			other1:_leave(pr, nil)
		end)
	end
	task.wait(0.05)
	local t1 = os.clock()
	local pending1 = other1:closeAll()
	local took1 = os.clock() - t1
	local unlockedAtReturn = 0
	for _, id in ids1 do
		local e = Store:dump(Save.key(id))
		if e and e.lock == nil then
			unlockedAtReturn += 1
		end
	end
	Store:setLatency(0)
	table.insert(out, line(pending1 == 0 and unlockedAtReturn == 3 and took1 >= 0.5, "save/H1 shutdown after leave",
		`unlocked when closeAll returned {unlockedAtReturn} of 3, closeAll waited {string.format("%.1f", took1)} s`))

	-- Case 2: BindToClose first, then PlayerRemoving, with an early-leave grant hook. The grant is
	-- in the stored envelope and the hook ran once.
	local other2 = main:otherServer()
	local id2 = fakeId()
	local prof2 = other2:load(id2, nil)
	local k0 = prof2.data.wallet.koban
	local calls = 0
	local hook = function(pr)
		if pr == prof2 then
			calls += 1
			pr.data.wallet.koban += 55
		end
	end
	table.insert(Save.beforeRelease, hook)
	Store:setLatency(0.5)
	local done2 = false
	task.spawn(function()
		other2:closeAll()
		done2 = true
	end)
	task.wait(0.05)
	local r2 = other2:_leave(prof2, nil) -- PlayerRemoving arrives while closeAll is releasing
	H.waitFor(function()
		return done2
	end, 10)
	Store:setLatency(0)
	table.remove(Save.beforeRelease, table.find(Save.beforeRelease, hook))
	local e2 = Store:dump(Save.key(id2))
	table.insert(out, line(r2 == "ok" and calls == 1 and e2 and e2.lock == nil and e2.data.wallet.koban == k0 + 55, "save/H1 close then leave",
		`second leave {r2}, hook ran {calls}, stored koban {e2 and e2.data.wallet.koban} want {k0 + 55}, unlocked {e2 and e2.lock == nil}`))
	return out
end

-- SettingsSet (m4-spec 13 note): whitelisted keys and types, saved, back after a rejoin.
function checks.settings()
	local out = {}
	local p = assert(me(), "no player")
	local Settings = require(Core.Settings)
	local h = Settings.handler
	local ok1 = h(p, "music", 3)
	local ok2 = h(p, "partyInvites", "Nobody")
	local _, c3 = h(p, "admin", true)
	local _, c4 = h(p, "music", 11)
	local _, c5 = h(p, "lowDetail", 1)
	table.insert(out, line(ok1 and ok2 and c3 == "BAD_KEY" and c4 == "BAD_ARGS" and c5 == "BAD_ARGS", "settings/whitelist", `ok {ok1} {ok2}, unknown key {c3}, music 11 {c4}, lowDetail 1 {c5}`))
	api.rejoin()
	local d = Save.of(p).data
	table.insert(out, line(d.settings.music == 3 and d.social.partyInvites == "Nobody", "settings/saved", `music {d.settings.music}, invites {d.social.partyInvites}`))
	h(p, "partyInvites", "Friends")
	return out
end

return { api = api, checks = checks, order = { "save", "settings" } }
