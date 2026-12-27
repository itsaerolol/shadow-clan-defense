-- Deploying units: cash counter, the 5-slot hotbar, the placement ghost, and the manage panel.
-- Pick a card (or press 1-5): a green ghost with a dashed range ring follows the cursor
-- (or moves where you tap). Place, Rotate, Cancel. Tap a placed unit to manage it, or a gate to
-- fortify or repair it (GatePanel). The team counter sits by the cash.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Placement = require(ReplicatedStorage.Shared.Placement)
local Maps = require(ReplicatedStorage.Shared.Maps)
-- The map in play (m6-spec 10.2): the ghost runs the same check as the server, on the same map.
local function mapInPlay(): any
	local id = workspace:GetAttribute("MapId")
	return if Maps.row(id) then Maps.data(id) else Maps.data(Maps.first)
end
local Units = require(ReplicatedStorage.Shared.Units)
local Progress = require(ReplicatedStorage.Shared.Progress)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Strings = require(ReplicatedStorage.Shared.Strings)
local GatePanel = require(script.Parent.Parent.Parent:WaitForChild("UI"):WaitForChild("panels"):WaitForChild("GatePanel"))
local Prefs = require(script.Parent.Parent.Core.Prefs)
local Ui = require(script.Parent.Parent.Core.Ui)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local templates = ReplicatedStorage:WaitForChild("UnitTemplates")
local camera = workspace.CurrentCamera

local GHOST_OK = Color3.fromRGB(80, 255, 120)
local GHOST_BAD = Color3.fromRGB(255, 60, 60)

local function coins(): number
	return player:GetAttribute("Coins") or 0
end
local function towersFolder(): Instance?
	local m = workspace:FindFirstChild("Match")
	return m and m:FindFirstChild("Towers")
end
local function live(): boolean
	local s = workspace:GetAttribute("MatchState")
	return s == "Vote" or s == "Wave" or s == "Break"
end

-- ── Bottom: cash above a row of unit cards ─────────────────────────────────
local CARD, GAP = 96, 10
local barWidth = Config.HOTBAR_SLOTS * CARD + (Config.HOTBAR_SLOTS - 1) * GAP
local bottom = Ui.new("Frame", {
	Name = "Hotbar",
	Size = UDim2.fromOffset(barWidth, CARD + 52),
	Position = UDim2.new(0.5, 0, 1, -10),
	AnchorPoint = Vector2.new(0.5, 1),
	BackgroundTransparency = 1,
	Parent = Ui.layer("Hud", "Match"),
})
GatePanel.avoid(bottom) -- the gate panel slides off the hotbar
-- The results card covers the match: the hotbar steps aside (ui-v2 section 2.9).
Ui.onState(function(key: string, value: any)
	if key ~= "modal" then
		return
	end
	if value then
		Ui.motion.close(bottom, nil, nil, true)
	else
		Ui.motion.open(bottom, "rise", 1)
	end
end)

local cashStrip = Ui.new("Frame", {
	Name = "Cash",
	Size = UDim2.fromOffset(200, 34),
	Position = UDim2.new(0.5, 0, 0, 4),
	AnchorPoint = Vector2.new(0.5, 0),
	BackgroundColor3 = Ui.INK,
	BackgroundTransparency = 0.45,
	Parent = bottom,
})
Ui.new("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0),
		NumberSequenceKeypoint.new(0.75, 0),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Parent = cashStrip,
})
local cashRow = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = cashStrip })
Ui.new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	Padding = UDim.new(0, 6),
	Parent = cashRow,
})
Ui.coin(cashRow, 20)
for _, edge in { 0, 1 } do -- brass hairlines on the cash band (UI6)
	local line = Ui.new("Frame", { Name = "Edge", AnchorPoint = Vector2.new(0, edge), Position = UDim2.fromScale(0, edge), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Ui.T.color.BRASS, Parent = cashStrip })
	Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(1, 1) }), Parent = line })
end
local cashText = Ui.text(cashRow, {
	Font = Ui.DISPLAY,
	TextSize = 26,
	TextColor3 = Ui.GOLD,
	AutomaticSize = Enum.AutomaticSize.X,
	Size = UDim2.fromOffset(0, 30),
	Text = tostring(coins()),
})

local cashValue = Instance.new("NumberValue")
cashValue.Value = coins()
cashValue.Changed:Connect(function(v)
	cashText.Text = tostring(math.floor(v + 0.5))
end)

-- Team count (v1 grill Q2): always on screen, "12 / 30", with a red glow when the team is full.
local function teamCount(): number
	return player:GetAttribute("UnitCount") or 0
end
local function teamFull(): boolean
	return teamCount() >= Config.TEAM_LIMIT
end
local function fieldCount(): number
	return workspace:GetAttribute("FieldCount") or 0
end
local function fieldFull(): boolean
	return fieldCount() >= Config.FIELD_LIMIT
end
local FULL_RED = Color3.fromRGB(255, 84, 96)
local teamChip = Ui.new("Frame", {
	Name = "TeamCount",
	Size = UDim2.fromOffset(92, 30),
	AnchorPoint = Vector2.new(1, 0),
	BackgroundColor3 = Ui.INK,
	BackgroundTransparency = 0.45,
	Parent = bottom,
})
Ui.corner(teamChip, 8)
local teamLine = Ui.stroke(teamChip, Ui.LINE, 1.5, true)
local teamGlow = Ui.new("Frame", { Name = "Glow", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = teamChip })
Ui.corner(teamGlow, 8)
Ui.stroke(teamGlow, Ui.RED, 5, true).Transparency = 0.6
local teamMark = Ui.mark(teamChip, "Ninja", 16, Ui.WHITE, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0) })
local teamText = Ui.text(teamChip, { Name = "Count", Size = UDim2.new(1, -28, 1, 0), Position = UDim2.fromOffset(25, 0), TextSize = 16 })
-- The whole field holds FIELD_LIMIT ninjas (PF-1). Full: the counter goes red, under your own limit
-- or not, and this tag above it says why.
local fieldTag = Ui.new("Frame", { Name = "FieldFull", Size = UDim2.fromOffset(160, 22), AnchorPoint = Vector2.new(1, 1), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.15, Visible = false, Parent = bottom })
Ui.corner(fieldTag, 6)
Ui.stroke(fieldTag, Ui.RED, 1.5, true)
local fieldText = Ui.text(fieldTag, { Name = "Text", Size = UDim2.fromScale(1, 1), TextSize = 14, TextColor3 = FULL_RED, Text = "" })
local function refreshTeam()
	local capped = fieldFull()
	local full = teamFull() or capped
	fieldTag.Visible = capped
	fieldText.Text = Strings["field.tag"]:format(fieldCount(), Config.FIELD_LIMIT)
	teamText.Text = `{teamCount()} / {Config.TEAM_LIMIT}`
	teamText.TextColor3 = if full then FULL_RED else Ui.WHITE
	teamLine.Color = if full then Ui.RED else Ui.LINE
	Ui.tintMark(teamMark, if full then FULL_RED else Ui.WHITE)
	teamGlow.Visible = full
end
refreshTeam()

-- Unit cards.
local cards = {}
local slots = {} -- every hotbar slot: { card, key }
local startPlacing -- forward
local showPreview, hidePreview -- forward
local placing = nil -- { unit, ghost, standY, ring, highlight, facing, pos, valid, code, busy, slot, move, conn }
-- move: the ninja a Move ghost is for (MV-1), else nil (a new ninja from the hotbar).
local refreshPlaceBtn, layoutPlacing -- forward

-- M6 gear (m6-spec 10.3): the charm's range per ninja, from the Loadout payload. Display only.
local cardGear: { [string]: { damage: number, range: number } } = {}
local function reach(unit): number
	local g = cardGear[unit.id]
	return unit.levels[1].range + (if g then g.range else 0)
end

-- Range ring around the player while a card is hovered or held (before buying).
local preview: { unit: any, ring: Model }? = nil
function hidePreview(unit: any?)
	if preview and (unit == nil or preview.unit == unit) then
		preview.ring:Destroy()
		preview = nil
	end
end
function showPreview(unit)
	if placing or not live() then
		return
	end
	hidePreview()
	preview = { unit = unit, ring = Ui.rangeRing(reach(unit), workspace) }
	preview.ring.Name = "PreviewRing"
end
RunService.RenderStepped:Connect(function()
	if preview then
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			preview.ring:PivotTo(CFrame.new(root.Position.X, workspace:GetAttribute("GroundY") or 0, root.Position.Z))
		end
	end
end)

-- Stat card for a hotbar unit: mouse hover, or a 0.4 s long press on touch (m3-spec 2.6, 2.9).
local tip = Ui.new("Frame", {
	Name = "UnitTip",
	Size = UDim2.fromOffset(230, 62),
	AnchorPoint = Vector2.new(0.5, 1),
	BackgroundColor3 = Ui.INK,
	BackgroundTransparency = 0.1,
	Visible = false,
	ZIndex = 40,
	Parent = Ui.layer("Overlay", "Match"),
})
Ui.corner(tip, 10)
Ui.stroke(tip, Ui.LINE, 2, true)
local tipTitle = Ui.text(tip, { Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 4), Font = Ui.DISPLAY, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 41 })
local tipStats = Ui.text(tip, { Size = UDim2.new(1, -16, 0, 16), Position = UDim2.fromOffset(8, 24), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41 })
local tipMatch = Ui.text(tip, { Size = UDim2.new(1, -16, 0, 16), Position = UDim2.fromOffset(8, 41), TextSize = 13, TextColor3 = Color3.fromRGB(190, 190, 200), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41 })
local function hideTip()
	tip.Visible = false
end
local function showTip(unit, card: GuiObject)
	local l = unit.levels[1]
	tipTitle.Text = string.upper(unit.name)
	tipStats.Text = `Damage {l.damage} . Range {reach(unit)} . Cooldown {l.cooldown}s`
	tipMatch.Text = `strong vs {string.upper(Elements.beats[unit.element])} . weak vs {string.upper(unit.element)}`
	local s = Ui.scale()
	local root = tip.Parent :: GuiObject
	local cx = (card.AbsolutePosition.X + card.AbsoluteSize.X / 2 - root.AbsolutePosition.X) / s
	local w = root.AbsoluteSize.X / s
	tip.Position = UDim2.fromOffset(math.clamp(cx, 119, w - 119), (card.AbsolutePosition.Y - root.AbsolutePosition.Y) / s - 8)
	tip.Visible = true
end

-- One hotbar card for slot i: the squad's ninja, or the empty card (m5-spec 7.4). Rebuilt when
-- the Loadout payload arrives; an empty card takes no input.
local function buildCard(i: number, unit: any?)
	if slots[i] then
		slots[i].card:Destroy()
	end
	cards[i] = nil
	local card = Ui.new("TextButton", {
		Name = `Slot{i}`,
		Size = UDim2.fromOffset(CARD, CARD),
		Position = UDim2.fromOffset((i - 1) * (CARD + GAP), 46),
		BackgroundColor3 = Ui.WHITE,
		AutoButtonColor = false,
		Text = "",
		ClipsDescendants = true,
		Parent = bottom,
	})
	Ui.corner(card, 10)
	Ui.stroke(card, Color3.fromRGB(150, 150, 160), 2.5, true)
	if unit then
		-- UI6: an element tinted wash, waves at the foot, the rarity's tag frame when painted.
		local tone = Ui.T.element[unit.element]
		Ui.gradient(card, if tone then tone.dark else Color3.fromRGB(96, 96, 108), Color3.fromRGB(34, 34, 40))
		Ui.pattern(card, "seigaiha", Ui.WHITE, 0.82)
		local frame = Ui.art(card, `tile_{string.lower(unit.rarity)}`, { ZIndex = -1 })
		if frame then
			Ui.swap(frame, function(loaded)
				card.BackgroundTransparency = if loaded then 1 else 0
				local edge = card:FindFirstChildOfClass("UIStroke")
				if edge then
					edge.Enabled = not loaded
				end
			end)
		end
		local portrait = Ui.portrait(card, unit.id, { Size = UDim2.fromScale(1, 1) })
		if tone then
			card:FindFirstChildOfClass("UIStroke").Color = tone.bright
		end
		local shade = Ui.new("Frame", {
			Size = UDim2.new(1, 0, 0.55, 0),
			Position = UDim2.fromScale(0, 0.45),
			BackgroundColor3 = Ui.INK,
			Parent = card,
		})
		Ui.new("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new(1, 0.15),
			Parent = shade,
		})
		Ui.glint(card, unit.rarity, 1) -- made before the labels, so it passes under them
		-- Element mark (20 in a 26 disc), top left.
		local disc = Ui.elementDisc(card, unit.element, 26, { Name = "Element", Position = UDim2.fromOffset(4, 4), ZIndex = 3 })
		local discScale = Ui.new("UIScale", { Parent = disc })
		-- 13 du text: 11.4 px at the smallest regular s (0.88, touch tablets). Text floor 11 px.
		-- Saved Level from the Loadout payload (m4-spec 7.4, 7.6): "Level 7". 58 du fits "Level 25".
		local tag = Ui.new("Frame", {
			Size = UDim2.fromOffset(58, 16),
			Position = UDim2.fromOffset(33, 9),
			BackgroundColor3 = Ui.T.color.BRASS, -- the level tab (UI6)
			Parent = card,
		})
		Ui.corner(tag, 4)
		Ui.stroke(tag, Ui.INK, 1.5, true)
		Ui.text(tag, { Name = "Level", Size = UDim2.fromScale(1, 1), Text = "Level 1", TextSize = 13, TextColor3 = Ui.INK, NoStroke = true })
		local rarityText = Ui.text(card, {
			Size = UDim2.new(1, -8, 0, 12),
			Position = UDim2.new(0, 6, 1, -52),
			Text = string.upper(unit.rarity),
			TextSize = 13,
			TextColor3 = Ui.RARITY[unit.rarity] or Ui.WHITE,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local nameText = Ui.fitName(Ui.text(card, {
			Size = UDim2.new(1, -8, 0, 18),
			Position = UDim2.new(0, 6, 1, -38),
			Text = unit.name,
			TextSize = 18,
			TextXAlignment = Enum.TextXAlignment.Left,
		}))
		local coinIcon = Ui.coin(card, 12, UDim2.new(0, 6, 1, -17))
		local cost = Ui.text(card, {
			Size = UDim2.new(1, -24, 0, 18),
			Position = UDim2.new(0, 21, 1, -20),
			Text = tostring(unit.cost),
			TextSize = 17,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		cards[i] = { unit = unit, cost = cost, tag = tag, rarity = rarityText, name = nameText, coin = coinIcon, discScale = discScale, portrait = portrait }
		local held = false
		Ui.motion.press(card)
		card.Activated:Connect(function()
			if held then
				held = false
				return
			end
			startPlacing(unit)
		end)
		-- Range preview before buying: hover with a mouse, or press and hold on touch.
		card.MouseEnter:Connect(function()
			if Ui.input() == "Mouse" then
				showPreview(unit)
				showTip(unit, card)
			end
		end)
		card.MouseLeave:Connect(function()
			hidePreview(unit)
			hideTip()
		end)
		card.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then
				held = false
				local token = {}
				card:SetAttribute("HoldToken", tostring(token))
				task.delay(Config.UI.longPress, function()
					if card:GetAttribute("HoldToken") == tostring(token) then
						held = true
						showPreview(unit)
						showTip(unit, card)
					end
				end)
			end
		end)
		card.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then
				card:SetAttribute("HoldToken", nil)
				hidePreview(unit)
				hideTip()
			end
		end)
	else
		Ui.gradient(card, Color3.fromRGB(70, 70, 78), Color3.fromRGB(40, 40, 46))
		card.BackgroundTransparency = 0.25
		card.Active = false
		card.Selectable = false
		card:FindFirstChildOfClass("UIStroke").Transparency = 0.5
		local crest = Ui.new("Frame", { Name = "Crest", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromScale(0.56, 0.56), BackgroundTransparency = 1, Parent = card })
		Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = crest })
		Ui.stroke(crest, Ui.WHITE, 2, true).Transparency = 0.75
		local petal = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.62), Rotation = 45, BackgroundTransparency = 1, Parent = crest })
		Ui.stroke(petal, Ui.WHITE, 1.5, true).Transparency = 0.8
		Ui.text(crest, { Name = "Number", Size = UDim2.fromScale(1, 1), Text = tostring(i), Font = Ui.DISPLAY, TextSize = 18, TextTransparency = 0.55, NoStroke = true })
	end
	local key = Ui.text(card, {
		Name = "Key",
		Size = UDim2.fromOffset(30, 16),
		Position = UDim2.new(1, -32, 0, 3),
		Text = `[{i}]`,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	slots[i] = { card = card, key = key }
end
for i = 1, Config.HOTBAR_SLOTS do
	buildCard(i, nil) -- empty until the saved squad arrives
end
-- The slot a unit id sits in, or nil.
local function slotOf(unitId: string): number?
	for i, c in cards do
		if c.unit.id == unitId then
			return i
		end
	end
	return nil
end

-- Regular: cards 96 du, gap 10, cash 200 x 34 above. Compact: cards 64 du, gap 6, bottom gap 6,
-- cash 130 x 28 above; cards show portrait, element mark and cost only. Key caps in Mouse mode
-- on regular screens only (m3-spec 2.4).
local function layoutHotbar()
	local compact = Ui.compact()
	local c, gap = if compact then 64 else CARD, if compact then 6 else GAP
	local w = Config.HOTBAR_SLOTS * c + (Config.HOTBAR_SLOTS - 1) * gap
	-- Placed gates: regular screens put the three gate cards right of the ninja cards (GatePlace);
	-- on a phone they take the ninja cards' place while "gateCards" is on.
	if not compact and workspace:GetAttribute("GateMode") == "placed" then
		w += Config.UI.gateButton.gap.regular + Config.GATES.rackSlots * c + (Config.GATES.rackSlots - 1) * gap
	end
	local cashW, cashH = if compact then 130 else 200, if compact then 28 else 34
	local top = cashH + (if compact then 4 else 12)
	bottom.Size = UDim2.fromOffset(w, c + top)
	bottom.Position = UDim2.new(0.5, 0, 1, if compact then -6 else -10)
	cashStrip.Size = UDim2.fromOffset(cashW, cashH)
	cashStrip.Position = UDim2.new(0.5, 0, 0, 0)
	cashText.TextSize = if compact then 22 else 26
	-- Right end of the cash row, inside the hotbar's width.
	teamChip.Size = UDim2.fromOffset(if compact then 82 else 92, if compact then 26 else 30)
	teamChip.Position = UDim2.new(1, 0, 0, if compact then 1 else 2)
	fieldTag.Position = UDim2.new(1, 0, 0, if compact then -1 else 0)
	teamText.TextSize = if compact then 14 else 16
	for i, s in slots do
		s.card.Visible = not (compact and Ui.state.gateCards)
		s.card.Size = UDim2.fromOffset(c, c)
		s.card.Position = UDim2.fromOffset((i - 1) * (c + gap), top)
		s.key.Visible = not compact and Ui.input() == "Mouse" and Prefs.get("keyHints")
		if placing and placing.slot == i then
			s.card.Position -= UDim2.fromOffset(0, 6) -- the lifted card while placing
		end
		local d = cards[i]
		if d then
			d.tag.Visible = not compact
			d.rarity.Visible = not compact
			d.name.Visible = not compact
			d.discScale.Scale = if compact then 0.85 else 1
			d.cost.TextSize = if compact then 15 else 17
			d.coin.Position = if compact then UDim2.new(0, 5, 1, -16) else UDim2.new(0, 6, 1, -17)
		end
	end
end
Ui.onLayout(layoutHotbar)
Ui.onInput(layoutHotbar)
Ui.onState(function(key: string)
	if key == "gateCards" then
		layoutHotbar()
	end
end)
workspace:GetAttributeChangedSignal("GateMode"):Connect(layoutHotbar)
layoutHotbar()

local function refreshCards()
	for _, c in cards do
		c.cost.TextColor3 = if coins() >= c.unit.cost then Ui.WHITE else Color3.fromRGB(255, 70, 70)
	end
end

-- ── Placement ghost ────────────────────────────────────────────────────────

-- Where a ninja stands, or is on its way to (MV-1).
local function spotOf(m: Model): Vector3
	return m:GetAttribute("Moving") or m:GetPivot().Position
end

local function otherPositions(except: Instance?): { Vector3 }
	local out = {}
	local f = towersFolder()
	if f then
		for _, m in f:GetChildren() do
			if m:IsA("Model") and m ~= except and not m:GetAttribute("Sold") then
				table.insert(out, spotOf(m))
			end
		end
	end
	return out
end

local function groundHit(ray: Ray): Vector3?
	local y = workspace:GetAttribute("GroundY") or 0
	if ray.Direction.Y >= -1e-3 then
		return nil
	end
	local t = (y - ray.Origin.Y) / ray.Direction.Y
	return ray.Origin + ray.Direction * t
end

-- ── Placing controls ───────────────────────────────────────────────────────
-- Touch: PLACE over CANCEL on the right edge, centre at 45% height (m3-spec 2.4, 2.5). The
-- ghost moves where the ground is tapped; only PLACE confirms. 56 du keeps 44 px at s 0.8.
-- Mouse: the ghost follows the cursor, click places, R turns, Q cancels, key-cap hint strip.
local cluster = Ui.new("Frame", {
	Name = "PlaceCluster",
	Size = UDim2.fromOffset(130, 120),
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -8, 0.45, 0),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = Ui.layer("Hud", "Match"),
})
local placeBtn = Ui.button(cluster, "PLACE", Ui.LIME, Color3.fromRGB(60, 160, 20), {
	Name = "Place",
	Size = UDim2.fromOffset(130, 56),
	TextSize = 22,
})
local cancelBtn = Ui.button(cluster, "X", Ui.RED, Color3.fromRGB(170, 20, 40), {
	Name = "Cancel",
	Size = UDim2.fromOffset(56, 56),
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.fromScale(1, 1),
	TextSize = 26,
})
local hint = Ui.text(Ui.layer("Hud", "Match"), {
	Name = "PlaceHint",
	Size = UDim2.fromOffset(420, 26),
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -170),
	Text = "[CLICK] PLACE    [R] TURN    [Q] CANCEL",
	TextSize = 16,
	Visible = false,
})

function refreshPlaceBtn()
	if not placing or placing.move then
		return
	end
	local label, good
	if placing.busy then
		label, good = "...", true
	elseif teamFull() then
		label, good = Placement.SHORT.TEAM_CAP, false
	elseif fieldFull() then
		label, good = Placement.SHORT.FIELD_CAP, false
	elseif not placing.valid then
		label, good = Placement.SHORT[placing.code or ""] or "CAN'T PLACE", false
	elseif coins() < placing.unit.cost then
		label, good = Placement.SHORT.NO_COINS, false
	else
		label, good = "PLACE", true
	end
	placeBtn.Text = label
	placeBtn.TextSize = if #label > 9 then 16 else 22
	placeBtn:SetAttribute("Disabled", not good)
	if good then
		Ui.setButtonColors(placeBtn, Ui.LIME, Color3.fromRGB(60, 160, 20))
	else
		Ui.setButtonColors(placeBtn, Ui.T.button.inkOff[1], Ui.T.button.inkOff[2])
	end
end

function layoutPlacing()
	local on = placing ~= nil
	local moving = placing ~= nil and placing.move ~= nil
	local mouse = Ui.input() == "Mouse"
	cluster.Visible = on and Ui.input() == "Touch"
	-- A move has no confirm button: the tap on a legal spot moves. X still cancels.
	placeBtn.Visible = not moving
	if mouse then
		hint.Text = if moving then Strings["move.keys"] else "[CLICK] PLACE    [R] TURN    [Q] CANCEL"
		hint.Visible = on and not Ui.compact() and Prefs.get("keyHints")
	else
		hint.Text = Strings["move.tap"]
		hint.Visible = moving
	end
	hint.Position = UDim2.new(0.5, 0, 1, -(bottom.Size.Y.Offset + 16))
end
Ui.onInput(function()
	layoutPlacing()
end)
Prefs.onChange(function(key)
	if key == "keyHints" then
		layoutPlacing()
		layoutHotbar()
	end
end)
Ui.onLayout(function()
	layoutPlacing()
end)

-- Too close (Aether teardown 7, feel only): a red disc under each ninja in the way. Its radius is
-- the spacing rule, so the ghost is too close while its middle is on a disc.
local nearDiscs: { BasePart } = {}
local function markTooClose(pos: Vector3?, except: Instance?)
	local n = 0
	for _, o in if pos then otherPositions(except) else {} do
		local at = pos :: Vector3
		if Vector2.new(at.X - o.X, at.Z - o.Z).Magnitude < Config.PLACE.unitSpacing then
			n += 1
			local d = nearDiscs[n]
			if not d then
				local wide = 2 * Config.PLACE.unitSpacing
				d = Ui.new("Part", { Name = "TooClose", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, wide, wide), Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Color = GHOST_BAD, Material = Enum.Material.Neon, Transparency = Config.PLACE.tooCloseClear })
				nearDiscs[n] = d
			end
			d.CFrame = CFrame.new(o.X, at.Y + 0.15, o.Z) * CFrame.Angles(0, 0, math.pi / 2)
			d.Parent = workspace
		end
	end
	for i = n + 1, #nearDiscs do
		nearDiscs[i].Parent = nil
	end
end

local function setGhost(pos: Vector3)
	if not placing then
		return
	end
	placing.pos = pos
	local ok, code = Placement.check(mapInPlay(), pos, otherPositions(placing.move))
	placing.valid = ok
	placing.code = code
	local color = if placing.valid then GHOST_OK else GHOST_BAD
	placing.highlight.FillColor = color
	Ui.tintRing(placing.ring, if placing.valid then Ui.WHITE else GHOST_BAD)
	placing.ghost:PivotTo(CFrame.new(pos + Vector3.new(0, placing.standY, 0)) * CFrame.Angles(0, placing.facing, 0))
	placing.ring:PivotTo(CFrame.new(pos))
	markTooClose(pos, placing.move)
	refreshPlaceBtn()
end

local function stopPlacing()
	if placing then
		if placing.conn then
			placing.conn:Disconnect()
		end
		placing.ghost:Destroy()
		placing.ring:Destroy()
		placing = nil
		markTooClose(nil)
		Ui.setState("placing", false)
		layoutPlacing()
		layoutHotbar()
	end
end

local function rotate()
	if placing then
		placing.facing += math.pi / 2
		setGhost(placing.pos)
	end
end

-- The Move ghost's confirm: a legal spot sends the ninja there (the server checks again).
local function confirmMove()
	local mine = placing
	if not mine.valid then
		local _, _, reason = Placement.check(mapInPlay(), mine.pos, otherPositions(mine.move))
		Ui.toast(reason or "Can't place here")
		return
	end
	mine.busy = true
	local ok, reason = remotes.MoveUnit:InvokeServer(mine.move:GetAttribute("TowerId"), mine.pos, mine.facing)
	mine.busy = false
	if not ok then
		Ui.toast(reason or "Can't place here")
	elseif placing == mine then
		stopPlacing()
	end
end

local function confirm()
	if not placing or placing.busy then
		return
	end
	if placing.move then
		confirmMove()
		return
	end
	if teamFull() then -- the server refuses it too
		Ui.toast(Strings["team.full"]:format(teamCount(), Config.TEAM_LIMIT))
		return
	end
	if fieldFull() then
		Ui.toast(Strings["field.full"]:format(Config.FIELD_LIMIT))
		return
	end
	if not placing.valid then
		local _, _, reason = Placement.check(mapInPlay(), placing.pos, otherPositions())
		Ui.toast(reason or "Can't place here")
		return
	end
	if coins() < placing.unit.cost then
		Ui.toast("Short on coins")
		return
	end
	placing.busy = true
	refreshPlaceBtn()
	-- The reply can be slow: if the player picked another card meanwhile, leave that one alone (L2).
	local mine = placing
	local ok, reason = remotes.PlaceUnit:InvokeServer(mine.unit.id, mine.pos, mine.facing)
	mine.busy = false
	if placing ~= mine then
		if not ok then
			Ui.toast(reason or "Can't place here")
		end
		return
	end
	refreshPlaceBtn()
	if ok then
		stopPlacing()
	else
		Ui.toast(reason or "Can't place here")
	end
end

placeBtn.Activated:Connect(confirm)
cancelBtn.Activated:Connect(stopPlacing)

local selected -- forward: closes the manage panel when placing starts
local closePanel

-- `move`: the ghost of one of your ninjas on the field, instead of a new one from the hotbar.
function startPlacing(unit, move: Model?)
	if not live() then
		return
	end
	Ui.setState("gatePlacing", false) -- one ghost at a time
	if placing and placing.unit == unit and not placing.move and not move then
		stopPlacing()
		return
	end
	-- A failed rig build leaves no template (m3 review M4): say so and change nothing.
	local template = templates:FindFirstChild(unit.id)
	if not template then
		Ui.toast("This ninja is not ready yet")
		return
	end
	Ui.audio.play("hotbarSelect")
	for _, d in cards do
		if d.unit == unit and not move then
			Ui.hop(d.portrait)
		end
	end
	stopPlacing()
	closePanel()
	hidePreview()

	local ghost = template:Clone()
	for _, d in ghost:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	local highlight = Ui.new("Highlight", {
		FillColor = GHOST_OK,
		FillTransparency = 0.35,
		OutlineColor = Ui.WHITE,
		OutlineTransparency = 0.5,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		Parent = ghost,
	})
	ghost.Parent = workspace
	local ring = Ui.rangeRing(if move then move:GetAttribute("Range") or reach(unit) else reach(unit), workspace)
	local facing = 0
	if move then
		facing = select(2, move:GetPivot():ToOrientation())
	end

	placing = {
		unit = unit,
		ghost = ghost,
		standY = ghost:GetAttribute("StandY") or 0,
		ring = ring,
		highlight = highlight,
		slot = if move then nil else slotOf(unit.id),
		facing = facing,
		valid = false,
		busy = false,
		move = move,
	}
	-- Start on the ground under the screen point (50%, 42%); if that ray misses the map,
	-- 8 studs in front of the hero (m3-spec 2.5 step 1). Taps then move it.
	local start: Vector3?
	if move then
		start = move:GetPivot().Position -- a Move ghost starts on its ninja
		placing.conn = move.AncestryChanged:Connect(function()
			if not move:IsDescendantOf(workspace) then
				stopPlacing()
			end
		end)
	else
		local v = camera.ViewportSize
		start = groundHit(camera:ViewportPointToRay(v.X * 0.5, v.Y * 0.42))
		local b = Config.PLACE.bounds
		if not start or start.X < b.minX or start.X > b.maxX or start.Z < b.minZ or start.Z > b.maxZ then
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			start = if root then root.Position + root.CFrame.LookVector * 8 else Vector3.zero
		end
	end
	setGhost(Vector3.new(start.X, workspace:GetAttribute("GroundY") or 0, start.Z))
	Ui.setState("placing", true)
	layoutPlacing()
	layoutHotbar()
end

local function usingMouse(): boolean
	local t = UserInputService:GetLastInputType()
	return t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.MouseButton2 or t == Enum.UserInputType.Keyboard
end

RunService.RenderStepped:Connect(function()
	if placing and Ui.input() == "Mouse" and usingMouse() and UserInputService.MouseEnabled then
		local m = UserInputService:GetMouseLocation()
		local hit = groundHit(camera:ViewportPointToRay(m.X, m.Y))
		if hit then
			setGhost(hit)
		end
	end
end)

-- ── Manage panel ───────────────────────────────────────────────────────────
local panel = Ui.sheet(Ui.layer("Panels", "Match"), {
	Name = "Manage",
	Size = UDim2.fromOffset(440, 262),
	Position = UDim2.new(0, 16, 0.5, 0),
	AnchorPoint = Vector2.new(0, 0.5),
	Visible = false,
})

local pName = Ui.fitName(Ui.text(panel, { Font = Ui.DISPLAY, TextSize = 26, Size = UDim2.fromOffset(116, 28), Position = UDim2.fromOffset(44, 8), TextXAlignment = Enum.TextXAlignment.Left }), 13)
local pElement: Frame? = nil
-- "Storm Kunai +2, Gale Charm +1" under the name, or nothing (m6-spec 9.6).
local pGear = Ui.text(panel, { Name = "Gear", TextSize = 14, TextWrapped = true, Visible = false, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(255, 214, 90) })
local pRarity = Ui.text(panel, { TextSize = 14, Size = UDim2.fromOffset(150, 16), Position = UDim2.fromOffset(12, 36), TextXAlignment = Enum.TextXAlignment.Left })
local portraitHolder = Ui.new("Frame", { Size = UDim2.fromOffset(150, 170), Position = UDim2.fromOffset(4, 54), BackgroundTransparency = 1, Parent = panel })
local countChip = Ui.new("Frame", { Size = UDim2.fromOffset(52, 22), Position = UDim2.fromOffset(10, 230), BackgroundColor3 = Ui.INK, Parent = panel })
Ui.corner(countChip, 6)
Ui.stroke(countChip, Ui.LINE, 1.5, true)
local pCount = Ui.text(countChip, { Size = UDim2.fromScale(1, 1), TextSize = 14 })

local right = Ui.new("Frame", { Size = UDim2.fromOffset(272, 248), Position = UDim2.fromOffset(160, 7), BackgroundTransparency = 1, Parent = panel })

local function row(y, label, top, bottom)
	local r = Ui.new("Frame", { Size = UDim2.fromOffset(272, 26), Position = UDim2.fromOffset(0, y), BackgroundColor3 = Ui.WHITE, Parent = right })
	Ui.corner(r, 6)
	Ui.gradient(r, top, bottom, 0)
	Ui.stroke(r, Ui.INK, 1.5, true)
	local word = Ui.text(r, { Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.fromOffset(10, 0), Text = label, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left })
	if Ui.art(r, `stat_{if label == "Cooldown" then "speed" else string.lower(label)}`, { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(4, 4) }) then
		word.Position = UDim2.fromOffset(26, 0)
	end
	return Ui.text(r, { Size = UDim2.new(0.5, -10, 1, 0), Position = UDim2.fromScale(0.5, 0), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, RichText = true })
end

local levelRow = Ui.new("Frame", { Size = UDim2.fromOffset(272, 26), BackgroundColor3 = Ui.INK, Parent = right })
Ui.corner(levelRow, 6)
Ui.text(levelRow, { Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.fromOffset(10, 0), Text = "TIER", Font = Ui.DISPLAY, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left })
local vLevel = Ui.text(levelRow, { Size = UDim2.new(0.5, -10, 1, 0), Position = UDim2.fromScale(0.5, 0), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, RichText = true })
local vDamage = row(32, "Damage", Color3.fromRGB(190, 40, 50), Color3.fromRGB(110, 20, 30))
local vRange = row(62, "Range", Color3.fromRGB(190, 160, 30), Color3.fromRGB(110, 90, 10))
local vCooldown = row(92, "Cooldown", Color3.fromRGB(40, 110, 200), Color3.fromRGB(20, 60, 120))

-- "strong vs [mark] WIND . weak vs [mark] FIRE"
local matchLine = Ui.new("Frame", { Name = "Matchups", Size = UDim2.fromOffset(272, 18), Position = UDim2.fromOffset(2, 120), BackgroundTransparency = 1, Parent = right })
Ui.new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 4),
	Parent = matchLine,
})
local function fillMatchups(element: string)
	for _, c in matchLine:GetChildren() do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
	local order = 0
	local function word(text, color)
		order += 1
		Ui.text(matchLine, { Text = text, TextSize = 13, TextColor3 = color, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 18), LayoutOrder = order })
	end
	local function mark(el)
		order += 1
		Ui.elementDisc(matchLine, el, 18, { LayoutOrder = order })
	end
	local strong, weak = Elements.beats[element], element
	word("strong vs", Color3.fromRGB(190, 190, 200))
	mark(strong)
	word(string.upper(strong), Ui.T.element[strong].bright)
	local from = order
	word(" .  weak vs", Color3.fromRGB(190, 190, 200))
	mark(weak)
	word(string.upper(weak), Ui.T.element[weak].bright)
	-- Phones show "strong" only (ui-system 4.3).
	for _, c in matchLine:GetChildren() do
		if c:IsA("GuiObject") and c.LayoutOrder > from then
			c:SetAttribute("Weak", true)
			c.Visible = not Ui.compact()
		end
	end
end

local upLabel = Ui.text(right, { Size = UDim2.fromOffset(130, 18), Position = UDim2.fromOffset(2, 122), Text = "UPGRADE", Font = Ui.DISPLAY, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left })
local vTotal = Ui.text(right, { Size = UDim2.fromOffset(140, 18), Position = UDim2.fromOffset(130, 122), TextSize = 13, TextColor3 = Color3.fromRGB(190, 190, 200), TextXAlignment = Enum.TextXAlignment.Right })
local upgradeBtn = Ui.button(right, "UPGRADE", Ui.LIME, Color3.fromRGB(60, 160, 20), { Size = UDim2.fromOffset(272, 40), Position = UDim2.fromOffset(0, 160), TextSize = 22 })
local targetBtn = Ui.button(right, "TARGET", Color3.fromRGB(60, 120, 255), Color3.fromRGB(170, 60, 230), { Size = UDim2.fromOffset(132, 40), Position = UDim2.fromOffset(0, 206), TextSize = 16 })
local sellBtn = Ui.button(right, "SELL", Color3.fromRGB(250, 60, 110), Color3.fromRGB(200, 20, 60), { Size = UDim2.fromOffset(132, 40), Position = UDim2.fromOffset(140, 206), TextSize = 20 })
local moveBtn = Ui.button(right, Strings["move.button"], Ui.T.button.gold[1], Ui.T.button.gold[2], { Name = "Move", Size = UDim2.fromOffset(88, 40), Position = UDim2.fromOffset(92, 206), TextSize = 18 })

-- Teammate's unit: stats show, the three buttons hide, one line names the owner (m3-spec 2.6).
local ownerLine = Ui.fitName(Ui.text(right, { Name = "Owner", Size = UDim2.fromOffset(272, 40), Position = UDim2.fromOffset(0, 160), TextSize = 16, TextColor3 = Color3.fromRGB(190, 190, 200), TextWrapped = true, Visible = false }))

-- The close seal, on the Panels layer, pinned to the panel's top right corner.
local closeBtn = Ui.closeSeal(Ui.layer("Panels", "Match"))
closeBtn.Visible = false

-- Regular: ui-system 4.3, 440 x 262 du at left centre, TARGET, MOVE, SELL under UPGRADE.
-- Compact: 320 x 206 du at top right, no portrait, four stat rows, UPGRADE, TARGET, MOVE, SELL in
-- one row of 71 x 56 du (44 px at s 0.8).
local statRows = { levelRow, vDamage.Parent :: Frame, vRange.Parent :: Frame, vCooldown.Parent :: Frame }
local function layoutPanel()
	local compact = Ui.compact()
	portraitHolder.Visible = not compact
	countChip.Visible = not compact
	pRarity.Visible = not compact
	matchLine.Position = UDim2.fromOffset(2, if compact then 84 else 120)
	for _, c in matchLine:GetChildren() do
		if c:IsA("GuiObject") and c:GetAttribute("Weak") then
			c.Visible = not compact
		end
	end
	upLabel.Visible = not compact
	vTotal.Visible = not compact
	if compact then
		panel.Size, panel.AnchorPoint, panel.Position = UDim2.fromOffset(320, 206), Vector2.new(1, 0), UDim2.new(1, -12, 0, 8)
		pName.TextSize, pName.Position = 22, UDim2.fromOffset(40, 6)
		right.Size, right.Position = UDim2.fromOffset(296, 164), UDim2.fromOffset(12, 36)
		for i, r in statRows do
			r.Size, r.Position = UDim2.fromOffset(296, 20), UDim2.fromOffset(0, (i - 1) * 21) -- room for the matchup line
		end
		upgradeBtn.Size, upgradeBtn.Position, upgradeBtn.TextSize = UDim2.fromOffset(71, 56), UDim2.fromOffset(0, 104), 15
		targetBtn.Size, targetBtn.Position, targetBtn.TextSize = UDim2.fromOffset(71, 56), UDim2.fromOffset(75, 104), 12
		moveBtn.Size, moveBtn.Position, moveBtn.TextSize = UDim2.fromOffset(71, 56), UDim2.fromOffset(150, 104), 15
		sellBtn.Size, sellBtn.Position, sellBtn.TextSize = UDim2.fromOffset(71, 56), UDim2.fromOffset(225, 104), 15
		ownerLine.Size, ownerLine.Position = UDim2.fromOffset(296, 56), UDim2.fromOffset(0, 104)
	else
		panel.Size, panel.AnchorPoint, panel.Position = UDim2.fromOffset(440, 262), Vector2.new(0, 0.5), UDim2.new(0, 16, 0.5, 0)
		pName.TextSize, pName.Position = 26, UDim2.fromOffset(44, 8)
		right.Size, right.Position = UDim2.fromOffset(272, 248), UDim2.fromOffset(160, 7)
		for i, r in statRows do
			r.Size, r.Position = UDim2.fromOffset(272, 26), UDim2.fromOffset(0, if i == 1 then 0 else 32 + (i - 2) * 30)
		end
		-- 50 du keeps 44 px at the touch floor scale 0.88 (Tablet); 40 du was 35 px (m3 review M5).
		upgradeBtn.Size, upgradeBtn.Position, upgradeBtn.TextSize = UDim2.fromOffset(272, 50), UDim2.fromOffset(0, 142), 22
		targetBtn.Size, targetBtn.Position, targetBtn.TextSize = UDim2.fromOffset(88, 50), UDim2.fromOffset(0, 196), 14
		moveBtn.Size, moveBtn.Position, moveBtn.TextSize = UDim2.fromOffset(88, 50), UDim2.fromOffset(92, 196), 18
		sellBtn.Size, sellBtn.Position, sellBtn.TextSize = UDim2.fromOffset(88, 50), UDim2.fromOffset(184, 196), 17
		ownerLine.Size, ownerLine.Position = UDim2.fromOffset(272, 50), UDim2.fromOffset(0, 142)
	end
end
local panelHome = panel.Position
Ui.onLayout(function()
	layoutPanel()
	panelHome = panel.Position
end)
layoutPanel()
panelHome = panel.Position

local selRing: Model? = nil
local selConns = {}
local selRange = 0

local function fmt(n: number): string
	return if n == math.floor(n) then tostring(n) else string.format("%.2f", n):gsub("0$", "")
end

local function stat(now: number, nextV: number?): string
	if not nextV or nextV == now then
		return fmt(now)
	end
	return `{fmt(now)} <font color="#dddddd">&gt;</font> <font color="#9dff5a">{fmt(nextV)}</font>`
end

-- MOVE counts its wait down, greyed, per ninja (MV-3).
local moveGrey: boolean? = nil
local function refreshMove()
	if not selected then
		return
	end
	local left = math.ceil((selected:GetAttribute("MoveAt") or 0) - workspace:GetServerTimeNow())
	local word = Strings["move.button"]
	moveBtn.Text = if left > 0 then `{word}{if Ui.compact() then "\n" else " "}{left}` else word
	local grey = left > 0
	if grey ~= moveGrey then
		moveGrey = grey
		local colors = if grey then Ui.T.button.disabled else Ui.T.button.gold
		Ui.setButtonColors(moveBtn, colors[1], colors[2])
	end
end

local function refreshPanel()
	if not selected then
		return
	end
	local unit = Placement.unit(selected:GetAttribute("UnitId"))
	local level = selected:GetAttribute("Level") or 1
	local cur = unit.levels[level]
	local nxt = unit.levels[level + 1]
	local mine = selected:GetAttribute("Owner") == player.UserId

	pName.Text = unit.name
	pRarity.Text = unit.rarity
	pRarity.TextColor3 = Ui.RARITY[unit.rarity] or Ui.WHITE
	local n = 0
	local f = towersFolder()
	for _, m in (if f then f:GetChildren() else {}) do
		if m:GetAttribute("UnitId") == unit.id and m:GetAttribute("Owner") == player.UserId and not m:GetAttribute("Sold") then
			n += 1
		end
	end
	pCount.Text = `x{n}` -- how many of this ninja you have out

	-- In-match upgrade is a Tier; the saved Level scales damage (m4-spec 7.4, 7.6).
	vLevel.Text = if nxt then `{level} <font color="#dddddd">&gt;</font> <font color="#9dff5a">{level + 1}</font>` else `{level} (max)`
	-- The War Banner's Sharper Steel adds to every ninja (m7-spec 4.1).
	local lf = Progress.power(selected:GetAttribute("OwnerLevel"), selected:GetAttribute("OwnerStars"), selected:GetAttribute("OwnerGearDamage"))
		+ 0.01 * (workspace:GetAttribute("BannerSteel") or 0)
	local charm = selected:GetAttribute("OwnerGearRange") or 0
	local range = cur.range + charm
	vDamage.Text = stat(Progress.round(cur.damage * lf), nxt and Progress.round(nxt.damage * lf))
	vRange.Text = stat(range, nxt and nxt.range + charm)
	local gearLine = Gear.line(selected:GetAttribute("OwnerGear"))
	pGear.Visible = gearLine ~= ""
	local compact = Ui.compact()
	pGear.Text = gearLine
	if compact then
		pGear.Size, pGear.Position, pGear.TextSize = UDim2.fromOffset(128, 34), UDim2.fromOffset(160, 2), 14
		pGear.Text = gearLine:gsub(", ", "\n")
	else
		pGear.Size, pGear.Position, pGear.TextSize = UDim2.fromOffset(150, 34), UDim2.fromOffset(12, 54), 13
	end
	-- The portrait gives the line its room.
	portraitHolder.Size = UDim2.fromOffset(150, if pGear.Visible then 138 else 170)
	portraitHolder.Position = UDim2.fromOffset(4, if pGear.Visible then 88 else 54)
	vCooldown.Text = stat(cur.cooldown, nxt and nxt.cooldown) .. "s"
	vTotal.Text = `Spent {selected:GetAttribute("Spent") or 0}`

	if nxt then
		upgradeBtn.Text = `UPGRADE  {nxt.cost}`
		if coins() >= nxt.cost then
			Ui.setButtonColors(upgradeBtn, Ui.LIME, Color3.fromRGB(60, 160, 20))
		else
			Ui.setButtonColors(upgradeBtn, Ui.T.button.inkOff[1], Ui.T.button.inkOff[2])
		end
	else
		upgradeBtn.Text = "MAX LEVEL"
		Ui.setButtonColors(upgradeBtn, Ui.T.button.inkOff[1], Ui.T.button.inkOff[2])
	end
	targetBtn.Text = `TARGET\n{string.upper(selected:GetAttribute("Target") or "First")}`
	local share = if workspace:GetAttribute("MatchState") == "Vote" then Config.SELL_REFUND_PREWAVE else Config.SELL_REFUND
	sellBtn.Text = `SELL  {math.floor((selected:GetAttribute("Spent") or 0) * share)}`
	upgradeBtn.Visible, targetBtn.Visible, sellBtn.Visible, moveBtn.Visible = mine, mine, mine, mine
	refreshMove()
	ownerLine.Visible = not mine
	if not mine then
		local owner = Players:GetPlayerByUserId(selected:GetAttribute("Owner") or 0)
		ownerLine.Text = `{if owner then owner.DisplayName else "A teammate"}'s unit`
	end
	if Ui.compact() then
		upgradeBtn.Text = if nxt then `UP\n{nxt.cost}` else "MAX"
		targetBtn.Text = string.upper(selected:GetAttribute("Target") or "First")
		sellBtn.Text = `SELL\n{math.floor((selected:GetAttribute("Spent") or 0) * share)}`
	end

	if range ~= selRange then
		if selRing then
			selRing:Destroy()
		end
		selRange = range
		selRing = Ui.rangeRing(range, workspace)
	end
	if selRing then -- follows a moving ninja
		local p = spotOf(selected)
		selRing:PivotTo(CFrame.new(p.X, workspace:GetAttribute("GroundY") or 0, p.Z))
	end
end

function closePanel()
	GatePanel.close() -- one sheet at a time: every close path closes both
	for _, c in selConns do
		c:Disconnect()
	end
	table.clear(selConns)
	if selRing then
		selRing:Destroy()
		selRing = nil
	end
	selRange = 0
	if selected then
		selected:SetAttribute("Picked", nil)
	end
	selected = nil
	Ui.hidePanel(panel)
	closeBtn.Visible = false
	Ui.setState("panel", false)
	Ui.setState("manage", false)
end

local function openPanel(model: Model)
	if selected == model then
		return
	end
	closePanel()
	selected = model
	model:SetAttribute("Picked", true) -- full build while its panel is open (FarUnits)
	Ui.setState("panel", true)
	Ui.setState("manage", true)
	for _, c in portraitHolder:GetChildren() do
		c:Destroy() -- kept until now, so the closing panel does not lose it first
	end
	Ui.portrait(portraitHolder, model:GetAttribute("UnitId"), { Size = UDim2.fromScale(1, 1) })
	local unit = Placement.unit(model:GetAttribute("UnitId"))
	if pElement then
		pElement:Destroy()
	end
	pElement = Ui.elementDisc(panel, unit.element, 32, { Name = "Element", Position = UDim2.fromOffset(8, 6) })
	fillMatchups(unit.element)
	table.insert(selConns, model.AttributeChanged:Connect(refreshPanel))
	table.insert(selConns, model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then
			closePanel()
		end
	end))
	Ui.showPanel(panel, { home = panelHome, render = refreshPanel })
	closeBtn.Visible = true
end

-- Keep the close button pinned to the panel's top-right corner (it lives outside the CanvasGroup).
RunService.RenderStepped:Connect(function()
	if closeBtn.Visible then
		refreshMove()
		local p, s = panel.AbsolutePosition, panel.AbsoluteSize
		local root = closeBtn.Parent :: GuiObject
		local k = Ui.scale()
		-- Compact: the panel touches the right edge, so the seal sits inside its corner.
		local inset = if Ui.compact() then 24 * k else 6
		closeBtn.Position = UDim2.fromOffset((p.X + s.X - inset - root.AbsolutePosition.X) / k, (p.Y + inset - root.AbsolutePosition.Y) / k)
	end
end)

local busy = false -- one manage request at a time (a double tap sends one)
local function request(fn: RemoteFunction)
	if not selected or busy then
		return
	end
	busy = true
	local pos = selected:GetPivot().Position
	local ok, reason = fn:InvokeServer(selected:GetAttribute("TowerId"))
	busy = false
	if ok and fn == remotes.SellUnit then
		Ui.audio.play("sell", pos)
	end
	if not ok and reason then
		Ui.toast(reason)
	end
end

upgradeBtn.Activated:Connect(function()
	request(remotes.UpgradeUnit)
end)
targetBtn.Activated:Connect(function()
	request(remotes.TargetUnit)
end)
sellBtn.Activated:Connect(function()
	request(remotes.SellUnit)
end)
moveBtn.Activated:Connect(function()
	local model = selected
	if not model or model:GetAttribute("Moving") then
		return
	end
	local left = (model:GetAttribute("MoveAt") or 0) - workspace:GetServerTimeNow()
	if left > 0 then
		Ui.toast(Strings["move.wait"]:format(math.ceil(left)))
		return
	end
	startPlacing(Placement.unit(model:GetAttribute("UnitId")), model)
end)
closeBtn.Activated:Connect(closePanel)

local function openGate(model: Model)
	if GatePanel.current() ~= model then
		closePanel()
		GatePanel.open(model)
	end
end

local function centreOf(m: Instance): (Vector2, boolean)
	local sp, onScreen = camera:WorldToScreenPoint((m :: Model):GetPivot().Position + Vector3.new(0, 1.5, 0))
	return Vector2.new(sp.X, sp.Y), onScreen
end

-- The unit a tap means and how far the tap is from its centre: the one under the ray, else the
-- one drawn within 44 px, nearest first, own units winning ties (m3-spec 2.6). Pixels, so it
-- does not shrink on a zoomed-out phone.
local function unitAt(screen: Vector2): (Instance?, number)
	local f = towersFolder()
	if not f then
		return nil, math.huge
	end
	local ray = camera:ScreenPointToRay(screen.X, screen.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { f }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
	local model = hit and hit.Instance
	while model and not (model:IsA("Model") and model:GetAttribute("TowerId")) do
		model = model.Parent
	end
	if model then
		return model, (centreOf(model) - screen).Magnitude
	end
	local best, bestOwn = Config.UI.pickRadius, false
	for _, m in f:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("TowerId") and not m:GetAttribute("Sold") then
			local at, onScreen = centreOf(m)
			if onScreen then
				local d = (at - screen).Magnitude
				local own = m:GetAttribute("Owner") == player.UserId
				if d < best - 0.5 or (math.abs(d - best) <= 0.5 and own and not bestOwn) then
					model, best, bestOwn = m, d, own
				end
			end
		end
	end
	return model, if model then best else math.huge
end

local function targetAt(screen: Vector2): (Instance?, Model?)
	local unit, unitD = unitAt(screen)
	local gate, gateD = GatePanel.pick(screen)
	if unit and gate then
		if unitD <= Config.UI.pickRadius and gateD < unitD - 0.5 then
			unit = nil
		else
			gate = nil
		end
	end
	return unit, gate
end

-- Tap or click a unit to manage it, or a gate to open its panel. A tap anywhere else closes.
local function selectAt(screen: Vector2)
	if not towersFolder() or GatePanel.covers(screen) then
		return
	end
	local unit, gate = targetAt(screen)
	if unit then
		openPanel(unit :: Model)
	elseif gate then
		openGate(gate)
	else
		closePanel()
	end
end

-- Mouse hover: the gate under the pointer lights up (3.5.1). Touch has the tap.
RunService.RenderStepped:Connect(function()
	local model: Model? = nil
	if Ui.input() == "Mouse" and not placing and not Ui.state.gatePlacing and not Ui.state.flagging and player:GetAttribute("Scene") == "Match" and live() then
		local at = UserInputService:GetMouseLocation() - game:GetService("GuiService"):GetGuiInset()
		if not GatePanel.covers(at) then
			local _, gate = targetAt(at)
			model = gate
		end
	end
	GatePanel.hover(model)
end)

-- ── Input ──────────────────────────────────────────────────────────────────
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five }

UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB then
		GatePanel.close() -- Esc reaches us as processed: the Roblox menu takes it too
	end
	if processed or player:GetAttribute("Scene") ~= "Match" then -- no placing from the lobby
		return
	end
	if input.UserInputType == Enum.UserInputType.Keyboard then
		local slot = table.find(KEYS, input.KeyCode)
		if slot and cards[slot] then
			startPlacing(cards[slot].unit)
		elseif placing then
			if input.KeyCode == Enum.KeyCode.R then
				rotate()
			elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.X then
				stopPlacing()
			elseif input.KeyCode == Enum.KeyCode.E then
				confirm()
			end
		elseif selected and input.KeyCode == Enum.KeyCode.E then
			request(remotes.UpgradeUnit)
		end
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
		if Ui.state.flagging then -- the rally flag takes the click (Flag.client)
			Ui.hooks.flagTap(Vector2.new(input.Position.X, input.Position.Y))
		elseif Ui.state.gatePlacing then -- GatePlace's ghost takes the click
			Ui.hooks.gateConfirm()
		elseif placing then
			confirm()
		else
			selectAt(Vector2.new(input.Position.X, input.Position.Y))
		end
	end
end)

-- A world tap (screen point, AbsolutePosition space). Taps that start in a thumb reserve are
-- ignored. Placing: the ghost moves there. Otherwise: pick a unit or close the panel.
local function tapScreen(p: Vector2)
	if Ui.inReserve(p) then
		return "reserve"
	end
	if Ui.state.flagging then
		Ui.hooks.flagTap(p)
		return "flag"
	end
	if Ui.state.gatePlacing then -- the tap moves GatePlace's ghost
		return Ui.hooks.gateTap(p)
	end
	if placing then
		local hit = groundHit(camera:ScreenPointToRay(p.X, p.Y))
		if hit then
			setGhost(hit)
			if placing.move then -- one tap moves; a bad spot says why
				task.spawn(confirm)
			end
		end
		return if placing and placing.pos then { placing.pos.X, placing.pos.Z } else nil
	end
	selectAt(p)
	local gate = GatePanel.current()
	if gate then
		return "gate:" .. gate:GetAttribute("GateId")
	end
	return if selected then selected:GetAttribute("TowerId") else false
end
Ui.hooks.tapScreen = tapScreen
Ui.hooks.clearWorldUi = function()
	stopPlacing()
	closePanel()
end
Ui.hooks.tapWorld = function(pos: Vector3)
	local sp = camera:WorldToScreenPoint(pos)
	return tapScreen(Vector2.new(sp.X, sp.Y))
end

-- TouchTapInWorld does not fire for taps on our buttons, so PLACE never moves the ghost,
-- and camera drags are not taps (m3-spec 2.5).
-- Its position is in viewport pixels (top inset included; measured in Studio, S3), so the
-- inset comes off before the reserve test and the screen ray.
UserInputService.TouchTapInWorld:Connect(function(position, processedByUI)
	if processedByUI or player:GetAttribute("Scene") ~= "Match" then
		return
	end
	local inset = game:GetService("GuiService"):GetGuiInset()
	tapScreen(position - inset)
end)

player:GetAttributeChangedSignal("Coins"):Connect(function()
	local n = coins()
	local time = if n < cashValue.Value then 0.23 else 0.17
	TweenService:Create(cashValue, TweenInfo.new(time, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), { Value = n }):Play()
	refreshCards()
	refreshPanel()
end)

player:GetAttributeChangedSignal("UnitCount"):Connect(function()
	refreshTeam()
	refreshPlaceBtn()
end)
workspace:GetAttributeChangedSignal("FieldCount"):Connect(function()
	refreshTeam()
	refreshPlaceBtn()
end)

Ui.onState(function(key: string, value: any)
	if key == "gatePlacing" and value then
		stopPlacing()
		closePanel()
	end
end)

workspace:GetAttributeChangedSignal("MatchState"):Connect(function()
	if not live() then
		stopPlacing()
		closePanel()
	end
end)

-- ── Element marks over placed units (16 mark, within 60 studs) ────────────
local unitMarks = Instance.new("Folder")
unitMarks.Name = "UnitMarks"
unitMarks.Parent = player:WaitForChild("PlayerGui")
local marked = {}

local function markUnit(model: Instance)
	if marked[model] or not model:IsA("Model") or not model:GetAttribute("TowerId") then
		return
	end
	marked[model] = true
	local unit = Placement.unit(model:GetAttribute("UnitId"))
	local element = model:GetAttribute("Element") or (unit and unit.element)
	if not element then
		marked[model] = nil
		return
	end
	local _, size = model:GetBoundingBox()
	local gui = Ui.new("BillboardGui", {
		Name = "Mark",
		Size = UDim2.fromOffset(22, 22),
		StudsOffsetWorldSpace = Vector3.new(0, size.Y / 2 + 1.2, 0),
		MaxDistance = 60,
		AlwaysOnTop = false,
		ResetOnSpawn = false,
		Adornee = model:FindFirstChild("HumanoidRootPart") or model:WaitForChild("HumanoidRootPart", 5) or model:FindFirstChildWhichIsA("BasePart"),
		Parent = unitMarks,
	})
	Ui.elementDisc(gui, element, 22)
	marked[model] = gui
	model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) and typeof(marked[model]) == "Instance" then
			marked[model]:Destroy()
			marked[model] = nil
		end
	end)
end

task.spawn(function()
	local match = workspace:WaitForChild("Match")
	local function hook(f: Instance)
		for _, m in f:GetChildren() do
			markUnit(m)
		end
		f.ChildAdded:Connect(function(m)
			task.wait() -- attributes land with the model
			markUnit(m)
		end)
	end
	local f = match:FindFirstChild("Towers") or match:WaitForChild("Towers")
	hook(f)
	match.ChildAdded:Connect(function(c)
		if c.Name == "Towers" then
			hook(c)
		end
	end)
end)

-- Twice a second only the marks nearest the camera stay on (A320): each one is its own draw calls.
task.spawn(function()
	while true do
		task.wait(0.5)
		local cam = workspace.CurrentCamera.CFrame.Position
		local found = {}
		for _, gui in marked do
			local at = typeof(gui) == "Instance" and gui.Adornee
			if at then
				table.insert(found, { gui = gui, d = (at.Position - cam).Magnitude })
			end
		end
		table.sort(found, function(a, b)
			return a.d < b.d
		end)
		local cap = if Prefs.get("lowDetail") then Config.PERF.unitMarks.low else Config.PERF.unitMarks.full
		for i, f in found do
			f.gui.Enabled = i <= cap
		end
	end
end)

refreshCards()

-- The saved squad (m5-spec 7.4): 5 slots, { uid, unitId, level, stars } or false. Each card is
-- rebuilt for its ninja, or drawn empty. Placing stops if the squad changes under it.
local loadoutSeen = 0 -- payloads applied (Studio checks read it)
local function applyLoadout(payload: any)
	if type(payload) ~= "table" then
		return
	end
	loadoutSeen += 1
	if placing then
		stopPlacing()
	end
	table.clear(cardGear)
	for i = 1, Config.HOTBAR_SLOTS do
		local s = payload[i]
		local unit = type(s) == "table" and Units.get(s.unitId) or nil
		if unit and type(s.gear) == "table" then
			cardGear[unit.id] = { damage = tonumber(s.gear.damage) or 0, range = tonumber(s.gear.range) or 0 }
		end
		buildCard(i, unit)
		local c = cards[i]
		local label = c and c.tag:FindFirstChild("Level") :: TextLabel?
		if label and type(s) == "table" then
			label.Text = `Level {s.level or 1}`
		end
	end
	layoutHotbar()
	refreshCards()
end
remotes:WaitForChild("Loadout").OnClientEvent:Connect(applyLoadout)

-- Review M1: a Loadout fired before this handler connected would leave five empty cards for
-- the whole match. Ask once now, and retry while the profile is still loading.
local function askLoadout(): boolean
	local get = remotes:WaitForChild("LoadoutGet", 30) :: RemoteFunction?
	if not get then
		return false
	end
	for _ = 1, 20 do
		if loadoutSeen > 0 then
			return true
		end
		local ok, _, payload = get:InvokeServer()
		if ok and loadoutSeen == 0 then
			applyLoadout(payload)
			return true
		end
		task.wait(1.5)
	end
	return false
end
task.spawn(askLoadout)

-- Studio only: lets Studio MCP checks open the manage panel and the range preview without a mouse.
if RunService:IsStudio() then
	local dev = Instance.new("BindableFunction")
	dev.Name = "DevDeploy"
	dev.OnInvoke = function(op: string, arg: any)
		if op == "forgetLoadout" then -- as if no Loadout had ever reached this client (R2)
			applyLoadout({ false, false, false, false, false })
			loadoutSeen = 0
			return true
		elseif op == "askLoadout" then
			return askLoadout()
		elseif op == "cards" then
			local out = {}
			for i = 1, Config.HOTBAR_SLOTS do
				local c = cards[i]
				out[i] = if c and c.unit then c.unit.id else "-"
			end
			return { cards = table.concat(out, ","), seen = loadoutSeen }
		elseif op == "open" then
			local f = towersFolder()
			for _, m in (if f then f:GetChildren() else {}) do
				if m:GetAttribute("TowerId") == arg then
					openPanel(m)
					return true
				end
			end
			return false
		elseif op == "close" then
			closePanel()
			return true
		elseif op == "openGate" then -- the panel of gate `arg`, as a tap on it would
			for _, g in workspace.Match.Gates:GetChildren() do
				if g:GetAttribute("GateId") == arg then
					openGate(g)
					return GatePanel.debug()
				end
			end
			return false
		elseif op == "gate" then
			return GatePanel.debug()
		elseif op == "gatePixels" then -- WG7: each gate's pick area, and its open panel
			local out = {}
			for _, g in workspace.Match.Gates:GetChildren() do
				openGate(g)
				task.wait(0.3)
				table.insert(out, GatePanel.debug())
			end
			closePanel()
			return out
		elseif op == "gateBuy" then -- the big button's path
			GatePanel.buy()
			return GatePanel.debug()
		elseif op == "team" then -- the counter: text, red glow, size in px
			return { field = if fieldTag.Visible then fieldText.Text else nil, text = teamText.Text, full = teamGlow.Visible, visible = teamChip.Visible, size = { teamChip.AbsoluteSize.X, teamChip.AbsoluteSize.Y }, pos = { teamChip.AbsolutePosition.X, teamChip.AbsolutePosition.Y } }
		elseif op == "preview" then
			local c = cards[arg]
			if c then
				showPreview(c.unit)
			end
			return preview ~= nil
		elseif op == "hide" then
			hidePreview()
			return true
		elseif op == "pick" then -- the hotbar card's path: start placing slot `arg`
			local c = cards[arg]
			if c then
				startPlacing(c.unit)
			end
			return placing ~= nil
		elseif op == "cancel" then
			stopPlacing()
			return true
		elseif op == "sell" then -- the Sell button's path on unit `arg`
			local f = towersFolder()
			for _, m in (if f then f:GetChildren() else {}) do
				if m:GetAttribute("TowerId") == arg then
					openPanel(m)
					request(remotes.SellUnit)
					return true
				end
			end
			return false
		elseif op == "toast" then
			Ui.toast(arg or "Test")
			return true
		elseif op == "state" then -- placing and panel state for the S3 checks
			local cr = cluster.AbsolutePosition
			return {
				placing = placing ~= nil,
				pos = if placing and placing.pos then { placing.pos.X, placing.pos.Z } else nil,
				valid = placing and placing.valid,
				place = placeBtn.Text,
				placeBtn = { placeBtn.AbsoluteSize.X, placeBtn.AbsoluteSize.Y },
				cancelBtn = { cancelBtn.AbsoluteSize.X, cancelBtn.AbsoluteSize.Y },
				cluster = cluster.Visible and { cr.X, cr.Y, cluster.AbsoluteSize.X, cluster.AbsoluteSize.Y } or false,
				hint = hint.Visible,
				tip = tip.Visible and tipStats.Text or false,
				panel = selected and selected:GetAttribute("TowerId") or false,
				ring = placing and placing.ring:FindFirstChildWhichIsA("BasePart") and placing.ring:FindFirstChildWhichIsA("BasePart").Color:ToHex() or nil,
			}
		end
		return nil
	end
	dev.Parent = script
end
