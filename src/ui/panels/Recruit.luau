-- RECRUIT (m5-spec 6, 9; ui-system 4.7): the Calling Scroll with the featured Legendary, all 16
-- in ALSO ANSWERING, the Oath Card with the Legend Oath bar, ODDS, CALL 1 and CALL 5. The panel
-- draws from RecruitGet and each call's reply; the result is final on the server before any
-- animation. A late call for an old scroll gets STALE_SCROLL and a refresh. A player restricted
-- from paid random items gets no calls: they pick a ninja and CHOOSE it at a fixed price (MON-4).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Units = require(ReplicatedStorage.Shared.Units)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Recruit = require(ReplicatedStorage.Shared.Recruit)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Shell = require(script.Parent.Parent:WaitForChild("kit"):WaitForChild("Shell"))
local GateTabs = require(script.Parent.Parent:WaitForChild("kit"):WaitForChild("GateTabs"))

local RecruitPanel = {}

local TIMEOUT = require(ReplicatedStorage.Shared.Config).UI.replyTimeout

local function clock(s: number): string
	s = math.max(0, math.floor(s))
	return string.format("%02d:%02d:%02d", s // 3600, (s % 3600) // 60, s % 60)
end

function RecruitPanel.build(Ui: any, ProfileView: any, scene: string, OddsSheet: any, RevealModule: any)
	local T = Ui.T.color
	local B = Ui.T.button
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local panel = {}
	-- holdPity, holdNext, holdKoban: what the Oath Card and pill show until the reveal's beats.
	local st = { state = nil :: any, offset = 0, busy = false, token = 0, lastNext = "", holdPity = nil :: any, holdNext = nil :: string?, holdKoban = nil :: number?, pick = nil :: string? }
	local relayout: () -> () -- set with the layout below; the restricted screen is laid out differently
	local odds = OddsSheet.build(Ui, scene)
	panel.odds = odds

	-- ── Frame and header ──────────────────────────────────────────────────────
	local backdrop = Ui.new("TextButton", { Name = "RecruitBackdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Visible = false, Parent = Ui.screen("Backdrop", scene) })
	local sheet = Ui.new("Frame", { Name = "Recruit", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(940, 530), BackgroundColor3 = T.PANEL, BackgroundTransparency = 0.02, Visible = false, Parent = Ui.layer("Panels", scene) })
	Ui.corner(sheet, 14)
	Ui.stroke(sheet, T.LINE, 2, true)
	Ui.panelArt(sheet, "panel_lacquer")
	local header = Ui.header(sheet, Strings["recruit.title"], Ui.T.header.recruit, "Pip", "belt_recruit")
	local placeSides = GateTabs.build(Ui, sheet, function()
		local gates = Ui.panels and Ui.panels.gateCalls
		if gates then
			panel.close()
			gates.open()
		end
	end)
	local timer = Ui.text(sheet, { Name = "Timer", Text = "", TextSize = 15, TextColor3 = T.MUTE, Size = UDim2.fromOffset(220, 20), AnchorPoint = Vector2.new(1, 0), TextXAlignment = Enum.TextXAlignment.Center })
	local pill = Ui.new("Frame", { Name = "Koban", Size = UDim2.fromOffset(140, 34), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = T.INK, Parent = sheet })
	Ui.corner(pill, 17)
	Ui.koban(pill, 18, UDim2.fromOffset(8, 8))
	local kobanText = Ui.text(pill, { Name = "Text", Size = UDim2.new(1, -36, 1, 0), Position = UDim2.fromOffset(32, 0), Font = Ui.DISPLAY, TextSize = 17, Text = "0", TextXAlignment = Enum.TextXAlignment.Left })
	local close = Ui.seal(sheet, { Position = UDim2.new(1, -8, 0, 4) })

	-- ── Calling Scroll ────────────────────────────────────────────────────────
	local scroll = Ui.new("Frame", { Name = "Scroll", BackgroundColor3 = T.PAPER, Parent = sheet })
	Ui.corner(scroll, 6)
	Ui.panelArt(scroll, "panel_paper") -- the wanted scroll (ui-system 4.7)
	local rodTop = Ui.new("Frame", { Name = "RodTop", Size = UDim2.new(1, 16, 0, 10), Position = UDim2.fromOffset(-8, -5), BackgroundColor3 = Color3.fromRGB(70, 46, 30), Parent = scroll })
	Ui.corner(rodTop, 5)
	local rodBottom = Ui.new("Frame", { Name = "RodBottom", Size = UDim2.new(1, 16, 0, 10), Position = UDim2.new(0, -8, 1, -5), BackgroundColor3 = Color3.fromRGB(70, 46, 30), Parent = scroll })
	Ui.corner(rodBottom, 5)
	local sPortraitFrame = Ui.new("Frame", { Name = "Portrait", BackgroundColor3 = Ui.WHITE, ClipsDescendants = true, Parent = scroll })
	Ui.corner(sPortraitFrame, 8)
	local sGrad = Ui.gradient(sPortraitFrame, T.PANEL_HI, T.PANEL, 90)
	local sName = Ui.fitName(Ui.text(scroll, { Name = "Name", Text = "", Font = Ui.DISPLAY, TextSize = 26, TextColor3 = T.INK, NoStroke = true, TextXAlignment = Enum.TextXAlignment.Left }), 14)
	local sMeta = Ui.new("Frame", { Name = "Meta", BackgroundTransparency = 1, Parent = scroll })
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3), VerticalAlignment = Enum.VerticalAlignment.Center, Parent = sMeta })
	local sRarity = Ui.text(scroll, { Name = "Rarity", Text = "LEGENDARY", Font = Ui.DISPLAY, TextSize = 17, TextColor3 = Ui.RARITY.Legendary, TextXAlignment = Enum.TextXAlignment.Right })
	local rs = sRarity:FindFirstChildOfClass("UIStroke")
	if rs then
		rs.Color, rs.Thickness = T.INK, 1.6
	end
	local sFlavour = Ui.text(scroll, { Name = "Flavour", Text = "", TextSize = 14, TextColor3 = T.INK, NoStroke = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
	local sEpic = Ui.fitName(Ui.text(scroll, { Name = "Epic", Text = "", TextSize = 13, TextColor3 = Color3.fromRGB(90, 70, 110), NoStroke = true, TextXAlignment = Enum.TextXAlignment.Left }), 10)
	local sOwned = Ui.new("Frame", { Name = "Owned", Size = UDim2.fromOffset(84, 26), BackgroundColor3 = T.PAPER, Visible = false, ZIndex = 3, Parent = scroll })
	Ui.corner(sOwned, 6)
	Ui.stroke(sOwned, T.SEAL, 2, true)
	local sOwnedText = Ui.text(sOwned, { Size = UDim2.fromScale(1, 1), Text = "", Font = Ui.DISPLAY, TextSize = 14, TextColor3 = T.SEAL, NoStroke = true, ZIndex = 4 })
	local sPortrait: ViewportFrame? = nil

	-- ── ALSO ANSWERING: all 16 ────────────────────────────────────────────────
	local pool = Ui.new("Frame", { Name = "Pool", BackgroundColor3 = T.PANEL_LO, Parent = sheet })
	Ui.corner(pool, 8)
	local poolTitle = Ui.text(pool, { Name = "Title", Text = "ALSO ANSWERING", Font = Ui.DISPLAY, TextSize = 15, TextColor3 = T.MUTE, Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 4), TextXAlignment = Enum.TextXAlignment.Left })
	local poolList = Ui.new("ScrollingFrame", { Name = "Cards", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, Parent = pool })
	local poolGrid = Ui.new("UIGridLayout", { CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = poolList })
	local minis: { [string]: any } = {}

	-- ── Oath Card ─────────────────────────────────────────────────────────────
	local oath = Ui.new("Frame", { Name = "Oath", BackgroundColor3 = T.PANEL_LO, Parent = sheet })
	Ui.corner(oath, 8)
	local oathScale = Ui.new("UIScale", { Parent = oath })
	local stampRow = Ui.new("Frame", { Name = "Stamps", BackgroundTransparency = 1, Parent = oath })
	local stamps = {}
	for i = 1, Recruit.OATH_SIZE do
		local s = Ui.new("Frame", { Name = `Stamp{i}`, BackgroundColor3 = T.PANEL_HI, Parent = stampRow })
		Ui.corner(s, 20)
		local stroke = Ui.stroke(s, T.LINE, 2, true)
		stamps[i] = { frame = s, stroke = stroke }
	end
	-- The stamps are a meter, not targets: a longer oath draws them closer, never past the count.
	local function stampPitch(wide: number, d: number, room: number): number
		return math.min(wide, (room - d) // math.max(1, #stamps - 1))
	end
	local oathCount = Ui.text(oath, { Name = "Count", Text = `0 / {Recruit.OATH_SIZE}`, Font = Ui.DISPLAY, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right })
	local oathText = Ui.text(oath, { Name = "Rule", Text = Strings["recruit.oath"], TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left })
	local legendTrack = Ui.new("Frame", { Name = "LegendTrack", BackgroundColor3 = Color3.fromRGB(40, 40, 46), Parent = oath })
	Ui.corner(legendTrack, 4)
	local legendFill = Ui.new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.RARITY.Legendary, Parent = legendTrack })
	Ui.corner(legendFill, 4)
	local legendText = Ui.text(oath, { Name = "Legend", Text = "", TextSize = 13, TextColor3 = Ui.RARITY.Legendary, TextXAlignment = Enum.TextXAlignment.Left })

	-- ── Buttons ───────────────────────────────────────────────────────────────
	local oddsBtn = Ui.button(sheet, "ODDS", B.indigo[1], B.indigo[2], { Name = "OddsButton", TextSize = 18 })
	local call1 = Ui.button(sheet, "CALL 1   100", B.gold[1], B.gold[2], { Name = "Call1", TextSize = 20 })
	local call5 = Ui.button(sheet, "CALL 5   450", B.gold[1], B.gold[2], { Name = "Call5", TextSize = 20 })
	local firstTag = Ui.new("Frame", { Name = "FirstTag", Size = UDim2.fromOffset(150, 22), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 4), Rotation = -3, BackgroundColor3 = T.SEAL, Visible = false, ZIndex = 5, Parent = call1 })
	Ui.corner(firstTag, 6)
	Ui.text(firstTag, { Size = UDim2.fromScale(1, 1), Text = Strings["recruit.firstTag"], Font = Ui.DISPLAY, TextSize = 13, ZIndex = 6 })
	local choose = Ui.button(sheet, Strings["gates.choose"], B.gold[1], B.gold[2], { Name = "Choose", TextSize = 20 })
	choose.Visible = false
	local why = Ui.text(sheet, { Name = "Why", Text = "", TextSize = 13, TextColor3 = T.RED, TextXAlignment = Enum.TextXAlignment.Right })

	-- ── Helpers ───────────────────────────────────────────────────────────────
	local function koban(): number
		return player:GetAttribute("Koban") or (ProfileView.data and ProfileView.data.wallet.koban) or 0
	end
	local function ownedOf(unitId: string): any
		local d = ProfileView.data
		if not d then
			return nil
		end
		for _, x in d.units.owned do
			if x.id == unitId then
				return x
			end
		end
		return nil
	end
	local function serverNow(): number
		return os.time() + st.offset
	end
	local function restricted(): boolean
		return st.state ~= nil and st.state.restricted == true
	end

	local function makeMini(u: any)
		local tone = Ui.T.element[u.element]
		local c = Ui.new("TextButton", { Name = u.id, Text = "", AutoButtonColor = true, BackgroundColor3 = Ui.WHITE, ClipsDescendants = true, Parent = poolList })
		Ui.corner(c, 8)
		local edge = Ui.stroke(c, tone.bright, 2, true)
		Ui.gradient(c, tone.dark, T.PANEL, 90)
		local vp = Ui.portrait(c, u.id, { Name = "Portrait", Size = UDim2.new(1, 0, 1, -14) })
		Ui.glint(c, u.rarity, 1)
		local pipRow = Ui.new("Frame", { Name = "Pips", Size = UDim2.new(1, 0, 0, 10), Position = UDim2.new(0, 3, 1, -13), BackgroundTransparency = 1, ZIndex = 3, Parent = c })
		Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 1), Parent = pipRow })
		for i = 1, Rarity.rank[u.rarity] do
			Ui.mark(pipRow, "Pip", 9, Ui.RARITY[u.rarity], { LayoutOrder = i })
		end
		local stars = Ui.text(c, { Name = "Stars", Text = "", TextSize = 13, TextColor3 = T.GOLD, Size = UDim2.fromOffset(30, 14), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -3, 1, -1), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3 })
		local feat = Ui.new("Frame", { Name = "Featured", Size = UDim2.fromOffset(12, 12), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 3), BackgroundColor3 = T.SEAL, Visible = false, ZIndex = 3, Parent = c })
		Ui.corner(feat, 6)
		local price = Ui.text(c, { Name = "Price", Text = "", TextSize = 13, TextColor3 = Ui.RARITY[u.rarity], Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 1, -15), Visible = false, ZIndex = 3 })
		Ui.motion.press(c)
		c.Activated:Connect(function()
			panel.tapMini(u.id)
		end)
		minis[u.id] = { button = c, edge = edge, vp = vp, pips = pipRow, stars = stars, feat = feat, price = price }
	end

	-- ── Render ────────────────────────────────────────────────────────────────
	local function renderScroll(state: any)
		local closed = restricted()
		local legId = (closed and st.pick) or (state and state.featured and state.featured.legendary)
		local u = legId and Units.get(legId)
		if not u then
			return
		end
		local tone = Ui.T.element[u.element]
		sGrad.Color = ColorSequence.new(tone.dark, T.PANEL)
		if not sPortrait or sPortrait:GetAttribute("Unit") ~= u.id then
			if sPortrait then
				sPortrait:Destroy()
			end
			sPortrait = Ui.portrait(sPortraitFrame, u.id, { Name = "Vp", Size = UDim2.fromScale(1, 1) })
			sPortrait:SetAttribute("Unit", u.id)
		end
		sName.Text = u.name
		for _, ch in sMeta:GetChildren() do
			if ch:IsA("GuiObject") then
				ch:Destroy()
			end
		end
		Ui.elementDisc(sMeta, u.element, 24, { LayoutOrder = 0 })
		for i = 1, Rarity.rank[u.rarity] do
			Ui.mark(sMeta, "Pip", 12, Ui.RARITY[u.rarity], { LayoutOrder = i })
		end
		sRarity.Text = Strings[`rarity.{u.rarity}`] or string.upper(u.rarity)
		sRarity.TextColor3 = Ui.RARITY[u.rarity]
		sFlavour.Text = Strings[`flavour.{u.id}`] or ""
		local x = ownedOf(u.id)
		if closed then
			sEpic.Text = if x and (x.stars or 0) < Rarity.MAX_STARS then Strings["recruit.ownedCopy"] else ""
		else
			local epic = state.featured.epic and Units.get(state.featured.epic)
			sEpic.Text = if epic then string.format(Strings["recruit.featuredEpic"], epic.name) else ""
		end
		sOwned.Visible = x ~= nil
		sOwnedText.Text = if x then `{x.stars or 0} / {Rarity.MAX_STARS}` else ""
	end

	local function renderPool(state: any)
		local closed = restricted()
		for i, u in Units.list do
			if not minis[u.id] then
				makeMini(u)
			end
			local m = minis[u.id]
			m.button.LayoutOrder = i
			local x = ownedOf(u.id)
			m.vp.ImageColor3 = if x then Ui.WHITE else T.INK
			m.stars.Text = if x and (x.stars or 0) > 0 then `{x.stars}*` else ""
			m.feat.Visible = not closed and state ~= nil and (state.featured.legendary == u.id or state.featured.epic == u.id)
			-- Choosing: the price takes the pips' line (its colour is the rarity), stars move up.
			m.pips.Visible = not closed
			m.price.Visible = closed
			m.price.Text = if closed then Shell.commas(state.fixed[u.rarity]) else ""
			m.stars.AnchorPoint = if closed then Vector2.new(1, 0) else Vector2.new(1, 1)
			m.stars.Position = if closed then UDim2.new(1, -3, 0, 2) else UDim2.new(1, -3, 1, -1)
			m.edge.Thickness = if closed and st.pick == u.id then 5 else 2
			m.edge.Color = if closed and st.pick == u.id then T.PAPER else Ui.T.element[u.element].bright
		end
	end

	local function pulse(obj: UIScale)
		if Ui.reducedMotion() then
			return
		end
		obj.Scale = 1.06
		TweenService:Create(obj, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end

	local function renderOath(state: any)
		local p = st.holdPity or (state and state.pity) or { oath = 0, legend = 0 }
		for i, s in stamps do
			local on = i <= p.oath
			s.frame.BackgroundColor3 = if on then T.SEAL else T.PANEL_HI
			s.stroke.Color = if on then T.PAPER else T.LINE
		end
		oathCount.Text = `{p.oath} / {Recruit.OATH_SIZE}`
		local nextT = st.holdNext or (state and state.next) or "standard"
		oathText.Text = if nextT == "oath" then "Next call: EPIC or better" elseif nextT == "legend" then "Next call: LEGENDARY" else Strings["recruit.oath"]
		legendFill.Size = UDim2.fromScale(math.clamp(p.legend / Recruit.LEGEND_SIZE, 0, 1), 1)
		legendText.Text = string.format(Strings["recruit.legendOath"], p.legend)
		if (nextT == "oath" or nextT == "legend") and st.lastNext ~= nextT then
			pulse(oathScale)
		end
		st.lastNext = nextT
	end

	local function paint(b: TextButton, can: boolean)
		local c = if st.busy then B.inkOff elseif can then B.gold else B.disabled
		Ui.setButtonColors(b, c[1], c[2])
		b:SetAttribute("Kind", if st.busy then "busy" elseif can then "gold" else "disabled")
		b.AutoButtonColor = can
	end

	local function setCall(b: TextButton, count: number)
		local price = Recruit.PRICE[count]
		b.Text = `CALL {count}   {price}`
		paint(b, koban() >= price and not st.busy)
	end

	-- No calls to make: CHOOSE for the picked ninja, ODDS greyed (gate-system-spec 9.5, MON-4).
	local function renderChoose()
		local u = st.pick and Units.get(st.pick)
		choose.Visible = u ~= nil
		if not u then
			why.Text = `{Strings["gates.restricted"]}. {Strings["recruit.pick"]}.`
			return
		end
		local price = st.state.fixed[u.rarity]
		local x = ownedOf(u.id)
		local maxed = x ~= nil and (x.stars or 0) >= Rarity.MAX_STARS
		choose.Text = `{Strings["gates.choose"]}   {Shell.commas(price)}`
		paint(choose, not maxed and koban() >= price and not st.busy)
		why.Text = if maxed then Strings["recruit.maxed"] elseif koban() < price then string.format(Strings["code.NO_KOBAN"], price) else Strings["gates.restricted"]
	end

	local function renderButtons()
		local ready = st.state ~= nil
		local closed = restricted()
		call1.Visible, call5.Visible, oath.Visible = ready and not closed, ready and not closed, ready and not closed
		timer.Visible = not closed
		local odd = if closed then B.disabled else B.steel
		Ui.setButtonColors(oddsBtn, odd[1], odd[2])
		oddsBtn.AutoButtonColor = not closed
		if closed then
			firstTag.Visible = false
			renderChoose()
			return
		end
		choose.Visible = false
		setCall(call1, 1)
		setCall(call5, 5)
		local first = st.state ~= nil and st.state.next == "first"
		firstTag.Visible = first
		local short = if koban() < Recruit.PRICE[1] then Recruit.PRICE[1] elseif koban() < Recruit.PRICE[5] then Recruit.PRICE[5] else nil
		why.Text = if short then string.format(Strings["code.NO_KOBAN"], short) else ""
	end

	local function render()
		kobanText.Text = tostring(st.holdKoban or koban())
		renderScroll(st.state)
		renderPool(st.state)
		renderOath(st.state)
		renderButtons()
	end
	panel.render = render

	local function setState(state: any)
		if type(state) ~= "table" then
			return
		end
		local was = restricted()
		st.state = state
		st.offset = (state.now or os.time()) - os.time()
		if restricted() ~= was then
			st.pick = nil
			relayout()
		end
		if odds.isOpen() then
			if restricted() then
				odds.close()
			else
				odds.render(state)
			end
		end
		render()
	end

	function panel.refresh()
		task.spawn(function()
			local ok, _, _, data = remotes:WaitForChild("RecruitGet"):InvokeServer()
			if ok then
				setState(data)
			end
		end)
	end

	-- ── Calls ─────────────────────────────────────────────────────────────────
	-- The pill counts down with the Spend easing when the strip unrolls (ui-system 2.14).
	local spendValue = Instance.new("NumberValue")
	spendValue.Changed:Connect(function(v)
		kobanText.Text = tostring(math.floor(v + 0.5))
	end)
	function panel.spendKoban()
		local from = st.holdKoban
		if not from then
			return
		end
		st.holdKoban = nil
		local to = koban()
		if Ui.reducedMotion() then
			kobanText.Text = tostring(to)
			return
		end
		spendValue.Value = from
		TweenService:Create(spendValue, TweenInfo.new(0.23, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), { Value = to }):Play()
		-- The pill ends on the true balance even when the tween is cut short.
		task.delay(0.3, function()
			if not st.holdKoban then
				kobanText.Text = tostring(koban())
			end
		end)
	end
	-- The reveal's stamp beat (or its close): the Oath Card shows the new pity.
	function panel.releaseHeld()
		panel.spendKoban()
		if st.holdPity then
			st.holdPity, st.holdNext = nil, nil
			renderOath(st.state)
		end
	end
	local reveal = RevealModule.build(Ui, ProfileView, scene, panel)
	panel.revealer = reveal
	function panel.reveal(data: any, count: number)
		reveal.play(data, count)
	end

	function panel.call(count: number)
		local state = st.state
		if st.busy or not state or restricted() then
			return
		end
		if koban() < Recruit.PRICE[count] then
			Ui.toast(string.format(Strings["code.NO_KOBAN"], Recruit.PRICE[count]), "error")
			return
		end
		st.busy = true
		st.token += 1
		local token = st.token
		renderButtons()
		local timedOut = false
		task.delay(TIMEOUT, function()
			if st.busy and st.token == token then
				st.busy = false
				timedOut = true
				Ui.toast(Strings["recruit.noAnswer"], "error")
				panel.refresh()
				renderButtons()
			end
		end)
		task.spawn(function()
			local ok, code, text, data = remotes:WaitForChild("RecruitCall"):InvokeServer(state.scrollId, count)
			if timedOut or st.token ~= token then
				-- A late reply (review L3): the server already charged and granted, so show it.
				-- The reveal if nothing else is showing, else a toast that names the result.
				panel.lateReplies = (panel.lateReplies or 0) + 1
				if ok and type(data) == "table" and type(data.results) == "table" then
					panel.lastReply = data
					if st.token == token then
						setState(data.state)
					end
					if panel.isOpen() and not reveal.isOpen() and not st.busy then
						panel.reveal(data, count)
					else
						local names = {}
						for _, r in data.results do
							local u = Units.get(r.unitId)
							table.insert(names, (u and u.name or r.unitId) .. (if r.kind == "new" then " (new)" else ""))
						end
						Ui.toast(string.format(Strings["recruit.lateResult"], table.concat(names, ", ")), "info")
					end
				end
				render()
				return
			end
			st.busy = false
			if ok and type(data) == "table" then
				st.holdPity, st.holdNext, st.holdKoban = state.pity, state.next, state.koban
				setState(data.state)
				panel.lastReply = data
				panel.reveal(data, count)
			else
				if code == "STALE_SCROLL" then
					Ui.toast(Strings["code.STALE_SCROLL"], "error")
					panel.refresh()
				else
					Ui.toast(text or code or "Not right now", "error")
				end
			end
			render()
		end)
	end

	function panel.choose()
		local u = st.pick and Units.get(st.pick)
		if st.busy or not restricted() or not u then
			return
		end
		st.busy = true
		renderButtons()
		task.spawn(function()
			local sent, ok, code, text, data = pcall(function()
				return remotes:WaitForChild("RecruitChoose"):InvokeServer(u.id)
			end)
			st.busy = false
			if sent and ok and type(data) == "table" then
				panel.lastReply = data
				panel.reveal(data, 1)
			else
				Ui.toast(sent and (text or code) or Strings["code.NO_ANSWER"], "error")
			end
			panel.refresh()
			render()
		end)
	end

	function panel.tapMini(unitId: string)
		if restricted() then
			st.pick = unitId
			Ui.audio.play("click")
			render()
			return
		end
		local nin = Ui.panels and Ui.panels.ninjas
		local mine = false -- NINJAS only holds owned ninjas
		for _, x in (ProfileView.data and ProfileView.data.units.owned or {}) do
			mine = mine or x.id == unitId
		end
		if nin and mine then
			panel.close()
			nin.open()
			nin.tapCard(unitId)
		end
	end

	function panel.openOdds()
		if st.state and not restricted() then
			odds.open(st.state)
		end
	end

	call1.Activated:Connect(function()
		panel.call(1)
	end)
	call5.Activated:Connect(function()
		panel.call(5)
	end)
	oddsBtn.Activated:Connect(panel.openOdds)
	choose.Activated:Connect(panel.choose)

	-- The timer, and a refresh at zero (the scroll changed while open).
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 or not sheet.Visible or not st.state then
			return
		end
		acc = 0
		local left = st.state.endsAt - serverNow()
		timer.Text = string.format(Strings["recruit.changes"], clock(left))
		if left <= 0 and not st.busy then
			st.state.endsAt = serverNow() + 5 -- one refresh, not one per tick
			panel.refresh()
		end
	end)
	player:GetAttributeChangedSignal("Koban"):Connect(function()
		if sheet.Visible then
			kobanText.Text = tostring(st.holdKoban or koban())
			renderButtons()
		end
	end)
	ProfileView.changed:Connect(function()
		if sheet.Visible then
			render()
		end
	end)

	-- ── Layout: regular 940 x 530, compact 730 x 396 ─────────────────────────
	local function layout()
		local closed = restricted()
		poolTitle.Text = if closed then Strings["recruit.allNinjas"] else "ALSO ANSWERING"
		local c = Ui.compact()
		if c then
			-- h: 396, or less under a phone's insets. Short: a smaller featured portrait without its
			-- flavour line, and a tighter pool and oath, so the buttons stay on screen.
			local h = Ui.panelHeight(sheet.Parent :: GuiObject, 396)
			local btnY, short, flavour = h - 64, h < 390, h >= 368
			local portrait = math.min(120, if flavour then h - 268 else h - 226)
			local oathY = if short then 146 else 160
			sheet.Size = UDim2.fromOffset(730, h)
			Ui.headerFit(header, 200, true)
			placeSides(730, 104)
			timer.Position, timer.Size, timer.TextSize = UDim2.fromOffset(336, btnY + 18), UDim2.fromOffset(204, 20), 14 -- beside ODDS
			timer.TextWrapped = false
			pill.Position = UDim2.new(1, -72, 0, 10)
			scroll.Position, scroll.Size = UDim2.fromOffset(14, 58), UDim2.fromOffset(222, h - 134)
			sPortraitFrame.Position, sPortraitFrame.Size = UDim2.fromOffset(11, 10), UDim2.fromOffset(200, portrait)
			sName.Position, sName.Size, sName.TextSize = UDim2.fromOffset(11, portrait + 14), UDim2.fromOffset(200, 26), 22
			sMeta.Position, sMeta.Size = UDim2.fromOffset(11, portrait + 42), UDim2.fromOffset(120, 24)
			sRarity.Position, sRarity.Size = UDim2.fromOffset(100, portrait + 44), UDim2.fromOffset(111, 20)
			sFlavour.Visible = flavour
			sFlavour.Position, sFlavour.Size = UDim2.fromOffset(11, portrait + 70), UDim2.fromOffset(200, 34)
			sEpic.Position, sEpic.Size = UDim2.fromOffset(11, portrait + (if flavour then 112 else 70)), UDim2.fromOffset(200, 16)
			sOwned.Position = UDim2.fromOffset(126, 14)
			pool.Position, pool.Size = UDim2.fromOffset(246, 56), UDim2.fromOffset(476, if short then 86 else 96)
			poolTitle.Visible = false
			poolList.Position, poolList.Size = UDim2.fromOffset(6, if short then 4 else 6), UDim2.fromOffset(464, if short then 80 else 84)
			poolList.ScrollingDirection = Enum.ScrollingDirection.X
			poolList.AutomaticCanvasSize = Enum.AutomaticSize.X
			poolList.CanvasSize = UDim2.new()
			poolGrid.FillDirection = Enum.FillDirection.Vertical
			poolGrid.FillDirectionMaxCells = 1
			poolGrid.CellSize = UDim2.fromOffset(60, 72)
			oath.Position, oath.Size = UDim2.fromOffset(246, oathY), UDim2.fromOffset(476, if short then btnY - 24 - oathY else 124)
			local pitch = stampPitch(34, 28, 340)
			stampRow.Position, stampRow.Size = UDim2.fromOffset(10, if short then 6 else 8), UDim2.fromOffset(#stamps * pitch, 28)
			for i, s in stamps do
				s.frame.Size, s.frame.Position = UDim2.fromOffset(28, 28), UDim2.fromOffset((i - 1) * pitch, 0)
			end
			oathCount.Position, oathCount.Size = UDim2.fromOffset(356, if short then 6 else 8), UDim2.fromOffset(110, 28)
			oathText.Position, oathText.Size = UDim2.fromOffset(10, if short then 36 else 42), UDim2.fromOffset(456, 18)
			legendTrack.Position, legendTrack.Size = UDim2.fromOffset(10, if short then 60 else 72), UDim2.fromOffset(456, 8)
			legendText.Position, legendText.Size = UDim2.fromOffset(10, if short then 70 else 86), UDim2.fromOffset(456, 18)
			why.Position, why.Size = UDim2.fromOffset(246, btnY - (if short then 24 else 42)), UDim2.fromOffset(476, if short then 22 else 30)
			why.TextWrapped = true
			oddsBtn.Size, oddsBtn.Position = UDim2.fromOffset(110, 56), UDim2.fromOffset(8, btnY)
			call1.Size, call1.Position = UDim2.fromOffset(180, 56), UDim2.fromOffset(350, btnY)
			call5.Size, call5.Position = UDim2.fromOffset(180, 56), UDim2.fromOffset(542, btnY)
			choose.Size, choose.Position = call5.Size, call5.Position
			why.TextYAlignment = Enum.TextYAlignment.Center
			if closed then
				-- The pool takes the oath's room; the notice sits between ODDS and CHOOSE.
				local poolH = btnY - 56 - 8
				pool.Size = UDim2.fromOffset(476, poolH)
				poolList.Position, poolList.Size = UDim2.fromOffset(6, 6), UDim2.fromOffset(464, poolH - 12)
				poolList.ScrollingDirection = Enum.ScrollingDirection.Y
				poolList.AutomaticCanvasSize = Enum.AutomaticSize.Y
				poolGrid.FillDirection = Enum.FillDirection.Horizontal
				poolGrid.FillDirectionMaxCells = 0 -- as many as fit, then wrap and scroll
				poolGrid.CellSize = UDim2.fromOffset(70, 80)
				why.Position, why.Size = UDim2.fromOffset(126, btnY), UDim2.fromOffset(406, 56)
			end
		else
			sheet.Size = UDim2.fromOffset(940, 530)
			Ui.headerFit(header, 250, false)
			placeSides(940, 110)
			timer.Position, timer.Size, timer.TextSize = UDim2.fromOffset(460, 478), UDim2.fromOffset(294, 20), 15 -- beside ODDS
			timer.TextWrapped = false
			pill.Position = UDim2.new(1, -76, 0, 14)
			scroll.Position, scroll.Size = UDim2.fromOffset(24, 76), UDim2.fromOffset(300, 360)
			sPortraitFrame.Position, sPortraitFrame.Size = UDim2.fromOffset(50, 18), UDim2.fromOffset(200, 170)
			sName.Position, sName.Size, sName.TextSize = UDim2.fromOffset(16, 196), UDim2.fromOffset(268, 32), 26
			sMeta.Position, sMeta.Size = UDim2.fromOffset(16, 232), UDim2.fromOffset(140, 26)
			sRarity.Position, sRarity.Size = UDim2.fromOffset(150, 234), UDim2.fromOffset(134, 22)
			sFlavour.Visible = true
			sFlavour.Position, sFlavour.Size = UDim2.fromOffset(16, 266), UDim2.fromOffset(268, 40)
			sEpic.Position, sEpic.Size = UDim2.fromOffset(16, 320), UDim2.fromOffset(268, 18)
			sOwned.Position = UDim2.fromOffset(206, 22)
			pool.Position, pool.Size = UDim2.fromOffset(340, 64), UDim2.fromOffset(584, 196)
			poolTitle.Visible = true
			poolList.Position, poolList.Size = UDim2.fromOffset(10, 28), UDim2.fromOffset(570, 164)
			poolList.ScrollingDirection = Enum.ScrollingDirection.Y
			poolList.AutomaticCanvasSize = Enum.AutomaticSize.Y
			poolList.CanvasSize = UDim2.new()
			poolGrid.FillDirection = Enum.FillDirection.Horizontal
			poolGrid.FillDirectionMaxCells = 8
			poolGrid.CellSize = UDim2.fromOffset(62, 76)
			oath.Position, oath.Size = UDim2.fromOffset(340, 272), UDim2.fromOffset(584, 140)
			local pitch = stampPitch(46, 40, 456)
			stampRow.Position, stampRow.Size = UDim2.fromOffset(12, 12), UDim2.fromOffset(#stamps * pitch, 40)
			for i, s in stamps do
				s.frame.Size, s.frame.Position = UDim2.fromOffset(40, 40), UDim2.fromOffset((i - 1) * pitch, 0)
			end
			oathCount.Position, oathCount.Size = UDim2.fromOffset(470, 18), UDim2.fromOffset(100, 28)
			oathText.Position, oathText.Size = UDim2.fromOffset(12, 60), UDim2.fromOffset(560, 20)
			legendTrack.Position, legendTrack.Size = UDim2.fromOffset(12, 94), UDim2.fromOffset(560, 8)
			legendText.Position, legendText.Size = UDim2.fromOffset(12, 108), UDim2.fromOffset(560, 18)
			why.Position, why.Size = UDim2.fromOffset(340, 420), UDim2.fromOffset(584, 18)
			why.TextWrapped = false
			oddsBtn.Size, oddsBtn.Position = UDim2.fromOffset(130, 56), UDim2.fromOffset(24, 460)
			call1.Size, call1.Position = UDim2.fromOffset(220, 56), UDim2.fromOffset(476, 460)
			call5.Size, call5.Position = UDim2.fromOffset(220, 56), UDim2.fromOffset(704, 460)
			choose.Size, choose.Position = call5.Size, call5.Position
			why.TextYAlignment = Enum.TextYAlignment.Center
			if closed then
				pool.Size = UDim2.fromOffset(584, 384)
				poolList.Size = UDim2.fromOffset(570, 352)
				poolGrid.FillDirectionMaxCells = 0
				poolGrid.CellSize = UDim2.fromOffset(86, 102)
				why.Position, why.Size = UDim2.fromOffset(166, 460), UDim2.fromOffset(526, 56)
				why.TextWrapped = true
			end
		end
	end
	relayout = layout
	Ui.onLayout(layout)
	layout()
	;(sheet.Parent :: GuiObject):GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	-- ── Open and close ────────────────────────────────────────────────────────
	function panel.open()
		local was = panel.isOpen()
		Ui.showPanel(sheet, { backdrop = backdrop, scene = scene, home = UDim2.fromScale(0.5, 0.5), render = render })
		panel.refresh()
		if not was then
			local tiles: { GuiObject } = {}
			for _, m in minis do
				table.insert(tiles, m.button)
			end
			Ui.arrive(tiles)
		end
	end
	function panel.close()
		Ui.hidePanel(sheet)
		reveal.close()
		odds.close()
	end
	function panel.isOpen(): boolean
		return sheet.Visible and Ui.panelOpen(sheet)
	end
	close.Activated:Connect(panel.close)
	backdrop.Activated:Connect(panel.close)
	panel.sheet = sheet

	-- Studio checks.
	function panel.snapshot()
		local s = Ui.scale()
		local small, worst = {}, math.huge
		for _, d in sheet:GetDescendants() do
			if d:IsA("GuiButton") and d.Visible then
				local w, h = 0, 0
				if d.Parent == poolList then
					w, h = poolGrid.CellSize.X.Offset, poolGrid.CellSize.Y.Offset
				elseif d.Size.X.Scale == 0 and d.Size.Y.Scale == 0 then
					w, h = d.Size.X.Offset, d.Size.Y.Offset
				end
				if w > 0 then
					worst = math.min(worst, math.min(w, h) * s)
					if w * s < 44 or h * s < 44 then
						table.insert(small, `{d.Name} {math.floor(w * s)}x{math.floor(h * s)}`)
					end
				end
			end
		end
		local stamped = 0
		for _, x in stamps do
			if x.frame.BackgroundColor3 == T.SEAL then
				stamped += 1
			end
		end
		local feats = {}
		for id, m in minis do
			if m.feat.Visible then
				table.insert(feats, id)
			end
		end
		table.sort(feats)
		return {
			timer = timer.Text, koban = kobanText.Text, call1 = call1.Text, call1Kind = call1:GetAttribute("Kind"), call5 = call5.Text, call5Kind = call5:GetAttribute("Kind"),
			why = why.Text, firstTag = firstTag.Visible, oathCount = oathCount.Text, oathText = oathText.Text, legend = legendText.Text, stamped = stamped,
			featured = sName.Text, flavour = sFlavour.Text, epic = sEpic.Text, owned = sOwned.Visible and sOwnedText.Text or nil, featuredMinis = feats,
			scrollId = st.state and st.state.scrollId, next = st.state and st.state.next, busy = st.busy, results = reveal.isOpen(), lateReplies = panel.lateReplies or 0,
			small = small, worstPx = math.floor(worst * 10) / 10, scale = s, compact = Ui.compact(),
			restricted = restricted(), choose = choose.Visible and choose.Text or nil, chooseKind = choose:GetAttribute("Kind"), call1Visible = call1.Visible,
		}
	end
	return panel
end

return RecruitPanel
