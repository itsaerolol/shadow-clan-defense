-- Gate bars and gate effects (m2-spec §12, ui-system 2.8, world-pass 3.5.1 and 3.5.3). The tap
-- panel is UI/panels/GatePanel.
-- Bar: billboard 120 x 14 over each gate with the fill, "HP / max" and fortify level pips. It is
-- always shown: the hammer at its left end says the gate can be tapped, and turns gold when the
-- player can pay for the next action.
local CollectionService = game:GetService("CollectionService")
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

local views = {} -- [gateId] = { model, wall, bar, fill, grad, text, pips, hammer, hurt, rest }
local coachFor: (Instance) -> () -- the one time hint, set up below
local hurtFor: (any) -> () -- the hurt pose (world-pass 3.5), set up below
local settle: (any) -> () -- sets that pose again over a shake that put older poses back

-- Each door with its bands, the hinge it turns on and the way that opens it toward the shrine,
-- plus the main roof's lowest eave, all as the server built them.
type Door = { door: BasePart, parts: { BasePart }, base: { CFrame }, hinge: CFrame, sign: number }
local function restPose(model: Model, wall: BasePart): { doors: { Door }, eave: BasePart?, eaveBase: CFrame? }
	local standing = model:WaitForChild("Standing")
	local all = standing:GetChildren()
	local shrine = workspace:FindFirstChild("Match") and workspace.Match:FindFirstChild("Shrine")
	local into = if shrine then shrine.Position - wall.Position else -wall.CFrame.LookVector
	into = Vector3.new(into.X, 0, into.Z)
	local doors = {}
	for _, d in all do
		if d.Name == "Door" and d:IsA("BasePart") then
			local parts, base = { d }, { d.CFrame }
			for _, b in all do
				if (b.Name == "Band" or b.Name == "Band2") and b:IsA("BasePart") then
					local o = d.CFrame:PointToObjectSpace(b.Position)
					if math.abs(o.X) < 0.2 and math.abs(o.Z) < 0.4 then
						table.insert(parts, b)
						table.insert(base, b.CFrame)
					end
				end
			end
			local sx = if wall.CFrame:PointToObjectSpace(d.Position).X > 0 then 1 else -1
			local hinge = d.CFrame * CFrame.new(sx * d.Size.X / 2, 0, 0)
			local test = (hinge * CFrame.Angles(0, math.rad(30), 0) * hinge:Inverse() * d.CFrame).Position
			table.insert(doors, { door = d, parts = parts, base = base, hinge = hinge, sign = if (test - d.Position):Dot(into) < 0 then -1 else 1 })
		end
	end
	table.sort(doors, function(a, b)
		return wall.CFrame:PointToObjectSpace(a.door.Position).X < wall.CFrame:PointToObjectSpace(b.door.Position).X
	end)
	local eave: BasePart? = nil
	for _, e in all do
		if e.Name == "Eave" and e:IsA("BasePart") and (not eave or e.Position.Y < eave.Position.Y) then
			eave = e
		end
	end
	return { doors = doors, eave = eave, eaveBase = eave and eave.CFrame }
end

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
		hurt = 0,
		rest = restPose(model, wall),
	}
	-- The waits above can outlast the map: a stale gate must not take the new one's id.
	if not model:IsDescendantOf(workspace) then
		bar:Destroy()
		return
	end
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
		hurtFor(v)
	end)
	refresh()
	hurtFor(v)
end

-- The hammer: gold while the player can pay for the next action, with one pulse every 2 s
-- (Reduce motion: gold, no pulse).
local LIVE = { Vote = true, Wave = true, Break = true }
local wispAt = 0
RunService.Heartbeat:Connect(function()
	if os.clock() - wispAt >= 3 then
		wispAt = os.clock()
		if not FxPool.low() and not FxPool.reduced() then
			for _, v in views do
				if v.hurt > 0 then
					FxPool.emit("smoke", CFrame.new(v.wall.Position + Vector3.new(0, 0.6, 0)), 2, {
						Color = FxPool.cs(Color3.fromRGB(210, 200, 180)), Size = FxPool.ns(0.6, 1.4, 0), Speed = NumberRange.new(0.5, 1.5),
						Acceleration = Vector3.new(0, -2, 0), Lifetime = NumberRange.new(1, 1.4),
					})
				end
			end
		end
	end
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
	if player:GetAttribute("TutorialStep") then
		return -- the tutorial is saying it (Tutorial.client)
	end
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
		settle(v)
	end)
end

-- Copies of parts the server has just hidden, for the break animation.
local function ghost(p: BasePart): BasePart
	local c = p:Clone()
	for _, ch in c:GetChildren() do
		ch:Destroy()
	end
	for _, tag in c:GetTags() do
		c:RemoveTag(tag) -- a banner's copy is not the runner's to move
	end
	c.Transparency = 0
	c.Anchored = true
	c.CanCollide = false
	c.CanQuery = false
	c.CanTouch = false
	c.Parent = FxPool.folder
	return c
end

-- Hurt (world-pass 3.5): under 50% HP one door leaf hangs 4 degrees open; under 25% both do and
-- the low eave drops 0.3. Low detail and Reduce motion keep the doors (Reduce motion sets them at
-- once). A repair swings them back in 200 ms.
local HURT_DEG = 4
local function hurtPose(v, level: number, k: number)
	for i, d in v.rest.doors do
		local open = (level >= 2 or (level == 1 and i == 1))
		local from = d.door:GetAttribute("HurtNow") or 0
		local to = if open then 1 else 0
		local w = from + (to - from) * k
		local r = d.hinge * CFrame.Angles(0, math.rad(HURT_DEG) * d.sign * w, 0) * d.hinge:Inverse()
		for j, p in d.parts do
			p.CFrame = r * d.base[j]
		end
		if k >= 1 then
			d.door:SetAttribute("HurtNow", to)
		end
	end
	local eave = v.rest.eave
	if eave and v.rest.eaveBase then
		local drop = if level >= 2 then 0.3 else 0
		local from = eave:GetAttribute("HurtNow") or 0
		local now = from + (drop - from) * k
		eave.CFrame = v.rest.eaveBase - Vector3.new(0, if FxPool.low() or FxPool.reduced() then 0 else now, 0)
		if k >= 1 then
			eave:SetAttribute("HurtNow", drop)
		end
	end
end

settle = function(v)
	hurtPose(v, v.hurt, 1)
end

hurtFor = function(v)
	local hp, max = v.model:GetAttribute("Hp") or 0, math.max(v.model:GetAttribute("Max") or 1, 1)
	local frac = if v.model:GetAttribute("Broken") then 1 else hp / max
	local level = if frac < 0.25 then 2 elseif frac < 0.5 then 1 else 0
	if level == v.hurt then
		return
	end
	v.hurt = level
	if FxPool.reduced() then
		hurtPose(v, level, 1)
	else
		run(0.2, function(k)
			hurtPose(v, level, k)
		end)
	end
end

-- Gate break: doors swing 70 degrees inward, a big dust wall at 100, banners drop at 300,
-- 16 splinters. Hold to 900, gone by 1,000. No ridge tilt: the server hides the roof in the
-- same frame, so a tilting ridge would float (A67).
-- Reduce motion: what stood fades out over 300 ms and the rubble fades in. Nothing moves.
local function gateBreakStill(v)
	local standing = v.model:FindFirstChild("Standing")
	local level = v.model:GetAttribute("Level") or 0
	local copies = {}
	local list = {}
	for _, p in (standing and standing:GetChildren() or {}) do
		local l = p:GetAttribute("FortifyLevel")
		if p:IsA("BasePart") and (l == nil or level >= l) then
			table.insert(list, p)
		end
	end
	table.sort(list, function(a, b)
		return a.Size.Magnitude > b.Size.Magnitude
	end)
	for i = 1, math.min(24, #list) do
		table.insert(copies, ghost(list[i]))
	end
	local rubble = {}
	for _, p in (v.model:FindFirstChild("Rubble") or Instance.new("Folder")):GetChildren() do
		if p:IsA("BasePart") then
			table.insert(rubble, p)
		end
	end
	run(0.3, function(k)
		for _, c in copies do
			c.Transparency = k
		end
		for _, p in rubble do
			p.LocalTransparencyModifier = 1 - k
		end
	end, function()
		for _, c in copies do
			c:Destroy()
		end
		for _, p in rubble do
			p.LocalTransparencyModifier = 0
		end
	end)
end

local function gateBreak(id: string)
	local v = views[id]
	if not v then
		return
	end
	if FxPool.reduced() then
		gateBreakStill(v)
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
	-- New (world-pass 3.5): the roof splits at the ridge and each half slides out and down, the
	-- towers sink and lean. Low detail keeps the towers and skips the roof slide.
	local towerLean = math.rad(6)
	for _, p in (standing and standing:GetChildren() or {}) do
		if p:IsA("BasePart") and wasShown(p) then
			local o = v.wall.CFrame:PointToObjectSpace(p.Position)
			if (p.Name == "Roof" or p.Name == "Roof2" or p.Name == "Ridge" or p.Name == "Eave" or p.Name == "GoldCap") and not FxPool.low() then
				local c = ghost(p)
				table.insert(copies, c)
				local out = v.wall.CFrame:VectorToWorldSpace(Vector3.new(0, 0, if math.abs(o.Z) < 0.3 then 0 else math.sign(o.Z)))
				local from = p.CFrame
				local tip = if o.Z > 0.3 then -1 elseif o.Z < -0.3 then 1 else 0
				run(0.55, function(k)
					local e = k * k
					c.CFrame = (from + out * 1.5 * e - Vector3.new(0, 3 * e, 0)) * CFrame.Angles(math.rad(14) * tip * e, 0, 0)
				end)
			elseif p.Name == "Tower" then
				local c = ghost(p)
				table.insert(copies, c)
				local from = p.CFrame
				local side = if o.X > 0 then -1 else 1
				run(0.45, function(k)
					local e = 1 - (1 - k) ^ 2
					local foot = from * CFrame.new(0, -p.Size.Y / 2, 0)
					c.CFrame = foot * CFrame.Angles(0, 0, towerLean * side * e) * CFrame.new(0, p.Size.Y / 2 - 2 * e, 0)
				end)
			end
		end
	end
	-- Rubble rises 0.5 into place from 500 ms.
	local rubble = v.model:FindFirstChild("Rubble")
	local rubbleBase = {}
	for _, p in (rubble and rubble:GetChildren() or {}) do
		if p:IsA("BasePart") then
			rubbleBase[p] = p.CFrame
			p.CFrame = p.CFrame - Vector3.new(0, 0.5, 0)
		end
	end
	after(0.5, function()
		run(0.4, function(k)
			local e = 1 - (1 - k) ^ 3
			for p, cf in rubbleBase do
				p.CFrame = cf - Vector3.new(0, 0.5 * (1 - e), 0)
			end
		end)
	end)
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

-- Each level's own way in (world-pass 3.5). Low detail: the pop. Reduce motion: a 200 ms fade.
local function backOut(k: number): number
	local c1, c3 = 1.70158, 2.70158
	return 1 + c3 * (k - 1) ^ 3 + c1 * (k - 1) ^ 2
end

local function pop(pieces: { BasePart })
	local sizes = {}
	for i, p in pieces do
		sizes[i] = p.Size
	end
	run(0.2, function(k)
		local e = backOut(k)
		for i, p in pieces do
			p.Size = sizes[i] * (0.6 + 0.4 * e)
		end
	end, function()
		for i, p in pieces do
			p.Size = sizes[i]
		end
	end)
end

-- Moves each piece by fn(k, rest) over `dur`, then puts it back exactly.
local function play(pieces: { BasePart }, dur: number, fn: (number, BasePart, CFrame, Vector3) -> ())
	local cf, size = {}, {}
	for i, p in pieces do
		cf[i], size[i] = p.CFrame, p.Size
	end
	run(dur, function(k)
		for i, p in pieces do
			fn(k, p, cf[i], size[i])
		end
	end, function()
		for i, p in pieces do
			p.CFrame, p.Size = cf[i], size[i]
		end
	end)
end

local function signature(v, level: number, pieces: { BasePart })
	if #pieces == 0 then
		return
	end
	if FxPool.reduced() then
		run(0.2, function(k)
			for _, p in pieces do
				p.LocalTransparencyModifier = 1 - k
			end
		end)
		return
	end
	if FxPool.low() then
		pop(pieces)
		return
	end
	local wallCf = v.wall.CFrame
	if level == 1 then
		-- Corner plates slam in from 1.5 studs out, 2 white sparks each.
		play(pieces, 0.12, function(k, p, rest)
			local out = wallCf:VectorToWorldSpace(Vector3.new(math.sign(wallCf:PointToObjectSpace(rest.Position).X), 0, 0))
			p.CFrame = rest + out * 1.5 * (1 - k * k)
		end)
		after(0.12, function()
			for _, p in pieces do
				emit("spark", CFrame.new(p.Position), 2)
			end
		end)
	elseif level == 2 then
		-- Each band wipes on from the hinge side, 40 ms apart.
		for i, p in pieces do
			local side = math.sign(wallCf:PointToObjectSpace(p.Position).X)
			p.LocalTransparencyModifier = 1
			after((i - 1) * 0.04, function()
				p.LocalTransparencyModifier = 0
				play({ p }, 0.16, function(k, q, rest, size)
					local w = math.max(k, 0.02)
					q.Size = Vector3.new(size.X * w, size.Y, size.Z)
					q.CFrame = rest * CFrame.new(side * size.X * (1 - w) / 2, 0, 0)
				end)
			end)
		end
	elseif level == 3 then
		-- The second roof drops from 4 studs up, lands with a dust ring and a 3 degree rock.
		local centre = Vector3.zero
		for _, p in pieces do
			centre += p.Position
		end
		centre /= #pieces
		play(pieces, 0.6, function(k, p, rest)
			local fall = math.clamp(k / 0.33, 0, 1)
			local rock = if k > 0.33 then math.rad(3) * math.sin((k - 0.33) / 0.67 * math.pi * 3) * (1 - (k - 0.33) / 0.67) else 0
			local pivot = CFrame.new(centre) * CFrame.fromAxisAngle(wallCf.LookVector, rock) * CFrame.new(-centre)
			p.CFrame = pivot * (rest + Vector3.new(0, 4 * (1 - fall * fall), 0))
		end)
		after(0.2, function()
			FxPool.ring(groundAt(v), 2, 8, 0.4, DUST, 0.06, 0)
			emit("smoke", CFrame.new(centre), 6, { Color = cs(DUST), Size = ns(0.8, 2, 0) })
		end)
	elseif level == 4 then
		-- Lanterns swing in on a 12 degree pendulum that dies over 1.2 s; the light fades up.
		for _, p in pieces do
			p:SetAttribute("Busy", true) -- the runner leaves it to this swing
			task.delay(1.2, function()
				p:SetAttribute("Busy", nil)
			end)
		end
		play(pieces, 1.2, function(k, p, rest)
			local a = math.rad(12) * math.cos(k * math.pi * 6) * (1 - k)
			local hinge = rest * CFrame.new(0, p.Size.Y / 2, 0)
			p.CFrame = hinge * CFrame.Angles(0, 0, a) * hinge:Inverse() * rest
		end)
		for _, p in pieces do
			local l = p:FindFirstChildOfClass("PointLight")
			if l then
				local b = tonumber(l:GetAttribute("Lit")) or l.Brightness -- steady value, not a flicker
				run(0.3, function(k)
					l.Brightness = b * k
				end, function()
					l.Brightness = b
				end)
			end
		end
	elseif level == 5 then
		-- Ridge caps spin once, gold bars flash white, banners sway three times wider for 1 s.
		local caps, bars = {}, {}
		for _, p in pieces do
			table.insert(if p.Name == "GoldCap" then caps else bars, p)
		end
		play(caps, 0.4, function(k, p, rest)
			p.CFrame = rest * CFrame.Angles(0, k * math.pi * 2, 0)
		end)
		FxPool.tint(bars, WHITE, 0.2)
		local standing = v.model:FindFirstChild("Standing")
		for _, b in (standing and standing:GetChildren() or {}) do
			if b:IsA("BasePart") and (b.Name == "Banner" or b.Name == "BannerBar" or b.Name == "GoldBar") then
				b:SetAttribute("Boost", 3)
				task.delay(1, function()
					b:SetAttribute("Boost", nil)
				end)
			end
		end
	else
		pop(pieces)
	end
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
		FxPool.tint(pieces, WHITE, 0.2)
		signature(v, level, pieces)
		after(0.6, function()
			settle(v) -- a band that wiped on mid repair went back to the hung door's old pose
		end)
		emit("gold", CFrame.new(v.wall.Position + Vector3.new(0, 2, 0)), 8, { Speed = NumberRange.new(10), Lifetime = NumberRange.new(0.4) })
	end)
end

-- Rebuild build-up (world-pass 3.5, W24): the real parts are hidden locally and copies rise into
-- place, bases first, roof last, banners unrolling. 800 ms, at most 30 copies; small pieces wait
-- hidden and appear when their group lands. Low detail: the flash only. Reduce motion: a fade.
local BUILD_UP = {
	{ t0 = 0, t1 = 0.2, how = "rise", names = { Base = true, BaseSlope = true, Joint = true }, copy = { Base = true, BaseSlope = true } },
	{ t0 = 0.15, t1 = 0.35, how = "rise", names = { Tower = true, CornerPlate = true, GateLantern = true }, copy = { Tower = true } },
	{ t0 = 0.3, t1 = 0.5, how = "shut", names = { Door = true, Band = true, Band2 = true }, copy = { Door = true } },
	{ t0 = 0.45, t1 = 0.6, how = "drop", names = { Wall = true, Roof = true, Ridge = true, Eave = true, Roof2 = true, GoldCap = true }, copy = { Wall = true, Roof = true, Roof2 = true, Ridge = true } },
	{ t0 = 0.55, t1 = 0.8, how = "unroll", names = { Banner = true, BannerBar = true, GoldBar = true }, copy = { Banner = true } },
}

local function buildUp(v)
	local parts = shown(v)
	if FxPool.reduced() then
		run(0.3, function(k)
			for _, p in parts do
				p.LocalTransparencyModifier = 1 - k
			end
		end)
		return
	end
	local doors = {}
	for _, d in v.rest.doors do
		doors[d.door] = d
	end
	local copies = 0
	for _, step in BUILD_UP do
		local mine, made = {}, {}
		for _, p in parts do
			if step.names[p.Name] then
				p.LocalTransparencyModifier = 1
				table.insert(mine, p)
			end
		end
		for _, p in mine do
			if not step.copy[p.Name] or copies >= 30 then
				continue
			end
			copies += 1
			local c = ghost(p)
			table.insert(made, c)
			local rest, size = p.CFrame, p.Size
			c.LocalTransparencyModifier = 1
			after(step.t0, function()
				c.LocalTransparencyModifier = 0
				run(step.t1 - step.t0, function(k)
					if step.how == "rise" then
						local e = 1 - (1 - k) ^ 3
						c.CFrame = rest - Vector3.new(0, size.Y * (1 - e), 0)
					elseif step.how == "shut" then
						local d = doors[p]
						local e = 1 - (1 - k) ^ 3
						c.CFrame = if d then d.hinge * CFrame.Angles(0, math.rad(70) * d.sign * (1 - e), 0) * d.hinge:Inverse() * rest else rest
					elseif step.how == "drop" then
						c.CFrame = rest + Vector3.new(0, 2 * (1 - backOut(k)), 0)
					else -- unroll from the top edge down
						local h = math.max(size.Y * k, 0.05)
						c.Size = Vector3.new(size.X, h, size.Z)
						c.CFrame = rest * CFrame.new(0, (size.Y - h) / 2, 0)
					end
				end)
			end)
		end
		after(step.t1, function()
			for _, p in mine do
				p.LocalTransparencyModifier = 0
			end
			for _, c in made do
				c:Destroy()
			end
		end)
	end
end

-- Rebuild: the gate stands again with a white flash, a dust puff and a pale ring.
local function rebuild(id: string)
	local v = views[id]
	if not v then
		return
	end
	if not FxPool.low() then
		buildUp(v)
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
	-- Banners and lanterns belong to the Ambient runner; writing them here would fight it.
	local function swaying(p: Instance): boolean
		local a: Instance? = p
		while a and a ~= model do
			if CollectionService:HasTag(a, "Ambient") then
				return true
			end
			a = a.Parent
		end
		return false
	end
	local saved = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 and not swaying(p) then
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
		settle(v) -- a repair can land inside the shake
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

-- Map.build throws the Gates folder away and makes another, so the Match folder is watched.
local gates: Instance? = nil
local function watchGates(folder: Instance)
	if folder == gates then
		return
	end
	gates = folder
	table.clear(views) -- the old map's gates are gone, often under the same ids
	table.clear(lastHit)
	table.clear(shaking)
	folder.ChildAdded:Connect(function(m)
		task.spawn(build, m)
	end)
	folder.ChildRemoved:Connect(function(m) -- a recalled gate; ids are never reused in a match
		local id = m:GetAttribute("GateId")
		if id and views[id] and views[id].model == m then
			views[id] = nil
			lastHit[id] = nil
			shaking[id] = nil
		end
	end)
	for _, m in folder:GetChildren() do
		task.spawn(build, m)
	end
end
local function watch(match: Instance)
	match.ChildAdded:Connect(function(c)
		if c.Name == "Gates" then
			watchGates(c)
		end
	end)
	watchGates(match:WaitForChild("Gates"))
end
watch(workspace:WaitForChild("Match"))
