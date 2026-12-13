-- RecruitGet, RecruitCall and RecruitChoose (m5-spec 6, 11.1, 11.2). The server owns the scroll
-- clock, every roll and both guarantee counters. A call is accepted only for the scroll the player
-- was shown (STALE_SCROLL) and is applied in one frame with no yield: fully or not at all.
-- A player restricted from paid random items (or whose lookup has not answered) never rolls here,
-- with earned koban either (MON-4): they choose a named ninja at a fixed price.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Core = script.Parent.Parent.Core
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Services = require(Core.Services)
local Collection = require(Core.Collection)
local Quests = require(Core.Quests)
local Policy = require(Core.Policy)
local Passes = require(Core.Market.Passes)
local Schema = require(Core.Profile.Schema)
local Template = require(Core.Profile.Template)
local Recruit = require(ReplicatedStorage.Shared.Recruit)
local Config = require(ReplicatedStorage.Shared.Config)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Units = require(ReplicatedStorage.Shared.Units)
local Party = require(script.Parent.Party)

local RecruitServer = {}

-- One generator per server, seeded by the engine. Never touched by anything a client sends.
RecruitServer.rng = Random.new()
-- Studio hooks (13.1 recruit force): queued unit ids or rarity names; each call takes the first.
RecruitServer.forced = {} :: { string }
RecruitServer.FLOOR = Config.RECRUIT.floor -- seconds between calls per player (11.2 Rate)

local inFlight: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local lastCall: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
local LOCKED = { Departing = true, Traveling = true }

local function pityOf(d: any): { oath: number, legend: number }
	local p = d.recruit.pity
	return { oath = p.oath or 0, legend = p.legend or 0 }
end

-- Fails closed: true until a real answer says otherwise. The first lookup yields.
local function restricted(e: Instance): boolean
	return Policy.paidRandomRestricted(e :: any)
end

-- The Luck pass changes this player's odds: never for one whose paid random items are
-- restricted. Yields (the policy lookup, then Roblox's answer on the pass).
local function luckyFor(e: Instance): boolean
	if restricted(e) then
		return false
	end
	return (Passes.check(e, "luck"))
end

-- The RecruitGet data for a profile at a time. lucky: the odds are the Luck pass's.
-- closed: no calls for this player, they choose at the `fixed` prices.
function RecruitServer.state(d: any, now: number?, lucky: boolean?, closed: boolean?): any
	local t = now or Services.Clock.now()
	local scrollId, element, endsAt = Recruit.scrollAt(t)
	local pity = pityOf(d)
	local nextTable = Recruit.tableFor(pity, d.flags)
	local odds = {}
	for _, o in Recruit.oddsList(nextTable, scrollId, lucky) do
		table.insert(odds, { unitId = o.unitId, bp = o.bp })
	end
	return {
		scrollId = scrollId,
		element = element,
		endsAt = endsAt,
		now = t,
		featured = Recruit.featured(scrollId),
		price = { call1 = Recruit.PRICE[1], call5 = Recruit.PRICE[5] },
		pity = pity,
		oathSize = Recruit.OATH_SIZE,
		legendSize = Recruit.LEGEND_SIZE,
		next = nextTable,
		odds = odds,
		lucky = lucky == true,
		koban = d.wallet.koban or 0,
		restricted = closed == true,
		fixed = table.clone(Config.RECRUIT.choose),
	}
end

local function sceneOk(e: Instance): boolean
	local s = e:GetAttribute("Scene")
	return s == nil or s == "Lobby"
end

local function rarityOf(name: string): string?
	for _, r in Rarity.ORDER do
		if string.lower(r) == string.lower(name) then
			return r
		end
	end
	return nil
end

-- One result: a forced entry if queued (counters still move), else a roll on the table.
local function rollOne(tableId: string, scrollId: string, lucky: boolean): (string, string)
	local f = table.remove(RecruitServer.forced, 1)
	if f then
		local u = Units.get(f)
		if u then
			return u.id, u.rarity
		end
		local r = rarityOf(f)
		if r then
			return Recruit.pick(RecruitServer.rng, r, scrollId), r
		end
	end
	return Recruit.roll(RecruitServer.rng, tableId, scrollId, lucky)
end

-- Steps 2 to 7 of 11.2. Returns ok, code, detail, text, data. Never yields.
local function apply(e: Instance, prof: any, scrollId: string, count: number, lucky: boolean)
	local d = prof.data
	local price = Recruit.PRICE[count]
	-- 2: roll every result on a working copy of the counters
	local pity = pityOf(d)
	local flags = { firstCall = d.flags.firstCall }
	local rolls = {}
	for _ = 1, count do
		local tableId = Recruit.tableFor(pity, flags)
		local id, rarity = rollOne(tableId, scrollId, lucky)
		table.insert(rolls, { id = id, rarity = rarity, tableId = tableId })
		Recruit.advance(pity, rarity)
		flags.firstCall = true
	end
	-- snapshot of everything steps 3 to 5 touch
	local snap = {
		wallet = Schema.copy(d.wallet),
		lifetime = Schema.copy(d.lifetime),
		units = Schema.copy(d.units),
		recruit = Schema.copy(d.recruit),
		flags = Schema.copy(d.flags),
		stats = Schema.copy(d.progress.stats),
	}
	local function restore()
		d.wallet, d.lifetime, d.units, d.recruit, d.flags = snap.wallet, snap.lifetime, snap.units, snap.recruit, snap.flags
		d.progress.stats = snap.stats
	end
	-- Steps 3 to 6 run under pcall: a throw anywhere puts everything back (review L1).
	local now = Services.Clock.now()
	local results = {}
	local okRun, err = pcall(function()
		-- 3: price
		d.wallet.koban -= price
		-- 4: results
		now = Services.Clock.now()
		for _, r in rolls do
			if RecruitServer.failGrant then
				error("forced grant failure (test)")
			end
			local g = Collection.grant(d, r.id, now)
			table.insert(results, { unitId = g.unitId, rarity = g.rarity, kind = g.kind, stars = g.stars, copies = g.copies, need = g.need, koban = g.koban, table = r.tableId })
			table.insert(d.recruit.log, { t = math.floor(now), id = g.unitId, r = g.rarity, k = g.kind })
		end
		-- 5: counters, log cap, flags, stats
		d.recruit.pity = { oath = pity.oath, legend = pity.legend }
		d.recruit.pulls = (d.recruit.pulls or 0) + count
		while #d.recruit.log > Template.CAPS.recruitLog do
			table.remove(d.recruit.log, 1)
		end
		d.flags.firstCall = true
		d.progress.stats.calls = (d.progress.stats.calls or 0) + count
	end)
	if not okRun then
		restore()
		warn(`[recruit] user {Guard.roster.userId(e)} call failed and was rolled back: {err}`)
		return false, "ERROR", tostring(err)
	end
	-- 6: validate; on failure put everything back, charge nothing
	local ok, bad = Schema.validate(d)
	if not ok or RecruitServer.failValidate then
		restore()
		warn(`[recruit] user {Guard.roster.userId(e)} call refused by the validator: {bad or "test"}`)
		return false, "ERROR", bad or "test"
	end
	-- 7: checkpoint and sync
	Save.main:touch(prof)
	Save.main:enqueue(prof, "checkpoint")
	return true, nil, nil, nil, { results = results, spent = price, wallet = d.wallet.koban, state = RecruitServer.state(d, now, lucky) }
end

function RecruitServer.get(e: Instance)
	if not sceneOk(e) then
		return false, "BAD_STATE", "scene"
	end
	local prof = Save.of(e)
	if not prof then
		return false, "NO_PROFILE"
	end
	local closed = restricted(e)
	local lucky = luckyFor(e)
	prof = Save.of(e) -- the policy and pass checks yield
	if not prof then
		return false, "NO_PROFILE"
	end
	return true, nil, nil, nil, RecruitServer.state(prof.data, nil, lucky, closed)
end

function RecruitServer.call(e: Instance, scrollId: string, count: number)
	if not sceneOk(e) then
		return false, "BAD_STATE", "scene"
	end
	if count ~= 1 and count ~= 5 then
		return false, "BAD_ARGS", `count {count}`
	end
	if not Recruit.ELEMENT[scrollId] then
		return false, "BAD_SCROLL", `scroll {string.sub(scrollId, 1, 24)}`
	end
	-- MON-4: asked on every call, before anything else, since a first policy lookup yields.
	-- Nothing is rolled or charged.
	if restricted(e) then
		return false, "POLICY", "restricted", Strings["gates.restricted"]
	end
	local lucky = luckyFor(e) -- yields, so before the checks below and the in-flight flag
	local t = os.clock()
	if inFlight[e] or (lastCall[e] and t - lastCall[e] < RecruitServer.FLOOR) then
		return false, "BUSY"
	end
	local party = Party.of(e)
	if party and LOCKED[party.state] then
		return false, "BAD_STATE", `party {party.state}`
	end
	local open = Recruit.scrollAt(Services.Clock.now())
	if scrollId ~= open then
		return false, "STALE_SCROLL", `{scrollId}, open {open}`
	end
	local prof = Save.of(e)
	if not prof then
		return false, "NO_PROFILE"
	end
	-- A profile on its way out would not save the call (review L2).
	if prof.releaseQueued or prof.lost or Save.main.closing then
		return false, "BAD_STATE", "profile releasing"
	end
	local price = Recruit.PRICE[count]
	if (prof.data.wallet.koban or 0) < price then
		return false, "NO_KOBAN", `{prof.data.wallet.koban} of {price}`, `Need {price} koban. Win missions to earn more.`
	end
	-- 1 and 8: the in-flight flag around the frame that applies the call
	inFlight[e] = true
	lastCall[e] = t
	local okCall, ok, a, b, c, data = pcall(apply, e, prof, scrollId, count, lucky)
	inFlight[e] = nil -- always cleared, even if apply threw before its own pcall
	if not okCall then
		warn(`[recruit] user {Guard.roster.userId(e)} call threw: {ok}`)
		return false, "ERROR", tostring(ok)
	end
	if ok then
		Quests.bump(e, "call", count)
	end
	if RecruitServer.replyDelay then -- Studio checks only: a slow link (R4); the call is done
		task.wait(RecruitServer.replyDelay)
	end
	return ok, a, b, c, data
end

-- CHOOSE: a named ninja at a fixed price, only for a restricted player. No chance is involved.
function RecruitServer.choose(e: Instance, unitId: string)
	if not sceneOk(e) then
		return false, "BAD_STATE", "scene"
	end
	local u = Units.get(unitId)
	if not u then
		return false, "BAD_ARGS", "unit id"
	end
	if not restricted(e) then -- yields the first time, so before everything below
		return false, "NOT_RESTRICTED", "policy", Strings["recruit.useCall"]
	end
	local t = os.clock()
	if inFlight[e] or (lastCall[e] and t - lastCall[e] < RecruitServer.FLOOR) then
		return false, "BUSY"
	end
	local party = Party.of(e)
	if party and LOCKED[party.state] then
		return false, "BAD_STATE", `party {party.state}`
	end
	local prof = Save.of(e)
	if not prof then
		return false, "NO_PROFILE"
	end
	if prof.releaseQueued or prof.lost or Save.main.closing then
		return false, "BAD_STATE", "profile releasing"
	end
	local d = prof.data
	local _, owned = Collection.find(d, unitId)
	if owned and (owned.stars or 0) >= Rarity.MAX_STARS then
		return false, "MAXED", unitId, Strings["recruit.maxed"]
	end
	local price = Config.RECRUIT.choose[u.rarity]
	if (d.wallet.koban or 0) < price then
		return false, "NO_KOBAN", `{d.wallet.koban} of {price}`, `Need {price} koban. Win missions to earn more.`
	end
	lastCall[e] = t
	local snap = {
		wallet = Schema.copy(d.wallet),
		lifetime = Schema.copy(d.lifetime),
		units = Schema.copy(d.units),
		recruit = Schema.copy(d.recruit),
		stats = Schema.copy(d.progress.stats),
	}
	local result
	local ok, bad = pcall(function()
		local now = Services.Clock.now()
		d.wallet.koban -= price
		local g = Collection.grant(d, unitId, now)
		result = { unitId = g.unitId, rarity = g.rarity, kind = g.kind, stars = g.stars, copies = g.copies, need = g.need, koban = g.koban }
		table.insert(d.recruit.log, { t = math.floor(now), id = g.unitId, r = g.rarity, k = g.kind })
		while #d.recruit.log > Template.CAPS.recruitLog do
			table.remove(d.recruit.log, 1)
		end
	end)
	if ok then
		ok, bad = Schema.validate(d)
	end
	if not ok then
		d.wallet, d.lifetime, d.units, d.recruit, d.progress.stats = snap.wallet, snap.lifetime, snap.units, snap.recruit, snap.stats
		warn(`[recruit] user {Guard.roster.userId(e)} choose rolled back: {bad}`)
		return false, "ERROR", tostring(bad)
	end
	Save.main:touch(prof)
	Save.main:enqueue(prof, "checkpoint")
	Quests.bump(e, "call", 1) -- the daily Order counts a chosen ninja too
	return true, nil, nil, nil, { results = { result }, spent = price, wallet = d.wallet.koban }
end

RecruitServer.getHandler = Guard.wrap("RecruitGet", { args = {}, member = false, profile = true }, RecruitServer.get)
RecruitServer.callHandler = Guard.wrap("RecruitCall", { args = { "string", "number" }, member = false, profile = true }, RecruitServer.call)
RecruitServer.chooseHandler = Guard.wrap("RecruitChoose", { args = { "string" }, member = false, profile = true }, RecruitServer.choose)

-- Studio: clears the per-player floor so checks can call back to back.
function RecruitServer.resetFloor(e: Instance)
	lastCall[e] = nil
	inFlight[e] = nil
end

return RecruitServer
