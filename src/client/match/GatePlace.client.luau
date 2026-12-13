-- The gate rack in the match hotbar and placing a gate on the road (gate-system-spec 5 and 10.1).
-- Regular screens show three gate cards right of the ninja cards. Phones have one flip button
-- beside the hotbar that swaps the ninja cards for the gate cards and back.
-- A card opens a ghost at the spot most of your ninjas reach. A tap (or the cursor) moves it, two
-- nudge buttons slide it, PLACE sends the rack slot and the ground point. The server snaps and
-- decides (Match/GateRequests); the ghost only runs the same rules (shared/GateRules).
-- World taps and clicks come from Deploy, which owns input: it calls Ui.hooks.gateTap and
-- gateConfirm while the state "gatePlacing" is on.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local GateLooks = require(ReplicatedStorage.Shared.GateLooks)
local GateRoster = require(ReplicatedStorage.Shared.GateRoster)
local GateRules = require(ReplicatedStorage.Shared.GateRules)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Road = require(ReplicatedStorage.Shared.Road)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Units = require(ReplicatedStorage.Shared.Units)
local Ui = require(script.Parent.Parent.Core.Ui)
local Prefs = require(script.Parent.Parent.Core.Prefs)
local ProfileView = require(script.Parent.Parent.Core.ProfileView)
local GatePanel = require(script.Parent.Parent.Parent:WaitForChild("UI"):WaitForChild("panels"):WaitForChild("GatePanel"))
local GatePortrait = require(script.Parent.Parent.Parent:WaitForChild("UI"):WaitForChild("kit"):WaitForChild("GatePortrait"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local G = Config.GATES
local T = Ui.T
local BUTTON, CLUSTER = Config.UI.gateButton, Config.UI.gatePlace
local LIVE = { Vote = true, Wave = true, Break = true }
local JADE = Color3.fromRGB(90, 230, 160)
local PALE_GOLD = Color3.fromRGB(255, 220, 130)
local SHORT_RED = Color3.fromRGB(255, 90, 90)
local KEYS = { [Enum.KeyCode.Six] = 1, [Enum.KeyCode.Seven] = 2, [Enum.KeyCode.Eight] = 3 }

-- The rack the server sent: { [slot] = { gateId, grade, stars } or false }.
local rack: { any } = { { gateId = GateRoster.STARTER, grade = 1, stars = 0 }, false, false }
local session: any = nil -- the ghost: see start()
local flipped = false -- phones: the hotbar shows gate cards
local coachUntil = 0

local function live(): boolean
	-- Not on the pre-battle screen: no ghost, no keys and no coach line over it.
	return player:GetAttribute("Scene") == "Match" and player:GetAttribute("Mustering") ~= true and LIVE[workspace:GetAttribute("MatchState") or ""] == true
		and workspace:GetAttribute("GateMode") == "placed"
end

local function coins(): number
	return player:GetAttribute("Coins") or 0
end

local function rowOf(slot: number): any
	local r = rack[slot]
	return if r then GateRoster.get(r.gateId) else nil
end

local function price(slot: number): number
	local row = rowOf(slot)
	return if player:GetAttribute("FreeGate") ~= false then 0 else row and row.cost or 0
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

-- ── Gate cards, the flip button and the gate chip (10.1) ───────────────────
local hud = Ui.layer("Hud", "Match")
local hotbar = hud:WaitForChild("Hotbar") :: Frame

local row = Ui.new("Frame", { Name = "GateCards", BackgroundTransparency = 1, Visible = false, Parent = hotbar })

local cards = {}
for slot = 1, G.rackSlots do
	local card = Ui.new("TextButton", { Name = `Gate{slot}`, Text = "", AutoButtonColor = false, BackgroundColor3 = Ui.WHITE, Parent = row }) :: TextButton
	Ui.corner(card, 10)
	local edge = Ui.stroke(card, Ui.LINE, 2.5, true) :: any
	local gradient = Ui.gradient(card, Color3.fromRGB(96, 96, 108), Color3.fromRGB(34, 34, 40)) :: any
	local art = Ui.new("Frame", { Name = "Art", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Parent = card })
	local pips = Ui.text(card, { Name = "Pips", Position = UDim2.fromOffset(6, 3), Size = UDim2.fromOffset(56, 14), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left })
	local key = Ui.text(card, { Name = "Key", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 3), Size = UDim2.fromOffset(26, 14), Text = `[{slot + 5}]`, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right })
	local name = Ui.text(card, { Name = "Name", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -22), Size = UDim2.new(1, -8, 0, 16), TextScaled = true })
	Ui.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 11, Parent = name })
	local cost = Ui.text(card, { Name = "Price", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -3), Size = UDim2.new(1, 0, 0, 18), Font = Ui.DISPLAY, TextSize = 16 })
	local why = Ui.text(card, { Name = "Why", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.new(1, -4, 0, 16), TextSize = 13, BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.3, Visible = false })
	Ui.motion.press(card)
	cards[slot] = { card = card, edge = edge, gradient = gradient, art = art, artFor = "", pips = pips, key = key, name = name, cost = cost, why = why }
end

local cardCount = Ui.text(row, { Name = "Count", Font = Ui.DISPLAY, TextSize = 18, AnchorPoint = Vector2.new(1, 0.5), Visible = false })

local flip = Ui.button(hotbar, "", T.button.steel[1], T.button.steel[2], { Name = "GateButton", AnchorPoint = Vector2.new(0, 1), Visible = false })
local flipCorner = flip:FindFirstChildOfClass("UICorner")
if flipCorner then
	flipCorner.CornerRadius = UDim.new(1, 0)
end
local flipGate = Ui.mark(flip, "Gate", 22, Ui.WHITE, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), ZIndex = 4 })
local flipNinja = Ui.mark(flip, "Ninja", 22, Ui.WHITE, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), ZIndex = 4, Visible = false })
local flipWord = Ui.text(flip, { Name = "Word", Font = Ui.DISPLAY, TextSize = 13, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.new(1, 8, 0, 14), ZIndex = 4 })
Ui.stroke(flipWord, Ui.INK, 2)
GatePanel.avoid(flip)

local chip = Ui.new("Frame", { Name = "GateChip", BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.35, Visible = false, Parent = hotbar })
Ui.corner(chip, 8)
Ui.mark(chip, "Gate", 16, Ui.WHITE, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0) })
local chipCount = Ui.text(chip, { Name = "Count", Font = Ui.DISPLAY, TextSize = 15, Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -28, 1, 0) })

local function layoutCards()
	local compact = Ui.compact()
	local c, gap = if compact then 64 else BUTTON.regular, if compact then 6 else 10
	local top = if compact then 32 else 46 -- the cash row above the cards, as Deploy lays it out
	local ninjas = Config.HOTBAR_SLOTS * c + (Config.HOTBAR_SLOTS - 1) * gap
	row.Position = UDim2.fromOffset(if compact then 0 else ninjas + BUTTON.gap.regular, top)
	row.Size = UDim2.fromOffset(if compact then ninjas else G.rackSlots * c + (G.rackSlots - 1) * gap, c)
	for slot, x in cards do
		x.card.Size = UDim2.fromOffset(c, c)
		x.card.Position = UDim2.fromOffset((slot - 1) * (c + gap), if session and session.slot == slot then -6 else 0)
		x.art.Size = UDim2.fromOffset(if compact then 30 else 42, if compact then 30 else 42)
		x.art.Position = UDim2.new(0.5, 0, 0, if compact then 15 else 18)
		x.cost.TextSize = if compact then 15 else 17
		x.key.Visible = not compact and Ui.input() == "Mouse" and Prefs.get("keyHints")
	end
	cardCount.Position = UDim2.new(1, -8, 0.5, 0)
	cardCount.Size = UDim2.fromOffset(100, 24)
	cardCount.Visible = compact
	flip.Size = UDim2.fromOffset(BUTTON.compact, BUTTON.compact)
	flip.Position = UDim2.new(1, BUTTON.gap.compact, 1, 0)
	chip.Size = UDim2.fromOffset(if compact then 64 else 76, if compact then 24 else 28)
	chip.Position = UDim2.fromOffset(0, if compact then 2 else 3)
end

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
	Position = UDim2.new(0.5, 0, 1, -172),
	Size = UDim2.fromOffset(460, 28),
	TextSize = 15,
	BackgroundColor3 = Ui.INK,
	BackgroundTransparency = 0.35,
	Text = `LMB  {Strings["gate.hint.place"]}      A D  {Strings["gate.hint.slide"]}      Q  {Strings["gate.hint.cancel"]}`,
	Visible = false,
})
Ui.corner(hint, 8)

local function layout()
	layoutCards()
	cluster.Position = UDim2.new(1, -(if Ui.compact() then CLUSTER.inset.compact else CLUSTER.inset.regular), 0.45, 0)
end
layout()

-- ── The ghost ──────────────────────────────────────────────────────────────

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

-- Faint gold along the kerbs where a gate may stand (5.3), built once per map. Not in Low detail.
local tint: Folder? = nil
local tintFor: any = nil
local function roadTint(): Folder?
	if Prefs.get("lowDetail") then
		return nil
	end
	local all = mapLanes()
	if tintFor ~= all then
		if tint then
			tint:Destroy()
		end
		local folder = Instance.new("Folder")
		folder.Name = "GateTint"
		for _, lane in all do
			for _, stretch in GateRules.legal(all, lane) do
				for d = stretch[1], stretch[2] - 1, 4 do
					local len = math.min(4, stretch[2] - d)
					local pos, dir = Road.pose(lane, d + len / 2)
					local at = onGround(pos) + Vector3.new(0, 0.2, 0)
					local across = dir:Cross(Vector3.yAxis) * (G.width / 2)
					for _, way in { -1, 1 } do
						local p = flatPart(folder, Vector3.new(0.35, 0.08, len), PALE_GOLD, 0.55)
						p.CFrame = CFrame.lookAt(at + across * way, at + across * way + dir)
					end
				end
			end
		end
		tint, tintFor = folder, all
	end
	return tint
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

local function dress(s: any)
	if s.kit then
		for _, p in s.kit do
			p:Destroy()
		end
	end
	local row = rowOf(s.slot)
	s.kit = if row then GateLooks.make(s.ghost, s.ghost:GetPivot(), GateLooks.parts(row)) else {}
	for _, p in s.kit do
		p.Transparency = math.max(p.Transparency, 0.5)
		p.CanQuery = false
	end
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
	if not code and coins() < price(session.slot) then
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
	session.chipText.TextColor3 = if code or #reach == 0 then SHORT_RED else Ui.WHITE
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

-- ── Drawing the cards ──────────────────────────────────────────────────────
local function render()
	local on = live()
	local compact = Ui.compact()
	row.Visible = on and (not compact or flipped)
	flip.Visible = on and compact
	chip.Visible = on
	Ui.setState("gateCards", on and compact and flipped) -- Deploy hides the ninja cards
	if not on then
		return
	end
	local list, mine = gateList()
	local limit = posts()
	local atLimit = full(list, mine)
	local countText = Strings["gate.count"]:format(mine, limit)
	local countColor = if atLimit then SHORT_RED elseif mine == limit - 1 then PALE_GOLD else Ui.WHITE
	chipCount.Text, chipCount.TextColor3 = countText, countColor
	cardCount.Text, cardCount.TextColor3 = countText, countColor
	flipGate.Visible, flipNinja.Visible = not flipped, flipped
	flipWord.Text = if flipped then Strings["gates.ninjas"] else Strings["gates.title"]
	local coaching = os.clock() < coachUntil
	for slot, x in cards do
		local r = rowOf(slot)
		local own = rack[slot]
		local has = r ~= nil
		x.card.Active, x.card.Selectable = has, has
		x.card.BackgroundTransparency = if has then 0 else 0.4
		x.pips.Visible, x.cost.Visible, x.art.Visible = has, has, has
		x.name.Visible = has and not compact
		if not r then
			x.why.Visible = false
			x.edge.Color = Ui.LINE
			continue
		end
		local tone = T.element[r.element]
		if x.artFor ~= r.id then
			x.artFor = r.id
			x.art:ClearAllChildren()
			GatePortrait.new(x.art, r.id)
			x.gradient.Color = ColorSequence.new(if tone then tone.dark else Color3.fromRGB(96, 96, 108), Color3.fromRGB(34, 34, 40))
		end
		x.edge.Color = if coaching and slot == 1 then Ui.GOLD elseif tone then tone.bright else Ui.LINE
		x.pips.Text = string.rep("◆", Rarity.rank[r.rarity]) .. (if own.stars > 0 then ` +{own.stars}` else "")
		x.pips.TextColor3 = Ui.RARITY[r.rarity] or Ui.WHITE
		x.name.Text = r.name
		local cost = price(slot)
		x.cost.Text = if cost == 0 then Strings["gate.free"] else tostring(cost)
		x.cost.TextColor3 = if cost == 0 then Ui.GOLD elseif coins() < cost then SHORT_RED else Ui.WHITE
		x.why.Visible = atLimit
		x.why.Text = Strings["gate.short.NO_POSTS"]
	end
end

local function stop()
	if not session then
		return
	end
	session.folder:Destroy()
	session = nil
	if tint then
		tint.Parent = nil
	end
	cluster.Visible, hint.Visible = false, false
	Ui.setState("gatePlacing", false)
	Ui.setState("placing", false)
	flipped = false -- the row goes back to ninjas
	layout()
	render()
end

local function start(slot: number)
	if session then
		if session.slot == slot then
			stop()
		elseif rowOf(slot) then
			session.slot = slot -- the same ghost, another gate
			dress(session)
			layout()
			evaluate()
		end
		return
	end
	if not live() or not rowOf(slot) then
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
	local bill = Ui.new("BillboardGui", { Name = "ReachChip", Size = UDim2.fromOffset(132, 28), AlwaysOnTop = true, LightInfluence = 0, Adornee = anchor, Parent = anchor })
	local back = Ui.new("Frame", { Size = UDim2.fromOffset(132, 28), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.2, Parent = bill })
	Ui.corner(back, 8)
	local chipText = Ui.text(back, { Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 17 })
	Ui.billboardScale(bill, 132, 28)
	local kerbs = roadTint()
	if kerbs then
		kerbs.Parent = workspace
	end

	session = { slot = slot, folder = folder, ghost = ghost, highlight = highlight, strip = strip, anchor = anchor, chipText = chipText, rings = rings, lane = spot.lane, d = spot.d, far = false, busy = false, mouse = UserInputService:GetMouseLocation() }
	cluster.Visible = Ui.input() ~= "Mouse"
	hint.Visible = Ui.input() == "Mouse"
	dress(session)
	layout()
	evaluate()
	render()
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
	local reply = remotes:WaitForChild("PlaceGate"):InvokeServer(s.slot, s.pos)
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

for slot, x in cards do
	x.card.Activated:Connect(function()
		start(slot)
	end)
end
flip.Activated:Connect(function()
	if session then
		stop()
		return
	end
	flipped = not flipped
	Ui.audio.play("click")
	render()
end)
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
	local slot = KEYS[input.KeyCode]
	if slot then
		start(slot)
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
		start(1)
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
		slot = session and session.slot,
		lane = session and session.lane.id,
		d = session and session.d,
		code = session and session.code,
		chip = session and session.chipText.Text,
		cards = { cards[1].cost.Text, cards[2].cost.Text, cards[3].cost.Text },
		place = { placeBtn.Text, placeBtn.AbsoluteSize.X, placeBtn.AbsoluteSize.Y },
	}
end

Ui.onState(function(key: string, value: any)
	if (key == "gatePlacing" and not value) or (key == "modal" and value) then
		stop()
	end
end)
Ui.onLayout(function()
	layout()
	render()
end)
Ui.onInput(layout)

-- The rack: the server sends it when the profile is in; ask once too, in case that was missed.
local function takeRack(data: any)
	if type(data) == "table" then
		rack = data
		for _, x in cards do
			x.artFor = ""
		end
		render()
	end
end
remotes:WaitForChild("GateLoadout").OnClientEvent:Connect(takeRack)
task.spawn(function()
	local get = remotes:WaitForChild("GateLoadoutGet", 30) :: RemoteFunction?
	for _ = 1, 20 do
		if not get then
			return
		end
		local ok, _, data = get:InvokeServer()
		if ok then
			takeRack(data)
			return
		end
		task.wait(1.5)
	end
end)

-- The coach line (10.8): once, in a first match, a ninja down and the free gate still unused.
local coach = Ui.text(Ui.layer("Overlay", "Match"), { Name = "GatePlaceCoach", Text = Strings["gate.coach.place"], Font = Ui.DISPLAY, TextSize = 18, TextWrapped = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.28, 0), Size = UDim2.fromOffset(360, 52), BackgroundColor3 = T.color.INK, BackgroundTransparency = 0.2, Visible = false })
Ui.corner(coach, 10)
local coached = false
local function maybeCoach()
	if coached or player:GetAttribute("TutorialStep") or workspace:GetAttribute("MatchState") ~= "Vote" then
		return
	end
	local view = ProfileView.data
	if not (view and view.flags and view.flags.gateCoach == nil and ((view.progress and view.progress.stats and view.progress.stats.matches) or 0) == 0) then
		return
	end
	local _, mine = gateList()
	if mine > 0 or player:GetAttribute("FreeGate") == false or #units() == 0 then
		return
	end
	coached = true
	coachUntil = os.clock() + 4
	Ui.motion.open(coach, "rise")
	task.delay(4, function()
		Ui.motion.close(coach)
	end)
end

-- The cards and the ghost follow the match: coins, posts, the state and other players' gates.
task.spawn(function()
	while true do
		if not live() then
			stop()
			flipped = false
		else
			maybeCoach()
			evaluate()
		end
		render()
		task.wait(0.25)
	end
end)
