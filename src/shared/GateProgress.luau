-- Gate progress outside the match (gate-system-spec 3.4, 3.5), pure: HP from Grade and stars,
-- what the next Grade and post cost, and what a gate from a call or the shop writes.
local Config = require(script.Parent.Config)
local GateRoster = require(script.Parent.GateRoster)
local Rarity = require(script.Parent.Rarity)

local G = Config.GATES

local GateProgress = {}

function GateProgress.hpMult(grade: number?, stars: number?): number
	return 1 + G.grade.step * ((grade or 1) - 1) + G.starStep * (stars or 0)
end

-- round((hp + level x add) x Grade and stars x teamHp x banner)
function GateProgress.maxHp(row: any, level: number, grade: number?, stars: number?, teamHp: number?, banner: number?): number
	return math.floor((row.hp + level * row.add) * GateProgress.hpMult(grade, stars) * (teamHp or 1) * (banner or 1) + 0.5)
end

-- The price of Grade g to g + 1, nil at the top.
function GateProgress.gradeCost(grade: number): { koban: number, iron: number }?
	if grade >= G.grade.max then
		return nil
	end
	return { koban = G.grade.koban * grade, iron = G.grade.iron * grade }
end

-- The next post on sale for a player with `posts`, or nil at the top.
function GateProgress.postOffer(posts: number, clanLevel: number): { posts: number, price: number, level: number, locked: boolean }?
	if posts >= G.postsMax then
		return nil
	end
	local third = posts < 3
	local price = if third then G.postPrice.third else G.postPrice.fourth
	local level = if third then G.postPrice.thirdLevel else G.postPrice.fourthLevel
	return { posts = posts + 1, price = price, level = level, locked = clanLevel < level }
end

function GateProgress.uidOf(gates: any, gateId: string): string?
	for uid, x in gates.owned do
		if x.id == gateId then
			return uid
		end
	end
	return nil
end

-- One gate from a call or the shop, written into profile.gates. Returns
-- { uid, kind = "new" | "copy" | "star" | "koban", refund }. A koban result is paid by the caller.
function GateProgress.grant(gates: any, gateId: string, src: string, now: number): { uid: string, kind: string, refund: number }
	local row = assert(GateRoster.get(gateId), gateId)
	gates.seen[gateId] = true
	local uid = GateProgress.uidOf(gates, gateId)
	if not uid then
		local new = `g{gates.nextUid}`
		gates.nextUid += 1
		gates.owned[new] = { id = gateId, grade = 1, got = now, src = src, stars = 0, copies = 0 }
		return { uid = new, kind = "new", refund = 0 }
	end
	local x = gates.owned[uid]
	if x.stars >= Rarity.MAX_STARS then
		return { uid = uid, kind = "koban", refund = Rarity.REFUND[row.rarity] }
	end
	x.copies += 1
	local need = Rarity.need(row.rarity, x.stars) :: number
	if x.copies >= need then
		x.copies -= need
		x.stars += 1
		if x.stars >= Rarity.MAX_STARS then
			x.copies = 0
		end
		return { uid = uid, kind = "star", refund = 0 }
	end
	return { uid = uid, kind = "copy", refund = 0 }
end

return GateProgress
