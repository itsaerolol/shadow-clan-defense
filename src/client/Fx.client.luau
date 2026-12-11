-- Effects: damage numbers, thrown shuriken, coins paid into the gate pad, place flash, gate hits.
-- All client-side; the server only says what happened.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ui = require(script.Parent.Ui)

local fx = Instance.new("Folder")
fx.Name = "Fx"
fx.Parent = workspace

local GOLD = Color3.fromRGB(245, 196, 64)

local function anchor(pos: Vector3): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(pos)
	p.Parent = fx
	return p
end

-- Arc a part from a to b over `time` seconds, easing in, then call done.
local function arc(part: BasePart, a: Vector3, getB: () -> Vector3, height: number, time: number, done: (() -> ())?)
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local k = math.min(1, (os.clock() - t0) / time)
		local e = k * k
		local b = getB()
		local pos = a:Lerp(b, e) + Vector3.new(0, math.sin(e * math.pi) * height, 0)
		part.CFrame = CFrame.new(pos) * CFrame.Angles(0, k * 12, math.pi / 2)
		if k >= 1 then
			conn:Disconnect()
			part:Destroy()
			if done then
				done()
			end
		end
	end)
end

local function coinPart(pos: Vector3): Part
	local c = Instance.new("Part")
	c.Shape = Enum.PartType.Cylinder
	c.Size = Vector3.new(0.2, 1.0, 1.0)
	c.Color = GOLD
	c.Material = Enum.Material.SmoothPlastic
	c.Anchored = true
	c.CanCollide = false
	c.CanQuery = false
	c.CanTouch = false
	c.CFrame = CFrame.new(pos)
	c.Parent = fx
	return c
end

local function rootPos(p: Player?): Vector3?
	local char = p and p.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root and root.Position + Vector3.new(0, 1.5, 0)
end

-- Damage numbers (ui-system 2.9): size and colour by matchup. Pop in ~130 ms, float up, fade, gone at ~0.9 s.
-- Strong hits are large and gold, normal white, weak small and muted. At most MAX_NUMBERS on screen.
local MAX_NUMBERS = 12
local STYLE = {
	strong = { size = 26, color = Color3.fromRGB(255, 196, 48), font = Enum.Font.LuckiestGuy, w = 110 },
	normal = { size = 20, color = Color3.new(1, 1, 1), font = Enum.Font.LuckiestGuy, w = 90 },
	weak = { size = 15, color = Color3.fromRGB(200, 200, 210), font = Enum.Font.LuckiestGuy, w = 70 },
}
local live = {}
local recent = {} -- [oniId] = { at, label, total }

local function number(pos: Vector3, amount: number, matchup: string, element: string?, oniId: number?)
	-- Extra hits on the same oni within 0.1 s merge into one number.
	local r = oniId and oniId ~= 0 and recent[oniId]
	if r and os.clock() - r.at <= 0.1 and r.label.Parent then
		r.total += amount
		r.label.Text = tostring(r.total)
		return
	end
	if #live >= MAX_NUMBERS then
		local old = table.remove(live, 1)
		if old then
			old:Destroy()
		end
	end
	local st = STYLE[matchup] or STYLE.normal
	local a = anchor(pos + Vector3.new(math.random(-6, 6) / 10, 0, 0))
	table.insert(live, a)
	local g = Instance.new("BillboardGui")
	g.Name = "HitNumber"
	g.Size = UDim2.fromOffset(st.w, st.size * 1.6)
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.Adornee = a
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = st.font
	t.TextSize = st.size
	t.TextColor3 = st.color
	t.Text = tostring(amount)
	t.Parent = g
	if oniId and oniId ~= 0 then
		-- Drop stale merge entries so the table stays small over a long match.
		for id, old in recent do
			if os.clock() - old.at > 0.1 then
				recent[id] = nil
			end
		end
		recent[oniId] = { at = os.clock(), label = t, total = amount }
	end
	if matchup == "strong" and element and Ui.T.element[element] then
		-- The attacker's element mark beside a strong hit.
		t.Size = UDim2.new(1, -16, 1, 0)
		Ui.mark(g, element, 14, Ui.T.element[element].bright, { Position = UDim2.new(1, -16, 0.5, -7) })
	end
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(12, 12, 16)
	stroke.Thickness = if st.size >= 26 then 3 elseif st.size >= 18 then 2.5 else 1.6
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = t
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = t
	g.Parent = a
	TweenService:Create(scale, TweenInfo.new(0.13, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(a, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = a.CFrame + Vector3.new(0, 2, 0) }):Play()
	task.delay(0.6, function()
		TweenService:Create(t, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
	end)
	task.delay(0.95, function()
		local i = table.find(live, a)
		if i then
			table.remove(live, i)
		end
		a:Destroy()
	end)
end

remotes.Hits.OnClientEvent:Connect(function(batch)
	for _, h in batch do
		number(h[1], h[2], h[3], h[4], h[5])
	end
end)

-- Shuriken from a ninja post to its target.
remotes.Shot.OnClientEvent:Connect(function(from: Vector3, target: Model)
	if not target or not target.Parent then
		return
	end
	local s = Instance.new("Part")
	s.Size = Vector3.new(0.6, 0.08, 0.6)
	s.Color = Color3.fromRGB(60, 62, 70)
	s.Material = Enum.Material.Metal
	s.Anchored = true
	s.CanCollide = false
	s.CanQuery = false
	s.CanTouch = false
	s.Parent = fx
	local last = from
	arc(s, from, function()
		local root = target.Parent and target:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			last = root.Position + Vector3.new(0, 0.8, 0)
		end
		return last
	end, 1.0, 0.15)
end)

-- Coin from a player to the gate pad they stand on.
remotes.Pay.OnClientEvent:Connect(function(p: Player, to: Vector3)
	local from = rootPos(p)
	if not from then
		return
	end
	local c = coinPart(from)
	arc(c, from, function()
		return to + Vector3.new(0, 0.5, 0)
	end, 3, 0.2)
end)

-- Shrine hit (an oni leaked): quick red flash on the Clan Shrine.
remotes.BaseHit.OnClientEvent:Connect(function(_pos: Vector3)
	local gate = workspace:FindFirstChild("Match") and workspace.Match:FindFirstChild("Shrine")
	if not gate then
		return
	end
	local h = Instance.new("Highlight")
	h.FillColor = Color3.fromRGB(255, 60, 60)
	h.FillTransparency = 0.3
	h.OutlineTransparency = 1
	h.Adornee = gate
	h.Parent = gate
	TweenService:Create(h, TweenInfo.new(0.35), { FillTransparency = 1 }):Play()
	task.delay(0.4, function()
		h:Destroy()
	end)
end)

-- Place flash: a white beam drops in, then a thin ring spreads (about 400 ms).
remotes.Placed.OnClientEvent:Connect(function(pos: Vector3)
	local beam = Instance.new("Part")
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.Material = Enum.Material.Neon
	beam.Color = Color3.new(1, 1, 1)
	beam.Shape = Enum.PartType.Cylinder
	beam.Size = Vector3.new(14, 1.6, 1.6)
	beam.CFrame = CFrame.new(pos + Vector3.new(0, 7, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	beam.Transparency = 0.1
	beam.Parent = fx
	TweenService:Create(beam, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(14, 0.1, 0.1), Transparency = 1 }):Play()

	local ring = Instance.new("Part")
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(200, 250, 255)
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.1, 1, 1)
	ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Transparency = 0.2
	ring.Parent = fx
	TweenService:Create(ring, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.1, 9, 9), Transparency = 1 }):Play()
	task.delay(0.45, function()
		beam:Destroy()
		ring:Destroy()
	end)
end)
