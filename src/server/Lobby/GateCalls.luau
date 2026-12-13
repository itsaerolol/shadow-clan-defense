-- GateCallGet, GateCall and GateChoose (gate-system-spec 7.2, 9). As Lobby/Recruit: the server
-- owns the scroll clock, every roll and both counters, and a call is applied in one frame with no
-- yield, fully or not at all. A player the platform restricts from paid random items (or whose
-- lookup has not answered) can never roll here: they buy a named gate at a fixed price (9.5).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Core = script.Parent.Parent.Core
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Services = require(Core.Services)
local Policy = require(Core.Policy)
local Telemetry = require(Core.Telemetry)
local Schema = require(Core.Profile.Schema)
local Template = require(Core.Profile.Template)
local Config = require(ReplicatedStorage.Shared.Config)
local GateDraft = require(ReplicatedStorage.Shared.GateDraft)
local GateProgress = require(ReplicatedStorage.Shared.GateProgress)
local GateRoster = require(ReplicatedStorage.Shared.GateRoster)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Recruit = require(ReplicatedStorage.Shared.Recruit)
local Party = require(script.Parent.Party)

local GateCalls = {}

GateCalls.rng = Random.new()
GateCalls.FLOOR = Config.RECRUIT.floor

local inFlight: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local lastCall: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
local LOCKED = { Departing = true, Traveling = true }
local RESTRICTED_TEXT = "Calls are not open for your account"

-- Fails closed: true until a real answer says otherwise.
local function restricted(e: Instance): boolean
	return Policy.paidRandomRestricted(e :: any)
end

local function pityOf(d: any): { oath: number, legend: number }
	local p = d.gates.pity
	return { oath = p.oath or 0, legend = p.legend or 0 }
end

-- The GateCallGet data for a profile.
function GateCalls.state(d: any, closed: boolean, now: number?): any
	local t = now or Services.Clock.now()
	local scrollId, element, endsAt = Recruit.scrollAt(t)
	local pity = pityOf(d)
	local nextTable = GateDraft.tableFor(pity, d.flags)
	local odds = {}
	for _, o in GateDraft.oddsList(nextTable, scrollId) do
		table.insert(odds, { gateId = o.gateId, bp = o.bp })
	end
	return {
		scrollId = scrollId,
		element = element,
		endsAt = endsAt,
		now = t,
		featured = GateDraft.featured(scrollId),
		price = { call1 = GateDraft.PRICE[1], call5 = GateDraft.PRICE[5] },
		pity = pity,
		oathSize = GateDraft.OATH_SIZE,
		legendSize = GateDraft.LEGEND_SIZE,
		next = nextTable,
		odds = odds,
		koban = d.wallet.koban or 0,
		restricted = closed,
		fixed = table.clone(Config.GATES.choose),
	}
end

local function sceneOk(e: Instance): boolean
	local s = e:GetAttribute("Scene")
	return s == nil or s == "Lobby"
end

-- The profile a gate may be written to, or a refusal code.
local function writable(e: Instance): (any, string?, string?)
	if not sceneOk(e) then
		return nil, "BAD_STATE", "scene"
	end
	local party = Party.of(e)
	if party and LOCKED[party.state] then
		return nil, "BAD_STATE", `party {party.state}`
	end
	local prof = Save.of(e)
	if not prof then
		return nil, "NO_PROFILE"
	end
	if prof.releaseQueued or prof.lost or Save.main.closing then
		return nil, "BAD_STATE", "profile releasing"
	end
	return prof
end

-- Runs `change(d)` with everything it may touch put back on a throw or a validator refusal.
local function commit(e: Instance, prof: any, change: (any) -> ()): (boolean, string?)
	local d = prof.data
	local snap = {
		wallet = Schema.copy(d.wallet),
		lifetime = Schema.copy(d.lifetime),
		gates = Schema.copy(d.gates),
		flags = Schema.copy(d.flags),
		stats = Schema.copy(d.progress.stats),
	}
	local okRun, err = pcall(change, d)
	local ok, bad = false, tostring(err)
	if okRun then
		ok, bad = Schema.validate(d)
	end
	if not ok then
		d.wallet, d.lifetime, d.gates, d.flags, d.progress.stats = snap.wallet, snap.lifetime, snap.gates, snap.flags, snap.stats
		warn(`[gates] user {Guard.roster.userId(e)} write rolled back: {bad}`)
		return false, bad
	end
	Save.main:touch(prof)
	Save.main:enqueue(prof, "checkpoint")
	return true
end

-- One gate into the profile with its log row. A koban result is paid here.
local function give(d: any, gateId: string, src: string, now: number): any
	local row = GateRoster.get(gateId)
	local g = GateProgress.grant(d.gates, gateId, src, now)
	if g.refund > 0 then
		d.wallet.koban = (d.wallet.koban or 0) + g.refund
		d.lifetime.koban = (d.lifetime.koban or 0) + g.refund
	end
	local x = d.gates.owned[g.uid]
	table.insert(d.gates.log, { t = math.floor(now), id = gateId, r = row.rarity, k = g.kind })
	while #d.gates.log > Template.CAPS.gateLog do
		table.remove(d.gates.log, 1)
	end
	return {
		uid = g.uid, gateId = gateId, rarity = row.rarity, kind = g.kind, koban = g.refund,
		stars = x.stars, copies = x.copies, need = Rarity.need(row.rarity, x.stars) or 0,
	}
end

function GateCalls.get(e: Instance)
	if not sceneOk(e) then
		return false, "BAD_STATE", "scene"
	end
	local closed = restricted(e) -- may yield on the first lookup, so before the profile is read
	local prof = Save.of(e)
	if not prof then
		return false, "NO_PROFILE"
	end
	return true, nil, nil, nil, GateCalls.state(prof.data, closed)
end

function GateCalls.call(e: Instance, scrollId: string, count: number)
	if count ~= 1 and count ~= 5 then
		return false, "BAD_ARGS", `count {count}`
	end
	if not Recruit.ELEMENT[scrollId] then
		return false, "BAD_SCROLL", `scroll {string.sub(scrollId, 1, 24)}`
	end
	-- 9.5: asked on every call, before anything else. Nothing is rolled or charged.
	if restricted(e) then
		Telemetry.custom(e, "gate_call_refused_restricted", 1)
		return false, "RESTRICTED", "policy", RESTRICTED_TEXT
	end
	local t = os.clock()
	if inFlight[e] or (lastCall[e] and t - lastCall[e] < GateCalls.FLOOR) then
		return false, "BUSY"
	end
	local prof, code, detail = writable(e)
	if not prof then
		return false, code, detail
	end
	local open = Recruit.scrollAt(Services.Clock.now())
	if scrollId ~= open then
		return false, "STALE_SCROLL", `{scrollId}, open {open}`
	end
	local price = GateDraft.PRICE[count]
	if (prof.data.wallet.koban or 0) < price then
		return false, "NO_KOBAN", `{prof.data.wallet.koban} of {price}`, `Need {price} koban. Win missions to earn more.`
	end
	inFlight[e] = true
	lastCall[e] = t
	local results = {}
	local ok, bad = commit(e, prof, function(d)
		local pity = pityOf(d)
		local now = Services.Clock.now()
		d.wallet.koban -= price
		for _ = 1, count do
			local tableId = GateDraft.tableFor(pity, d.flags)
			local id, rarity = GateDraft.roll(GateCalls.rng, tableId, scrollId)
			GateDraft.advance(pity, rarity)
			d.flags.firstGateCall = true
			local r = give(d, id, "call", now)
			r.table = tableId
			table.insert(results, r)
		end
		d.gates.pity = { oath = pity.oath, legend = pity.legend }
		d.gates.pulls = (d.gates.pulls or 0) + count
		d.progress.stats.gateCalls = (d.progress.stats.gateCalls or 0) + count
	end)
	inFlight[e] = nil
	if not ok then
		return false, "ERROR", bad
	end
	return true, nil, nil, nil, { results = results, spent = price, wallet = prof.data.wallet.koban, state = GateCalls.state(prof.data, false) }
end

-- CHOOSE: a named gate at a fixed price, only for a restricted player. No chance is involved.
function GateCalls.choose(e: Instance, gateId: string)
	local row = GateRoster.get(gateId)
	if not row or row.element == "None" then
		return false, "BAD_ARGS", "gate id"
	end
	if not restricted(e) then
		return false, "NOT_RESTRICTED", "policy", "Use CALL for gates"
	end
	local prof, code, detail = writable(e)
	if not prof then
		return false, code, detail
	end
	local price = Config.GATES.choose[row.rarity]
	if (prof.data.wallet.koban or 0) < price then
		return false, "NO_KOBAN", `{prof.data.wallet.koban} of {price}`, `Need {price} koban. Win missions to earn more.`
	end
	local result
	local ok, bad = commit(e, prof, function(d)
		d.wallet.koban -= price
		result = give(d, gateId, "choose", Services.Clock.now())
	end)
	if not ok then
		return false, "ERROR", bad
	end
	return true, nil, nil, nil, { results = { result }, spent = price, wallet = prof.data.wallet.koban }
end

GateCalls.getHandler = Guard.wrap("GateCallGet", { args = {}, member = false, profile = true }, GateCalls.get)
GateCalls.callHandler = Guard.wrap("GateCall", { args = { "string", "number" }, member = false, profile = true }, GateCalls.call)
GateCalls.chooseHandler = Guard.wrap("GateChoose", { args = { "string" }, member = false, profile = true }, GateCalls.choose)

return GateCalls
