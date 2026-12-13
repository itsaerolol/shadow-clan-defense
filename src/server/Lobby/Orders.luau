-- The Daily Gift, claims, the reroll and the inbox (m7-spec 7.2, 7.7, 13). The client sends ids
-- only. Lobby only. Remotes, each answering ok, code, text, data:
--   OrdersGet()              data = state()
--   GiftClaim()              data = { got, state }; on NOT_YET data = { endsAt }
--   OrderClaim(kind, id)     kind daily | weekly | story | daily_bonus | weekly_bonus (id "" for a bonus)
--   OrderClaimAll()          got is one merged bundle, possibly empty
--   OrderReroll(id)
--   InboxClaim(id)
-- got is a bundle as Core/Rewards.give returns it: { koban, clanXp, stipend, mats, boosts, looks, rerolls }.
-- An action is a plain function on a profile table: it checks everything before it writes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Core = script.Parent.Parent.Core
local Guard = require(Core.Guard)
local Save = require(Core.Save)
local Schema = require(Core.Profile.Schema)
local Quests = require(Core.Quests)
local Rewards = require(Core.Rewards)
local Oath = require(ReplicatedStorage.Shared.Oath)
local Data = require(ReplicatedStorage.Shared.Orders)
local Party = require(script.Parent.Party)

local OrdersServer = {}
-- Studio checks: the next validator run fails, so the rollback can be seen.
OrdersServer.failValidate = false

local LISTS = {
	daily = { unlock = "orders_daily", bonus = Data.DAILY_BONUS },
	weekly = { unlock = "orders_weekly", bonus = Data.WEEKLY_BONUS },
}
local LOCKED = { Departing = true, Traveling = true }

-- Today's lists and the Clan Path rows the profile already earns. Returns whether it changed.
local function prepare(d: any, userId: number, now: number): boolean
	local rolled = Quests.roll(d, userId, now)
	return Quests.story(d) or rolled
end

local function rowIn(l: any, id: string): (any, number?)
	for i, row in l.list do
		if row.id == id then
			return row, i
		end
	end
	return nil, nil
end

local function allClaimed(l: any): boolean
	for _, row in l.list do
		if not row.claimed then
			return false
		end
	end
	return #l.list > 0
end

local function today(now: number, reward: any): any
	return Data.resolve(reward, Quests.element(Data.day(now)))
end

-- Open Hand (7.2): more koban on every koban stamp.
function OrdersServer.giftFactor(d: any): number
	return 1 + Oath.openHand(d.upgrades)
end

function OrdersServer.freeRerolls(d: any): number
	local n = if Quests.unlocked(d, "reroll") then Data.REROLLS else 0
	return n + (if d.shop.passes.patron then 1 else 0)
end

-- Free ones left today plus bought ones (A362).
function OrdersServer.rerollsLeft(d: any): number
	return math.max(0, OrdersServer.freeRerolls(d) - d.quests.daily.rerolls) + (d.flags.rerollBank or 0)
end

---------------------------------------------------------------------------
-- Actions: (data, userId, now, ...) -> true, got | false, code, detail, data

local Actions = {}
OrdersServer.actions = Actions

function Actions.gift(d: any, userId: number, now: number)
	prepare(d, userId, now)
	if not Quests.unlocked(d, "gift") then
		return false, "LOCKED", "gift"
	end
	local gift = d.quests.gift
	local day = Data.day(now)
	if gift.claimedDay >= day then
		local ends = Data.dayEnds(day)
		return false, "NOT_YET", `endsAt {ends}`, { endsAt = ends }
	end
	local stamp = gift.day + 1
	local reward = today(now, Data.GIFT[stamp])
	if reward.koban then
		reward.koban = math.floor(reward.koban * OrdersServer.giftFactor(d) + 0.5)
	end
	local got = Rewards.give(d, reward, "gift")
	-- The strip only moves forward; a missed day costs the streak number and nothing else.
	gift.streak = if day - gift.claimedDay == 1 then gift.streak + 1 else 1
	gift.day = stamp % #Data.GIFT
	gift.claimedDay = day
	Quests.bumpData(d, userId, "gift_claim", 1, nil, now)
	return true, got
end

function Actions.claim(d: any, userId: number, now: number, kind: string, id: string)
	prepare(d, userId, now)
	if kind == "story" then
		if not Quests.unlocked(d, "orders_daily") then
			return false, "LOCKED", "path"
		end
		local def = Data.byId[id]
		if not def or string.sub(id, 1, 2) ~= "p_" then
			return false, "NO_ORDER", `path {id}`
		end
		local row = d.quests.story[id]
		if row and row.claimed then
			return false, "CLAIMED", id
		end
		if not row or row.n < def.need then
			return false, "NOT_DONE", id
		end
		row.claimed = true
		return true, Rewards.give(d, today(now, def.reward), "path")
	end
	local bonusOf = string.match(kind, "^(%a+)_bonus$")
	local key = bonusOf or kind
	local info = LISTS[key]
	if not info then
		return false, "BAD_ARGS", `kind {kind}`
	end
	if not Quests.unlocked(d, info.unlock) then
		return false, "LOCKED", key
	end
	local l = d.quests[key]
	if bonusOf then
		if l.bonus then
			return false, "CLAIMED", kind
		end
		if not allClaimed(l) then
			return false, "NOT_DONE", kind
		end
		l.bonus = true
		return true, Rewards.give(d, today(now, info.bonus), "order")
	end
	local row = rowIn(l, id)
	local def = row and Data.byId[id]
	if not def then
		return false, "NO_ORDER", `{key} {id}`
	end
	if row.claimed then
		return false, "CLAIMED", id
	end
	if not row.done then
		return false, "NOT_DONE", id
	end
	row.claimed = true
	local got = Rewards.give(d, today(now, def.reward), "order")
	if key == "daily" then
		Quests.bumpData(d, userId, "order_claim", 1, nil, now)
	end
	return true, got
end

local function merge(total: any, got: any)
	for k, v in got do
		if type(v) == "number" then
			total[k] = (total[k] or 0) + v
		elseif k == "looks" then
			total.looks = total.looks or {}
			table.move(v, 1, #v, #total.looks + 1, total.looks)
		else
			total[k] = total[k] or {}
			for id, n in v do
				total[k][id] = (total[k][id] or 0) + n
			end
		end
	end
end

-- Everything claimable at once. Daily first: its claims can finish the weekly claim Order.
function Actions.claimAll(d: any, userId: number, now: number)
	prepare(d, userId, now)
	local total = {}
	local function try(kind: string, id: string)
		local ok, got = Actions.claim(d, userId, now, kind, id)
		if ok then
			merge(total, got)
		end
	end
	for _, key in { "daily", "weekly" } do
		for _, row in d.quests[key].list do
			if row.done and not row.claimed then
				try(key, row.id)
			end
		end
	end
	for _, def in Data.PATH do
		try("story", def.id)
	end
	try("daily_bonus", "")
	try("weekly_bonus", "")
	return true, total
end

function Actions.reroll(d: any, userId: number, now: number, id: string)
	prepare(d, userId, now)
	if not Quests.unlocked(d, "orders_daily") then
		return false, "LOCKED", "daily"
	end
	local l = d.quests.daily
	local row, i = rowIn(l, id)
	if not row then
		return false, "NO_ORDER", `daily {id}`
	end
	if row.done then
		return false, "DONE", id
	end
	if OrdersServer.rerollsLeft(d) <= 0 then
		return false, "NO_REROLL", id
	end
	local ids = {}
	for _, other in l.list do
		table.insert(ids, other.id)
	end
	local new = Data.reroll(userId, l.day, Quests.context(d, l.day), ids, id, l.rerolls + 1)
	if not new then
		return false, "NO_REROLL", `nothing else for {id}`
	end
	if l.rerolls >= OrdersServer.freeRerolls(d) then
		d.flags.rerollBank -= 1
	end
	l.rerolls += 1
	l.list[i :: number] = { id = new, n = 0, done = false, claimed = false }
	return true, {}
end

function Actions.inbox(d: any, userId: number, now: number, id: string)
	prepare(d, userId, now)
	local got = Rewards.claim(d, id)
	if not got then
		return false, "NO_ITEM", id
	end
	return true, got
end

---------------------------------------------------------------------------
-- What the panels draw

local function listState(d: any, key: string): any
	local l = d.quests[key]
	local rows = {}
	for _, row in l.list do
		local def = Data.byId[row.id]
		if def then
			table.insert(rows, { id = row.id, n = row.n, need = def.need, done = row.done, claimed = row.claimed })
		end
	end
	local open = Quests.unlocked(d, LISTS[key].unlock)
	return { unlocked = open, list = rows, bonusReady = open and not l.bonus and allClaimed(l), bonusClaimed = l.bonus }
end

-- Texts and rewards are not sent: the client reads Shared/Orders by id.
function OrdersServer.state(d: any, _userId: number, now: number): any
	local day = Data.day(now)
	local daily = listState(d, "daily")
	daily.rerolls = OrdersServer.rerollsLeft(d)
	local path = {}
	for _, def in Data.PATH do
		local row = d.quests.story[def.id]
		local n = if row then row.n else 0
		table.insert(path, { id = def.id, n = n, need = def.need, done = n >= def.need, claimed = row ~= nil and row.claimed })
	end
	local gift = d.quests.gift
	local inbox = {}
	for _, item in d.inbox do
		table.insert(inbox, { id = item.id, kind = item.kind, bundle = Schema.copy(item.payload) })
	end
	return {
		now = now,
		dayEnds = Data.dayEnds(day),
		weekEnds = Data.weekEnds(Data.week(day)),
		element = Quests.element(day), -- of today's horns and the d_element Order
		daily = daily,
		weekly = listState(d, "weekly"),
		path = path,
		pathUnlocked = Quests.unlocked(d, "orders_daily"),
		-- stamps: claimed in this strip, 0 to 6. claimed: today's is taken.
		gift = { unlocked = Quests.unlocked(d, "gift"), stamps = gift.day, streak = gift.streak, claimed = gift.claimedDay >= day, endsAt = Data.dayEnds(day), factor = OrdersServer.giftFactor(d) },
		inbox = inbox,
	}
end

---------------------------------------------------------------------------
-- Handlers

local function profileFor(e: Instance): (any, string?, string?)
	local scene = e:GetAttribute("Scene")
	if scene ~= nil and scene ~= "Lobby" then
		return nil, "BAD_STATE", `scene {scene}`
	end
	local party = Party.of(e)
	if party and LOCKED[party.state] then
		return nil, "BAD_STATE", `party {party.state}`
	end
	local prof = Save.of(e)
	if not prof then
		return nil, "NO_PROFILE", nil
	end
	-- A profile on its way out would not save the change.
	if prof.releaseQueued or prof.lost or Save.main.closing then
		return nil, "BAD_STATE", "profile releasing"
	end
	return prof, nil, nil
end

local KEPT = { "wallet", "lifetime", "clan", "items", "shop", "flags", "quests", "inbox" }

-- One frame, no yield: fully or not at all (13.3).
local function run(e: Instance, action, ...)
	local prof, code, detail = profileFor(e)
	if not prof then
		return false, code, detail
	end
	local d, now = prof.data, Quests.now()
	if prepare(d, prof.userId, now) then -- before the snapshot: a refusal keeps the new day
		Save.main:touch(prof)
	end
	local snap = {}
	for _, key in KEPT do
		snap[key] = Schema.copy(d[key])
	end
	local okRun, ok, a, b, c = pcall(action, d, prof.userId, now, ...)
	if okRun and not ok then
		return false, a, b, nil, c
	end
	local good, bad = false, nil
	if okRun then
		good, bad = Schema.validate(d)
		if OrdersServer.failValidate then
			OrdersServer.failValidate = false
			good, bad = false, "forced by a check"
		end
	else
		bad = tostring(ok)
	end
	if not good then
		for _, key in KEPT do
			d[key] = snap[key]
		end
		warn(`[orders] user {Guard.roster.userId(e)} change rolled back, nothing was claimed: {bad}`)
		return false, "ERROR", tostring(bad)
	end
	Save.main:touch(prof)
	Save.main:enqueue(prof, "checkpoint")
	return true, nil, nil, nil, { got = a, state = OrdersServer.state(d, prof.userId, now) }
end

function OrdersServer.get(e: Instance)
	local prof, code, detail = profileFor(e)
	if not prof then
		return false, code, detail
	end
	local now = Quests.now()
	prepare(prof.data, prof.userId, now)
	Save.main:touch(prof) -- the panel draws from ProfileSync, so every get sends one
	return true, nil, nil, nil, OrdersServer.state(prof.data, prof.userId, now)
end

local function wrap(name: string, args: { string }, fn)
	return Guard.wrap(name, { args = args, member = false, profile = true }, fn)
end

OrdersServer.handlers = {
	OrdersGet = wrap("OrdersGet", {}, OrdersServer.get),
	GiftClaim = wrap("GiftClaim", {}, function(e)
		return run(e, Actions.gift)
	end),
	OrderClaim = wrap("OrderClaim", { "string16", "string24" }, function(e, kind, id)
		return run(e, Actions.claim, kind, id)
	end),
	OrderClaimAll = wrap("OrderClaimAll", {}, function(e)
		return run(e, Actions.claimAll)
	end),
	OrderReroll = wrap("OrderReroll", { "string24" }, function(e, id)
		return run(e, Actions.reroll, id)
	end),
	InboxClaim = wrap("InboxClaim", { "string40" }, function(e, id)
		return run(e, Actions.inbox, id)
	end),
}

-- On load: roll, so ProfileSync carries today's lists (7.1).
function OrdersServer.start()
	local function watch(p: Player)
		p:GetAttributeChangedSignal("ProfileReady"):Connect(function()
			if p:GetAttribute("ProfileReady") then
				Quests.refresh(p)
			end
		end)
		if p:GetAttribute("ProfileReady") then
			Quests.refresh(p)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
end

return OrdersServer
