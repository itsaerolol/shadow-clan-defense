-- Gate rack rules (gate-system-spec 4.1), pure: the lobby's GateRackSet and the match's arrival
-- both use these. `owned` is profile.gates.owned ([uid] = { id, ... }).
local Config = require(script.Parent.Config)
local GateRoster = require(script.Parent.GateRoster)

local GateSquad = {}

GateSquad.SIZE = Config.GATES.rackSlots
GateSquad.UID_MAX = 16 -- characters, exclusive

-- Shape only: an array of exactly SIZE strings under 16 characters and no other keys. Never
-- errors on any value.
function GateSquad.shape(slots: any): boolean
	if type(slots) ~= "table" then
		return false
	end
	local n = 0
	for k, v in slots do
		if type(k) ~= "number" or k ~= math.floor(k) or k < 1 or k > GateSquad.SIZE then
			return false
		end
		if type(v) ~= "string" or #v >= GateSquad.UID_MAX then
			return false
		end
		n += 1
	end
	return n == GateSquad.SIZE and #slots == GateSquad.SIZE
end

-- G1 to G3. Returns true, or false and the code: NOT_OWNED, DUPLICATE, EMPTY_RACK.
function GateSquad.validate(slots: { string }, owned: { [string]: any }): (boolean, string?)
	local seen = {}
	local any = false
	for i = 1, GateSquad.SIZE do
		local uid = slots[i]
		if uid ~= "" then
			local x = owned[uid]
			if not x or not GateRoster.get(x.id) then
				return false, "NOT_OWNED"
			end
			if seen[uid] then
				return false, "DUPLICATE"
			end
			seen[uid] = true
			any = true
		end
	end
	if not any then
		return false, "EMPTY_RACK"
	end
	return true, nil
end

-- The arrival read and the save repair: entries that fail G1 or G2 become "". If G3 then fails,
-- slot 1 is the Clan Gate. Returns the slots (a new table) and a list of fixes.
function GateSquad.repair(slots: any, owned: { [string]: any }): ({ string }, { string })
	local out, fixes, seen = {}, {}, {}
	local any = false
	for i = 1, GateSquad.SIZE do
		local uid = if type(slots) == "table" then slots[i] else nil
		out[i] = ""
		if type(uid) ~= "string" then
			table.insert(fixes, `slot {i} was not a uid`)
		elseif uid ~= "" then
			local x = owned[uid]
			if not x or not GateRoster.get(x.id) then
				table.insert(fixes, `slot {i} {uid} not owned`)
			elseif seen[uid] then
				table.insert(fixes, `slot {i} repeats {uid}`)
			else
				seen[uid], out[i], any = true, uid, true
			end
		end
	end
	if not any then
		for uid, x in owned do
			if x.id == GateRoster.STARTER then
				out[1] = uid
				table.insert(fixes, "empty rack: the Clan Gate")
				break
			end
		end
	end
	return out, fixes
end

return GateSquad
