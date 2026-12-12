-- Deploying units: cash counter, the 5-slot hotbar, the placement ghost, and the manage panel.
-- Pick a card (or press 1-5): a green ghost with a dashed range ring follows the cursor
-- (or moves where you tap). Place, Rotate, Cancel. Tap a placed unit to manage it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Placement = require(ReplicatedStorage.Shared.Placement)
local Units = require(ReplicatedStorage.Shared.Units)
local Ui = require(script.Parent.Ui)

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
	Parent = Ui.layer("Hud"),
})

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

-- Unit cards.
local cards = {}
local slots = {} -- every hotbar slot: { card, key }
local startPlacing -- forward
local showPreview, hidePreview -- forward
local placing = nil -- { unit, ghost, standY, ring, menu, highlight, facing, pos, valid, busy }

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
	preview = { unit = unit, ring = Ui.rangeRing(unit.levels[1].range, workspace) }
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

for i = 1, Config.HOTBAR_SLOTS do
	local unit = Units.get(Config.HOTBAR[i])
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
		Ui.gradient(card, Color3.fromRGB(96, 96, 108), Color3.fromRGB(34, 34, 40))
		Ui.portrait(card, unit.id, { Size = UDim2.fromScale(1, 1) })
		local tone = Ui.T.element[unit.element]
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
		-- Element mark (20 in a 26 disc), top left.
		local disc = Ui.elementDisc(card, unit.element, 26, { Name = "Element", Position = UDim2.fromOffset(4, 4), ZIndex = 3 })
		local discScale = Ui.new("UIScale", { Parent = disc })
		-- 13 du text: 11.4 px at the smallest regular s (0.88, touch tablets). Text floor 11 px.
		local tag = Ui.new("Frame", {
			Size = UDim2.fromOffset(36, 16),
			Position = UDim2.fromOffset(33, 9),
			BackgroundColor3 = Ui.INK,
			Parent = card,
		})
		Ui.corner(tag, 6)
		Ui.text(tag, { Size = UDim2.fromScale(1, 1), Text = "Lv.1", TextSize = 13, NoStroke = true })
		local rarityText = Ui.text(card, {
			Size = UDim2.new(1, -8, 0, 12),
			Position = UDim2.new(0, 6, 1, -52),
			Text = string.upper(unit.rarity),
			TextSize = 13,
			TextColor3 = Ui.RARITY[unit.rarity] or Ui.WHITE,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local nameText = Ui.text(card, {
			Size = UDim2.new(1, -8, 0, 18),
			Position = UDim2.new(0, 6, 1, -38),
			Text = unit.name,
			TextSize = 18,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local coinIcon = Ui.coin(card, 12, UDim2.new(0, 6, 1, -17))
		local cost = Ui.text(card, {
			Size = UDim2.new(1, -24, 0, 18),
			Position = UDim2.new(0, 21, 1, -20),
			Text = tostring(unit.cost),
			TextSize = 17,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		cards[i] = { unit = unit, cost = cost, tag = tag, rarity = rarityText, name = nameText, coin = coinIcon, discScale = discScale }
		local held = false
		card.Activated:Connect(function()
			if held then
				held = false
				return
			end
			startPlacing(unit)
		end)
		-- Range preview before buying: hover with a mouse, or press and hold on touch.
		card.MouseEnter:Connect(function()
			if UserInputService.MouseEnabled and not UserInputService.TouchEnabled then
				showPreview(unit)
			end
		end)
		card.MouseLeave:Connect(function()
			hidePreview(unit)
		end)
		card.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then
				held = false
				local token = {}
				card:SetAttribute("HoldToken", tostring(token))
				task.delay(0.35, function()
					if card:GetAttribute("HoldToken") == tostring(token) then
						held = true
						showPreview(unit)
					end
				end)
			end
		end)
		card.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then
				card:SetAttribute("HoldToken", nil)
				hidePreview(unit)
			end
		end)
	else
		Ui.gradient(card, Color3.fromRGB(70, 70, 78), Color3.fromRGB(40, 40, 46))
		card.BackgroundTransparency = 0.25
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

-- Regular: cards 96 du, gap 10, cash 200 x 34 above. Compact: cards 64 du, gap 6, bottom gap 6,
-- cash 130 x 28 above; cards show portrait, element mark and cost only. Key caps in Mouse mode
-- on regular screens only (m3-spec 2.4).
local function layoutHotbar()
	local compact = Ui.compact()
	local c, gap = if compact then 64 else CARD, if compact then 6 else GAP
	local w = Config.HOTBAR_SLOTS * c + (Config.HOTBAR_SLOTS - 1) * gap
	local cashW, cashH = if compact then 130 else 200, if compact then 28 else 34
	local top = cashH + (if compact then 4 else 12)
	bottom.Size = UDim2.fromOffset(w, c + top)
	bottom.Position = UDim2.new(0.5, 0, 1, if compact then -6 else -10)
	cashStrip.Size = UDim2.fromOffset(cashW, cashH)
	cashStrip.Position = UDim2.new(0.5, 0, 0, 0)
	cashText.TextSize = if compact then 22 else 26
	for i, s in slots do
		s.card.Size = UDim2.fromOffset(c, c)
		s.card.Position = UDim2.fromOffset((i - 1) * (c + gap), top)
		s.key.Visible = not compact and Ui.input() == "Mouse"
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
layoutHotbar()

local function refreshCards()
	for _, c in cards do
		c.cost.TextColor3 = if coins() >= c.unit.cost then Ui.WHITE else Color3.fromRGB(255, 70, 70)
	end
end

-- ── Placement ghost ────────────────────────────────────────────────────────

local function otherPositions(): { Vector3 }
	local out = {}
	local f = towersFolder()
	if f then
		for _, m in f:GetChildren() do
			if m:IsA("Model") then
				table.insert(out, m:GetPivot().Position)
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

local function setGhost(pos: Vector3)
	if not placing then
		return
	end
	placing.pos = pos
	placing.valid = (Placement.check(pos, otherPositions()))
	local color = if placing.valid then GHOST_OK else GHOST_BAD
	placing.highlight.FillColor = color
	Ui.tintRing(placing.ring, if placing.valid then Ui.WHITE else GHOST_BAD)
	placing.ghost:PivotTo(CFrame.new(pos + Vector3.new(0, placing.standY, 0)) * CFrame.Angles(0, placing.facing, 0))
	placing.ring:PivotTo(CFrame.new(pos))
end

local function stopPlacing()
	if placing then
		placing.ghost:Destroy()
		placing.ring:Destroy()
		placing.menu:Destroy()
		placing = nil
	end
end

local function rotate()
	if placing then
		placing.facing += math.pi / 2
		setGhost(placing.pos)
	end
end

local function confirm()
	if not placing or placing.busy then
		return
	end
	if not placing.valid then
		local _, _, reason = Placement.check(placing.pos, otherPositions())
		Ui.toast(reason or "Can't place here")
		return
	end
	if coins() < placing.unit.cost then
		Ui.toast("Not enough coins")
		return
	end
	placing.busy = true
	local ok, reason = remotes.PlaceUnit:InvokeServer(placing.unit.id, placing.pos, placing.facing)
	if not placing then
		return
	end
	placing.busy = false
	if ok then
		stopPlacing()
	else
		Ui.toast(reason or "Can't place here")
	end
end

local function menuButton(parent, order, key, label, color, onTap)
	local b = Ui.new("TextButton", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = Ui.PANEL,
		BackgroundTransparency = 0.1,
		AutoButtonColor = true,
		Text = "",
		LayoutOrder = order,
		Parent = parent,
	})
	Ui.corner(b, 6)
	local icon = Ui.new("Frame", { Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = color, Parent = b })
	Ui.corner(icon, 5)
	Ui.text(icon, { Size = UDim2.fromScale(1, 1), Text = key, TextSize = 14 })
	Ui.text(b, { Size = UDim2.new(1, -32, 1, 0), Position = UDim2.fromOffset(32, 0), Text = label, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left })
	b.Activated:Connect(onTap)
end

local selected -- forward: closes the manage panel when placing starts
local closePanel

function startPlacing(unit)
	if not live() then
		return
	end
	if placing and placing.unit == unit then
		stopPlacing()
		return
	end
	Ui.audio.play("hotbarSelect")
	stopPlacing()
	closePanel()
	hidePreview()

	local ghost = templates:FindFirstChild(unit.id):Clone()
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
	local ring = Ui.rangeRing(unit.levels[1].range, workspace)

	local menu = Ui.new("BillboardGui", {
		Size = UDim2.fromOffset(120, 102),
		SizeOffset = Vector2.new(0.85, -0.1),
		AlwaysOnTop = true,
		Active = true,
		ResetOnSpawn = false,
		Adornee = ghost:FindFirstChild("HumanoidRootPart"),
		Parent = player:WaitForChild("PlayerGui"),
	})
	local list = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = menu })
	Ui.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	menuButton(list, 1, "E", "Place", Color3.fromRGB(60, 190, 70), confirm)
	menuButton(list, 2, "R", "Rotate", Color3.fromRGB(230, 170, 30), rotate)
	menuButton(list, 3, "Q", "Cancel", Color3.fromRGB(220, 50, 60), stopPlacing)

	placing = {
		unit = unit,
		ghost = ghost,
		standY = ghost:GetAttribute("StandY") or 0,
		ring = ring,
		menu = menu,
		highlight = highlight,
		facing = 0,
		valid = false,
		busy = false,
	}
	-- Start in front of the player; on touch the ghost then moves where you tap.
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local start = if root then root.Position + root.CFrame.LookVector * 8 else Vector3.zero
	setGhost(Vector3.new(start.X, workspace:GetAttribute("GroundY") or 0, start.Z))
end

local function usingMouse(): boolean
	local t = UserInputService:GetLastInputType()
	return t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.MouseButton2 or t == Enum.UserInputType.Keyboard
end

RunService.RenderStepped:Connect(function()
	if placing and usingMouse() and UserInputService.MouseEnabled then
		local m = UserInputService:GetMouseLocation()
		local hit = groundHit(camera:ViewportPointToRay(m.X, m.Y))
		if hit then
			setGhost(hit)
		end
	end
end)

-- ── Manage panel ───────────────────────────────────────────────────────────
local panel = Ui.new("CanvasGroup", {
	Name = "Manage",
	Size = UDim2.fromOffset(440, 262),
	Position = UDim2.new(0, 16, 0.5, 0),
	AnchorPoint = Vector2.new(0, 0.5),
	BackgroundColor3 = Ui.PANEL,
	BackgroundTransparency = 0.08,
	Visible = false,
	Parent = Ui.gui,
})
Ui.corner(panel, 12)
Ui.stroke(panel, Ui.LINE, 2, true)
Ui.fit(panel, 480, 520)

local pName = Ui.text(panel, { Font = Ui.DISPLAY, TextSize = 26, Size = UDim2.fromOffset(116, 28), Position = UDim2.fromOffset(44, 8), TextXAlignment = Enum.TextXAlignment.Left })
local pElement: Frame? = nil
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
	Ui.text(r, { Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.fromOffset(10, 0), Text = label, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left })
	return Ui.text(r, { Size = UDim2.new(0.5, -10, 1, 0), Position = UDim2.fromScale(0.5, 0), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, RichText = true })
end

local levelRow = Ui.new("Frame", { Size = UDim2.fromOffset(272, 26), BackgroundColor3 = Ui.INK, Parent = right })
Ui.corner(levelRow, 6)
Ui.text(levelRow, { Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.fromOffset(10, 0), Text = "LEVEL", Font = Ui.DISPLAY, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left })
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
	local strong, weak = Elements.beats[element], Elements.weakTo[element]
	word("strong vs", Color3.fromRGB(190, 190, 200))
	mark(strong)
	word(string.upper(strong), Ui.T.element[strong].bright)
	word(" .  weak vs", Color3.fromRGB(190, 190, 200))
	mark(weak)
	word(string.upper(weak), Ui.T.element[weak].bright)
end

Ui.text(right, { Size = UDim2.fromOffset(130, 18), Position = UDim2.fromOffset(2, 140), Text = "UPGRADE", Font = Ui.DISPLAY, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left })
local vTotal = Ui.text(right, { Size = UDim2.fromOffset(140, 18), Position = UDim2.fromOffset(130, 140), TextSize = 13, TextColor3 = Color3.fromRGB(190, 190, 200), TextXAlignment = Enum.TextXAlignment.Right })
local upgradeBtn = Ui.button(right, "UPGRADE", Ui.LIME, Color3.fromRGB(60, 160, 20), { Size = UDim2.fromOffset(272, 40), Position = UDim2.fromOffset(0, 160), TextSize = 22 })
local targetBtn = Ui.button(right, "TARGET", Color3.fromRGB(60, 120, 255), Color3.fromRGB(170, 60, 230), { Size = UDim2.fromOffset(132, 40), Position = UDim2.fromOffset(0, 206), TextSize = 16 })
local sellBtn = Ui.button(right, "SELL", Color3.fromRGB(250, 60, 110), Color3.fromRGB(200, 20, 60), { Size = UDim2.fromOffset(132, 40), Position = UDim2.fromOffset(140, 206), TextSize = 20 })

local closeBtn = Ui.button(Ui.gui, "X", Ui.RED, Color3.fromRGB(170, 20, 40), {
	Size = UDim2.fromOffset(34, 34),
	AnchorPoint = Vector2.new(0.5, 0.5),
	TextSize = 20,
	Visible = false,
})
closeBtn:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)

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
		if m:GetAttribute("UnitId") == unit.id and m:GetAttribute("Owner") == player.UserId then
			n += 1
		end
	end
	pCount.Text = `{n}/{unit.cap}`

	vLevel.Text = if nxt then `Lv.{level} <font color="#dddddd">&gt;</font> <font color="#9dff5a">Lv.{level + 1}</font>` else `Lv.{level} (max)`
	vDamage.Text = stat(cur.damage, nxt and nxt.damage)
	vRange.Text = stat(cur.range, nxt and nxt.range)
	vCooldown.Text = stat(cur.cooldown, nxt and nxt.cooldown) .. "s"
	vTotal.Text = `Spent {selected:GetAttribute("Spent") or 0}`

	if nxt then
		upgradeBtn.Text = `UPGRADE  {nxt.cost}`
		if coins() >= nxt.cost then
			Ui.setButtonColors(upgradeBtn, Ui.LIME, Color3.fromRGB(60, 160, 20))
		else
			Ui.setButtonColors(upgradeBtn, Color3.fromRGB(150, 150, 156), Color3.fromRGB(96, 96, 104))
		end
	else
		upgradeBtn.Text = "MAX LEVEL"
		Ui.setButtonColors(upgradeBtn, Color3.fromRGB(150, 150, 156), Color3.fromRGB(96, 96, 104))
	end
	targetBtn.Text = `TARGET\n{string.upper(selected:GetAttribute("Target") or "First")}`
	local share = if workspace:GetAttribute("MatchState") == "Vote" then Config.SELL_REFUND_PREWAVE else Config.SELL_REFUND
	sellBtn.Text = `SELL  {math.floor((selected:GetAttribute("Spent") or 0) * share)}`
	upgradeBtn.Visible, targetBtn.Visible, sellBtn.Visible = mine, mine, mine

	if cur.range ~= selRange then
		if selRing then
			selRing:Destroy()
		end
		selRange = cur.range
		selRing = Ui.rangeRing(cur.range, workspace)
		local p = selected:GetPivot().Position
		selRing:PivotTo(CFrame.new(p.X, workspace:GetAttribute("GroundY") or 0, p.Z))
	end
end

function closePanel()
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
		Ui.audio.play("panelClose")
	end
	selected = nil
	panel.Visible = false
	closeBtn.Visible = false
	for _, c in portraitHolder:GetChildren() do
		c:Destroy()
	end
end

local function openPanel(model: Model)
	if selected == model then
		return
	end
	closePanel()
	selected = model
	Ui.audio.play("panelOpen")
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
	refreshPanel()
	panel.Visible = true
	panel.GroupTransparency = 1
	TweenService:Create(panel, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 0 }):Play()
	closeBtn.Visible = true
end

-- Keep the close button pinned to the panel's top-right corner (it lives outside the CanvasGroup).
RunService.RenderStepped:Connect(function()
	if closeBtn.Visible then
		local p, s = panel.AbsolutePosition, panel.AbsoluteSize
		closeBtn.Position = UDim2.fromOffset(p.X + s.X - 6, p.Y + 6)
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
closeBtn.Activated:Connect(closePanel)

-- Tap or click a unit to manage it. A near miss on touch still finds the closest unit.
local function selectAt(screen: Vector2)
	local f = towersFolder()
	if not f then
		return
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
	if not model then
		local g = groundHit(ray)
		local best = 3.5
		for _, m in (if g then f:GetChildren() else {}) do
			local p = m:GetPivot().Position
			local d = (Vector3.new(p.X, 0, p.Z) - Vector3.new(g.X, 0, g.Z)).Magnitude
			if d < best then
				model, best = m, d
			end
		end
	end
	if model then
		openPanel(model)
	else
		closePanel()
	end
end

-- ── Input ──────────────────────────────────────────────────────────────────
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five }

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.Keyboard then
		local slot = table.find(KEYS, input.KeyCode)
		if slot and Units.get(Config.HOTBAR[slot]) then
			startPlacing(Units.get(Config.HOTBAR[slot]))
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
		if placing then
			confirm()
		else
			selectAt(Vector2.new(input.Position.X, input.Position.Y))
		end
	end
end)

UserInputService.TouchTap:Connect(function(positions, processed)
	if processed or #positions == 0 then
		return
	end
	local p = positions[1]
	if placing then
		local hit = groundHit(camera:ScreenPointToRay(p.X, p.Y))
		if hit then
			setGhost(hit)
		end
	else
		selectAt(Vector2.new(p.X, p.Y))
	end
end)

player:GetAttributeChangedSignal("Coins"):Connect(function()
	local n = coins()
	local time = if n < cashValue.Value then 0.23 else 0.17
	TweenService:Create(cashValue, TweenInfo.new(time, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), { Value = n }):Play()
	refreshCards()
	refreshPanel()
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

refreshCards()

-- Studio only: lets Studio MCP checks open the manage panel and the range preview without a mouse.
if RunService:IsStudio() then
	local dev = Instance.new("BindableFunction")
	dev.Name = "DevDeploy"
	dev.OnInvoke = function(op: string, arg: any)
		if op == "open" then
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
		elseif op == "preview" then
			showPreview(Units.get(Config.HOTBAR[arg]))
			return preview ~= nil
		elseif op == "hide" then
			hidePreview()
			return true
		elseif op == "pick" then -- the hotbar card's path: start placing slot `arg`
			startPlacing(Units.get(Config.HOTBAR[arg]))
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
		end
		return nil
	end
	dev.Parent = script
end
