-- ORDERS (m7-spec 7, ui-system 4.9): GIFT (inbox strip, seven stamps), DAILY, WEEKLY and CLAN
-- PATH. One column, the claim on the row, CLAIM ALL above it. The server owns every count and
-- grant (OrdersGet, GiftClaim, OrderClaim, OrderClaimAll, OrderReroll, InboxClaim).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boosts = require(ReplicatedStorage.Shared.Boosts)
local Forge = require(ReplicatedStorage.Shared.Forge)
local Oath = require(ReplicatedStorage.Shared.Oath)
local Orders = require(ReplicatedStorage.Shared.Orders)

local Shell = require(script.Parent.Parent:WaitForChild("kit"):WaitForChild("Shell"))

local Panel = {}

local JADE = Color3.fromRGB(70, 200, 150)
local INBOX_NAME = { order = "Unclaimed Order", mail = "From your clan", welcome = "Welcome", welcome_back = "Welcome back", referral = "Invite reward" }
-- Orders a lobby screen can move along: GO opens it.
local GO = { call = "recruit", craft = "forge", temper = "forge", squad_new = "ninjas", train_buy = "training" }

local function quests(d: any): any
	return d and d.quests
end

local function isDone(row: any, def: any): boolean
	return row.done == true or (row.n or 0) >= def.need
end

local function textOf(def: any): string
	if def.when == "element" then
		return string.format(def.text, Shell.element())
	end
	return def.text
end

-- "+150 koban, +20 Iron Sand": what a claim toast says.
local function rewardText(bundle: any): string
	local parts = {}
	if bundle.koban then
		table.insert(parts, `{Shell.commas(bundle.koban)} koban`)
	end
	if bundle.clanXp then
		table.insert(parts, `{bundle.clanXp} clan XP`)
	end
	for id, n in bundle.mats or {} do
		local m = Forge.byId[id]
		table.insert(parts, `{n} {if m then m.name else id}`)
	end
	for id, n in bundle.boosts or {} do
		local boost = Boosts.byId[id]
		table.insert(parts, `{n} {if boost then boost.name else id}`)
	end
	if bundle.looks and #bundle.looks > 0 then
		table.insert(parts, "a new look")
	end
	return if #parts > 0 then "+" .. table.concat(parts, ", +") else "Claimed"
end

-- What the server says it paid (`data.got`), else what the row promised.
local function got(reply: any, bundle: any): any
	Shell.setNow(type(reply) == "table" and reply.state and reply.state.now)
	return (type(reply) == "table" and reply.got) or bundle
end

local function giftReward(d: any, index: number): any
	local out = Orders.resolve(Orders.GIFT[index], Shell.element())
	if out.koban then
		out.koban = math.floor(out.koban * (1 + Oath.openHand(d.upgrades)) + 0.5)
	end
	return out
end

-- What waits for a tap, and the first unfinished daily Order for the lobby tracker.
function Panel.summary(d: any): any
	local out = { claim = 0, gift = 0, daily = 0, weekly = 0, story = 0, tracker = nil :: any }
	local q = quests(d)
	if not q then
		return out
	end
	local now = Shell.now()
	local today = Orders.day(now)
	if Shell.unlocked(d, "gift") and (q.gift.claimedDay or 0) < today then
		out.gift += 1
	end
	out.gift += #(d.inbox or {})
	local function count(list: any): number
		local n, claimed = 0, 0
		for _, row in list.list do
			local def = Orders.byId[row.id]
			if row.claimed then
				claimed += 1
			elseif def and isDone(row, def) then
				n += 1
			end
		end
		if #list.list > 0 and claimed == #list.list and not list.bonus then
			n += 1
		end
		return n
	end
	if Shell.unlocked(d, "orders_daily") then
		if q.daily.day == today then
			out.daily = count(q.daily)
			for _, row in q.daily.list do
				local def = Orders.byId[row.id]
				if def and not row.claimed and not isDone(row, def) then
					out.tracker = { text = textOf(def), n = row.n or 0, need = def.need }
					break
				end
			end
		end
		for _, def in Orders.PATH do
			local st = q.story[def.id]
			if st and not st.claimed and (st.n or 0) >= def.need then
				out.story += 1
			end
		end
	end
	if Shell.unlocked(d, "orders_weekly") and q.weekly.week == Orders.week(today) then
		out.weekly = count(q.weekly)
	end
	out.claim = out.gift + out.daily + out.weekly + out.story
	return out
end

-- go(screen): "recruit" | "forge" | "ninjas" | "training", from the lobby HUD.
function Panel.build(Ui: any, ProfileView: any, scene: string, go: (string) -> ())
	local T = Ui.T.color
	local B = Ui.T.button
	local s = Shell.build(Ui, ProfileView, scene, {
		name = "Orders", title = "ORDERS", mark = "Tag", art = "belt_orders",
		tabs = { { id = "GIFT", text = "GIFT" }, { id = "DAILY", text = "DAILY" }, { id = "WEEKLY", text = "WEEKLY" }, { id = "PATH", text = "CLAN PATH" } },
	})
	local panel: any = { shell = s }
	local body = s.body
	local bw, bh = 908, 440

	-- ── GIFT ──────────────────────────────────────────────────────────────────
	local gift = Ui.new("Frame", { Name = "Gift", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = body })
	local inbox = Ui.new("ScrollingFrame", { Name = "Inbox", BackgroundColor3 = T.PANEL_LO, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), Parent = gift })
	Ui.corner(inbox, 10)
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = inbox })
	Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), Parent = inbox })
	local stamps = Ui.strip(gift, 6, Enum.HorizontalAlignment.Center, { Name = "Stamps", AnchorPoint = Vector2.new(0.5, 0) }) -- one per gift day
	local streak = Ui.text(gift, { Name = "Streak", TextSize = 16, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local giftBtn = Ui.button(gift, "CLAIM", B.gold[1], B.gold[2], { Name = "ClaimGift", Size = UDim2.fromOffset(240, 56), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), TextSize = 20 })

	-- ── Lists ─────────────────────────────────────────────────────────────────
	local listing = Ui.new("Frame", { Name = "Listing", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = body })
	local resets = Ui.text(listing, { Name = "Resets", Size = UDim2.new(0.6, 0, 0, 52), Position = UDim2.fromOffset(4, 0), TextSize = 16, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
	local allBtn = Ui.button(listing, "CLAIM ALL", B.gold[1], B.gold[2], { Name = "ClaimAll", Size = UDim2.fromOffset(160, 52), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 0), TextSize = 18 })
	local list = Ui.new("ScrollingFrame", { Name = "List", Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 1, -56), BackgroundColor3 = T.PANEL_LO, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = listing })
	Ui.corner(list, 10)
	Ui.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = list })
	Ui.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), Parent = list })
	local note = s.note(body)

	local function today(): number
		return Orders.day(Shell.now())
	end

	-- After an ok reply: the toast, the coins and the sound. The sync brings the real state.
	local function paid(from: Vector2, bundle: any)
		s.toast(rewardText(bundle), "reward")
		Ui.audio.play("coinGain")
		if bundle.koban then
			s.fly(from)
		end
	end

	-- ── GIFT render ───────────────────────────────────────────────────────────
	local function renderGift(d: any)
		local q = d.quests
		local items = d.inbox or {}
		inbox.Visible = #items > 0
		local inboxH = if #items > 0 then 64 else 0
		inbox.Size = UDim2.new(1, 0, 0, inboxH)
		for _, c in inbox:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		for i, item in items do
			local card = Ui.new("Frame", { Name = `Item{i}`, Size = UDim2.fromOffset(330, 56), BackgroundColor3 = T.PANEL_HI, LayoutOrder = i, Parent = inbox })
			Ui.corner(card, 8)
			Ui.fitName(Ui.text(card, { Size = UDim2.new(0, 116, 1, 0), Position = UDim2.fromOffset(8, 0), Text = INBOX_NAME[item.kind] or "Kept for you", TextSize = 14, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left }))
			local chips = Ui.new("Frame", { Size = UDim2.fromOffset(116, 44), Position = UDim2.fromOffset(122, 6), BackgroundTransparency = 1, ClipsDescendants = true, Parent = card })
			Shell.chips(Ui, chips, item.bundle or {}, 38)
			local b = Ui.button(card, "CLAIM", B.gold[1], B.gold[2], { Name = "Claim", Size = UDim2.fromOffset(84, 52), Position = UDim2.new(1, -86, 0, 2), TextSize = 16 })
			b.Activated:Connect(function()
				local from = s.centre(b)
				s.request("InboxClaim", { item.id }, function(reply)
					paid(from, got(reply, item.bundle or {}))
					local at = table.find(items, item)
					if at then
						table.remove(items, at)
					end
				end)
			end)
		end

		local g = q.gift
		local claimedToday = (g.claimedDay or 0) >= today()
		-- Stamps already pressed in this strip. A strip just completed shows every day.
		local days_ = #Orders.GIFT
		local pressed = g.day or 0
		if claimedToday and pressed == 0 then
			pressed = days_
		end
		local c = s.compact
		local w, w7, gap = if c then 84 else 104, if c then 116 else 150, if c then 6 else 10
		local tileH = math.clamp(bh - inboxH - 74, 92, 132)
		local natural = (days_ - 1) * (w + gap) + w7
		stamps.Size = UDim2.fromOffset(math.min(natural, bw) + 6, tileH + 6)
		stamps.Position = UDim2.new(0.5, 0, 0, inboxH + 3)
		;(stamps:FindFirstChildOfClass("UIListLayout") :: UIListLayout).Padding = UDim.new(0, gap)
		for _, c in stamps:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		for i = 1, days_ do
			local last = i == days_
			local tw = if last then w7 else w
			local done = i <= pressed
			local isToday = not claimedToday and i == pressed + 1
			local t = Ui.new("Frame", { Name = `Day{i}`, Size = UDim2.fromOffset(tw, tileH), LayoutOrder = i, BackgroundColor3 = if last then Color3.fromRGB(70, 48, 20) else T.PANEL_HI, Parent = stamps })
			Ui.corner(t, 10)
			if isToday then
				Ui.stroke(t, T.PAPER, 3, true)
			end
			Ui.text(t, { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 4), Font = Ui.DISPLAY, TextSize = 15, Text = if isToday then "TODAY" else `DAY {i}` })
			local chips = Ui.new("Frame", { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 24), BackgroundTransparency = 1, Parent = t }) -- the full tile: two rewards just fit
			Shell.chips(Ui, chips, giftReward(d, i), if last then 44 else 40, Enum.HorizontalAlignment.Center)
			if done then
				local mark = Ui.new("Frame", { Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Rotation = 6, BackgroundColor3 = T.SEAL, Parent = t })
				Ui.corner(mark, 6)
				Ui.mark(mark, "Check", 18, T.WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, T.SEAL)
				t.BackgroundTransparency = 0.5
			end
		end
		local days = g.streak or 0
		streak.Text = `streak {days} {if days == 1 then "day" else "days"}`
		streak.Size, streak.Position = UDim2.fromOffset(160, 56), UDim2.new(0, 4, 1, -58)
		s.enable(giftBtn, not claimedToday and not s.busy, "gold")
		giftBtn.Text = if s.busy then "..." elseif claimedToday then "NEXT IN " .. Shell.left(Orders.dayEnds(today()) - Shell.now()) else `CLAIM DAY {pressed + 1}`
	end

	giftBtn.Activated:Connect(function()
		local d = s.data()
		if not d or not d.quests or giftBtn:GetAttribute("Disabled") then
			return
		end
		local g = d.quests.gift
		local index = (g.day or 0) + 1
		local from = s.centre(giftBtn)
		s.request("GiftClaim", {}, function(reply)
			paid(from, got(reply, giftReward(d, index)))
			local now = today()
			g.streak = if now - (g.claimedDay or 0) == 1 then (g.streak or 0) + 1 else 1
			g.claimedDay = now
			g.day = index % #Orders.GIFT
		end)
	end)

	-- ── List render ───────────────────────────────────────────────────────────
	local function rerollsLeft(d: any): number
		local free = (if Shell.unlocked(d, "reroll") then 1 else 0) + (if d.shop and d.shop.passes and d.shop.passes.patron then 1 else 0)
		-- Free ones left today plus bought ones, as the server counts them.
		return math.max(0, free - (d.quests.daily.rerolls or 0)) + (d.flags and d.flags.rerollBank or 0)
	end

	-- entry: { key, order, text, n, need, claimed, reward, claim = () -> ()?, go, reroll }
	local function addRow(entry: any)
		local c = s.compact
		local h = if c then 64 else 68
		local done = entry.n >= entry.need
		local row = Ui.new("Frame", { Name = entry.key, Size = UDim2.new(1, -12, 0, h), BackgroundColor3 = T.PANEL_HI, LayoutOrder = entry.order, Parent = list })
		Ui.corner(row, 8)
		local right = 112 -- the action
		if entry.reroll then
			right += 72
		end
		local chipsW = if c then 136 else 160
		local textW = UDim.new(1, -(right + chipsW + 20))
		Ui.fitName(Ui.text(row, { Name = "Task", Size = UDim2.new(textW.Scale, textW.Offset, 0, 34), Position = UDim2.fromOffset(10, 2), Text = entry.text, TextSize = 16, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = if entry.claimed then T.GREY else T.WHITE }), 12)
		local track = Ui.new("Frame", { Name = "Bar", Size = UDim2.fromOffset(120, 8), Position = UDim2.fromOffset(10, h - 18), BackgroundColor3 = T.PANEL_LO, Parent = row })
		Ui.corner(track, 4)
		local fill = Ui.new("Frame", { Size = UDim2.fromScale(math.clamp(entry.n / math.max(1, entry.need), 0, 1), 1), BackgroundColor3 = if done then T.LIME else JADE, Parent = track })
		Ui.corner(fill, 4)
		Ui.text(row, { Name = "Count", Size = UDim2.fromOffset(90, 16), Position = UDim2.fromOffset(138, h - 22), Text = `{math.min(entry.n, entry.need)} / {entry.need}`, TextSize = 13, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })
		local chips = Ui.new("Frame", { Name = "Reward", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -right, 0.5, 0), Size = UDim2.fromOffset(chipsW, 44), BackgroundTransparency = 1, ClipsDescendants = true, Parent = row })
		Shell.chips(Ui, chips, entry.reward, if c then 40 else 44)
		local at = UDim2.new(1, -8, 0.5, 0)
		if entry.claimed then
			local mark = Ui.new("Frame", { Size = UDim2.fromOffset(30, 30), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -56, 0.5, 0), Rotation = 6, BackgroundColor3 = T.SEAL, Parent = row })
			Ui.corner(mark, 7)
			Ui.mark(mark, "Check", 20, T.WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, T.SEAL)
		elseif done then
			local b = Ui.button(row, "CLAIM", B.gold[1], B.gold[2], { Name = "Claim", Size = UDim2.fromOffset(100, 52), AnchorPoint = Vector2.new(1, 0.5), Position = at, TextSize = 18 })
			b.Activated:Connect(function()
				entry.claim(b)
			end)
		elseif entry.go then
			local b = Ui.button(row, "GO", B.indigo[1], B.indigo[2], { Name = "Go", Size = UDim2.fromOffset(100, 52), AnchorPoint = Vector2.new(1, 0.5), Position = at, TextSize = 20 })
			b.Activated:Connect(function()
				s.close()
				go(entry.go)
			end)
		end
		if entry.reroll then
			local b = Ui.button(row, `SWAP {entry.reroll.left}`, B.ink[1], B.ink[2], { Name = "Reroll", Size = UDim2.fromOffset(64, 52), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -116, 0.5, 0), TextSize = 15 })
			b.Activated:Connect(entry.reroll.run)
		end
	end

	local function claim(kind: string, id: string, bundle: any, mark: () -> ())
		return function(button: GuiObject)
			local from = s.centre(button)
			s.request("OrderClaim", { kind, id }, function(reply)
				paid(from, got(reply, bundle))
				mark()
			end)
		end
	end

	-- kind: "daily" | "weekly"
	local function periodRows(d: any, kind: string)
		local block = d.quests[kind]
		local element = Shell.element()
		local claimedCount = 0
		for i, row in block.list do
			local def = Orders.byId[row.id]
			if not def then
				continue
			end
			local reward = Orders.resolve(def.reward, element)
			if row.claimed then
				claimedCount += 1
			end
			local done = isDone(row, def)
			local left = if kind == "daily" then rerollsLeft(d) else 0
			addRow({
				key = row.id, order = i, text = textOf(def), n = if done then def.need else row.n or 0, need = def.need,
				claimed = row.claimed == true, reward = reward,
				claim = claim(kind, row.id, reward, function()
					row.claimed = true
				end),
				go = GO[def.event],
				reroll = if kind == "daily" and not done and not row.claimed and left > 0 then {
					left = left,
					run = function()
						s.request("OrderReroll", { row.id }, function() end)
					end,
				} else nil,
			})
		end
		if #block.list > 0 then
			local reward = if kind == "daily" then Orders.DAILY_BONUS else Orders.WEEKLY_BONUS
			addRow({
				key = "bonus", order = 100,
				text = if kind == "daily" then "Claim every Order of the day" else "Claim every Order of the week",
				n = claimedCount, need = #block.list, claimed = block.bonus == true, reward = reward,
				claim = claim(kind .. "_bonus", "", reward, function()
					block.bonus = true
				end),
			})
		end
	end

	local function pathRows(d: any)
		local element = Shell.element()
		for i, def in Orders.PATH do
			local st = d.quests.story[def.id] or { n = 0, claimed = false }
			local reward = Orders.resolve(def.reward, element)
			addRow({
				key = def.id, order = if st.claimed then 100 + i else i, -- claimed rows sink
				text = def.text, n = st.n or 0, need = def.need, claimed = st.claimed == true, reward = reward,
				claim = claim("story", def.id, reward, function()
					st.claimed = true
				end),
				go = if def.id == "p_call" then "recruit" elseif def.id == "p_forge" then "forge" elseif def.id == "p_squad" then "ninjas" elseif def.id == "p_train" then "training" else nil,
			})
		end
	end

	local function resetsText(tab: string): string
		local now = Shell.now()
		if tab == "DAILY" then
			return "resets in " .. Shell.left(Orders.dayEnds(Orders.day(now)) - now)
		elseif tab == "WEEKLY" then
			return "resets in " .. Shell.left(Orders.weekEnds(Orders.week(Orders.day(now))) - now)
		end
		return "Milestones, one time each"
	end

	local LOCK = { DAILY = "orders_daily", WEEKLY = "orders_weekly", PATH = "orders_daily" }
	s.onRender = function(tab: string)
		local d = s.data()
		local q = quests(d)
		local lock = LOCK[tab]
		local locked = lock ~= nil and not Shell.unlocked(d, lock)
		gift.Visible = q ~= nil and tab == "GIFT"
		listing.Visible = q ~= nil and tab ~= "GIFT" and not locked
		note.Visible = q == nil or locked
		note.Text = if q == nil then "Loading..." else (if locked then `Opens at {Shell.lockText(lock :: string)}` else "")

		local sum = Panel.summary(d)
		s.badge("GIFT", sum.gift > 0)
		s.badge("DAILY", sum.daily > 0)
		s.badge("WEEKLY", sum.weekly > 0)
		s.badge("PATH", sum.story > 0)
		if q == nil or locked then
			return
		end
		if tab == "GIFT" then
			renderGift(d)
			return
		end
		for _, c in list:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		resets.Text = resetsText(tab)
		local open = sum.daily + sum.weekly + sum.story
		allBtn.Visible = open > 0
		s.enable(allBtn, not s.busy, "gold")
		if tab == "PATH" then
			pathRows(d)
		else
			periodRows(d, if tab == "DAILY" then "daily" else "weekly")
		end
	end

	allBtn.Activated:Connect(function()
		local from = s.centre(allBtn)
		s.request("OrderClaimAll", {}, function(reply)
			local total = got(reply, {})
			s.toast(if next(total) then rewardText(total) else "Orders claimed", "reward")
			Ui.audio.play("coinGain")
			s.fly(from)
		end)
	end)

	s.onSize = function(w: number, h: number)
		bw, bh = w, h
	end
	s.onOpen = function()
		panel.sync()
	end
	s.ready()

	-- The countdowns tick while the panel is up.
	task.spawn(function()
		while true do
			task.wait(1)
			if s.sheet.Visible and s.isOpen() and not s.busy then
				local d = s.data()
				if d and d.quests then
					if s.tab == "GIFT" then
						if (d.quests.gift.claimedDay or 0) >= today() then
							giftBtn.Text = "NEXT IN " .. Shell.left(Orders.dayEnds(today()) - Shell.now())
						end
					else
						resets.Text = resetsText(s.tab)
					end
				end
			end
		end
	end)

	-- opts: a tab id.
	function panel.open(tab: string?)
		s.open(tab)
	end
	function panel.close()
		s.close()
	end
	function panel.sync() -- the lobby tracker needs today's list once
		s.fetch("OrdersGet", {}, function(reply)
			Shell.setNow(type(reply) == "table" and reply.now)
		end)
	end
	return panel
end

return Panel
