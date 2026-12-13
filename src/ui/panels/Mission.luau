-- The Mission screen (ui-system 4.13, m4-spec 4.4, 5): a war table that reads where, how hard,
-- who. It renders from PartyState alone. The leader picks the map and difficulty and starts;
-- members press READY. LEAVE top right. Empty flags open the invite sheet.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local TweenService = game:GetService("TweenService")

local Maps = require(ReplicatedStorage.Shared.Maps)
local Difficulties = require(ReplicatedStorage.Shared.Difficulties)
local Progress = require(ReplicatedStorage.Shared.Progress)
local Units = require(ReplicatedStorage.Shared.Units)
local Omens = require(ReplicatedStorage.Shared.Omens)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Forge = require(ReplicatedStorage.Shared.Forge)
local Config = require(ReplicatedStorage.Shared.Config)
local GateRoster = require(ReplicatedStorage.Shared.GateRoster)
local Items = require(script.Parent.Parent:WaitForChild("kit"):WaitForChild("Items"))
local GatePortrait = require(script.Parent.Parent:WaitForChild("kit"):WaitForChild("GatePortrait"))

local Mission = {}

local SEALS = {
	steel = Color3.fromRGB(120, 128, 150),
	ember = Color3.fromRGB(236, 116, 36),
	crimson = Color3.fromRGB(196, 28, 48),
}

function Mission.build(Ui: any, ProfileView: any, remotes: Instance, scene: string)
	local T = Ui.T.color
	local B = Ui.T.button
	local player = Players.LocalPlayer
	local m = { state = nil :: any, open = false, reason = "" }

	local backdrop = Ui.new("Frame", { Name = "MissionBackdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4, Visible = false, Parent = Ui.screen("Backdrop", scene) })
	local sheet = Ui.new("Frame", { Name = "Mission", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.PANEL, Visible = false, Parent = Ui.layer("Panels", scene) })
	Ui.corner(sheet, 14)
	Ui.panelArt(sheet, "panel_lacquer")
	local banner = Ui.new("Frame", { Name = "Banner", Size = UDim2.new(1, 0, 0, 60), BackgroundColor3 = Color3.fromRGB(70, 40, 120), Parent = sheet })
	Ui.corner(banner, 14)
	Ui.new("Frame", { Name = "BannerFoot", Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 30), BackgroundColor3 = banner.BackgroundColor3, ZIndex = 0, Parent = sheet })
	local header = Ui.header(sheet, "MISSION", Ui.T.header.mission, "Gate")
	local leaveBtn = Ui.button(sheet, "LEAVE", B.steel[1], B.steel[2], { Name = "Leave", AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(130, 56), Position = UDim2.new(1, -8, 0, 2), TextSize = 22, ZIndex = 3 })

	local function column(title: string)
		local c = Ui.new("Frame", { Name = title, BackgroundColor3 = T.PANEL_LO, Parent = sheet })
		Ui.corner(c, 10)
		Ui.text(c, { Name = "Title", Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 6), Text = string.upper(title), Font = Ui.DISPLAY, TextSize = 15, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })
		return c
	end
	local where = column("Where")
	local how = column("How hard")
	local who = column("Who")

	-- WHERE: map cards.
	-- A scroll list: in compact three 56 du cards (44.8 px at scale 0.8) are taller than the column.
	local mapList = Ui.new("ScrollingFrame", {
		Name = "Maps", Position = UDim2.fromOffset(10, 32), Size = UDim2.new(1, -14, 1, -40), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
		ScrollBarThickness = 4, ScrollBarImageColor3 = T.PAPER, Parent = where,
	})
	local mapPad = Ui.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = mapList })
	local mapCards = {}
	for i, map in Maps.list do
		local card = Ui.new("TextButton", { Name = map.id, BackgroundColor3 = T.PANEL_HI, Text = "", AutoButtonColor = true, LayoutOrder = i, Parent = mapList })
		Ui.corner(card, 8)
		local border = Ui.stroke(card, T.PAPER, 3, true)
		Ui.motion.press(card)
		local block = Ui.new("Frame", { Name = "Block", BackgroundColor3 = Color3.fromRGB(46, 92, 64), Parent = card })
		Ui.corner(block, 6)
		local name = Ui.text(card, { Name = "MapName", Text = map.name, Font = Ui.DISPLAY, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left })
		local waves = Ui.text(card, { Name = "Waves", Text = `{map.waves} waves`, TextSize = 13, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true })
		-- Locked (m6-spec 7.1): the Lock mark on the block, the rule in place of the wave count.
		local lock = Ui.mark(block, "Lock", 28, T.PAPER, { Name = "LockMark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = false })
		local need = map.unlock and Maps.row(map.unlock)
		local lockText = if need then string.format(Strings["map.locked"], need.name) else ""
		mapCards[map.id] = { card = card, border = border, block = block, name = name, waves = waves, lock = lock, lockText = lockText, open = true, map = map }
	end

	-- HOW HARD: three seals, oni elements, spoils, best.
	local sealRow = Ui.new("Frame", { Name = "Seals", Position = UDim2.fromOffset(10, 32), BackgroundTransparency = 1, Parent = how })
	local seals = {}
	for i, d in Difficulties.list do
		local b = Ui.new("TextButton", { Name = d.id, BackgroundColor3 = SEALS[d.seal] or T.STEEL, Text = "", AutoButtonColor = true, Parent = sealRow })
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
	local oniRow = Ui.new("Frame", { Name = "Oni", BackgroundTransparency = 1, Parent = how })
	Ui.text(oniRow, { Name = "Label", Size = UDim2.fromOffset(84, 28), Text = "Oni here:", TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left })
	local spoilsRow = Ui.new("Frame", { Name = "Spoils", BackgroundTransparency = 1, Parent = how })
	local spoilsLabel = Ui.text(spoilsRow, { Name = "Label", Size = UDim2.fromOffset(84, 36), Text = "Spoils:", TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left })
	local function spoilTile(top: Color3, bottom: Color3): TextLabel
		local t = Ui.new("Frame", { BackgroundColor3 = Ui.WHITE, Parent = spoilsRow })
		Ui.corner(t, 8)
		Ui.gradient(t, top, bottom, 45)
		return Ui.text(t, { Name = "Value", Size = UDim2.new(1, -32, 1, 0), Position = UDim2.fromOffset(28, 0), Font = Ui.DISPLAY, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left })
	end
	local spoilKoban = spoilTile(Color3.fromRGB(255, 214, 90), Color3.fromRGB(190, 120, 20))
	spoilKoban.Name = "Koban"
	Ui.koban(spoilKoban.Parent, 20, UDim2.fromOffset(5, 8))
	local spoilXp = spoilTile(Color3.fromRGB(120, 200, 255), Color3.fromRGB(30, 80, 190))
	spoilXp.Name = "ClanXp"
	local xpWord = Ui.text(spoilXp.Parent, { Size = UDim2.fromOffset(28, 36), Position = UDim2.fromOffset(2, 0), Text = "XP", Font = Ui.DISPLAY, TextSize = 13 })
	local scroll = Ui.art(spoilXp.Parent, "xp_scroll", { Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(3, 5) })
	if scroll then
		Ui.swap(scroll, function(loaded)
			xpWord.Visible = not loaded
		end)
	end
	-- M6 (m6-spec 9.6): the Iron Sand a full win pays.
	local ironTile = Ui.new("Frame", { Name = "Iron", BackgroundColor3 = Ui.WHITE, Parent = spoilsRow })
	Ui.corner(ironTile, 8)
	Ui.gradient(ironTile, Color3.fromRGB(150, 158, 176), Color3.fromRGB(70, 76, 92), 45)
	Items.material(Ui, ironTile, "iron", 30, nil, { Position = UDim2.fromOffset(3, 3) })
	local spoilIron = Ui.text(ironTile, { Name = "Value", Size = UDim2.new(1, -36, 1, 0), Position = UDim2.fromOffset(34, 0), Font = Ui.DISPLAY, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left })
	local bestText = Ui.text(how, { Name = "Best", TextSize = 13, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })
	-- Omens of this map and difficulty (m6-spec 7.3): round seals with the name and, on regular
	-- screens, the one line.
	local omenList = Ui.new("Frame", { Name = "Omens", BackgroundTransparency = 1, Parent = how })
	local omenLayout = Ui.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = omenList })

	-- The team feed while this screen is up (m7-spec 11: the party column). TeamFeed fills it; its
	-- lines stack up from just above the privacy button and fade over the flags.
	local feedHost = Ui.new("Frame", { Name = "Feed", Position = UDim2.fromOffset(6, 0), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 8, Parent = who })

	-- WHO: four flags, friend bonus, privacy.
	local flagRow = Ui.new("Frame", { Name = "Flags", Position = UDim2.fromOffset(10, 32), BackgroundTransparency = 1, Parent = who })
	local flags = {}
	for i = 1, 4 do
		local f = Ui.new("TextButton", { Name = `Flag{i}`, BackgroundColor3 = T.PANEL_HI, Text = "", AutoButtonColor = false, Parent = flagRow })
		Ui.corner(f, 8)
		Ui.motion.press(f)
		local bar = Ui.new("Frame", { Name = "Bar", Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = T.STEEL, Parent = f })
		Ui.corner(bar, 4)
		local head = Ui.new("ImageLabel", { Name = "Head", BackgroundColor3 = T.INK, Image = "", Parent = f })
		Ui.corner(head, 8)
		local initial = Ui.text(head, { Name = "Initial", Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 24, Text = "" })
		local name = Ui.text(f, { Name = "PlayerName", TextSize = 13, Text = "", TextTruncate = Enum.TextTruncate.AtEnd })
		local status = Ui.text(f, { Name = "Status", Font = Ui.DISPLAY, TextSize = 13, Text = "" })
		local plus = Ui.text(f, { Name = "Plus", Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 40, Text = "+", TextColor3 = T.GREY, Visible = false })
		local cross = Ui.mark(f, "Close", 14, T.PAPER, { Name = "Remove", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 11), Visible = false })
		-- The member's gate rack and posts (gate-system-spec 10.7), read only.
		local rack = Ui.new("Frame", { Name = "Rack", BackgroundTransparency = 1, Visible = false, Parent = f })
		local posts = Ui.text(f, { Name = "Posts", TextSize = 12, TextColor3 = T.MUTE, Text = "", Visible = false })
		flags[i] = { frame = f, bar = bar, head = head, initial = initial, name = name, status = status, plus = plus, cross = cross, rack = rack, posts = posts, rackKey = "", uid = nil }
	end
	local bonusText = Ui.text(who, { Name = "FriendBonus", TextSize = 13, TextColor3 = T.GOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local privacyBtn = Ui.button(who, "OPEN", B.steel[1], B.steel[2], { Name = "Privacy", TextSize = 15 })

	-- Bottom: squad row and START.
	local squadRow = Ui.new("Frame", { Name = "Squad", BackgroundTransparency = 1, Parent = sheet })
	Ui.text(squadRow, { Name = "Label", Size = UDim2.fromOffset(70, 20), Position = UDim2.fromOffset(0, -22), Text = "SQUAD", Font = Ui.DISPLAY, TextSize = 15, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })
	local changeBtn = Ui.button(sheet, "CHANGE", B.steel[1], B.steel[2], { Name = "Change", TextSize = 18 })
	local startBtn = Ui.button(sheet, "START", B.go[1], B.go[2], { Name = "Start", AnchorPoint = Vector2.new(1, 1), TextSize = 30 })
	local reasonText = Ui.text(sheet, { Name = "Reason", AnchorPoint = Vector2.new(1, 1), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right, Text = "" })

	-- War Banner (m7-spec 5.4, FB8): the team's best Field ranks as three seals and the ceiling
	-- line, between CHANGE and START. PartyState carries it; hidden when all three are 0.
	local warBanner = Ui.new("Frame", { Name = "WarBanner", BackgroundTransparency = 1, Visible = false, Parent = sheet })
	local warTitle = Ui.text(warBanner, { Name = "Title", Size = UDim2.fromOffset(100, 34), Font = Ui.DISPLAY, TextSize = 15, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, Text = "WAR BANNER" })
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

	-- Team boosts lit now (m7-spec 10.6, 12): a seal each beside the WHO title, with minutes left.
	local BOOST = { drum = { "DRUM", Color3.fromRGB(150, 40, 40) }, wind = { "WIND", Color3.fromRGB(30, 110, 110) }, bell = { "BELL", Color3.fromRGB(150, 110, 20) } }
	local boostRow = Ui.new("Frame", { Name = "Boosts", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4), Size = UDim2.fromOffset(200, 22), BackgroundTransparency = 1, Parent = who })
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

	-- Enemy list (playtest G6): who the chosen map sends and what beats each of them. The banner
	-- button swaps the columns and the bottom row for it, so it has the whole sheet.
	local foesBtn = Ui.button(sheet, "ENEMIES", B.info[1], B.info[2], { Name = "Enemies", AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(150, 56), Position = UDim2.new(1, -146, 0, 2), TextSize = 20, ZIndex = 3 })
	local foes = Ui.new("Frame", { Name = "Foes", BackgroundColor3 = T.PANEL_LO, Visible = false, Parent = sheet })
	Ui.corner(foes, 10)
	local foesTitle = Ui.text(foes, { Name = "Title", Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 6), Font = Ui.DISPLAY, TextSize = 15, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local foesList = Ui.new("ScrollingFrame", {
		Name = "List", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 30), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
		ScrollBarThickness = 4, ScrollBarImageColor3 = T.PAPER, Parent = foes,
	})
	local foesScale = Ui.new("UIScale", { Parent = foesList })
	local foesOpen = false

	-- Ink slash for the open (T2).
	local slash = Ui.new("Frame", { Name = "Slash", Size = UDim2.new(0, 160, 2, 0), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 20, BackgroundColor3 = T.INK, Visible = false, Parent = Ui.layer("Overlay", scene) })

	-- Invite sheet and invite card.
	local inviteSheet = Ui.new("Frame", { Name = "InviteSheet", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(420, 320), BackgroundColor3 = T.PANEL, Visible = false, ZIndex = 10, Parent = Ui.layer("Overlay", scene) })
	Ui.corner(inviteSheet, 12)
	Ui.stroke(inviteSheet, T.LINE, 2, true)
	Ui.text(inviteSheet, { Size = UDim2.new(1, -80, 0, 40), Position = UDim2.fromOffset(16, 6), Text = "INVITE", Font = Ui.DISPLAY, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 11 })
	local inviteClose = Ui.seal(inviteSheet, { Position = UDim2.new(1, -6, 0, 4), ZIndex = 11 })
	local inviteList = Ui.new("ScrollingFrame", { Name = "List", Position = UDim2.fromOffset(12, 60), Size = UDim2.new(1, -24, 1, -130), BackgroundTransparency = 1, ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 11, Parent = inviteSheet })
	Ui.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = inviteList })
	local friendsBtn = Ui.button(inviteSheet, "INVITE FRIENDS", B.info[1], B.info[2], { Name = "InviteFriends", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(260, 56), Position = UDim2.new(0.5, 0, 1, -10), TextSize = 20, ZIndex = 11 })

	local card = Ui.new("Frame", { Name = "InviteCard", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 80), Size = UDim2.fromOffset(420, 132), BackgroundColor3 = T.INK, Visible = false, ZIndex = 20, Parent = Ui.layer("Overlay", scene) })
	Ui.corner(card, 12)
	Ui.stroke(card, T.GOLD, 2, true)
	local cardText = Ui.text(card, { Name = "Text", Size = UDim2.new(1, -80, 0, 56), Position = UDim2.fromOffset(16, 8), TextSize = 17, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 })
	local joinBtn = Ui.button(card, "JOIN", B.go[1], B.go[2], { Name = "Join", AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(150, 56), Position = UDim2.new(0, 16, 1, -8), TextSize = 22, ZIndex = 21 })
	local cardClose = Ui.seal(card, { Position = UDim2.new(1, -6, 0, 6), ZIndex = 21 })

	-- ── Calls ───────────────────────────────────────────────────────────────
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

	local actions = {}
	function actions.leave()
		return invoke("PartyLeave")
	end
	function actions.map(id: string)
		local mc = mapCards[id]
		if mc and not mc.open then
			Ui.toast(mc.lockText, "info") -- locked for the leader: say why, ask nothing
			return false
		end
		if isLeader() then
			return invoke("PartySetMap", id)
		end
		return false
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
			m.render()
			task.delay(3, function()
				if m.armed == uid then
					m.armed = nil
					if m.state then
						m.render()
					end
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
	function actions.invite(uid: number)
		local ok = invoke("PartyInvite", uid)
		if ok then
			Ui.toast("Invite sent", "info")
		end
		return ok
	end
	function actions.inviteFriends()
		local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
		if not (ok and can) then
			Ui.toast("Invites are not available here", "info")
			return false
		end
		local opts = Instance.new("ExperienceInviteOptions")
		opts.LaunchData = "party:" .. (m.state and m.state.id or "")
		pcall(SocialService.PromptGameInvite, SocialService, player, opts)
		return true
	end
	m.actions = actions

	-- ── Enemy list ──────────────────────────────────────────────────────────
	-- Two columns: oni types on the left (one chip per element they arrive in), bosses on the right.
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
	local function renderFoes(mapId: string, diffName: string)
		local map = Maps.row(mapId) or Maps.list[1]
		foesTitle.Text = `ENEMIES: {string.upper(map.name)}, {string.upper(diffName)}. BRING THE "WEAK" ELEMENT.`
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

	-- Shows the list or the columns. The panel and squad-row buttons hide with them.
	local function showFoes(on: boolean)
		foesOpen = on
		foes.Visible = on
		for _, o in { where, how, who, squadRow, changeBtn, startBtn, reasonText } do
			o.Visible = not on
		end
		warBanner.Visible = warShown and not on
		foesBtn.Text = if on then "BACK" else "ENEMIES"
	end
	function actions.enemies()
		showFoes(not foesOpen)
		return foesOpen
	end

	-- ── Render ──────────────────────────────────────────────────────────────
	-- Three small cells: the gate's picture on a big screen, its element's mark on a phone.
	local function drawRack(f: any, mem: any)
		local list = mem and mem.rack
		local shown = Config.GATES.mode == "placed" and list ~= nil
		local c = Ui.compact()
		f.rack.Visible = shown
		f.posts.Visible = shown and not c
		if not shown then
			return
		end
		f.posts.Text = `posts {mem.posts or 2}`
		local ids = {}
		for i = 1, Config.GATES.rackSlots do
			ids[i] = list[i] and list[i].gateId or ""
		end
		local key = `{table.concat(ids, ",")}:{c}`
		if f.rackKey == key then
			return
		end
		f.rackKey = key
		f.rack:ClearAllChildren()
		local w, h = if c then 16 else 26, if c then 14 else 34
		for i, id in ids do
			local row = id ~= "" and GateRoster.get(id) or nil
			local tone = row and Ui.T.element[row.element]
			local cell = Ui.new("Frame", { Name = `Gate{i}`, Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset((i - 1) * (w + 2), 0), BackgroundColor3 = if tone then tone.dark else T.PANEL_HI, Parent = f.rack })
			Ui.corner(cell, 4)
			Ui.stroke(cell, if tone then tone.bright else T.LINE, 1, true)
			if row and not c then
				GatePortrait.new(cell, row.id)
			elseif row then
				Ui.mark(cell, if tone then row.element else "Gate", 12, if tone then tone.bright else T.PAPER, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
			end
		end
	end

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
		local size = if Ui.compact() then 50 else 64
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

	local function render()
		local s = m.state
		if not s then
			return
		end
		local leader = isLeader()
		-- WHERE
		for id, mc in mapCards do
			mc.border.Transparency = if id == s.map then 0 else 1
			mc.open = s.mapsOpen == nil or s.mapsOpen[id] == true
			mc.card.BackgroundTransparency = if mc.open then 0 else 0.5
			mc.lock.Visible = not mc.open
			mc.waves.Text = if mc.open then `{mc.map.waves} waves` else mc.lockText
			mc.card.AutoButtonColor = mc.open and leader
		end
		for _, ch in omenList:GetChildren() do
			if ch:IsA("Frame") then
				ch:Destroy()
			end
		end
		local compactNow = Ui.compact()
		for i, id in Maps.omens(s.map, s.difficulty) do
			local o = Omens.get(id)
			if o then
				local row = Ui.new("Frame", { Name = o.name, Size = if compactNow then UDim2.fromOffset(110, 28) else UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, LayoutOrder = i, Parent = omenList })
				local seal = Ui.new("Frame", { Size = UDim2.fromOffset(24, 24), BackgroundColor3 = Color3.fromRGB(120, 24, 36), Parent = row })
				Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = seal })
				Ui.mark(seal, o.name, 16, T.PAPER, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, Color3.fromRGB(120, 24, 36))
				Ui.text(row, { Name = "Name", Size = UDim2.new(1, -30, 0, 18), Position = UDim2.fromOffset(30, 3), Text = string.upper(o.name), Font = Ui.DISPLAY, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
				if not compactNow then
					Ui.text(row, { Name = "Line", Size = UDim2.new(1, -30, 0, 16), Position = UDim2.fromOffset(30, 20), Text = o.line, TextSize = 13, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })
				end
			end
		end
		-- HOW HARD
		local diff = Difficulties.get(s.difficulty) or Difficulties.byId.normal
		renderFoes(s.map, diff.name)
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
		for _, c in oniRow:GetChildren() do
			if c.Name == "ElementDisc" then
				c:Destroy()
			end
		end
		for i, e in Maps.elements(s.map) do
			Ui.elementDisc(oniRow, e, 28, { Position = UDim2.fromOffset(86 + (i - 1) * 32, 0) })
		end
		local data = ProfileView.data
		local maps = data and data.progress.maps
		local row = maps and maps[s.map] and maps[s.map][diff.id]
		local wonBefore = row and (row.wins or 0) > 0
		local mrow = Maps.get(s.map) or Maps.list[1]
		local r = Progress.reward(mrow.waves, true, diff.reward, 0, mrow.factor)
		local first = if wonBefore then 0 else Progress.firstClear(diff.reward, mrow.factor)
		Ui.motion.count(spoilKoban, r.koban + first)
		Ui.motion.count(spoilXp, r.clanXp)
		Ui.motion.count(spoilIron, Forge.drops(mrow.waves, true, diff.reward, mrow.factor, mrow.material, diff.horns, {}).iron or 0)
		bestText.Text = if row and (row.bestWave or 0) > 0 then `Best: wave {row.bestWave}` else "Best: not played yet"
		-- WHO
		local friends = 0
		for i, f in flags do
			local mem = s.members[i]
			f.uid = mem and mem.userId
			f.plus.Visible = mem == nil
			f.head.Visible = mem ~= nil
			f.name.Visible = mem ~= nil
			f.status.Visible = mem ~= nil
			f.removable = leader and s.state == "Forming" and mem ~= nil and mem.userId ~= player.UserId
			f.cross.Visible = f.removable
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
		local wb = s.banner
		warShown = false
		if wb then
			for _, cell in warCells do
				local n = wb[cell.id] or 0
				cell.value.Text = tostring(n)
				warShown = warShown or n > 0
			end
			warLine.Text = if wb.ceiling then `Ceiling {wb.ceiling} on {diff.name}` else `No ceiling on {diff.name}`
		end
		warBanner.Visible = warShown and not foesOpen
		boostSeals(s.boosts or {})
		squadCards()
	end
	m.render = render
	-- Studio checks (DevMission foes): draw any map's enemy list; `render` puts the party's back.
	m.foesList = foesList
	function m.renderFoes(mapId: string)
		renderFoes(mapId, "Normal")
	end

	-- ── Layout ──────────────────────────────────────────────────────────────
	local function layout()
		local c = Ui.compact()
		-- Compact: as tall as the panel layer allows (R8 at a real 666 x 373 viewport found the
		-- 350 du sheet 8 px above the safe area), at most 350.
		local root = sheet.Parent :: GuiObject
		local roomDu = if root and root.AbsoluteSize.Y > 1 then root.AbsoluteSize.Y / Ui.scale() else 350
		local sheetH = if c then math.clamp(math.floor(roomDu) - 4, 300, 350) else 620
		sheet.Size = if c then UDim2.fromOffset(730, sheetH) else UDim2.fromOffset(1160, 620)
		Ui.headerFit(header, if c then 166 else 250, c) -- compact omens start at 170
		local top, colH = if c then 58 else 66, if c then sheetH - 138 else 400
		local cw = if c then { 200, 250, 254 } else { 300, 420, 400 }
		local gap = if c then 8 else 16
		local x = if c then 8 else 12
		for i, col in { where, how, who } do
			col.Size, col.Position = UDim2.fromOffset(cw[i], colH), UDim2.fromOffset(x, top)
			x += cw[i] + gap
		end
		-- The enemy list takes the columns and the bottom row. 704 du of rows, larger on big screens.
		local margin, k = if c then 8 else 12, if c then 1 else 1.4
		foes.Position, foes.Size = UDim2.fromOffset(margin, top), UDim2.new(1, -2 * margin, 0, sheetH - top - 8)
		foesScale.Scale = k
		foesList.Size = UDim2.fromOffset(704, (sheetH - top - 8 - 36) / k)
		mapPad.Padding = UDim.new(0, if c then 6 else 8)
		for _, mc in mapCards do
			if c then
				local chH = 56 -- 44.8 px at compact scale 0.8; the list scrolls when they do not all fit
				mc.card.Size = UDim2.fromOffset(176, chH)
				mc.block.Size, mc.block.Position = UDim2.fromOffset(chH - 10, chH - 10), UDim2.fromOffset(5, 5)
				mc.name.Size, mc.name.Position, mc.name.TextSize = UDim2.fromOffset(176 - chH - 4, 18), UDim2.fromOffset(chH + 2, 4), 14
				mc.waves.Size, mc.waves.Position = UDim2.fromOffset(176 - chH - 4, chH - 24), UDim2.fromOffset(chH + 2, 22)
			else
				mc.card.Size = UDim2.fromOffset(276, 96)
				mc.block.Size, mc.block.Position = UDim2.fromOffset(96, 80), UDim2.fromOffset(8, 8)
				mc.name.Size, mc.name.Position, mc.name.TextSize = UDim2.fromOffset(160, 28), UDim2.fromOffset(112, 16), 20
				mc.waves.Size, mc.waves.Position = UDim2.fromOffset(160, 36), UDim2.fromOffset(112, 48) -- two lines: the lock rule wraps
			end
		end
		-- Compact seals 70 wide so NIGHTFALL fits at 13 du (R8 found it clipped at 64).
		local sw, sgap = if c then 70 else 96, if c then 6 else 12
		local s = if c then 64 else 96
		sealRow.Size = UDim2.fromOffset(3 * sw + 2 * sgap, s)
		for _, sd in seals do
			sd.button.Size, sd.button.Position = UDim2.fromOffset(sw, s), UDim2.fromOffset((sd.order - 1) * (sw + sgap), 0)
			sd.label.TextSize = if c then 13 else 15
		end
		oniRow.Position, oniRow.Size = UDim2.fromOffset(10, 32 + s + 12), UDim2.fromOffset(cw[2] - 20, 28)
		spoilsRow.Position, spoilsRow.Size = UDim2.fromOffset(10, 32 + s + 46), UDim2.fromOffset(cw[2] - 20, 36)
		bestText.Position, bestText.Size = UDim2.fromOffset(10, 32 + s + 88), UDim2.fromOffset(cw[2] - 20, 18)
		-- Omens under the spoils; in compact they take the Best line's place.
		-- Compact: the omens sit in the banner as seals with names (the column has no room); the
		-- one-line rule shows on regular screens and on the match HUD's seal tap.
		bestText.Visible = not c or colH >= 32 + s + 88 + 18
		omenList.Parent = if c then banner else how
		omenLayout.FillDirection = if c then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
		omenList.Position = if c then UDim2.fromOffset(170, 16) else UDim2.fromOffset(10, 32 + s + 112)
		omenList.Size = if c then UDim2.fromOffset(240, 28) else UDim2.fromOffset(cw[2] - 20, 80)
		-- Three tiles share the row after the label: the column sets their width.
		-- Compact has no room for the word as well as three tiles.
		spoilsLabel.Visible = not c
		local x0 = if c then 0 else 84
		local tw = math.min(if c then 74 else 110, math.floor((cw[2] - 20 - x0 - 12) / 3))
		spoilKoban.Parent.Size, spoilKoban.Parent.Position = UDim2.fromOffset(tw, 36), UDim2.fromOffset(x0, 0)
		spoilXp.Parent.Size, spoilXp.Parent.Position = UDim2.fromOffset(tw, 36), UDim2.fromOffset(x0 + tw + 6, 0)
		ironTile.Size, ironTile.Position = UDim2.fromOffset(tw, 36), UDim2.fromOffset(x0 + 2 * (tw + 6), 0)
		local fw, fh = if c then 56 else 84, if c then 96 else 200 -- an empty flag is a button (M8)
		local fg = if c then 6 else 10
		flagRow.Size = UDim2.fromOffset(4 * fw + 3 * fg, fh)
		for i, f in flags do
			f.frame.Size, f.frame.Position = UDim2.fromOffset(fw, fh), UDim2.fromOffset((i - 1) * (fw + fg), 0)
			local placed = Config.GATES.mode == "placed"
			local hs = if c then (if placed then 28 else 36) else 64
			local step = if c and placed then 16 else 20
			f.head.Size, f.head.Position = UDim2.fromOffset(hs, hs), UDim2.new(0.5, -hs / 2, 0, 14)
			f.name.Size, f.name.Position = UDim2.new(1, -4, 0, 16), UDim2.new(0, 2, 0, 14 + hs + 4)
			f.status.Size, f.status.Position = UDim2.new(1, -4, 0, 16), UDim2.new(0, 2, 0, 14 + hs + 4 + step)
			local rw = if c then 52 else 82
			f.rack.Size, f.rack.Position = UDim2.fromOffset(rw, if c then 14 else 34), UDim2.new(0.5, -rw // 2, 0, if c then 78 else 128)
			f.posts.Size, f.posts.Position = UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 0, 166)
		end
		bonusText.Position, bonusText.Size = UDim2.fromOffset(10, 32 + fh + 6), UDim2.fromOffset(cw[3] - 20, 16)
		feedHost.Size = UDim2.fromOffset(cw[3] - 12, colH - 66)
		privacyBtn.Size, privacyBtn.Position = UDim2.fromOffset(if c then 150 else 170, 56), UDim2.fromOffset(10, colH - 62)
		local card = if c then 50 else 64
		local by = top + colH + (if c then 14 else 44)
		local left = if c then 8 else 12
		squadRow.Position, squadRow.Size = UDim2.fromOffset(left, by), UDim2.fromOffset(5 * (card + 6), card)
		local ch = 56 -- 44 px at the smallest compact scale, 0.8 (review M8)
		changeBtn.Size, changeBtn.Position = UDim2.fromOffset(if c then 100 else 120, ch), UDim2.fromOffset(left + 5 * (card + 6) + 8, by + (card - ch) / 2)
		-- The War Banner sits between CHANGE and START.
		local wx = left + 5 * (card + 6) + 8 + (if c then 100 else 120) + (if c then 8 else 16)
		warBanner.Position, warBanner.Size = UDim2.fromOffset(wx, by + (card - 56) / 2), UDim2.fromOffset(if c then 158 else 330, 56)
		warTitle.Visible = not c
		local x1, cellW = if c then 0 else 108, if c then 50 else 64
		for i, cell in warCells do
			cell.frame.Position, cell.frame.Size = UDim2.fromOffset(x1 + (i - 1) * (cellW + 4), 0), UDim2.fromOffset(cellW, 34)
		end
		warLine.Position, warLine.Size = UDim2.fromOffset(0, 38), UDim2.fromOffset(if c then 158 else 330, 18)
		startBtn.Size, startBtn.Position = UDim2.fromOffset(if c then 150 else 240, if c then 56 else 72), UDim2.new(1, if c then -10 else -16, 1, if c then -10 else -16)
		reasonText.Size, reasonText.Position = UDim2.fromOffset(300, 18), UDim2.new(1, if c then -10 else -16, 1, if c then -70 else -94)
		if m.state then
			render()
		end
	end
	Ui.onLayout(layout)
	layout()

	-- ── Open, close, invites ────────────────────────────────────────────────
	local function openScreen()
		if m.open then
			return
		end
		m.open = true
		showFoes(false)
		-- The blur and the lobby HUD stepping aside come with `scene` (Ui.modal).
		Ui.showPanel(sheet, { backdrop = backdrop, scene = scene, home = UDim2.fromScale(0.5, 0.5), render = render })
		local tiles: { GuiObject } = {}
		for _, mc in mapCards do
			table.insert(tiles, mc.card)
		end
		Ui.arrive(tiles, true)
		local joined: { GuiObject } = {}
		for i, f in flags do
			f.frame.LayoutOrder = i
			table.insert(joined, f.frame)
		end
		Ui.arrive(joined)
		if Ui.reducedMotion() then
			return
		end
		-- Ink slash across the lobby (0.3 s).
		slash.Visible = true
		slash.Position = UDim2.fromScale(-0.2, 0.5)
		TweenService:Create(slash, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Position = UDim2.fromScale(1.2, 0.5) }):Play()
		task.delay(0.3, function()
			slash.Visible = false
		end)
	end
	local function closeScreen()
		m.open = false
		Ui.hidePanel(sheet)
		Ui.hidePanel(inviteSheet)
	end
	m.openScreen, m.closeScreen = openScreen, closeScreen

	local departToken = 0
	remotes:WaitForChild("PartyState").OnClientEvent:Connect(function(state)
		m.state = state
		departToken += 1
		if state == nil then
			closeScreen()
			return
		end
		render()
		if not (state.reformed and not m.open) then
			openScreen()
		end
		if state.state == "Departing" and state.departIn then
			local token = departToken
			local ends = os.clock() + state.departIn
			task.spawn(function()
				while token == departToken and m.state == state do
					state.departLeft = math.max(0, ends - os.clock())
					render()
					task.wait(0.25)
				end
			end)
		end
	end)
	ProfileView.changed:Connect(function()
		if m.open then
			render()
		end
	end)

	local function fillInvites()
		for _, c in inviteList:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local n = 0
		for _, p in Players:GetPlayers() do
			if p ~= player and p:GetAttribute("Scene") == "Lobby" and p:GetAttribute("PartyId") == nil then
				n += 1
				local row = Ui.new("Frame", { Name = p.Name, Size = UDim2.new(1, -6, 0, 64), BackgroundColor3 = T.INK, LayoutOrder = n, ZIndex = 11, Parent = inviteList })
				Ui.corner(row, 8)
				Ui.text(row, { Size = UDim2.new(1, -150, 1, 0), Position = UDim2.fromOffset(12, 0), Text = p.DisplayName, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 })
				local b = Ui.button(row, "INVITE", B.go[1], B.go[2], { AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(120, 56), Position = UDim2.new(1, -4, 0.5, 0), TextSize = 18, ZIndex = 12 })
				b.Activated:Connect(function()
					actions.invite(p.UserId)
				end)
			end
		end
		if n == 0 then
			Ui.text(inviteList, { Name = "Empty", Size = UDim2.new(1, 0, 0, 40), Text = "Nobody free in this lobby", TextSize = 15, TextColor3 = T.GREY, ZIndex = 12 })
		end
	end
	function actions.openInvites()
		Ui.showPanel(inviteSheet, { home = UDim2.fromScale(0.5, 0.5), render = fillInvites })
		return true
	end
	inviteClose.Activated:Connect(function()
		Ui.hidePanel(inviteSheet)
	end)
	friendsBtn.Activated:Connect(actions.inviteFriends)

	local cardParty: string? = nil
	local cardToken = 0
	remotes:WaitForChild("PartyInvited").OnClientEvent:Connect(function(partyId, fromName, mapName, diffName, _expires)
		cardParty = partyId
		cardText.Text = `{fromName} invites you. {mapName}, {diffName}`
		Ui.showPanel(card, { home = UDim2.new(0.5, 0, 0, 80) })
		cardToken += 1
		local token = cardToken
		task.delay(15, function()
			if token == cardToken then
				Ui.hidePanel(card)
			end
		end)
	end)
	function actions.answer(accept: boolean)
		Ui.hidePanel(card)
		cardToken += 1
		if cardParty then
			local id = cardParty
			cardParty = nil
			return invoke("PartyAnswer", id, accept)
		end
		return false
	end
	joinBtn.Activated:Connect(function()
		actions.answer(true)
	end)
	cardClose.Activated:Connect(function()
		actions.answer(false)
	end)

	-- ── Buttons ─────────────────────────────────────────────────────────────
	leaveBtn.Activated:Connect(actions.leave)
	startBtn.Activated:Connect(actions.start)
	privacyBtn.Activated:Connect(actions.privacy)
	for id, mc in mapCards do
		mc.card.Activated:Connect(function()
			actions.map(id)
		end)
	end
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
	changeBtn.Activated:Connect(actions.change)
	foesBtn.Activated:Connect(actions.enemies)
	m.sheet = sheet
	m.card = card
	m.inviteSheet = inviteSheet
	return m
end

return Mission
