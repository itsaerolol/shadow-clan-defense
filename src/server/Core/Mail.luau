-- Things that wait for a player (m7-spec 9.3, 9.5): the mail store read on profile load, the
-- invite welcome, the inviter's reward and welcome back. Everything lands in `inbox`; the data
-- steps are plain functions of a profile table so checks can run them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Referral = require(ReplicatedStorage.Shared.Referral)
local Core = script.Parent
local Services = require(Core.Services)
local Save = require(Core.Save)
local Rewards = require(Core.Rewards)
local Template = require(Core.Profile.Template)

local Mail = {}
Mail.crashBeforeRemove = false -- test only (SO4): stop between the inbox save and the mail removal

local DAY = 86400

-- Records who invited a brand new member and keeps their welcome. join: the join data. Join data
-- comes from the client and can be forged, so what it earns is small and capped.
function Mail.welcome(data: any, join: any, userId: number, now: number): boolean
	local by = type(join) == "table" and join.ReferredByPlayerId
	if (data.meta.sessions or 0) ~= 1 or (data.social.referredBy or 0) ~= 0 then
		return false
	end
	if type(by) ~= "number" or by ~= math.floor(by) or by <= 0 or by > 2 ^ 53 or by == userId then
		return false
	end
	data.social.referredBy = by
	Rewards.keep(data, "welcome", "welcome", Referral.WELCOME, now)
	return true
end

-- A gift after a week or more away, once per absence. meta.prevSeen is the last visit before this one.
function Mail.back(data: any, now: number): boolean
	local seen = data.meta.prevSeen or 0
	if seen <= 0 or now - seen < Referral.AWAY_DAYS * DAY then
		return false
	end
	return Rewards.keep(data, `back_{math.floor(seen / DAY)}`, "welcome_back", Referral.BACK, now)
end

-- Moves mail items into the inbox, once each. Returns the ids to take out of the store.
function Mail.take(data: any, items: { any }, now: number): { [string]: boolean }
	local done: { [string]: boolean } = {}
	local seen = data.ledger.mail
	for _, item in items do
		if type(item) ~= "table" or type(item.id) ~= "string" then
			continue
		end
		done[item.id] = true
		if table.find(seen, item.id) then
			continue
		end
		local paid = data.social.referrals or 0
		local referral = item.kind == "referral"
		if not (referral and paid >= Referral.REFERRAL_CAP) then
			if referral then
				data.social.referrals = paid + 1
			end
			Rewards.keep(data, `mail_{string.sub(item.id, 1, 30)}`, if type(item.kind) == "string" then item.kind else "mail",
				if type(item.payload) == "table" then item.payload else {}, if type(item.t) == "number" then item.t else now)
		end
		table.insert(seen, item.id)
		while #seen > Template.CAPS.mail do
			table.remove(seen, 1)
		end
	end
	return done
end

-- Puts an item in a player's mail box. Yields. Returns whether it was stored.
function Mail.send(userId: number, id: string, kind: string, payload: any): boolean
	local ok, err = pcall(Services.Mail.add, Services.Mail, userId, { id = id, kind = kind, payload = payload, t = math.floor(Services.Clock.now()) })
	if not ok then
		warn(`[mail] send to {userId}: {err}`)
	end
	return ok
end

local function live(prof: any): boolean
	return not (prof.released or prof.lost)
end

-- Reads the box, keeps what is new, saves, and only then removes it from the store: a crash
-- between the two repeats the read, and the ids in ledger.mail make that harmless. Yields.
function Mail.read(prof: any)
	local ok, items = pcall(Services.Mail.read, Services.Mail, prof.userId)
	if not ok then
		warn(`[mail] read {prof.userId}: {items}`)
		return
	end
	-- The read yielded: once a release write is on its way it no longer carries our changes, so
	-- the items stay in the box for the next load.
	if #items == 0 or not live(prof) or (prof.releaseJob and prof.releaseJob.started) then
		return
	end
	local done = Mail.take(prof.data, items, Services.Clock.now())
	Save.main:touch(prof)
	if Save.main:saveNow(prof, "checkpoint") ~= "ok" or Mail.crashBeforeRemove then
		return
	end
	local removed, err = pcall(Services.Mail.remove, Services.Mail, prof.userId, done)
	if not removed then
		warn(`[mail] remove {prof.userId}: {err}`)
	end
end

local loaded: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- Once per profile session. Yields.
function Mail.arrived(e: Instance)
	local prof = Save.of(e)
	if not prof or loaded[prof] then
		return
	end
	loaded[prof] = true
	local data, now = prof.data, Services.Clock.now()
	local changed = false
	if e:IsA("Player") and (data.meta.sessions or 0) == 1 then
		changed = Mail.welcome(data, Services.JoinData.get(e), prof.userId, now)
	end
	changed = Mail.back(data, now) or changed
	if changed then
		Save.main:touch(prof)
		Save.main:enqueue(prof, "checkpoint")
	end
	Mail.read(prof)
end

local started = false
function Mail.start()
	if started then
		return
	end
	started = true
	local function follow(p: Player)
		local function ready()
			if p:GetAttribute("ProfileReady") then
				task.spawn(Mail.arrived, p)
			end
		end
		p:GetAttributeChangedSignal("ProfileReady"):Connect(ready)
		ready()
	end
	Players.PlayerAdded:Connect(follow)
	for _, p in Players:GetPlayers() do
		follow(p)
	end
end

return Mail
