-- The frame the M7 panels share (Orders, Clan, Market): the panels' chrome (header plaque, koban
-- pill, close), a tab row, a body, one server request at a time, reward chips and the coin flight.
-- Regular 940 x 530, compact 730 x up to 396. Every tappable is 56 du tall or more.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Clan = require(ReplicatedStorage.Shared.Clan)
local Config = require(ReplicatedStorage.Shared.Config)
local Recruit = require(ReplicatedStorage.Shared.Recruit)

local Items = require(script.Parent:WaitForChild("Items"))

local Shell = {}

local TIMEOUT = Config.UI.replyTimeout

function Shell.commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- "5h 12m", "3d 4h" or "09:14" for a countdown.
function Shell.left(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s >= 86400 then
		return `{s // 86400}d {s % 86400 // 3600}h`
	elseif s >= 3600 then
		return `{s // 3600}h {s % 3600 // 60}m`
	end
	return string.format("%02d:%02d", s // 60, s % 60)
end

-- The server's clock as its replies give it. Its Studio test hooks move it by whole days, which
-- this client's own clock does not see.
local skew = 0
function Shell.now(): number
	return workspace:GetServerTimeNow() + skew
end
function Shell.setNow(t: any)
	if type(t) == "number" then
		local d = t - workspace:GetServerTimeNow()
		skew = if math.abs(d) < 5 then 0 else d
	end
end

-- The element of today's Calling Scroll: the Orders and the Gift pay its horn.
function Shell.element(): string
	local _, element = Recruit.scrollAt(Shell.now())
	return element
end

-- Unlocks are stored (m7-spec 3.3); the level covers a profile the server has not synced yet.
function Shell.unlocked(data: any, id: string): boolean
	local clan = data and data.clan
	if not clan then
		return false
	end
	local row = Clan.byId[id]
	return (clan.unlocks ~= nil and clan.unlocks[id] == true) or (row ~= nil and (clan.level or 1) >= row.level)
end

function Shell.lockText(id: string): string
	local row = Clan.byId[id]
	return `Clan Level {if row then row.level else "?"}`
end

local BOOST_MARK = { drum = "Rally", wind = "Wind", bell = "Pip" }

-- A reward bundle as small tiles in a row: the caller sets the holder. Tiles sit to the right (or
-- where `align` says); more of them than the holder is wide for scroll, so none is cut off.
function Shell.chips(Ui: any, holder: GuiObject, bundle: any, size: number, align: Enum.HorizontalAlignment?)
	local T = Ui.T.color
	holder:ClearAllChildren()
	local row = Ui.strip(holder, 4, align or Enum.HorizontalAlignment.Right, { Name = "Chips", Position = UDim2.fromOffset(-3, 0), Size = UDim2.new(1, 6, 1, 0) })
	local order = 0
	local function tile(mark: string?, color: Color3, label: string)
		order += 1
		local t = Ui.new("Frame", { Size = UDim2.fromOffset(size, size), BackgroundColor3 = T.INK, LayoutOrder = order, Parent = row })
		Ui.corner(t, 6)
		if mark == "koban" then
			Ui.koban(t, math.floor(size * 0.46), UDim2.new(0.5, -math.floor(size * 0.23), 0, 4))
		elseif mark then
			Ui.mark(t, mark, math.floor(size * 0.5), color, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3) }, T.INK)
		end
		Ui.text(t, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 15), Text = label, TextSize = 13, TextColor3 = color })
	end
	if bundle.koban then
		tile("koban", T.GOLD, Shell.commas(bundle.koban))
	end
	if bundle.clanXp then
		tile("Ninja", Color3.fromRGB(150, 200, 255), `{bundle.clanXp} XP`)
	end
	for id, n in bundle.mats or {} do
		order += 1
		Items.material(Ui, row, id, size, n, { LayoutOrder = order })
	end
	for id, n in bundle.boosts or {} do
		tile(BOOST_MARK[id] or "Pip", Color3.fromRGB(190, 150, 255), `x{n}`)
	end
	for _ in bundle.looks or {} do
		tile("Check", T.PAPER, "LOOK")
	end
	if bundle.rerolls then
		tile("Chain", T.PAPER, `x{bundle.rerolls}`)
	end
end

-- spec: { name, title, mark, art, header?, tabs = { { id, text } } }. The panel fills `body`, then sets
-- `onRender(tab)` and `onSize(w, h, compact)`.
function Shell.build(Ui: any, ProfileView: any, scene: string, spec: any)
	local T = Ui.T.color
	local B = Ui.T.button
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local s: any = { tab = spec.tabs[1].id, busy = false, token = 0, compact = false, hidden = {}, badged = {} }
	s.onRender = function(_tab: string) end
	s.onSize = function(_w: number, _h: number, _compact: boolean) end
	s.onOpen = function() end
	s.onClose = function() end

	local backdrop = Ui.new("TextButton", { Name = `{spec.name}Backdrop`, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Visible = false, Parent = Ui.screen("Backdrop", scene) })
	local sheet = Ui.new("Frame", { Name = spec.name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(940, 530), BackgroundColor3 = T.PANEL, BackgroundTransparency = 0.02, Visible = false, Active = true, ZIndex = 5, Parent = Ui.layer("Panels", scene) })
	Ui.corner(sheet, 14)
	Ui.stroke(sheet, T.LINE, 2, true)
	Ui.panelArt(sheet, "panel_lacquer")
	local header = Ui.header(sheet, spec.title, Ui.T.header[spec.header or "default"], spec.mark, spec.art)
	local close = Ui.seal(sheet, { Position = UDim2.new(1, -8, 0, 4) })
	local pill = Ui.new("Frame", { Name = "Koban", Size = UDim2.fromOffset(120, 32), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -72, 0, 16), BackgroundColor3 = T.INK, Parent = sheet })
	Ui.corner(pill, 16)
	local pillCoin = Ui.koban(pill, 18, UDim2.fromOffset(8, 7))
	local kobanText = Ui.text(pill, { Name = "Amount", Size = UDim2.new(1, -34, 1, 0), Position = UDim2.fromOffset(30, 0), Font = Ui.DISPLAY, TextSize = 17, TextColor3 = T.GOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = "0" })
	local body = Ui.new("Frame", { Name = "Body", BackgroundTransparency = 1, Parent = sheet })
	s.sheet, s.body = sheet, body

	local tabs: { [string]: any } = {}
	local track = Ui.tabTrack(sheet)
	local tabRow = Ui.strip(sheet, 4, nil, { Name = "Tabs", ZIndex = 4 }) -- more tabs than the row holds scroll
	for i, t in spec.tabs do
		local b = Ui.tabButton(sheet, t.id, t.text)
		b.Parent, b.LayoutOrder = tabRow, i
		Ui.tabStyle(b, false)
		local dot = Ui.new("Frame", { Name = "Badge", Size = UDim2.fromOffset(10, 10), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -2, 0.5, -Ui.TAB_H / 2 + 2), BackgroundColor3 = T.SEAL, Visible = false, ZIndex = 5, Parent = b })
		Ui.corner(dot, 5)
		tabs[t.id] = { button = b, dot = dot }
		b.Activated:Connect(function()
			Ui.audio.play("click")
			s.setTab(t.id)
		end)
	end

	function s.data(): any
		return ProfileView.data
	end
	function s.koban(): number
		local d = ProfileView.data
		return d and d.wallet.koban or 0
	end

	local function placeTabs()
		local c = s.compact
		local shown = {}
		for _, t in spec.tabs do
			tabs[t.id].button.Visible = not s.hidden[t.id]
			if not s.hidden[t.id] then
				table.insert(shown, tabs[t.id].button)
			end
		end
		-- Centred on the card, between the title plate and the koban pill with its close seal.
		local sheetW, gap = if c then 730 else 940, if spec.board or c then 4 else 8
		local plate = if spec.board then (if c then 200 else 250) else (if c then 140 else 196)
		local room = 2 * math.min(sheetW / 2 - plate, sheetW / 2 - 198)
		local w = if #shown == 0 then 0 else math.min(if c then 110 else 130, math.floor((room - gap * (#shown - 1)) / #shown))
		local x0 = plate
		if spec.board then -- the same places as the pair on the Ninjas and Recruit panels
			x0, gap = if c then 200 else 256, 4
			w = if c then 104 else 110
		end
		if #shown == 0 then
			Ui.fitTrack(track, x0, 0)
			Ui.fitStrip(tabRow, x0, Ui.TAB_HIT_Y, 0, 56)
			return
		end
		-- Tabs share the row down to 72 wide, then keep that and the row scrolls.
		w = math.clamp(w, 72, if c then 110 else 130)
		local width = #shown * w + gap * math.max(#shown - 1, 0)
		x0 = math.max(x0, math.floor((sheetW - width) / 2)) -- centred while they fit, then held at the plate
		local avail = math.max(sheetW - 198 - x0, 0) -- the pill and the close seal
		local rowW = math.min(width, avail)
		Ui.fitTrack(track, x0, rowW)
		Ui.fitStrip(tabRow, x0, Ui.TAB_HIT_Y, rowW, 56)
		;(tabRow:FindFirstChildOfClass("UIListLayout") :: UIListLayout).Padding = UDim.new(0, gap)
		for _, b in shown do
			b.Size = UDim2.fromOffset(w, 56)
		end
	end

	-- Tabs with nothing behind them are hidden (the Market's PASSES and BOOSTS).
	function s.setHidden(id: string, hidden: boolean)
		if (s.hidden[id] == true) ~= hidden then
			s.hidden[id] = if hidden then true else nil
			placeTabs()
		end
	end
	function s.badge(id: string, on: boolean)
		tabs[id].dot.Visible = on
	end

	function s.render()
		if s.hidden[s.tab] then
			for _, t in spec.tabs do
				if not s.hidden[t.id] then
					s.tab = t.id
					break
				end
			end
		end
		for id, t in tabs do
			local on = s.tab == id
			Ui.tabStyle(t.button, on)
		end
		Ui.motion.count(kobanText, s.koban(), Shell.commas, pillCoin)
		if s.data() then
			s.onRender(s.tab)
		end
	end

	function s.setTab(id: string)
		s.tab = id
		s.render()
	end

	function s.toast(message: string, kind: string)
		s.lastToast = message
		Ui.toast(message, kind)
	end

	-- A button that reads as off when `on` is false. `kind` is a Tokens.button name.
	function s.enable(b: TextButton, on: boolean, kind: string)
		local c = if on then B[kind] else B[kind .. "Off"] or B.inkOff
		Ui.setButtonColors(b, c[1], c[2])
		b:SetAttribute("Disabled", not on)
		b:SetAttribute("Sfx", if on then "click" else "invalid")
	end

	-- One request at a time; an answer after the timeout is ignored (the sync still arrives).
	-- done(data) runs on ok. Refusal texts come from the server.
	function s.request(name: string, args: { any }, done: (any) -> (), failed: ((string?) -> ())?)
		if s.busy then
			return
		end
		s.busy = true
		s.token += 1
		local token = s.token
		s.render()
		task.delay(TIMEOUT, function()
			if s.busy and s.token == token then
				s.busy = false
				s.toast("No answer. Try again.", "error")
				s.render()
			end
		end)
		task.spawn(function()
			local remote = remotes:WaitForChild(name, TIMEOUT)
			if not remote then
				return -- the timeout above says so
			end
			local ok, code, text, reply = remote:InvokeServer(table.unpack(args))
			if s.token ~= token or not s.busy then
				return
			end
			s.busy = false
			if ok then
				done(reply)
			else
				s.toast(text or code or "Not right now", "error")
				Ui.audio.play("invalid")
				if failed then
					failed(code)
				end
			end
			s.render()
		end)
	end

	-- A read with no spinner (OrdersGet, MarketGet): the sync or the reply redraws.
	function s.fetch(name: string, args: { any }, done: ((any) -> ())?)
		task.spawn(function()
			local remote = remotes:WaitForChild(name, TIMEOUT)
			if not remote then
				return
			end
			local ok, _, _, reply = remote:InvokeServer(table.unpack(args))
			if ok and done then
				done(reply)
			end
			if sheet.Visible then
				s.render()
			end
		end)
	end

	-- A button's middle on screen. Taken before a request: the answer may rebuild the list.
	function s.centre(o: GuiObject): Vector2
		return o.AbsolutePosition + o.AbsoluteSize / 2
	end

	-- Six coins from that point to the pill, 40 ms apart (ui-system 2.14). Reduce motion: none.
	function s.fly(from: Vector2)
		if Ui.reducedMotion() then
			return
		end
		local k = Ui.scale()
		local a = (from - sheet.AbsolutePosition) / k
		local b = (pillCoin.AbsolutePosition + pillCoin.AbsoluteSize / 2 - sheet.AbsolutePosition) / k
		for i = 1, 6 do
			task.delay((i - 1) * 0.04, function()
				local coin = Ui.koban(sheet, 16, UDim2.fromOffset(a.X, a.Y))
				coin.AnchorPoint = Vector2.new(0.5, 0.5)
				coin.ZIndex = 30
				local t = TweenService:Create(coin, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(b.X, b.Y) })
				t.Completed:Once(function()
					coin:Destroy()
				end)
				t:Play()
			end)
		end
	end

	-- One centred line for a locked or empty tab.
	function s.note(parent: GuiObject): TextLabel
		return Ui.text(parent, { Name = "Note", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.new(1, -40, 0, 60), Text = "", TextSize = 20, TextWrapped = true, TextColor3 = T.MUTE, Visible = false })
	end

	local function layout()
		local c = Ui.compact()
		s.compact = c
		local w, h = 940, 530
		if c then
			w, h = 730, Ui.panelHeight(sheet.Parent :: GuiObject, 396)
		end
		sheet.Size = UDim2.fromOffset(w, h)
		-- A board's plate is wider, for its longer name.
		Ui.headerFit(header, if spec.board then (if c then 200 else 250) else (if c then 140 else 196), c)
		placeTabs()
		local bx = if c then 8 else 16
		body.Position, body.Size = UDim2.fromOffset(bx, 68), UDim2.fromOffset(w - 2 * bx, h - 68 - bx)
		s.onSize(w - 2 * bx, h - 68 - bx, c)
		if sheet.Visible then
			s.render()
		end
	end
	Ui.onLayout(layout)
	;(sheet.Parent :: GuiObject):GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	-- The panel calls this once, after it has set onRender and onSize.
	s.ready = layout

	ProfileView.changed:Connect(function()
		if sheet.Visible then
			s.render()
		end
	end)

	function s.isOpen(): boolean
		return Ui.panelOpen(sheet)
	end
	function s.open(tab: string?)
		if tab and not s.hidden[tab] then
			s.tab = tab
		end
		Ui.showPanel(sheet, { backdrop = backdrop, scene = scene, home = UDim2.fromScale(0.5, 0.5), render = s.render })
		s.onOpen()
	end
	function s.close()
		s.onClose()
		Ui.hidePanel(sheet)
	end
	close.Activated:Connect(s.close)
	backdrop.Activated:Connect(s.close)

	return s
end

return Shell
