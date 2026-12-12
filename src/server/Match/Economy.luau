-- Clan coins live in each roster entry's bank (the Coins attribute). Coins change only here.
-- Kill rewards and bonuses pay every player a share by team size (m2-spec §9.3); a hidden
-- remainder per player keeps the shares whole without losing a coin.
-- Pads are paid by standing on them; partial payment stays on the pad and is shared.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Roster = require(script.Parent.Roster)

local Economy = {}
-- Pad: { pos: Vector3, cost: number, paid: number, active: boolean, onComplete: (pad, entry) -> (), draw: (pad) -> ()? }
Economy.pads = {}
Economy.onPay = function(_entry: Instance, _to: Vector3) end

local payState = {} -- [entry][pad] = { timer, streak }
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

function Economy.setPads(pads)
	Economy.pads = pads
	table.clear(payState)
end

local function onPad(e: Instance, pad): boolean
	local pos = Roster.position(e)
	if not pos then
		return false
	end
	local half = Config.PAD_SIZE / 2
	return math.abs(pos.X - pad.pos.X) <= half and math.abs(pos.Z - pad.pos.Z) <= half
end

-- open: pads take coins only while the match allows it.
function Economy.update(dt: number, open: boolean)
	local cfg = Config.PAY
	for _, e in Roster.list do
		local mine = payState[e]
		if not mine then
			mine = {}
			payState[e] = mine
		end
		for _, pad in Economy.pads do
			-- skip: nothing to buy (a repair pad on a full gate) takes no coins.
			if not (open and pad.active and onPad(e, pad)) or (pad.skip and pad.skip(pad)) then
				mine[pad] = nil
				continue
			end
			local st = mine[pad]
			if not st then
				st = { timer = cfg.stepOnDelay, streak = 0 }
				mine[pad] = st
			end
			st.timer -= dt
			while st.timer <= 0 and Economy.coins(e) > 0 and pad.paid < pad.cost do
				local amount = math.min(cfg.chunk, Economy.coins(e), pad.cost - pad.paid)
				e:SetAttribute("Coins", Economy.coins(e) - amount)
				e:SetAttribute("GatePaid", (e:GetAttribute("GatePaid") or 0) + amount)
				pad.paid += amount
				st.streak += 1
				st.timer += math.max(cfg.min, cfg.first * cfg.accel ^ st.streak)
				Economy.onPay(e, pad.pos)
				if pad.paid >= pad.cost then
					pad.onComplete(pad, e)
					mine[pad] = nil
					break
				end
			end
			if st.timer < 0 then
				st.timer = 0
			end
			if pad.draw then
				pad.draw(pad)
			end
		end
	end
end

-- A bank for a joining entry: the one it left with in this match, else a new one.
function Economy.setup(e: Instance)
	local k = kept[Roster.userId(e)]
	kept[Roster.userId(e)] = nil
	e:SetAttribute("Coins", if k then k.coins else Config.START_COINS)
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
	payState[e] = nil
	remainder[e] = nil
end

-- A new match: every bank starts again and banks of leavers are dropped.
function Economy.reset()
	table.clear(payState)
	table.clear(kept)
	for _, e in Roster.list do
		Economy.setup(e)
	end
end

return Economy
