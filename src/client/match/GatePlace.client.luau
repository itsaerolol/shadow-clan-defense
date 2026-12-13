-- Placing a gate on the road (gate-system-spec 5). A GATE button beside the hotbar opens a ghost at
-- the spot most of your ninjas reach. A tap (or the cursor) moves it, two nudge buttons slide it,
-- PLACE sends the ground point. The server snaps and decides (Match/GateRequests); the ghost only
-- runs the same rules (shared/GateRules) to colour itself.
-- World taps and clicks come from Deploy, which owns input: it calls Ui.hooks.gateTap and
-- gateConfirm while the state "gatePlacing" is on.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local GateRoster = require(ReplicatedStorage.Shared.GateRoster)
local GateRules = require(ReplicatedStorage.Shared.GateRules)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Road = require(ReplicatedStorage.Shared.Road)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Units = require(ReplicatedStorage.Shared.Units)
local Ui = require(script.Parent.Parent.Core.Ui)
local GatePanel = require(script.Parent.Parent.Parent:WaitForChild("UI"):WaitForChild("panels"):WaitForChild("GatePanel"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local G = Config.GATES
local T = Ui.T
local BUTTON, CLUSTER = Config.UI.gateButton, Config.UI.gatePlace
local LIVE = { Vote = true, Wave = true, Break = true }
local JADE = Color3.fromRGB(90, 230, 160)
local PALE_GOLD = Color3.fromRGB(255, 220, 130)
local ROW = GateRoster.get(GateRoster.STARTER)

local function live(): boolean
	return player:GetAttribute("Scene") == "Match" and LIVE[workspace:GetAttribute("MatchState") or ""] == true
		and workspace:GetAttribute("GateMode") == "placed"
end

local function coins(): number
	return player:GetAttribute("Coins") or 0
end

local function price(): number
	return if player:GetAttribute("FreeGate") ~= false then 0 else ROW.cost
end

local function posts(): number
	return player:GetAttribute("GatePosts") or G.posts
end

local function groundY(): number
	return workspace:GetAttribute("GroundY") or 0
end

local function onGround(v: Vector3): Vector3
	return Vector3.new(v.X, groundY(), v.Z)
end

local lanes: any, lanesFor: string? = nil, nil
local function mapLanes(): any
	local id = workspace:GetAttribute("MapId")
	id = if id and Maps.row(id) then id else Maps.first
	if lanesFor ~= id then
		lanes, lanesFor = Maps.lanes(Maps.data(id :: string)), id :: string
	end
	return lanes
end

local function matchFolder(name: string): { Instance }
	local match = workspace:FindFirstChild("Match")
	local f = match and match:FindFirstChild(name)
	return if f then f:GetChildren() else {}
end

-- The gates down, as GateRules reads them, and how many are mine.
local function gateList(): ({ any }, number)
	local out, mine = {}, 0
	for _, m in matchFolder("Gates") do
		local d, ids = m:GetAttribute("D"), m:GetAttribute("Lanes")
		if d and ids and m:IsA("Model") then
			local set = {}
			for _, id in string.split(ids, ",") do
				set[id] = true
			end
			table.insert(out, { d = d, lanes = set, pos = m:GetPivot().Position })
			if m:GetAttribute("Owner") == player.UserId then
				mine += 1
			end
		end
	end
	return out, mine
end

local function full(list: { any }, mine: number): boolean
	return mine >= posts() or #list >= G.fieldCap
end

-- My ninjas on the field, with their reach.
local function units(): { any }
	local out = {}
	for _, m in matchFolder("Towers") do
		if m:IsA("Model") and m:GetAttribute("Owner") == player.UserId and not m:GetAttribute("Sold") then
			local def = Units.get(m:GetAttribute("UnitId"))
			local range = m:GetAttribute("Range") or (def and def.levels[1].range) or 0
			table.insert(out, { pos = m:GetPivot().Position, range = range })
		end
	end
	return out
end

-- ── The GATE button, beside the hotbar ─────────────────────────────────────
local hud = Ui.layer("Hud", "Match")
local hotbar = hud:WaitForChild("Hotbar") :: Frame

local button = Ui.button(hotbar, "", T.button.steel[1], T.button.steel[2], { Name = "GateButton", AnchorPoint = Vector2.new(0, 1), Visible = false })
local buttonMark = Ui.mark(button, "Gate", 28, Ui.WHITE, { AnchorPoint = Vector2.new(0.5, 0), ZIndex = 4 })
local buttonName = Ui.text(button, { Name = "Word", Font = Ui.DISPLAY, Text = Strings["gate.button"], TextSize = 18, Size = UDim2.new(1, 0, 0, 20), ZIndex = 4 })
local buttonPrice = Ui.text(button, { Name = "Price", Font = Ui.DISPLAY, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -3), Size = UDim2.new(1, 0, 0, 18), ZIndex = 4 })
local buttonCount = Ui.text(button, { Name = "Posts", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -2), Size = UDim2.new(1, 8, 0, 14), TextSize = 13, ZIndex = 4 })
for _, label in { buttonName, buttonPrice, buttonCount } do
	Ui.stroke(label, Ui.INK, 2)
end
GatePanel.avoid(button)

-- ── The placing cluster (10.2) ─────────────────────────────────────────────
local cluster = Ui.new("Frame", {
	Name = "GateCluster",
	Size = UDim2.fromOffset(CLUSTER.place[1], CLUSTER.nudge + CLUSTER.place[2] + CLUSTER.nudge + 2 * CLUSTER.gap),
	AnchorPoint = Vector2.new(1, 0.5),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = hud,
})
local function side(name: string, text: string, x: number): TextButton
	return Ui.button(cluster, text, T.button.steel[1], T.button.steel[2], {
		Name = name,
		Size = UDim2.fromOffset(CLUSTER.nudge, CLUSTER.nudge),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -x, 0, 0),
		TextSize = 26,
	})
end
local backBtn = side("Back", "<", CLUSTER.nudge + 6)
local onBtn = side("On", ">", 0)
local placeBtn = Ui.button(cluster, Strings["gate.place"], T.button.go[1], T.button.go[2], {
	Name = "Place",
	Size = UDim2.fromOffset(CLUSTER.place[1], CLUSTER.place[2]),
	Position = UDim2.fromOffset(0, CLUSTER.nudge + CLUSTER.gap),
	TextSize = 22,
})
local cancelBtn = Ui.button(cluster, "X", T.button.danger[1], T.button.danger[2], {
	Name = "Cancel",
	Size = UDim2.fromOffset(CLUSTER.nudge, CLUSTER.nudge),
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.fromScale(1, 1),
	TextSize = 26,
})
local hint = Ui.text(hud, {
	Name = "GateHint",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -160),
	Size = UDim2.fromOffset(460, 28),
	TextSize = 15,
	BackgroundColor3 = Ui.INK,
	BackgroundTransparency = 0.35,
	Text = `LMB  {Strings["gate.hint.place"]}      A D  {Strings["gate.hint.slide"]}      Q  {Strings["gate.hint.cancel"]}`,
	Visible = false,
})
Ui.corner(hint, 8)

local function layout()
	local compact = Ui.compact()
	local s = if compact then BUTTON.compact else BUTTON.regular
	button.Size = UDim2.fromOffset(s, s)
	button.Position = UDim2.new(1, if compact then BUTTON.gap.compact else BUTTON.gap.regular, 1, 0)
	buttonName.Visible = not compact
	buttonMark.Size = UDim2.fromOffset(if compact then 22 else 28, if compact then 22 else 28)
	buttonMark.Position = UDim2.new(0.5, 0, 0, if compact then 5 else 12)
	buttonName.Position = UDim2.fromOffset(0, 46)
	buttonPrice.TextSize = if compact then 14 else 18
	cluster.Position = UDim2.new(1, -(if compact then CLUSTER.inset.compact else CLUSTER.inset.regular), 0.45, 0)
end
layout()
Ui.onLayout(layout)

-- ── The ghost ──────────────────────────────────────────────────────────────
-- { folder, ghost, highlight, strip, anchor, chipText, rings, lane, d, far, code, busy, mouse }
local session: any = nil

local function flatPart(parent: Instance, size: Vector3, color: Color3, transparency: number): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	p.Transparency = transparency
	p.Size = size
	p.Parent = parent
	return p
end

-- The band behind a gate line where oni stand while they hit it.
local function placeStrip(p: Part, lane: any, d: number)
	local pos, dir = Road.pose(lane, math.max(0, d - G.queue.length / 2))
	local at = onGround(pos) + Vector3.new(0, 0.25, 0)
	p.CFrame = CFrame.lookAt(at, at + dir)
end

local function laneById(id: string): any
	for _, l in mapLanes() do
		if l.id == id then
			return l
		end
	end
	return nil
end

local function reasonShort(code: string): string
	return Strings["gate.short." .. code] or code
end

local function evaluate()
	if not session then
		return
	end
	local list, mine = gateList()
	local code, spot = GateRules.check(mapLanes(), session.lane, session.d, list)
	if not code and full(list, mine) then
		code = "NO_POSTS"
	end
	if not code and coins() < price() then
		code = "NO_COINS"
	end
	if session.far then
		code = "FAR"
	end
	session.code, session.pos = code, onGround(spot.pos)

	local at = session.pos
	session.ghost:PivotTo(CFrame.lookAt(at, at - spot.dir))
	session.highlight.FillColor = if code then Ui.RED else JADE
	session.highlight.OutlineColor = session.highlight.FillColor
	placeStrip(session.strip, spot.lane, spot.d)
	session.anchor.Position = at + Vector3.new(0, 9, 0)

	local reach = GateRules.reach(spot, units())
	for i, ring in session.rings do
		local u = reach[i]
		ring.Transparency = if u then 0.45 else 1
		if u then
			ring.CFrame = CFrame.new(u.pos.X, groundY() + 0.15, u.pos.Z) * CFrame.Angles(0, 0, math.pi / 2)
		end
	end
	session.chipText.Text = if code then reasonShort(code) else Strings["gate.reach"]:format(#reach)
	session.chipText.TextColor3 = if code or #reach == 0 then Color3.fromRGB(255, 110, 110) else Ui.WHITE
	placeBtn.Text = if session.busy then "..." elseif code then reasonShort(code) else Strings["gate.place"]
	placeBtn.TextSize = if code then 17 else 22
	Ui.dimButton(placeBtn, code ~= nil)
end

local function moveTo(pos: Vector3)
	if not session then
		return
	end
	local _, spot = GateRules.spot(mapLanes(), pos, (gateList()))
	session.far = spot == nil
	if spot then
		session.lane, session.d = spot.lane, spot.d
	end
	evaluate()
end

local function nudge(sign: number)
	if not session then
		return
	end
	session.far = false
	session.d = math.clamp(session.d + sign * G.nudge, 0, math.floor(session.lane.total))
	evaluate()
end

local function stop()
	if not session then
		return
	end
	session.folder:Destroy()
	session = nil
	cluster.Visible, hint.Visible = false, false
	Ui.setState("gatePlacing", false)
	Ui.setState("placing", false)
end

local function start()
	if session then
		stop()
		return
	end
	if not live() then
		return
	end
	local list, mine = gateList()
	if full(list, mine) then
		Ui.toast(Strings["gate.err.NO_POSTS"])
		return
	end
	local template = ReplicatedStorage:FindFirstChild("GateGhost")
	local spot = GateRules.best(mapLanes(), list, units())
	if not (template and spot) then
		return
	end
	Ui.audio.play("hotbarSelect")
	GatePanel.close()
	Ui.setState("gatePlacing", true) -- Deploy drops its ninja ghost and panel
	Ui.setState("placing", true) -- the HUD makes room

	local folder = Instance.new("Folder")
	folder.Name = "PlacingGate"
	folder.Parent = workspace
	local ghost = template:Clone()
	for _, d in ghost:GetDescendants() do
		if d:IsA("BasePart") then
			d.Transparency = math.max(d.Transparency, 0.5)
		end
	end
	local highlight = Ui.new("Highlight", { FillTransparency = 0.5, OutlineTransparency = 0.4, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Parent = ghost })
	ghost.Parent = folder

	-- Every gate down shows where its own queue stands.
	for _, g in list do
		local id = next(g.lanes)
		local lane = id and laneById(id)
		if lane then
			placeStrip(flatPart(folder, Vector3.new(G.queue.width, 0.1, G.queue.length), PALE_GOLD, 0.75), lane, g.d)
		end
	end
	local strip = flatPart(folder, Vector3.new(G.queue.width, 0.1, G.queue.length), PALE_GOLD, 0.55)
	local rings = {}
	for i = 1, G.reachRings do
		rings[i] = flatPart(folder, Vector3.new(0.1, 5, 5), T.color.GOLD, 1)
		rings[i].Shape = Enum.PartType.Cylinder
	end
	local anchor = flatPart(folder, Vector3.new(0.2, 0.2, 0.2), PALE_GOLD, 1)
	local chip = Ui.new("BillboardGui", { Name = "ReachChip", Size = UDim2.fromOffset(132, 28), AlwaysOnTop = true, LightInfluence = 0, Adornee = anchor, Parent = anchor })
	local back = Ui.new("Frame", { Size = UDim2.fromOffset(132, 28), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.2, Parent = chip })
	Ui.corner(back, 8)
	local chipText = Ui.text(back, { Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 17 })
	Ui.billboardScale(chip, 132, 28)

	session = { folder = folder, ghost = ghost, highlight = highlight, strip = strip, anchor = anchor, chipText = chipText, rings = rings, lane = spot.lane, d = spot.d, far = false, busy = false, mouse = UserInputService:GetMouseLocation() }
	cluster.Visible = Ui.input() ~= "Mouse"
	hint.Visible = Ui.input() == "Mouse"
	evaluate()
end

local function confirm()
	local s = session
	if not s or s.busy then
		return
	end
	if s.code then
		Ui.toast(if s.code == "NO_COINS" then "Short on coins" else Strings["gate.err." .. s.code] or s.code)
		return
	end
	s.busy = true
	evaluate()
	local reply = remotes:WaitForChild("PlaceGate"):InvokeServer(1, s.pos)
	s.busy = false
	if type(reply) == "table" and reply.ok then
		Ui.audio.play("place", s.pos)
		if session == s then
			stop()
		end
	else
		Ui.toast(type(reply) == "table" and reply.text or "Can't place here")
		evaluate()
	end
end

button.Activated:Connect(start)
placeBtn.Activated:Connect(confirm)
cancelBtn.Activated:Connect(stop)

-- One nudge on press, then it repeats while the button is held.
local function holdable(b: TextButton, sign: number)
	local token = 0
	b.MouseButton1Down:Connect(function()
		token += 1
		local mine = token
		nudge(sign)
		task.wait(0.35)
		while mine == token and session do
			nudge(sign)
			task.wait(G.nudgeRepeat)
		end
	end)
	local function release()
		token += 1
	end
	b.MouseButton1Up:Connect(release)
	b.MouseLeave:Connect(release)
end
holdable(backBtn, -1)
holdable(onBtn, 1)

UserInputService.InputBegan:Connect(function(input, processed)
	if session and (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB) then
		stop()
		return
	end
	if processed or input.UserInputType ~= Enum.UserInputType.Keyboard or player:GetAttribute("Scene") ~= "Match" then
		return
	end
	if input.KeyCode == Enum.KeyCode.Six then
		start()
	elseif session then
		if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.X then
			stop()
		elseif input.KeyCode == Enum.KeyCode.A then
			nudge(-1)
		elseif input.KeyCode == Enum.KeyCode.D then
			nudge(1)
		elseif input.KeyCode == Enum.KeyCode.E then
			confirm()
		end
	end
end)

-- Mouse: the ghost follows the cursor when the cursor moves, so a nudge stays until then.
RunService.RenderStepped:Connect(function()
	if not session or Ui.input() ~= "Mouse" then
		return
	end
	local m = UserInputService:GetMouseLocation()
	if m == session.mouse then
		return
	end
	session.mouse = m
	local ray = camera:ViewportPointToRay(m.X, m.Y)
	if ray.Direction.Y < -1e-3 then
		moveTo(ray.Origin + ray.Direction * ((groundY() - ray.Origin.Y) / ray.Direction.Y))
	end
end)

-- Deploy's world tap while the ghost is out (screen point, AbsolutePosition space).
Ui.hooks.gateTap = function(p: Vector2)
	local ray = camera:ScreenPointToRay(p.X, p.Y)
	if session and ray.Direction.Y < -1e-3 then
		moveTo(ray.Origin + ray.Direction * ((groundY() - ray.Origin.Y) / ray.Direction.Y))
	end
	return if session then { session.lane.id, session.d, session.code or "ok" } else false
end
Ui.hooks.gateConfirm = confirm

-- Studio checks (DevClient "gatePlace"): "start", "back", "on", "place", "cancel", "state".
Ui.hooks.gatePlace = function(op: string): any
	if op == "start" then
		start()
	elseif op == "back" then
		nudge(-1)
	elseif op == "on" then
		nudge(1)
	elseif op == "place" then
		confirm()
	elseif op == "cancel" then
		stop()
	end
	return {
		open = session ~= nil,
		lane = session and session.lane.id,
		d = session and session.d,
		code = session and session.code,
		chip = session and session.chipText.Text,
		button = { button.Visible, buttonPrice.Text, buttonCount.Text, button.AbsolutePosition.X, button.AbsolutePosition.Y, button.AbsoluteSize.X },
		place = { placeBtn.Text, placeBtn.AbsoluteSize.X, placeBtn.AbsoluteSize.Y },
	}
end

Ui.onState(function(key: string, value: any)
	if (key == "gatePlacing" and not value) or (key == "modal" and value) then
		stop()
	end
end)

-- The button and the ghost follow the match: coins, posts, the state and other players' gates.
local function refresh()
	local on = live()
	button.Visible = on
	if not on then
		stop()
		return
	end
	local list, mine = gateList()
	local cost = price()
	buttonPrice.Text = if cost == 0 then Strings["gate.free"] else tostring(cost)
	buttonPrice.TextColor3 = if cost == 0 then Ui.GOLD elseif coins() < cost then Color3.fromRGB(255, 110, 110) else Ui.WHITE
	buttonCount.Text = Strings["gate.count"]:format(mine, posts())
	buttonCount.TextColor3 = if mine >= posts() then Color3.fromRGB(255, 110, 110) elseif mine == posts() - 1 then PALE_GOLD else Ui.WHITE
	Ui.dimButton(button, full(list, mine))
	evaluate()
end
task.spawn(function()
	while true do
		refresh()
		task.wait(0.25)
	end
end)
