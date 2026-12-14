-- Lobby HUD (ui-system 4.5, m4-spec 4.5): clan plate, koban pill, DEPLOY, the gate zone prompt
-- and the belt. All on Lobby scene layers, so it hides in the match. The system button is the
-- core one from M3.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Core = script.Parent.Parent.Core
local Ui = require(Core.Ui)
local ProfileView = require(Core.ProfileView)
local Scene = require(Core.Scene)
local UIFolder = script.Parent.Parent.Parent:WaitForChild("UI")
local Belt = require(UIFolder:WaitForChild("Belt"))
local Ninjas = require(UIFolder:WaitForChild("panels"):WaitForChild("Ninjas"))
local RecruitPanel = require(UIFolder:WaitForChild("panels"):WaitForChild("Recruit"))
local OddsSheet = require(UIFolder:WaitForChild("panels"):WaitForChild("OddsSheet"))
local GatesRoster = require(UIFolder:WaitForChild("panels"):WaitForChild("GatesRoster"))
local GateCallTab = require(UIFolder:WaitForChild("panels"):WaitForChild("GateCallTab"))
local RecruitReveal = require(UIFolder:WaitForChild("panels"):WaitForChild("RecruitReveal"))
local ForgePanel = require(UIFolder:WaitForChild("panels"):WaitForChild("Forge")) -- M6
local Shell = require(UIFolder:WaitForChild("kit"):WaitForChild("Shell")) -- M7: the server's clock
local OrdersPanel = require(UIFolder:WaitForChild("panels"):WaitForChild("Orders")) -- M7
local ClanPanel = require(UIFolder:WaitForChild("panels"):WaitForChild("Clan")) -- M7
local MarketPanel = require(UIFolder:WaitForChild("panels"):WaitForChild("Market")) -- M7
local Gear = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gear"))
local Strings = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Strings"))
local Forge = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Forge"))
local LobbyData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyData"))
local Strings = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Strings"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local T = Ui.T.color
local Motion = Ui.motion
local SCENE = "Lobby"
local hud = Ui.layer("Hud", SCENE)
-- DEPLOY, the zone prompt and the belt: they step aside while a panel covers the lobby.
local bottomHud = Ui.new("Frame", { Name = "BottomHud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = hud })
Ui.onState(function(key: string, value: any)
	if key ~= "modal" then
		return
	end
	if value then
		Motion.close(bottomHud, nil, nil, true)
	else
		Motion.open(bottomHud, "rise", 1)
	end
end)

local function fmt(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- ── Clan plate ───────────────────────────────────────────────────────────────
local plate = Ui.new("TextButton", { Name = "ClanPlate", AnchorPoint = Vector2.new(0, 0), BackgroundColor3 = T.INK, BackgroundTransparency = 0.2, Text = "", AutoButtonColor = false, Parent = hud })
Ui.corner(plate, 12)
local crest = Ui.new("Frame", { Name = "Crest", BackgroundColor3 = T.SEAL, Rotation = 5, Parent = plate })
Ui.corner(crest, 10)
Ui.stroke(crest, T.PAPER, 2, true)
local crestText = Ui.text(crest, { Name = "Level", Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 20, TextColor3 = T.PAPER, Text = "1" })
local nameText = Ui.text(plate, { Name = "PlayerName", Font = Enum.Font.FredokaOne, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Text = player.DisplayName })
local xpTrack = Ui.new("Frame", { Name = "XpBar", BackgroundColor3 = Color3.fromRGB(44, 44, 52), Parent = plate })
Ui.corner(xpTrack, 4)
local xpFill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(110, 190, 255), Parent = xpTrack })
Ui.corner(xpFill, 4)
local xpText = Ui.text(plate, { Name = "Xp", TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
local tip = Ui.text(hud, { Name = "ClanTip", Size = UDim2.fromOffset(240, 30), BackgroundTransparency = 0.15, BackgroundColor3 = T.INK, TextSize = 15, Visible = false, Text = "" })
Ui.corner(tip, 8)

local function refreshClan()
	local lvl = player:GetAttribute("ClanLevel") or 1
	local xp = player:GetAttribute("ClanXp") or 0
	local need = player:GetAttribute("ClanXpNeed") or 150
	crestText.Text = tostring(lvl)
	Ui.oathRings(crest, player:GetAttribute("Oaths") or 0, 10)
	Motion.to(xpFill, "settle", { Size = UDim2.fromScale(math.clamp(xp / math.max(1, need), 0, 1), 1) })
	local oaths = (ProfileView.data and ProfileView.data.clan and ProfileView.data.clan.prestige) or 0
	xpText.Text = `{fmt(xp)} / {fmt(need)}{if oaths > 0 and not Ui.compact() then `  Oaths {oaths}` else ""}` -- compact has no room
	tip.Text = `Clan Level {lvl}. {fmt(xp)} / {fmt(need)} XP`
end
for _, a in { "ClanLevel", "ClanXp", "ClanXpNeed", "Oaths" } do
	player:GetAttributeChangedSignal(a):Connect(refreshClan)
end
ProfileView.changed:Connect(refreshClan) -- Oaths
Ui.onLayout(refreshClan)
refreshClan()

-- M7: the equipped title sits beside the name. A worn crest draws its shape on the plate's seal,
-- in its colour on ink as on the overhead plate, with the level under it.
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local crestEdge = crest:FindFirstChildOfClass("UIStroke")
nameText.RichText = true
nameText.TextTruncate = Enum.TextTruncate.AtEnd
local crestGlyph: Frame? = nil
local function refreshLook()
	local title = Cosmetics.byId[player:GetAttribute("LookTitle") or ""]
	local worn = Cosmetics.byId[player:GetAttribute("LookCrest") or ""]
	local name = player.DisplayName:gsub("&", "&amp;"):gsub("<", "&lt;")
	nameText.Text = if title then `{name} <font size="12" color="#FFC430">{title.name}</font>` else name
	if crestEdge then
		crestEdge.Color = if worn and worn.color then worn.color else T.PAPER
	end
	if crestGlyph then
		crestGlyph:Destroy()
		crestGlyph = nil
	end
	local shape = worn and worn.shape
	crest.BackgroundColor3 = if shape then T.INK else T.SEAL
	crestText.Size = if shape then UDim2.new(1, 0, 0, 16) else UDim2.fromScale(1, 1)
	crestText.Position = if shape then UDim2.new(0, 0, 1, -17) else UDim2.new()
	crestText.TextSize = if shape then 15 else 20
	if shape then
		crestGlyph = Ui.mark(crest, "Crest_" .. shape, 28, worn.color, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3) }, T.INK)
	end
end
player:GetAttributeChangedSignal("LookTitle"):Connect(refreshLook)
player:GetAttributeChangedSignal("LookCrest"):Connect(refreshLook)
refreshLook()
do -- the Clan Patron seal on the plate (m7-spec 10.3)
	local patron = Ui.hanko(crest, 18, "Star")
	patron.Name, patron.AnchorPoint, patron.Position = "Patron", Vector2.new(0.5, 0.5), UDim2.fromScale(0.9, 0.9)
	local function show()
		patron.Visible = player:GetAttribute("Patron") == true
	end
	player:GetAttributeChangedSignal("Patron"):Connect(show)
	show()
end

local tipToken = 0
local function showTip()
	tipToken += 1
	local token = tipToken
	Motion.open(tip, "rise")
	task.delay(3, function()
		if token == tipToken then
			Motion.close(tip)
		end
	end)
end

-- ── Koban pill ───────────────────────────────────────────────────────────────
local pill = Ui.new("Frame", { Name = "KobanPill", Size = UDim2.fromOffset(150, 44), BackgroundTransparency = 1, Parent = hud })
local band = Ui.new("Frame", { Name = "Band", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.INK, BackgroundTransparency = 0.15, Parent = pill })
Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.65, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = band })
for _, side in { 0, 1 } do
	local line = Ui.new("Frame", { Name = "Edge", AnchorPoint = Vector2.new(0, side), Position = UDim2.fromScale(0, side), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = T.BRASS, Parent = pill })
	Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }), Parent = line })
end
local kobanCoin = Ui.koban(pill, 28, UDim2.fromOffset(8, 8))
local kobanText = Ui.text(pill, { Name = "Amount", Size = UDim2.new(1, -48, 1, 0), Position = UDim2.fromOffset(42, 0), Font = Ui.DISPLAY, TextSize = 20, TextColor3 = T.GOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = "0" })
local function refreshKoban()
	Motion.count(kobanText, player:GetAttribute("Koban") or 0, fmt, kobanCoin)
end
player:GetAttributeChangedSignal("Koban"):Connect(refreshKoban)
refreshKoban()

-- ── DEPLOY ───────────────────────────────────────────────────────────────────
local B = Ui.T.button
local deploy = Ui.button(bottomHud, "DEPLOY", B.go[1], B.go[2], { Name = "Deploy", AnchorPoint = Vector2.new(1, 1), TextSize = 28 })
Ui.shine(deploy)
local deployMark = Ui.mark(deploy, "Gate", 28, T.WHITE, { Position = UDim2.new(0, 12, 0.5, -14) })
local inParty = false
local busy = false
local function onDeploy()
	local mission = Ui.panels and Ui.panels.mission
	if mission and mission.state and not mission.open then
		mission.openScreen() -- already in a party: DEPLOY shows its map (CM-5)
		return
	end
	if busy or inParty then
		return
	end
	busy = true
	local ok, text = remotes:WaitForChild("PartyCreate"):InvokeServer()
	busy = false
	if not ok then
		Ui.toast(text or "Can't deploy", "error")
	end
end
deploy.Activated:Connect(onDeploy)

-- ── Return to mission (QL-1) ───────────────────────────────────────────────
-- Shown while the server's RejoinUntil is ahead: this player dropped from a mission that is
-- still running. The server checks again when it is pressed.
local rejoin = Ui.button(bottomHud, "", B.go[1], B.go[2], { Name = "Rejoin", AnchorPoint = Vector2.new(0.5, 1), TextSize = 20, Visible = false })
local returning = false
local function refreshRejoin()
	local deadline = player:GetAttribute("RejoinUntil")
	local left = if deadline then deadline - workspace:GetServerTimeNow() else 0
	rejoin.Visible = left > 0
	if left > 0 then
		rejoin.Text = if returning then Strings["rejoin.going"] else string.format(Strings["rejoin.button"], Shell.left(left))
	end
end
local function onRejoin()
	if returning then
		return
	end
	returning = true
	refreshRejoin()
	task.spawn(function()
		local sent, ok, text = pcall(function()
			return remotes:WaitForChild("RejoinMission"):InvokeServer()
		end)
		returning = false
		refreshRejoin()
		if not (sent and ok) then
			Ui.toast(sent and text or Strings["rejoin.gone"], "error")
		end
	end)
end
rejoin.Activated:Connect(onRejoin)
player:GetAttributeChangedSignal("RejoinUntil"):Connect(refreshRejoin)
task.spawn(function()
	while true do
		refreshRejoin()
		task.wait(0.5)
	end
end)

-- ── Zone prompt ─────────────────────────────────────────────────────────────
local zone = Ui.new("Frame", { Name = "ZonePrompt", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(230, 44), BackgroundColor3 = T.INK, BackgroundTransparency = 0.15, Visible = false, Parent = bottomHud })
Ui.corner(zone, 22)
Ui.stroke(zone, T.PAPER, 2, true)
local zoneText = Ui.text(zone, { Size = UDim2.new(1, -52, 1, 0), Position = UDim2.fromOffset(46, 0), Font = Ui.DISPLAY, TextSize = 15, Text = "MISSION GATE", TextXAlignment = Enum.TextXAlignment.Left })
-- Enso ring 28: 16 dabs that light up as the 0.6 s dwell fills.
local enso = Ui.new("Frame", { Name = "Enso", Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(10, 8), BackgroundTransparency = 1, Parent = zone })
local dabs = {}
for i = 1, 16 do
	local a = (i - 1) / 16 * 2 * math.pi - math.pi / 2
	local d = Ui.new("Frame", { Size = UDim2.fromOffset(5, 5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.cos(a) * 11, 0.5, math.sin(a) * 11), BackgroundColor3 = T.GREY, Parent = enso })
	Ui.corner(d, 3)
	dabs[i] = d
end
local DWELL = 0.6
local zoneSince = 0
local zoneBase: UDim2 = UDim2.new()
local function onZone()
	local id = player:GetAttribute("Zone")
	if id ~= nil then
		local g = LobbyData.gate(id)
		zoneText.Text = if g and g.endless then Strings["endless.gate"] else "MISSION GATE"
	end
	if id ~= nil and not inParty then
		Motion.open(zone, "rise")
	elseif zone.Visible then
		Motion.close(zone)
	end
	zoneSince = os.clock()
end
player:GetAttributeChangedSignal("Zone"):Connect(onZone)
player:GetAttributeChangedSignal("ZoneRefused"):Connect(function()
	-- Shake (Reduce Motion: a red flash only).
	Motion.open(zone, "rise")
	if Ui.reducedMotion() then
		zone.BackgroundColor3 = T.SEAL
		task.delay(0.3, function()
			zone.BackgroundColor3 = T.INK
		end)
		return
	end
	task.spawn(function()
		for i = 1, 6 do
			zone.Position = zoneBase + UDim2.fromOffset(if i % 2 == 0 then -6 else 6, 0)
			task.wait(0.04)
		end
		zone.Position = zoneBase
	end)
end)
RunService.Heartbeat:Connect(function()
	if not zone.Visible then
		return
	end
	local k = if player:GetAttribute("Zone") then math.clamp((os.clock() - zoneSince) / DWELL, 0, 1) else 1
	local lit = math.floor(k * 16 + 0.5)
	for i, d in dabs do
		d.BackgroundColor3 = if i <= lit then T.PAPER else T.GREY
	end
end)

-- ── Belt ─────────────────────────────────────────────────────────────────────
local ninjas = Ninjas.build(Ui, ProfileView, SCENE)
Ui.panels = Ui.panels or {}
Ui.panels.ninjas = ninjas -- the Mission screen's CHANGE opens it too
local recruit = RecruitPanel.build(Ui, ProfileView, SCENE, OddsSheet, RecruitReveal)
Ui.panels.recruit = recruit -- the Ninjas panel's RECRUIT opens it
-- The GATES side of NINJAS and RECRUIT.
Ui.gateSide = Ui.gateSide or {}
local gatesRoster, gateCalls
gatesRoster = GatesRoster.build(Ui, ProfileView, SCENE, {
	ninjas = function(back)
		ninjas.open()
		ninjas.onClose = back
	end,
	calls = function()
		gateCalls.open()
	end,
})
gateCalls = GateCallTab.build(Ui, ProfileView, SCENE, OddsSheet, RecruitReveal, {
	ninjas = function()
		recruit.open()
	end,
	gates = function(gateId)
		gatesRoster.open()
		if gateId then
			gatesRoster.tapCard(gateId)
		end
	end,
})
Ui.panels.gates = gatesRoster
Ui.panels.gateCalls = gateCalls
local forge = ForgePanel.build(Ui, ProfileView, SCENE)
Ui.panels.forge = forge -- the Ninjas detail's gear slots open it
local clan = ClanPanel.build(Ui, ProfileView, SCENE)
Ui.panels.clan = clan
local clanSeen = false -- the CLAN badge shows until the panel is opened once a session
local refreshBadges: () -> ()
local function openClan(tab: string?)
	clanSeen = true
	clan.open(tab)
	refreshBadges()
end
local orders = OrdersPanel.build(Ui, ProfileView, SCENE, function(screen: string)
	if screen == "recruit" then
		recruit.open()
	elseif screen == "forge" then
		forge.open()
	elseif screen == "ninjas" then
		ninjas.open()
	else
		openClan("TRAINING")
	end
end)
Ui.panels.orders = orders
local market = MarketPanel.build(Ui, ProfileView, SCENE, recruit.odds)
Ui.panels.market = market
plate.Activated:Connect(function()
	Ui.audio.play("click")
	openClan("HALL")
end)
-- A scroller only so that tiles can never leave the screen; it holds still while they all fit.
local belt = Ui.new("ScrollingFrame", { Name = "Belt", AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), Parent = bottomHud })
Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 3), Parent = belt })
local tiles = {}
local actions = {
	ninjas = function()
		if Ui.gateSide.ninjas then
			gatesRoster.open()
		else
			ninjas.open()
		end
	end,
	recruit = function()
		if Ui.gateSide.recruit then
			gateCalls.open()
		else
			recruit.open()
		end
	end,
	forge = forge.open, market = market.open,
	orders = function()
		orders.open()
	end,
	clan = function()
		openClan()
	end,
}
for i, t in Belt.enabled() do
	local tile = Ui.new("TextButton", { Name = t.label, BackgroundColor3 = T.PANEL, BackgroundTransparency = 0.1, Text = "", AutoButtonColor = true, LayoutOrder = i, Parent = belt })
	Ui.corner(tile, 12)
	local edge = Ui.stroke(tile, T.LINE, 2, true)
	Motion.press(tile)
	-- UI6: a tag frame in the tile's own colour over a faint hemp leaf.
	local rim = Ui.new("Frame", { Name = "Rim", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundTransparency = 1, ZIndex = 0, Parent = tile })
	Ui.corner(rim, 9)
	Ui.stroke(rim, t.color, 1.5, true).Transparency = 0.3
	Ui.pattern(tile, "asanoha", t.color, 0.8)
	local frame = Ui.art(tile, "tile_common", { ImageColor3 = t.color:Lerp(Color3.new(1, 1, 1), 0.3), ZIndex = -1 })
	if frame then
		Ui.swap(frame, function(loaded)
			tile.BackgroundTransparency = if loaded then 1 else 0.1
			edge.Enabled, rim.Visible = not loaded, not loaded
		end)
	end
	local seal = Ui.new("Frame", { Name = "Seal", AnchorPoint = Vector2.new(0.5, 0), Rotation = 5, BackgroundColor3 = t.color, Parent = tile })
	Ui.corner(seal, 10)
	local mark = Ui.mark(seal, t.mark, 24, T.WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, t.color)
	Ui.sealArt(seal, `belt_{t.id}`)
	local label = Ui.text(tile, { Name = "Label", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -4, 0, 16), Font = Ui.DISPLAY, TextSize = 15, TextScaled = true, Text = t.label })
	Ui.new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 9, Parent = label })
	tile.Activated:Connect(function()
		local fn = actions[t.id]
		if fn then
			fn()
		end
	end)
	-- Badge (m5-spec 6.7): a SEAL pip while the first call is unused and koban covers it.
	local badge = Ui.new("Frame", { Name = "Badge", Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), BackgroundColor3 = T.SEAL, Visible = false, ZIndex = 3, Parent = tile })
	Ui.corner(badge, 7)
	Ui.stroke(badge, T.PAPER, 2, true)
	table.insert(tiles, { tile = tile, seal = seal, label = label, mark = mark, badge = badge, id = t.id, group = t.group })
end

-- ── Orders tracker (m7-spec 12) ──────────────────────────────────────────────
-- The first unfinished daily Order, or that a claim waits. A tap opens ORDERS.
local JADE = Color3.fromRGB(70, 200, 150)
local tracker = Ui.new("TextButton", { Name = "OrdersTracker", AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = T.INK, BackgroundTransparency = 0.2, Text = "", AutoButtonColor = true, Visible = false, Parent = bottomHud })
Ui.corner(tracker, 10)
Motion.press(tracker)
local trackSpine = Ui.new("Frame", { Name = "Spine", Size = UDim2.new(0, 4, 1, -16), Position = UDim2.fromOffset(5, 8), BackgroundColor3 = JADE, Parent = tracker })
Ui.corner(trackSpine, 2)
local trackHead = Ui.text(tracker, { Name = "Head", Font = Ui.DISPLAY, TextSize = 14, TextColor3 = T.GOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = "CLAN ORDERS" })
local trackTask = Ui.text(tracker, { Name = "Task", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "" })
local trackBar = Ui.new("Frame", { Name = "Bar", BackgroundColor3 = Color3.fromRGB(44, 44, 52), Parent = tracker })
Ui.corner(trackBar, 3)
local trackFill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = JADE, Parent = trackBar })
Ui.corner(trackFill, 3)
local trackCount = Ui.text(tracker, { Name = "Count", TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, Text = "" })
tracker.Activated:Connect(function()
	Ui.audio.play("click")
	orders.open(if tracker:GetAttribute("Claim") then nil else "DAILY")
end)
local askedDay, askedAt = -1, 0
local function refreshTracker()
	local d = ProfileView.data
	if not d or not d.quests or player:GetAttribute("Scene") ~= SCENE then
		tracker.Visible = false
		return
	end
	local sum = OrdersPanel.summary(d)
	local open = (d.clan and d.clan.level or 1) >= 2
	-- Today's Orders are rolled by the server when they are first asked for.
	local today = math.floor(Shell.now() / 86400)
	if open and (d.quests.daily.day ~= today or askedDay ~= today) and os.clock() - askedAt > 60 then
		askedDay, askedAt = today, os.clock()
		orders.sync()
	end
	local row = sum.tracker
	tracker.Visible = open and not inParty and (row ~= nil or sum.claim > 0)
	tracker:SetAttribute("Claim", row == nil)
	if row then
		trackTask.Text = row.text
		trackCount.Text = `{math.min(row.n, row.need)} / {row.need}`
		trackFill.Size = UDim2.fromScale(math.clamp(row.n / math.max(1, row.need), 0, 1), 1)
	else
		trackTask.Text = "Orders to claim"
		trackCount.Text = tostring(sum.claim)
		trackFill.Size = UDim2.fromScale(1, 1)
	end
end
local function layoutTracker(c: boolean)
	if c then
		tracker.Size, tracker.Position = UDim2.fromOffset(110, 44), UDim2.new(1, -8, 0, 6)
		trackHead.Text = "ORDERS"
		trackHead.Position, trackHead.Size = UDim2.fromOffset(14, 4), UDim2.fromOffset(58, 18)
		trackCount.Position, trackCount.Size = UDim2.fromOffset(62, 4), UDim2.fromOffset(42, 18)
		trackTask.Visible = false
		trackBar.Position, trackBar.Size = UDim2.fromOffset(14, 28), UDim2.fromOffset(88, 6)
	else
		-- Below the koban pill and the system button.
		tracker.Size, tracker.Position = UDim2.fromOffset(240, 76), UDim2.new(1, -12, 0, 72)
		trackHead.Text = "CLAN ORDERS"
		trackHead.Position, trackHead.Size = UDim2.fromOffset(16, 6), UDim2.fromOffset(160, 18)
		trackCount.Position, trackCount.Size = UDim2.fromOffset(172, 6), UDim2.fromOffset(58, 18)
		trackTask.Visible = true
		trackTask.Position, trackTask.Size = UDim2.fromOffset(16, 28), UDim2.fromOffset(214, 20)
		trackBar.Position, trackBar.Size = UDim2.fromOffset(16, 56), UDim2.fromOffset(214, 8)
	end
end
-- Can anything be crafted or tempered now (m6-spec 9.6 badge)?
local function forgeReady(d: any, koban: number): boolean
	local items = d.items
	if not items then
		return false
	end
	local n = 0
	for _, g in items.gear do
		n += 1
		local cost = Forge.cost(g.id, g.level + 1)
		if cost and Forge.can(items.stacks, koban, cost) then
			return true
		end
	end
	if n >= 40 then
		return false
	end
	for _, p in Gear.list do
		if Forge.can(items.stacks, koban, Forge.cost(p.id, 0) :: any) then
			return true
		end
	end
	return false
end
refreshBadges = function()
	local d = ProfileView.data
	local k = player:GetAttribute("Koban") or (d and d.wallet.koban) or 0
	for _, t in tiles do
		local show: boolean? = nil
		if t.id == "recruit" then
			-- A chosen ninja (MON-4) writes the log without a call, so it ends the nudge too.
			show = d ~= nil and not d.flags.firstCall and k >= 100 and not (d.recruit and #d.recruit.log > 0)
		elseif t.id == "forge" then
			-- After a match that paid materials, or before the first visit once something is ready.
			show = d ~= nil and (d.flags.forgeNew == true or (not d.flags.forgeSeen and forgeReady(d, k)))
		elseif t.id == "orders" then
			show = d ~= nil and d.quests ~= nil and OrdersPanel.summary(d).claim > 0
		elseif t.id == "clan" then
			show = not clanSeen and ClanPanel.affordable(d)
		end
		if show ~= nil then
			if show and not t.badge.Visible then -- a new badge stamps in
				local s = Motion.scaleOf(t.badge)
				s.Scale = 0.3
				Motion.to(s, "stamp", { Scale = 1 })
			end
			t.badge.Visible = show
		end
	end
end
ProfileView.changed:Connect(refreshBadges)
ProfileView.changed:Connect(refreshTracker)
player:GetAttributeChangedSignal("Koban"):Connect(refreshBadges)
player:GetAttributeChangedSignal("Scene"):Connect(refreshTracker)
refreshBadges()
refreshTracker()

-- Tile i's left edge: `gap` between neighbours, `groupGap` where the group changes (ui-system 4.5).
local function beltX(i: number, w: number, gap: number, groupGap: number): number
	local x = 0
	for j = 2, i do
		x += w + (if tiles[j].group ~= tiles[j - 1].group then groupGap else gap)
	end
	return x
end
local function beltWidth(w: number, gap: number, groupGap: number): number
	return beltX(#tiles, w, gap, groupGap) + w
end
-- Sizes the belt `total` x `h` with its bottom `up` du above the screen's, or as much as fits.
local function placeBelt(total: number, h: number, up: number)
	local screen = bottomHud.AbsoluteSize.X / Ui.scale()
	local room = if screen > 1 then screen - 24 else total
	belt.ScrollingEnabled = total > room
	belt.Size = UDim2.fromOffset(math.min(total, room) + 6, h + 6)
	belt.Position = UDim2.new(0.5, 0, 1, -(up - 3))
end

local function layout()
	local c = Ui.compact()
	if c then
		-- 56 du tall: 44.8 px at the smallest compact scale (0.8, 568 x 320). R8 measured the old
		-- 44 du plate at 39 px on a real 666 x 373 viewport.
		plate.Size, plate.Position = UDim2.fromOffset(150, 56), UDim2.fromOffset(12, 8)
		crest.Size, crest.Position = UDim2.fromOffset(48, 48), UDim2.fromOffset(4, 4)
		nameText.Visible = false
		xpTrack.Size, xpTrack.Position = UDim2.fromOffset(90, 6), UDim2.fromOffset(56, 16)
		xpText.Size, xpText.Position = UDim2.fromOffset(90, 14), UDim2.fromOffset(56, 26)
		tip.Position = UDim2.fromOffset(12, 68)
		pill.Parent = Ui.layer("Topbar", SCENE)
		pill.AnchorPoint, pill.Position = Vector2.new(1, 0.5), UDim2.new(1, -66, 0.5, 0)
		deploy.Size, deploy.Position = UDim2.fromOffset(130, 56), UDim2.new(1, -12, 1, -142)
		deploy.TextSize = 22
		deployMark.Visible = false
		zone.Position = UDim2.new(0.5, 0, 1, -66)
		rejoin.Size, rejoin.Position = UDim2.fromOffset(280, 56), UDim2.new(0.5, 0, 1, -118) -- above the zone prompt
		-- 56 du is 44.8 px at compact scale 0.8 (R8). Six tiles fit between the thumb reserves.
		local w, h, gap, groupGap = 56, 56, 5, 10
		placeBelt(beltWidth(w, gap, groupGap), h, 6)
		for i, t in tiles do
			t.tile.Size, t.tile.Position = UDim2.fromOffset(w, h), UDim2.fromOffset(beltX(i, w, gap, groupGap), 0)
			-- Phones keep the names (ui-system 4.5: under 56 wide they would go): a smaller seal makes room.
			t.seal.Size, t.seal.Position = UDim2.fromOffset(28, 28), UDim2.new(0.5, 0, 0, 5)
			t.label.Position, t.label.Size = UDim2.new(0.5, 0, 1, -2), UDim2.new(1, 0, 0, 16)
		end
	else
		plate.Size, plate.Position = UDim2.fromOffset(220, 56), UDim2.fromOffset(12, 8)
		crest.Size, crest.Position = UDim2.fromOffset(48, 48), UDim2.fromOffset(4, 4)
		nameText.Visible = true
		nameText.Size, nameText.Position = UDim2.fromOffset(156, 18), UDim2.fromOffset(60, 4)
		xpTrack.Size, xpTrack.Position = UDim2.fromOffset(150, 8), UDim2.fromOffset(60, 26)
		xpText.Size, xpText.Position = UDim2.fromOffset(150, 14), UDim2.fromOffset(60, 37)
		tip.Position = UDim2.fromOffset(12, 70)
		pill.Parent = hud
		pill.AnchorPoint, pill.Position = Vector2.new(1, 0), UDim2.new(1, -76, 0, 10)
		deploy.Size, deploy.Position = UDim2.fromOffset(200, 64), UDim2.new(1, -16, 1, -16)
		deploy.TextSize = 28
		deployMark.Visible = true
		zone.Position = UDim2.new(0.5, 0, 1, -112)
		rejoin.Size, rejoin.Position = UDim2.fromOffset(320, 64), UDim2.new(0.5, 0, 1, -164)
		local w, h, gap, groupGap = 96, 84, 10, 26
		placeBelt(beltWidth(w, gap, groupGap), h, 12)
		for i, t in tiles do
			t.tile.Size, t.tile.Position = UDim2.fromOffset(w, h), UDim2.fromOffset(beltX(i, w, gap, groupGap), 0)
			t.seal.Size, t.seal.Position = UDim2.fromOffset(44, 44), UDim2.new(0.5, 0, 0, 8)
			t.label.Position, t.label.Size = UDim2.new(0.5, 0, 1, -4), UDim2.new(1, -4, 0, 16)
		end
	end
	layoutTracker(c)
	zoneBase = zone.Position
end
Ui.onLayout(layout)
layout()

local function arrive()
	if player:GetAttribute("Scene") ~= SCENE then
		return
	end
	local items: { GuiObject } = { plate, pill, deploy }
	for _, t in tiles do
		table.insert(items, t.tile)
	end
	Motion.stagger(items, 0.7)
end
player:GetAttributeChangedSignal("Scene"):Connect(arrive)
arrive()

-- In a party the Clan Map takes over: DEPLOY and the zone prompt step aside.
remotes:WaitForChild("PartyState").OnClientEvent:Connect(function(state)
	inParty = state ~= nil
	-- A re-formed party (m4-spec 9.5) keeps DEPLOY up: it opens the map.
	deploy.Visible = not inParty or (state.reformed == true)
	if inParty then
		zone.Visible = false
	end
	refreshTracker()
end)

-- Lobby music and birds (Q12), only while this client is in the lobby.
Scene.when("Lobby", function()
	Ui.audio.music("musicLobby")
	Ui.audio.loop("ambience", true)
end, function()
	Ui.audio.loop("ambience", false)
end)

-- Studio only: read and press the HUD without a mouse.
if RunService:IsStudio() then
	local dev = Instance.new("BindableFunction")
	dev.Name = "DevLobby"
	dev.OnInvoke = function(op: string, arg: any)
		if op == "state" then
			local beltTiles = {}
			for _, t in tiles do
				table.insert(beltTiles, { name = t.tile.Name, x = t.tile.AbsolutePosition.X, w = t.tile.AbsoluteSize.X })
			end
			return {
				clanLevel = crestText.Text, clanXp = xpText.Text, koban = kobanText.Text, deploy = deploy.Visible,
				zone = zone.Visible, rejoin = rejoin.Visible and rejoin.Text or nil, belt = beltTiles, beltCentre = belt.AnchorPoint.X == 0.5 and belt.Position.X.Scale == 0.5,
				enabled = hud.Parent and (hud.Parent :: ScreenGui).Enabled,
			}
		elseif op == "deploy" then
			onDeploy()
			return inParty
		elseif op == "rejoin" then
			onRejoin()
			return true
		elseif op == "ninjas" then
			ninjas.open()
			local out = {}
			for _, d in ninjas.sheet:GetDescendants() do
				if d:IsA("TextLabel") and d.Text ~= "" and d.Visible then
					table.insert(out, d.Text)
				end
			end
			return out
		elseif op == "card" then
			-- The same detail a tap on squad slot `arg` shows.
			local data = ProfileView.data
			local uid = data and data.loadout.slots[arg]
			local u = uid and data.units.owned[uid]
			if u then
				ninjas.showDetail(u)
			end
			local out = {}
			for _, d in ninjas.sheet:FindFirstChild("Detail"):GetDescendants() do
				if d:IsA("TextLabel") and d.Text ~= "" and d.Visible then
					table.insert(out, d.Text)
				end
			end
			return out
		elseif op == "recruitDev" then -- the same functions the Recruit panel's buttons call
			local kind, a = arg[1], arg[2]
			if kind == "open" then
				recruit.open()
			elseif kind == "call" then
				recruit.call(a)
			elseif kind == "choose" then
				recruit.choose()
			elseif kind == "odds" then
				recruit.openOdds()
				return recruit.odds.snapshot()
			elseif kind == "closeOdds" then
				recruit.odds.close()
			elseif kind == "mini" then
				recruit.tapMini(a)
				return ninjas.snapshot()
			elseif kind == "close" then
				recruit.close()
			elseif kind == "reveal" then
				return recruit.revealer.snapshot()
			elseif kind == "skip" then
				recruit.revealer.skip()
				return recruit.revealer.snapshot()
			elseif kind == "revealButton" then -- "return" | "add" | "ninjas" | "again"
				local r = recruit.revealer
				if a == "add" then
					r.addToSquad()
				elseif a == "return" then
					r.close()
				end
				return r.snapshot()
			elseif kind == "reduce" then
				Ui.prefs.reduceMotion = a
			elseif kind == "rawResult" then
				local reply = recruit.lastReply
				return reply and reply.results
			elseif kind == "badge" then
				for _, t in tiles do
					if t.id == "recruit" then
						return { badge = t.badge.Visible, tiles = #tiles }
					end
				end
			end
			return recruit.snapshot()
		elseif op == "ninjasDev" then -- the same functions the panel's buttons call (m5-spec 13.4 by taps)
			local kind, a = arg[1], arg[2]
			if kind == "view" then -- "WxH" under touch, or nil for the real screen
				local Layout = require(UIFolder:WaitForChild("Layout"))
				if a then
					local w, h = string.match(a, "(%d+)x(%d+)")
					Layout.forceInput("Touch")
					Layout.forceViewport(Vector2.new(tonumber(w) :: number, tonumber(h) :: number))
				else
					Layout.forceViewport(nil)
					Layout.forceInput(nil)
				end
				task.wait()
			elseif kind == "open" then
				ninjas.open()
			elseif kind == "card" then
				ninjas.tapCard(a)
			elseif kind == "slot" then
				ninjas.tapSlot(a)
			elseif kind == "action" then
				ninjas.tapAction()
			elseif kind == "tab" then
				ninjas.tapTab(a)
			elseif kind == "sort" then
				ninjas.tapSort()
			elseif kind == "tier" then
				ninjas.tapTier(a)
			elseif kind == "gear" then
				ninjas.tapGear(a)
			end
			return ninjas.snapshot()
		elseif op == "forgeDev" then -- the same functions the Forge's buttons call (m6-spec F16)
			local kind, a = arg[1], arg[2]
			if kind == "view" then -- "WxH" under touch, or nil for the real screen
				local Layout = require(UIFolder:WaitForChild("Layout"))
				if a then
					local w, h = string.match(a, "(%d+)x(%d+)")
					Layout.forceInput("Touch")
					Layout.forceViewport(Vector2.new(tonumber(w) :: number, tonumber(h) :: number))
				else
					Layout.forceViewport(nil)
					Layout.forceInput(nil)
				end
				task.wait()
			elseif kind == "open" then
				forge.open(a)
			elseif kind == "tab" then
				forge.tapTab(a)
			elseif kind == "row" then
				forge.tapRow(a)
			elseif kind == "action" then
				forge.tapAction()
			elseif kind == "worn" then
				forge.tapWorn()
			elseif kind == "pick" then
				forge.picker.close()
				forge.pick(a)
			elseif kind == "materials" then
				forge.tapMaterials()
			elseif kind == "close" then
				forge.close()
			elseif kind == "badge" then
				for _, t in tiles do
					if t.id == "forge" then
						return { badge = t.badge.Visible, tiles = #tiles }
					end
				end
			end
			return forge.snapshot()
		elseif op == "closeNinjas" then
			ninjas.close()
			return true
		elseif op == "tip" then
			showTip()
			return tip.Text
		elseif op == "m7Dev" then -- arg = { panel, kind, a }: open or close a panel and read its texts
			local name, kind, a = arg[1], arg[2], arg[3]
			local p = Ui.panels[name]
			if not p or not p.shell then
				return nil
			end
			if kind == "open" then
				p.open(a)
			elseif kind == "tab" then
				p.shell.setTab(a)
			elseif kind == "close" then
				p.close()
			end
			local function shown(o: Instance): boolean
				while o and o ~= p.shell.sheet do
					if o:IsA("GuiObject") and not o.Visible then
						return false
					end
					o = o.Parent :: Instance
				end
				return true
			end
			local texts = {}
			for _, o in p.shell.sheet:GetDescendants() do
				if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" and shown(o) then
					table.insert(texts, o.Text)
				end
			end
			return { open = p.shell.isOpen(), tab = p.shell.tab, toast = p.shell.lastToast, texts = texts, tracker = tracker.Visible }
		end
		return nil
	end
	dev.Parent = script
end
