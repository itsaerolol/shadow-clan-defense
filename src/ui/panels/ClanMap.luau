-- The Clan Map party screen (owner, 2026-12-13; new decision CM-13 replaces CM-7 to CM-12): the
-- Bad North paper map is scrapped. A bright lobby stands behind the screen, the party stands on the
-- left as full figures with silhouettes for empty seats, and a black panel on the right holds the
-- mission groups, the mission list, the picked mission's preview, difficulty, rewards and omens,
-- with START and CLOSE. A black bar along the bottom holds BACK, the squad, the hint, the privacy
-- lock, INVITE PLAYERS and JOIN PARTY. Layout follows the owner's reference screenshot; all art,
-- names and data are this game's own. Symbols over text where a symbol alone reads clearly.
-- It renders from PartyState and the viewer's ProfileView alone. The leader's record decides what
-- is open; stamps, NEW tags and reward tags are the viewer's own.
--
-- Contract: m.missionRows[id] = { frame, glow, stamp, newTag, picked }, m.koban = { pill, gain },
-- m.renderHeld(arrival), m.reveal(), m.render(), m.stateOf(id), m.viewOf(id). The one PartyState
-- that carries an arrival plays MapArrival.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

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
local Squad = require(ReplicatedStorage.Shared.Squad)
local kit = script.Parent.Parent:WaitForChild("kit")
local Items = require(kit:WaitForChild("Items"))
local MapNode = require(kit:WaitForChild("MapNode"))
local MapArrival = require(kit:WaitForChild("MapArrival"))
local PartyStandees = require(kit:WaitForChild("PartyStandees"))
local PartyInvite = require(script.Parent:WaitForChild("PartyInvite"))

local ClanMap = {}

local C = Color3.fromRGB
local SEALS = { steel = C(120, 128, 150), ember = C(236, 116, 36), crimson = C(196, 28, 48) }
local BOOST = { drum = { "DRUM", C(150, 40, 40) }, wind = { "WIND", C(30, 110, 110) }, bell = { "BELL", C(150, 110, 20) } }

-- band: the black bottom bar. card: a squad chip's side. icon: an icon button's side.
local REGULAR = { w = 1280, h = 720, band = 64, card = 48, icon = 48, foes = { 214, 90, 852, 520 } }
local COMPACT = { w = 720, h = 340, band = 48, card = 36, icon = 40, foes = { 8, 40, 704, 224 } }
local SEAL = 56 -- a difficulty button's side in the panel
local PANEL_BG = C(9, 9, 12)
local PURPLE = { C(168, 92, 255), C(104, 36, 196) } -- JOIN PARTY
local INVITE = { C(150, 245, 60), C(205, 205, 35) } -- INVITE PLAYERS, green into yellow

function ClanMap.build(Ui: any, ProfileView: any, remotes: Instance, scene: string)
	local T = Ui.T.color
	local B = Ui.T.button
	local player = Players.LocalPlayer
	local m: any = { state = nil, open = false, reason = "", nodes = {}, paths = {}, koban = {}, actions = {}, ui = Ui }
	local held: any = nil -- the arrival whose "before" picture is up (MapArrival)
	local fresh: { [string]: boolean } = {} -- islands the last match opened: NEW tag
	local compact = Ui.compact()
	local actions = m.actions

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
	local function clear(holder: Instance)
		for _, c in holder:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
	end
	local function centred(props: { [string]: any }?): { [string]: any }
		local p: { [string]: any } = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
		for k, v in props or {} do
			p[k] = v
		end
		return p
	end
	-- A glossy button that shows a mark instead of a word.
	local function iconButton(parent: Instance, name: string, mark: string, colors: { Color3 }): (TextButton, Frame)
		local b = Ui.button(parent, "", colors[1], colors[2], { Name = name })
		local icon = Ui.mark(b, mark, 24, Ui.WHITE, centred({ Name = "Icon", ZIndex = 3 }), colors[2])
		return b, icon
	end

	-- ── Backdrop: the real 3D lobby shows through ─────────────────────────
	-- No drawing stands in for it: the sheet is transparent, the world (Crow Pine Hold) is the
	-- background, and PartyStandees puts the party in it. The frame only catches stray taps.
	local backdrop = Ui.new("Frame", { Name = "ClanMapLobby", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Active = true, Parent = Ui.screen("Backdrop", scene) })

	local sheet = Ui.new("Frame", { Name = "ClanMap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = Ui.layer("Panels", scene) })
	-- The screen bleeds to the real screen edges, past a phone's safe area.
	Ui.screen("Panels", scene).ClipToDeviceSafeArea = false
	-- The party stands in the 3D lobby on the left (PartyStandees); the panel holds the picking.
	local field = Ui.new("Frame", { Name = "Field", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = sheet })	local top = Ui.new("Frame", { Name = "Top", BackgroundTransparency = 1, ZIndex = 2, Parent = sheet })
	local topScale = Ui.new("UIScale", { Name = "Fit", Parent = top })
	-- The black bottom bar, as in the reference.
	local band = Ui.new("Frame", { Name = "Band", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), BackgroundColor3 = Ui.WHITE, BorderSizePixel = 0, Active = true, ZIndex = 2, Parent = sheet })
	Ui.gradient(band, C(18, 18, 22), C(4, 4, 6), 90)
	local bandScale = Ui.new("UIScale", { Name = "Fit", Parent = band })
	local page = Ui.new("Frame", { ZIndex = 3, Name = "Page", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Parent = sheet })
	local pageScale = Ui.new("UIScale", { Name = "Fit", Parent = page })

	-- ── Over the lobby, top-left: koban, the feed, the war banner ────────
	local pill = Ui.new("Frame", { Name = "KobanPill", BackgroundColor3 = T.PANEL_LO, BackgroundTransparency = 0.15, ZIndex = 3, Parent = top })
	Ui.corner(pill, 10)
	Ui.stroke(pill, C(120, 120, 130), 1, true)
	Ui.koban(pill, 18, UDim2.fromOffset(4, 3))
	m.koban.pill = Ui.text(pill, { Name = "Koban", Size = UDim2.new(1, -28, 1, 0), Position = UDim2.fromOffset(26, 0), Font = Ui.DISPLAY, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Text = "0", ZIndex = 4 })
	m.koban.gain = Ui.text(top, { Name = "Gain", Size = UDim2.fromOffset(90, 22), Font = Ui.DISPLAY, TextSize = 17, TextColor3 = T.GOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Visible = false, ZIndex = 4 })

	-- The team feed while the map is up (TeamFeed fills it).
	local feedHost = Ui.new("Frame", { Name = "Feed", BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 3, Parent = top })

	local warBanner = Ui.new("Frame", { Name = "WarBanner", AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = T.PANEL, BackgroundTransparency = 0.2, Visible = false, Parent = top })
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
	local boostRow = Ui.new("Frame", { Name = "Boosts", AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(200, 22), BackgroundTransparency = 1, Parent = top })
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = boostRow })
	local function boostSeals(list: { any })
		clear(boostRow)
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

	-- ── Standing figures in the lobby (left), in 3D ────────────────────────
	local standees = PartyStandees.new()
	standees.setVisible(false)

	-- ── The right panel: groups, missions, difficulty, rewards ─────────────
	-- Layout after the owner's reference: a black panel, a green banner across its top, a group list,
	-- a mission list, the picked mission's preview with DIFFICULTY and REWARDS under it, and wide
	-- START and CLOSE buttons. Built at 760x580 du and scaled to its rect; a phone scales it down.
	local panel = Ui.new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = Ui.WHITE, BackgroundTransparency = 0.04, BorderSizePixel = 0, ZIndex = 4, Parent = sheet })
	Ui.gradient(panel, C(28, 28, 34), C(11, 11, 15), 90)
	Ui.corner(panel, 12)
	Ui.stroke(panel, C(120, 128, 145), 2, true)
	local panelScale = Ui.new("UIScale", { Name = "Fit", Parent = panel })
	local panelInner = Ui.new("Frame", { Name = "Inner", Size = UDim2.fromOffset(760, 580), BackgroundTransparency = 1, Parent = panel })
	local panelInnerScale = Ui.new("UIScale", { Parent = panelInner })
	-- The banner: green, tilted, overlapping the panel's top edge.
	local banner = Ui.new("Frame", { Name = "Banner", Size = UDim2.fromOffset(360, 64), Position = UDim2.fromOffset(196, -30), Rotation = -3, BackgroundColor3 = Ui.WHITE, ZIndex = 5, Parent = panelInner })
	Ui.gradient(banner, C(150, 255, 110), C(16, 190, 80), 25)
	Ui.corner(banner, 8)
	-- Diagonal sheen stripes across the banner, under the title.
	banner.ClipsDescendants = true
	for i, sx in { 120, 170, 220 } do
		Ui.new("Frame", { Name = `Stripe{i}`, Size = UDim2.fromOffset(22, 90), Position = UDim2.fromOffset(sx, -13), Rotation = 24, BackgroundColor3 = Ui.WHITE, BackgroundTransparency = 0.72, Parent = banner })
	end
	Ui.stroke(banner, C(10, 40, 20), 2, true)
	Ui.mark(banner, "Swap", 34, Ui.WHITE, { Name = "Swap", Position = UDim2.fromOffset(22, 15) }, C(40, 200, 90))
	Ui.text(banner, { Name = "Title", Size = UDim2.fromOffset(200, 64), Position = UDim2.fromOffset(66, 0), Font = Ui.DISPLAY, TextSize = 34, TextXAlignment = Enum.TextXAlignment.Left, Text = Strings["clanmap.party"] })
	for i = 1, 14 do
		local dot = Ui.new("Frame", { Name = `Dot{i}`, Size = UDim2.fromOffset(5, 5), Position = UDim2.fromOffset(272 + (i % 5) * 17, 14 + (i // 5) * 17), BackgroundColor3 = Ui.WHITE, BackgroundTransparency = 0.45, Parent = banner })
		Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dot })
	end
	-- A bordered section box inside the panel, as in the reference: its own shade, a light
	-- edge, so each part of the panel reads as a section within the section.
	local function sectionBox(name: string, x: number, y: number, w: number, h: number)
		local f = Ui.new("Frame", { Name = name, Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(x, y), BackgroundColor3 = Ui.WHITE, Parent = panelInner })
		Ui.gradient(f, C(42, 42, 50), C(17, 17, 21), 90)
		Ui.corner(f, 8)
		Ui.stroke(f, C(92, 98, 114), 1, true)
		return f
	end
	sectionBox("GroupBox", 8, 42, 190, 198)
	-- Mission groups (the reference's mode list): the main line and the side missions.
	local groupSel = "main"
	local groupTouched = false -- the player tapped a group; stop following the picked mission
	local groupBtns: { [string]: any } = {}
	for i, g in { { "main", Strings["clanmap.mainGroup"], Strings["clanmap.mainGroupSub"] }, { "side", Strings["clanmap.sideGroup"], Strings["clanmap.sideGroupSub"] } } do
		local b = Ui.new("TextButton", { Name = `Group{g[1]}`, Text = "", AutoButtonColor = false, BackgroundColor3 = C(26, 26, 30), Size = UDim2.fromOffset(178, 88), Position = UDim2.fromOffset(14, 48 + (i - 1) * 98), ZIndex = 2, Parent = panelInner })
		Ui.corner(b, 8)
		Ui.gradient(b, C(255, 255, 255), C(172, 178, 194), 90)
		local stroke = Ui.stroke(b, T.LINE, 1, true)
		Ui.motion.press(b)
		local title = Ui.text(b, { Name = "Title", Size = UDim2.fromOffset(166, 24), Position = UDim2.fromOffset(10, 8), Font = Ui.DISPLAY, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, Text = g[2] })
		Ui.text(b, { Name = "Sub", Size = UDim2.fromOffset(166, 30), Position = UDim2.fromOffset(10, 32), TextSize = 12, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, Text = g[3], TextTruncate = Enum.TextTruncate.AtEnd })
		Ui.mark(b, "Ninja", 16, T.PAPER, { Name = "PlayersIcon", Position = UDim2.fromOffset(10, 66) }, C(26, 26, 30))
		Ui.text(b, { Name = "Players", Size = UDim2.fromOffset(60, 18), Position = UDim2.fromOffset(30, 64), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Text = Strings["clanmap.players"] })
		local id = g[1]
		b.Activated:Connect(function()
			groupSel = id
			groupTouched = true
			listSig = ""
			if m.state then
				m.render()
			end
		end)
		groupBtns[id] = { button = b, stroke = stroke }
	end
	-- A code-drawn preview of an arena: sky, hills, a gold path, trees. Original shapes per arena.
	local PREVIEWS: { [string]: any } = {
		crow_pine_pass = { skyA = C(70, 150, 220), skyB = C(170, 220, 240), ground = C(70, 140, 70), hill = C(50, 110, 60), tree = C(30, 80, 40) },
		bamboo_marsh = { skyA = C(40, 170, 160), skyB = C(150, 230, 210), ground = C(60, 150, 90), hill = C(40, 120, 80), tree = C(24, 90, 50) },
		ember_pass = { skyA = C(230, 130, 70), skyB = C(250, 200, 140), ground = C(150, 90, 60), hill = C(120, 60, 50), tree = C(80, 50, 40) },
	}
	local function preview(parent: Instance, island: any, h: number, nameText: string?, width: number)
		local look = PREVIEWS[island.map] or PREVIEWS.crow_pine_pass
		local W = width
		local top = Ui.new("Frame", { Name = "Sky", Size = UDim2.new(1, 0, 0, h * 0.62), BackgroundColor3 = Ui.WHITE, Parent = parent })
		Ui.gradient(top, look.skyA, look.skyB, 90)
		local sun = Ui.new("Frame", { Name = "Sun", Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(W - 44, 10), BackgroundColor3 = C(255, 240, 180), BackgroundTransparency = 0.25, Parent = top })
		local c1 = Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = sun })
		local ground = Ui.new("Frame", { Name = "Ground", Size = UDim2.new(1, 0, 0, h * 0.4), Position = UDim2.fromOffset(0, h * 0.62), BackgroundColor3 = Ui.WHITE, Parent = parent })
		Ui.gradient(ground, look.ground, look.ground:Lerp(C(8, 20, 10), 0.55), 90)
		local hill = Ui.new("Frame", { Name = "Hill", Size = UDim2.fromOffset(W * 0.7, h * 0.3), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(W * 0.35, h * 0.64), Rotation = -4, BackgroundColor3 = Ui.WHITE, Parent = parent })
		Ui.gradient(hill, look.hill, look.hill:Lerp(C(8, 20, 10), 0.5), 90)
		Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = hill })
		for i, fx in { 0.25, 0.62, 0.82 } do
			local tx = W * fx
			local trunk = Ui.new("Frame", { Name = `Trunk{i}`, Size = UDim2.fromOffset(4, h * 0.18), Position = UDim2.fromOffset(tx, h * 0.66), BackgroundColor3 = C(60, 40, 26), Parent = parent })
			local crown = Ui.new("Frame", { Name = `Crown{i}`, Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(tx + 2, h * 0.64), BackgroundColor3 = look.tree, Parent = parent })
			local cc = Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = crown })
		end
		for i, fx in { 0.3, 0.48, 0.66 } do
			local seg = Ui.new("Frame", { Name = `Path{i}`, Size = UDim2.fromOffset(W * 0.22, 5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W * fx, h * (0.86 - i * 0.04)), Rotation = -14 + i * 12, BackgroundColor3 = C(232, 214, 170), Parent = parent })
			Ui.corner(seg, 3)
		end
		if nameText then
			-- A fade into the name at the bottom, transparent at the top of the shade.
			local shade = Ui.new("Frame", { Name = "Shade", Size = UDim2.new(1, 0, 0, h * 0.45), Position = UDim2.fromOffset(0, h * 0.55), BackgroundColor3 = C(6, 10, 8), Parent = parent })
			local sg = Instance.new("UIGradient")
			sg.Color = ColorSequence.new(C(6, 10, 8), C(6, 10, 8))
			sg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.25) })
			sg.Rotation = 90
			sg.Parent = shade
		end
		return parent
	end
	-- The mission list: any count, scrolling.
	local missionList = Ui.new("ScrollingFrame", {
		Name = "Missions", BackgroundColor3 = C(16, 16, 20), BorderSizePixel = 0, Position = UDim2.fromOffset(202, 48), Size = UDim2.fromOffset(212, 424),
		ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
		ScrollBarThickness = 4, ScrollBarImageColor3 = T.PAPER, ZIndex = 2, Parent = panelInner,
	})
	Ui.corner(missionList, 8)
	Ui.gradient(missionList, C(255, 255, 255), C(168, 174, 190), 90)
	Ui.stroke(missionList, C(92, 98, 114), 1, true)
	local listSig = ""
	-- Detail column.
	local detailX = 434
	local previewFrame = Ui.new("Frame", { Name = "Preview", BackgroundColor3 = Ui.WHITE, Size = UDim2.fromOffset(312, 150), Position = UDim2.fromOffset(detailX, 48), ZIndex = 2, Parent = panelInner })
	Ui.corner(previewFrame, 8)
	Ui.stroke(previewFrame, C(228, 233, 242), 2, true)
	local previewScene = Ui.new("Frame", { Name = "Scene", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1, ClipsDescendants = true, Parent = previewFrame })
	Ui.corner(previewScene, 8)
	local previewName = Ui.text(previewFrame, { Name = "Name", Size = UDim2.new(1, -16, 0, 32), Position = UDim2.fromOffset(10, 104), Font = Ui.DISPLAY, TextSize = 26, TextXAlignment = Enum.TextXAlignment.Left, Text = "", ZIndex = 3 })
	local previewSub = Ui.text(previewFrame, { Name = "Sub", Size = UDim2.new(1, -110, 0, 18), Position = UDim2.fromOffset(10, 130), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Text = "", ZIndex = 3 })
	local previewWaves = Ui.text(previewFrame, { Name = "Waves", Size = UDim2.fromOffset(100, 18), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 130), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, Text = "", ZIndex = 3 })
	local infoBtn, infoIcon = iconButton(previewFrame, "Enemies", "Info", B.steel)
	infoBtn.Size = UDim2.fromOffset(38, 38)
	infoBtn.ZIndex = 4
	local backIcon = Ui.mark(infoBtn, "Close", 24, Ui.WHITE, centred({ Name = "Icon", ZIndex = 5, Visible = false }), B.steel[2])
	infoBtn.Position = UDim2.fromOffset(312 - 46, 8)
	sectionBox("DifficultyBox", detailX - 6, 200, 324, 96)
	local diffLabel = Ui.text(panelInner, { Name = "DifficultyLabel", Size = UDim2.fromOffset(200, 18), Position = UDim2.fromOffset(detailX, 208), Font = Ui.DISPLAY, TextSize = 13, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, Text = Strings["clanmap.difficulty"] })
	local sealRow = Ui.new("Frame", { Name = "Seals", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, SEAL + 18), Position = UDim2.fromOffset(detailX, 228), Parent = panelInner })
	local seals = {}
	for i, d in Difficulties.list do
		local color = SEALS[d.seal] or T.STEEL
		local b = Ui.new("TextButton", { Name = d.id, Text = "", AutoButtonColor = false, BackgroundColor3 = color, Size = UDim2.fromOffset(SEAL, SEAL), Parent = sealRow })
		Ui.corner(b, 8)
		Ui.gradient(b, C(255, 255, 255), C(160, 166, 182), 90)
		local stroke = Ui.stroke(b, Ui.INK, 2, true)
		local sc = Ui.motion.scaleOf(b)
		Ui.motion.press(b, function()
			return if m.state and m.state.difficulty == d.id then 1.08 else 1
		end)
		local oni = Ui.mark(b, "Oni", 28, Ui.WHITE, { Name = "Oni", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(SEAL / 2, SEAL / 2 - 6), ZIndex = 2 }, color)
		Ui.text(b, { Name = "Name", Size = UDim2.fromOffset(SEAL, 14), Position = UDim2.fromOffset(0, SEAL - 16), Font = Ui.DISPLAY, TextSize = 9, ZIndex = 3, Text = string.upper(d.name) })
		local pips = Ui.new("Frame", { Name = "Pips", BackgroundTransparency = 1, Size = UDim2.fromOffset(i * 11 - 1, 11), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(SEAL / 2, SEAL + 2), Parent = b })
		for p = 1, i do
			Ui.mark(pips, "Pip", 11, Ui.WHITE, { Name = `Pip{p}`, Position = UDim2.fromOffset((p - 1) * 11 - 1, 0) }, color)
		end
		local lock = Ui.mark(b, "Lock", 22, Ui.WHITE, centred({ Name = "Lock", Visible = false, ZIndex = 4 }), color)
		seals[d.id] = { button = b, stroke = stroke, scale = sc, pips = pips, lock = lock, oni = oni, order = i }
	end
	sectionBox("RewardsBox", detailX - 6, 300, 324, 90)
	local rewardLabel = Ui.text(panelInner, { Name = "RewardsLabel", Size = UDim2.fromOffset(200, 18), Position = UDim2.fromOffset(detailX, 306), Font = Ui.DISPLAY, TextSize = 13, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, Text = Strings["clanmap.rewards"] })
	local spoilRow = Ui.new("Frame", { Name = "Spoils", BackgroundTransparency = 1, Position = UDim2.fromOffset(detailX, 328), Parent = panelInner })
	-- A dark reward box: an icon, then a number.
	local function spoilChip(name: string, order: number, width: number): (Frame, TextLabel)
		local f = Ui.new("Frame", { Name = name, Size = UDim2.fromOffset(width, 52), BackgroundColor3 = C(22, 22, 27), LayoutOrder = order, Parent = spoilRow })
		Ui.corner(f, 8)
		Ui.gradient(f, C(255, 255, 255), C(172, 178, 194), 90)
		Ui.stroke(f, C(70, 70, 82), 1, true)
		local v = Ui.text(f, { Name = "Value", Size = UDim2.new(1, -8, 0, 20), Position = UDim2.fromOffset(4, 28), Font = Ui.DISPLAY, TextSize = 16, Text = "0" })
		return f, v
	end
	local kobanChip, spoilKoban = spoilChip("Koban", 1, 88)
	Ui.koban(kobanChip, 26, UDim2.fromOffset(8, 3))
	local firstBadge = Ui.mark(kobanChip, "Tag", 14, T.GOLD, { Name = "First", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(8, 6), ZIndex = 3 })
	local xpChip, spoilXp = spoilChip("ClanXp", 2, 74)
	local xpBadge = Ui.new("Frame", { Name = "XpBadge", Size = UDim2.fromOffset(28, 22), Position = UDim2.fromOffset(6, 3), BackgroundColor3 = C(40, 84, 220), Parent = xpChip })
	Ui.corner(xpBadge, 5)
	Ui.gradient(xpBadge, C(255, 255, 255), C(160, 166, 182), 90)
	Ui.text(xpBadge, { Size = UDim2.fromScale(1, 1), Text = "XP", Font = Ui.DISPLAY, TextSize = 12 })
	local ironChip, spoilIron = spoilChip("Iron", 3, 70)
	Items.material(Ui, ironChip, "iron", 26, nil, { Position = UDim2.fromOffset(8, 3) })
	-- A side mission's one-time prize: the gold tag, its koban and its forge material.
	local prizeChip = Ui.new("Frame", { Name = "Prize", Size = UDim2.fromOffset(0, 52), BackgroundColor3 = C(70, 52, 14), BackgroundTransparency = 0.1, Visible = false, Parent = spoilRow })
	Ui.corner(prizeChip, 8)
	Ui.gradient(prizeChip, C(255, 255, 255), C(190, 175, 140), 90)
	Ui.stroke(prizeChip, T.GOLD, 1, true)
	local prizeFor = ""
	sectionBox("OmensBox", detailX - 6, 392, 324, 80)
	local omenLabel = Ui.text(panelInner, { Name = "OmensLabel", Size = UDim2.fromOffset(200, 18), Position = UDim2.fromOffset(detailX, 398), Font = Ui.DISPLAY, TextSize = 13, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, Text = Strings["clanmap.omens"] })
	local omenRow = Ui.new("Frame", { Name = "Omens", BackgroundTransparency = 1, Position = UDim2.fromOffset(detailX, 420), Parent = panelInner })
	-- Panel footer buttons are made with the band below (START shares the band's logic).

	-- ── Bottom band: the black bar ─────────────────────────────────────────
	-- BACK, the squad chips, swap and forge, the hint, privacy, INVITE PLAYERS, JOIN PARTY.
	local function strip(name: string): ScrollingFrame
		return Ui.new("ScrollingFrame", {
			Name = name, BackgroundTransparency = 1, BorderSizePixel = 0, ScrollingDirection = Enum.ScrollingDirection.X,
			ScrollBarThickness = 0, ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, CanvasSize = UDim2.new(), Parent = band,
		})
	end
	local backBtn = Ui.button(band, Strings["clanmap.back"], B.steel[1], B.steel[2], { Name = "Back", TextSize = 18 })
	local squadRow = strip("Squad")
	local changeBtn = iconButton(band, "Change", "Swap", B.indigo)
	local forgeBtn = iconButton(band, "Forge", "Hammer", B.indigo)
	local reasonText = Ui.text(band, { Name = "Reason", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "" })
	local privacyBtn, unlockIcon = iconButton(band, "Privacy", "Unlock", B.steel)
	local lockIcon = Ui.mark(privacyBtn, "Lock", 24, Ui.WHITE, centred({ Name = "Icon", ZIndex = 3, Visible = false }), B.steel[2])
	local inviteBtn = Ui.button(band, Strings["clanmap.invitePlayers"], INVITE[1], INVITE[2], { Name = "InvitePlayers", TextSize = 16 })
	local joinBtn = Ui.button(band, Strings["clanmap.joinParty"], PURPLE[1], PURPLE[2], { Name = "JoinParty", TextSize = 16 })
	-- Panel footer: START (green) and CLOSE (red), wide as in the reference.
	local startBtn = Ui.button(panelInner, "START", B.go[1], B.go[2], { Name = "Start", TextSize = 30, Size = UDim2.fromOffset(356, 62), Position = UDim2.fromOffset(14, 496) })
	Ui.shine(startBtn)
	local closeBtn = Ui.button(panelInner, Strings["clanmap.close"], B.danger[1], B.danger[2], { Name = "Close", TextSize = 26, Size = UDim2.fromOffset(356, 62), Position = UDim2.fromOffset(390, 496) })
	Ui.shine(closeBtn)
	Ui.mark(closeBtn, "Close", 26, Ui.WHITE, { Name = "CloseMark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(40, 31), ZIndex = 4 }, B.danger[2])

	-- ── Enemy list (playtest G6), behind the "i" ────────────────────────────
	local foes = Ui.new("Frame", { Name = "Foes", BackgroundColor3 = T.PANEL_LO, Visible = false, ZIndex = 7, Parent = page })
	Ui.corner(foes, 10)
	Ui.stroke(foes, T.LINE, 1, true)
	local foesTitle = Ui.text(foes, { Name = "Title", Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 6), Font = Ui.DISPLAY, TextSize = 15, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local foesList = Ui.new("ScrollingFrame", {
		Name = "List", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 30), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
		ScrollBarThickness = 4, ScrollBarImageColor3 = T.PAPER, Parent = foes,
	})
	local foesScale = Ui.new("UIScale", { Parent = foesList })
	-- The panel (and its "i") hides while the list is up, so the list carries its own close.
	local foesCloseBtn = iconButton(foes, "FoesClose", "Close", B.steel)
	foesCloseBtn.AnchorPoint = Vector2.new(1, 0)
	foesCloseBtn.Position = UDim2.new(1, -8, 0, 6)
	foesCloseBtn.Size = UDim2.fromOffset(38, 38)
	foesCloseBtn.ZIndex = 8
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
		local island = Islands.get(id) :: any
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
		return if won[island.diff or "normal"] then "won" else "open"
	end


	-- ── Picking ────────────────────────────────────────────────────────────
	local fit, viewW, viewH = 1, 1280, 720
	local province = 1
	-- A tap on a mission row: the leader picks it for the party; anyone else is told who picks.
	function actions.node(id: string): boolean
		local s = m.state
		if not s or s.state ~= "Forming" or not Islands.get(id) then
			return false
		end
		local st = stateOf(id)
		if st == "fog" or st == "near" then
			return false -- not open yet
		end
		if isLeader() then
			if id == s.island then
				return true
			end
			return invoke("PartySetIsland", id)
		end
		if id ~= s.island then
			Ui.toast(Strings["clanmap.leaderPicks"], "info")
		end
		return false
	end
	function actions.map(mapId: string): boolean
		local island = Islands.of(mapId)
		return island ~= nil and actions.node(island.id)
	end

	-- ── Mission list ───────────────────────────────────────────────────────
	-- One row per island in the picked group: a preview, the name, the province and the waves.
	-- Locked missions stay nameless. Any count scrolls.
	m.missionRows = {}
	local function buildMissionList()
		missionList:ClearAllChildren()
		table.clear(m.missionRows)
		local y = 6
		for _, island in Islands.list do
			if island.province ~= province or island.kind ~= groupSel then
				continue
			end
			local row = Ui.new("TextButton", { Name = island.id, Text = "", AutoButtonColor = false, BackgroundColor3 = C(24, 24, 29), Size = UDim2.fromOffset(200, 92), Position = UDim2.fromOffset(6, y), ZIndex = 2, Parent = missionList })
			Ui.corner(row, 8)
			Ui.gradient(row, C(255, 255, 255), C(170, 176, 192), 90)
			local stroke = Ui.stroke(row, C(70, 70, 82), 1, true)
			Ui.motion.press(row)
			local thumb = Ui.new("Frame", { Name = "Thumb", Size = UDim2.fromOffset(200, 56), BackgroundColor3 = Ui.WHITE, Parent = row })
			Ui.corner(thumb, 8)
			preview(thumb, island, 56, nil, 200)
			local shade = Ui.new("Frame", { Name = "Shade", Size = UDim2.fromOffset(200, 20), Position = UDim2.fromOffset(0, 36), BackgroundColor3 = C(6, 10, 8), Parent = row })
			local sg = Instance.new("UIGradient")
			sg.Color = ColorSequence.new(C(6, 10, 8), C(6, 10, 8))
			sg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.25) })
			sg.Rotation = 90
			sg.Parent = shade
			local nameT = Ui.text(row, { Name = "Name", Size = UDim2.fromOffset(150, 20), Position = UDim2.fromOffset(8, 34), Font = Ui.DISPLAY, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Text = "", ZIndex = 3 })
			local sub = Ui.text(row, { Name = "Sub", Size = UDim2.fromOffset(110, 16), Position = UDim2.fromOffset(8, 72), TextSize = 12, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, Text = "", ZIndex = 2 })
			local waves = Ui.text(row, { Name = "Waves", Size = UDim2.fromOffset(80, 16), AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(192, 72), TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, Text = "", ZIndex = 2 })
			local lock = Ui.mark(row, "Lock", 20, Ui.WHITE, { Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(182, 28), ZIndex = 4 }, C(24, 24, 29))
			local check = Ui.mark(row, "Check", 18, C(90, 230, 90), { Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(182, 28), ZIndex = 4 }, C(24, 24, 29))
			local stamp = Ui.new("Frame", { Name = "Stamp", Size = UDim2.fromOffset(74, 22), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(162, 62), Rotation = -8, BackgroundColor3 = C(20, 60, 24), BackgroundTransparency = 0.25, Visible = false, ZIndex = 4, Parent = row })
			Ui.corner(stamp, 4)
			Ui.stroke(stamp, C(90, 230, 90), 1.5, true)
			Ui.text(stamp, { Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 12, TextColor3 = C(90, 230, 90), Text = Strings["clanmap.cleared"] })
			local newTag = Ui.new("Frame", { Name = "NewTag", Size = UDim2.fromOffset(40, 18), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = T.GOLD, Visible = false, ZIndex = 4, Parent = row })
			Ui.corner(newTag, 4)
			Ui.text(newTag, { Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 11, TextColor3 = T.INK, Text = Strings["clanmap.new"] })
			local glow = Ui.new("Frame", { Name = "Glow", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 5, Parent = row })
			Ui.corner(glow, 8)
			local glowStroke = Ui.stroke(glow, T.GOLD, 3, true)
			local id = island.id
			row.Activated:Connect(function()
				actions.node(id)
			end)
			m.missionRows[id] = {
				frame = row, cell = row, stroke = stroke, glow = glow, glowStroke = glowStroke,
				stamp = stamp, stampScale = Ui.motion.scaleOf(stamp), newTag = newTag, newScale = Ui.motion.scaleOf(newTag),
				name = nameT, sub = sub, waves = waves, lock = lock, check = check, thumb = thumb, shade = shade, picked = false,
			}
			y += 100
		end
		missionList.CanvasSize = UDim2.fromOffset(0, y + 6)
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
	local function scrollToIsland(id: string)
		local row = m.missionRows[id]
		if row then
			missionList.CanvasPosition = Vector2.new(0, math.max(0, row.frame.Position.Y.Offset - 30))
		end
	end
	m.scrollToIsland = scrollToIsland
	local function renderMissionList(before: any?)
		local s = m.state
		-- Rebuild when the group, province or layout changed; repaint states on every draw.
		local sigParts = { groupSel, tostring(province), tostring(compact) }
		for _, island in Islands.list do
			table.insert(sigParts, stateOf(island.id, before))
		end
		local sig = table.concat(sigParts, "|")
		if sig ~= listSig then
			listSig = sig
			buildMissionList()
		end
		for id, g in groupBtns do
			local on = groupSel == id
			g.stroke.Color = if on then Ui.WHITE else T.LINE
			g.stroke.Thickness = if on then 2.5 else 1
			g.button.BackgroundColor3 = if on then C(38, 38, 46) else C(26, 26, 30)
		end
		local picked = if before then before.island else s and s.island
		local departing = s ~= nil and (s.state == "Departing" or s.state == "Traveling")
		for id, r in m.missionRows do
			local island = Islands.get(id) :: any
			local view = viewOf(id, before)
			local st = view.state
			r.picked = id == picked
			r.name.Text = if st == "fog" then "???" else island.name
			local prov = Islands.provinces[island.province]
			r.sub.Text = if st == "fog" then "" else (prov and prov.name or "")
			r.waves.Text = if st == "fog" then "" else string.format(Strings["clanmap.waves"], (Maps.row(island.map) :: any).waves)
			r.lock.Visible = st == "fog" or st == "near"
			r.check.Visible = st == "won"
			local diffId = island.diff or (s and s.difficulty or "normal")
			r.stamp.Visible = view.won[diffId] == true
			r.newTag.Visible = view.isNew
			r.stroke.Color = if r.picked then Ui.WHITE else C(70, 70, 82)
			r.stroke.Thickness = if r.picked then 3 else 1
			r.frame.BackgroundTransparency = if departing and not r.picked then 0.4 else 0
			r.name.TextColor3 = if st == "near" then T.MUTE else Ui.WHITE
		end
		if picked and picked ~= lastPicked and m.open and not Ui.reducedMotion() then
			local r = m.missionRows[picked]
			if r then
				r.glow.Visible = true
				r.glowStroke.Transparency = 0.2
				TweenService:Create(r.glowStroke, TweenInfo.new(0.5), { Transparency = 1 }):Play()
				task.delay(0.55, function()
					r.glow.Visible = false
				end)
			end
		end
		lastPicked = picked
	end

	-- ── The detail column ──────────────────────────────────────────────────
	local omenFor = ""
	local previewFor = ""
	local function renderDetail(before: any?)
		local s = m.state
		if not s or foesOpen then
			return
		end
		local island = (if before then Islands.get(before.island) else (Islands.get(s.island) or Islands.of(s.map))) :: any
		if not island then
			return
		end
		local map = Maps.row(island.map) :: any
		local diff = Difficulties.get(s.difficulty) or Difficulties.byId.normal
		-- Preview.
		previewName.Text = island.name
		local prov = Islands.provinces[island.province]
		previewSub.Text = prov and prov.name or ""
		previewWaves.Text = string.format(Strings["clanmap.waves"], map.waves)
		if previewFor ~= island.id then
			previewFor = island.id
			previewScene:ClearAllChildren()
			preview(previewScene, island, 150, island.name, 312)
		end
		-- Difficulty buttons in a row; a side mission has its one difficulty.
		local x = 0
		for _, d in Difficulties.list do
			local sd = seals[d.id]
			local on = not island.diff or d.id == island.diff
			sd.button.Visible = on
			if on then
				sd.button.Position = UDim2.fromOffset(x, 0)
				x += SEAL + 10
				local selected = d.id == s.difficulty
				local open = s.unlocked[d.id] == true
				sd.stroke.Color = if selected then Ui.WHITE else Ui.INK
				sd.stroke.Thickness = if selected then 3 else 2
				sd.scale.Scale = if selected then 1.08 else 1
				sd.button.BackgroundTransparency = if open then 0 else 0.55
				sd.lock.Visible = not open
				sd.oni.Visible = open
				sd.pips.Visible = open
			end
		end
		-- Omens: the island's twist, then the difficulty's. A tap names one.
		local omenIds = table.clone(island.twist)
		if not island.diff then
			for _, id in Maps.omens(island.map, s.difficulty) do
				if not table.find(omenIds, id) then
					table.insert(omenIds, id)
				end
			end
		end
		local key = table.concat(omenIds, ",")
		if key ~= omenFor then
			omenFor = key
			clear(omenRow)
			for i, id in omenIds do
				local o = Omens.get(id)
				local col, rowN = (i - 1) % 7, (i - 1) // 7
				local b = Ui.new("TextButton", { Name = id, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(col * 44, rowN * 44), ZIndex = 2, Parent = omenRow })
				local seal = MapNode.omenSeal(Ui, b, id, 36)
				if seal then
					seal.AnchorPoint, seal.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
				end
				Ui.motion.press(b)
				b.Activated:Connect(function()
					if o then
						Ui.toast(string.format(Strings["clanmap.omen"], o.name, o.line), "info")
					end
				end)
			end
		end
		local hasOmens = #omenIds > 0
		omenLabel.Visible = hasOmens
		omenRow.Visible = hasOmens
		omenRow.Size = UDim2.fromOffset(math.min(#omenIds, 7) * 44, math.ceil(math.max(1, #omenIds) / 7) * 44)
		-- Rewards for the picked difficulty, the first-clear bonus counted in.
		local won, claimed = own(island.id)
		if before and before.island == island.id then
			won, claimed = before.won, before.claimed
		end
		local first = if won[diff.id] then 0 else Progress.firstClear(diff.reward, island.factor)
		local r = Progress.reward(map.waves, true, diff.reward, 0, island.factor)
		Ui.motion.count(spoilKoban, r.koban + first)
		Ui.motion.count(spoilXp, r.clanXp)
		Ui.motion.count(spoilIron, Forge.drops(map.waves, true, diff.reward, island.factor, island.material, diff.horns, {}).iron or 0)
		firstBadge.Visible = first > 0
		local prize = island.reward
		prizeChip.Visible = prize ~= nil and not claimed
		if prize and prizeFor ~= island.id then
			prizeFor = island.id
			clear(prizeChip)
			Ui.mark(prizeChip, "Tag", 18, T.GOLD, { Position = UDim2.fromOffset(8, 6) })
			local px = 30
			if prize.koban then
				Ui.koban(prizeChip, 20, UDim2.fromOffset(px, 5))
				local text = tostring(prize.koban)
				Ui.text(prizeChip, { Position = UDim2.fromOffset(px + 22, 0), Size = UDim2.fromOffset(#text * 10 + 4, 30), Font = Ui.DISPLAY, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Text = text })
				px += 22 + #text * 10 + 10
			end
			for mat, count in prize.mats or {} do
				Items.material(Ui, prizeChip, mat, 22, nil, { Position = UDim2.fromOffset(px, 4) })
				local text = tostring(count)
				Ui.text(prizeChip, { Position = UDim2.fromOffset(px + 24, 0), Size = UDim2.fromOffset(#text * 10 + 4, 30), Font = Ui.DISPLAY, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Text = text })
				px += 24 + #text * 10 + 10
			end
			prizeChip.Size = UDim2.fromOffset(px, 52)
		end
		kobanChip.Position = UDim2.fromOffset(0, 0)
		xpChip.Position = UDim2.fromOffset(96, 0)
		ironChip.Position = UDim2.fromOffset(178, 0)
		prizeChip.Position = UDim2.fromOffset(0, 60)
		spoilRow.Size = UDim2.fromOffset(312, if prizeChip.Visible then 112 else 52)
		renderFoes(island.map, diff.name, island.name)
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

	-- Squad chips in the black bar: the ninja's portrait on its element, rarity rim, level coin. An
	-- empty slot is a plus. Any chip opens the roster. Rebuilt only on change; any count scrolls.
	local squadKey = ""
	local function squadCards()
		local data = ProfileView.data
		local P = if compact then COMPACT else REGULAR
		local parts = { tostring(compact) }
		for i = 1, Squad.SIZE do
			local uid = data and data.loadout.slots[i] or ""
			local u = uid ~= "" and data.units.owned[uid]
			table.insert(parts, if u then `{u.id}:{u.level}:{u.stars or 0}` else "-")
		end
		local key = table.concat(parts, "|")
		if key == squadKey then
			return
		end
		squadKey = key
		clear(squadRow)
		local size = P.card
		for i = 1, Squad.SIZE do
			local uid = data and data.loadout.slots[i] or ""
			local u = uid ~= "" and data.units.owned[uid]
			local unit = u and Units.get(u.id)
			local c = Ui.new("TextButton", { Name = `Card{i}`, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset((i - 1) * (size + 4), 0), BackgroundColor3 = T.PANEL_HI, Parent = squadRow })
			Ui.corner(c, 8)
			Ui.motion.press(c)
			c.Activated:Connect(function()
				actions.change()
			end)
			if unit then
				local tone = Ui.T.element[unit.element]
				c.BackgroundColor3 = Ui.WHITE
				Ui.gradient(c, tone.bright:Lerp(T.PANEL_HI, 0.35), tone.dark:Lerp(T.PANEL_LO, 0.3), 90)
				Ui.stroke(c, Ui.RARITY[unit.rarity] or tone.bright, 2, true)
				Ui.portrait(c, u.id, { Name = "Portrait", Size = UDim2.fromScale(1, 1), ZIndex = 2 })
				local coin = if compact then 14 else 18
				local lv = Ui.new("Frame", { Name = "Level", Size = UDim2.fromOffset(coin, coin), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, coin / 2 + 1, 1, -coin / 2 - 1), BackgroundColor3 = T.INK, ZIndex = 4, Parent = c })
				Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = lv })
				Ui.stroke(lv, T.GOLD, 1.5, true)
				Ui.text(lv, { Size = UDim2.fromScale(1, 1), Text = tostring(u.level), Font = Ui.DISPLAY, TextSize = if compact then 9 else 11, ZIndex = 5 })
				Ui.elementDisc(c, unit.element, if compact then 11 else 15, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(-2, 2), ZIndex = 4 })
			else
				c.BackgroundTransparency = 0.45
				Ui.stroke(c, T.LINE, 1.5, true)
				Ui.mark(c, "Plus", if compact then 14 else 18, T.GREY, centred())
			end
		end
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
			listSig = ""
		end
		-- The group follows the picked mission unless the player tapped a group. An
		-- arrival (held) owns the group again, so the payoff shows the island just played.
		if held then
			groupTouched = false
		end
		if island and not held and not groupTouched and island.kind ~= groupSel then
			groupSel = island.kind
			listSig = ""
		end
		local before = if held then beforeOf(held) else nil
		renderMissionList(before)
		renderDetail(before)
		local paid = held and (held.koban or 0) + (held.bundle and held.bundle.koban or 0) or 0
		Ui.motion.count(m.koban.pill, math.max(0, m.kobanNow() - paid))
		-- The party stands on the left: filled figures, silhouettes for empty seats.
		local friends = 0
		local members = {}
		for _, mem in s.members do
			table.insert(members, {
				userId = mem.userId, name = mem.name, leader = mem.leader == true, ready = mem.ready == true,
				removable = leader and s.state == "Forming" and mem.userId ~= player.UserId,
			})
			if mem.userId ~= player.UserId and isFriend(mem.userId) then
				friends += 1
			end
		end
		standees.set(members, player.UserId, Config.PARTY.size, function()
			actions.openInvites()
		end, function(uid: number)
			for _, mem in members do
				if mem.userId == uid and mem.removable then
					actions.kick(uid)
				end
			end
		end)
		local bonus = Progress.friendBonus(friends)
		local bonusText = if bonus > 0 then `Friend bonus +{math.floor(bonus * 100 + 0.5)}%` else ""
		unlockIcon.Visible = s.privacy == "Open"
		lockIcon.Visible = s.privacy ~= "Open"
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
			joinBtn.Text = startBtn.Text
			Ui.setButtonColors(joinBtn, B.steel[1], B.steel[2])
			m.reason = `Departing {math.ceil(s.departLeft or s.departIn or 0)}`
		elseif s.state == "Traveling" then
			startBtn.Text = "..."
			Ui.setButtonColors(startBtn, B.disabled[1], B.disabled[2])
			joinBtn.Text = "..."
			Ui.setButtonColors(joinBtn, B.disabled[1], B.disabled[2])
			m.reason = "Departing"
		elseif leader then
			startBtn.Text = "START"
			joinBtn.Text = "START"
			if s.canStart then
				Ui.setButtonColors(startBtn, B.go[1], B.go[2])
				Ui.setButtonColors(joinBtn, B.go[1], B.go[2])
				m.reason = ""
			else
				Ui.setButtonColors(startBtn, B.disabled[1], B.disabled[2])
				Ui.setButtonColors(joinBtn, B.disabled[1], B.disabled[2])
				m.reason = if #waiting > 0 then `Waiting for {table.concat(waiting, ", ")}` else "Loading"
			end
		else
			local ready = me and me.ready
			startBtn.Text = if ready then "WAITING" else "READY"
			joinBtn.Text = if ready then "WAITING" else Strings["clanmap.joinParty"]
			if ready then
				Ui.setButtonColors(startBtn, B.steel[1], B.steel[2])
				Ui.setButtonColors(joinBtn, B.steel[1], B.steel[2])
			else
				Ui.setButtonColors(startBtn, B.go[1], B.go[2])
				Ui.setButtonColors(joinBtn, PURPLE[1], PURPLE[2])
			end
			m.reason = if ready then "Waiting for the leader" else ""
		end
		reasonText.Text = if m.reason ~= "" then m.reason elseif bonusText ~= "" then bonusText else Strings["clanmap.chooseHint"]
		reasonText.TextColor3 = if m.reason ~= "" then T.PAPER else T.GOLD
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
	-- The return payoff: show what the win opened in the list.
	function m.reveal()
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

	-- The enemy list covers the map; the "i" turns into a close mark while it is up.
	local function showFoes(on: boolean)
		foesOpen = on
		foes.Visible = on
		panel.Visible = not on
		standees.setVisible(not on)
		feedHost.Visible = not on
		warBanner.Visible = warShown and not on
		boostRow.Visible = not on and not compact
		infoIcon.Visible, backIcon.Visible = not on, on
		if m.state then
			renderDetail(if held then beforeOf(held) else nil)
		end
	end
	function actions.enemies()
		showFoes(not foesOpen)
		return foesOpen
	end

	-- ── Layout ────────────────────────────────────────────────────────────
	local function place(obj: GuiObject, x: number, y: number, w: number, h: number)
		obj.Position, obj.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	end
	local function sizeIcon(b: GuiObject, side: number)
		for _, c in b:GetChildren() do
			if c:IsA("Frame") and c.Name == "Icon" then
				c.Size = UDim2.fromOffset(math.floor(side * 0.48), math.floor(side * 0.48))
			end
		end
	end
	local builtCompact: boolean? = nil
	local function layout()
		compact = Ui.compact()
		local P = if compact then COMPACT else REGULAR
		page.Size = UDim2.fromOffset(P.w, P.h)
		local root = sheet.Parent :: GuiObject
		local scale = Ui.scale()
		if root and root.AbsoluteSize.X > 1 then
			fit = math.min(1, root.AbsoluteSize.X / scale / P.w, root.AbsoluteSize.Y / scale / P.h)
			pageScale.Scale, topScale.Scale, bandScale.Scale, panelScale.Scale = fit, fit, fit, fit
			viewW, viewH = root.AbsoluteSize.X / scale / fit, root.AbsoluteSize.Y / scale / fit
		end
		band.Size = UDim2.fromOffset(viewW, P.band)
		-- Top strip: in Roblox's own top bar row, between its buttons. The koban pill sits left.
		local edge = if compact then 8 else 14
		local bar = Ui.layer("Topbar")
		local barAt, barSize, sheetAt = bar.AbsolutePosition, bar.AbsoluteSize, root.AbsolutePosition
		local tx, ty, tw, th
		if barSize.Y > 8 and barSize.X > 200 then
			tx, ty = (barAt.X - sheetAt.X) / scale, (barAt.Y - sheetAt.Y) / scale
			tw, th = barSize.X / scale / fit, barSize.Y / scale / fit
		else
			tx, ty, tw, th = 0, 0, viewW, P.icon + 8
		end
		top.Position, top.Size = UDim2.fromOffset(tx, ty), UDim2.fromOffset(tw, th + 130)
		local pillW, pillH = if compact then 88 else 120, if compact then 26 else 30
		place(pill, 8, (th - pillH) / 2, pillW, pillH)
		m.koban.gain.Position = UDim2.fromOffset(8 + pillW + 8, (th - 22) / 2)
		if compact then
			place(feedHost, 8, th + 4, 170, 46)
			place(warBanner, tw / 2, th + 2, 158, 50)
		else
			place(feedHost, 8, th + 6, 280, 84)
			place(warBanner, tw / 2, th + 6, 330, 56)
		end
		warTitle.Visible = not compact
		local x1, cellW = if compact then 2 else 108, if compact then 50 else 64
		for i, cell in warCells do
			place(cell.frame, x1 + (i - 1) * (cellW + 4), 2, cellW, 32)
		end
		place(warLine, if compact then 4 else 6, if compact then 34 else 36, if compact then 150 else 318, 16)
		boostRow.AnchorPoint = Vector2.new(0, 0)
		boostRow.Position = UDim2.fromOffset(8, th + (if compact then 52 else 94))
		-- The panel on the right, between the top bar and the black bar.
		local availTop = ty + th + 8
		local availH = math.max(200, viewH - P.band - availTop - 10)
		local rectW = viewW * (if compact then 0.67 else 0.585)
		local innerScale = math.min(rectW / 760, availH / 580)
		local panelW, panelH = 760 * innerScale, 580 * innerScale
		panel.Position = UDim2.new(1, -14, 0, availTop + (availH - panelH) / 2)
		panel.Size = UDim2.fromOffset(panelW, panelH)
		panelInnerScale.Scale = innerScale
		-- Black bar: BACK, squad chips, swap, forge, the hint, privacy, INVITE PLAYERS, JOIN PARTY.
		local bh = P.band
		local btnH = bh - (if compact then 12 else 20)
		local iy = (bh - btnH) / 2
		local backW = if compact then 92 else 150
		place(backBtn, edge, iy, backW, btnH)
		backBtn.TextSize = if compact then 14 else 18
		local card = P.card
		local squadNeed = Squad.SIZE * (card + 4)
		local sx = edge + backW + (if compact then 6 else 12)
		local iconsW = btnH * 2 + (if compact then 5 else 8)
		local rightW = btnH + (if compact then 6 else 12) + (if compact then 118 else 176) * 2 + (if compact then 6 else 12)
		local squadW = math.min(squadNeed, math.max(card * 2, viewW - sx - iconsW - rightW - 120))
		place(squadRow, sx, iy, squadW, btnH)
		squadRow.CanvasSize = UDim2.fromOffset(squadNeed, 0)
		local ix = sx + squadW + (if compact then 4 else 8)
		place(changeBtn, ix, iy, btnH, btnH)
		place(forgeBtn, ix + btnH + (if compact then 4 else 8), iy, btnH, btnH)
		sizeIcon(changeBtn, btnH)
		sizeIcon(forgeBtn, btnH)
		local jw = if compact then 118 else 176
		local jx = viewW - edge - jw
		place(joinBtn, jx, iy, jw, btnH)
		joinBtn.TextSize = if compact then 12 else 16
		local vx = jx - (if compact then 6 else 12) - jw
		place(inviteBtn, vx, iy, jw, btnH)
		inviteBtn.TextSize = if compact then 12 else 16
		local px = vx - (if compact then 6 else 12) - btnH
		place(privacyBtn, px, iy, btnH, btnH)
		sizeIcon(privacyBtn, btnH)
		place(reasonText, ix + iconsW + 12, (bh - 18) / 2, math.max(60, px - 12 - (ix + iconsW + 12)), 18)
		-- The enemy list
		place(foes, P.foes[1], P.foes[2], P.foes[3], P.foes[4])
		local k = if compact then 1 else 1.2
		foesScale.Scale = k
		foesList.Size = UDim2.fromOffset(704, (foes.Size.Y.Offset - 36) / k)
		if builtCompact ~= compact then
			builtCompact = compact
			listSig = ""
			squadKey = ""
			previewFor = ""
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
		m.open = false -- the first draw places the list without animation
		lastPicked = nil
		showFoes(false)
		Ui.showPanel(sheet, { backdrop = backdrop, scene = scene, home = UDim2.fromScale(0.5, 0.5), render = draw })
		-- The lobby stays sharp behind the screen (no panel blur), with the party standing in it.
		Ui.modal(sheet.Name, scene, true, true)
		standees.setVisible(true)
		standees.setCamera(true, compact)
		task.defer(layout)
		m.open = true
		if not Ui.reducedMotion() then
			local rows: { GuiObject } = {}
			for _, r in m.missionRows do
				table.insert(rows, r.frame)
			end
			task.delay(0.15, function()
				Ui.motion.stagger(rows, 0.25)
			end)
		end
	end
	local function closeScreen()
		m.open = false
		standees.setCamera(false)
		standees.setVisible(false)
		held = nil
		table.clear(fresh)
		Ui.hidePanel(sheet)
		invites.close()
	end
	m.openScreen, m.closeScreen = openScreen, closeScreen

	-- ── Actions ────────────────────────────────────────────────────────────
	function actions.leave()
		return invoke("PartyLeave")
	end
	function actions.difficulty(id: string)
		local s = m.state
		if not s or s.state ~= "Forming" then
			return false
		end
		if not isLeader() then
			if id ~= s.difficulty then
				Ui.toast(Strings["clanmap.leaderPicks"], "info")
			end
			return false
		end
		if not s.unlocked[id] then
			local d = Difficulties.get(id)
			local need = d and d.unlock and Difficulties.get(d.unlock)
			Ui.toast(string.format(Strings["clanmap.diffLocked"], need and need.name or "?"), "info")
			return false
		end
		return invoke("PartySetDifficulty", id)
	end
	function actions.privacy()
		if isLeader() then
			local open = m.state.privacy ~= "Open"
			local ok = invoke("PartySetPrivacy", if open then "Open" else "Friends")
			if ok then
				Ui.toast(Strings[if open then "clanmap.open" else "clanmap.friends"], "info")
			end
			return ok
		end
		return false
	end
	-- The leader removes a member (m4-spec 5.1): the first tap on their head asks, the second does it.
	function actions.kick(uid: number)
		if not isLeader() then
			return false
		end
		if m.armed ~= uid then
			m.armed = uid
			for _, mem in m.state.members do
				if mem.userId == uid then
					Ui.toast(string.format(Strings["clanmap.kick"], mem.name), "info")
				end
			end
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
	-- Ninjas and Forge open as sheets over the drifting paper.
	local function sheetOver(name: string): boolean
		local panel = Ui.panels and Ui.panels[name]
		if not panel then
			return false
		end
		sheet.Visible = false
		standees.setCamera(false)
		standees.setVisible(false)
		panel.onClose = function()
			if m.open then
				sheet.Visible = true
				standees.setVisible(true)
				standees.setCamera(true, compact)
			end
		end
		panel.open()
		return true
	end
	function actions.change()
		return sheetOver("ninjas")
	end
	function actions.forge()
		return sheetOver("forge")
	end

	backBtn.Activated:Connect(actions.leave)
	closeBtn.Activated:Connect(actions.leave)
	startBtn.Activated:Connect(actions.start)
	joinBtn.Activated:Connect(actions.start)
	inviteBtn.Activated:Connect(function()
		actions.openInvites()
	end)
	privacyBtn.Activated:Connect(actions.privacy)
	changeBtn.Activated:Connect(actions.change)
	forgeBtn.Activated:Connect(actions.forge)
	infoBtn.Activated:Connect(actions.enemies)
	foesCloseBtn.Activated:Connect(actions.enemies)
	for id, sd in seals do
		sd.button.Activated:Connect(function()
			actions.difficulty(id)
		end)
	end

	Ui.onLayout(layout)
	-- The top bar's safe row settles once Roblox's own buttons are in.
	Ui.layer("Topbar"):GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()

	-- No-op until the peek feature lands with the merge (main's handler calls it).
	local function closePeek() end

	local departToken = 0
	local lastIsland: string? = nil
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
		-- Keep the picked mission in view in the list when the pick changes.
		if m.open and state.island ~= lastIsland and not arrival then
			task.defer(scrollToIsland, state.island)
		end
		lastIsland = state.island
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
	m.band = band
	m.panel = panel
	m.panelInner = panelInner
	m.standees = standees
	m.nodes = m.missionRows -- dev checks read rows by island id
	m.paths = {}
	m.card = invites.card
	m.inviteSheet = invites.sheet
	m.stateOf = stateOf
	m.arrivalLog = function()
		return MapArrival.log
	end
	return m
end

return ClanMap
