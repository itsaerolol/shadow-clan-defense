-- CLAN (m7-spec 3, 4, 6, 8, ui-system 4.10): HALL (level, name, Oaths, what opens next, Oath
-- Arts, Renew the Oath), TRAINING (six tracks) and RANKS (three boards). The server owns every
-- change (TrainBuy, ArtBuy, OathRenew, ClanNameSet) and every score (RanksGet).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Clan = require(ReplicatedStorage.Shared.Clan)
local ClanNames = require(ReplicatedStorage.Shared.ClanNames)
local Config = require(ReplicatedStorage.Shared.Config)
local Oath = require(ReplicatedStorage.Shared.Oath)
local Progress = require(ReplicatedStorage.Shared.Progress)
local Ranks = require(ReplicatedStorage.Shared.Ranks)
local Training = require(ReplicatedStorage.Shared.Training)

local Shell = require(script.Parent.Parent:WaitForChild("kit"):WaitForChild("Shell"))

local Panel = {}

local INDIGO = Color3.fromRGB(90, 90, 210)
local SCOPES = { { id = "friends", text = "FRIENDS" }, { id = "server", text = "SERVER" }, { id = "world", text = "WORLD" } }
local TRACK_MARK = { steel = "Ninja", purse = "Pip", gates = "Gate", study = "Check", chest = "Rally", tithe = "Iron" }

local function upgrades(d: any): any
	return d and d.upgrades or {}
end

local function trackCost(d: any, id: string): number
	return Training.cost(id, upgrades(d)[id] or 0, Oath.thrift(upgrades(d)))
end

-- Can any open Training rank be bought right now? (the CLAN tile's badge)
function Panel.affordable(d: any): boolean
	if not d or not d.wallet then
		return false
	end
	for _, t in Training.TRACKS do
		if Shell.unlocked(d, t.unlock) and d.wallet.koban >= trackCost(d, t.id) then
			return true
		end
	end
	return false
end

function Panel.build(Ui: any, ProfileView: any, scene: string)
	local T = Ui.T.color
	local B = Ui.T.button
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local s = Shell.build(Ui, ProfileView, scene, {
		name = "ClanHall", title = "CLAN", mark = "Gate", art = "belt_clan",
		tabs = { { id = "HALL", text = "HALL" }, { id = "TRAINING", text = "TRAINING" }, { id = "RANKS", text = "RANKS" } },
	})
	local panel: any = { shell = s }
	local body = s.body
	local bw, bh = 908, 446
	local note = s.note(body)

	local function scroller(parent: GuiObject, name: string): ScrollingFrame
		local f = Ui.new("ScrollingFrame", { Name = name, BackgroundColor3 = T.PANEL_LO, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = parent })
		Ui.corner(f, 10)
		Ui.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = f })
		Ui.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), Parent = f })
		return f
	end
	local function clear(f: GuiObject)
		for _, c in f:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
	end

	-- ── HALL ──────────────────────────────────────────────────────────────────
	local hall = Ui.new("Frame", { Name = "Hall", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = body })
	local crest = Ui.new("Frame", { Name = "Crest", BackgroundColor3 = INDIGO, Parent = hall })
	Ui.corner(crest, 14)
	Ui.stroke(crest, T.PAPER, 2, true)
	local crestLevel = Ui.text(crest, { Name = "Level", Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 34, TextColor3 = T.PAPER, Text = "1" })
	local levelTitle = Ui.text(hall, { Name = "LevelTitle", Font = Ui.DISPLAY, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local xpTrack = Ui.new("Frame", { Name = "XpBar", BackgroundColor3 = Color3.fromRGB(44, 44, 52), Parent = hall })
	Ui.corner(xpTrack, 5)
	local xpFill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(110, 190, 255), Parent = xpTrack })
	Ui.corner(xpFill, 5)
	local xpText = Ui.text(hall, { Name = "Xp", TextSize = 14, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local nameBtn = Ui.button(hall, "", B.indigo[1], B.indigo[2], { Name = "ClanName", TextSize = 17 })
	Ui.fitName(nameBtn)
	local oathText = Ui.text(hall, { Name = "Oaths", TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local renewBtn = Ui.button(hall, "RENEW THE OATH", B.danger[1], B.danger[2], { Name = "Renew", TextSize = 18 })
	local hallList = scroller(hall, "HallList")

	local function header(parent: GuiObject, order: number, text: string)
		Ui.text(parent, { Name = `Head{order}`, Size = UDim2.new(1, -16, 0, 22), LayoutOrder = order, Font = Ui.DISPLAY, TextSize = 15, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, Text = text })
	end

	local function renderHall(d: any)
		local clan = d.clan
		local level = clan.level or 1
		local need = Progress.clanNeed(level)
		local prestige = clan.prestige or 0
		crestLevel.Text = tostring(level)
		-- One ring per Oath, up to five.
		for _, c in crest:GetChildren() do
			if c.Name == "Ring" then
				c:Destroy()
			end
		end
		for i = 1, math.min(Oath.MAX_RINGS, prestige) do
			local inset = 2 + i * 3
			local ring = Ui.new("Frame", { Name = "Ring", BackgroundTransparency = 1, Position = UDim2.fromOffset(inset, inset), Size = UDim2.new(1, -2 * inset, 1, -2 * inset), Parent = crest })
			Ui.corner(ring, math.max(4, 14 - i * 2))
			Ui.stroke(ring, T.BRASS, 1.5, true)
		end
		levelTitle.Text = `CLAN LEVEL {level}`
		xpFill.Size = UDim2.fromScale(math.clamp((clan.xp or 0) / need, 0, 1), 1)
		xpText.Text = `{Shell.commas(clan.xp or 0)} / {Shell.commas(need)} XP`
		local named = Shell.unlocked(d, "clan_name")
		nameBtn.Text = ClanNames.label(clan.name) or `{player.DisplayName}'s Clan`
		s.enable(nameBtn, named and not s.busy, "indigo")
		oathText.Text = `Oaths {prestige} . Marks {clan.marks or 0} . koban +{math.floor(Oath.kobanBonus(prestige) * 100 + 0.5)}%`
		local can = Shell.unlocked(d, "oath") and level >= Oath.MIN_LEVEL
		s.enable(renewBtn, can and not s.busy, "danger")
		renewBtn.Text = if can then "RENEW THE OATH" else `OATH AT LEVEL {Oath.MIN_LEVEL}`

		clear(hallList)
		header(hallList, 1, "NEXT UNLOCKS")
		local upcoming = Clan.next(level, 3, clan.unlocks) -- rows already held are left out
		for i, u in upcoming do
			local row = Ui.new("Frame", { Name = u.id, Size = UDim2.new(1, -12, 0, 40), BackgroundColor3 = T.PANEL_HI, LayoutOrder = 1 + i, Parent = hallList })
			Ui.corner(row, 8)
			Ui.text(row, { Size = UDim2.fromOffset(62, 40), Position = UDim2.fromOffset(8, 0), Font = Ui.DISPLAY, TextSize = 15, Text = `LV {u.level}`, TextXAlignment = Enum.TextXAlignment.Left })
			Ui.text(row, { Size = UDim2.new(1, -78, 1, 0), Position = UDim2.fromOffset(72, 0), Text = u.text, TextSize = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left })
		end
		if #upcoming == 0 then
			header(hallList, 5, "Everything is open.")
		end
		header(hallList, 10, "OATH ARTS")
		if prestige < 1 then
			Ui.text(hallList, { Name = "NoArts", Size = UDim2.new(1, -16, 0, 34), LayoutOrder = 11, TextSize = 15, TextColor3 = T.MUTE, TextWrapped = true, Text = "They open with your first Oath." })
			return
		end
		for i, a in Oath.ARTS do
			local rank = upgrades(d)[a.id] or 0
			local cost = Oath.artCost(a.id, rank)
			local row = Ui.new("Frame", { Name = a.id, Size = UDim2.new(1, -12, 0, 60), BackgroundColor3 = T.PANEL_HI, LayoutOrder = 11 + i, Parent = hallList })
			Ui.corner(row, 8)
			Ui.text(row, { Size = UDim2.new(1, -128, 0, 22), Position = UDim2.fromOffset(10, 6), Font = Ui.DISPLAY, TextSize = 16, Text = `{a.name}  {rank}/{a.max}`, TextXAlignment = Enum.TextXAlignment.Left })
			Ui.text(row, { Size = UDim2.new(1, -128, 0, 28), Position = UDim2.fromOffset(10, 28), Text = a.text, TextSize = 14, TextColor3 = T.MUTE, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left })
			local b = Ui.button(row, if cost then `{cost} MARKS` else "MAX", B.gold[1], B.gold[2], { Name = "Buy", Size = UDim2.fromOffset(110, 52), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), TextSize = 16 })
			s.enable(b, cost ~= nil and (clan.marks or 0) >= (cost or 0) and not s.busy, "gold")
			b.Activated:Connect(function()
				if b:GetAttribute("Disabled") then
					if cost then
						s.toast("Not enough Oath Marks", "error")
					end
					return
				end
				s.request("ArtBuy", { a.id }, function()
					d.upgrades = d.upgrades or {}
					d.upgrades[a.id] = rank + 1
					clan.marks = (clan.marks or 0) - (cost :: number)
					Ui.audio.play("upgrade")
				end)
			end)
		end
	end

	-- ── Name picker ───────────────────────────────────────────────────────────
	local function shade(name: string): TextButton
		local f = Ui.new("TextButton", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 10, Parent = s.sheet })
		Ui.corner(f, 14)
		return f
	end
	local nameShade = shade("NameShade")
	local nameBox = Ui.new("TextButton", { Name = "NameBox", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.PANEL, ZIndex = 11, Parent = nameShade })
	Ui.corner(nameBox, 12)
	Ui.stroke(nameBox, T.LINE, 2, true)
	local preview = Ui.text(nameBox, { Name = "Preview", Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, 6), Font = Ui.DISPLAY, TextSize = 20, Text = "" })
	local firstList = scroller(nameBox, "First")
	local secondList = scroller(nameBox, "Second")
	local cancelName = Ui.button(nameBox, "CANCEL", B.paper[1], B.paper[2], { Name = "Cancel", Size = UDim2.fromOffset(190, 56), TextSize = 20 })
	local saveName = Ui.button(nameBox, "SAVE", B.go[1], B.go[2], { Name = "Save", Size = UDim2.fromOffset(190, 56), TextSize = 22 })
	local pick = { first = "crow", second = "pine" }
	local wordButtons = { first = {}, second = {} } :: any

	local function paintNames()
		for side, list in wordButtons do
			for id, b in list do
				b.BackgroundColor3 = if pick[side] == id then T.PAPER else T.PANEL_HI
				b.TextColor3 = if pick[side] == id then T.INK else T.WHITE
			end
		end
		preview.Text = ClanNames.label(ClanNames.join(pick.first, pick.second)) or ""
	end
	for side, words in { first = ClanNames.first, second = ClanNames.second } do
		local list = if side == "first" then firstList else secondList
		for i, w in words do
			local b = Ui.new("TextButton", { Name = w.id, Text = w.name, Size = UDim2.new(1, -12, 0, 56), Font = Ui.BODY, TextSize = 18, AutoButtonColor = true, LayoutOrder = i, BackgroundColor3 = T.PANEL_HI, TextColor3 = T.WHITE, ZIndex = 12, Parent = list })
			Ui.corner(b, 8)
			wordButtons[side][w.id] = b
			b.Activated:Connect(function()
				Ui.audio.play("click")
				pick[side] = w.id
				paintNames()
			end)
		end
	end
	firstList.ZIndex, secondList.ZIndex = 12, 12
	local function closeName()
		nameShade.Visible = false
	end
	nameBtn.Activated:Connect(function()
		local d = s.data()
		if not d or nameBtn:GetAttribute("Disabled") then
			s.toast(`Name your clan at {Shell.lockText("clan_name")}`, "info")
			return
		end
		local a, b = string.match(d.clan.name or "", "^(%a+)|(%a+)$")
		if a and ClanNames.valid(a, b) then
			pick.first, pick.second = a, b :: string
		end
		paintNames()
		nameShade.Visible = true
	end)
	cancelName.Activated:Connect(closeName)
	nameShade.Activated:Connect(closeName)
	saveName.Activated:Connect(function()
		local d = s.data()
		local a, b = pick.first, pick.second
		s.request("ClanNameSet", { a, b }, function()
			d.clan.name = ClanNames.join(a, b)
			closeName()
		end)
	end)

	-- ── Renew the Oath ────────────────────────────────────────────────────────
	local oathShade = shade("OathShade")
	local oathBox = Ui.new("TextButton", { Name = "OathBox", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.PANEL, ZIndex = 11, Parent = oathShade })
	Ui.corner(oathBox, 12)
	Ui.stroke(oathBox, T.SEAL, 2, true)
	Ui.text(oathBox, { Name = "Title", Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 6), Font = Ui.DISPLAY, TextSize = 24, Text = "RENEW THE OATH?" })
	local oathScroll = scroller(oathBox, "Terms")
	oathScroll.ZIndex = 12
	local notNow = Ui.button(oathBox, "NOT NOW", B.paper[1], B.paper[2], { Name = "NotNow", Size = UDim2.fromOffset(190, 56), TextSize = 20 })
	local doRenew = Ui.button(oathBox, "RENEW", B.danger[1], B.danger[2], { Name = "Confirm", Size = UDim2.fromOffset(190, 56), TextSize = 22 })
	local oathLevel = 0

	local function term(order: number, head: string, text: string)
		local line = Ui.text(oathScroll, { Name = `Term{order}`, Size = UDim2.new(1, -16, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, TextSize = 15, TextWrapped = true, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, Text = `<font color="#c8c8d2">{head}</font>  {text}` })
		line.ZIndex = 13
	end
	renewBtn.Activated:Connect(function()
		local d = s.data()
		if not d or renewBtn:GetAttribute("Disabled") then
			return
		end
		local level, prestige = d.clan.level, d.clan.prestige or 0
		oathLevel = level
		clear(oathScroll)
		term(1, "You give up", `Clan Level {level} to 1`)
		local after = Oath.reset(upgrades(d))
		for i, t in Training.TRACKS do
			local rank = upgrades(d)[t.id] or 0
			local kept = after[t.id] or 0
			if rank > kept then
				term(1 + i, t.name, `{rank} to {kept}`)
			end
		end
		term(100, "You keep", "koban, ninjas, gear, maps, looks, Orders")
		local bonus = function(n: number): number
			return math.floor(Oath.kobanBonus(n) * 100 + 0.5)
		end
		term(101, "You gain", `{Oath.marks(level)} Oath Marks. Oaths {prestige} to {prestige + 1}. Koban bonus +{bonus(prestige)}% to +{bonus(prestige + 1)}%`)
		oathShade.Visible = true
	end)
	local function closeOath()
		oathShade.Visible = false
	end
	notNow.Activated:Connect(closeOath)
	oathShade.Activated:Connect(closeOath)
	doRenew.Activated:Connect(function()
		s.request("OathRenew", { oathLevel }, function()
			closeOath()
			s.toast("The Oath is renewed", "reward")
			Ui.audio.play("upgrade")
		end)
	end)

	-- ── TRAINING ──────────────────────────────────────────────────────────────
	local training = scroller(body, "Training")
	training.Size = UDim2.fromScale(1, 1)

	local function renderTraining(d: any)
		clear(training)
		local c = s.compact
		local n, h = Training.CEILING.normal, Training.CEILING.hard
		Ui.text(training, { Name = "Rule", Size = UDim2.new(1, -16, 0, 34), LayoutOrder = 0, TextSize = 14, TextColor3 = T.MUTE, TextWrapped = true, Text = `A ninja seal means your whole team shares the rank. Shared ranks count up to {n} on Normal, {h} on Hard.` })
		local koban = s.koban()
		for i, t in Training.TRACKS do
			local rank = upgrades(d)[t.id] or 0
			local open = Shell.unlocked(d, t.unlock)
			local rowH = if c then 60 else 68
			local row = Ui.new("Frame", { Name = t.id, Size = UDim2.new(1, -12, 0, rowH), BackgroundColor3 = T.PANEL_HI, LayoutOrder = i, Parent = training })
			Ui.corner(row, 8)
			local tile = Ui.new("Frame", { Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(10, (rowH - 40) / 2), BackgroundColor3 = T.PANEL_LO, Parent = row })
			Ui.corner(tile, 8)
			Ui.mark(tile, if open then TRACK_MARK[t.id] or "Pip" else "Lock", 26, if open then T.PAPER else T.GREY, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, T.PANEL_LO)
			if t.group == "field" then -- shared by the team: a seal on the tile, not a word on the name
				local seal = Ui.hanko(tile, 18, "Ninja")
				seal.Name, seal.AnchorPoint, seal.Position = "Team", Vector2.new(0.5, 0.5), UDim2.fromScale(0.95, 0.05)
			end
			Ui.text(row, { Size = UDim2.new(1, -214, 0, 22), Position = UDim2.fromOffset(60, rowH / 2 - 23), Font = Ui.DISPLAY, TextSize = 17, Text = `{t.name}  {rank}`, TextXAlignment = Enum.TextXAlignment.Left })
			Ui.text(row, { Size = UDim2.new(1, -214, 0, 22), Position = UDim2.fromOffset(60, rowH / 2 + 1), RichText = true, TextSize = 14, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = `+{rank}% <font color="#9dff5a">to +{rank + 1}%</font> {t.text}` })
			if not open then
				Ui.text(row, { Size = UDim2.fromOffset(140, 30), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), TextSize = 15, TextColor3 = T.GREY, Text = Shell.lockText(t.unlock) })
				continue
			end
			local cost = trackCost(d, t.id)
			local b = Ui.button(row, "", B.gold[1], B.gold[2], { Name = "Buy", Size = UDim2.fromOffset(140, 52), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0) })
			Ui.koban(b, 20, UDim2.new(0, 12, 0.5, -10)).ZIndex = 4
			Ui.text(b, { Size = UDim2.new(1, -40, 1, 0), Position = UDim2.fromOffset(34, 0), Font = Ui.DISPLAY, TextSize = 18, Text = Shell.commas(cost), ZIndex = 4, TextColor3 = if koban < cost then T.RED else T.WHITE })
			s.enable(b, koban >= cost and not s.busy, "gold")
			b.Activated:Connect(function()
				if b:GetAttribute("Disabled") then
					if not s.busy then
						s.toast(`Short {Shell.commas(cost - koban)} koban`, "error")
					end
					return
				end
				s.request("TrainBuy", { t.id }, function()
					d.upgrades = d.upgrades or {}
					d.upgrades[t.id] = rank + 1
					d.wallet.koban -= cost
					Ui.audio.play("upgrade")
				end)
			end)
		end
	end

	-- ── RANKS ─────────────────────────────────────────────────────────────────
	local ranks = Ui.new("Frame", { Name = "Ranks", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = body })
	local board, scope = Ranks.BOARDS[1].id, "world"
	local boardButtons, scopeButtons = {}, {}
	local boardRow = Ui.strip(ranks, 6, nil, { Name = "Boards" }) -- one per board, then it scrolls
	local boardText = Ui.text(ranks, { Name = "About", Size = UDim2.new(1, -8, 0, 18), Position = UDim2.fromOffset(4, 58), TextSize = 14, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local rankList = scroller(ranks, "List")
	local ownRow = Ui.new("Frame", { Name = "You", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = T.PANEL_HI, Parent = ranks })
	Ui.corner(ownRow, 8)
	Ui.stroke(ownRow, T.PAPER, 2, true)
	local rankNote = s.note(ranks)
	local cache: { [string]: any } = {} -- [board/scope] = { data, at, error }
	local lastAsk = 0
	local renderRanks: () -> ()

	local function ask()
		local key = `{board}/{scope}`
		local hit = cache[key]
		if hit and (hit.pending or os.clock() - hit.at < 10) then
			return
		end
		local entry = { pending = true, at = os.clock(), data = hit and hit.data }
		cache[key] = entry
		local b, sc = board, scope
		task.spawn(function()
			local wait = Ranks.ASK_EVERY + 0.1 - (os.clock() - lastAsk) -- the server's floor
			if wait > 0 then
				task.wait(wait)
			end
			if board ~= b or scope ~= sc then
				cache[key] = hit -- the player has moved on
				return
			end
			lastAsk = os.clock()
			local remote = remotes:WaitForChild("RanksGet", Config.UI.replyTimeout)
			local ok, _, text, reply = false, nil, "No answer", nil
			if remote then
				ok, _, text, reply = remote:InvokeServer(b, sc)
			end
			entry.pending, entry.at = false, os.clock()
			if ok and type(reply) == "table" then
				entry.data, entry.error = reply, nil
			else
				entry.error = text or "No ranks yet"
			end
			if s.sheet.Visible and s.tab == "RANKS" then
				renderRanks()
			end
		end)
	end

	local function rankRow(parent: GuiObject, row: any, order: number)
		local f = Ui.new("Frame", { Size = UDim2.new(1, -12, 0, 44), BackgroundColor3 = T.PANEL_HI, LayoutOrder = order, Parent = parent })
		Ui.corner(f, 8)
		Ui.text(f, { Size = UDim2.fromOffset(48, 44), Position = UDim2.fromOffset(8, 0), Font = Ui.DISPLAY, TextSize = 18, Text = tostring(row.rank or "50+") })
		if row.userId then
			local head = Ui.new("ImageLabel", { Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(62, 4), BackgroundColor3 = T.PANEL_LO, Image = `rbxthumb://type=AvatarHeadShot&id={row.userId}&w=48&h=48`, Parent = f })
			Ui.corner(head, 18)
		end
		-- Oaths are a seal with their count beside the score, never words after the name.
		local oaths = row.oaths or 0
		Ui.text(f, { Name = "Who", Size = UDim2.new(1, if oaths > 0 then -250 else -220, 1, 0), Position = UDim2.fromOffset(106, 0), TextSize = 16, Text = row.name or "Ninja", TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
		if oaths > 0 then
			local seal = Ui.hanko(f, 26)
			seal.Name, seal.AnchorPoint, seal.Position = "Oaths", Vector2.new(1, 0.5), UDim2.new(1, -116, 0.5, 0)
			Ui.text(seal, { Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 15, Text = tostring(oaths), ZIndex = 4 })
		end
		Ui.text(f, { Size = UDim2.fromOffset(100, 44), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Font = Ui.DISPLAY, TextSize = 18, TextColor3 = T.GOLD, Text = Shell.commas(row.score or 0), TextXAlignment = Enum.TextXAlignment.Right })
		return f
	end

	renderRanks = function()
		for id, b in boardButtons do
			b.BackgroundColor3 = if board == id then T.PAPER else T.PANEL_HI
			b.TextColor3 = if board == id then T.INK else T.STEEL
		end
		for id, b in scopeButtons do
			b.BackgroundColor3 = if scope == id then T.PAPER else T.PANEL_HI
			b.TextColor3 = if scope == id then T.INK else T.STEEL
		end
		boardText.Text = Ranks.byId[board].text
		ask()
		local entry = cache[`{board}/{scope}`]
		local data = entry and entry.data
		local rows = data and (data.rows or (data[1] and data)) or {}
		clear(rankList)
		for i, row in rows do
			rankRow(rankList, row, i)
		end
		rankNote.Visible = #rows == 0
		rankNote.Text = if entry and entry.pending then "Loading..." elseif entry and entry.error then entry.error else "No ranks yet"

		clear(ownRow)
		local own = data and data.own
		for _, row in rows do
			if row.userId == player.UserId then
				own = row
			end
		end
		ownRow.Visible = own ~= nil
		if own then
			local inner = rankRow(ownRow, { rank = own.rank, userId = player.UserId, name = "You", score = own.score }, 1)
			inner.Size, inner.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		end
	end

	local function pickButton(parent: Instance, name: string, text: string, fn: () -> ()): TextButton
		local b = Ui.new("TextButton", { Name = name, Text = text, Font = Ui.DISPLAY, TextSize = 16, AutoButtonColor = true, BackgroundColor3 = T.PANEL_HI, TextColor3 = T.STEEL, Parent = parent })
		Ui.corner(b, 8)
		Ui.fitName(b)
		Ui.motion.press(b)
		b.Activated:Connect(function()
			Ui.audio.play("click")
			fn()
			renderRanks()
		end)
		return b
	end
	-- The boards scroll in their own row, so another board needs no new place.
	for i, r in Ranks.BOARDS do
		boardButtons[r.id] = pickButton(boardRow, r.id, string.upper(r.name), function()
			board = r.id
		end)
		boardButtons[r.id].LayoutOrder = i
	end
	for _, sc in SCOPES do
		scopeButtons[sc.id] = pickButton(ranks, sc.id, sc.text, function()
			scope = sc.id
		end)
	end

	-- ── Render ────────────────────────────────────────────────────────────────
	s.onRender = function(tab: string)
		local d = s.data()
		local ready = d ~= nil and d.clan ~= nil
		local lock: string? = nil
		if ready and tab == "TRAINING" and not Shell.unlocked(d, "train_1") then
			lock = "train_1"
		elseif ready and tab == "RANKS" and not Shell.unlocked(d, "ranks") then
			lock = "ranks"
		end
		hall.Visible = ready and tab == "HALL"
		training.Visible = ready and tab == "TRAINING" and not lock
		ranks.Visible = ready and tab == "RANKS" and not lock
		note.Visible = not ready or lock ~= nil
		note.Text = if not ready then "Loading..." elseif lock then `Opens at {Shell.lockText(lock)}` else ""
		if tab ~= "HALL" then
			nameShade.Visible, oathShade.Visible = false, false
		end
		if hall.Visible then
			renderHall(d)
		elseif training.Visible then
			renderTraining(d)
		elseif ranks.Visible then
			renderRanks()
		end
	end

	s.onSize = function(w: number, h: number, c: boolean)
		bw, bh = w, h
		local lw = if c then 260 else 340
		local crestSize = if c then 72 else 130
		crest.Size, crest.Position = UDim2.fromOffset(crestSize, crestSize), UDim2.fromOffset(2, 2)
		crestLevel.TextSize = if c then 30 else 48
		local tx = crestSize + 12
		levelTitle.Size, levelTitle.Position = UDim2.fromOffset(lw - tx, 24), UDim2.fromOffset(tx, if c then 4 else 24)
		xpTrack.Size, xpTrack.Position = UDim2.fromOffset(lw - tx, 10), UDim2.fromOffset(tx, if c then 34 else 62)
		xpText.Size, xpText.Position = UDim2.fromOffset(lw - tx, 18), UDim2.fromOffset(tx, if c then 48 else 80)
		nameBtn.Size, nameBtn.Position = UDim2.fromOffset(lw, 56), UDim2.fromOffset(0, crestSize + 8)
		oathText.Size, oathText.Position = UDim2.fromOffset(lw, 20), UDim2.fromOffset(2, crestSize + 70)
		renewBtn.Size, renewBtn.Position = UDim2.fromOffset(lw, 56), UDim2.fromOffset(0, math.max(crestSize + 94, h - 58))
		hallList.Size, hallList.Position = UDim2.fromOffset(w - lw - 10, h), UDim2.fromOffset(lw + 10, 0)

		local dialogH = (if c then h + 76 else 440) - 16
		nameBox.Size = UDim2.fromOffset(440, dialogH)
		firstList.Position, firstList.Size = UDim2.fromOffset(10, 40), UDim2.fromOffset(205, dialogH - 110)
		secondList.Position, secondList.Size = UDim2.fromOffset(225, 40), UDim2.fromOffset(205, dialogH - 110)
		cancelName.Position, saveName.Position = UDim2.fromOffset(20, dialogH - 64), UDim2.fromOffset(230, dialogH - 64)
		local oh = math.min(dialogH, 340)
		oathBox.Size = UDim2.fromOffset(440, oh)
		oathScroll.Position, oathScroll.Size = UDim2.fromOffset(10, 40), UDim2.fromOffset(420, oh - 110)
		-- The destructive choice on the left, the safe one on the right (ui-system 2.15).
		doRenew.Position, notNow.Position = UDim2.fromOffset(20, oh - 64), UDim2.fromOffset(230, oh - 64)

		local boardW, scopeW = if c then 126 else 150, if c then 94 else 110
		for _, b in boardButtons do
			b.Size = UDim2.fromOffset(boardW, 56)
		end
		-- The boards take what the three scopes on the right leave.
		Ui.fitStrip(boardRow, 0, 0, math.min(#Ranks.BOARDS * (boardW + 6) - 6, w - #SCOPES * (scopeW + 6) - 10), 56)
		for i, sc in SCOPES do
			local b = scopeButtons[sc.id]
			b.Size, b.Position = UDim2.fromOffset(scopeW, 56), UDim2.fromOffset(w - (#SCOPES + 1 - i) * (scopeW + 6) + 6, 0)
		end
		rankList.Position, rankList.Size = UDim2.fromOffset(0, 78), UDim2.fromOffset(w, h - 78 - 48)
	end
	s.onOpen = function()
		s.fetch("ClanGet", {})
	end
	s.onClose = function()
		nameShade.Visible, oathShade.Visible = false, false
		table.clear(cache)
	end
	s.ready()

	-- opts: a tab id.
	function panel.open(tab: string?)
		s.open(tab)
	end
	function panel.close()
		s.close()
	end
	return panel
end

return Panel
