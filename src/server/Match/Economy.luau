-- Clan coins: ground drops, magnet pickup, the stack on the hero's back, and paying pads by standing on them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Map = require(script.Parent.Map)

local Economy = {}
Economy.onPadComplete = function(_pad) end
Economy.onCoinFly = function(_player: Player, _from: Vector3) end
Economy.onPay = function(_player: Player, _to: Vector3) end

local GOLD = Color3.fromRGB(245, 196, 64)
local ground = {} -- coins lying on the ground: { part, pos }
local pads = {}
local payState = {} -- [Player] = { pad, timer, streak }
local folder: Instance

function Economy.setup(matchFolder: Instance, padList)
	folder = matchFolder
	pads = padList
end

function Economy.coins(p: Player): number
	return p:GetAttribute("Coins") or 0
end

local function setCoins(p: Player, n: number)
	p:SetAttribute("Coins", n)
end

function Economy.dropCoin(pos: Vector3)
	for _ = 1, Config.ENEMY.coins do
		local c = Instance.new("Part")
		c.Name = "Coin"
		c.Shape = Enum.PartType.Cylinder
		c.Size = Vector3.new(0.25, 1.3, 1.3)
		c.Color = GOLD
		c.Material = Enum.Material.SmoothPlastic
		c.Anchored = true
		c.CanCollide = false
		c.CanQuery = false
		local land = pos + Vector3.new(math.random(-20, 20) / 10, 0.15, math.random(-20, 20) / 10)
		local flatCF = CFrame.new(land) * CFrame.Angles(0, 0, math.pi / 2)
		c.CFrame = flatCF + Vector3.new(0, 3, 0)
		c.Parent = folder
		TweenService:Create(c, TweenInfo.new(0.35, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { CFrame = flatCF }):Play()
		table.insert(ground, { part = c, pos = land })
	end
end

-- Coin column on the hero's back, one coin per clan coin (capped for display).
local function drawStack(p: Player)
	local char = p.Character
	local torso = char and char:FindFirstChild("UpperTorso") :: BasePart?
	if not torso then
		return
	end
	local stack = char:FindFirstChild("CoinStack")
	if not stack then
		stack = Instance.new("Folder")
		stack.Name = "CoinStack"
		stack.Parent = char
	end
	local want = math.min(Economy.coins(p), Config.STACK_MAX_SHOWN)
	local have = #stack:GetChildren()
	for i = have, want - 1 do
		local c = Instance.new("Part")
		c.Name = tostring(i)
		c.Shape = Enum.PartType.Cylinder
		c.Size = Vector3.new(0.16, 1.0, 1.0)
		c.Color = GOLD
		c.Material = Enum.Material.SmoothPlastic
		c.CanCollide = false
		c.CanQuery = false
		c.CanTouch = false
		c.Massless = true
		c.CFrame = torso.CFrame * CFrame.new(0, -0.55 + i * 0.17, torso.Size.Z / 2 + 0.55) * CFrame.Angles(0, 0, math.pi / 2)
		local w = Instance.new("WeldConstraint")
		w.Part0 = torso
		w.Part1 = c
		w.Parent = c
		c.Parent = stack
	end
	for i = want, have - 1 do
		local c = stack:FindFirstChild(tostring(i))
		if c then
			c:Destroy()
		end
	end
end

function Economy.watch(p: Player)
	p:GetAttributeChangedSignal("Coins"):Connect(function()
		drawStack(p)
	end)
	p.CharacterAdded:Connect(function(char)
		char:WaitForChild("UpperTorso")
		task.wait(0.2)
		local old = char:FindFirstChild("CoinStack")
		if old then
			old:Destroy()
		end
		drawStack(p)
	end)
end

local function rootOf(p: Player): BasePart?
	local char = p.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function padUnder(pos: Vector3)
	local half = Config.PAD_SIZE / 2
	for _, pad in pads do
		if not pad.done and math.abs(pos.X - pad.pos.X) <= half and math.abs(pos.Z - pad.pos.Z) <= half then
			return pad
		end
	end
	return nil
end

function Economy.update(dt: number)
	local cfg = Config.PAY
	for _, p in Players:GetPlayers() do
		local root = rootOf(p)
		if root then
			local pos = root.Position

			-- Magnet pickup.
			for i = #ground, 1, -1 do
				local g = ground[i]
				local d = Vector3.new(g.pos.X - pos.X, 0, g.pos.Z - pos.Z).Magnitude
				if d <= Config.PICKUP_RADIUS then
					table.remove(ground, i)
					g.part:Destroy()
					setCoins(p, Economy.coins(p) + 1)
					Economy.onCoinFly(p, g.pos)
				end
			end

			-- Pay the pad under the player, one coin per tick, speeding up.
			local pad = padUnder(pos)
			local st = payState[p]
			if not pad then
				payState[p] = nil
			else
				if not st or st.pad ~= pad then
					st = { pad = pad, timer = cfg.stepOnDelay, streak = 0 }
					payState[p] = st
				end
				st.timer -= dt
				while st.timer <= 0 and Economy.coins(p) > 0 and pad.paid < pad.cost do
					setCoins(p, Economy.coins(p) - 1)
					pad.paid += 1
					st.streak += 1
					st.timer += math.max(cfg.min, cfg.first * cfg.accel ^ st.streak)
					Economy.onPay(p, pad.pos)
					if pad.paid >= pad.cost then
						pad.done = true
						Map.drawPad(pad)
						Economy.onPadComplete(pad)
						payState[p] = nil
						break
					end
					Map.drawPad(pad)
				end
				if st.timer < 0 then
					st.timer = 0
				end
			end
		end
	end
end

function Economy.reset()
	for _, g in ground do
		g.part:Destroy()
	end
	table.clear(ground)
	table.clear(payState)
	for _, p in Players:GetPlayers() do
		setCoins(p, Config.START_COINS)
	end
end

return Economy
