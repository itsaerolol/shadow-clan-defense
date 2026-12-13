--!strict
-- Load pipeline for profile data (m4-spec 6.6, 6.7): migrate, reconcile, validate, view.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Template = require(script.Parent.Template)
local Migrations = require(script.Parent.Migrations)
local Units = require(ReplicatedStorage.Shared.Units)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Oath = require(ReplicatedStorage.Shared.Oath)
local Boosts = require(ReplicatedStorage.Shared.Boosts)
local FORGE = require(ReplicatedStorage.Shared.Config).FORGE

local Clan = require(ReplicatedStorage.Shared.Clan)

local Schema = {}

local function deepCopy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = deepCopy(x)
	end
	return out
end
Schema.copy = deepCopy

-- Runs migrations from `from` up to the current version. Returns data, or nil and a reason.
function Schema.migrate(data: any, from: number): (any, string?)
	local v = from
	while v < Template.VERSION do
		local step = Migrations[v]
		if not step then
			return nil, `no migration from {v}`
		end
		local ok, out = pcall(step, data)
		if not ok then
			return nil, `migration {v} failed: {out}`
		end
		data = out
		v += 1
	end
	return data, nil
end

-- For every key in the template missing in data, copy the template value deeply. Never
-- overwrites, never removes unknown keys (R24). Arrays are not merged element by element.
-- Collections the player owns: filled once when missing, never topped up from the template
-- (a released starter unit must not come back).
local COLLECTIONS = { ["units.owned"] = true, ["units.seen"] = true, ["loadout.slots"] = true }

local function fill(data: any, t: any, path: string)
	for k, tv in t do
		local dv = data[k]
		local p = if path == "" then tostring(k) else `{path}.{k}`
		if dv == nil then
			data[k] = deepCopy(tv)
		elseif type(dv) == "table" and type(tv) == "table" and #tv == 0 and next(tv) ~= nil and not COLLECTIONS[p] then
			fill(dv, tv, p)
		end
	end
end

function Schema.reconcile(data: any, template: any?)
	fill(data, template or Template.new(), "")
	return data
end

local function isInt(n: any, min: number): boolean
	return type(n) == "number" and n == n and n == math.floor(n) and n >= min and n < 2 ^ 53
end

local function isMapOf(t: any, check: (any, any) -> boolean): boolean
	if type(t) ~= "table" then
		return false
	end
	for k, v in t do
		if type(k) ~= "string" or not check(k, v) then
			return false
		end
	end
	return true
end

-- Types and ranges of known fields (6.8). Unknown keys pass. Returns ok, reason.
function Schema.validate(d: any): (boolean, string?)
	if type(d) ~= "table" then
		return false, "data is not a table"
	end
	local function need(cond: boolean, why: string)
		if not cond then
			error(why, 0)
		end
	end
	local ok, why = pcall(function()
		need(type(d.meta) == "table", "meta")
		need(isMapOf(d.wallet, function(_, v)
			return isInt(v, 0)
		end), "wallet")
		need(isMapOf(d.lifetime, function(_, v)
			return isInt(v, 0)
		end), "lifetime")
		local c = d.clan
		need(type(c) == "table" and isInt(c.level, 1) and isInt(c.xp, 0) and isInt(c.totalXp, 0), "clan")
		need(isInt(c.prestige, 0) and isInt(c.marks, 0) and type(c.unlocks) == "table", "clan extras")
		local u = d.units
		need(type(u) == "table" and isInt(u.nextUid, 1) and isInt(u.cap, 0), "units")
		need(isMapOf(u.owned, function(_, x)
			return type(x) == "table" and type(x.id) == "string" and isInt(x.level, 1) and isInt(x.xp, 0)
		end), "units.owned")
		-- M5 (m5-spec 5): a known unit id, one instance per id, stars 0 to 5, copies below the
		-- next star's need (0 at 5 stars).
		local ids = {}
		for uid, x in u.owned do
			local def = Units.get(x.id)
			need(def ~= nil, `units.owned.{uid} names an unknown unit`)
			need(not ids[x.id], `units.owned holds {x.id} twice`)
			ids[x.id] = true
			local stars = x.stars or 0
			need(isInt(stars, 0) and stars <= Rarity.MAX_STARS, `units.owned.{uid}.stars`)
			local copies = x.copies or 0
			local cap = Rarity.need(def.rarity, stars) or 1
			need(isInt(copies, 0) and copies < cap, `units.owned.{uid}.copies`)
		end
		local slots = d.loadout and d.loadout.slots
		need(type(slots) == "table" and #slots == 5, "loadout.slots")
		local used = {}
		for i = 1, 5 do
			local uid = slots[i]
			need(type(uid) == "string", `loadout slot {i}`)
			need(uid == "" or u.owned[uid] ~= nil, `loadout slot {i} names a unit not owned`)
			need(uid == "" or not used[uid], `loadout slot {i} repeats a unit`) -- L8
			used[uid] = true
		end
		need(type(d.progress) == "table" and type(d.progress.maps) == "table" and type(d.progress.stats) == "table", "progress")
		need(type(d.settings) == "table" and type(d.flags) == "table", "settings/flags")
		need(type(d.ledger) == "table" and type(d.ledger.matches) == "table", "ledger")
		for _, id in d.ledger.matches do
			need(type(id) == "string", "ledger.matches entry")
		end
		local r = d.recruit
		need(type(r) == "table" and isInt(r.pulls or 0, 0) and type(r.pity) == "table", "recruit")
		need(isInt(r.pity.oath or 0, 0) and isInt(r.pity.legend or 0, 0), "recruit.pity")
		need(r.log == nil or (type(r.log) == "table" and #r.log <= Template.CAPS.recruitLog), "recruit.log")
		local inv = d.social and d.social.partyInvites
		need(inv == "Everyone" or inv == "Friends" or inv == "Nobody", "social.partyInvites")
		-- M6 forge (m6-spec 9.5): stacks 0 to the cap, pieces with a temper 0 to 5, at most
		-- gearCap pieces, every worn uid a real piece in the right slot that fits, worn once.
		local it = d.items
		need(type(it) == "table" and isInt(it.nextUid, 1), "items")
		need(isMapOf(it.stacks, function(_, v)
			return isInt(v, 0) and v <= FORGE.stackCap
		end), "items.stacks")
		local pieces = 0
		need(isMapOf(it.gear, function(_, g)
			pieces += 1
			return type(g) == "table" and type(g.id) == "string" and isInt(g.level, 0) and g.level <= Gear.MAX_LEVEL
		end), "items.gear")
		need(pieces <= FORGE.gearCap, "items.gear over the cap")
		local worn = {}
		for uid, x in u.owned do
			local g = x.gear
			if g ~= nil then
				need(type(g) == "table", `units.owned.{uid}.gear`)
				local element = (Units.get(x.id) :: any).element
				for slot, gu in g do
					need(slot == "weapon" or slot == "charm", `units.owned.{uid}.gear slot {slot}`)
					local piece = type(gu) == "string" and it.gear[gu]
					need(piece ~= nil and piece ~= false, `units.owned.{uid}.gear.{slot} names no piece`)
					local def = Gear.get(piece.id)
					need(def ~= nil and def.slot == slot and Gear.fits(piece.id, element), `units.owned.{uid}.gear.{slot} does not fit`)
					need(not worn[gu], `{gu} worn twice`)
					worn[gu] = true
				end
			end
		end
		-- M7 (m7-spec 14.1). Unknown upgrade, look, boost and Order ids pass and are ignored.
		local CAPS = Template.CAPS
		need(type(c.name) == "string", "clan.name")
		need(isMapOf(d.upgrades, function(id, v)
			local art = Oath.byId[id]
			return isInt(v, 0) and (art == nil or v <= art.max)
		end), "upgrades")
		local q = d.quests
		need(type(q) == "table" and type(q.daily) == "table" and type(q.weekly) == "table" and type(q.story) == "table", "quests")
		for _, key in { "daily", "weekly" } do
			local l = q[key]
			need(type(l.list) == "table" and #l.list <= CAPS.dailyList, `quests.{key}.list`)
			need(isInt(l.rerolls, 0) and type(l.bonus) == "boolean", `quests.{key}`)
		end
		need(isInt(q.daily.day, 0) and isInt(q.weekly.week, 0), "quests day and week")
		local gift = q.gift
		need(type(gift) == "table" and isInt(gift.day, 0) and gift.day <= 6 and isInt(gift.streak, 0) and isInt(gift.claimedDay, 0), "quests.gift")
		local shop = d.shop
		need(type(shop) == "table" and type(shop.passes) == "table" and isInt(shop.spent, 0), "shop")
		need(type(shop.receipts) == "table" and #shop.receipts <= CAPS.receipts, "shop.receipts")
		need(isMapOf(shop.boosts, function(_, b)
			return type(b) == "table" and isInt(b.charges, 0) and b.charges <= Boosts.CHARGE_CAP and type(b["until"]) == "number" and b["until"] >= 0
		end), "shop.boosts")
		local look = shop.cosmetics
		need(type(look) == "table" and type(look.owned) == "table" and type(look.equipped) == "table", "shop.cosmetics")
		need(isInt(d.social.referrals, 0), "social.referrals")
		local week = d.progress.weekly
		need(type(week) == "table" and isInt(week.week, 0) and isInt(week.honor, 0), "progress.weekly")
		need(type(d.progress.lb) == "table", "progress.lb")
		need(type(d.ledger.mail) == "table" and #d.ledger.mail <= CAPS.mail, "ledger.mail")
		need(type(d.inbox) == "table", "inbox")
	end)
	if not ok then
		return false, why
	end
	return true, nil
end

-- M7: the smallest fix for each bad meta field, each with a note. Nothing a player owns is
-- deleted: a wrong number is clamped, a missing shape is put back.
function Schema.repairMeta(d: any, note: (string) -> ()): number
	local n = 0
	local function fix(what: string)
		n += 1
		note(what)
	end
	local CAPS = Template.CAPS
	local function int(t: any, k: string, max: number?, path: string)
		local v = t[k]
		if isInt(v, 0) and (max == nil or v <= max) then
			return
		end
		local c = if type(v) == "number" and v == v then math.clamp(math.floor(v), 0, max or 2 ^ 52) else 0
		t[k] = c
		fix(`{path} {tostring(v)} -> {c}`)
	end
	local function tbl(t: any, k: string, path: string): any
		if type(t[k]) ~= "table" then
			fix(`{path} was not a table`)
			t[k] = {}
		end
		return t[k]
	end
	local function trim(list: any, cap: number, path: string)
		if #list > cap then
			fix(`{path} over {cap}`)
			while #list > cap do
				table.remove(list, 1)
			end
		end
	end
	local fresh = Template.new()
	for _, k in { "clan", "upgrades", "quests", "shop", "social", "progress", "ledger", "inbox" } do
		if type(d[k]) ~= "table" then
			fix(`{k} was not a table`)
			d[k] = deepCopy(fresh[k])
		end
	end
	int(d.clan, "prestige", nil, "clan.prestige")
	int(d.clan, "marks", nil, "clan.marks")
	tbl(d.clan, "unlocks", "clan.unlocks")
	if type(d.clan.name) ~= "string" then
		d.clan.name = ""
		fix("clan.name was not text")
	end
	for id in table.clone(d.upgrades) do
		local art = Oath.byId[id]
		int(d.upgrades, id, art and art.max, `upgrades.{id}`)
	end
	for _, key in { "daily", "weekly" } do
		local l = tbl(d.quests, key, `quests.{key}`)
		int(l, if key == "daily" then "day" else "week", nil, `quests.{key}`)
		int(l, "rerolls", nil, `quests.{key}.rerolls`)
		if type(l.bonus) ~= "boolean" then
			l.bonus = false
			fix(`quests.{key}.bonus`)
		end
		trim(tbl(l, "list", `quests.{key}.list`), CAPS.dailyList, `quests.{key}.list`)
	end
	tbl(d.quests, "story", "quests.story")
	local gift = tbl(d.quests, "gift", "quests.gift")
	int(gift, "day", 6, "quests.gift.day")
	int(gift, "streak", nil, "quests.gift.streak")
	int(gift, "claimedDay", nil, "quests.gift.claimedDay")
	tbl(d.shop, "passes", "shop.passes")
	int(d.shop, "spent", nil, "shop.spent")
	trim(tbl(d.shop, "receipts", "shop.receipts"), CAPS.receipts, "shop.receipts")
	for id, b in table.clone(tbl(d.shop, "boosts", "shop.boosts")) do
		if type(b) ~= "table" then
			d.shop.boosts[id] = { ["until"] = 0, charges = 0 }
			fix(`boost {id} was not a table`)
			continue
		end
		int(b, "charges", Boosts.CHARGE_CAP, `boost {id} charges`)
		local u = b["until"]
		if type(u) ~= "number" or u ~= u or u < 0 or u == math.huge then
			b["until"] = 0
			fix(`boost {id} until`)
		end
	end
	local look = tbl(d.shop, "cosmetics", "shop.cosmetics")
	tbl(look, "owned", "shop.cosmetics.owned")
	tbl(look, "equipped", "shop.cosmetics.equipped")
	int(d.social, "referrals", nil, "social.referrals")
	local week = tbl(d.progress, "weekly", "progress.weekly")
	int(week, "week", nil, "progress.weekly.week")
	int(week, "honor", nil, "progress.weekly.honor")
	tbl(d.progress, "lb", "progress.lb")
	trim(tbl(d.ledger, "mail", "ledger.mail"), CAPS.mail, "ledger.mail")
	return n
end

-- Smallest fixes for M5's collection rules (m5-spec 5), each with a warn: an unknown unit id is
-- dropped (and its slots emptied), two instances of one id fold into one (higher Level, copies
-- summed, then merged into stars), stars and copies are clamped. Returns the number of fixes.
function Schema.repair(d: any, key: string?): number
	local fixes = 0
	if type(d) ~= "table" then
		return 0
	end
	local function note(what: string)
		fixes += 1
		warn(`[profile] {key or "?"} repaired: {what}`)
	end
	Schema.repairMeta(d, note) -- `fixes` is counted in note
	local u = d.units
	if type(u) ~= "table" or type(u.owned) ~= "table" then
		return fixes
	end
	local slots = type(d.loadout) == "table" and type(d.loadout.slots) == "table" and d.loadout.slots or {}
	local function unslot(uid: string, to: string)
		for i, s in slots do
			if s == uid then
				slots[i] = to
			end
		end
	end
	local byId = {}
	local uids = {}
	for uid in u.owned do
		table.insert(uids, uid)
	end
	table.sort(uids)
	for _, uid in uids do
		local x = u.owned[uid]
		if type(x) ~= "table" or not Units.get(x.id) then
			u.owned[uid] = nil
			unslot(uid, "")
			note(`dropped {uid} (unknown unit)`)
			continue
		end
		local keep = byId[x.id]
		if keep then
			local a = u.owned[keep]
			local winner, loser, wuid, luid = a, x, keep, uid
			if (x.level or 1) > (a.level or 1) then
				winner, loser, wuid, luid = x, a, uid, keep
			end
			winner.copies = (winner.copies or 0) + (loser.copies or 0)
			winner.stars = math.max(winner.stars or 0, loser.stars or 0)
			u.owned[luid] = nil
			unslot(luid, wuid)
			byId[x.id] = wuid
			note(`folded {luid} into {wuid} ({x.id})`)
		else
			byId[x.id] = uid
		end
	end
	-- a uid named twice after folding: keep the first. A uid the player does not own: empty
	-- (m5-spec 13.4 N14; M4 refused the whole profile, A127).
	local seenSlot = {}
	for i, s in slots do
		if type(s) == "string" and s ~= "" then
			if u.owned[s] == nil then
				slots[i] = ""
				note(`slot {i} named {s}, not owned`)
			elseif seenSlot[s] then
				slots[i] = ""
				note(`slot {i} repeated {s}`)
			end
			seenSlot[s] = true
		end
	end
	for uid, x in u.owned do
		local rarity = Units.get(x.id).rarity
		local stars = if type(x.stars) == "number" and x.stars == x.stars then math.clamp(math.floor(x.stars), 0, Rarity.MAX_STARS) else 0
		local copies = if type(x.copies) == "number" and x.copies == x.copies then math.max(0, math.floor(x.copies)) else 0
		while stars < Rarity.MAX_STARS and copies >= (Rarity.need(rarity, stars) :: number) do
			copies -= Rarity.need(rarity, stars) :: number
			stars += 1
		end
		if stars >= Rarity.MAX_STARS then
			copies = 0
		end
		if (x.stars ~= nil or x.copies ~= nil) and (stars ~= (x.stars or 0) or copies ~= (x.copies or 0)) then
			note(`{uid} stars {x.stars} copies {x.copies} -> {stars} {copies}`)
		end
		x.stars, x.copies = stars, copies -- pre-M5 instances get their defaults, silently
	end
	fixes += Schema.repairGear(d, note)
	return fixes
end

-- M6 forge (m6-spec 9.5): a bad worn reference is removed with a warn; a piece is never deleted.
-- A stack outside 0 to the cap is clamped. A temper outside 0 to 5 is clamped. A piece whose id
-- is unknown stays in the save but is taken off (A170).
function Schema.repairGear(d: any, note: (string) -> ()): number
	local n = 0
	local function fix(what: string)
		n += 1
		note(what)
	end
	local it = d.items
	if type(it) ~= "table" then
		return 0
	end
	if type(it.stacks) == "table" then
		for id, v in it.stacks do
			if type(v) ~= "number" or v ~= v or v < 0 or v > FORGE.stackCap or v ~= math.floor(v) then
				local c = if type(v) == "number" and v == v then math.clamp(math.floor(v), 0, FORGE.stackCap) else 0
				it.stacks[id] = c
				fix(`stack {id} {v} -> {c}`)
			end
		end
	end
	local gear = if type(it.gear) == "table" then it.gear else {}
	for gu, g in gear do
		if type(g) == "table" and type(g.level) == "number" and g.level == g.level and (g.level < 0 or g.level > Gear.MAX_LEVEL or g.level ~= math.floor(g.level)) then
			local c = math.clamp(math.floor(g.level), 0, Gear.MAX_LEVEL)
			fix(`{gu} temper {g.level} -> {c}`)
			g.level = c
		end
	end
	local owned = type(d.units) == "table" and d.units.owned
	if type(owned) ~= "table" then
		return n
	end
	local uids = {}
	for uid in owned do
		table.insert(uids, uid)
	end
	table.sort(uids) -- the first wearer by uid keeps a piece worn twice
	local worn = {}
	for _, uid in uids do
		local x = owned[uid]
		if type(x) ~= "table" or x.gear == nil then
			continue
		end
		if type(x.gear) ~= "table" then
			x.gear = nil
			fix(`{uid} gear was not a table`)
			continue
		end
		local def = Units.get(x.id)
		for slot, gu in table.clone(x.gear) do
			local piece = type(gu) == "string" and gear[gu]
			local pd = type(piece) == "table" and Gear.get(piece.id)
			local why = if slot ~= "weapon" and slot ~= "charm" then "bad slot"
				elseif not pd then "no such piece"
				elseif pd.slot ~= slot then "wrong slot"
				elseif not (def and Gear.fits(piece.id, def.element)) then "does not fit"
				elseif worn[gu] then "worn twice"
				else nil
			if why then
				x.gear[slot] = nil
				fix(`{uid} {tostring(slot)} {tostring(gu)} taken off ({why})`)
			else
				worn[gu] = true
			end
		end
		if next(x.gear) == nil then
			x.gear = nil
		end
	end
	return n
end

-- What the client sees (6.7): never ledger, shop.receipts, meta or the lock.
function Schema.view(d: any): any
	local inbox = {}
	for _, item in d.inbox or {} do
		table.insert(inbox, { id = item.id, kind = item.kind, bundle = deepCopy(item.payload) })
	end
	local shop = d.shop
	return {
		quests = deepCopy(d.quests), -- M7 (13.3)
		upgrades = deepCopy(d.upgrades),
		shop = shop and { passes = deepCopy(shop.passes), boosts = deepCopy(shop.boosts), cosmetics = deepCopy(shop.cosmetics) } or nil,
		inbox = inbox,
		wallet = deepCopy(d.wallet),
		clan = deepCopy(d.clan),
		units = deepCopy(d.units),
		loadout = deepCopy(d.loadout),
		progress = deepCopy(d.progress),
		settings = deepCopy(d.settings),
		flags = deepCopy(d.flags),
		social = { partyInvites = d.social and d.social.partyInvites, referredBy = d.social and d.social.referredBy, referrals = d.social and d.social.referrals },
		items = d.items and deepCopy(d.items) or nil, -- M6 forge (10.1 step 6)
		recruit = d.recruit and { pulls = d.recruit.pulls, pity = deepCopy(d.recruit.pity), log = deepCopy(d.recruit.log) } or nil, -- M5 (11.2)
	}
end

-- The whole load pipeline on stored data of version `v`. Returns data or nil, reason.
function Schema.load(data: any, v: number?): (any, string?)
	local migrated, why = Schema.migrate(data, v or 0)
	if not migrated then
		return nil, why
	end
	Schema.reconcile(migrated)
	Schema.repair(migrated)
	local ok, bad = Schema.validate(migrated)
	if not ok then
		return nil, bad
	end
	Clan.sync(migrated) -- M7 (3.3): a save from before the unlock table gets its unlocks, unpaid
	return migrated, nil
end

return Schema
