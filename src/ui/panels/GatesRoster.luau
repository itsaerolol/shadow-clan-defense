-- GATES (gate-system-spec 10.5): the rack of three and the posts on top, the chosen gate on the
-- left, all seventeen in the grid. Every change is one request and the panel draws the server's
-- answer. REINFORCE buys a Grade, ADD TO RACK and BENCH change the rack, CALL opens the call tab.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local GateProgress = require(ReplicatedStorage.Shared.GateProgress)
local GateRoster = require(ReplicatedStorage.Shared.GateRoster)
local Elements = require(ReplicatedStorage.Shared.Elements)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Shell = require(script.Parent.Parent:WaitForChild("kit"):WaitForChild("Shell"))
local GatePortrait = require(script.Parent.Parent:WaitForChild("kit"):WaitForChild("GatePortrait"))

local GatesRoster = {}

local FILTERS = { "ALL" }
table.move(Elements.LIST, 1, #Elements.LIST, 2, FILTERS)
local SORTS = { "RANK", "COST", "ELEMENT", "NEW" }

-- go: { ninjas(back), calls() } opens the other panels. `back` runs when the screen is left for good
-- (the Mission screen's CHANGE comes home that way).
function GatesRoster.build(Ui: any, ProfileView: any, scene: string, go: any)
	local T = Ui.T.color
	local panel = {}
	local s = Shell.build(Ui, ProfileView, scene, {
		name = "GatesRoster", board = true, title = Strings["board.ninjas"], mark = "Gate", header = "ninjas",
		tabs = { { id = "NINJAS", text = Strings["gates.ninjas"] }, { id = "GATES", text = Strings["gates.title"] } },
	})
	s.tab = "GATES"
	panel.shell = s
	panel.back = nil :: (() -> ())?
	s.onClose = function()
		local fn = panel.back
		panel.back = nil
		if fn then
			fn()
		end
	end
	local st = { selected = GateRoster.STARTER, filter = "ALL", sort = 1, level = 0, shown = false }

	local function gates(): any
		local d = ProfileView.data
		return d and d.gates
	end
	local function ownedOf(gateId: string): (string?, any)
		local g = gates()
		if not g then
			return nil, nil
		end
		for uid, x in g.owned do
			if x.id == gateId then
				return uid, x
			end
		end
		return nil, nil
	end
	local function toneOf(row: any): (Color3, Color3)
		local t = Ui.T.element[row.element]
		return if t then t.bright else T.LINE, if t then t.dark else Color3.fromRGB(96, 96, 108)
	end
	local function stars(n: number): string
		return string.rep("★", n) .. string.rep("☆", Rarity.MAX_STARS - n)
	end

	local function frame(name: string, parent: Instance, color: Color3?): Frame
		local f = Ui.new("Frame", { Name = name, BackgroundColor3 = color or T.PANEL_LO, Parent = parent })
		Ui.corner(f, 8)
		return f
	end
	local function button(name: string, parent: Instance, text: string): TextButton
		local b = Ui.button(parent, text, Ui.T.button.indigo[1], Ui.T.button.indigo[2], { Name = name, TextSize = 17 })
		return b
	end

	-- ── Rack and posts ────────────────────────────────────────────────────────
	local rack = frame("Rack", s.body)
	local rackLabel = Ui.text(rack, { Name = "Label", Text = Strings["gates.rack"], Font = Ui.DISPLAY, TextSize = 15, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })
	local slotRow = Ui.strip(rack, 10, nil, { Name = "Slots" })
	local slots = {}
	for i = 1, Config.GATES.rackSlots do
		local b = Ui.new("TextButton", { Name = `Slot{i}`, Text = "", AutoButtonColor = true, BackgroundColor3 = T.PANEL_HI, LayoutOrder = i, Parent = slotRow })
		Ui.corner(b, 8)
		Ui.motion.press(b)
		local edge = Ui.stroke(b, T.LINE, 2, true)
		local art = Ui.new("Frame", { Name = "Art", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = b })
		slots[i] = { button = b, edge = edge, art = art, key = "?" }
	end
	local postText = Ui.fitName(Ui.text(rack, { Name = "Posts", Font = Ui.DISPLAY, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left }))
	local postBtn = button("PostBuy", rack, "")

	-- ── Filter and grid ───────────────────────────────────────────────────────
	local filterRow = Ui.strip(s.body, 6, nil, { Name = "Filters" }) -- one per element, then it scrolls
	local filters = {}
	for i, id in FILTERS do
		local b = Ui.new("TextButton", { Name = id, Text = if id == "ALL" then "ALL" else "", Font = Ui.DISPLAY, TextSize = 17, TextColor3 = T.STEEL, Size = UDim2.fromOffset(72, 56), AutoButtonColor = true, BackgroundColor3 = T.PANEL_HI, LayoutOrder = i, Parent = filterRow })
		Ui.corner(b, 8)
		Ui.motion.press(b)
		if id ~= "ALL" then
			Ui.mark(b, id, 24, Ui.T.element[id].bright, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		end
		filters[id] = b
	end
	local sortBtn = button("Sort", s.body, SORTS[1])
	local count = Ui.text(s.body, { Name = "Count", Font = Ui.DISPLAY, TextSize = 17, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Right })
	local grid = Ui.new("ScrollingFrame", { Name = "Grid", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = s.body })
	local gridLayout = Ui.new("UIGridLayout", { CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	Ui.new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), Parent = grid })
	local cards = {}
	for i, row in GateRoster.list do
		local bright, dark = toneOf(row)
		local c = Ui.new("TextButton", { Name = row.id, Text = "", AutoButtonColor = true, BackgroundColor3 = Ui.WHITE, ClipsDescendants = true, LayoutOrder = i, Parent = grid })
		Ui.corner(c, 8)
		Ui.gradient(c, dark, T.PANEL, 90)
		local edge = Ui.stroke(c, bright, 2, true)
		local art = Ui.new("Frame", { Name = "Art", Size = UDim2.new(1, 0, 1, -44), Position = UDim2.fromOffset(0, 12), BackgroundTransparency = 1, Parent = c })
		Ui.text(c, { Name = "Pips", Text = string.rep("◆", Rarity.rank[row.rarity]), TextSize = 13, TextColor3 = Ui.RARITY[row.rarity], Size = UDim2.new(1, -8, 0, 14), Position = UDim2.fromOffset(5, 2), TextXAlignment = Enum.TextXAlignment.Left })
		local name = Ui.text(c, { Name = "Name", Text = row.name, TextScaled = true, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -8, 0, 15), Position = UDim2.new(0, 4, 1, -32) })
		Ui.new("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 11, Parent = name })
		local info = Ui.text(c, { Name = "Info", TextSize = 13, TextColor3 = T.MUTE, Size = UDim2.new(1, -8, 0, 15), Position = UDim2.new(0, 4, 1, -17) })
		Ui.motion.press(c)
		cards[row.id] = { button = c, edge = edge, art = art, info = info, locked = nil }
		c.Activated:Connect(function()
			Ui.audio.play("click")
			st.selected, st.level, st.shown = row.id, 0, true
			s.render()
		end)
	end

	-- ── Detail ────────────────────────────────────────────────────────────────
	local detail = frame("Detail", s.body, T.PANEL_LO)
	detail.ZIndex = 8
	local detailClose = Ui.seal(detail, { Position = UDim2.new(1, -4, 0, 2), ZIndex = 12 })
	local body = Ui.new("ScrollingFrame", { Name = "Body", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = detail })
	Ui.new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = body })
	Ui.new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = body })
	local dArt = Ui.new("Frame", { Name = "Portrait", Size = UDim2.new(1, -16, 0, 110), BackgroundColor3 = T.PANEL_HI, LayoutOrder = 1, ZIndex = 9, Parent = body })
	Ui.corner(dArt, 8)
	local function line(name: string, order: number, h: number, size: number, color: Color3?): TextLabel
		return Ui.text(body, { Name = name, LayoutOrder = order, Size = UDim2.new(1, -16, 0, h), TextSize = size, TextColor3 = color or Ui.WHITE, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 10 })
	end
	local dName = line("Name", 2, 28, 22)
	dName.Font = Ui.DISPLAY
	Ui.fitName(dName, 13)
	local dMeta = line("Meta", 3, 16, 14)
	local dRole = line("Role", 4, 18, 14, T.MUTE)
	local dGrade = line("Grade", 5, 18, 15, T.GOLD)
	local levelBtn = button("Level", body, "")
	levelBtn.LayoutOrder, levelBtn.Size, levelBtn.ZIndex = 6, UDim2.new(1, -16, 0, 56), 10
	local dStats = line("Stats", 7, 18, 14)
	local dPower = line("Power", 8, 34, 14)
	local dMatch = line("Match", 9, 34, 13, T.MUTE)
	local reinforce = button("Reinforce", body, "")
	reinforce.LayoutOrder, reinforce.Size, reinforce.ZIndex = 10, UDim2.new(1, -16, 0, 56), 10
	local act = button("Rack", body, "")
	act.LayoutOrder, act.Size, act.ZIndex = 11, UDim2.new(1, -16, 0, 56), 10
	local why = line("Why", 12, 30, 13, T.RED)

	-- ── Actions ───────────────────────────────────────────────────────────────
	local function setRack(list: { string })
		s.request("GateRackSet", { list }, function(reply)
			local g = gates()
			if g and reply then
				g.rack = reply.rack
			end
			Ui.audio.play("place")
		end)
	end

	local function rackIndex(uid: string?): number?
		local g = gates()
		for i, x in (g and g.rack or {}) do
			if x == uid and x ~= "" then
				return i
			end
		end
		return nil
	end

	for i, slot in slots do
		slot.button.Activated:Connect(function()
			local g = gates()
			if not g then
				return
			end
			local uid = ownedOf(st.selected)
			local full = not table.find(g.rack, "")
			if full and uid and not rackIndex(uid) then
				local list = table.clone(g.rack)
				list[i] = uid
				setRack(list)
				return
			end
			local x = g.owned[g.rack[i]]
			if x then
				st.selected, st.level, st.shown = x.id, 0, true
				s.render()
			end
		end)
	end

	act.Activated:Connect(function()
		local g = gates()
		local uid = ownedOf(st.selected)
		if not uid then
			panel.back = nil
			s.close()
			go.calls()
			return
		end
		if not g then
			return
		end
		local at = rackIndex(uid)
		local list = table.clone(g.rack)
		if at then
			list[at] = ""
		else
			local free = table.find(list, "")
			if not free then
				s.toast(Strings["gates.swap"], "info")
				return
			end
			list[free] = uid
		end
		setRack(list)
	end)

	reinforce.Activated:Connect(function()
		local uid = ownedOf(st.selected)
		if not uid then
			return
		end
		s.request("GateReinforce", { uid }, function(reply)
			local g = gates()
			if g and reply and g.owned[reply.uid] then
				g.owned[reply.uid].grade = reply.grade
			end
			Ui.audio.play("place")
		end)
	end)

	postBtn.Activated:Connect(function()
		s.request("GatePostBuy", {}, function(reply)
			local g = gates()
			if g and reply then
				g.posts = reply.posts
			end
			Ui.audio.play("place")
		end)
	end)

	levelBtn.Activated:Connect(function()
		st.level = (st.level + 1) % (Config.GATES.fortify.levels + 1)
		s.render()
	end)
	detailClose.Activated:Connect(function()
		st.shown = false
		s.render()
	end)
	sortBtn.Activated:Connect(function()
		st.sort = st.sort % #SORTS + 1
		s.render()
	end)
	for id, b in filters do
		b.Activated:Connect(function()
			Ui.audio.play("click")
			st.filter = id
			s.render()
		end)
	end

	-- ── Render ────────────────────────────────────────────────────────────────
	s.onRender = function(_tab: string)
		local g = gates()
		if not g then
			return
		end
		local d = ProfileView.data
		for i, slot in slots do
			local x = g.owned[g.rack[i]]
			local key = x and x.id or ""
			if slot.key ~= key then
				slot.key = key
				slot.art:ClearAllChildren()
				if x then
					GatePortrait.new(slot.art, x.id)
				else
					Ui.mark(slot.art, "Plus", 24, T.GREY, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, T.PANEL_HI)
				end
			end
			slot.edge.Color = if x and x.id == st.selected then T.PAPER else T.LINE
		end
		postText.Text = `{Strings["gates.posts"]}  {string.rep("●", g.posts)}{string.rep("○", Config.GATES.postsMax - g.posts)}`
		local offer = GateProgress.postOffer(g.posts, d.clan.level)
		postBtn.Visible = offer ~= nil
		if offer then
			local label = Strings[if offer.posts == 3 then "gates.post3" else "gates.post4"]:format(Shell.commas(offer.price))
			postBtn.Text = if offer.locked then Strings["gates.clanLevel"]:format(offer.level) else label
			s.enable(postBtn, not offer.locked and not s.busy and s.koban() >= offer.price, "gold")
		end

		-- The grid's order. Owned gates lead on RANK and NEW; ties keep the roster's order.
		local mode = SORTS[st.sort]
		sortBtn.Text = mode
		local keys = {}
		for i, row in GateRoster.list do
			local _, x = ownedOf(row.id)
			local rank = Rarity.rank[row.rarity]
			local key = if mode == "COST" then row.cost
				elseif mode == "ELEMENT" then (table.find(FILTERS, row.element) or 0) * 10 - rank
				elseif mode == "NEW" then (if x then -(x.got or 0) else 1)
				else (if x then 0 else 1000) - rank * 100 - (if x then x.grade else 0)
			table.insert(keys, { id = row.id, key = key, i = i })
		end
		table.sort(keys, function(a, b)
			if a.key ~= b.key then
				return a.key < b.key
			end
			return a.i < b.i
		end)
		for order, k in keys do
			cards[k.id].button.LayoutOrder = order
		end

		local owned = 0
		for _, row in GateRoster.list do
			local c = cards[row.id]
			local _, x = ownedOf(row.id)
			if x then
				owned += 1
			end
			c.button.Visible = st.filter == "ALL" or row.element == st.filter
			local locked = x == nil
			if c.locked ~= locked then
				c.locked = locked
				c.art:ClearAllChildren()
				GatePortrait.new(c.art, row.id, nil, locked)
			end
			local at = x and rackIndex((ownedOf(row.id)))
			local star = if x and (x.stars or 0) > 0 then ` ★{x.stars}` else ""
			c.info.Text = if not x then "Locked" elseif at then `Rack {at} . GR {x.grade}{star}` else `{row.cost} . GR {x.grade}{star}`
			c.edge.Thickness = if st.selected == row.id then 4 else 2
		end
		for id, b in filters do
			b.BackgroundColor3 = if st.filter == id then T.LINE else T.PANEL_HI
		end
		count.Text = `{owned} / {#GateRoster.list}`

		local row = GateRoster.get(st.selected)
		local uid, x = ownedOf(row.id)
		if dArt:GetAttribute("Gate") ~= row.id then
			dArt:SetAttribute("Gate", row.id)
			dArt:ClearAllChildren()
			Ui.corner(dArt, 8)
			GatePortrait.new(dArt, row.id, { ZIndex = 10 })
		end
		local bright = toneOf(row)
		dName.Text = row.name
		dMeta.Text = `{string.rep("◆", Rarity.rank[row.rarity])} {row.rarity}{if row.element ~= "None" then " . " .. row.element else ""}`
		dMeta.TextColor3 = bright
		dRole.Text = row.role
		if not x then
			dGrade.Text = "Not yet called"
		elseif row.element == "None" then
			dGrade.Text = `GRADE {x.grade}`
		else
			local need = Rarity.need(row.rarity, x.stars)
			dGrade.Text = `GRADE {x.grade}   {stars(x.stars)}{if need then `   copies {x.copies} / {need}` else ""}`
		end
		local hp = GateProgress.maxHp(row, st.level, x and x.grade, x and x.stars)
		levelBtn.Text = `LEVEL {st.level}  >`
		dStats.Text = `HP {hp} . Place {row.cost} . Fortify {row.fortify}`
		local power = GateRoster.describe(row, st.level)
		dPower.Text = if power ~= "" then power else Strings["gate.noPower"]
		dMatch.Text = if row.element == "None"
			then "No element: every oni hits it the same."
			else `Holds well against {row.element} oni. Weak to {Elements.weakTo[row.element]} oni.`

		why.Text = ""
		local cost = x and GateProgress.gradeCost(x.grade)
		reinforce.Visible = x ~= nil
		if x then
			if cost then
				local iron = d.items and d.items.stacks.iron or 0
				reinforce.Text = `{Strings["gates.reinforce"]}  {cost.koban} + {cost.iron} iron`
				local can = s.koban() >= cost.koban and iron >= cost.iron
				s.enable(reinforce, can and not s.busy, "info")
				if not can then
					why.Text = if iron < cost.iron then `Need {cost.iron - iron} more Iron Sand` else `Need {cost.koban - s.koban()} more koban`
				end
			else
				reinforce.Text = `{Strings["gates.reinforce"]}  MAX`
				s.enable(reinforce, false, "info")
			end
		end
		if not x then
			act.Text = "CALL"
			act.Visible = row.element ~= "None"
			s.enable(act, true, "info")
		else
			act.Visible = true
			local at = rackIndex(uid)
			local others = 0
			for _, v in g.rack do
				if v ~= "" and v ~= uid then
					others += 1
				end
			end
			if at then
				act.Text = Strings["gates.bench"]
				s.enable(act, others > 0 and not s.busy, "indigo")
			elseif table.find(g.rack, "") then
				act.Text = Strings["gates.add"]
				s.enable(act, not s.busy, "go")
			else
				act.Text = Strings["gates.full"]
				s.enable(act, false, "go")
				why.Text = Strings["gates.swap"]
			end
		end

		detail.Visible = not s.compact or st.shown
		detailClose.Visible = s.compact
	end

	s.onSize = function(w: number, h: number, compact: boolean)
		local rackH, slot = if compact then 62 else 92, if compact then 56 else 80
		rack.Position, rack.Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(w, rackH)
		rackLabel.Position, rackLabel.Size = UDim2.fromOffset(12, 0), UDim2.fromOffset(100, rackH)
		for _, x in slots do
			x.button.Size = UDim2.fromOffset(slot, slot)
		end
		-- The slots take what the post count and its button leave; more slots than that scroll.
		local btnW = if compact then 190 else 230
		local rackW = math.min(#slots * (slot + 10) - 10, w - 112 - 16 - 160 - btnW - 12)
		Ui.fitStrip(slotRow, 112, (rackH - slot) // 2, rackW, slot)
		local after = 112 + rackW + 26
		postText.Position, postText.Size = UDim2.fromOffset(after, 0), UDim2.fromOffset(160, rackH)
		postBtn.Size = UDim2.fromOffset(btnW, 56)
		postBtn.AnchorPoint = Vector2.new(1, 0)
		postBtn.Position = UDim2.new(1, -4, 0, (rackH - 56) // 2)
		local left = if compact then 0 else 292
		local top = rackH + 6
		local filterW = math.min(#FILTERS * 78 - 6, w - left - 110 - 4 - 94)
		Ui.fitStrip(filterRow, left, top, filterW, 56)
		sortBtn.Position, sortBtn.Size = UDim2.fromOffset(left + filterW + 10, top), UDim2.fromOffset(110, 56)
		count.Position, count.Size = UDim2.fromOffset(w - 90, top), UDim2.fromOffset(86, 56)
		grid.Position, grid.Size = UDim2.fromOffset(left, top + 62), UDim2.fromOffset(w - left, h - top - 62)
		gridLayout.CellSize = if compact then UDim2.fromOffset(96, 112) else UDim2.fromOffset(112, 130)
		if compact then
			detail.Position, detail.Size = UDim2.fromOffset(w - 300, top), UDim2.fromOffset(300, h - top)
		else
			detail.Position, detail.Size = UDim2.fromOffset(0, top), UDim2.fromOffset(280, h - top)
		end
	end
	s.ready()

	local baseSetTab = s.setTab
	function s.setTab(id: string)
		if id == "NINJAS" then
			local back = panel.back
			panel.back = nil
			s.close()
			Ui.gateSide.ninjas = false
			go.ninjas(back)
			return
		end
		baseSetTab(id)
	end

	function panel.open(back: (() -> ())?)
		st.shown = false
		panel.back = back
		Ui.gateSide = Ui.gateSide or {}
		Ui.gateSide.ninjas = true -- the NINJAS tile comes back to this side
		s.open("GATES")
	end
	function panel.close()
		s.close()
	end
	function panel.isOpen(): boolean
		return s.isOpen()
	end
	-- Opens on one gate (from a reveal or the rack).
	function panel.tapCard(gateId: string)
		if GateRoster.get(gateId) then
			st.selected, st.level, st.shown = gateId, 0, true
			s.render()
		end
	end
	return panel
end

return GatesRoster
