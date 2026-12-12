-- The player's ninjas (m5-spec 5, 6.6): one instance per unit id; copies fold into stars; a copy
-- past 5 stars pays koban back. Works on profile data in place; callers validate and save.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Units = require(ReplicatedStorage.Shared.Units)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Progress = require(ReplicatedStorage.Shared.Progress)

local Collection = {}

export type Result = {
	unitId: string,
	rarity: string,
	kind: string, -- "new" | "copy" | "star" | "koban"
	stars: number,
	copies: number,
	need: number, -- copies for the next star; 0 at 5 stars
	koban: number,
	uid: string,
}

-- uid and instance of the player's copy of a unit id, or nil.
function Collection.find(data: any, unitId: string): (string?, any)
	for uid, x in data.units.owned do
		if x.id == unitId then
			return uid, x
		end
	end
	return nil, nil
end

-- A free uid: "u" plus one more than the highest number in use. Always under 16 characters.
function Collection.newUid(data: any): string
	local top = 0
	for uid in data.units.owned do
		local n = tonumber(string.match(uid, "^u(%d+)$"))
		if n and n > top then
			top = n
		end
	end
	return "u" .. (top + 1)
end

local function bump(data: any, stat: string, by: number)
	data.progress.stats[stat] = (data.progress.stats[stat] or 0) + by
end

-- Gives the player one of `unitId` (a recruit result). Returns the result row.
function Collection.grant(data: any, unitId: string, now: number?): Result
	local u = assert(Units.get(unitId), `Collection.grant: unknown unit {unitId}`)
	local uid, x = Collection.find(data, unitId)
	if not x then
		uid = Collection.newUid(data)
		x = { id = unitId, level = 1, xp = 0, got = math.floor(now or os.time()), src = "recruit", stars = 0, copies = 0 }
		data.units.owned[uid] = x
		data.units.seen[unitId] = true
		return { unitId = unitId, rarity = u.rarity, kind = "new", stars = 0, copies = 0, need = Rarity.need(u.rarity, 0) :: number, koban = 0, uid = uid :: string }
	end
	local stars, copies = x.stars or 0, x.copies or 0
	if stars >= Rarity.MAX_STARS then
		local refund = Rarity.REFUND[u.rarity]
		data.wallet.koban = (data.wallet.koban or 0) + refund
		data.lifetime.koban = (data.lifetime.koban or 0) + refund
		return { unitId = unitId, rarity = u.rarity, kind = "koban", stars = stars, copies = 0, need = 0, koban = refund, uid = uid :: string }
	end
	copies += 1
	local kind = "copy"
	if copies >= (Rarity.need(u.rarity, stars) :: number) then
		stars += 1
		copies = 0
		kind = "star"
		bump(data, "stars", 1)
	end
	x.stars, x.copies = stars, copies
	return { unitId = unitId, rarity = u.rarity, kind = kind, stars = stars, copies = copies, need = Rarity.need(u.rarity, stars) or 0, koban = 0, uid = uid :: string }
end

-- Dev hook (13.1 `own`): grants the unit if missing, then sets Level, stars and copies.
function Collection.own(data: any, unitId: string, level: number?, stars: number?, copies: number?): string
	local uid, x = Collection.find(data, unitId)
	if not x then
		uid = Collection.grant(data, unitId).uid
		x = data.units.owned[uid]
	end
	if level then
		x.level = math.clamp(math.floor(level), 1, Progress.UNIT_LEVEL_CAP)
	end
	if stars then
		x.stars = math.clamp(math.floor(stars), 0, Rarity.MAX_STARS)
	end
	if copies then
		x.copies = math.max(0, math.floor(copies))
	end
	return uid :: string
end

return Collection
