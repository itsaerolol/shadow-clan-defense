-- Settings panel and its system button (m3-spec 2.4, 2.10).
-- Compact: a full sheet on the Panels layer, rows 56 du. Regular: 560 x 530 du centred, rows 64.
-- Opened by the system button: compact at the right end of the top bar strip, regular at the
-- top right of the Hud layer. Tap the backdrop or the close seal to close.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)
local Prefs = require(script.Parent.Prefs)
local ProfileView = require(script.Parent.ProfileView)
local Boosts = require(ReplicatedStorage.Shared.Boosts)
local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)

local player = Players.LocalPlayer
local T = Ui.T

-- Apply the starting values.
Ui.audio.setStep("Music", Prefs.get("music"))
Ui.audio.setStep("SFX", Prefs.get("effects"))
Ui.prefs.reduceMotion = Prefs.get("reduceMotion")
Prefs.onChange(function(key, value)
	if key == "music" then
		Ui.audio.setStep("Music", value)
	elseif key == "effects" then
		Ui.audio.setStep("SFX", value)
	elseif key == "reduceMotion" then
		Ui.prefs.reduceMotion = value
	end
end)

-- ── System button ──────────────────────────────────────────────────────────
local sysBtn = Ui.new("TextButton", {
	Name = "SystemButton",
	Size = UDim2.fromOffset(56, 56),
	BackgroundColor3 = Ui.INK,
	BackgroundTransparency = 0.25,
	Text = "",
	AutoButtonColor = true,
	Parent = Ui.layer("Hud"),
})
Ui.corner(sysBtn, 12)
Ui.stroke(sysBtn, Ui.LINE, 2, true)
for i = 1, 3 do
	local bar = Ui.new("Frame", { Size = UDim2.new(0.5, 0, 0, 4), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, (i - 2) * 9), BackgroundColor3 = Ui.WHITE, Parent = sysBtn })
	Ui.corner(bar, 2)
end

local function layoutSys()
	if Ui.compact() then
		sysBtn.Parent = Ui.layer("Topbar")
		sysBtn.Size, sysBtn.AnchorPoint, sysBtn.Position = UDim2.fromOffset(56, 56), Vector2.new(1, 0.5), UDim2.new(1, -4, 0.5, 0)
	else
		sysBtn.Parent = Ui.layer("Hud")
		-- 56 du keeps 44 px down to the lowest compact s 0.8 (review M5); 46 was 40 px on Tablet (T1).
		sysBtn.Size, sysBtn.AnchorPoint, sysBtn.Position = UDim2.fromOffset(56, 56), Vector2.new(1, 0), UDim2.new(1, -12, 0, 8)
	end
end
Ui.onLayout(layoutSys)
layoutSys()

-- ── Panel ──────────────────────────────────────────────────────────────────
local backdrop = Ui.new("TextButton", {
	Name = "SettingsBackdrop",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.45,
	Text = "",
	AutoButtonColor = false,
	Visible = false,
	Parent = Ui.screen("Backdrop"),
})

local sheet = Ui.new("Frame", {
	Name = "Settings",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = Ui.PANEL,
	BackgroundTransparency = 0.04,
	Visible = false,
	Parent = Ui.layer("Panels"),
})
Ui.plate(sheet)
Ui.header(sheet, "SETTINGS", nil, "Sliders")
local closeSeal = Ui.seal(sheet, { Position = UDim2.new(1, -8, 0, 6) })

local list = Ui.new("ScrollingFrame", {
	Name = "Rows",
	Position = UDim2.fromOffset(12, 62),
	Size = UDim2.new(1, -24, 1, -72),
	BackgroundTransparency = 1,
	ScrollBarThickness = 4,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = sheet,
})
Ui.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

local rows = {} -- every row frame, so the height can follow the layout
local shows: { () -> () } = {} -- each control redraws from Prefs: the saved values arrive later
local order = 0
local function rowHeight(): number
	return if Ui.compact() then 62 else 66
end

local function header(text: string)
	order += 1
	local h = Ui.text(list, { Text = text, Font = Ui.DISPLAY, TextSize = 16, TextColor3 = T.color.GOLD, Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order })
	return h
end

local function row(label: string): Frame
	order += 1
	local r = Ui.new("Frame", { Size = UDim2.new(1, -6, 0, rowHeight()), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.3, LayoutOrder = order, Parent = list })
	Ui.corner(r, 10)
	Ui.text(r, { Name = "Label", Text = label, TextSize = 18, Size = UDim2.new(0.45, 0, 1, 0), Position = UDim2.fromOffset(14, 0), TextXAlignment = Enum.TextXAlignment.Left })
	table.insert(rows, r)
	return r
end

-- 10 step level: [-] ten pips [+]. Buttons 56 du keep 44 px at the lowest compact s (0.8).
local function level(r: Frame, key: string)
	local holder = Ui.new("Frame", { Name = "Level", Size = UDim2.fromOffset(262, 56), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), BackgroundTransparency = 1, Parent = r })
	local minus = Ui.button(holder, "-", T.button.steel and T.button.steel[1] or Ui.GREY, T.button.steel and T.button.steel[2] or Ui.GREY, { Name = "Minus", Size = UDim2.fromOffset(56, 56), TextSize = 28 })
	local plus = Ui.button(holder, "+", Ui.LIME, Color3.fromRGB(60, 160, 20), { Name = "Plus", Size = UDim2.fromOffset(56, 56), AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), TextSize = 28 })
	local pips = {}
	for i = 1, 10 do
		pips[i] = Ui.new("Frame", { Size = UDim2.fromOffset(11, 22), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 60 + (i - 1) * 14.4, 0.5, 0), BackgroundColor3 = Ui.WHITE, Parent = holder })
		Ui.corner(pips[i], 3)
	end
	local function show()
		local v = Prefs.get(key)
		for i, p in pips do
			p.BackgroundColor3 = if i <= v then T.color.GOLD else Color3.fromRGB(60, 60, 68)
		end
	end
	minus.Activated:Connect(function()
		Prefs.set(key, math.max(0, Prefs.get(key) - 1))
		show()
	end)
	plus.Activated:Connect(function()
		Prefs.set(key, math.min(10, Prefs.get(key) + 1))
		show()
	end)
	table.insert(shows, show)
	show()
end

local function toggle(r: Frame, key: string, read: (() -> boolean)?)
	local b = Ui.button(r, "", Ui.LIME, Color3.fromRGB(60, 160, 20), { Name = "Toggle", Size = UDim2.fromOffset(96, 56), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), TextSize = 20 })
	local function value(): boolean
		if read then
			return read()
		end
		return Prefs.get(key) == true
	end
	local function show()
		local on = value()
		b.Text = if on then "ON" else "OFF"
		if on then
			Ui.setButtonColors(b, Ui.LIME, Color3.fromRGB(60, 160, 20))
		else
			Ui.setButtonColors(b, Color3.fromRGB(120, 124, 136), Color3.fromRGB(72, 76, 88))
		end
	end
	b.Activated:Connect(function()
		Prefs.set(key, not value())
		show()
	end)
	table.insert(shows, show)
	show()
end

header("SOUND")
level(row("Music"), "music")
level(row("Effects"), "effects")
header("SCREEN")
toggle(row("Reduce motion"), "reduceMotion", function()
	return Ui.reducedMotion()
end)
toggle(row("Damage numbers"), "damageNumbers")
toggle(row("Low detail"), "lowDetail")
toggle(row("Team feed"), "feed")
toggle(row("Show my title"), "title")
header(Strings["settings.mission"])
toggle(row(Strings["settings.autoSkip"]), "autoSkip")
local controlsHeader = header("CONTROLS")
local keyRow = row("Key hints")
toggle(keyRow, "keyHints")
-- Who may invite this player to a party (m4-spec 5.2). One button steps through the three.
header("PARTY")
do
	local NEXT = { Everyone = "Friends", Friends = "Nobody", Nobody = "Everyone" }
	local b = Ui.button(row("Party invites"), "", T.button.steel[1], T.button.steel[2], { Name = "Invites", Size = UDim2.fromOffset(150, 56), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), TextSize = 18 })
	local function show()
		b.Text = string.upper(Prefs.get("partyInvites"))
	end
	b.Activated:Connect(function()
		Prefs.set("partyInvites", NEXT[Prefs.get("partyInvites")])
		show()
	end)
	table.insert(shows, show)
	show()
end
local teamHeader = header("TEAM")
order += 1
local team = Ui.new("Frame", { Name = "Team", Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = list })
Ui.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = team })

-- The War Banner in this match and who supplied each number (m7-spec 5.4, 12). nil when flat.
local function bannerLine(): string?
	local ok, from = pcall(HttpService.JSONDecode, HttpService, workspace:GetAttribute("BannerFrom") or "{}")
	local parts, any = {}, false
	for _, track in { { "steel", "Steel" }, { "gates", "Gates" }, { "chest", "Chest" } } do
		local n = workspace:GetAttribute("Banner" .. track[2]) or 0
		any = any or n > 0
		local who = if ok and n > 0 and from[track[1]] then ` ({from[track[1]]})` else ""
		table.insert(parts, `{track[2]} {n}{who}`)
	end
	local ceiling = workspace:GetAttribute("BannerCeiling")
	return if any then `War Banner: {table.concat(parts, ", ")}.{if ceiling then ` Ceiling {ceiling}.` else ""}` else nil
end

local fillTeam: () -> ()

-- Banked boosts can be lit mid match (m7-spec 10.4, 10.6). The lobby lights them in the Market.
local function boostRows(order: number)
	local state = workspace:GetAttribute("MatchState")
	local data = ProfileView.data
	if player:GetAttribute("Scene") ~= "Match" or state == "Won" or state == "Lost" or not data or not data.shop then
		return 0
	end
	local n = 0
	for _, b in Boosts.list do
		local row = data.shop.boosts and data.shop.boosts[b.id]
		if row and (row.charges or 0) > 0 then
			n += 1
			local r = Ui.new("Frame", { Name = b.id, Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.3, LayoutOrder = order + n, Parent = team })
			Ui.corner(r, 8)
			Ui.text(r, { Text = `{b.name} x{row.charges}`, TextSize = 16, Size = UDim2.new(1, -130, 1, 0), Position = UDim2.fromOffset(12, 0), TextXAlignment = Enum.TextXAlignment.Left })
			local light = Ui.button(r, "LIGHT", Ui.LIME, Color3.fromRGB(60, 160, 20), { Name = "Light", Size = UDim2.fromOffset(110, 56), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), TextSize = 18 })
			local busy = false
			light.Activated:Connect(function()
				local remotes = ReplicatedStorage:FindFirstChild("Remotes")
				local rf = remotes and remotes:FindFirstChild("BoostLight")
				if busy or not rf then
					return
				end
				busy = true
				local sent, ok, _, text = pcall(rf.InvokeServer, rf, b.id)
				busy = false
				if sent and ok then
					row.charges = math.max(0, (row.charges or 0) - 1)
					Ui.toast(`{b.name} is lit for your team`, "team")
					fillTeam()
				elseif sent and text then
					Ui.toast(text, "error")
				end
			end)
		end
	end
	return n
end

function fillTeam()
	for _, c in team:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local list = Players:GetPlayers()
	local banner = if player:GetAttribute("Scene") == "Match" then bannerLine() else nil
	if banner then
		local r = Ui.new("Frame", { Name = "Banner", Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.45, LayoutOrder = 0, Parent = team })
		Ui.corner(r, 6)
		Ui.text(r, { Text = banner, TextSize = 14, TextWrapped = true, TextColor3 = T.color.GOLD, Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), TextXAlignment = Enum.TextXAlignment.Left })
	end
	local boosts = boostRows(100)
	local shown = #list > 1 or banner ~= nil or boosts > 0
	teamHeader.Visible = shown
	team.Visible = shown
	for i, p in if #list > 1 then list else {} do
		local r = Ui.new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.45, LayoutOrder = i, Parent = team })
		Ui.corner(r, 6)
		Ui.text(r, { Text = p.DisplayName, TextSize = 16, Size = UDim2.new(0.6, 0, 1, 0), Position = UDim2.fromOffset(12, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = if p == player then Ui.GOLD else Ui.WHITE })
		Ui.text(r, { Text = tostring(p:GetAttribute("Coins") or 0), TextSize = 16, Size = UDim2.new(0.4, -12, 1, 0), Position = UDim2.fromScale(0.6, 0), TextXAlignment = Enum.TextXAlignment.Right })
	end
end

-- LEAVE MISSION, at the bottom, in a match only (ui-system 4.12), with a confirm.
order += 1
local leaveRow = Ui.new("Frame", { Name = "Leave", Size = UDim2.new(1, -6, 0, 62), BackgroundTransparency = 1, LayoutOrder = order + 1000, Parent = list })
local D = T.button.danger
local leaveBtn = Ui.button(leaveRow, Strings["leave.button"], D[1], D[2], { Name = "LeaveMission", Size = UDim2.fromOffset(240, 56), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), TextSize = 20 })

local ask = Ui.new("TextButton", { Name = "LeaveConfirm", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4, Text = "", AutoButtonColor = false, Visible = false, Parent = Ui.layer("Overlay") })
local card = Ui.new("Frame", { Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(360, 190), BackgroundColor3 = Ui.PANEL, Active = true, Parent = ask })
Ui.plate(card)
Ui.text(card, { Name = "Title", Text = Strings["leave.title"], Font = Ui.DISPLAY, TextSize = 24, TextColor3 = T.color.GOLD, Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 14) })
local askBody = Ui.text(card, { Name = "Body", Text = "", TextSize = 16, TextWrapped = true, Size = UDim2.new(1, -32, 0, 56), Position = UDim2.fromOffset(16, 52) })
local stay = Ui.button(card, Strings["leave.no"], T.button.steel[1], T.button.steel[2], { Name = "Stay", Size = UDim2.new(0.5, -18, 0, 56), Position = UDim2.new(0, 12, 1, -68), TextSize = 22 })
local yes = Ui.button(card, Strings["leave.yes"], D[1], D[2], { Name = "Yes", Size = UDim2.new(0.5, -18, 0, 56), Position = UDim2.new(0.5, 6, 1, -68), TextSize = 22 })

local function inMission(): boolean
	local state = workspace:GetAttribute("MatchState")
	return player:GetAttribute("Scene") == "Match" and (state == "Vote" or state == "Wave" or state == "Break")
end
local function closeAsk()
	if ask.Visible then
		Ui.motion.close(ask, nil, nil, true)
	end
end
local function refreshLeave()
	leaveRow.Visible = inMission()
	if not inMission() then
		closeAsk()
	end
end
workspace:GetAttributeChangedSignal("MatchState"):Connect(refreshLeave)
player:GetAttributeChangedSignal("Scene"):Connect(refreshLeave)
table.insert(shows, refreshLeave)
refreshLeave()
leaveBtn.Activated:Connect(function()
	Ui.audio.play("click")
	askBody.Text = Strings[if #Players:GetPlayers() > 1 then "leave.team" else "leave.solo"]
	Ui.motion.open(ask, "morph", 1)
end)
stay.Activated:Connect(closeAsk)
ask.Activated:Connect(closeAsk)

local function layoutSheet()
	if Ui.compact() then
		-- Full height, and on touch only the column between the thumb reserves (the stick and
		-- jump button draw over our layers).
		local s = Ui.scale()
		local l, r = Ui.reserve("Left"), Ui.reserve("Right")
		if l and r then
			sheet.Size = UDim2.new(0, (r.x0 - l.x1) / s - 8, 1, -16)
			sheet.Position = UDim2.new(0, ((l.x1 + r.x0) / 2 - (sheet.Parent :: GuiObject).AbsolutePosition.X) / s, 0.5, 0)
		else
			sheet.Size = UDim2.new(1, -16, 1, -16)
			sheet.Position = UDim2.fromScale(0.5, 0.5)
		end
	else
		sheet.Position = UDim2.fromScale(0.5, 0.5)
		sheet.Size = UDim2.fromOffset(560, 530)
	end
	for _, r in rows do
		r.Size = UDim2.new(1, -6, 0, rowHeight())
	end
	local mouse = Ui.input() == "Mouse"
	controlsHeader.Visible = mouse
	keyRow.Visible = mouse
end
Ui.onLayout(layoutSheet)
Ui.onInput(layoutSheet)
layoutSheet()

-- The rows grow in one after another, the first 8 (ui-system 3, "Settings rows").
local function cascade()
	if Ui.reducedMotion() then
		return -- the panel's fade is all
	end
	local items = {}
	for _, c in list:GetChildren() do
		if c:IsA("GuiObject") and c.Visible then
			table.insert(items, c)
		end
	end
	table.sort(items, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i = #items, 9, -1 do
		items[i] = nil
	end
	Ui.motion.stagger(items, 0.4, Config.UI_MOTION.tileDelay)
end

local function open()
	if Ui.hooks.clearWorldUi then
		Ui.hooks.clearWorldUi() -- the manage panel and placing end under a modal
	end
	fillTeam()
	for _, show in shows do
		show()
	end
	layoutSheet()
	Ui.showPanel(sheet, { backdrop = backdrop, home = sheet.Position })
	cascade()
	Ui.audio.play("panelOpen")
end
local function close()
	if Ui.panelOpen(sheet) then
		Ui.audio.play("panelClose")
	end
	closeAsk()
	Ui.hidePanel(sheet)
end
local leaving = false
yes.Activated:Connect(function()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local rf = remotes and remotes:FindFirstChild("LeaveMission")
	if leaving or not rf then
		return
	end
	leaving = true
	local sent, ok, text = pcall(rf.InvokeServer, rf)
	leaving = false
	if sent and ok then
		close()
	elseif sent and text then
		closeAsk()
		Ui.toast(text, "error")
	end
end)
sysBtn.Activated:Connect(function()
	Ui.audio.play("click")
	if Ui.panelOpen(sheet) then
		close()
	else
		open()
	end
end)
closeSeal.Activated:Connect(close)
backdrop.Activated:Connect(close)
Ui.hooks.settings = function(on: boolean)
	if on then
		open()
	else
		close()
	end
	return Ui.panelOpen(sheet)
end

if RunService:IsStudio() then
	local dev = Instance.new("BindableFunction")
	dev.Name = "DevSettings"
	dev.OnInvoke = function(op: string, key: string?, value: any)
		if op == "open" then
			open()
		elseif op == "close" then
			close()
		elseif op == "set" and key then
			Prefs.set(key, value)
		end
		return Prefs.all()
	end
	dev.Parent = script
end
