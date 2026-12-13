-- Clan coins live in each roster entry's bank (the Coins attribute). Coins change only here.
-- Kill rewards and bonuses pay every player a share by team size (m2-spec §9.3); a hidden
-- remainder per player keeps the shares whole without losing a coin.
-- Gates are bought from the gate panel (Match/GateRequests).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Training = require(ReplicatedStorage.Shared.Training)
local Roster = require(script.Parent.Roster)

local Economy = {}
Economy.chest = 0 -- the War Banner's War Chest rank (m7-spec 5.4)
local remainder = {} -- [entry] = { kill = hundredths, bonus = hundredths }
-- Banks of players who left this match, by UserId. A rejoin gets its bank back
-- (no fresh START_COINS). Cleared when a new match starts (Replay).
local kept = {} -- [userId] = { coins, earned, gatePaid, remainder }

function Economy.coins(e: Instance): number
	return e:GetAttribute("Coins") or 0
end

local function teamSize(): number
	return math.clamp(workspace:GetAttribute("TeamSize") or Roster.count(), 1, 4)
end

-- Share in hundredths for "kill" or "bonus".
function Economy.share(kind: string): number
	local t = if kind == "kill" then Config.COOP.killShare else Config.COOP.bonusShare
	return math.floor(t[teamSize()] * 100 + 0.5)
end

-- Pays every roster entry its share of `amount`. Returns { [entry] = coins paid }.
function Economy.award(kind: string, amount: number): { [Instance]: number }
	local share = Economy.share(kind)
	local paid = {}
	for _, e in Roster.list do
		local r = remainder[e]
		if not r then
			r = { kill = 0, bonus = 0 }
			remainder[e] = r
		end
		local exact = amount * share + r[kind]
		local whole = exact // 100
		r[kind] = exact % 100
		if whole > 0 then
			e:SetAttribute("Coins", Economy.coins(e) + whole)
			e:SetAttribute("Earned", (e:GetAttribute("Earned") or 0) + whole)
		end
		paid[e] = whole
	end
	return paid
end

function Economy.spend(e: Instance, amount: number): boolean
	local have = Economy.coins(e)
	if have < amount then
		return false
	end
	e:SetAttribute("Coins", have - amount)
	return true
end

function Economy.refund(e: Instance, amount: number)
	e:SetAttribute("Coins", Economy.coins(e) + amount)
end

-- A refund owed to a user, in the match or gone from it (a recall during the vote).
function Economy.refundId(userId: number, amount: number)
	for _, e in Roster.list do
		if Roster.userId(e) == userId then
			Economy.refund(e, amount)
			return
		end
	end
	if kept[userId] then
		kept[userId].coins += amount
	end
end

-- round5(START_COINS x (1 + 0.01 x chest)), the same for every player.
function Economy.startCoins(): number
	return math.floor(Config.START_COINS * (1 + Training.PER_RANK * Economy.chest) / 5 + 0.5) * 5
end

-- The banner can settle after banks are open (a veteran loads last): every bank moves by the
-- difference, so what was spent stays spent. Not used after wave 1.
function Economy.setChest(rank: number)
	local before = Economy.startCoins()
	Economy.chest = rank
	local d = Economy.startCoins() - before
	if d == 0 then
		return
	end
	for _, e in Roster.list do
		e:SetAttribute("Coins", math.max(0, Economy.coins(e) + d))
	end
	for _, k in kept do
		k.coins = math.max(0, k.coins + d)
	end
end

-- A bank for a joining entry: the one it left with in this match, else a new one.
function Economy.setup(e: Instance)
	local k = kept[Roster.userId(e)]
	kept[Roster.userId(e)] = nil
	e:SetAttribute("Coins", if k then k.coins else Economy.startCoins())
	e:SetAttribute("Earned", if k then k.earned else 0)
	e:SetAttribute("GatePaid", if k then k.gatePaid else 0)
	e:SetAttribute("Voted", false)
	remainder[e] = if k then k.remainder else { kill = 0, bonus = 0 }
end

-- The entry left: keep its bank under its UserId until the match ends.
function Economy.forget(e: Instance)
	kept[Roster.userId(e)] = {
		coins = Economy.coins(e),
		earned = e:GetAttribute("Earned") or 0,
		gatePaid = e:GetAttribute("GatePaid") or 0,
		remainder = remainder[e] or { kill = 0, bonus = 0 },
	}
	remainder[e] = nil
end

-- A new match: every bank starts again and banks of leavers are dropped.
function Economy.reset()
	table.clear(kept)
	for _, e in Roster.list do
		Economy.setup(e)
	end
end

return Economy
