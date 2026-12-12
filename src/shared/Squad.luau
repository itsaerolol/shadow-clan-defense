--!strict
-- Squad rules (m5-spec 7.2), pure: the lobby's LoadoutSet and the match's arrival read both use
-- these. `owned` is profile.units.owned ([uid] = { id, ... }).
local Config = require(script.Parent.Config)
local Units = require(script.Parent.Units)

local Squad = {}

Squad.SIZE = Config.HOTBAR_SLOTS -- 5
Squad.UID_MAX = 16 -- characters, exclusive
Squad.STARTERS = Units.STARTERS

-- True when a ninja can be bought with the coins a match starts with (Q4).
function Squad.cheap(unitId: string): boolean
	local u = Units.get(unitId)
	return u ~= nil and u.cost <= Config.START_COINS
end

-- Shape only (LoadoutSet's BAD_ARGS): an array of exactly 5 strings under 16 characters and no
-- other keys. Never errors on any value.
function Squad.shape(slots: any): boolean
	if type(slots) ~= "table" then
		return false
	end
	local n = 0
	for k, v in slots do
		if type(k) ~= "number" or k ~= math.floor(k) or k < 1 or k > Squad.SIZE then
			return false
		end
		if type(v) ~= "string" or #v >= Squad.UID_MAX then
			return false
		end
		n += 1
	end
	return n == Squad.SIZE and #slots == Squad.SIZE
end

-- Q1 to Q4. Returns true, or false and the code: NOT_OWNED, DUPLICATE, EMPTY_SQUAD, NO_STARTER.
function Squad.validate(slots: { string }, owned: { [string]: any }): (boolean, string?)
	local uids, ids = {}, {}
	local any, cheap = false, false
	for i = 1, Squad.SIZE do
		local uid = slots[i]
		if uid ~= "" then
			local x = owned[uid]
			if not x or not Units.get(x.id) then
				return false, "NOT_OWNED"
			end
			if uids[uid] or ids[x.id] then
				return false, "DUPLICATE"
			end
			uids[uid], ids[x.id] = true, true
			any = true
			cheap = cheap or Squad.cheap(x.id)
		end
	end
	if not any then
		return false, "EMPTY_SQUAD"
	end
	if not cheap then
		return false, "NO_STARTER"
	end
	return true, nil
end

-- The arrival read (7.4): entries that fail Q1 or Q2 become "". If Q3 or Q4 then fails, the
-- four starters the player owns, in their M1 order, with slot 5 empty. Returns the slots (a new
-- table) and a list of fixes (empty when the squad was valid as saved).
function Squad.repair(slots: any, owned: { [string]: any }): ({ string }, { string })
	local out, fixes = {}, {}
	local uids, ids = {}, {}
	for i = 1, Squad.SIZE do
		local uid = if type(slots) == "table" then slots[i] else nil
		local x = type(uid) == "string" and uid ~= "" and owned[uid]
		if type(uid) ~= "string" or uid == "" then
			if uid ~= "" then
				table.insert(fixes, `slot {i} was not a uid`)
			end
			out[i] = ""
		elseif not x or not Units.get(x.id) then
			table.insert(fixes, `slot {i} {uid} not owned`)
			out[i] = ""
		elseif uids[uid] or ids[x.id] then
			table.insert(fixes, `slot {i} {uid} repeats {x.id}`)
			out[i] = ""
		else
			uids[uid], ids[x.id] = true, true
			out[i] = uid
		end
	end
	local ok, code = Squad.validate(out, owned)
	if not ok then
		table.insert(fixes, `{code}: four starters`)
		local byId = {}
		for uid, x in owned do
			byId[x.id] = uid
		end
		for i = 1, Squad.SIZE do
			out[i] = byId[Squad.STARTERS[i] or ""] or ""
		end
	end
	return out, fixes
end

return Squad
