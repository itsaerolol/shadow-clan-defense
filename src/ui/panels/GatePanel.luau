-- The panel over a tapped gate (world-pass 3.5.1, 3.5.2): name and level, HP, what the next
-- action gives, and one button with its price. Deploy owns input: it asks `pick` which gate is
-- under a tap, then opens or closes. Gates.client draws the gate's own reaction through `onTap`
-- and `onPaid`. The server decides everything (Match/GateRequests); this only reads attributes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Client = script.Parent.Parent.Parent:WaitForChild("Client")
local Ui = require(Client.Core.Ui)
local Motion = require(Client.Core.Motion)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local camera = workspace.CurrentCamera
local T = Ui.T
local P = Config.UI.gatePanel
local MUTED = Color3.fromRGB(190, 190, 200)
local GREEN = { Ui.LIME, Color3.fromRGB(60, 160, 20) }
local GREY = { Color3.fromRGB(150, 150, 156), Color3.fromRGB(96, 96, 104) }
local GOLD = { T.button.gold[1], T.button.gold[2] } -- the paid flash

local GatePanel = {}
-- Set by Gates.client: the gate answers the finger, then the coins fly.
GatePanel.onTap = function(_model: Model) end
GatePanel.onPaid = function(_model: Model, _from: Vector2, _action: string) end

local current: Model? = nil
local conns: { RBXScriptConnection } = {}
local avoid: { GuiObject } = {}

local function coins(): number
	return player:GetAttribute("Coins") or 0
end

local function levels(): number
	local id = workspace:GetAttribute("MapId")
	return Maps.data(if Maps.row(id) then id else Maps.first).gate.levels
end

local function gates(): { Instance }
	local match = workspace:FindFirstChild("Match")
	local folder = match and match:FindFirstChild("Gates")
	return if folder then folder:GetChildren() else {}
end

-- ── Pick: a 30 px band round the line from the gate's base to its roof ridge ──
local ridges = setmetatable({}, { __mode = "k" }) :: any

local function line(model: Instance): (Vector3?, Vector3?)
	local standing = model:FindFirstChild("Standing")
	local wall = standing and standing:FindFirstChild("Wall") :: BasePart?
	if not (standing and wall) or not model:GetAttribute("GateId") then
		return nil, nil
	end
	local ground = workspace:GetAttribute("GroundY") or 0
	local top = ridges[model]
	if not top then
		top = wall.Position.Y
		for _, p in standing:GetChildren() do
			if p:IsA("BasePart") then
				top = math.max(top, p.Position.Y + p.Size.Y / 2)
			end
		end
		ridges[model] = top
	end
	return Vector3.new(wall.Position.X, ground, wall.Position.Z), Vector3.new(wall.Position.X, top, wall.Position.Z)
end

local function project(p: Vector3): (Vector2, boolean)
	local v = camera:WorldToScreenPoint(p)
	return Vector2.new(v.X, v.Y), v.Z > 0
end

-- The gate under a screen point, and how far the point is from that gate's projected centre
-- (the tie break against a ninja). nil: no gate.
function GatePanel.pick(screen: Vector2): (Model?, number)
	local best: Model?, bestEdge, bestCentre = nil, math.huge, math.huge
	for _, m in gates() do
		local base, ridge = line(m)
		if not (base and ridge) then
			continue
		end
		local a, seenA = project(base)
		local b, seenB = project(ridge)
		if not (seenA and seenB) then
			continue
		end
		local ab = b - a
		local t = if ab.Magnitude > 0 then math.clamp((screen - a):Dot(ab) / ab:Dot(ab), 0, 1) else 0
		local edge = (screen - (a + ab * t)).Magnitude
		if edge <= Config.UI.gatePick and edge < bestEdge then
			best, bestEdge, bestCentre = m :: Model, edge, (screen - (a + ab / 2)).Magnitude
		end
	end
	return best, bestCentre
end

-- Mouse only: the gate under the pointer is tinted and the pointer turns into a hand.
local highlight: Highlight? = nil
local hovered: Model? = nil
function GatePanel.hover(model: Model?)
	if hovered == model then
		return
	end
	hovered = model
	if not highlight then
		local h = Instance.new("Highlight")
		h.Name = "GateHover"
		h.FillColor = Color3.new(1, 1, 1)
		h.FillTransparency = 0.9
		h.OutlineTransparency = 1
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = camera
		highlight = h
	end
	local h = highlight :: Highlight
	h.Adornee = model
	h.Enabled = model ~= nil
	UserInputService.MouseIcon = if model then "rbxasset://SystemCursors/PointingHand" else ""
end

-- ── The panel ──────────────────────────────────────────────────────────────
local holder = Ui.new("Frame", {
	Name = "GatePanel",
	AnchorPoint = Vector2.new(0.5, 1),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = Ui.layer("Panels", "Match"),
})
local sheet = Ui.new("Frame", { Name = "Sheet", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.08, Active = true, Parent = holder })
Ui.corner(sheet, 12)
Ui.stroke(sheet, Ui.LINE, 2, true)

local title = Ui.text(sheet, { Name = "Title", Font = Ui.DISPLAY, TextSize = 18, Position = UDim2.fromOffset(12, 8), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
local levelText = Ui.text(sheet, { Name = "Level", TextSize = 13, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 9), Size = UDim2.fromOffset(80, 14), TextXAlignment = Enum.TextXAlignment.Right })
local pipRow = Ui.new("Frame", { Name = "Pips", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 28), Size = UDim2.fromOffset(80, 6), BackgroundTransparency = 1, Parent = sheet })
-- A teammate's gate says whose it is.
local ownerText = Ui.text(sheet, { Name = "Owner", TextSize = 13, Position = UDim2.fromOffset(12, 30), Size = UDim2.fromOffset(160, 14), TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, Visible = false })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 5), Parent = pipRow })

local track = Ui.new("Frame", { Name = "HpBar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 52), BackgroundColor3 = T.color.INK, Parent = sheet })
Ui.corner(track, 4)
local fill = Ui.new("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), Parent = track })
Ui.corner(fill, 4)
local flash = Ui.new("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.color.WHITE, Visible = false, ZIndex = 2, Parent = track })
Ui.corner(flash, 4)
local hpText = Ui.text(sheet, { Name = "Hp", TextSize = 13, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.fromOffset(200, 14), ZIndex = 3 })
local function textLine(name: string, y: number, color: Color3): TextLabel
	local t = Ui.text(sheet, { Name = name, TextScaled = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.new(1, -20, 0, 17), TextColor3 = color })
	Ui.new("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 12, Parent = t })
	return t
end
local power = textLine("Power", 72, Ui.WHITE) -- what a placed gate does at this level
local info = textLine("Next", 94, MUTED)

local buy = Ui.button(sheet, "", GREEN[1], GREEN[2], { Name = "Buy", AnchorPoint = Vector2.new(0, 1) })
local row = Ui.new("Frame", { Name = "Price", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4, Parent = buy })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5), Parent = row })
local function word(name: string, order: number): TextLabel
	return Ui.text(row, { Name = name, Font = Ui.DISPLAY, TextSize = 19, LayoutOrder = order, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26) })
end
local verb = word("Verb", 1)
local coin = Ui.coin(row, 20)
coin.LayoutOrder = 2
local price = word("Amount", 3)

-- RECALL: take your own placed gate back for the refund shown.
local recall = Ui.button(sheet, "", T.button.danger[1], T.button.danger[2], { Name = "Recall", AnchorPoint = Vector2.new(1, 1), Visible = false })
local recallWord = Ui.text(recall, { Name = "Word", Font = Ui.DISPLAY, Text = Strings["gate.recall"], TextSize = 16, Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 18), ZIndex = 4 })
local recallBack = Ui.text(recall, { Name = "Back", Font = Ui.DISPLAY, TextSize = 15, Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 16), TextColor3 = Ui.GOLD, ZIndex = 4 })
Ui.stroke(recallWord, Ui.INK, 2)
Ui.stroke(recallBack, Ui.INK, 2)

local function mineToRecall(): boolean
	return current ~= nil and current:GetAttribute("Owner") == player.UserId
end

-- The sheet and its buttons for this screen size. Without RECALL the main button takes the row.
local function place()
	local compact = Ui.compact()
	local s = if compact then P.compact else P.regular
	local main, back = if compact then P.main.compact else P.main.regular, if compact then P.recall.compact else P.recall.regular
	local rowW = main[1] + 8 + back[1]
	local edge = (s[1] - rowW) / 2
	holder.Size = UDim2.fromOffset(s[1], s[2])
	title.Size = UDim2.fromOffset(s[1] - 104, 22)
	track.Size = UDim2.fromOffset(s[1] - 24, if compact then 10 else 12)
	buy.Size = UDim2.fromOffset(if mineToRecall() then main[1] else rowW, main[2])
	buy.Position = UDim2.new(0, edge, 1, -12)
	recall.Size = UDim2.fromOffset(back[1], back[2])
	recall.Position = UDim2.new(1, -edge, 1, -12)
	recall.Visible = mineToRecall()
end
place()
Ui.onLayout(place)

-- What the button does now: the action for the request, its price, the two texts, and whether
-- there is nothing left to buy.
function GatePanel.next(model: Instance): (string, number, string, string, boolean)
	local hp, max = model:GetAttribute("Hp") or 0, model:GetAttribute("Max") or 0
	if model:GetAttribute("Broken") then
		return "rebuild", model:GetAttribute("RebuildPrice") or 0, Strings["gate.rebuild"], Strings["gate.nextRebuild"]:format(max), false
	end
	local cost = model:GetAttribute("Price") or 0
	if model:GetAttribute("Repair") then
		if hp >= max then
			return "repair", cost, Strings["gate.max"], Strings["gate.nextNone"], true
		end
		return "repair", cost, Strings["gate.repair"], Strings["gate.nextRepair"], false
	end
	return "fortify", cost, Strings["gate.fortify"], Strings["gate.next"]:format((model:GetAttribute("NextMax") or max) - max), false
end

local shown = { price = 0, level = 0, hp = 0 }
local rolling = Instance.new("NumberValue")
rolling.Changed:Connect(function(v)
	price.Text = tostring(math.floor(v + 0.5))
end)
local noteToken, note = 0, nil :: string? -- a refusal from the server, shown for 2 s

local function refresh(animate: boolean?)
	local model = current
	if not model then
		return
	end
	local still = Ui.reducedMotion() or not animate
	local broken = model:GetAttribute("Broken") == true
	local hp, max = model:GetAttribute("Hp") or 0, math.max(1, model:GetAttribute("Max") or 1)
	local level, top = model:GetAttribute("Level") or 0, levels()
	title.Text = model:GetAttribute("GateName") or "Gate"
	levelText.Text = Strings["gate.level"]:format(level, top)
	local owner = model:GetAttribute("Owner")
	ownerText.Visible = owner ~= nil and owner ~= player.UserId
	ownerText.Text = Strings["gate.owner"]:format(model:GetAttribute("OwnerName") or "")
	local said = model:GetAttribute("Power")
	power.Visible = owner ~= nil -- preset gates have no powers to tell
	power.Text = if type(said) == "string" and said ~= "" then said else Strings["gate.noPower"]
	local raising = model:GetAttribute("Raising") == true
	place()
	recallBack.Text = Strings["gate.recallBack"]:format(model:GetAttribute("Refund") or 0)
	recall:SetAttribute("Sfx", if raising then "invalid" else "click")
	for _, c in pipRow:GetChildren() do
		if c:IsA("Frame") then
			c.BackgroundColor3 = if c.LayoutOrder <= level then T.color.GOLD else T.color.STEEL_DK
			if c.LayoutOrder == level and level > shown.level and not still then
				local s = Motion.scaleOf(c)
				s.Scale = 1.15
				Motion.to(s, "pop", { Scale = 1 })
			end
		end
	end

	local frac = if broken then 0 else math.clamp(hp / max, 0, 1)
	if raising then -- the bar counts the raise up from where the panel first saw it
		fill.BackgroundColor3 = T.color.GOLD
		fill.Size = UDim2.fromScale(0, 1)
		TweenService:Create(fill, TweenInfo.new(Config.GATES.raiseSeconds, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) }):Play()
		hpText.Text, hpText.TextColor3 = Strings["gate.raising"], Ui.WHITE
		verb.Text, info.Text = Strings["gate.raising"], ""
		price.Visible, coin.Visible = false, false
		verb.TextTransparency = 0
		Ui.dimButton(buy, true)
		Ui.dimButton(recall, true)
		shown.price, shown.level, shown.hp = 0, level, hp
		return
	end
	local health = if frac > 0.5 then T.health.healthy elseif frac > 0.25 then T.health.hurt else T.health.critical
	fill.BackgroundColor3 = health[1]
	if still then
		fill.Size = UDim2.fromScale(frac, 1)
	else
		TweenService:Create(fill, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(frac, 1) }):Play()
		if hp < shown.hp then
			flash.Visible = true
			task.delay(0.06, function()
				flash.Visible = false
			end)
		end
	end
	hpText.Text = if broken then Strings["gate.broken"] else Strings["gate.hp"]:format(math.ceil(hp), max)
	hpText.TextColor3 = if broken then Ui.RED else Ui.WHITE

	Ui.dimButton(recall, false)
	local _, cost, label, gives, maxed = GatePanel.next(model)
	verb.Text = label
	price.Visible, coin.Visible = not maxed, not maxed
	if still or cost == shown.price then
		rolling.Value = cost
		price.Text = tostring(cost)
	else
		rolling.Value = shown.price
		TweenService:Create(rolling, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = cost }):Play()
	end
	local short = not maxed and coins() < cost
	price.TextColor3 = if short then Ui.RED else Ui.WHITE
	info.Text = note or (if short then Strings["gate.need"]:format(cost - coins()) else gives)
	info.TextColor3 = if note or short then Color3.fromRGB(255, 120, 120) else MUTED
	local dim = maxed or short
	Ui.dimButton(buy, dim)
	-- The verb and coin fade with the button. The price stays solid: red says why.
	verb.TextTransparency = if dim then 0.45 else 0
	for _, s in verb:GetChildren() do
		if s:IsA("UIStroke") then
			s.Transparency = if dim then 0.6 else 0
		end
	end
	Ui.dim(coin, dim)
	buy:SetAttribute("Sfx", if dim then "invalid" else "click")
	local gold = animate and level > shown.level and not still
	local colors = if gold then GOLD else (if maxed then GREY else GREEN)
	Ui.setButtonColors(buy, colors[1], colors[2])
	if gold then
		task.delay(0.15, function()
			refresh()
		end)
	end
	shown.price, shown.level, shown.hp = cost, level, hp
end

local function visible(obj: GuiObject): boolean
	local o: Instance? = obj
	while o and o:IsA("GuiObject") do
		if not o.Visible then
			return false
		end
		o = o.Parent
	end
	local screen = obj:FindFirstAncestorWhichIsA("ScreenGui")
	return screen ~= nil and screen.Enabled
end

-- What the panel must not cover, in du from its layer's corner: the `avoid` frames that show,
-- the menu button, and on touch the thumb reserves (the stick and jump button draw over us).
local function blocked(at: Vector2, k: number): { any }
	local rects = {}
	local function add(x0: number, y0: number, x1: number, y1: number)
		table.insert(rects, { x0 = (x0 - at.X) / k, y0 = (y0 - at.Y) / k, x1 = (x1 - at.X) / k, y1 = (y1 - at.Y) / k })
	end
	local function frame(obj: GuiObject)
		if visible(obj) then
			local p, z = obj.AbsolutePosition, obj.AbsoluteSize
			add(p.X, p.Y, p.X + z.X, p.Y + z.Y)
		end
	end
	for _, obj in avoid do
		frame(obj)
	end
	local menu = Ui.layer("Hud"):FindFirstChild("SystemButton")
	if menu then
		frame(menu :: GuiObject)
	end
	local speed = Ui.layer("Hud", "Match"):FindFirstChild("Speed")
	if speed then
		frame(speed :: GuiObject)
	end
	for _, side in { "Left", "Right" } do
		local r = Ui.reserve(side)
		if r then
			add(r.x0, r.y0, r.x1, r.y1)
		end
	end
	return rects
end

-- Area of a w x h box (cx its middle, cy its top) that lies on the rects.
local function covered(cx: number, cy: number, w: number, h: number, rects: { any }): number
	local sum = 0
	for _, r in rects do
		local ow = math.min(cx + w / 2, r.x1) - math.max(cx - w / 2, r.x0)
		local oh = math.min(cy + h, r.y1) - math.max(cy, r.y0)
		if ow > 0 and oh > 0 then
			sum += ow * oh
		end
	end
	return sum
end

-- The free place nearest (x, y): beside, above or below what is in the way. Hiding the gate
-- itself (x, roof to foot) costs extra. Nothing free: the place that covers least.
local function fit(x: number, y: number, w: number, h: number, rects: { any }, screenW: number, screenH: number, gate: any): (number, number)
	if covered(x, y, w, h, rects) == 0 then
		return x, y
	end
	local minX, minY = w / 2 + 8, 8
	local maxX, maxY = math.max(minX, screenW - w / 2 - 8), math.max(minY, screenH - h - 8)
	local xs = { x, gate.x - w / 2 - P.beside, gate.x + w / 2 + P.beside }
	local ys = { y, gate.roof - P.gap - h, gate.foot + P.gap }
	for _, r in rects do
		table.insert(xs, r.x0 - 8 - w / 2)
		table.insert(xs, r.x1 + 8 + w / 2)
		table.insert(ys, r.y0 - 8 - h)
		table.insert(ys, r.y1 + 8)
	end
	local bestX, bestY, bestArea, bestMove = x, y, math.huge, math.huge
	for _, cx0 in xs do
		local cx = math.clamp(cx0, minX, maxX)
		for _, cy0 in ys do
			local cy = math.clamp(cy0, minY, maxY)
			local area = covered(cx, cy, w, h, rects)
			local move = math.abs(cx - x) + math.abs(cy - y)
			if math.abs(cx - gate.x) < w / 2 and cy < gate.foot and cy + h > gate.roof then
				move += P.hidesGate
			end
			if area < bestArea or (area == bestArea and move < bestMove) then
				bestX, bestY, bestArea, bestMove = cx, cy, area, move
			end
		end
	end
	return bestX, bestY
end

-- Bottom edge 14 du above the roof. No room up there: it flips under the gate. Then it moves
-- off the HUD (`blocked`).
local function follow()
	local model = current
	if not model then
		return
	end
	local base, ridge = line(model)
	if not (base and ridge) then
		return
	end
	local roofAt, seen = project(ridge)
	local footAt = project(base)
	holder.Visible = seen
	local root = holder.Parent :: GuiObject
	local k = Ui.scale()
	local at = root.AbsolutePosition
	local screenW, screenH = root.AbsoluteSize.X / k, root.AbsoluteSize.Y / k
	local size = if Ui.compact() then P.compact else P.regular
	local w, h = size[1], size[2]
	local gate = { x = (roofAt.X - at.X) / k, roof = (roofAt.Y - at.Y) / k, foot = (footAt.Y - at.Y) / k }
	local x = math.clamp(gate.x, w / 2 + 8, math.max(w / 2 + 8, screenW - w / 2 - 8))
	local y0 = gate.roof - P.gap - h
	if y0 < 8 then
		y0 = gate.foot + P.gap
	end
	y0 = math.clamp(y0, 8, math.max(8, screenH - h - 8))
	x, y0 = fit(x, y0, w, h, blocked(at, k), screenW, screenH, gate)
	local under = y0 >= gate.roof -- the grow-in starts from the edge nearest the gate
	holder.AnchorPoint = Vector2.new(0.5, if under then 0 else 1)
	holder.Position = UDim2.fromOffset(x, if under then y0 else y0 + h)
end
RunService.RenderStepped:Connect(follow)

-- Frames the panel must not cover.
function GatePanel.avoid(obj: GuiObject)
	table.insert(avoid, obj)
end

function GatePanel.current(): Model?
	return current
end

local function disconnect()
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
end

function GatePanel.close()
	if not current then
		return
	end
	current = nil
	disconnect()
	Ui.setState("panel", false)
	Ui.audio.play("panelClose")
	Motion.close(holder, nil, if Ui.reducedMotion() then 0.1 else 0.14, false, 0.85)
end

function GatePanel.open(model: Model)
	if current == model then
		return
	end
	local switching = current ~= nil
	disconnect()
	current = model
	note = nil
	Ui.setState("panel", true)
	Ui.audio.play("panelOpen")
	shown.price, shown.level, shown.hp = 0, 0, 0
	for _, c in pipRow:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	for i = 1, levels() do
		local pip = Ui.new("Frame", { Size = UDim2.fromOffset(6, 6), Rotation = 45, LayoutOrder = i, Parent = pipRow })
		Ui.corner(pip, 1)
	end
	table.insert(conns, model.AttributeChanged:Connect(function()
		note = nil
		refresh(true)
	end))
	table.insert(conns, model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then
			GatePanel.close()
		end
	end))
	Motion.restore(holder) -- still closing: draw on resting values, or the fade keeps the old ones
	refresh(false)
	local wasVisible = holder.Visible -- still closing: pick up from the scale it has
	follow()
	if (switching or not wasVisible) and not Ui.reducedMotion() then
		Motion.scaleOf(holder).Scale = 0.6
	end
	Motion.open(holder, "gate", 0.6)
	if Ui.reducedMotion() then
		Motion.fade(holder, true, 0.12)
	end
	task.delay(0.2, function()
		refresh() -- the fade must not undo the dimmed button
	end)
end

-- A tap on the panel itself must not fall through to the world behind it.
function GatePanel.covers(screen: Vector2): boolean
	if not (current and holder.Visible) then
		return false
	end
	local p, s = holder.AbsolutePosition, holder.AbsoluteSize
	local pad = 8 * Ui.scale()
	return screen.X >= p.X - pad and screen.X <= p.X + s.X + pad and screen.Y >= p.Y - pad and screen.Y <= p.Y + s.Y + pad
end

local busy = false -- one request at a time (a double tap sends one)
local function refuse(text: string?)
	noteToken += 1
	local token = noteToken
	note = text
	refresh()
	task.delay(2, function()
		if token == noteToken then
			note = nil
			refresh()
		end
	end)
end

function GatePanel.recall()
	local model = current
	if not model or busy or not mineToRecall() or model:GetAttribute("Raising") then
		return
	end
	busy = true
	local reply = remotes:WaitForChild("GateAction"):InvokeServer(model:GetAttribute("GateId"), "recall")
	busy = false
	if type(reply) == "table" and reply.ok then
		if current == model then
			GatePanel.close()
		end
	elseif type(reply) == "table" then
		refuse(reply.text)
	end
end

function GatePanel.buy()
	local model = current
	if not model or busy or model:GetAttribute("Raising") then
		return
	end
	local action, cost, _, _, maxed = GatePanel.next(model)
	if maxed or coins() < cost then
		if not maxed and not Ui.reducedMotion() then
			task.spawn(function() -- the price shakes 4 du
				for i = 1, 4 do
					row.Position = UDim2.fromOffset(if i % 2 == 0 then -4 else 4, 0)
					task.wait(0.04)
				end
				row.Position = UDim2.new()
			end)
		end
		return
	end
	busy = true
	local from = buy.AbsolutePosition + buy.AbsoluteSize / 2
	GatePanel.onTap(model)
	local reply = remotes:WaitForChild("GateAction"):InvokeServer(model:GetAttribute("GateId"), action)
	busy = false
	if type(reply) ~= "table" then
		return
	end
	if reply.ok then
		GatePanel.onPaid(model, from, action)
	else
		refuse(reply.text)
	end
end

buy.Activated:Connect(GatePanel.buy)
recall.Activated:Connect(GatePanel.recall)
player:GetAttributeChangedSignal("Coins"):Connect(function()
	refresh()
end)

-- Studio checks: what the panel reads, how big its button draws, and each gate's pick area (WG7).
function GatePanel.debug(): any
	local out: { [string]: any } = { open = false, gates = {} }
	for _, m in gates() do
		local base, ridge = line(m)
		if base and ridge then
			local a, b = project(base), project(ridge)
			local r = Config.UI.gatePick
			table.insert(out.gates, { id = m:GetAttribute("GateId"), pickW = math.abs(a.X - b.X) + 2 * r, pickH = math.abs(a.Y - b.Y) + 2 * r, centre = { (a.X + b.X) / 2, (a.Y + b.Y) / 2 } })
		end
	end
	local model = current
	if model then
		out.open = model:GetAttribute("GateId")
		out.visible = holder.Visible
		out.title, out.level, out.hp, out.line = title.Text, levelText.Text, hpText.Text, info.Text
		out.button = if price.Visible then `{verb.Text} {price.Text}` else verb.Text
		out.panel = { holder.AbsolutePosition.X, holder.AbsolutePosition.Y, holder.AbsoluteSize.X, holder.AbsoluteSize.Y }
		out.buttonPx = { buy.AbsoluteSize.X, buy.AbsoluteSize.Y }
		out.recall = if recall.Visible then { recallBack.Text, recall.AbsoluteSize.X, recall.AbsoluteSize.Y } else nil
		out.owner = if ownerText.Visible then ownerText.Text else nil
		out.power = if power.Visible then power.Text else nil
		out.avoid = {}
		local k = Ui.scale()
		local at = (holder.Parent :: GuiObject).AbsolutePosition
		for i, r in blocked(at, k) do
			table.insert(out.avoid, { i, r.x0 * k + at.X, r.y0 * k + at.Y, (r.x1 - r.x0) * k, (r.y1 - r.y0) * k })
		end
	end
	return out
end

return GatePanel
