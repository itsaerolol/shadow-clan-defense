-- NINJAS (m5-spec 8, ui-system 4.6): the squad strip on top, detail left, grid right. All 16
-- ninjas show; unowned ones are locked silhouettes. Every squad change is one LoadoutSet and the
-- panel draws the reply's slots, never a guess. Panel id stays "ninjas" (M4's belt and tests).
-- Taps only: no drag, no long press. Every tappable is at least 56 du (44 px at s 0.8).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Units = require(ReplicatedStorage.Shared.Units)
local Progress = require(ReplicatedStorage.Shared.Progress)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Squad = require(ReplicatedStorage.Shared.Squad)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(script.Parent.Parent:WaitForChild("kit"):WaitForChild("Items"))
local GateTabs = require(script.Parent.Parent:WaitForChild("kit"):WaitForChild("GateTabs"))

local Ninjas = {}

local ELEMENTS = Elements.LIST
local FILTERS = { "ALL", table.unpack(ELEMENTS) }
local SORTS = { "RANK", "COST", "ELEMENT", "NEW" }
local TIMEOUT = require(ReplicatedStorage.Shared.Config).UI.replyTimeout

-- Trait words for one tier (m5-spec 8.2 detail).
local function traitLine(s: any, unit: any): string
	local parts = {}
	if s.burn then
		table.insert(parts, `Burn {s.burn} per second for {s.burnTime} s`)
	end
	if s.chain then
		table.insert(parts, `Jumps to {s.chain} more oni, {math.floor(unit.chainFalloff * 100 + 0.5)}% each jump`)
	end
	if s.stun then
		table.insert(parts, `Stun {s.stun} s`)
	end
	if s.mark then
		table.insert(parts, `Soak: oni take +{math.floor(s.mark * 100 + 0.5)}% for {s.markTime} s`)
	end
	if s.aura then
		table.insert(parts, `Rally +{math.floor(s.aura * 100 + 0.5)}% within {s.auraRadius} studs`)
	end
	if s.splash then
		table.insert(parts, `Splash {s.splash} studs`)
	end
	if s.slow then
		table.insert(parts, `Slow {math.floor(s.slow * 100 + 0.5)}% for {s.slowTime} s`)
	end
	return if #parts > 0 then table.concat(parts, ". ") else "Single target"
end

function Ninjas.build(Ui: any, ProfileView: any, scene: string)
	local T = Ui.T.color
	local B = Ui.T.button
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local panel = {}
	local st = {
		filter = "ALL",
		sort = 1,
		selected = nil :: string?, -- unit id
		tier = 1,
		busy = false,
		token = 0,
		slots = nil :: { string }?, -- last known squad (the reply's, or the profile's)
		locked = false, -- party Departing or Traveling
		known = nil :: { [string]: boolean }?, -- unit ids owned when the panel first saw the profile
		queue = {} :: { () -> () },
		heldAt = -math.huge,
		toasts = 0,
		replies = 0,
		lastToast = nil :: string?,
		lastReply = nil :: string?,
		tapped = {} :: { [string]: boolean },
	}

	-- ── Frame ─────────────────────────────────────────────────────────────────
	local backdrop = Ui.new("TextButton", { Name = "NinjasBackdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Visible = false, Parent = Ui.screen("Backdrop", scene) })
	local sheet = Ui.new("Frame", { Name = "Ninjas", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(940, 530), BackgroundColor3 = T.PANEL, BackgroundTransparency = 0.02, Visible = false, Parent = Ui.layer("Panels", scene) })
	Ui.corner(sheet, 14)
	Ui.stroke(sheet, T.LINE, 2, true)
	Ui.panelArt(sheet, "panel_lacquer")
	local header = Ui.header(sheet, Strings[if Config.GATES.mode == "placed" then "board.ninjas" else "gates.ninjas"], Ui.T.header.ninjas, "Ninja", "belt_ninjas")
	local placeSides = GateTabs.build(Ui, sheet, function()
		local gates = Ui.panels and Ui.panels.gates
		if gates then
			local back = panel.onClose
			panel.onClose = nil
			panel.close()
			gates.open(back)
		end
	end)
	local countPill = Ui.new("Frame", { Name = "Count", Size = UDim2.fromOffset(96, 32), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = T.INK, Parent = sheet })
	Ui.corner(countPill, 16)
	local countText = Ui.text(countPill, { Name = "Text", Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 17, Text = `0 / {#Units.list}` })
	local close = Ui.seal(sheet, { Position = UDim2.new(1, -8, 0, 4) })

	-- ── Squad strip ───────────────────────────────────────────────────────────
	local strip = Ui.new("CanvasGroup", { Name = "Squad", BackgroundColor3 = T.PANEL_LO, Parent = sheet })
	Ui.corner(strip, 8)
	local slotRow = Ui.strip(strip, 6, nil, { Name = "Slots" }) -- scrolls if the squad grows
	local covers = Ui.new("Frame", { Name = "Covers", BackgroundTransparency = 1, Parent = strip })
	local coversLabel = Ui.text(covers, { Name = "Label", Text = "COVERS", Font = Ui.DISPLAY, TextSize = 15, TextColor3 = T.MUTE, Size = UDim2.fromOffset(80, 24), TextXAlignment = Enum.TextXAlignment.Left })
	local coverMarks = {}
	for i, el in ELEMENTS do
		coverMarks[el] = Ui.mark(covers, el, 24, T.GREY, { Name = el, LayoutOrder = i })
	end
	local warnText = Ui.text(strip, { Name = "Warning", Text = "", TextSize = 13, TextColor3 = T.RED, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left })

	-- ── Tabs and sort ─────────────────────────────────────────────────────────
	local tabRow = Ui.strip(sheet, 6, nil, { Name = "Tabs" }) -- one tab per element, then it scrolls
	local tabs = {}
	for i, id in FILTERS do
		local b = Ui.new("TextButton", { Name = id, Text = "", AutoButtonColor = true, BackgroundColor3 = T.PANEL_HI, LayoutOrder = i, Parent = tabRow })
		Ui.corner(b, 8)
		local label = if id == "ALL" then Ui.text(b, { Name = "Label", Size = UDim2.fromScale(1, 1), Text = "ALL", Font = Ui.DISPLAY, TextSize = 17, TextColor3 = T.STEEL, NoStroke = true }) else nil
		local mark = if id ~= "ALL" then Ui.mark(b, id, 24, Ui.T.element[id].bright, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }) else nil
		Ui.motion.press(b)
		tabs[id] = { button = b, label = label, mark = mark }
	end
	local sortBtn = Ui.button(sheet, "RANK", B.indigo[1], B.indigo[2], { Name = "Sort", TextSize = 17 })

	-- ── Grid ──────────────────────────────────────────────────────────────────
	local grid = Ui.new("ScrollingFrame", { Name = "Grid", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = sheet })
	local gridLayout = Ui.new("UIGridLayout", { CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	Ui.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 4), Parent = grid })

	-- ── Detail ────────────────────────────────────────────────────────────────
	local detail = Ui.new("Frame", { Name = "Detail", BackgroundColor3 = T.PANEL_LO, Parent = sheet })
	Ui.corner(detail, 10)
	local body = Ui.new("ScrollingFrame", { Name = "Body", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = detail })
	Ui.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = body })
	Ui.new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = body })
	local function row(name: string, h: number, order: number): Frame
		return Ui.new("Frame", { Name = name, Size = UDim2.new(1, -16, 0, h), BackgroundTransparency = 1, LayoutOrder = order, Parent = body })
	end
	local pFrame = Ui.new("Frame", { Name = "Portrait", Size = UDim2.new(1, -16, 0, 130), BackgroundColor3 = Ui.WHITE, LayoutOrder = 1, ClipsDescendants = true, Parent = body })
	Ui.corner(pFrame, 8)
	local pGrad = Ui.gradient(pFrame, T.PANEL_HI, T.PANEL, 90)
	local nameRow = row("NameRow", 30, 2)
	local dName = Ui.fitName(Ui.text(nameRow, { Name = "Name", Size = UDim2.new(1, -90, 1, 0), Font = Ui.DISPLAY, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }), 13)
	local dPips = Ui.new("Frame", { Name = "Pips", Size = UDim2.fromOffset(84, 30), AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), BackgroundTransparency = 1, Parent = nameRow })
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 2), Parent = dPips })
	local dRarity = Ui.text(row("Rarity", 16, 3), { Name = "Rarity", Size = UDim2.fromScale(1, 1), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local dRole = Ui.text(row("Role", 32, 4), { Name = "Role", Size = UDim2.fromScale(1, 1), TextSize = 14, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = T.MUTE, Text = "" })
	local levelRow = row("Level", 34, 5)
	local dLevel = Ui.text(levelRow, { Name = "Level", Size = UDim2.new(0, 90, 0, 16), Font = Ui.DISPLAY, TextSize = 15, TextColor3 = T.GOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local xpTrack = Ui.new("Frame", { Name = "XpTrack", Size = UDim2.new(1, -96, 0, 8), Position = UDim2.fromOffset(94, 4), BackgroundColor3 = Color3.fromRGB(40, 40, 46), Parent = levelRow })
	Ui.corner(xpTrack, 4)
	local xpFill = Ui.new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.GOLD, Parent = xpTrack })
	Ui.corner(xpFill, 4)
	local dXp = Ui.text(levelRow, { Name = "Xp", Size = UDim2.new(1, -96, 0, 14), Position = UDim2.fromOffset(94, 14), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local starRow = Ui.new("Frame", { Name = "Stars", Size = UDim2.fromOffset(90, 16), Position = UDim2.fromOffset(0, 18), BackgroundTransparency = 1, Parent = levelRow })
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 1), VerticalAlignment = Enum.VerticalAlignment.Center, Parent = starRow })
	local starMarks = {}
	for i = 1, Rarity.MAX_STARS do
		starMarks[i] = Ui.mark(starRow, "Star", 16, T.GREY, { LayoutOrder = i })
	end
	local dCopies = Ui.text(levelRow, { Name = "Copies", Size = UDim2.new(1, -96, 0, 14), Position = UDim2.fromOffset(94, 20), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.MUTE, Text = "" })
	-- M6 gear slots (m6-spec 9.6): weapon and charm. Tap opens the Forge on TEMPER for that slot.
	local gearRow = row("Gear", 56, 6)
	local gearStrip = Ui.strip(gearRow, 8, Enum.HorizontalAlignment.Center, { Name = "Slots", Position = UDim2.fromOffset(-3, -3), Size = UDim2.new(1, 6, 1, 6) })
	local gearSlots = {}
	for i, slot in Gear.SLOTS do
		local b = Ui.new("TextButton", { Name = slot, Text = "", AutoButtonColor = true, Size = UDim2.fromOffset(116, 56), BackgroundColor3 = T.PANEL_HI, LayoutOrder = i, Parent = gearStrip })
		Ui.corner(b, 8)
		Ui.motion.press(b)
		local holder = Ui.new("Frame", { Name = "Holder", BackgroundTransparency = 1, Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(4, 4), Parent = b })
		local label = Ui.text(b, { Name = "Label", Position = UDim2.fromOffset(56, 0), Size = UDim2.new(1, -58, 1, 0), Text = if slot == "weapon" then "Weapon" else "Charm", TextSize = 14, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left })
		gearSlots[slot] = { button = b, holder = holder, label = label, key = "?" }
	end
	local function renderGear(x: any)
		gearRow.Visible = x ~= nil
		if not x then
			return
		end
		local d = ProfileView.data
		local items = d and d.items
		for slot, g in gearSlots do
			local uid = x.gear and x.gear[slot]
			local piece = uid and items and items.gear[uid]
			local def = piece and Gear.get(piece.id)
			local key = if def then `{piece.id}:{piece.level}` else "empty"
			if g.key ~= key then
				g.key = key
				g.holder:ClearAllChildren()
				if def then
					Items.gear(Ui, g.holder, piece.id, 48, piece.level)
				else
					Ui.mark(g.holder, "Plus", 24, T.GREY, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, T.PANEL_HI)
				end
			end
			g.label.Text = if def then def.name else (if slot == "weapon" then "Weapon" else "Charm")
		end
	end
	local tierRow = row("Tier", 56, 7)
	local tierStrip = Ui.strip(tierRow, 6, Enum.HorizontalAlignment.Center, { Name = "Buttons", Position = UDim2.fromOffset(-3, -3), Size = UDim2.new(1, 6, 1, 6) })
	local maxTiers = 0
	for _, u in Units.list do
		maxTiers = math.max(maxTiers, #u.levels)
	end
	local tierBtns = {}
	for t = 1, maxTiers do
		local b = Ui.new("TextButton", { Name = `Tier{t}`, Size = UDim2.fromOffset(56, 56), Text = "", AutoButtonColor = true, BackgroundColor3 = T.PANEL_HI, LayoutOrder = t, Parent = tierStrip })
		Ui.corner(b, 8)
		Ui.motion.press(b)
		local l = Ui.text(b, { Name = "Label", Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 15, Text = `T{t}`, TextColor3 = T.STEEL, NoStroke = true })
		tierBtns[t] = { button = b, label = l }
	end
	local chipRow = row("Chips", 40, 8)
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = chipRow })
	local function chip(label: string, order: number): TextLabel
		local c = Ui.new("Frame", { Size = UDim2.fromOffset(78, 40), BackgroundColor3 = T.INK, LayoutOrder = order, Parent = chipRow })
		Ui.corner(c, 8)
		Ui.text(c, { Size = UDim2.new(1, -8, 0, 14), Position = UDim2.fromOffset(5, 2), Text = label, TextSize = 13, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })
		Ui.art(c, `stat_{string.lower(label)}`, { Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -3, 1, -3) })
		return Ui.text(c, { Name = "Value", Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(5, 17), Text = "", TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left })
	end
	local vDamage, vRange, vCooldown = chip("Damage", 1), chip("Range", 2), chip("Speed", 3)
	local dTrait = Ui.text(row("Trait", 32, 9), { Name = "Trait", Size = UDim2.fromScale(1, 1), TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "" })
	local dMatch = Ui.text(row("Matchup", 16, 10), { Name = "Matchup", Size = UDim2.fromScale(1, 1), TextSize = 13, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local dPrice = Ui.text(row("Price", 32, 11), { Name = "Price", Size = UDim2.fromScale(1, 1), TextSize = 13, TextWrapped = true, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "" })
	local action = Ui.button(detail, "ADD TO SQUAD", B.go[1], B.go[2], { Name = "Action", TextSize = 20 })
	local help = Ui.text(detail, { Name = "Help", Text = "", TextSize = 13, TextColor3 = T.MUTE })
	local hint = Ui.text(detail, { Name = "Hint", Text = "Tap a ninja", TextSize = 17, Font = Ui.DISPLAY, TextColor3 = T.MUTE, Size = UDim2.fromScale(1, 1) })
	local dPortrait: ViewportFrame? = nil

	-- Profile not ready: the enso spinner over the body (8.4).
	local spinner = Ui.new("Frame", { Name = "Spinner", Size = UDim2.fromOffset(64, 64), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), BackgroundTransparency = 1, Visible = false, Parent = sheet })
	local ensoRing = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = spinner })
	Ui.corner(ensoRing, 32)
	local ensoStroke = Ui.stroke(ensoRing, T.PAPER, 5, true)
	Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0.1), NumberSequenceKeypoint.new(0.85, 1), NumberSequenceKeypoint.new(1, 1) }), Parent = ensoStroke })
	RunService.Heartbeat:Connect(function(dt)
		if spinner.Visible and not Ui.reducedMotion() then
			ensoRing.Rotation = (ensoRing.Rotation + dt * 180) % 360
		end
	end)

	-- ── Data helpers ──────────────────────────────────────────────────────────
	local function data()
		return ProfileView.data
	end
	local function owned(): { [string]: any }
		local d = data()
		return d and d.units.owned or {}
	end
	local function instOf(unitId: string): (string?, any)
		for uid, x in owned() do
			if x.id == unitId then
				return uid, x
			end
		end
		return nil, nil
	end
	local function slots(): { string }
		if st.slots then
			return st.slots
		end
		local d = data()
		return if d then d.loadout.slots else table.create(Squad.SIZE, "")
	end
	local function slotOf(uid: string?): number?
		if not uid then
			return nil
		end
		for i, s in slots() do
			if s == uid then
				return i
			end
		end
		return nil
	end
	local function emptySlot(): number?
		for i = 1, Squad.SIZE do
			if (slots()[i] or "") == "" then
				return i
			end
		end
		return nil
	end
	local function isNew(unitId: string): boolean
		return st.known ~= nil and not st.known[unitId] and not st.tapped[unitId] and instOf(unitId) ~= nil
	end

	-- ── Cards ─────────────────────────────────────────────────────────────────
	local function pips(parent: Instance, rarity: string, size: number)
		local holder = Ui.new("Frame", { Name = "Pips", BackgroundTransparency = 1, Size = UDim2.fromOffset(4 * (size + 1), size), Parent = parent })
		Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 1), Parent = holder })
		for i = 1, Rarity.rank[rarity] do
			Ui.mark(holder, "Pip", size, Ui.RARITY[rarity], { LayoutOrder = i })
		end
		return holder
	end

	local cards: { [string]: any } = {}
	local function makeCard(unit: any)
		local tone = Ui.T.element[unit.element]
		local c = Ui.new("TextButton", { Name = unit.id, Text = "", AutoButtonColor = false, BackgroundColor3 = Ui.WHITE, ClipsDescendants = true, Parent = grid })
		Ui.corner(c, 10)
		local stroke = Ui.stroke(c, tone.bright, 2.5, true)
		Ui.gradient(c, tone.dark, T.PANEL, 90)
		local vp = Ui.portrait(c, unit.id, { Name = "Portrait", Size = UDim2.new(1, 0, 1, -36) })
		Ui.glint(c, unit.rarity, 1)
		local disc = Ui.elementDisc(c, unit.element, 26, { Name = "Element", Position = UDim2.fromOffset(4, 4), ZIndex = 3 })
		local footer = Ui.new("Frame", { Name = "Footer", Size = UDim2.new(1, 0, 0, 36), Position = UDim2.new(0, 0, 1, -36), BackgroundColor3 = T.INK, BackgroundTransparency = 0.25, ZIndex = 2, Parent = c })
		local p = pips(footer, unit.rarity, 10)
		p.Position = UDim2.fromOffset(5, 2)
		p.ZIndex = 3
		local name = Ui.fitName(Ui.text(footer, { Name = "Name", Size = UDim2.new(1, -8, 0, 16), Position = UDim2.fromOffset(5, 12), Text = unit.name, Font = Ui.DISPLAY, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }))
		local coin = Ui.coin(footer, 10, UDim2.new(0, 5, 1, -12))
		coin.ZIndex = 3
		local cost = Ui.text(footer, { Name = "Cost", Size = UDim2.fromOffset(40, 13), Position = UDim2.new(0, 17, 1, -13), Text = tostring(unit.cost), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 })
		local lv = Ui.text(footer, { Name = "Level", Size = UDim2.fromOffset(44, 13), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 1, -13), Text = "", TextSize = 13, TextColor3 = T.GOLD, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3 })
		local stars = Ui.new("Frame", { Name = "Stars", Size = UDim2.fromOffset(Rarity.MAX_STARS * 13, 12), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -38), BackgroundTransparency = 1, ZIndex = 3, Parent = c })
		Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 1), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = stars })
		local starList = {}
		for i = 1, Rarity.MAX_STARS do
			starList[i] = Ui.mark(stars, "Star", 12, T.GREY, { LayoutOrder = i })
		end
		local lock = Ui.mark(c, "Lock", 28, T.GREY, { Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.4, 0), ZIndex = 4 })
		local seal = Ui.new("Frame", { Name = "InSquad", Size = UDim2.fromOffset(22, 22), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Rotation = 5, BackgroundColor3 = T.SEAL, ZIndex = 4, Parent = c })
		Ui.corner(seal, 6)
		local sealText = Ui.text(seal, { Size = UDim2.fromScale(1, 1), Text = "1", Font = Ui.DISPLAY, TextSize = 14, ZIndex = 5 })
		local dot = Ui.new("Frame", { Name = "New", Size = UDim2.fromOffset(12, 12), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -30, 0, 8), BackgroundColor3 = T.SEAL, ZIndex = 4, Parent = c })
		Ui.corner(dot, 6)
		Ui.motion.press(c)
		local card = { button = c, stroke = stroke, vp = vp, disc = disc, name = name, lv = lv, stars = starList, starsFrame = stars, lock = lock, seal = seal, sealText = sealText, dot = dot, unit = unit }
		c.Activated:Connect(function()
			Ui.hop(vp)
			panel.tapCard(unit.id)
		end)
		cards[unit.id] = card
		return card
	end

	local function updateCard(card: any)
		local unit = card.unit
		local uid, x = instOf(unit.id)
		local tone = Ui.T.element[unit.element]
		local sel = st.selected == unit.id
		card.stroke.Color = if sel then T.PAPER else tone.bright
		card.stroke.Thickness = if sel then 3 else 2.5
		local locked = x == nil
		card.vp.ImageColor3 = if locked then T.INK else Ui.WHITE
		card.vp.ImageTransparency = if locked then 0.15 else 0
		card.lock.Visible = locked
		card.lv.Text = if x then `LV {x.level}` else ""
		card.starsFrame.Visible = not locked
		for i, m in card.stars do
			Ui.tintMark(m, if x and i <= (x.stars or 0) then T.GOLD else T.GREY)
		end
		local s = slotOf(uid)
		card.seal.Visible = s ~= nil
		card.sealText.Text = tostring(s or "")
		card.dot.Visible = isNew(unit.id)
	end

	-- Owned first in sort order, then unowned in collection order (8.2).
	local function order(): { any }
		local own, rest = {}, {}
		for i, u in Units.list do
			if st.filter == "ALL" or u.element == st.filter then
				local _, x = instOf(u.id)
				table.insert(if x then own else rest, { u = u, x = x, i = i })
			end
		end
		local mode = SORTS[st.sort]
		table.sort(own, function(a, b)
			if mode == "RANK" then
				local ra, rb = Rarity.rank[a.u.rarity], Rarity.rank[b.u.rarity]
				if ra ~= rb then
					return ra > rb
				end
				if a.x.level ~= b.x.level then
					return a.x.level > b.x.level
				end
			elseif mode == "COST" then
				if a.u.cost ~= b.u.cost then
					return a.u.cost < b.u.cost
				end
			elseif mode == "ELEMENT" then
				local ea, eb = table.find(ELEMENTS, a.u.element) or 9, table.find(ELEMENTS, b.u.element) or 9
				if ea ~= eb then
					return ea < eb
				end
			elseif mode == "NEW" then
				if (a.x.got or 0) ~= (b.x.got or 0) then
					return (a.x.got or 0) > (b.x.got or 0)
				end
			end
			return a.i < b.i
		end)
		local out = {}
		for _, r in own do
			table.insert(out, r.u)
		end
		for _, r in rest do
			table.insert(out, r.u)
		end
		return out
	end

	-- ── Squad strip ───────────────────────────────────────────────────────────
	local slotBtns = {}
	local function renderStrip()
		for _, b in slotBtns do
			b:Destroy()
		end
		table.clear(slotBtns)
		local size = if Ui.compact() then 56 else 84
		;(slotRow:FindFirstChildOfClass("UIListLayout") :: UIListLayout).Padding = UDim.new(0, if Ui.compact() then 6 else 10)
		local covered = {}
		for i = 1, Squad.SIZE do
			local uid = slots()[i] or ""
			local x = uid ~= "" and owned()[uid]
			local unit = x and Units.get(x.id)
			local b = Ui.new("TextButton", { Name = `Slot{i}`, LayoutOrder = i, Size = UDim2.fromOffset(size, size), Text = "", AutoButtonColor = true, BackgroundColor3 = if unit then Ui.WHITE else T.PANEL_HI, ClipsDescendants = true, Parent = slotRow })
			Ui.corner(b, 8)
			if unit then
				covered[unit.element] = true
				local tone = Ui.T.element[unit.element]
				Ui.gradient(b, tone.dark, T.PANEL, 90)
				Ui.stroke(b, if st.selected == unit.id then T.PAPER else tone.bright, if st.selected == unit.id then 3 else 2.5, true)
				Ui.portrait(b, unit.id, { Size = UDim2.fromScale(1, 1) })
				if not Ui.compact() then
					Ui.fitName(Ui.text(b, { Name = "Name", Size = UDim2.new(1, -4, 0, 14), Position = UDim2.new(0, 3, 1, -16), Text = unit.name, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }))
				end
			else
				local s = Ui.stroke(b, T.LINE, 2, true)
				s.Transparency = 0.15
				Ui.mark(b, "Plus", if Ui.compact() then 18 else 24, T.STEEL, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
			end
			local seal = Ui.new("Frame", { Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(2, 2), Rotation = -4, BackgroundColor3 = T.SEAL, ZIndex = 4, Parent = b })
			Ui.corner(seal, 6)
			Ui.text(seal, { Size = UDim2.fromScale(1, 1), Text = tostring(i), Font = Ui.DISPLAY, TextSize = 13, ZIndex = 5 })
			Ui.motion.press(b)
			b.Activated:Connect(function()
				panel.tapSlot(i)
			end)
			slotBtns[i] = b
		end
		for _, el in ELEMENTS do
			Ui.tintMark(coverMarks[el], if covered[el] then Ui.T.element[el].bright else T.GREY)
		end
		local ok, code = Squad.validate(slots(), owned())
		warnText.Text = if not ok and code == "NO_STARTER" then Strings["code.NO_STARTER"] elseif not ok and code == "EMPTY_SQUAD" then Strings["code.EMPTY_SQUAD"] else ""
		strip.GroupTransparency = if st.locked then 0.5 else 0
	end

	-- ── Detail ────────────────────────────────────────────────────────────────
	local function setAction(text: string, kind: string)
		action.Text = text
		local c = B[kind]
		Ui.setButtonColors(action, c[1], c[2])
		action:SetAttribute("Kind", kind)
	end

	local function renderDetail()
		local unit = st.selected and Units.get(st.selected)
		body.Visible = unit ~= nil
		action.Visible = unit ~= nil
		hint.Visible = unit == nil
		if Ui.compact() then
			detail.Visible = unit ~= nil
		else
			detail.Visible = true
		end
		if not unit then
			help.Text = ""
			return
		end
		local uid, x = instOf(unit.id)
		local tone = Ui.T.element[unit.element]
		pGrad.Color = ColorSequence.new(tone.dark, T.PANEL)
		if dPortrait == nil or dPortrait:GetAttribute("Unit") ~= unit.id then
			if dPortrait then
				dPortrait:Destroy()
			end
			dPortrait = Ui.portrait(pFrame, unit.id, { Name = "Vp", Size = UDim2.fromScale(1, 1) })
			dPortrait:SetAttribute("Unit", unit.id)
		end
		dPortrait.ImageColor3 = if x then Ui.WHITE else T.INK
		dName.Text = unit.name
		for _, ch in dPips:GetChildren() do
			if ch:IsA("GuiObject") then
				ch:Destroy()
			end
		end
		Ui.elementDisc(dPips, unit.element, 26, { LayoutOrder = 0 })
		for i = 1, Rarity.rank[unit.rarity] do
			Ui.mark(dPips, "Pip", 12, Ui.RARITY[unit.rarity], { LayoutOrder = i })
		end
		dRarity.Text = Strings[`rarity.{unit.rarity}`] or string.upper(unit.rarity)
		dRarity.TextColor3 = Ui.RARITY[unit.rarity]
		dRole.Text = Strings[`role.{unit.role}`] or unit.role
		levelRow.Visible = x ~= nil
		dLevel.Text, dCopies.Text, dXp.Text = "", "", ""
		if x then
			local capped = x.level >= Progress.UNIT_LEVEL_CAP
			local need = Progress.unitNeed(x.level)
			dLevel.Text = `LEVEL {x.level}`
			xpFill.Size = UDim2.fromScale(if capped then 1 else math.clamp(x.xp / need, 0, 1), 1)
			dXp.Text = if capped then "MAX" else `{x.xp} / {need}`
			for i, m in starMarks do
				Ui.tintMark(m, if i <= (x.stars or 0) then T.GOLD else T.GREY)
			end
			local needC = Rarity.need(unit.rarity, x.stars or 0)
			dCopies.Text = if needC then `copies {x.copies or 0} / {needC}` else "MAX STARS"
		end
		for t, tb in tierBtns do
			tb.button.Visible = unit.levels[t] ~= nil
			local on = t == st.tier
			tb.button.BackgroundColor3 = if on then T.PAPER else T.PANEL_HI
			tb.label.TextColor3 = if on then T.INK else T.STEEL
		end
		local s = unit.levels[st.tier]
		renderGear(x)
		-- Damage and range show what this ninja does with their gear on (m6-spec 9.3).
		local gearDamage, gearRange = 0, 0
		if x and data() and data().items then
			gearDamage, gearRange = Gear.worn(data().items, x.gear)
		end
		local f = if x then Progress.power(x.level, x.stars, gearDamage) else 1
		vDamage.Text = tostring(Progress.round(s.damage * f))
		vRange.Text = tostring(s.range + gearRange)
		vCooldown.Text = `{s.cooldown}s`
		dTrait.Text = traitLine(s, unit)
		dMatch.Text = `strong {string.upper(Elements.beats[unit.element])} . weak {string.upper(unit.element)}`
		local nextTier = unit.levels[st.tier + 1]
		dPrice.Text = `Place {unit.cost}.` .. (if nextTier then ` Tier {st.tier + 1} for {nextTier.cost}.` else " Top tier.") .. ``
		help.Text = ""
		if not x then
			setAction("RECRUIT", "info")
		elseif slotOf(uid) then
			setAction("BENCH", "paper")
		elseif emptySlot() then
			setAction("ADD TO SQUAD", "go")
		else
			setAction("SQUAD FULL", "disabled")
			help.Text = Strings["squad.swapHelp"]
		end
		if st.locked and x then
			setAction(action.Text, "disabled")
			help.Text = Strings["squad.locked"]
		end
		if st.busy then
			action.Text = "..."
		end
	end

	local function renderGrid()
		if not data() then
			return
		end
		for _, u in Units.list do
			if not cards[u.id] then
				makeCard(u)
			end
		end
		local list = order()
		local shown = {}
		for i, u in list do
			shown[u.id] = true
			cards[u.id].button.LayoutOrder = i
		end
		for id, c in cards do
			c.button.Visible = shown[id] == true
			updateCard(c)
		end
	end

	local function render()
		local d = data()
		spinner.Visible = d == nil
		grid.Visible = d ~= nil
		strip.Visible = d ~= nil
		tabRow.Visible = d ~= nil
		sortBtn.Visible = d ~= nil
		if not d then
			detail.Visible = false
			countText.Text = `- / {#Units.list}`
			countText:SetAttribute("CountTo", nil)
			return
		end
		if not st.known then
			st.known = {}
			for _, x in d.units.owned do
				st.known[x.id] = true
			end
		end
		local n = 0
		for _ in d.units.owned do
			n += 1
		end
		Ui.motion.count(countText, n, function(v: number): string
			return `{v} / {#Units.list}`
		end)
		for id, t in tabs do
			local on = st.filter == id
			t.button.BackgroundColor3 = if on then (if id == "ALL" then T.PAPER else Ui.T.element[id].dark) else T.PANEL_HI
			if t.label then
				t.label.TextColor3 = if on then T.INK else T.STEEL
			end
		end
		sortBtn.Text = SORTS[st.sort]
		renderStrip()
		renderGrid()
		renderDetail()
	end
	panel.render = render

	-- ── Squad changes: one LoadoutSet each, drawn from the reply ─────────────
	local function shake(obj: GuiObject)
		if Ui.reducedMotion() then
			return
		end
		local base = obj.Position
		task.spawn(function()
			for _, dx in { 8, -8, 6, -6, 3, 0 } do
				obj.Position = base + UDim2.fromOffset(dx, 0)
				task.wait(0.03)
			end
			obj.Position = base
		end)
	end

	-- The reply's slots are held until a profile sync shows the same squad (or HOLD seconds
	-- pass), so a sync that left before the write cannot draw the old squad (review H1).
	-- Taps during a round trip queue (up to 3) and run after the reply, built from it.
	local HOLD = 5
	local function sameSlots(a: { string }?, b: { string }?): boolean
		if not a or not b then
			return false
		end
		for i = 1, Squad.SIZE do
			if (a[i] or "") ~= (b[i] or "") then
				return false
			end
		end
		return true
	end
	local function toast(msg: string, kind: string)
		st.lastToast = msg
		st.toasts += 1
		Ui.toast(msg, kind)
	end
	local drain: () -> ()

	local function send(new: { string })
		if st.locked then
			return
		end
		local function filled(t: { string }): number
			local n = 0
			for i = 1, Squad.SIZE do
				if (t[i] or "") ~= "" then
					n += 1
				end
			end
			return n
		end
		-- Fewer ninjas than the squad had is a bench.
		local cue = if filled(new) < filled(slots()) then "squad.bench" else "squad.add"
		st.busy = true
		st.token += 1
		local token = st.token
		render()
		task.delay(TIMEOUT, function()
			if st.busy and st.token == token then
				st.busy = false
				table.clear(st.queue)
				toast(Strings["code.NO_ANSWER"], "error")
				render()
			end
		end)
		task.spawn(function()
			local ok, code, text, reply = remotes:WaitForChild("LoadoutSet"):InvokeServer(new)
			if st.token ~= token or not st.busy then
				return -- timed out already
			end
			st.busy = false
			st.replies += 1
			if ok and type(reply) == "table" and type(reply.slots) == "table" then
				st.slots, st.heldAt = reply.slots, os.clock()
				st.lastReply = table.concat(reply.slots, ",")
				Ui.audio.play(cue)
			else
				-- Refused: keep the last squad this panel knows is saved (held reply, else profile).
				table.clear(st.queue)
				toast(text or Strings[`code.{code}`] or "Not right now", "error")
				Ui.audio.play("squad.refuse")
			end
			render()
			drain()
		end)
	end

	function panel.tapCard(unitId: string)
		st.selected = unitId
		st.tapped[unitId] = true
		st.tier = 1
		render()
	end

	-- A queued tap runs with the selection it was made with, then gives back the newest one.
	local function enqueue(fn: () -> ()): boolean
		if not st.busy then
			return false
		end
		if #st.queue < 3 then
			local sel = st.selected
			table.insert(st.queue, function()
				local now = st.selected
				st.selected = sel
				fn()
				st.selected = now
			end)
		end
		return true
	end
	drain = function()
		local fn = table.remove(st.queue, 1)
		if fn then
			fn()
		end
	end

	function panel.tapSlot(i: number)
		if st.locked or enqueue(function()
			panel.tapSlot(i)
		end) then
			return
		end
		local cur = table.clone(slots())
		local here = cur[i] or ""
		local selUid = st.selected and instOf(st.selected)
		local selSlot = slotOf(selUid)
		if here ~= "" then
			if selUid and not selSlot and not emptySlot() then
				cur[i] = selUid -- squad full: swap in
				send(cur)
			elseif selUid and selSlot and selSlot ~= i then
				cur[selSlot], cur[i] = cur[i], cur[selSlot] -- trade places
				send(cur)
			else
				local x = owned()[here]
				if x then
					panel.tapCard(x.id)
				end
			end
		elseif selUid then
			if selSlot then
				cur[selSlot] = "" -- move into the empty slot
			end
			cur[i] = selUid
			send(cur)
		end
	end

	function panel.tapAction()
		local unit = st.selected and Units.get(st.selected)
		if not unit then
			return
		end
		if instOf(unit.id) and enqueue(function()
			panel.tapAction()
		end) then
			return
		end
		local uid = instOf(unit.id)
		if not uid then
			local rec = Ui.panels and Ui.panels.recruit
			if rec then
				panel.close()
				rec.open()
			else
				Ui.toast("Recruit opens soon", "info")
			end
			return
		end
		if st.locked then
			return
		end
		local cur = table.clone(slots())
		local s = slotOf(uid)
		if s then
			cur[s] = ""
			local ok, code = Squad.validate(cur, owned())
			if not ok then
				shake(action)
				toast(Strings[`code.{code}`] or "Not right now", "error")
				Ui.audio.play("squad.refuse")
				return
			end
			send(cur)
		else
			local e = emptySlot()
			if e then
				cur[e] = uid
				send(cur)
			end
		end
	end

	function panel.tapTab(id: string)
		st.filter = id
		render()
	end

	function panel.tapSort()
		st.sort = st.sort % #SORTS + 1
		render()
	end

	-- The Forge opens over this panel; closing it comes back here.
	function panel.tapGear(slot: string)
		local forge = Ui.panels and Ui.panels.forge
		local uid = st.selected and instOf(st.selected)
		if forge and uid then
			-- Hidden, not closed: a Frame does not stop taps reaching the buttons under it.
			sheet.Visible, backdrop.Visible = false, false
			forge.onClose = function()
				render()
				sheet.Visible, backdrop.Visible = true, true
			end
			forge.open({ tab = "TEMPER", slot = slot, unit = uid })
		end
	end
	for slot, g in gearSlots do
		g.button.Activated:Connect(function()
			panel.tapGear(slot)
		end)
	end

	function panel.tapTier(t: number)
		st.tier = t
		renderDetail()
	end

	for id, t in tabs do
		t.button.Activated:Connect(function()
			panel.tapTab(id)
		end)
	end
	sortBtn.Activated:Connect(panel.tapSort)
	for t, tb in tierBtns do
		tb.button.Activated:Connect(function()
			panel.tapTier(t)
		end)
	end
	action.Activated:Connect(panel.tapAction)

	ProfileView.changed:Connect(function()
		local d = data()
		if not st.busy and st.slots and (sameSlots(st.slots, d and d.loadout.slots) or os.clock() - st.heldAt > HOLD) then
			st.slots = nil -- the sync caught up: the profile is the truth again
		end
		if sheet.Visible then
			render()
		end
	end)
	remotes:WaitForChild("PartyState").OnClientEvent:Connect(function(state)
		st.locked = state ~= nil and (state.state == "Departing" or state.state == "Traveling")
		if sheet.Visible then
			render()
		end
	end)

	-- ── Layout: regular Full 940 x 530, compact 730 x 396 ───────────────────
	local function layout()
		local c = Ui.compact()
		if c then
			-- h: 396, or less under a phone's insets. The grid and the detail column give way.
			local h = Ui.panelHeight(sheet.Parent :: GuiObject, 396)
			sheet.Size = UDim2.fromOffset(730, h)
			Ui.headerFit(header, 200, true)
			countPill.Position = UDim2.new(1, -72, 0, 12)
			placeSides(730, 104)
			Ui.fitStrip(tabRow, 8, 58, 340, 56) -- up to the sort button; the strip scrolls if the tabs outgrow it
			sortBtn.Size, sortBtn.Position = UDim2.fromOffset(110, 56), UDim2.fromOffset(330, 58)
			grid.Position, grid.Size = UDim2.fromOffset(8, 118), UDim2.fromOffset(430, h - 192)
			gridLayout.CellSize = UDim2.fromOffset(96, 112)
			strip.Position, strip.Size = UDim2.fromOffset(8, h - 70), UDim2.fromOffset(714, 64)
			Ui.fitStrip(slotRow, 6, 4, 318, 56) -- up to the covers
			covers.Position, covers.Size = UDim2.fromOffset(330, 4), UDim2.fromOffset(#ELEMENTS * 26 + 6, 24)
			coversLabel.Visible = false
			warnText.Position, warnText.Size = UDim2.fromOffset(330, 28), UDim2.fromOffset(380, 32)
			detail.Position, detail.Size = UDim2.fromOffset(446, 52), UDim2.fromOffset(276, h - 128)
		else
			sheet.Size = UDim2.fromOffset(940, 530)
			Ui.headerFit(header, 250, false)
			countPill.Position = UDim2.new(1, -76, 0, 16)
			placeSides(940, 110)
			strip.Position, strip.Size = UDim2.fromOffset(16, 64), UDim2.fromOffset(908, 104)
			Ui.fitStrip(slotRow, 12, 10, 496, 84)
			covers.Position, covers.Size = UDim2.fromOffset(520, 14), UDim2.fromOffset(84 + #ELEMENTS * 30, 28)
			coversLabel.Visible = true
			warnText.Position, warnText.Size = UDim2.fromOffset(520, 48), UDim2.fromOffset(380, 40)
			detail.Position, detail.Size = UDim2.fromOffset(16, 176), UDim2.fromOffset(280, 344)
			Ui.fitStrip(tabRow, 312, 176, 474, 56)
			sortBtn.Size, sortBtn.Position = UDim2.fromOffset(130, 56), UDim2.fromOffset(794, 176)
			grid.Position, grid.Size = UDim2.fromOffset(312, 240), UDim2.fromOffset(616, 280)
			gridLayout.CellSize = UDim2.fromOffset(112, 132)
		end
		-- covers marks in a row after the label
		local x0 = if c then 0 else 84
		for i, el in ELEMENTS do
			coverMarks[el].Position = UDim2.fromOffset(x0 + (i - 1) * (if c then 26 else 30), 2)
		end
		-- tabs. Compact narrows them so four elements end clear of the sort button at 330.
		for id, t in tabs do
			local w = if id == "ALL" then (if c then 60 else 72) else (if c then 56 else 60)
			t.button.Size = UDim2.fromOffset(w, 56)
		end
		-- detail inside: body above the button
		local dw, dh = detail.Size.X.Offset, detail.Size.Y.Offset
		body.Position, body.Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(dw, dh - 86)
		action.Size, action.Position = UDim2.fromOffset(dw - 16, 56), UDim2.fromOffset(8, dh - 80)
		help.Size, help.Position = UDim2.fromOffset(dw - 16, 16), UDim2.fromOffset(8, dh - 22)
		-- A short detail column shows a smaller portrait, so the name is in view without a scroll.
		pFrame.Size = UDim2.new(1, -16, 0, if not c then 130 elseif sheet.Size.Y.Offset < 370 then 56 else 100)
		if sheet.Visible then
			render()
		end
	end
	Ui.onLayout(layout)
	layout()
	;(sheet.Parent :: GuiObject):GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	-- ── Open and close ────────────────────────────────────────────────────────
	function panel.open()
		if not st.busy and os.clock() - st.heldAt > HOLD then
			st.slots = nil
		end
		local was = panel.isOpen()
		Ui.showPanel(sheet, { backdrop = backdrop, scene = scene, home = UDim2.fromScale(0.5, 0.5), render = render })
		if not was then
			local tiles: { GuiObject } = {}
			for _, c in cards do
				if c.button.Visible then
					table.insert(tiles, c.button)
				end
			end
			Ui.arrive(tiles)
			Ui.arrive(table.clone(slotBtns))
		end
	end
	panel.onClose = nil :: (() -> ())?
	function panel.close()
		Ui.hidePanel(sheet)
		local fn = panel.onClose
		panel.onClose = nil
		if fn then
			fn()
		end
	end
	function panel.isOpen(): boolean
		return sheet.Visible and Ui.panelOpen(sheet)
	end
	-- M4's Mission CHANGE and the dev bridge call this with an owned instance.
	function panel.showDetail(u: any)
		panel.tapCard(u.id)
	end
	close.Activated:Connect(panel.close)
	backdrop.Activated:Connect(panel.close)
	panel.sheet = sheet

	-- Studio checks: what the panel shows right now.
	function panel.snapshot()
		local grid_ = {}
		local list = order()
		for _, u in list do
			local c = cards[u.id]
			table.insert(grid_, { id = u.id, locked = c and c.lock.Visible, seal = c and c.seal.Visible and c.sealText.Text or nil, new = c and c.dot.Visible, w = c and Ui.restingSize(c.button).X })
		end
		local squadIds = {}
		for i = 1, Squad.SIZE do
			local x = owned()[slots()[i] or ""]
			squadIds[i] = if x then x.id else "-"
		end
		-- Touch floor: the smallest side of every visible button, in px (du x s). Grid cards take
		-- the grid's cell size; scale-sized rows are skipped (none of them is a button).
		local s = Ui.scale()
		local small, worst = {}, math.huge
		for _, d in sheet:GetDescendants() do
			local w, h = 0, 0
			if d:IsA("GuiButton") then
				if d.Parent == grid then
					w, h = gridLayout.CellSize.X.Offset, gridLayout.CellSize.Y.Offset
				elseif d.Size.X.Scale == 0 and d.Size.Y.Scale == 0 then
					w, h = d.Size.X.Offset, d.Size.Y.Offset
				end
			end
			if w > 0 and d.Visible then
				worst = math.min(worst, math.min(w, h) * s)
			end
			if w > 0 and d.Visible and (w * s < 44 or h * s < 44) then
				local vis = true
				local a = d.Parent
				while a and a ~= sheet do
					if a:IsA("GuiObject") and not a.Visible then
						vis = false
					end
					a = a.Parent
				end
				if vis then
					table.insert(small, `{d.Name} {math.floor(w * s)}x{math.floor(h * s)}`)
				end
			end
		end
		return {
			count = Ui.motion.target(countText),
			squad = table.concat(squadIds, ","),
			action = action.Visible and action.Text or nil,
			actionKind = action:GetAttribute("Kind"),
			help = help.Text,
			warn = warnText.Text,
			selected = st.selected,
			name = dName.Text,
			damage = vDamage.Text,
			trait = dTrait.Text,
			price = dPrice.Text,
			copies = dCopies.Text,
			level = dLevel.Text,
			gear = gearRow.Visible and { weapon = gearSlots.weapon.key, charm = gearSlots.charm.key } or nil,
			sort = SORTS[st.sort],
			filter = st.filter,
			grid = grid_,
			spinner = spinner.Visible,
			locked = st.locked,
			busy = st.busy,
			queued = #st.queue,
			toasts = st.toasts,
			lastToast = st.lastToast,
			replies = st.replies,
			lastReply = st.lastReply,
			stripAlpha = strip.GroupTransparency,
			detailVisible = detail.Visible,
			small = small,
			worstPx = math.floor(worst * 10) / 10,
			scale = s,
			compact = Ui.compact(),
			sheet = { Ui.restingSize(sheet).X, Ui.restingSize(sheet).Y },
		}
	end
	local _ = Players
	local _t = TweenService
	return panel
end

return Ninjas
