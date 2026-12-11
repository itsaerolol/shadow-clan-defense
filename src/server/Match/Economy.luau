-- Clan coins live in each player's bank (the Coins attribute). Kills pay every player.
-- The gate pad is paid by standing on it; partial payment stays on the pad.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Map = require(script.Parent.Map)

local Economy = {}
Economy.onPadComplete = function(_pad) end
Economy.onPay = function(_player: Player, _to: Vector3) end

local pad
local payState = {} -- [Player] = { timer, streak }

function Economy.setup(gatePad)
	pad = gatePad
end

function Economy.coins(p: Player): number
	return p:GetAttribute("Coins") or 0
end

function Economy.award(amount: number)
	for _, p in Players:GetPlayers() do
		p:SetAttribute("Coins", Economy.coins(p) + amount)
		p:SetAttribute("Earned", (p:GetAttribute("Earned") or 0) + amount)
	end
end

function Economy.spend(p: Player, amount: number): boolean
	local have = Economy.coins(p)
	if have < amount then
		return false
	end
	p:SetAttribute("Coins", have - amount)
	return true
end

function Economy.refund(p: Player, amount: number)
	p:SetAttribute("Coins", Economy.coins(p) + amount)
end

local function onPad(p: Player): boolean
	local char = p.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local half = Config.PAD_SIZE / 2
	local pos = root.Position
	return math.abs(pos.X - pad.pos.X) <= half and math.abs(pos.Z - pad.pos.Z) <= half
end

function Economy.update(dt: number)
	local cfg = Config.PAY
	for _, p in Players:GetPlayers() do
		if not onPad(p) then
			payState[p] = nil
			continue
		end
		local st = payState[p]
		if not st then
			st = { timer = cfg.stepOnDelay, streak = 0 }
			payState[p] = st
		end
		st.timer -= dt
		while st.timer <= 0 and Economy.coins(p) > 0 and pad.paid < pad.cost do
			local amount = math.min(cfg.chunk, Economy.coins(p), pad.cost - pad.paid)
			p:SetAttribute("Coins", Economy.coins(p) - amount)
			pad.paid += amount
			st.streak += 1
			st.timer += math.max(cfg.min, cfg.first * cfg.accel ^ st.streak)
			Economy.onPay(p, pad.pos)
			if pad.paid >= pad.cost then
				Economy.onPadComplete(pad)
				payState[p] = nil
				break
			end
		end
		if st.timer < 0 then
			st.timer = 0
		end
		Map.drawPad(pad)
	end
end

function Economy.reset()
	table.clear(payState)
	for _, p in Players:GetPlayers() do
		p:SetAttribute("Coins", Config.START_COINS)
		p:SetAttribute("Earned", 0)
	end
end

return Economy
