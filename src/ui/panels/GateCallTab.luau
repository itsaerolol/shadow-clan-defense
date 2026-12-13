-- The gate side of RECRUIT (gate-system-spec 10.4): the calling scroll with the featured gate,
-- the sixteen that answer, the oath card, ODDS, CALL 1 and CALL 5. A player who may not use paid
-- random items gets no calls: they pick a named gate at a fixed price (9.5). The server has
-- rolled and granted before anything plays here.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GateDraft = require(ReplicatedStorage.Shared.GateDraft)
local GateRoster = require(ReplicatedStorage.Shared.GateRoster)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Shell = require(script.Parent.Parent:WaitForChild("kit"):WaitForChild("Shell"))
local GatePortrait = require(script.Parent.Parent:WaitForChild("kit"):WaitForChild("GatePortrait"))

local GateCallTab = {}

-- go: { ninjas() (the ninja side of RECRUIT), gates(gateId?) (the gate screen) }.
function GateCallTab.build(Ui: any, ProfileView: any, scene: string, OddsSheet: any, RevealModule: any, go: any)
	local T = Ui.T.color
	local B = Ui.T.button
	local panel = {}
	local s = Shell.build(Ui, ProfileView, scene, {
		name = "GateCall", board = true, title = Strings["recruit.title"], mark = "Gate", header = "recruit",
		tabs = { { id = "NINJAS", text = Strings["gates.ninjas"] }, { id = "GATES", text = Strings["gates.title"] } },
	})
	s.tab = "GATES"
	panel.shell = s
	local st = { state = nil :: any, pending = nil :: any, offset = 0, pick = nil :: string?, shown = "" }
	local odds = OddsSheet.build(Ui, scene, "gates")

	local function ownedOf(gateId: string): any
		local d = ProfileView.data
		for _, x in (d and d.gates and d.gates.owned or {}) do
			if x.id == gateId then
				return x
			end
		end
		return nil
	end

	local loading = s.note(s.body)
	loading.Text = Strings["gates.loading"]

	-- ── Calling scroll ────────────────────────────────────────────────────────
	local scroll = Ui.new("Frame", { Name = "Scroll", BackgroundColor3 = T.PAPER, Parent = s.body })
	Ui.corner(scroll, 6)
	Ui.panelArt(scroll, "panel_paper")
	local art = Ui.new("Frame", { Name = "Portrait", BackgroundColor3 = T.PANEL, Parent = scroll })
	Ui.corner(art, 8)
	local function paperText(name: string, size: number): TextLabel
		return Ui.text(scroll, { Name = name, Text = "", TextSize = size, TextColor3 = T.INK, NoStroke = true, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
	end
	local fName = paperText("Name", 22)
	fName.Font = Ui.DISPLAY
	local fMeta = paperText("Meta", 14)
	local fNote = paperText("Note", 13)
	local timer = paperText("Timer", 13)

	-- ── The pool ──────────────────────────────────────────────────────────────
	local pool = Ui.new("ScrollingFrame", { Name = "Pool", BackgroundColor3 = T.PANEL_LO, BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(), Parent = s.body })
	Ui.corner(pool, 8)
	local poolGrid = Ui.new("UIGridLayout", { CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = pool })
	Ui.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), Parent = pool })
	local minis: { [string]: any } = {}
	for i, row in GateRoster.POOL do
		local tone = Ui.T.element[row.element]
		local c = Ui.new("TextButton", { Name = row.id, Text = "", AutoButtonColor = true, BackgroundColor3 = Ui.WHITE, ClipsDescendants = true, LayoutOrder = i, Parent = pool })
		Ui.corner(c, 8)
		Ui.gradient(c, tone.dark, T.PANEL, 90)
		local edge = Ui.stroke(c, tone.bright, 2, true)
		local holder = Ui.new("Frame", { Name = "Art", Size = UDim2.new(1, 0, 1, -14), BackgroundTransparency = 1, Parent = c })
		local label = Ui.text(c, { Name = "Label", TextSize = 13, TextColor3 = Ui.RARITY[row.rarity], Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 1, -15), ZIndex = 3 })
		Ui.motion.press(c)
		minis[row.id] = { button = c, edge = edge, holder = holder, label = label, locked = nil }
		c.Activated:Connect(function()
			Ui.audio.play("click")
			panel.tapMini(row.id)
		end)
	end

	-- ── Oath card ─────────────────────────────────────────────────────────────
	local oath = Ui.new("Frame", { Name = "Oath", BackgroundColor3 = T.PANEL_LO, Parent = s.body })
	Ui.corner(oath, 8)
	local stamps = {}
	for i = 1, GateDraft.OATH_SIZE do
		local f = Ui.new("Frame", { Name = `Stamp{i}`, BackgroundColor3 = T.PANEL_HI, Parent = oath })
		Ui.corner(f, 20)
		stamps[i] = { frame = f, stroke = Ui.stroke(f, T.LINE, 2, true) }
	end
	local oathCount = Ui.text(oath, { Name = "Count", Font = Ui.DISPLAY, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right, Text = "" })
	local oathText = Ui.text(oath, { Name = "Rule", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local track = Ui.new("Frame", { Name = "LegendTrack", BackgroundColor3 = Color3.fromRGB(40, 40, 46), Parent = oath })
	Ui.corner(track, 4)
	local fill = Ui.new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.RARITY.Legendary, Parent = track })
	Ui.corner(fill, 4)
	local legend = Ui.text(oath, { Name = "Legend", TextSize = 13, TextColor3 = Ui.RARITY.Legendary, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })

	-- ── Buttons ───────────────────────────────────────────────────────────────
	local oddsBtn = Ui.button(s.body, "ODDS", B.indigo[1], B.indigo[2], { Name = "OddsButton", TextSize = 18 })
	local call1 = Ui.button(s.body, "CALL 1", B.gold[1], B.gold[2], { Name = "Call1", TextSize = 19 })
	local call5 = Ui.button(s.body, "CALL 5", B.gold[1], B.gold[2], { Name = "Call5", TextSize = 19 })
	local choose = Ui.button(s.body, Strings["gates.choose"], B.gold[1], B.gold[2], { Name = "Choose", TextSize = 19 })
	local why = Ui.text(s.body, { Name = "Why", TextSize = 13, TextColor3 = T.RED, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Right, Text = "" })

	-- ── Calls ─────────────────────────────────────────────────────────────────
	local function setState(state: any)
		if type(state) ~= "table" then
			return
		end
		st.state, st.pending = state, nil
		st.offset = (state.now or os.time()) - os.time()
		if odds.isOpen() then
			odds.render(state)
		end
		s.render()
	end
	function panel.refresh()
		s.fetch("GateCallGet", {}, setState)
	end

	-- The reveal's hooks (RecruitReveal's panel contract): the oath card moves at the stamp beat.
	function panel.releaseHeld()
		if st.pending then
			setState(st.pending)
		end
	end
	function panel.spendKoban() end

	local kit = { name = "GateReveal", price = GateDraft.PRICE, addText = Strings["gates.add"], viewText = Strings["gates.title"] }
	function kit.idOf(r: any): string
		return r.gateId
	end
	function kit.nameOf(id: string): string
		local row = GateRoster.get(id)
		return row and row.name or id
	end
	function kit.element(id: string): string?
		local row = GateRoster.get(id)
		return row and row.element
	end
	function kit.portrait(parent: Instance, id: string, props: any): ViewportFrame
		return GatePortrait.new(parent, id, props)
	end
	function kit.canAdd(): boolean
		local d = ProfileView.data
		return d ~= nil and d.gates ~= nil and table.find(d.gates.rack, "") ~= nil
	end
	function kit.add(id: string, results: { any }, hide: () -> (), close: () -> ())
		local d = ProfileView.data
		local uid
		for _, r in results do
			if r.gateId == id then
				uid = r.uid
			end
		end
		local free = d and d.gates and table.find(d.gates.rack, "")
		if not uid or not free then
			return
		end
		local rack = table.clone(d.gates.rack)
		rack[free] = uid
		hide()
		s.request("GateRackSet", { rack }, function(reply)
			if reply then
				d.gates.rack = reply.rack
			end
			Ui.audio.play("squad.add")
			Ui.toast(`{kit.nameOf(id)} is on the rack`, "info")
			close()
		end)
	end
	function kit.view(id: string)
		panel.close()
		go.gates(id)
	end
	local reveal = RevealModule.build(Ui, ProfileView, scene, panel, kit)
	panel.revealer = reveal

	-- The profile takes what the reply says at once, so the pill and the rack do not wait for the sync.
	local function take(reply: any)
		local d = ProfileView.data
		if not d or not d.gates then
			return
		end
		d.wallet.koban = reply.wallet or d.wallet.koban
		for _, r in reply.results do
			local x = d.gates.owned[r.uid]
			if x then
				x.stars, x.copies = r.stars, r.copies
			else
				d.gates.owned[r.uid] = { id = r.gateId, grade = 1, stars = r.stars, copies = r.copies, got = workspace:GetServerTimeNow() }
			end
		end
	end

	function panel.call(count: number)
		local state = st.state
		if s.busy or not state or state.restricted then
			return
		end
		if s.koban() < GateDraft.PRICE[count] then
			s.toast(string.format(Strings["code.NO_KOBAN"], GateDraft.PRICE[count]), "error")
			return
		end
		s.request("GateCall", { state.scrollId, count }, function(reply)
			take(reply)
			st.pending = reply.state
			reveal.play(reply, count)
		end, function()
			panel.refresh()
		end)
	end

	local function chooseGate()
		local row = st.pick and GateRoster.get(st.pick)
		if not row or not st.state then
			return
		end
		s.request("GateChoose", { row.id }, function(reply)
			take(reply)
			reveal.play(reply, 1)
		end, function()
			panel.refresh()
		end)
	end

	function panel.tapMini(gateId: string)
		if st.state and st.state.restricted then
			st.pick = gateId
			s.render()
		else
			panel.close()
			go.gates(gateId)
		end
	end

	function panel.openOdds()
		if st.state and not st.state.restricted then
			odds.open(st.state)
		end
	end

	call1.Activated:Connect(function()
		panel.call(1)
	end)
	call5.Activated:Connect(function()
		panel.call(5)
	end)
	choose.Activated:Connect(chooseGate)
	oddsBtn.Activated:Connect(panel.openOdds)

	-- ── Render ────────────────────────────────────────────────────────────────
	local function place(w: number, h: number, compact: boolean, restricted: boolean)
		local bw, btnY = if compact then 150 else 220, h - 56
		local left = if compact then 220 else 300
		local top = h - 62
		scroll.Position, scroll.Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(left, top)
		local ph = math.max(60, top - 108)
		art.Position, art.Size = UDim2.fromOffset(10, 10), UDim2.fromOffset(left - 20, ph)
		fName.Position, fName.Size = UDim2.fromOffset(12, ph + 14), UDim2.fromOffset(left - 24, 26)
		fMeta.Position, fMeta.Size = UDim2.fromOffset(12, ph + 40), UDim2.fromOffset(left - 24, 18)
		fNote.Position, fNote.Size = UDim2.fromOffset(12, ph + 60), UDim2.fromOffset(left - 24, 18)
		timer.Position, timer.Size = UDim2.fromOffset(12, ph + 80), UDim2.fromOffset(left - 24, 18)

		local px = left + (if compact then 8 else 16)
		local pw = w - px
		local one = compact and not restricted
		local poolH = if restricted then top else (if compact then 88 else 228)
		pool.Position, pool.Size = UDim2.fromOffset(px, 0), UDim2.fromOffset(pw, poolH)
		pool.ScrollingDirection = if one then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y
		pool.AutomaticCanvasSize = if one then Enum.AutomaticSize.X else Enum.AutomaticSize.Y
		poolGrid.FillDirection = if one then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal
		poolGrid.FillDirectionMaxCells = if one then 1 else 0
		poolGrid.CellSize = if compact then UDim2.fromOffset(62, 76) else UDim2.fromOffset(if restricted then 104 else 64, if restricted then 108 else 100)

		local oy = poolH + 8
		oath.Position, oath.Size = UDim2.fromOffset(px, oy), UDim2.fromOffset(pw, top - oy)
		local d = if compact then 28 else 40
		-- A meter, not targets: a longer oath draws the stamps closer, never past the count.
		local pitch = math.min(if compact then 34 else 46, (pw - 122 - d) // math.max(1, #stamps - 1))
		for i, x in stamps do
			x.frame.Size, x.frame.Position = UDim2.fromOffset(d, d), UDim2.fromOffset(10 + (i - 1) * pitch, 8)
		end
		oathCount.Position, oathCount.Size = UDim2.fromOffset(pw - 112, 8), UDim2.fromOffset(100, d)
		oathText.Position, oathText.Size = UDim2.fromOffset(10, d + 14), UDim2.fromOffset(pw - 20, 18)
		track.Position, track.Size = UDim2.fromOffset(10, d + 38), UDim2.fromOffset(pw - 20, 8)
		legend.Position, legend.Size = UDim2.fromOffset(10, d + 48), UDim2.fromOffset(pw - 20, 16)

		oddsBtn.Position, oddsBtn.Size = UDim2.fromOffset(0, btnY), UDim2.fromOffset(if compact then 110 else 130, 56)
		call1.Position, call1.Size = UDim2.fromOffset(w - 2 * bw - 8, btnY), UDim2.fromOffset(bw, 56)
		call5.Position, call5.Size = UDim2.fromOffset(w - bw, btnY), UDim2.fromOffset(bw, 56)
		choose.Position, choose.Size = UDim2.fromOffset(w - bw, btnY), UDim2.fromOffset(bw, 56)
		local wx = if compact then 118 else 146
		why.Position = UDim2.fromOffset(wx, btnY)
		why.Size = UDim2.fromOffset((if restricted then w - bw else w - 2 * bw - 8) - wx - 10, 56)
	end

	local size = { w = 908, h = 446, compact = false }

	local function renderScroll(state: any)
		local id = st.pick or (state.featured and state.featured.legendary)
		local row = id and GateRoster.get(id)
		if not row then
			return
		end
		if st.shown ~= row.id then
			st.shown = row.id
			art:ClearAllChildren()
			Ui.corner(art, 8)
			GatePortrait.new(art, row.id)
		end
		fName.Text = row.name
		fMeta.Text = `{string.rep("◆", Rarity.rank[row.rarity])} {Strings[`rarity.{row.rarity}`]} . {row.element}`
		if state.restricted then
			local x = ownedOf(row.id)
			fNote.Text = if x then "Owned: one more copy" else row.role
		else
			local epic = state.featured.epic and GateRoster.get(state.featured.epic)
			fNote.Text = if epic then string.format(Strings["gates.alsoEpic"], epic.name) else ""
		end
	end

	local function setCall(b: TextButton, count: number)
		local price = GateDraft.PRICE[count]
		b.Text = `CALL {count}   {price}`
		s.enable(b, s.koban() >= price and not s.busy, "gold")
	end

	s.onRender = function(_tab: string)
		local state = st.state
		local ready = state ~= nil
		loading.Visible = not ready
		scroll.Visible, pool.Visible, oddsBtn.Visible = ready, ready, ready
		if not ready then
			oath.Visible, call1.Visible, call5.Visible, choose.Visible = false, false, false, false
			why.Text = ""
			return
		end
		local restricted = state.restricted == true
		place(size.w, size.h, size.compact, restricted)
		oath.Visible, call1.Visible, call5.Visible = not restricted, not restricted, not restricted
		renderScroll(state)

		for _, row in GateRoster.POOL do
			local m = minis[row.id]
			local x = ownedOf(row.id)
			local locked = x == nil and not restricted
			if m.locked ~= locked then
				m.locked = locked
				m.holder:ClearAllChildren()
				GatePortrait.new(m.holder, row.id, nil, locked)
			end
			m.label.Text = if restricted then Shell.commas(state.fixed[row.rarity]) else string.rep("◆", Rarity.rank[row.rarity])
			m.edge.Thickness = if st.pick == row.id then 4 else 2
		end

		local row = st.pick and GateRoster.get(st.pick)
		choose.Visible = restricted and row ~= nil
		if restricted then
			if row then
				local price = state.fixed[row.rarity]
				choose.Text = `{Strings["gates.choose"]}   {Shell.commas(price)}`
				s.enable(choose, s.koban() >= price and not s.busy, "gold")
			end
			s.enable(oddsBtn, false, "indigo")
			why.Text = if row then Strings["gates.restricted"] else `{Strings["gates.restricted"]}. {Strings["gates.pick"]}.`
			return
		end

		s.enable(oddsBtn, true, "indigo")
		setCall(call1, 1)
		setCall(call5, 5)
		local p = state.pity
		for i, x in stamps do
			local on = i <= p.oath
			x.frame.BackgroundColor3 = if on then T.SEAL else T.PANEL_HI
			x.stroke.Color = if on then T.PAPER else T.LINE
		end
		oathCount.Text = `{p.oath} / {state.oathSize}`
		oathText.Text = if state.next == "oath" then "Next call: EPIC or better" elseif state.next == "legend" then "Next call: LEGENDARY" else Strings["gates.oath"]
		fill.Size = UDim2.fromScale(math.clamp(p.legend / state.legendSize, 0, 1), 1)
		legend.Text = string.format(Strings["gates.legend"], p.legend, state.legendSize)
		local price = if s.koban() < GateDraft.PRICE[1] then GateDraft.PRICE[1] elseif s.koban() < GateDraft.PRICE[5] then GateDraft.PRICE[5] else nil
		why.Text = if price then string.format(Strings["code.NO_KOBAN"], price) else ""
	end

	s.onSize = function(w: number, h: number, compact: boolean)
		size.w, size.h, size.compact = w, h, compact
		place(w, h, compact, st.state ~= nil and st.state.restricted == true)
	end
	s.onClose = function()
		reveal.close()
		odds.close()
	end
	s.ready()

	-- The timer, and a refresh when the scroll changes while the panel is open.
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 or not s.sheet.Visible or not st.state then
			return
		end
		acc = 0
		local left = st.state.endsAt - (os.time() + st.offset)
		timer.Text = string.format(Strings["recruit.changes"], Shell.left(left))
		if left <= 0 and not s.busy then
			st.state.endsAt = os.time() + st.offset + 5 -- one refresh, not one per tick
			panel.refresh()
		end
	end)

	local baseSetTab = s.setTab
	function s.setTab(id: string)
		if id == "NINJAS" then
			panel.close()
			Ui.gateSide.recruit = false
			go.ninjas()
			return
		end
		baseSetTab(id)
	end

	function panel.open()
		Ui.gateSide = Ui.gateSide or {}
		Ui.gateSide.recruit = true -- the RECRUIT tile comes back to this side
		s.open("GATES")
		panel.refresh()
	end
	function panel.close()
		s.close()
	end
	function panel.isOpen(): boolean
		return s.isOpen()
	end
	return panel
end

return GateCallTab
