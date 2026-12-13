-- Profile sessions (m4-spec 6.3, 6.4): session-locked load, ordered saves with retry and a
-- budget check, release on leave and at shutdown, lost sessions that never write again.
-- Same algorithm as Roblox's own sample (R18) and ProfileStore (R24); public surface shaped like
-- ProfileStore's so swapping it is one file (Save.load, profile.data, Save.release, onLost).
--
-- One Save instance is one server. Save.main serves this server's players; otherServer() makes
-- a second instance on the same store and bus, which is how a "second server" exists in Studio.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Progress = require(ReplicatedStorage.Shared.Progress)
local Build = require(ReplicatedStorage.Shared.Build)
local Core = script.Parent
local Services = require(Core.Services)
local Place = require(Core.Place)
local Remotes = require(Core.Remotes)
local Template = require(Core.Profile.Template)
local Schema = require(Core.Profile.Schema)

local CFG = Config.SAVE
local TOPIC = "ProfileRelease"

local Save = {}
Save.__index = Save

-- Overridable so tests can record kicks for fake entries.
Save.kick = function(entry: Instance?, message: string)
	if entry and entry:IsA("Player") and entry.Parent then
		entry:Kick(message)
	end
end

function Save.key(userId: number): string
	return `User_{userId}`
end

function Save.userIdOf(entry: Instance): number
	if entry:IsA("Player") then
		return entry.UserId
	end
	return entry:GetAttribute("UserId") or 0
end

function Save.new(opts: any?)
	local o = opts or {}
	local self = setmetatable({}, Save)
	self.serverId = o.serverId or HttpService:GenerateGUID(false)
	self.store = o.store or Services.Store
	self.bus = o.bus or Services.Bus
	self.clock = o.clock or Services.Clock
	self.profiles = {} -- [userId] = profile
	self.lostHandlers = {}
	self.kicks = {} -- [userId] = message, last kick per user (tests read it)
	self.releaseRequests = 0
	self.closing = false
	self.busConn = self.bus.subscribe(TOPIC, function(msg)
		self:_onRelease(msg and msg.Data)
	end)
	return self
end

-- A second server on the same store and bus (m4-spec 6.5 otherServer).
function Save:otherServer()
	return Save.new({ store = self.store, bus = self.bus, clock = self.clock })
end

function Save:onLost(fn)
	table.insert(self.lostHandlers, fn)
end

function Save:get(userId: number)
	return self.profiles[userId]
end

local function jitter(s: number): number
	return s * (1 + (math.random() * 2 - 1) * CFG.jitter)
end

local function stamp(data: any, now: number)
	data.meta.prevSeen = data.meta.lastSeen or 0 -- the visit before this one (welcome back)
	data.meta.lastSeen = now
	data.meta.sessions = (data.meta.sessions or 0) + 1
	data.meta.lastPlace = Place.role()
	data.meta.lastBuild = Build.VERSION
end

function Save:_kick(entry: Instance?, userId: number, message: string)
	self.kicks[userId] = message
	Save.kick(entry, message)
end

---------------------------------------------------------------------------
-- Load (6.3)

-- Loads and locks the profile for `userId`. `entry` is the Player or bot it belongs to (nil
-- for a profile whose player is gone, as tests use). Returns profile, or nil and a reason:
-- "newer", "unreadable", "timeout", "closing", "left".
function Save:load(userId: number, entry: Instance?)
	local key = Save.key(userId)
	local lockId = HttpService:GenerateGUID(false)
	local start = self.clock.now()
	local tries = 0
	local ids = if userId > 0 then { userId } else nil
	local trace = { tries = 0, published = 0, errors = 0 }
	while true do
		if self.closing then
			return nil, "closing", trace
		end
		if entry and entry:IsA("Player") and entry.Parent == nil then
			return nil, "left", trace
		end
		tries += 1
		trace.tries = tries
		local steal = self.clock.now() - start >= CFG.steal
		local status, foreign, why, env = nil, nil, nil, nil
		local ok, err = pcall(function()
			self.store:UpdateAsync(key, function(old)
				status, foreign, why, env = nil, nil, nil, nil
				local now = self.clock.now()
				local lock = { id = lockId, job = self.serverId, place = Place.role(), t = now }
				if old == nil then
					local data = Template.new()
					data.meta.created = now
					stamp(data, now)
					env = { v = Template.VERSION, data = data, lock = lock, n = 1, t = now }
					status = "new"
					return env
				end
				if type(old) ~= "table" or (old.v ~= nil and type(old.v) ~= "number") then
					status, why = "unreadable", "envelope"
					return nil
				end
				local v = old.v or 0
				if v > Template.VERSION then
					status = "newer"
					return nil
				end
				local l = old.lock
				local foreignLive = type(l) == "table" and l.id ~= lockId and type(l.t) == "number" and now - l.t < CFG.deadLock
				if foreignLive and not steal then
					status, foreign = "locked", l
					return nil
				end
				local data, bad = Schema.load(old.data, v)
				if not data then
					status, why = "unreadable", bad
					return nil
				end
				stamp(data, now)
				env = { v = Template.VERSION, data = data, lock = lock, n = (old.n or 0) + 1, t = now }
				status = if foreignLive then "stolen" elseif type(l) == "table" and l.id ~= lockId then "dead" else "ok"
				return env
			end, ids)
		end)
		if ok and env then
			local adopted = self:_adopt(userId, entry, key, lockId, env, status, trace)
			if self.closing then
				-- L9: closeAll already scanned; give the lock back now instead of holding it.
				task.spawn(function()
					self:release(adopted)
				end)
				return nil, "closing", trace
			end
			return adopted, nil, trace
		elseif ok and status == "newer" then
			self:_kick(entry, userId, Strings["kick.updated"])
			return nil, "newer", trace
		elseif ok and status == "unreadable" then
			warn(`[save] {key} could not be read ({why}); not overwritten. Restore a version (R19).`)
			self:_kick(entry, userId, string.format(Strings["kick.unreadable"], tostring(userId)))
			return nil, "unreadable", trace
		elseif ok and status == "locked" then
			trace.published += 1
			self.releaseRequests += 1
			self.bus.publish(TOPIC, { userId = userId, lockId = foreign and foreign.id })
		else
			trace.errors += 1
			warn(`[save] load {key} try {tries} failed: {err}`)
		end
		if self.clock.now() - start >= CFG.giveUp then
			self:_kick(entry, userId, Strings["kick.loadTimeout"])
			return nil, "timeout", trace
		end
		self.clock.sleep(if tries == 1 then CFG.firstRetry else CFG.retry)
	end
end

function Save:_adopt(userId: number, entry: Instance?, key: string, lockId: string, env: any, status: string, trace: any)
	local profile = {
		userId = userId,
		key = key,
		entry = entry,
		data = env.data,
		lockId = lockId,
		n = env.n,
		status = status,
		server = self,
		queue = {},
		working = false,
		releaseQueued = false,
		released = false,
		lost = false,
		failedPeriods = 0,
		saveState = "ok",
		waits = {},
		syncDirty = true,
		playStamp = self.clock.now(),
		trace = trace,
	}
	self.profiles[userId] = profile
	self:touch(profile)
	self:_autosaveLoop(profile)
	return profile
end

---------------------------------------------------------------------------
-- Writes, in order, one at a time per key (6.4)

local function finish(job, result)
	job.done = true
	job.result = result
	for _, th in job.waiters do
		task.spawn(th, result)
	end
	table.clear(job.waiters)
end

-- Queues a write. kind: "autosave" | "checkpoint" | "release". A job not yet started is
-- dropped when a newer one is queued behind it (its waiters move along); a release never is.
function Save:enqueue(profile, kind: string)
	local job = { kind = kind, waiters = {}, done = false, started = false, result = nil }
	if profile.lost then
		finish(job, "lost")
		return job
	end
	if profile.releaseQueued and profile.releaseJob then
		-- H1: one release per profile. Anyone asking later waits on that same write, so
		-- BindToClose cannot count a release as done while its write is still in flight.
		return profile.releaseJob
	end
	for i = #profile.queue, 1, -1 do
		local j = profile.queue[i]
		if not j.started and j.kind ~= "release" then
			for _, th in j.waiters do
				table.insert(job.waiters, th)
			end
			table.clear(j.waiters)
			j.superseded = true
			table.remove(profile.queue, i)
		end
	end
	if kind == "release" then
		profile.releaseQueued = true
		profile.releaseJob = job
	end
	table.insert(profile.queue, job)
	if not profile.working then
		profile.working = true
		task.spawn(function()
			self:_work(profile)
		end)
	end
	return job
end

function Save:wait(job): string
	if job.done then
		return job.result
	end
	table.insert(job.waiters, coroutine.running())
	return coroutine.yield()
end

function Save:_work(profile)
	while #profile.queue > 0 do
		local job = profile.queue[1]
		job.started = true
		local ok, result = pcall(self._run, self, profile, job)
		if not ok then
			warn(`[save] {profile.key} {job.kind}: {result}`)
			result = "failed"
		end
		table.remove(profile.queue, 1)
		finish(job, result)
		if result == "lost" then
			for _, j in profile.queue do
				finish(j, "lost")
			end
			table.clear(profile.queue)
		end
	end
	profile.working = false
end

-- One write. Returns "ok", "lost", "invalid" with the reason, or "error" with the message.
-- M3: the copy is validated as `load` would read it. Data that would not load is never stored: a
-- save is refused, a release gives the lock back over the last good data already in the store.
-- keepStored (L1): a release that gives the lock back and leaves the stored data as it is.
function Save:_write(profile, release: boolean, keepStored: boolean?): (string, string?)
	local lost = false
	local invalid: string? = nil
	local now = self.clock.now()
	local ok, err = pcall(function()
		self.store:UpdateAsync(profile.key, function(old)
			lost, invalid = false, nil
			if type(old) ~= "table" or type(old.lock) ~= "table" or old.lock.id ~= profile.lockId then
				lost = true
				return nil
			end
			if keepStored then
				return { v = old.v, data = old.data, lock = nil, n = (old.n or 0) + 1, t = now }
			end
			local data = Schema.copy(profile.data) -- the copy is taken at the moment of the write
			local good, why = Schema.validate(data)
			if not good then
				invalid = why or "invalid"
				if release then
					return { v = old.v, data = old.data, lock = nil, n = (old.n or 0) + 1, t = now }
				end
				return nil
			end
			data.meta.playSeconds = (data.meta.playSeconds or 0) + math.max(0, math.floor(now - profile.playStamp))
			data.meta.lastSeen = now
			return {
				v = Template.VERSION,
				data = data,
				lock = if release then nil else { id = profile.lockId, job = self.serverId, place = Place.role(), t = now },
				n = (old.n or 0) + 1,
				t = now,
			}
		end, if profile.userId > 0 then { profile.userId } else nil)
	end)
	if ok and lost then
		return "lost"
	end
	if ok and invalid then
		return "invalid", invalid
	end
	if ok then
		profile.data.meta.playSeconds = (profile.data.meta.playSeconds or 0) + math.max(0, math.floor(now - profile.playStamp))
		profile.playStamp = now
		profile.n = (profile.n or 0) + 1
		return "ok"
	end
	return "error", tostring(err)
end

function Save:_setState(profile, state: string)
	profile.saveState = state
	if profile.entry and profile.entry.Parent then
		profile.entry:SetAttribute("SaveState", state)
	end
end

function Save:_run(profile, job): string
	if job.kind == "autosave" then
		-- Budget (6.4): wait while the store is short; a release behind us wins.
		while self.store:GetRequestBudget() < self:_count() + CFG.budgetFloor do
			profile.budgetWaits = (profile.budgetWaits or 0) + 1
			if profile.releaseQueued or self.closing then
				return "superseded"
			end
			self.clock.sleep(CFG.budgetWait)
		end
	end
	local release = job.kind == "release"
	local tries = 0
	while true do
		tries += 1
		local r, err = self:_write(profile, release)
		if r == "lost" then
			self:_lost(profile)
			return "lost"
		elseif r == "invalid" then
			-- Not a store fault: retrying writes the same bad data. Keep what is stored.
			profile.lastError = `invalid: {err}`
			if profile.lastInvalid ~= err then
				profile.lastInvalid = err
				warn(`[save] {profile.key} {job.kind} refused: the profile would not load ({err}). The store keeps the last good save.`)
			end
			self:_setState(profile, "failing")
			if release then
				profile.released = true
				if self.profiles[profile.userId] == profile then
					self.profiles[profile.userId] = nil
				end
				return "ok"
			end
			return "invalid"
		elseif r == "ok" then
			profile.failedPeriods = 0
			self:_setState(profile, "ok")
			if release then
				profile.released = true
				if self.profiles[profile.userId] == profile then
					self.profiles[profile.userId] = nil
				end
			end
			return "ok"
		end
		profile.lastError = err
		local waits = CFG.retries
		if not release and tries > #waits then
			if job.kind == "autosave" then
				profile.failedPeriods += 1
			end
			self:_setState(profile, if profile.failedPeriods >= CFG.failingPeriods then "failing" else "retrying")
			return "failed"
		end
		if release and self.closed then
			return "failed"
		end
		-- L1: 104 (cannot store) and 105 (too large) never work on a retry. After the ladder the
		-- release gives the lock back over the last good save, so the player can rejoin.
		local fixed = string.match(tostring(err), "^10[45]") ~= nil
		if release and fixed and tries >= #waits then
			local r2 = self:_write(profile, true, true)
			if r2 == "ok" or r2 == "lost" then
				warn(`[save] {profile.key} release could not store this session ({err}); the lock is given back over the last good save`)
				profile.released = true
				self:_setState(profile, "failing")
				if self.profiles[profile.userId] == profile then
					self.profiles[profile.userId] = nil
				end
				return if r2 == "ok" then "ok" else "lost"
			end
		end
		self:_setState(profile, if profile.failedPeriods >= CFG.failingPeriods then "failing" else "retrying")
		local w = jitter(waits[math.min(tries, #waits)])
		table.insert(profile.waits, w)
		self.clock.sleep(w)
	end
end

function Save:_count(): number
	local n = 0
	for _ in self.profiles do
		n += 1
	end
	return n
end

function Save:_autosaveLoop(profile)
	task.spawn(function()
		self.clock.sleep(CFG.autosave + math.random() * CFG.stagger)
		while not profile.released and not profile.lost and not profile.releaseQueued and not self.closing do
			self:enqueue(profile, "autosave")
			self.clock.sleep(CFG.autosave)
		end
	end)
end

-- Saves now and waits for the write. kind "checkpoint" by default (6.4: after match rewards).
function Save:saveNow(profile, kind: string?): string
	return self:wait(self:enqueue(profile, kind or "checkpoint"))
end

-- Last save with lock = nil (6.3). Waits for it.
function Save:release(profile): string
	return self:wait(self:enqueue(profile, "release"))
end

function Save:_lost(profile)
	if profile.lost then
		return
	end
	profile.lost = true
	if self.profiles[profile.userId] == profile then
		self.profiles[profile.userId] = nil
	end
	warn(`[save] {profile.key} session lost: another server holds it. This server stops writing.`)
	for _, fn in self.lostHandlers do
		task.spawn(fn, profile)
	end
	local e = profile.entry
	if e and e.Parent then
		e:SetAttribute("ProfileReady", false)
	end
	self:_kick(e, profile.userId, Strings["kick.lost"])
end

-- A release request from another server (6.3): let go only if our player is gone.
function Save:_onRelease(msg: any)
	if type(msg) ~= "table" or type(msg.userId) ~= "number" then
		return
	end
	local profile = self.profiles[msg.userId]
	if not profile or profile.lockId ~= msg.lockId then
		return
	end
	local e = profile.entry
	local present = e ~= nil and e.Parent ~= nil
	if not present then
		task.spawn(function()
			self:release(profile)
		end)
	end
end

-- BindToClose (6.4): release everything in parallel, wait at most shutdownWait.
-- H1: every profile goes through `_leave` (the beforeRelease hooks once, then the release), and
-- the wait lasts until each release write has landed, including releases PlayerRemoving queued
-- earlier and loads that finished after the scan (they release themselves, L9).
function Save:closeAll(): number
	self.closing = true
	for _, profile in table.clone(self.profiles) do
		task.spawn(function()
			self:_leave(profile, profile.entry)
		end)
	end
	local t0 = os.clock()
	local function pending(): number
		local n = 0
		for _, profile in self.profiles do
			if not profile.released and not profile.lost then
				n += 1
			end
		end
		return n
	end
	while pending() > 0 and os.clock() - t0 < CFG.shutdownWait do
		task.wait(0.1)
	end
	self.closed = true
	return pending()
end

---------------------------------------------------------------------------
-- What the client sees (6.7)

local ProfileSync = Remotes.event("ProfileSync")

-- Call after changing profile.data: attributes now, the view within CFG.syncEvery.
function Save:touch(profile)
	local e = profile.entry
	if e and e.Parent then
		local d = profile.data
		e:SetAttribute("ProfileReady", true)
		e:SetAttribute("SaveState", profile.saveState)
		e:SetAttribute("Koban", d.wallet.koban or 0)
		e:SetAttribute("ClanLevel", d.clan.level)
		e:SetAttribute("ClanXp", d.clan.xp)
		e:SetAttribute("ClanXpNeed", Progress.clanNeed(d.clan.level))
		e:SetAttribute("Oaths", d.clan.prestige or 0) -- crest rings on plates and results
	end
	profile.syncDirty = true
end

function Save:_syncLoop()
	task.spawn(function()
		while not self.closed do
			for _, profile in self.profiles do
				local e = profile.entry
				if profile.syncDirty and e and e:IsA("Player") and e.Parent then
					profile.syncDirty = false
					ProfileSync:FireClient(e, Schema.view(profile.data))
				end
			end
			task.wait(CFG.syncEvery)
		end
	end)
end

---------------------------------------------------------------------------
-- This server's players

Save.main = nil :: any
Save.beforeRelease = {} -- fn(profile, entry): run on leave before the release write (early-leave rewards)

-- The loaded profile of a player or bot on this server, or nil (not ready).
function Save.of(entry: Instance)
	return Save.main and Save.main.profiles[Save.userIdOf(entry)]
end

function Save.ready(entry: Instance): boolean
	return Save.of(entry) ~= nil
end

function Save:join(entry: Instance)
	local uid = Save.userIdOf(entry)
	entry:SetAttribute("ProfileReady", false)
	entry:SetAttribute("SaveState", "ok")
	local profile, why = self:load(uid, entry)
	if profile and entry.Parent == nil then
		self:release(profile) -- left while loading
		return nil, "left"
	end
	return profile, why
end

-- The one way a profile ends on this server (H1): the beforeRelease hooks run exactly once, before
-- the release is queued, whether PlayerRemoving or BindToClose gets here first. A second caller
-- waits on the same release write.
function Save:_leave(profile, entry: Instance?)
	if not profile.leaving then
		profile.leaving = true
		for _, fn in Save.beforeRelease do
			local ok, err = pcall(fn, profile, entry)
			if not ok then
				warn(`[save] beforeRelease: {err}`)
			end
		end
	end
	return self:release(profile)
end

function Save:leave(entry: Instance)
	local profile = self.profiles[Save.userIdOf(entry)]
	if not profile then
		return "none"
	end
	return self:_leave(profile, entry)
end

function Save.start()
	if Save.main then
		return Save.main
	end
	local main = Save.new()
	Save.main = main
	main:_syncLoop()
	Players.PlayerAdded:Connect(function(p)
		main:join(p)
	end)
	for _, p in Players:GetPlayers() do
		task.spawn(main.join, main, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		main:leave(p)
	end)
	game:BindToClose(function()
		main:closeAll()
	end)
	return main
end

return Save
