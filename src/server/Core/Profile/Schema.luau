--!strict
-- Load pipeline for profile data (m4-spec 6.6, 6.7): migrate, reconcile, validate, view.
local Template = require(script.Parent.Template)
local Migrations = require(script.Parent.Migrations)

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
		local inv = d.social and d.social.partyInvites
		need(inv == "Everyone" or inv == "Friends" or inv == "Nobody", "social.partyInvites")
	end)
	if not ok then
		return false, why
	end
	return true, nil
end

-- What the client sees (6.7): never ledger, shop.receipts, meta or the lock.
function Schema.view(d: any): any
	return {
		wallet = deepCopy(d.wallet),
		clan = deepCopy(d.clan),
		units = deepCopy(d.units),
		loadout = deepCopy(d.loadout),
		progress = deepCopy(d.progress),
		settings = deepCopy(d.settings),
		flags = deepCopy(d.flags),
		social = { partyInvites = d.social and d.social.partyInvites },
	}
end

-- The whole load pipeline on stored data of version `v`. Returns data or nil, reason.
function Schema.load(data: any, v: number?): (any, string?)
	local migrated, why = Schema.migrate(data, v or 0)
	if not migrated then
		return nil, why
	end
	Schema.reconcile(migrated)
	local ok, bad = Schema.validate(migrated)
	if not ok then
		return nil, bad
	end
	return migrated, nil
end

return Schema
