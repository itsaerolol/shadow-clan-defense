-- The Clan Map (clan-map-spec 3, 8, 9): one node per island on a paper province, a strip for the
-- picked one, party flags on top, squad and START at the bottom. It renders from PartyState and the
-- viewer's ProfileView alone. The leader's record decides what is open; stamps, pips and reward
-- tags are the viewer's own. Fixed page: 1280 x 720 du, or 720 x 340 du compact, scaled to fit.
--
-- Contract with the return payoff (10.1): m.nodes[id] = { cell, plate, stamp, pips, fog, ring,
-- tag, newTag }, m.paths[childId] = { faint, brush }, m.koban = { pill, gain }, m.renderHeld(arrival),
-- m.render(). The one PartyState that carries an arrival plays MapArrival.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Islands = require(ReplicatedStorage.Shared.Islands)
local Difficulties = require(ReplicatedStorage.Shared.Difficulties)
local Progress = require(ReplicatedStorage.Shared.Progress)
local Units = require(ReplicatedStorage.Shared.Units)
local GateRoster = require(ReplicatedStorage.Shared.GateRoster)
local Omens = require(ReplicatedStorage.Shared.Omens)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Forge = require(ReplicatedStorage.Shared.Forge)
local kit = script.Parent.Parent:WaitForChild("kit")
local Items = require(kit:WaitForChild("Items"))
local MapNode = require(kit:WaitForChild("MapNode"))
local MapArrival = require(kit:WaitForChild("MapArrival"))
local PartyInvite = require(script.Parent:WaitForChild("PartyInvite"))

local ClanMap = {}

local C = Color3.fromRGB
local SEALS = { steel = C(120, 128, 150), ember = C(236, 116, 36), crimson = C(196, 28, 48) }
local BOOST = { drum = { "DRUM", C(150, 40, 40) }, wind = { "WIND", C(30, 110, 110) }, bell = { "BELL", C(150, 110, 20) } }
local CRIMSON = C(120, 24, 36)

local REGULAR = { w = 1280, h = 720, field = { 16, 72, 852, 536 }, strip = { 884, 72, 380, 536 } }
local COMPACT = { w = 720, h = 340, field = { 8, 58, 464, 216 }, strip = { 480, 58, 232, 216 } }

function ClanMap.build(Ui: any, ProfileView: any, remotes: Instance, scene: string)
	local T = Ui.T.color
	local B = Ui.T.button
	local player = Players.LocalPlayer
	local m: any = { state = nil, open = false, reason = "", nodes = {}, paths = {}, koban = {}, actions = {}, ui = Ui }
	local held: any = nil -- the arrival whose "before" picture is up (MapArrival)
	local fresh: { [string]: boolean } = {} -- islands the last match opened: NEW tag
	local compact = Ui.compact()

	local function invoke(name: string, ...): boolean
		local ok, text = remotes:WaitForChild(name):InvokeServer(...)
		if not ok and text then
			Ui.toast(text, "error")
		end
		return ok
	end
	local function isLeader(): boolean
		return m.state ~= nil and m.state.leader == player.UserId
	end
	local function myEntry(): any
		for _, mem in (m.state and m.state.members or {}) do
			if mem.userId == player.UserId then
				return mem
			end
		end
		return nil
	end

	-- ── Paper ──────────────────────────────────────────────────────────────
	local backdrop = Ui.new("Frame", { Name = "ClanMapPaper", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.WHITE, Visible = false, Active = true, Parent = Ui.screen("Backdrop", scene) })
	Ui.new("UIGradient", {
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, T.MAP_PAPER), ColorSequenceKeypoint.new(0.6, T.MAP_PAPER), ColorSequenceKeypoint.new(1, T.MAP_WASH) }),
		Parent = backdrop,
	})
	Ui.pattern(backdrop, "seigaiha", T.MAP_INK, 0.93)
	local paperArt = Ui.art(backdrop, "map_paper", { ScaleType = Enum.ScaleType.Crop })
	if not paperArt then
		Ui.art(backdrop, "panel_paper", {})
	end

	local sheet = Ui.new("Frame", { Name = "ClanMap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = Ui.layer("Panels", scene) })
	local page = Ui.new("Frame", { Name = "Page", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Parent = sheet })
	local pageScale = Ui.new("UIScale", { Name = "Fit", Parent = page })

	-- ── Top row ────────────────────────────────────────────────────────────
	local hanko = Ui.hanko(page, 44, "Gate")
	local title = Ui.text(page, { Name = "Title", Text = Strings["clanmap.title"], Font = Ui.DISPLAY, TextSize = 30, TextXAlignment = Enum.TextXAlignment.Left })
	local subtitle = Ui.text(page, { Name = "Province", Text = "", TextSize = 15, TextColor3 = T.PAPER, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
	local leaveBtn = Ui.button(page, "LEAVE", B.steel[1], B.steel[2], { Name = "Leave", TextSize = 22 })
	local foesBtn = Ui.button(page, "ENEMIES", B.info[1], B.info[2], { Name = "Enemies", TextSize = 20 })

	local flags = {}
	for i = 1, 4 do
		local f = Ui.new("TextButton", { Name = `Flag{i}`, BackgroundColor3 = T.PANEL_HI, Text = "", AutoButtonColor = false, Parent = page })
		Ui.corner(f, 8)
		Ui.motion.press(f)
		local bar = Ui.new("Frame", { Name = "Bar", Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = T.STEEL, Parent = f })
		Ui.corner(bar, 3)
		local head = Ui.new("ImageLabel", { Name = "Head", BackgroundColor3 = T.INK, Image = "", Parent = f })
		Ui.corner(head, 8)
		local initial = Ui.text(head, { Name = "Initial", Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 22, Text = "" })
		local name = Ui.text(f, { Name = "PlayerName", TextSize = 13, Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
		local status = Ui.text(f, { Name = "Status", Font = Ui.DISPLAY, TextSize = 13, Text = "", TextXAlignment = Enum.TextXAlignment.Left })
		local dot = Ui.new("Frame", { Name = "Ready", Size = UDim2.fromOffset(12, 12), BackgroundColor3 = T.NEXT, Visible = false, ZIndex = 3, Parent = f })
		Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dot })
		Ui.stroke(dot, T.INK, 2, true)
		local plus = Ui.text(f, { Name = "Plus", Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 34, Text = "+", TextColor3 = T.GREY, Visible = false })
		local cross = Ui.mark(f, "Close", 12, T.PAPER, { Name = "Remove", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 8), Visible = false })
		-- The member's gate rack and posts (gate-system-spec 10.7), read only.
		local rack = Ui.new("Frame", { Name = "Rack", BackgroundTransparency = 1, Visible = false, Parent = f })
		local posts = Ui.text(f, { Name = "Posts", TextSize = 11, TextColor3 = T.MUTE, Text = "", TextXAlignment = Enum.TextXAlignment.Left, Visible = false })
		flags[i] = { frame = f, bar = bar, head = head, initial = initial, name = name, status = status, dot = dot, plus = plus, cross = cross, rack = rack, posts = posts, rackKey = "", uid = nil }
	end

	-- ── Node field ─────────────────────────────────────────────────────────
	local field = Ui.new("Frame", { Name = "Field", BackgroundTransparency = 1, Parent = page })
	local pathLayer = Ui.new("CanvasGroup", { Name = "Paths", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = field })
	local home = Ui.new("Frame", { Name = "Home", Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = T.MAP_PAPER, Parent = field })
	Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = home })
	Ui.stroke(home, T.MAP_INK, 3, true)
	local homeMark = Ui.mark(home, "Gate", 24, T.MAP_INK, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	local homeArt = Ui.art(home, "map_hold", {})
	if homeArt then
		Ui.swap(homeArt, function(loaded)
			homeMark.Visible, home.BackgroundTransparency = not loaded, if loaded then 1 else 0
		end)
	end
	local homeName = Ui.text(field, { Name = "HomeName", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(130, 18), Text = Strings["clanmap.home"], TextSize = 13, TextColor3 = T.PAPER })
	local nodeLayer = Ui.new("Frame", { Name = "Nodes", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = field })

	local pill = Ui.new("Frame", { Name = "KobanPill", BackgroundColor3 = T.PANEL, ZIndex = 3, Parent = field })
	Ui.corner(pill, 10)
	Ui.stroke(pill, T.BRASS, 1, true)
	Ui.koban(pill, 18, UDim2.fromOffset(4, 3))
	m.koban.pill = Ui.text(pill, { Name = "Koban", Size = UDim2.new(1, -28, 1, 0), Position = UDim2.fromOffset(26, 0), Font = Ui.DISPLAY, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Text = "0", ZIndex = 4 })
	m.koban.gain = Ui.text(field, { Name = "Gain", Size = UDim2.fromOffset(90, 22), Font = Ui.DISPLAY, TextSize = 17, TextColor3 = T.GOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Visible = false, ZIndex = 4 })

	-- The team feed while the map is up (TeamFeed fills it).
	local feedHost = Ui.new("Frame", { Name = "Feed", BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 3, Parent = page })

	local peek = Ui.new("Frame", { Name = "Peek", AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = T.MAP_PAPER, Visible = false, ZIndex = 8, Parent = field })
	Ui.corner(peek, 10)
	Ui.stroke(peek, T.MAP_INK, 2, true)
	local function peekLine(name: string, y: number, size: number, font: Enum.Font): TextLabel
		return Ui.text(peek, { Name = name, Position = UDim2.fromOffset(8, y), Size = UDim2.new(1, -16, 0, size + 6), Font = font, TextSize = size, TextColor3 = T.MAP_INK, NoStroke = true, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 9, Text = "" })
	end
	local peekName = peekLine("Name", 6, 17, Ui.DISPLAY)
	local peekA = peekLine("Where", 30, 13, Ui.BODY)
	local peekB = peekLine("Twist", 50, 13, Ui.BODY)
	local peekC = peekLine("Reward", 70, 13, Ui.BODY)

	-- Provinces: arrows and page dots, only when there is more than one.
	local province = 1
	local leftArrow = Ui.button(field, "<", B.steel[1], B.steel[2], { Name = "PrevProvince", Size = UDim2.fromOffset(50, 50), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), ZIndex = 6, Visible = false })
	local rightArrow = Ui.button(field, ">", B.steel[1], B.steel[2], { Name = "NextProvince", Size = UDim2.fromOffset(50, 50), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), ZIndex = 6, Visible = false })
	local dots = Ui.text(field, { Name = "Pages", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(120, 16), TextSize = 13, Text = "", Visible = false })

	-- ── Strip ──────────────────────────────────────────────────────────────
	local strip = Ui.new("Frame", { Name = "Strip", BackgroundColor3 = T.PANEL, Parent = page })
	Ui.corner(strip, 14)
	Ui.panelArt(strip, "panel_lacquer")
	local function stripText(name: string, props: { [string]: any }): TextLabel
		local base: { [string]: any } = { Name = name, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "" }
		for k, v in props do
			base[k] = v
		end
		return Ui.text(strip, base)
	end
	local islandName = stripText("Island", { Font = Ui.DISPLAY, TextSize = 30 })
	local arenaLine = stripText("Arena", { TextSize = 15, TextColor3 = T.MUTE })
	local twistRow = Ui.new("Frame", { Name = "TwistRow", BackgroundTransparency = 1, Parent = strip })
	local oniRow = Ui.new("Frame", { Name = "Oni", BackgroundTransparency = 1, Parent = strip })
	local elementRow = Ui.new("Frame", { Name = "Elements", BackgroundTransparency = 1, Parent = strip })
	local seals = {}
	for i, d in Difficulties.list do
		local b = Ui.new("TextButton", { Name = d.id, BackgroundColor3 = SEALS[d.seal] or T.STEEL, Text = "", AutoButtonColor = true, Parent = strip })
		Ui.corner(b, 12)
		local inner = Ui.stroke(b, T.PAPER, 3, true)
		local sc = Ui.motion.scaleOf(b)
		Ui.motion.press(b, function()
			return if m.state and m.state.difficulty == d.id then 1.08 else 1
		end)
		local label = Ui.text(b, { Name = "Name", Size = UDim2.new(1, 0, 0, 20), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Text = string.upper(d.name), Font = Ui.DISPLAY, TextSize = 15 })
		local lockT = Ui.text(b, { Name = "Lock", Size = UDim2.new(1, -6, 0, 28), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Text = "", TextSize = 13, TextWrapped = true, TextColor3 = T.PAPER })
		seals[d.id] = { button = b, inner = inner, scale = sc, label = label, lock = lockT, order = i }
	end
	local omenRow = Ui.new("Frame", { Name = "Omens", BackgroundTransparency = 1, Parent = strip })
	local omenLayout = Ui.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = omenRow })
	local spoilsRow = Ui.new("Frame", { Name = "Spoils", BackgroundTransparency = 1, Parent = strip })
	local function spoilTile(name: string, top: Color3, bottom: Color3): (Frame, TextLabel)
		local t = Ui.new("Frame", { Name = name, BackgroundColor3 = Ui.WHITE, Parent = spoilsRow })
		Ui.corner(t, 8)
		Ui.gradient(t, top, bottom, 45)
		return t, Ui.text(t, { Name = "Value", Size = UDim2.new(1, -30, 1, 0), Position = UDim2.fromOffset(28, 0), Font = Ui.DISPLAY, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, Text = "0" })
	end
	local kobanTile, spoilKoban = spoilTile("Koban", C(255, 214, 90), C(190, 120, 20))
	Ui.koban(kobanTile, 20, UDim2.fromOffset(4, 6))
	local xpTile, spoilXp = spoilTile("ClanXp", C(120, 200, 255), C(30, 80, 190))
	Ui.text(xpTile, { Size = UDim2.new(0, 28, 1, 0), Position = UDim2.fromOffset(2, 0), Text = "XP", Font = Ui.DISPLAY, TextSize = 13 })
	local ironTile, spoilIron = spoilTile("Iron", C(150, 158, 176), C(70, 76, 92))
	Items.material(Ui, ironTile, "iron", 24, nil, { Position = UDim2.fromOffset(3, 4) })
	local firstRow = Ui.new("Frame", { Name = "FirstClear", BackgroundTransparency = 1, Parent = strip })
	local firstMark = Ui.mark(firstRow, "Tag", 18, T.GOLD, { Position = UDim2.fromOffset(0, 2) })
	local firstCheck = Ui.mark(firstRow, "Check", 18, T.LIME, { Position = UDim2.fromOffset(0, 2), Visible = false })
	local firstText = Ui.text(firstRow, { Name = "Text", Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -24, 1, 0), TextSize = 15, TextColor3 = T.GOLD, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "" })
	local bestText = stripText("Best", { TextSize = 13, TextColor3 = T.MUTE })
	local privacyBtn = Ui.button(strip, "OPEN", B.steel[1], B.steel[2], { Name = "Privacy", TextSize = 15 })
	local bonusText = stripText("FriendBonus", { TextSize = 13, TextColor3 = T.GOLD })

	-- ── Bottom bar ─────────────────────────────────────────────────────────
	local squadRow = Ui.new("Frame", { Name = "Squad", BackgroundTransparency = 1, Parent = page })
	local squadLabel = Ui.text(squadRow, { Name = "Label", Size = UDim2.fromOffset(70, 18), Position = UDim2.fromOffset(0, -18), Text = "SQUAD", Font = Ui.DISPLAY, TextSize = 15, TextColor3 = T.PAPER, TextXAlignment = Enum.TextXAlignment.Left })
	local changeBtn = Ui.button(page, "CHANGE", B.steel[1], B.steel[2], { Name = "Change", TextSize = 18 })
	local startBtn = Ui.button(page, "START", B.go[1], B.go[2], { Name = "Start", AnchorPoint = Vector2.new(1, 1), TextSize = 30 })
	Ui.shine(startBtn)
	local reasonText = Ui.text(page, { Name = "Reason", AnchorPoint = Vector2.new(1, 1), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right, Text = "" })

	local warBanner = Ui.new("Frame", { Name = "WarBanner", BackgroundColor3 = T.PANEL, BackgroundTransparency = 0.2, Visible = false, Parent = page })
	Ui.corner(warBanner, 8)
	local warTitle = Ui.text(warBanner, { Name = "Title", Size = UDim2.fromOffset(100, 34), Position = UDim2.fromOffset(6, 0), Font = Ui.DISPLAY, TextSize = 15, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, Text = "WAR BANNER" })
	local warLine = Ui.text(warBanner, { Name = "Ceiling", TextSize = 13, TextColor3 = T.PAPER, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local warCells = {}
	for i, track in { { "steel", "Steel" }, { "gates", "Gates" }, { "chest", "Chest" } } do
		local cell = Ui.new("Frame", { Name = track[1], BackgroundColor3 = T.INK, Parent = warBanner })
		Ui.corner(cell, 6)
		Ui.stroke(cell, T.BRASS, 1, true)
		Ui.text(cell, { Name = "Name", Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 1), TextSize = 12, TextColor3 = T.MUTE, Text = track[2] })
		local value = Ui.text(cell, { Name = "Value", Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 15), Font = Ui.DISPLAY, TextSize = 17, Text = "0" })
		warCells[i] = { id = track[1], frame = cell, value = value }
	end
	local warShown = false
	local boostRow = Ui.new("Frame", { Name = "Boosts", AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(200, 22), BackgroundTransparency = 1, Parent = page })
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = boostRow })
	local function boostSeals(list: { any })
		for _, c in boostRow:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		for i, b in list do
			local look = BOOST[b.id]
			if look then
				local seal = Ui.new("Frame", { Name = b.id, Size = UDim2.fromOffset(62, 22), BackgroundColor3 = look[2], LayoutOrder = i, Parent = boostRow })
				Ui.corner(seal, 11)
				Ui.stroke(seal, T.BRASS, 1, true)
				Ui.text(seal, { Size = UDim2.fromScale(1, 1), TextSize = 12, Text = `{look[1]} {b.minutes}m` })
			end
		end
	end

	-- ── Enemy list (playtest G6) ────────────────────────────────────────────
	local foes = Ui.new("Frame", { Name = "Foes", BackgroundColor3 = T.PANEL_LO, Visible = false, ZIndex = 7, Parent = page })
	Ui.corner(foes, 10)
	local foesTitle = Ui.text(foes, { Name = "Title", Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 6), Font = Ui.DISPLAY, TextSize = 15, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local foesList = Ui.new("ScrollingFrame", {
		Name = "List", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 30), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
		ScrollBarThickness = 4, ScrollBarImageColor3 = T.PAPER, Parent = foes,
	})
	local foesScale = Ui.new("UIScale", { Parent = foesList })
	local foesOpen = false

	-- A chip: the oni's element over the element it is weak to (Elements.weakTo).
	local function chip(parent: Instance, element: string, x: number, y: number)
		local weak = Elements.weakTo[element]
		local c = Ui.new("Frame", { Name = `Chip{element}`, Size = UDim2.fromOffset(100, 44), Position = UDim2.fromOffset(x, y), BackgroundColor3 = T.INK, Parent = parent })
		Ui.corner(c, 6)
		c:SetAttribute("Element", element)
		c:SetAttribute("Weak", weak)
		Ui.elementDisc(c, element, 20, { Position = UDim2.fromOffset(3, 2) })
		Ui.text(c, { Name = "Element", Size = UDim2.fromOffset(74, 20), Position = UDim2.fromOffset(26, 2), Text = element, TextSize = 14, TextColor3 = Ui.T.element[element].bright, TextXAlignment = Enum.TextXAlignment.Left })
		Ui.text(c, { Name = "Weak", Size = UDim2.fromOffset(34, 20), Position = UDim2.fromOffset(3, 22), Text = "weak", TextSize = 12, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })
		Ui.elementDisc(c, weak, 18, { Name = "WeakDisc", Position = UDim2.fromOffset(38, 23) })
		Ui.text(c, { Name = "WeakName", Size = UDim2.fromOffset(42, 20), Position = UDim2.fromOffset(58, 22), Text = weak, TextSize = 13, TextColor3 = Ui.T.element[weak].bright, TextXAlignment = Enum.TextXAlignment.Left })
	end

	local foesFor = ""
	local function renderFoes(mapId: string, diffName: string, name: string?)
		local map = Maps.row(mapId) or Maps.list[1]
		foesTitle.Text = `ENEMIES: {string.upper(name or map.name)}, {string.upper(diffName)}. BRING THE "WEAK" ELEMENT.`
		if foesFor == map.id then
			return
		end
		foesFor = map.id
		for _, ch in foesList:GetChildren() do
			ch:Destroy()
		end
		local rows = { types = 0, bosses = 0 }
		for _, foe in Maps.roster(map.id) do
			local column = if foe.boss then "bosses" else "types"
			local y = rows[column] * 48
			rows[column] += 1
			local row = Ui.new("Frame", { Name = foe.id, BackgroundTransparency = 1, Size = UDim2.fromOffset(if foe.boss then 190 else 500, 44), Position = UDim2.fromOffset(if foe.boss then 514 else 0, y), Parent = foesList })
			row:SetAttribute("Boss", foe.boss)
			Ui.text(row, { Name = "Name", Size = UDim2.fromOffset(80, if foe.boss then 24 else 44), Text = foe.name, Font = Ui.DISPLAY, TextSize = 16, TextColor3 = if foe.boss then T.GOLD else T.PAPER, TextXAlignment = Enum.TextXAlignment.Left })
			if foe.boss then
				Ui.text(row, { Name = "Tag", Size = UDim2.fromOffset(80, 18), Position = UDim2.fromOffset(0, 24), Text = "BOSS", Font = Ui.DISPLAY, TextSize = 13, TextColor3 = T.GOLD, TextXAlignment = Enum.TextXAlignment.Left })
			end
			for i, element in foe.elements do
				chip(row, element, 84 + (i - 1) * 104, 0)
			end
		end
		foesList.CanvasPosition = Vector2.zero
	end

	-- ── Records ────────────────────────────────────────────────────────────
	-- The viewer's own wins on an island.
	local function own(id: string): ({ [string]: boolean }, boolean)
		local data = ProfileView.data
		local rows = data and data.progress.maps[id]
		local won, claimed = {}, false
		for _, d in Difficulties.list do
			local row = rows and rows[d.id]
			won[d.id] = row ~= nil and (row.wins or 0) > 0
			claimed = claimed or won[d.id]
		end
		return won, claimed
	end

	-- "fog" | "near" | "open" | "won". The leader's record decides what is open.
	local function stateOf(id: string, before: any?): string
		local s = m.state
		local n = s and s.nodes and s.nodes[id]
		if not n or (not n.open and not n.near) then
			return "fog"
		end
		-- Before the match the islands behind the newly opened ones were still fogged.
		local island = Islands.get(id)
		if before and island and island.unlock and table.find(before.opened, island.unlock) then
			return "fog"
		end
		if not n.open or (before and table.find(before.opened, id)) then
			return "near"
		end
		local won = own(id)
		if before and before.island == id then
			won = before.won
		end
		return if won.normal then "won" else "open"
	end

	local function theFinal(x: any): boolean
		if x.kind ~= "main" then
			return false
		end
		for _, other in Islands.list do
			if other.kind == "main" and other.province == x.province and other.order > x.order then
				return false
			end
		end
		return true
	end

	-- ── Peek and node taps ─────────────────────────────────────────────────
	local peekToken = 0
	local function closePeek()
		peekToken += 1
		peek.Visible = false
	end
	local function openPeek(id: string)
		local island = Islands.get(id) :: any
		local n = m.nodes[id]
		if not n then
			return
		end
		local st = stateOf(id)
		local parent = island.unlock and Islands.get(island.unlock)
		peekName.Text = if st == "fog" then "???" else string.upper(island.name)
		if st == "fog" or st == "near" then
			peekA.Text = if parent then string.format(Strings["clanmap.locked"], parent.name) else ""
			peekB.Text, peekC.Text = "", ""
		else
			local map = Maps.row(island.map) :: any
			local waves = string.format(Strings["clanmap.waves"], map.waves)
			peekA.Text = if island.kind == "main" and not island.theme then waves else `{string.format(Strings["clanmap.on"], map.name)}. {waves}`
			local omen = island.twist[1] and Omens.get(island.twist[1])
			peekB.Text = if omen then omen.line else ""
			local reward = Islands.rewardText(island.reward)
			peekC.Text = if reward ~= "" then string.format(Strings["clanmap.firstClear"], reward) else ""
		end
		local size = if compact then Vector2.new(200, 80) else Vector2.new(220, 96)
		peek.Size = UDim2.fromOffset(size.X, size.Y)
		local at = n.cell.Position
		local x = math.clamp(at.X.Offset, size.X / 2, field.Size.X.Offset - size.X / 2)
		local above = at.Y.Offset > field.Size.Y.Offset / 3
		peek.AnchorPoint = Vector2.new(0.5, if above then 1 else 0)
		peek.Position = UDim2.fromOffset(x, at.Y.Offset + (if above then -n.cell.Size.Y.Offset / 2 else n.cell.Size.Y.Offset / 2))
		if not Ui.reducedMotion() then
			local scale = Ui.motion.scaleOf(peek)
			scale.Scale = 0.92
			Ui.motion.to(scale, "morph", { Scale = 1 })
		end
		peek.Visible = true
		peekToken += 1
		local token = peekToken
		task.delay(Config.CLAN_MAP.peekSeconds, function()
			if token == peekToken then
				peek.Visible = false
			end
		end)
	end

	local function shake(obj: GuiObject)
		if Ui.reducedMotion() then
			return
		end
		local home0 = obj.Position
		local t = TweenService:Create(obj, TweenInfo.new(0.045, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 3, true), { Position = home0 + UDim2.fromOffset(4, 0) })
		t.Completed:Connect(function()
			obj.Position = home0
		end)
		t:Play()
	end

	local actions = m.actions
	-- A tap on a node: the leader picks an open one; anyone else gets the peek plate.
	function actions.node(id: string): boolean
		local s = m.state
		if not s or s.state ~= "Forming" or not Islands.get(id) then
			return false
		end
		local st = stateOf(id)
		if st == "fog" or st == "near" then
			if st == "near" and m.nodes[id] then
				shake(m.nodes[id].cell)
			end
			openPeek(id)
			return false
		end
		if isLeader() then
			closePeek()
			if id == s.island then
				return true
			end
			return invoke("PartySetIsland", id)
		end
		openPeek(id)
		return false
	end
	function actions.map(mapId: string): boolean
		local island = Islands.of(mapId)
		return island ~= nil and actions.node(island.id)
	end

	-- ── Nodes and paths ────────────────────────────────────────────────────
	local builtCompact: boolean? = nil
	local function buildNodes()
		builtCompact = compact
		nodeLayer:ClearAllChildren()
		pathLayer:ClearAllChildren()
		table.clear(m.nodes)
		table.clear(m.paths)
		local page0 = if compact then COMPACT else REGULAR
		local fw, fh = page0.field[3], page0.field[4]
		local S = if compact then MapNode.SIZE.compact else MapNode.SIZE.regular
		local centres: { [string]: Vector2 } = {}
		for _, x in Islands.list do
			if x.province ~= province then
				continue
			end
			local cx, cy = Islands.cell(x.at, fw, fh, S.cell[1], S.cell[2])
			local n = MapNode.build(Ui, nodeLayer, x, compact, theFinal(x))
			n.cell.Position = UDim2.fromOffset(cx, cy)
			n.cell.ZIndex = 2
			Ui.motion.press(n.cell)
			n.cell.Activated:Connect(function()
				actions.node(x.id)
			end)
			m.nodes[x.id] = n
			-- The road between nodes runs from plate to plate.
			centres[x.id] = Vector2.new(cx, cy - S.cell[2] / 2 + S.nameH + 2 + S.main / 2)
		end
		local hx, hy = 0.05 * fw, 0.5 * fh
		home.Position = UDim2.fromOffset(hx, hy)
		homeName.Position = UDim2.fromOffset(math.max(65, hx), hy + 24)
		homeName.Visible = not compact and province == 1
		home.Visible = province == 1
		local function line(a: Vector2, b: Vector2, id: string)
			local d = b - a
			local angle = math.deg(math.atan2(d.Y, d.X))
			local faint = Ui.new("Frame", { Name = `{id}Faint`, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = pathLayer })
			local count = math.max(2, math.floor(d.Magnitude / 9))
			for i = 0, count do
				local at = a:Lerp(b, i / count)
				local dot = Ui.new("Frame", { Size = UDim2.fromOffset(2, 2), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(at.X, at.Y), BackgroundColor3 = T.MAP_INK, BackgroundTransparency = 0.3, Parent = faint })
				Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dot })
			end
			local thick = if compact then 3 else 5
			local mid = a:Lerp(b, 0.5)
			local brush = Ui.new("Frame", { Name = `{id}Brush`, Size = UDim2.fromOffset(d.Magnitude, thick), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(mid.X, mid.Y), Rotation = angle, BackgroundColor3 = T.MAP_INK, Visible = false, Parent = pathLayer })
			Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = brush })
			local art = Ui.art(brush, "map_brush", { ScaleType = Enum.ScaleType.Stretch })
			if art then
				Ui.swap(art, function(loaded)
					brush.BackgroundTransparency = if loaded then 1 else 0
				end)
			end
			return { faint = faint, brush = brush, from = a, thick = thick, size = brush.Size, position = brush.Position }
		end
		for _, x in Islands.list do
			local to = centres[x.id]
			if not to then
				continue
			end
			if x.unlock and centres[x.unlock] then
				m.paths[x.id] = line(centres[x.unlock], to, x.id)
			elseif not x.unlock and province == 1 then
				m.paths[x.id] = line(Vector2.new(hx, hy), to, x.id)
			end
		end
	end

	-- What a node shows: the true picture, or the one from before the match in `before`.
	local function viewOf(id: string, before: any?): any
		local s = m.state
		local won, claimed = own(id)
		if before and before.island == id then
			won, claimed = before.won, before.claimed
		end
		return {
			state = stateOf(id, before), picked = false, won = won, claimed = claimed,
			isNew = not before and fresh[id] == true and not won.normal,
			leader = if s and #s.members >= 2 then s.leader else nil,
		}
	end
	m.viewOf = function(id: string)
		return viewOf(id, nil)
	end

	local lastPicked: string? = nil
	local pulse: Tween? = nil
	local function renderNodes(before: any?)
		local s = m.state
		local picked = if before then before.island else s and s.island
		local departing = s ~= nil and (s.state == "Departing" or s.state == "Traveling")
		for id, n in m.nodes do
			local view = viewOf(id, before)
			view.picked = id == picked
			local st = view.state
			MapNode.apply(Ui, n, view)
			if departing and id ~= picked and st ~= "fog" then
				n.body.GroupTransparency = 0.5
			end
			local path = m.paths[id]
			if path then
				local open = st == "open" or st == "won"
				path.brush.Visible = open
				path.faint.Visible = not open
				path.brush.Size, path.brush.Position = path.size, path.position
			end
		end
		local node = picked and m.nodes[picked]
		if pulse then
			pulse:Cancel()
			pulse = nil
		end
		if node then
			node.ringStroke.Transparency = 0
			if departing and not Ui.reducedMotion() then
				pulse = TweenService:Create(node.ringStroke, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.7 })
				pulse:Play()
			end
			if picked ~= lastPicked and lastPicked and m.open and not Ui.reducedMotion() then
				node.ringScale.Scale = 1.3
				Ui.motion.to(node.ringScale, "stamp", { Scale = 1 })
				node.plateScale.Scale = 1
				Ui.motion.to(node.plateScale, "settle", { Scale = 1.12 })
			end
		end
		lastPicked = picked
	end

	-- ── Render ──────────────────────────────────────────────────────────────
	local friendCache: { [number]: boolean } = {}
	local function isFriend(uid: number): boolean
		if uid <= 0 then
			return false
		end
		if friendCache[uid] == nil then
			friendCache[uid] = false
			task.spawn(function()
				local ok, yes = pcall(player.IsFriendsWith, player, uid)
				friendCache[uid] = ok and yes == true
			end)
		end
		return friendCache[uid]
	end

	local heads: { [number]: string } = {}
	-- Three small tiles: each racked gate's element colour and mark.
	local function drawRack(f: any, mem: any)
		local list = mem and mem.rack
		local shown = Config.GATES.mode == "placed" and list ~= nil
		f.rack.Visible = shown
		f.posts.Visible = shown and not compact
		if not shown then
			return
		end
		f.posts.Text = `posts {mem.posts or 2}`
		local ids = {}
		for i = 1, Config.GATES.rackSlots do
			ids[i] = list[i] and list[i].gateId or ""
		end
		local key = `{table.concat(ids, ",")}:{compact}`
		if f.rackKey == key then
			return
		end
		f.rackKey = key
		f.rack:ClearAllChildren()
		local w, h = if compact then 14 else 16, if compact then 11 else 14
		for i, id in ids do
			local row = id ~= "" and GateRoster.get(id) or nil
			local tone = row and Ui.T.element[row.element]
			local cell = Ui.new("Frame", { Name = `Gate{i}`, Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset((i - 1) * (w + 2), 0), BackgroundColor3 = if tone then tone.dark else T.PANEL, Parent = f.rack })
			Ui.corner(cell, 3)
			Ui.stroke(cell, if tone then tone.bright else T.LINE, 1, true)
			if row then
				Ui.mark(cell, if tone then row.element else "Gate", h - 2, if tone then tone.bright else T.PAPER, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
			end
		end
	end

	local function headshot(f: any, uid: number, name: string)
		f.initial.Text = string.upper(string.sub(name, 1, 1))
		f.head.Image = heads[uid] or ""
		if uid > 0 and not heads[uid] then
			task.spawn(function()
				local ok, img = pcall(Players.GetUserThumbnailAsync, Players, uid, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
				if ok then
					heads[uid] = img
					if f.uid == uid then
						f.head.Image = img
						f.initial.Text = ""
					end
				end
			end)
		elseif heads[uid] then
			f.initial.Text = ""
		end
	end

	local function squadCards()
		for _, c in squadRow:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		local data = ProfileView.data
		local size = if compact then 50 else 64
		for i = 1, 5 do
			local uid = data and data.loadout.slots[i] or ""
			local u = uid ~= "" and data.units.owned[uid]
			local unit = u and Units.get(u.id)
			local c = Ui.new("Frame", { Name = `Card{i}`, Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset((i - 1) * (size + 6), 0), BackgroundColor3 = T.PANEL_HI, Parent = squadRow })
			Ui.corner(c, 8)
			if unit then
				Ui.stroke(c, Ui.T.element[unit.element].bright, 2, true)
				Ui.elementDisc(c, unit.element, size - 30, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3) })
				Ui.text(c, { Name = "Level", Size = UDim2.new(1, 0, 0, 14), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -2), Text = `Lv {u.level}`, TextSize = 13 })
			end
		end
	end

	local function clear(holder: Instance)
		for _, c in holder:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
	end

	local function renderStrip()
		local s = m.state
		local island = Islands.get(s.island) or Islands.of(s.map)
		if not island then
			return
		end
		local map = Maps.row(island.map) :: any
		local side = island.kind ~= "main" or island.theme ~= nil
		islandName.Text = string.upper(island.name)
		local waves = string.format(Strings["clanmap.waves"], map.waves)
		arenaLine.Text = if side then `{string.format(Strings["clanmap.on"], map.name)}. {waves}` else waves
		clear(twistRow)
		local omen = island.twist[1] and Omens.get(island.twist[1])
		if omen then
			local size = if compact then 16 else 28
			MapNode.omenSeal(Ui, twistRow, island.twist[1], size)
			local x = size + 6
			if compact then
				Ui.text(twistRow, { Name = "Twist", Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x, 1, 0), Text = `{omen.name}. {map.name}`, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
			else
				Ui.text(twistRow, { Name = "Name", Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x, 0, 18), Text = string.upper(omen.name), Font = Ui.DISPLAY, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left })
				Ui.text(twistRow, { Name = "Line", Position = UDim2.fromOffset(x, 19), Size = UDim2.new(1, -x, 0, 18), Text = omen.line, TextSize = 13, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
			end
		end
		clear(oniRow)
		clear(elementRow)
		if not compact then
			for i, typeId in map.types do
				MapNode.head(Ui, oniRow, typeId, false, 36).Position = UDim2.fromOffset((i - 1) * 42, 0)
			end
			for i, e in Maps.elements(island.map) do
				Ui.elementDisc(elementRow, e, 28, { Position = UDim2.fromOffset((i - 1) * 34, 0) })
			end
		end
		local diff = Difficulties.get(s.difficulty) or Difficulties.byId.normal
		renderFoes(island.map, diff.name, island.name)
		local leader = isLeader()
		for id, sd in seals do
			local selected = id == s.difficulty
			local open = s.unlocked[id] == true
			sd.scale.Scale = if selected then 1.08 else 1
			sd.inner.Transparency = if selected then 0 else 1
			sd.button.BackgroundTransparency = if open then 0 else 0.55
			local d = Difficulties.get(id)
			local need = d and d.unlock and Difficulties.get(d.unlock)
			sd.lock.Text = if open then "" else `Win {need and need.name or "?"}`
			sd.button.AutoButtonColor = leader and open
		end
		-- The difficulty's omens, without the twist shown above.
		clear(omenRow)
		for i, id in Maps.omens(island.map, s.difficulty) do
			local o = Omens.get(id)
			if o and not table.find(island.twist, id) then
				local row = Ui.new("Frame", { Name = o.name, Size = if compact then UDim2.fromOffset(108, 28) else UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, LayoutOrder = i, Parent = omenRow })
				MapNode.omenSeal(Ui, row, id, 24)
				Ui.text(row, { Name = "Name", Size = UDim2.new(1, -30, 0, 18), Position = UDim2.fromOffset(30, 3), Text = string.upper(o.name), Font = Ui.DISPLAY, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
				if not compact then
					Ui.text(row, { Name = "Line", Size = UDim2.new(1, -30, 0, 16), Position = UDim2.fromOffset(30, 20), Text = o.line, TextSize = 13, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })
				end
			end
		end
		local won, claimed = own(island.id)
		local first = if won[diff.id] then 0 else Progress.firstClear(diff.reward, island.factor)
		local r = Progress.reward(map.waves, true, diff.reward, 0, island.factor)
		Ui.motion.count(spoilKoban, r.koban + first)
		Ui.motion.count(spoilXp, r.clanXp)
		Ui.motion.count(spoilIron, Forge.drops(map.waves, true, diff.reward, island.factor, island.material, diff.horns, {}).iron or 0)
		local reward = Islands.rewardText(island.reward)
		firstRow.Visible = claimed or reward ~= ""
		firstMark.Visible, firstCheck.Visible = not claimed, claimed
		firstText.Text = if claimed then Strings["clanmap.cleared"] else string.format(Strings["clanmap.firstClear"], reward)
		firstText.TextColor3 = if claimed then T.PAPER else T.GOLD
		local data = ProfileView.data
		local row = data and data.progress.maps[island.id] and data.progress.maps[island.id][diff.id]
		bestText.Text = if row and (row.bestWave or 0) > 0 then `Best: wave {row.bestWave}` else "Best: not played yet"
		bestText.Visible = not compact
	end

	-- The viewer's koban now (the profile's, or the player attribute the server keeps).
	function m.kobanNow(): number
		local data = ProfileView.data
		return player:GetAttribute("Koban") or (data and data.wallet.koban) or 0
	end

	-- The "before" picture of an arrival: what the map showed when the match started.
	local function beforeOf(arrival: any): any
		local won, claimed = own(arrival.island)
		won = table.clone(won)
		if arrival.won and (arrival.firstClear or 0) > 0 then
			won[arrival.difficulty] = false
			claimed = won.normal or won.hard or won.nightfall
		end
		return { island = arrival.island, opened = arrival.opened or {}, won = won, claimed = claimed }
	end

	local function draw()
		local s = m.state
		if not s then
			return
		end
		local leader = isLeader()
		local island = Islands.get(s.island)
		if island and island.province ~= province then
			province = island.province
			buildNodes()
		end
		renderNodes(if held then beforeOf(held) else nil)
		renderStrip()
		-- Title row
		local leadName = nil
		for _, mem in s.members do
			if mem.leader then
				leadName = mem.name
			end
		end
		local row = Islands.provinces[province]
		subtitle.Text = if not leader and leadName then string.format(Strings["clanmap.leaderMap"], leadName) else (row and row.name or "")
		subtitle.Visible = not compact
		local many = #Islands.provinces > 1
		leftArrow.Visible, rightArrow.Visible, dots.Visible = many, many, many
		dots.Text = `{province} / {#Islands.provinces}`
		local paid = held and (held.koban or 0) + (held.bundle and held.bundle.koban or 0) or 0
		Ui.motion.count(m.koban.pill, math.max(0, m.kobanNow() - paid))
		-- Flags
		local friends = 0
		for i, f in flags do
			local mem = s.members[i]
			f.uid = mem and mem.userId
			f.plus.Visible = mem == nil
			f.head.Visible = mem ~= nil
			f.name.Visible = mem ~= nil and not compact
			f.status.Visible = mem ~= nil and not compact
			f.removable = leader and s.state == "Forming" and mem ~= nil and mem.userId ~= player.UserId
			f.cross.Visible = f.removable
			f.dot.Visible = compact and mem ~= nil and (mem.ready or mem.leader)
			f.frame.AutoButtonColor = mem == nil or f.removable
			drawRack(f, mem)
			if mem then
				f.name.Text = mem.name
				f.bar.BackgroundColor3 = if mem.leader then T.GOLD else T.STEEL
				f.status.Text = if mem.leader then "LEADER" elseif mem.ready then "READY" else "..."
				f.status.TextColor3 = if mem.ready or mem.leader then T.NEXT else T.MUTE
				if f.removable and m.armed == mem.userId then
					f.bar.BackgroundColor3, f.status.Text, f.status.TextColor3 = T.RED, "KICK?", T.RED
				end
				headshot(f, mem.userId, mem.name)
				if mem.userId ~= player.UserId and isFriend(mem.userId) then
					friends += 1
				end
			else
				f.bar.BackgroundColor3 = T.LINE
			end
		end
		local bonus = Progress.friendBonus(friends)
		bonusText.Text = if bonus > 0 then `Friend bonus +{math.floor(bonus * 100 + 0.5)}%` else ""
		privacyBtn.Text = if s.privacy == "Open" then "OPEN" else "FRIENDS ONLY"
		privacyBtn.Visible = leader
		-- START / READY
		local me = myEntry()
		local waiting = {}
		for _, mem in s.members do
			if not mem.ready and not mem.leader then
				table.insert(waiting, mem.name)
			end
		end
		if s.state == "Departing" then
			startBtn.Text = if leader then "CANCEL" elseif me and me.ready then "WAITING" else "READY"
			Ui.setButtonColors(startBtn, B.steel[1], B.steel[2])
			m.reason = `Departing {math.ceil(s.departLeft or s.departIn or 0)}`
		elseif s.state == "Traveling" then
			startBtn.Text = "..."
			Ui.setButtonColors(startBtn, B.disabled[1], B.disabled[2])
			m.reason = "Departing"
		elseif leader then
			startBtn.Text = "START"
			if s.canStart then
				Ui.setButtonColors(startBtn, B.go[1], B.go[2])
				m.reason = ""
			else
				Ui.setButtonColors(startBtn, B.disabled[1], B.disabled[2])
				m.reason = if #waiting > 0 then `Waiting for {table.concat(waiting, ", ")}` else "Loading"
			end
		else
			local ready = me and me.ready
			startBtn.Text = if ready then "WAITING" else "READY"
			if ready then
				Ui.setButtonColors(startBtn, B.steel[1], B.steel[2])
			else
				Ui.setButtonColors(startBtn, B.go[1], B.go[2])
			end
			m.reason = if ready then "Waiting for the leader" else ""
		end
		reasonText.Text = m.reason
		if compact and m.reason == "" and bonusText.Text ~= "" then
			reasonText.Text = bonusText.Text -- the friend bonus shares the reason line
		end
		bonusText.Visible = not compact
		local wb = s.banner
		warShown = false
		if wb then
			for _, cell in warCells do
				local n = wb[cell.id] or 0
				cell.value.Text = tostring(n)
				warShown = warShown or n > 0
			end
			local diffName = (Difficulties.get(s.difficulty) or Difficulties.byId.normal).name
			warLine.Text = if wb.ceiling then `Ceiling {wb.ceiling} on {diffName}` else `No ceiling on {diffName}`
		end
		warBanner.Visible = warShown and not foesOpen
		boostSeals(s.boosts or {})
		boostRow.Visible = not compact and not foesOpen
		squadCards()
	end
	function m.render()
		held = nil
		draw()
	end
	function m.renderHeld(arrival: any)
		held = arrival
		draw()
	end

	-- Studio checks (DevMission foes): draw any map's enemy list; `render` puts the party's back.
	m.foesList = foesList
	function m.renderFoes(mapId: string)
		renderFoes(mapId, "Normal")
	end

	-- Shows the list in place of the field (and, on compact, the strip).
	local function showFoes(on: boolean)
		foesOpen = on
		foes.Visible = on
		closePeek()
		for _, o in { field, squadRow, changeBtn, startBtn, reasonText, feedHost } do
			o.Visible = not on
		end
		strip.Visible = not (on and compact)
		warBanner.Visible = warShown and not on
		boostRow.Visible = not on and not compact
		foesBtn.Text = if on then "BACK" else "ENEMIES"
	end
	function actions.enemies()
		showFoes(not foesOpen)
		return foesOpen
	end

	-- ── Layout ──────────────────────────────────────────────────────────────
	local function place(obj: GuiObject, x: number, y: number, w: number, h: number)
		obj.Position, obj.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	end
	local function layout()
		compact = Ui.compact()
		local P = if compact then COMPACT else REGULAR
		page.Size = UDim2.fromOffset(P.w, P.h)
		local root = sheet.Parent :: GuiObject
		local scale = Ui.scale()
		if root and root.AbsoluteSize.X > 1 then
			pageScale.Scale = math.min(1, root.AbsoluteSize.X / scale / P.w, root.AbsoluteSize.Y / scale / P.h)
		end
		-- Top row
		hanko.Visible = not compact
		hanko.Position = UDim2.fromOffset(16, 10)
		place(title, if compact then 8 else 68, if compact then 10 else 8, if compact then 110 else 250, if compact then 30 else 32)
		title.TextSize = if compact then 20 else 30
		place(subtitle, 68, 40, 250, 20)
		local fw, fh, fg, fx = if compact then 52 else 150, if compact then 50 else 52, if compact then 6 else 8, if compact then 130 else 328
		for i, f in flags do
			place(f.frame, fx + (i - 1) * (fw + fg), if compact then 1 else 6, fw, fh)
			local placed = Config.GATES.mode == "placed"
			if compact then
				local hs = if placed then 30 else 36
				place(f.head, (fw - hs) / 2, if placed then 6 else 8, hs, hs)
				f.dot.Position = UDim2.fromOffset(38, if placed then 26 else 36)
				place(f.rack, 3, 38, 46, 11)
			else
				place(f.head, 6, 7, 40, 40)
				place(f.name, 52, if placed then 6 else 9, fw - 58, if placed then 15 else 18)
				place(f.status, 52, if placed then 20 else 28, fw - 58, if placed then 15 else 18)
				place(f.rack, 52, 36, 52, 14)
				place(f.posts, 108, 36, 40, 14)
			end
		end
		if compact then
			place(foesBtn, 492, 1, 110, 50)
			place(leaveBtn, 612, 1, 100, 50)
		else
			place(foesBtn, P.w - 16 - 130 - 8 - 150, 4, 150, 56)
			place(leaveBtn, P.w - 16 - 130, 4, 130, 56)
		end
		-- Field, pill, feed
		place(field, P.field[1], P.field[2], P.field[3], P.field[4])
		place(pill, if compact then 4 else 8, if compact then 4 else 8, if compact then 88 else 150, if compact then 24 else 30)
		m.koban.gain.Position = UDim2.fromOffset(if compact then 96 else 164, if compact then 4 else 10)
		if compact then
			place(feedHost, P.field[1] + 4, P.field[2] + P.field[4] - 52, 180, 50)
		else
			place(feedHost, P.field[1] + 8, P.field[2] + P.field[4] - 100, 300, 92)
		end
		-- Strip
		place(strip, P.strip[1], P.strip[2], P.strip[3], P.strip[4])
		local sw = P.strip[3] - (if compact then 16 else 24)
		local x = if compact then 8 else 12
		if compact then
			place(islandName, x, 4, sw, 22)
			islandName.TextSize = 18
			arenaLine.Visible = false
			place(twistRow, x, 26, sw, 16)
			for _, sd in seals do
				place(sd.button, x + (sd.order - 1) * 76 - 2, 46, 70, 50)
				sd.label.TextSize = 13
			end
			place(omenRow, x, 100, sw, 28)
			place(spoilsRow, x, 132, sw, 32)
			place(firstRow, x, 168, sw, 22)
			privacyBtn.Parent = page
			place(privacyBtn, 364, 1, 120, 50)
			oniRow.Visible, elementRow.Visible = false, false
		else
			place(islandName, x, 12, sw, 36)
			islandName.TextSize = 30
			arenaLine.Visible = true
			place(arenaLine, x, 50, sw, 20)
			place(twistRow, x, 76, sw, 40)
			place(oniRow, x, 122, sw, 36)
			place(elementRow, x, 162, sw, 28)
			oniRow.Visible, elementRow.Visible = true, true
			for _, sd in seals do
				place(sd.button, 34 + (sd.order - 1) * 108, 200, 96, 96)
				sd.label.TextSize = 15
			end
			place(omenRow, x, 304, sw, 76)
			place(spoilsRow, x, 384, sw, 36)
			place(firstRow, x, 428, sw, 24)
			place(bestText, x, 458, sw, 18)
			privacyBtn.Parent = strip
			place(privacyBtn, x, 478, 170, 50)
			place(bonusText, x + 180, 494, sw - 180, 18)
		end
		omenLayout.FillDirection = if compact then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
		local tw = if compact then 68 else 110
		local th = if compact then 32 else 36
		for i, tile in { kobanTile, xpTile, ironTile } do
			place(tile, (i - 1) * (tw + 6), 0, tw, th)
		end
		-- Bottom bar
		local card = if compact then 50 else 64
		local by = if compact then 283 else 632
		local left = if compact then 8 else 16
		place(squadRow, left, by, 5 * (card + 6), card)
		squadLabel.Visible = not compact
		local cx = left + 5 * (card + 6) + 8
		place(changeBtn, cx, by + (card - 56) / 2, if compact then 96 else 120, 56)
		local wx = cx + (if compact then 96 else 120) + (if compact then 8 else 16)
		place(warBanner, wx, by + (card - 56) / 2, if compact then 158 else 330, if compact then 50 else 56)
		warTitle.Visible = not compact
		local x1, cellW = if compact then 2 else 108, if compact then 50 else 64
		for i, cell in warCells do
			place(cell.frame, x1 + (i - 1) * (cellW + 4), 2, cellW, 32)
		end
		place(warLine, if compact then 4 else 6, if compact then 34 else 36, if compact then 150 else 318, 16)
		startBtn.Size = UDim2.fromOffset(if compact then 150 else 240, if compact then 50 else 72)
		startBtn.Position = UDim2.fromOffset(P.w - (if compact then 8 else 16), if compact then 336 else 704)
		reasonText.Size = UDim2.fromOffset(if compact then 220 else 300, 18)
		reasonText.Position = UDim2.fromOffset(P.w - (if compact then 8 else 16), (if compact then 336 else 704) - startBtn.Size.Y.Offset - 2)
		boostRow.Position = UDim2.fromOffset(P.w - 16 - 250, 656)
		-- The enemy list covers the field, and the strip too on compact.
		if compact then
			place(foes, 8, 58, 704, 216)
		else
			place(foes, P.field[1], P.field[2], P.field[3], P.field[4])
		end
		local k = if compact then 1 else 1.2
		foesScale.Scale = k
		foesList.Size = UDim2.fromOffset(704, (foes.Size.Y.Offset - 36) / k)
		if builtCompact ~= compact then
			buildNodes()
		end
		showFoes(foesOpen)
		if m.state then
			draw()
		end
	end

	-- ── Open, close ─────────────────────────────────────────────────────────
	-- Ink slash for the open (T2).
	local slash = Ui.new("Frame", { Name = "Slash", Size = UDim2.new(0, 160, 2, 0), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 20, BackgroundColor3 = T.INK, Visible = false, Parent = Ui.layer("Overlay", scene) })
	local invites = PartyInvite.build(Ui, remotes, scene, function()
		return m.state and m.state.id
	end, invoke)

	local function openScreen()
		if m.open then
			return
		end
		m.open = true
		lastPicked = nil
		showFoes(false)
		-- The lobby HUD steps aside with `scene` (Ui.modal). The paper covers the lobby.
		Ui.showPanel(sheet, { backdrop = backdrop, scene = scene, home = UDim2.fromScale(0.5, 0.5), render = draw })
		task.defer(layout) -- the layer has its size once shown
		if Ui.reducedMotion() then
			return
		end
		local cells: { GuiObject } = {}
		for _, x in Islands.list do
			local n = m.nodes[x.id]
			if n then
				table.insert(cells, n.cell)
			end
		end
		pathLayer.GroupTransparency = 1
		task.delay(0.25, function()
			Ui.motion.stagger(cells, 0.2)
			TweenService:Create(pathLayer, TweenInfo.new(0.2), { GroupTransparency = 0 }):Play()
		end)
		slash.Visible = true
		slash.Position = UDim2.fromScale(-0.2, 0.5)
		TweenService:Create(slash, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Position = UDim2.fromScale(1.2, 0.5) }):Play()
		task.delay(0.3, function()
			slash.Visible = false
		end)
	end
	local function closeScreen()
		m.open = false
		held = nil
		table.clear(fresh)
		closePeek()
		Ui.hidePanel(sheet)
		invites.close()
	end
	m.openScreen, m.closeScreen = openScreen, closeScreen

	-- ── Actions ────────────────────────────────────────────────────────────
	function actions.leave()
		return invoke("PartyLeave")
	end
	function actions.difficulty(id: string)
		if isLeader() and m.state and m.state.unlocked[id] then
			return invoke("PartySetDifficulty", id)
		end
		return false
	end
	function actions.privacy()
		if isLeader() then
			return invoke("PartySetPrivacy", if m.state.privacy == "Open" then "Friends" else "Open")
		end
		return false
	end
	-- The leader removes a member (m4-spec 5.1): the first tap on their flag asks, the second does it.
	function actions.kick(uid: number)
		if not isLeader() then
			return false
		end
		if m.armed ~= uid then
			m.armed = uid
			draw()
			task.delay(3, function()
				if m.armed == uid then
					m.armed = nil
					draw()
				end
			end)
			return true
		end
		m.armed = nil
		return invoke("PartyKick", uid)
	end
	function actions.start()
		local s = m.state
		if not s then
			return false
		end
		if isLeader() then
			if s.state == "Departing" then
				return invoke("PartyReady", false) -- the leader cancels the countdown
			end
			if s.canStart then
				return invoke("PartyStart")
			end
			Ui.toast(m.reason, "info")
			return false
		end
		local me = myEntry()
		return invoke("PartyReady", not (me and me.ready))
	end
	actions.invite, actions.inviteFriends = invites.invite, invites.inviteFriends
	actions.openInvites, actions.answer = invites.openInvites, invites.answer
	function actions.change()
		local ninjas = Ui.panels and Ui.panels.ninjas
		if not ninjas then
			return false
		end
		sheet.Visible = false
		backdrop.Visible = false
		ninjas.onClose = function()
			if m.open then
				sheet.Visible = true
				backdrop.Visible = true
			end
		end
		ninjas.open()
		return true
	end

	leaveBtn.Activated:Connect(actions.leave)
	startBtn.Activated:Connect(actions.start)
	privacyBtn.Activated:Connect(actions.privacy)
	changeBtn.Activated:Connect(actions.change)
	foesBtn.Activated:Connect(actions.enemies)
	for id, sd in seals do
		sd.button.Activated:Connect(function()
			actions.difficulty(id)
		end)
	end
	for _, f in flags do
		f.frame.Activated:Connect(function()
			if f.uid == nil then
				actions.openInvites()
			elseif f.removable then
				actions.kick(f.uid)
			end
		end)
	end
	for arrow, step in { [leftArrow] = -1, [rightArrow] = 1 } do
		arrow.Activated:Connect(function()
			province = (province - 1 + step) % #Islands.provinces + 1
			closePeek()
			buildNodes()
			renderNodes(nil)
		end)
	end

	Ui.onLayout(layout)
	layout()

	local departToken = 0
	remotes:WaitForChild("PartyState").OnClientEvent:Connect(function(state)
		local arrival = state and state.arrival
		m.state = state
		departToken += 1
		if state == nil then
			closeScreen()
			return
		end
		-- The Endless gate has its own sheet (lobby/EndlessCtl): the map stays shut for its party.
		if state.mode == "endless" then
			if m.open then
				closeScreen()
			end
			return
		end
		closePeek()
		if arrival then
			held = arrival
			for _, id in arrival.opened or {} do
				fresh[id] = true
			end
		end
		draw()
		if not (state.reformed and not m.open) then
			openScreen()
		end
		if arrival then
			MapArrival.play(m, arrival)
		end
		if state.state == "Departing" and state.departIn then
			local token = departToken
			local ends = os.clock() + state.departIn
			task.spawn(function()
				while token == departToken and m.state == state do
					state.departLeft = math.max(0, ends - os.clock())
					draw()
					task.wait(0.25)
				end
			end)
		end
	end)
	ProfileView.changed:Connect(function()
		if m.open then
			draw()
		end
	end)

	m.sheet = sheet
	m.page = page
	m.card = invites.card
	m.inviteSheet = invites.sheet
	m.stateOf = stateOf
	m.arrivalLog = function()
		return MapArrival.log
	end
	return m
end

return ClanMap
