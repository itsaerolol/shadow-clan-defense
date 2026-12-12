-- Gate bars and gate effects (m2-spec §12, ui-system 2.8, world-pass 3.5.1 and 3.5.3). The tap
-- panel is UI/panels/GatePanel.
-- Bar: billboard 120 x 14 over each gate with the fill, "HP / max" and fortify level pips. It is
-- always shown: the hammer at its left end says the gate can be tapped, and turns gold when the
-- player can pay for the next action.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Parent.Core.Ui)
local FxPool = require(script.Parent.FxPool)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local ProfileView = require(script.Parent.Parent.Core.ProfileView)
local Motion = require(script.Parent.Parent.Core.Motion)
local GatePanel = require(script.Parent.Parent.Parent:WaitForChild("UI"):WaitForChild("panels"):WaitForChild("GatePanel"))
local TAP = Config.GATE_TAP
local T = Ui.T
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local LEVELS = 5 -- the map in play's gate.levels (all three maps use 5)
local function levels(): number
	local id = workspace:GetAttribute("MapId")
	return Maps.data(if Maps.row(id) then id else Maps.first).gate.levels
end
LEVELS = levels()
workspace:GetAttributeChangedSignal("MapId"):Connect(function()
	LEVELS = levels()
end)

local views = {} -- [gateId] = { model, wall, bar, fill, grad, text, pips, hammer }
local coachFor: (Instance) -> () -- the one time hint, set up below

local function healthFill(frac: number)
	if frac > 0.5 then
		return T.health.healthy
	elseif frac > 0.25 then
		return T.health.hurt
	end
	return T.health.critical
end

local function build(model: Model)
	if not model:GetAttribute("GateId") then
		model:GetAttributeChangedSignal("GateId"):Wait()
	end
	local id = model:GetAttribute("GateId")
	if views[id] then
		return
	end
	local wall = model:WaitForChild("Standing"):WaitForChild("Wall") :: BasePart
	local bar = Ui.new("BillboardGui", {
		Name = "GateBar",
		Size = UDim2.fromOffset(150, 30),
		StudsOffsetWorldSpace = Vector3.new(0, 7.5, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 1000,
		Adornee = wall,
		Parent = model,
	})
	local track = Ui.new("Frame", { Size = UDim2.fromOffset(120, 14), Position = UDim2.fromOffset(16, 8), BackgroundColor3 = T.color.INK, Parent = bar })
	Ui.corner(track, 4)
	Ui.stroke(track, T.color.INK, 2, true)
	local fill = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.color.WHITE, Parent = track })
	Ui.corner(fill, 4)
	local grad = Ui.gradient(fill, T.health.healthy[1], T.health.healthy[2])
	Ui.billboardScale(bar, 150, 30)
	local text = Ui.text(track, { TextSize = 14, Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	local hammer = Ui.mark(bar, "Hammer", 14, T.color.STEEL, { Position = UDim2.fromOffset(0, 8) })
	local hammerScale = Ui.new("UIScale", { Parent = hammer })
	local pips = Ui.new("Frame", { Size = UDim2.fromOffset(120, 6), Position = UDim2.fromOffset(16, 0), BackgroundTransparency = 1, Parent = bar })
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 4), Parent = pips })
	local pipList = {}
	for i = 1, LEVELS do
		local p = Ui.new("Frame", { Size = UDim2.fromOffset(6, 6), Rotation = 45, BackgroundColor3 = T.color.STEEL_DK, LayoutOrder = i, Parent = pips })
		Ui.corner(p, 1)
		pipList[i] = p
	end
	local v = {
		model = model,
		wall = wall,
		bar = bar,
		fill = fill,
		grad = grad,
		text = text,
		pips = pipList,
		hammer = hammer,
		hammerScale = hammerScale,
		gold = false,
	}
	views[id] = v

	local function refresh()
		local hp, max = model:GetAttribute("Hp") or 0, model:GetAttribute("Max") or 1
		local level = model:GetAttribute("Level") or 0
		local frac = math.clamp(hp / max, 0, 1)
		local broken = model:GetAttribute("Broken") == true
		TweenService:Create(fill, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(if broken then 0 else frac, 1) }):Play()
		fill.Visible = not broken
		local c = healthFill(frac)
		grad.Color = ColorSequence.new(c[1], c[2])
		text.Text = if broken then Strings["gate.broken"] else `{hp} / {max}`
		for i, p in pipList do
			p.BackgroundColor3 = if i <= level then T.color.GOLD else T.color.STEEL_DK
		end
	end
	model.AttributeChanged:Connect(function()
		refresh()
		coachFor(model)
	end)
	refresh()
end

-- The hammer: gold while the player can pay for the next action, with one pulse every 2 s
-- (Reduce motion: gold, no pulse).
local LIVE = { Vote = true, Wave = true, Break = true }
RunService.Heartbeat:Connect(function()
	local coins = player:GetAttribute("Coins") or 0
	local live = LIVE[workspace:GetAttribute("MatchState") or ""] == true
	local beat = os.clock() % 2
	for _, v in views do
		local _, price, _, _, maxed = GatePanel.next(v.model)
		local gold = live and not maxed and coins >= price
		if gold ~= v.gold then
			v.gold = gold
			for _, d in v.hammer:GetDescendants() do
				if d:IsA("Frame") then
					d.BackgroundColor3 = if gold then T.color.GOLD else T.color.STEEL
				end
			end
		end
		v.hammerScale.Scale = if gold and beat < 0.3 and not Ui.reducedMotion() then 1 + 0.3 * math.sin(beat / 0.3 * math.pi) else 1
	end
end)

-- The coach line: once, in a player's first match, the first time a gate drops under 70%.
local coach = Ui.text(Ui.layer("Overlay", "Match"), { Name = "GateCoach", Text = Strings["gate.coach"], Font = Ui.DISPLAY, TextSize = 20, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.3, 0), Size = UDim2.fromOffset(320, 40), BackgroundColor3 = T.color.INK, BackgroundTransparency = 0.2, Visible = false })
Ui.corner(coach, 10)
local firstTime: boolean? = nil -- read once, from the profile as it arrived
local function readFirst(view)
	if firstTime == nil and type(view) == "table" and view.flags then
		firstTime = view.flags.gateTip == nil and ((view.progress and view.progress.stats and view.progress.stats.matches) or 0) == 0
	end
end
readFirst(ProfileView.data)
ProfileView.changed:Connect(readFirst)
coachFor = function(model: Instance)
	local hp, max = model:GetAttribute("Hp") or 0, model:GetAttribute("Max") or 0
	if not firstTime or max <= 0 or hp >= max * TAP.coachBelow or workspace:GetAttribute("MatchState") ~= "Wave" then
		return
	end
	firstTime = false
	Motion.open(coach, "rise")
	task.delay(TAP.coachSeconds, function()
		Motion.close(coach)
	end)
end

---------------------------------------------------------------------------
-- Gate effects (art-direction 4.3). Colour flashes are tweens on the parts, not Highlights.

local run, after, emit = FxPool.run, FxPool.after, FxPool.emit
local ns, cs = FxPool.ns, FxPool.cs
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(245, 196, 64)
local WOOD = Color3.fromRGB(150, 110, 70)
local DUST = Color3.fromRGB(210, 200, 180)

local function shown(v): { BasePart }
	local out = {}
	local standing = v.model:FindFirstChild("Standing")
	for _, p in (standing and standing:GetChildren() or {}) do
		if p:IsA("BasePart") and p.Transparency < 1 then
			table.insert(out, p)
		end
	end
	return out
end

local function named(v, names: { [string]: boolean }): { BasePart }
	local out = {}
	for _, p in shown(v) do
		if names[p.Name] then
			table.insert(out, p)
		end
	end
	return out
end

local function groundAt(v): Vector3
	return Vector3.new(v.wall.Position.X, workspace:GetAttribute("GroundY") or 0, v.wall.Position.Z)
end

-- The way into the gate (toward the shrine), flat.
local function inward(v): Vector3
	local shrine = workspace:FindFirstChild("Match") and workspace.Match:FindFirstChild("Shrine")
	local d = if shrine then shrine.Position - v.wall.Position else -v.wall.CFrame.LookVector
	d = Vector3.new(d.X, 0, d.Z)
	return if d.Magnitude > 1e-3 then d.Unit else Vector3.zAxis
end

-- Each door with the bands fixed to it.
local function doorSets(v): { { door: BasePart, parts: { BasePart } } }
	local all = shown(v)
	local sets = {}
	for _, d in all do
		if d.Name == "Door" then
			local parts = { d }
			for _, b in all do
				if b.Name == "Band" or b.Name == "Band2" then
					local o = d.CFrame:PointToObjectSpace(b.Position)
					if math.abs(o.X) < 0.2 and math.abs(o.Z) < 0.4 then
						table.insert(parts, b)
					end
				end
			end
			table.insert(sets, { door = d, parts = parts })
		end
	end
	return sets
end

-- Gate hit: parts flash vermilion-white 80 ms, 6 splinters, dust from the lintel, doors
-- shake 2 degrees and back in 120 ms. At most one per gate every 0.25 s.
local lastHit: { [string]: number } = {}
local shaking: { [string]: boolean } = {}
local function gateHit(id: string)
	local v = views[id]
	if not v or v.model:GetAttribute("Broken") then
		return
	end
	local now = os.clock()
	if lastHit[id] and now - lastHit[id] < 0.25 then
		return
	end
	lastHit[id] = now
	FxPool.tint(shown(v), Color3.fromRGB(255, 196, 180), 0.08, 0.6)
	local at = v.wall.Position
	FxPool.debris(at - Vector3.new(0, 2, 0), 6, Vector3.new(0.15, 0.8, 0.15), WOOD, NumberRange.new(8, 14), 0.5)
	emit("smoke", CFrame.new(at), 5, {
		Color = cs(DUST),
		Size = ns(0.8, 2, 0),
		Acceleration = Vector3.new(0, -10, 0),
		Speed = NumberRange.new(1, 3),
	})
	if shaking[id] or FxPool.reduced() then
		return
	end
	shaking[id] = true
	local sets = doorSets(v)
	local saved = {}
	for _, set in sets do
		for _, p in set.parts do
			saved[p] = p.CFrame
		end
	end
	run(0.12, function(k)
		local a = math.rad(2) * math.sin(k * math.pi)
		for _, set in sets do
			local pivot = saved[set.door]
			local r = pivot * CFrame.Angles(0, a, 0) * pivot:Inverse()
			for _, p in set.parts do
				p.CFrame = r * saved[p]
			end
		end
	end, function()
		for p, cf in saved do
			p.CFrame = cf
		end
		shaking[id] = nil
	end)
end

-- Copies of parts the server has just hidden, for the break animation.
local function ghost(p: BasePart): BasePart
	local c = p:Clone()
	for _, ch in c:GetChildren() do
		ch:Destroy()
	end
	c.Transparency = 0
	c.Anchored = true
	c.CanCollide = false
	c.CanQuery = false
	c.CanTouch = false
	c.Parent = FxPool.folder
	return c
end

-- Gate break: doors swing 70 degrees inward, a big dust wall at 100, banners drop at 300,
-- 16 splinters. Hold to 900, gone by 1,000. No ridge tilt: the server hides the roof in the
-- same frame, so a tilting ridge would float (A67).
local function gateBreak(id: string)
	local v = views[id]
	if not v then
		return
	end
	local into = inward(v)
	local copies: { BasePart } = {}
	-- The server hides the standing parts in the same frame; copy what was visible.
	local standing = v.model:FindFirstChild("Standing")
	local level = v.model:GetAttribute("Level") or 0
	local function wasShown(p: BasePart): boolean
		local l = p:GetAttribute("FortifyLevel")
		return l == nil or level >= l
	end
	local doors, banners = {}, {}
	for _, p in (standing and standing:GetChildren() or {}) do
		if p:IsA("BasePart") and wasShown(p) then
			if p.Name == "Door" or p.Name == "Band" or p.Name == "Band2" then
				table.insert(doors, p)
			elseif p.Name == "Banner" or p.Name == "BannerBar" or p.Name == "GoldBar" then
				table.insert(banners, p)
			end
		end
	end
	-- Doors: rotate about each door's outer edge so the inner edge moves toward the shrine.
	for _, d in doors do
		if d.Name == "Door" then
			local c = ghost(d)
			table.insert(copies, c)
			local sx = if v.wall.CFrame:PointToObjectSpace(d.Position).X > 0 then 1 else -1
			local hingeLocal = Vector3.new(sx * d.Size.X / 2, 0, 0)
			local hinge = d.CFrame * CFrame.new(hingeLocal)
			local from = d.CFrame
			-- Pick the swing sign that moves the door centre toward the shrine.
			local sign = 1
			local test = (hinge * CFrame.Angles(0, math.rad(30), 0) * hinge:Inverse() * from).Position
			if (test - from.Position):Dot(into) < 0 then
				sign = -1
			end
			run(0.3, function(k)
				local e = 1 - (1 - k) ^ 3
				c.CFrame = hinge * CFrame.Angles(0, math.rad(70) * sign * e, 0) * hinge:Inverse() * from
			end)
		end
	end
	for _, b in banners do
		local c = ghost(b)
		table.insert(copies, c)
		local from = b.CFrame
		after(0.3, function()
			run(0.5, function(k)
				c.CFrame = from * CFrame.new(0, -3.5 * k * k, 0) * CFrame.Angles(math.rad(25) * k, 0, 0)
			end)
		end)
	end
	local at = v.wall.Position
	FxPool.debris(at - Vector3.new(0, 1, 0), 16, Vector3.new(0.15, 0.8, 0.15), WOOD, NumberRange.new(12, 20), 0.8)
	after(0.1, function()
		emit("smoke", CFrame.new(groundAt(v) + Vector3.new(0, 2, 0)), 35, {
			Color = cs(DUST, Color3.fromRGB(150, 140, 125)),
			Size = ns(4, 9, 0),
			Lifetime = NumberRange.new(1.0, 1.6),
			Speed = NumberRange.new(4, 10),
			Transparency = ns(0.3, 1),
		})
	end)
	after(0.9, function()
		run(0.1, function(k)
			for _, c in copies do
				c.Transparency = k
			end
		end, function()
			for _, c in copies do
				c:Destroy()
			end
		end)
	end)
end

-- Fortify: gold ring 3 to 12 studs, then the new level's pieces pop from 0.6 in 200 ms
-- (Back Out) with a white flash, and 8 gold sparks.
local function fortify(id: string)
	local v = views[id]
	if not v then
		return
	end
	local g = groundAt(v)
	FxPool.ring(g, 3, 12, 0.5, GOLD, 0.08, 0)
	local level = v.model:GetAttribute("Level") or 0
	after(0.1, function()
		local pieces = {}
		for _, p in shown(v) do
			if p:GetAttribute("FortifyLevel") == level then
				table.insert(pieces, p)
			end
		end
		local sizes = {}
		for i, p in pieces do
			sizes[i] = p.Size
		end
		FxPool.tint(pieces, WHITE, 0.2)
		if not FxPool.reduced() then
			run(0.2, function(k)
				local c1, c3 = 1.70158, 2.70158
				local e = 1 + c3 * (k - 1) ^ 3 + c1 * (k - 1) ^ 2 -- Back Out
				for i, p in pieces do
					p.Size = sizes[i] * (0.6 + 0.4 * e)
				end
			end, function()
				for i, p in pieces do
					p.Size = sizes[i]
				end
			end)
		end
		emit("gold", CFrame.new(v.wall.Position + Vector3.new(0, 2, 0)), 8, { Speed = NumberRange.new(10), Lifetime = NumberRange.new(0.4) })
	end)
end

-- Rebuild: the gate stands again with a white flash, a dust puff and a pale ring.
local function rebuild(id: string)
	local v = views[id]
	if not v then
		return
	end
	FxPool.tint(shown(v), WHITE, 0.3, 0.8)
	local g = groundAt(v)
	FxPool.ring(g, 3, 12, 0.5, Color3.fromRGB(244, 236, 220), 0.08, 0)
	emit("smoke", CFrame.new(g + Vector3.new(0, 1, 0)), 10, { Color = cs(DUST), Size = ns(2, 4, 0) })
end

-- A tap the panel accepted: the gate dips and springs back and its doors rattle, before the
-- server answers (world-pass 3.5.3). Client only; Reduce motion shows nothing.
local function tapped(model: Model)
	local id = model:GetAttribute("GateId")
	local v = views[id]
	if not v or shaking[id] or FxPool.reduced() then
		return
	end
	shaking[id] = true
	local saved = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			saved[p] = p.CFrame
		end
	end
	local doors = {}
	for _, set in doorSets(v) do
		for _, p in set.parts do
			doors[p] = set.door
		end
	end
	run(TAP.seconds, function(k)
		local s = math.sin(k * math.pi)
		local down = Vector3.new(0, -TAP.dip * s, 0)
		for p, cf in saved do
			local door = doors[p]
			if door and saved[door] then
				local pivot = saved[door]
				cf = pivot * CFrame.Angles(0, math.rad(TAP.rattle) * math.sin(k * math.pi * 2), 0) * pivot:Inverse() * cf
			end
			p.CFrame = cf + down
		end
	end, function()
		for p, cf in saved do
			p.CFrame = cf
		end
		shaking[id] = nil
	end)
end

local function newCoin(): BasePart
	local c = Instance.new("Part")
	c.Shape = Enum.PartType.Cylinder
	c.Size = Vector3.new(0.12, 0.7, 0.7)
	c.Color = GOLD
	c.Material = Enum.Material.Neon
	c.Anchored = true
	c.CanCollide = false
	c.CanQuery = false
	c.CanTouch = false
	c.CastShadow = false
	return c
end

-- The server said yes: gold coins arc from the panel's button to the gate's lintel.
local function paid(model: Model, from: Vector2, _action: string)
	local v = views[model:GetAttribute("GateId")]
	if not v or FxPool.reduced() then
		return
	end
	local camera = workspace.CurrentCamera
	local ray = camera:ScreenPointToRay(from.X, from.Y)
	local start = ray.Origin + ray.Direction * 24
	local lintel = v.wall.Position + Vector3.new(0, v.wall.Size.Y / 2, 0)
	for i = 1, if FxPool.low() then TAP.coinsLow else TAP.coins do
		local coin = FxPool.part("gatecoin", newCoin)
		local side = Vector3.new((i - 3.5) * 0.4, 0, 0)
		coin.CFrame = CFrame.new(start)
		run(TAP.flight, function(k)
			local e = k * k
			coin.CFrame = CFrame.new(start:Lerp(lintel + side, e) + Vector3.new(0, math.sin(e * math.pi) * (1 + i * 0.3), 0)) * CFrame.Angles(0, k * 12, math.pi / 2)
		end, function()
			FxPool.free(coin)
		end)
	end
end
GatePanel.onTap = tapped
GatePanel.onPaid = paid

-- A repair at the last level: a pale ring and a white flash.
local function repair(id: string)
	local v = views[id]
	if not v then
		return
	end
	FxPool.tint(shown(v), WHITE, 0.3, 0.8)
	FxPool.ring(groundAt(v), 3, 10, 0.3, Color3.fromRGB(244, 236, 220), 0.08, 0)
end

-- The payer sees the gate answer as their last coin lands; everyone else at once.
local function fortified(id: string, by: Player?, repaired: boolean?)
	local function land()
		local v = views[id]
		if v and not FxPool.reduced() then
			local frac = math.clamp((v.model:GetAttribute("Hp") or 0) / math.max(1, v.model:GetAttribute("Max") or 1), 0, 1)
			v.fill.Size = UDim2.fromScale(0, 1)
			TweenService:Create(v.fill, TweenInfo.new(TAP.fill, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(frac, 1) }):Play()
		end
		if repaired then
			repair(id)
		else
			fortify(id)
		end
	end
	if by == player and not FxPool.reduced() then
		after(TAP.flight, land)
	else
		land()
	end
end

remotes:WaitForChild("GateHit").OnClientEvent:Connect(gateHit)
remotes:WaitForChild("Fortified").OnClientEvent:Connect(fortified)
remotes:WaitForChild("GateRebuilt").OnClientEvent:Connect(rebuild)
remotes:WaitForChild("GateBroken").OnClientEvent:Connect(gateBreak)

FxPool.effects.gateHit = gateHit
FxPool.effects.gateBreak = gateBreak
FxPool.effects.fortify = fortify
FxPool.effects.rebuild = rebuild

local function watch(match: Instance)
	local folder = match:WaitForChild("Gates")
	folder.ChildAdded:Connect(function(m)
		task.spawn(build, m)
	end)
	for _, m in folder:GetChildren() do
		task.spawn(build, m)
	end
end
watch(workspace:WaitForChild("Match"))
