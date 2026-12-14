-- MARKET (m7-spec 10, ui-system 4.11): PASSES, BOOSTS and LOOKS as stall cards. Only rows the
-- server says are live are shown (MarketGet), so with every id at 0 a published game has LOOKS
-- alone. Robux goes through Roblox's own dialog (client/core/Prompt); koban looks and boosts are
-- asked of the server (LooksBuy, LooksEquip, BoostLight, ShopIntent). Koban packs sit with the
-- boosts. Whatever is bought that reaches a random call (koban, 2x Koban, Luck) has ODDS on its
-- card, so the odds show before buying.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boosts = require(ReplicatedStorage.Shared.Boosts)
local Clan = require(ReplicatedStorage.Shared.Clan)
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local Products = require(ReplicatedStorage.Shared.Products)
local Recruit = require(ReplicatedStorage.Shared.Recruit)
local Shop = require(ReplicatedStorage.Shared.Shop)

local Prompt = require(script.Parent.Parent.Parent:WaitForChild("Client"):WaitForChild("Core"):WaitForChild("Prompt"))
local Shell = require(script.Parent.Parent:WaitForChild("kit"):WaitForChild("Shell"))

local Panel = {}

local GOLD = Color3.fromRGB(255, 196, 48)
local TEAM = Color3.fromRGB(110, 70, 200)
local SLOT_TEXT = { crest = "CREST", title = "TITLE", dye = "DYE", mark = "MARK" }
local BOOST_MARK = { drum = "Rally", wind = "Wind", bell = "Pip" }
local ARRIVE = 30 -- s a card waits for the grant before it says the purchase is safe

-- odds: the Recruit panel's ODDS sheet, so both screens show the same one.
function Panel.build(Ui: any, ProfileView: any, scene: string, odds: any)
	local T = Ui.T.color
	local B = Ui.T.button
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local s = Shell.build(Ui, ProfileView, scene, {
		name = "Market", title = "MARKET", mark = "Lantern", art = "belt_market", header = "market",
		tabs = { { id = "PASSES", text = "PASSES" }, { id = "BOOSTS", text = "BOOSTS" }, { id = "LOOKS", text = "LOOKS" } },
	})
	s.tab = "LOOKS"
	local panel: any = { shell = s }
	local body = s.body
	local bw, bh = 908, 446

	local live: { [string]: any } = {} -- [key] = { key, id, kind } from MarketGet
	local priceText: { [string]: string } = {}
	local asked: { [string]: boolean } = {}
	local pending: { [number]: any } = {} -- [product or pass id] = { key, at }
	local slot = Cosmetics.SLOTS[1]

	local function strip(name: string): ScrollingFrame
		local f = Ui.new("ScrollingFrame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), Parent = body })
		Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = f })
		return f
	end
	local passes, boosts = strip("Passes"), strip("Boosts")
	local looks = Ui.new("Frame", { Name = "Looks", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = body })
	local grid = Ui.new("ScrollingFrame", { Name = "Grid", Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 1, -62), BackgroundColor3 = T.PANEL_LO, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = looks })
	Ui.corner(grid, 10)
	local cells = Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(134, 156), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = grid })
	Ui.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), Parent = grid })
	local slotRow = Ui.strip(looks, 8, nil, { Name = "Slots" }) -- one per slot, then it scrolls
	local slotButtons = {}
	for i, id in Cosmetics.SLOTS do
		local b = Ui.new("TextButton", { Name = id, Text = SLOT_TEXT[id] or string.upper(id), Size = UDim2.fromOffset(130, 56), LayoutOrder = i, Font = Ui.DISPLAY, TextSize = 17, AutoButtonColor = true, BackgroundColor3 = T.PANEL_HI, TextColor3 = T.STEEL, Parent = slotRow })
		Ui.fitName(b)
		Ui.corner(b, 8)
		Ui.motion.press(b)
		slotButtons[id] = b
		b.Activated:Connect(function()
			Ui.audio.play("click")
			slot = id
			grid.CanvasPosition = Vector2.zero
			s.render()
		end)
	end

	local function clear(f: GuiObject)
		for _, c in f:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
	end

	local function shop(d: any): any
		return d.shop or {}
	end
	local function owns(d: any, passKey: string): boolean
		local p = shop(d).passes
		return p ~= nil and p[passKey] == true
	end

	-- Three pips until the player's own price loads.
	local function price(key: string): string
		local row = live[key]
		if row and not priceText[key] and not asked[key] then
			asked[key] = true
			Prompt.price(row.id, row.kind, function(text)
				priceText[key] = text
				task.defer(function()
					if s.sheet.Visible then
						s.render()
					end
				end)
			end)
		end
		return priceText[key] or "• • •"
	end

	local function waiting(key: string): boolean
		local row = live[key]
		return row ~= nil and pending[row.id] ~= nil
	end

	local function buy(key: string)
		local row = live[key]
		if not row or pending[row.id] then
			return
		end
		s.request("ShopIntent", { key }, function(reply)
			local id = type(reply) == "table" and reply.id or row.id
			local entry = { key = key }
			pending[row.id] = entry
			Prompt.buy(key, id, row.kind)
			task.delay(ARRIVE, function()
				if pending[row.id] == entry then
					pending[row.id] = nil
					s.toast("Your purchase is safe. It will arrive shortly.", "info")
					s.render()
				end
			end)
		end)
	end
	Prompt.onCancel(function(id: number)
		if pending[id] then
			pending[id] = nil
			s.render()
		end
	end)

	local function card(parent: GuiObject, name: string, order: number): Frame
		local c = s.compact
		local f = Ui.new("Frame", { Name = name, Size = UDim2.fromOffset(if c then 200 else 220, bh - 10), BackgroundColor3 = T.PANEL_HI, LayoutOrder = order, Parent = parent })
		Ui.corner(f, 14)
		local spine = Ui.new("Frame", { Name = "Spine", Size = UDim2.new(1, -28, 0, 4), Position = UDim2.fromOffset(14, 0), BackgroundColor3 = GOLD, Parent = f })
		Ui.corner(spine, 2)
		return f
	end

	local function priceButton(parent: GuiObject, key: string, label: string, props: { [string]: any }): TextButton
		local text = if waiting(key) then "• • •" else price(key)
		local b = Ui.button(parent, if label ~= "" then `{label}\n{text}` else text, B.go[1], B.go[2], props)
		b.Name = key
		s.enable(b, not waiting(key) and not s.busy, "go")
		b.Activated:Connect(function()
			if not b:GetAttribute("Disabled") then
				buy(key)
			end
		end)
		return b
	end

	-- ODDS on a card: the player's real odds, or with `lucky` the ones the Luck pass would give.
	local function oddsButton(parent: GuiObject, lucky: boolean, props: { [string]: any })
		local see = Ui.button(parent, "ODDS", B.indigo[1], B.indigo[2], props)
		see.Name = "Odds"
		see.Activated:Connect(function()
			s.request("RecruitGet", {}, function(state)
				if not Ui.panelOpen(s.sheet) then
					return -- the Market closed while it asked
				end
				if lucky and not state.lucky then
					state = table.clone(state)
					state.lucky = true
					state.preview = true -- labelled "with a Luck Pass": the player does not have it
					state.odds = Recruit.oddsList(state.next, state.scrollId, true)
				end
				odds.open(state)
			end)
		end)
	end

	-- What Luck changes, in numbers, on the standard call.
	local function luckText(): string
		local a, b = Recruit.TABLES.standard, Recruit.weightsOf("standard", true)
		return string.format("Better odds on your calls. Standard call: Epic %g%% to %g%%, Legendary %g%% to %g%%. Guarantees stay the same.", a.Epic / 100, b.Epic / 100, a.Legendary / 100, b.Legendary / 100)
	end

	local function renderPasses(d: any)
		clear(passes)
		local n = 0
		for i, row in Shop.rows do
			if row.tab ~= "passes" or not Shop.sold(row) or not live[row.key] then
				continue
			end
			n += 1
			local f = card(passes, row.key, i)
			local h = bh - 10
			local gated = Shop.policyGated(row) -- reaches a random call: ODDS on the card
			local art = if h >= 290 and not gated then 96 else 0
			if art > 0 then
				local a = Ui.new("Frame", { Size = UDim2.new(1, -16, 0, art), Position = UDim2.fromOffset(8, 10), BackgroundColor3 = T.PANEL_LO, Parent = f })
				Ui.corner(a, 10)
				Ui.mark(a, "Pip", 56, GOLD, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, T.PANEL_LO)
			end
			local y = art + 14
			Ui.fitName(Ui.text(f, { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.fromOffset(6, y), Font = Ui.DISPLAY, TextSize = 19, Text = row.name }))
			local text = if row.key == "luck" then luckText() else row.text or ""
			if gated then
				oddsButton(f, row.key == "luck", { Size = UDim2.new(1, -16, 0, 52), Position = UDim2.new(0, 8, 1, -112), TextSize = 18 })
			end
			Ui.text(f, { Size = UDim2.new(1, -16, 0, math.max(30, h - y - 24 - (if gated then 122 else 66))), Position = UDim2.fromOffset(8, y + 26), Text = text, TextSize = 14, TextColor3 = T.MUTE, TextWrapped = true, TextScaled = false, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd })
			if owns(d, row.key) then
				local stamp = Ui.new("Frame", { Name = "Owned", Size = UDim2.fromOffset(130, 44), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Rotation = -8, BackgroundColor3 = T.SEAL, Parent = f })
				Ui.corner(stamp, 8)
				Ui.text(stamp, { Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 22, Text = "OWNED" })
			else
				priceButton(f, row.key, "", { Size = UDim2.new(1, -16, 0, 52), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), TextSize = 20 })
			end
		end
		return n
	end

	local function banked(d: any, id: string): (number, number)
		local row = shop(d).boosts and shop(d).boosts[id]
		if not row then
			return 0, 0
		end
		return row.charges or 0, math.max(0, (row["until"] or 0) - Shell.now())
	end

	local function renderBoosts(d: any)
		clear(boosts)
		for i, boost in Boosts.list do
			local one, three = `{boost.id}_1`, `{boost.id}_3`
			local charges, left = banked(d, boost.id)
			local sold = (live[one] or live[three]) and Shop.sold(Shop.byKey[one])
			if not sold and charges == 0 and left == 0 then
				continue
			end
			local f = card(boosts, boost.id, i)
			local h = bh - 10
			Ui.mark(f, BOOST_MARK[boost.id] or "Pip", 24, GOLD, { Position = UDim2.fromOffset(8, 10) }, T.PANEL_HI)
			Ui.fitName(Ui.text(f, { Size = UDim2.new(1, -44, 0, 26), Position = UDim2.fromOffset(38, 8), Font = Ui.DISPLAY, TextSize = 18, Text = boost.name, TextXAlignment = Enum.TextXAlignment.Left }))
			local tag = Ui.new("Frame", { Size = UDim2.fromOffset(116, 20), Position = UDim2.fromOffset(8, 36), BackgroundColor3 = TEAM, Parent = f })
			Ui.corner(tag, 6)
			Ui.text(tag, { Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 14, Text = "WHOLE TEAM" })
			Ui.text(f, { Size = UDim2.new(1, -16, 0, math.max(30, h - 196)), Position = UDim2.fromOffset(8, 60), Text = boost.text, TextSize = 14, TextColor3 = T.MUTE, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd })
			local minutes = if left > 0 then ` . lit {math.ceil(left / 60)} min` else ""
			Ui.text(f, { Name = "Banked", Size = UDim2.new(1, -12, 0, 18), Position = UDim2.new(0, 6, 1, -132), TextSize = 14, Text = `banked {charges}{minutes}` })
			if charges > 0 then
				local b = Ui.button(f, "LIGHT", B.gold[1], B.gold[2], { Name = "Light", Size = UDim2.new(1, -12, 0, 52), Position = UDim2.new(0, 6, 1, -112), TextSize = 20 })
				s.enable(b, not s.busy, "gold")
				b.Activated:Connect(function()
					if b:GetAttribute("Disabled") then
						return
					end
					local row = shop(d).boosts[boost.id]
					s.request("BoostLight", { boost.id }, function()
						local now = Shell.now()
						row.charges = math.max(0, (row.charges or 0) - 1)
						row["until"] = math.max(now, row["until"] or 0) + Boosts.MINUTES * 60
						s.toast(`{boost.name} is lit for your team`, "team")
					end)
				end)
			end
			local bank = charges < Boosts.BANK_CAP
			for j, key in { one, three } do
				if bank and live[key] and Shop.sold(Shop.byKey[key]) then
					priceButton(f, key, if j == 1 then "x1" else "x3", { Size = UDim2.new(0.5, -9, 0, 52), Position = UDim2.new((j - 1) * 0.5, if j == 1 then 6 else 3, 1, -56), TextSize = 15 })
				end
			end
		end
		-- Koban packs: MarketGet leaves them out for a player whose paid random items are restricted.
		for i, row in Shop.rows do
			if row.tab ~= "boosts" or not row.paidKoban or not live[row.key] or not Shop.sold(row) then
				continue
			end
			local amount = (Products.byKey[row.key].bundle or {}).koban
			if not amount then
				continue
			end
			local f = card(boosts, row.key, 100 + i)
			local h = bh - 10
			Ui.koban(f, 24, UDim2.fromOffset(8, 10))
			Ui.fitName(Ui.text(f, { Size = UDim2.new(1, -44, 0, 26), Position = UDim2.fromOffset(38, 8), Font = Ui.DISPLAY, TextSize = 18, Text = row.name, TextXAlignment = Enum.TextXAlignment.Left }))
			Ui.text(f, { Name = "Amount", Size = UDim2.new(1, -12, 0, 26), Position = UDim2.fromOffset(6, 40), Font = Ui.DISPLAY, TextSize = 22, TextColor3 = GOLD, Text = `+{Shell.commas(amount)} koban` })
			Ui.text(f, { Size = UDim2.new(1, -16, 0, math.max(30, h - 196)), Position = UDim2.fromOffset(8, 70), Text = "Koban calls ninjas at random. It also pays for looks, the Forge and Training.", TextSize = 14, TextColor3 = T.MUTE, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd })
			oddsButton(f, false, { Size = UDim2.new(1, -12, 0, 52), Position = UDim2.new(0, 6, 1, -112), TextSize = 18 })
			priceButton(f, row.key, "", { Size = UDim2.new(1, -12, 0, 52), Position = UDim2.new(0, 6, 1, -56), TextSize = 20 })
		end
	end

	local function levelOf(look: any): number?
		local u = Clan.byId[`look_{look.id}`]
		return u and u.level
	end

	local function owned(d: any, look: any): boolean
		local cos = shop(d).cosmetics
		if cos and cos.owned and cos.owned[look.id] then
			return true
		end
		if look.source == "unlock" then
			return Shell.unlocked(d, `look_{look.id}`)
		end
		return look.source == "pass" and owns(d, look.pass)
	end

	-- A small picture of the look: a crest seal, a mark ring, scarf bands or the title on paper.
	local function swatch(parent: GuiObject, look: any)
		local color = look.color or T.PAPER
		local box = Ui.new("Frame", { Name = "Look", Size = UDim2.fromOffset(56, 56), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), BackgroundColor3 = T.PANEL_LO, ClipsDescendants = true, Parent = parent })
		Ui.corner(box, 10)
		if look.slot == "crest" then
			local seal = Ui.new("Frame", { Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = 5, BackgroundColor3 = color, Parent = box })
			Ui.corner(seal, 8)
			Ui.stroke(seal, T.PAPER, 2, true)
			local glyph = Ui.mark(seal, `Crest_{look.shape}`, 28, T.WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, color)
			if #glyph:GetChildren() == 0 then -- no glyph for this shape: its first letter
				Ui.text(seal, { Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 22, Text = string.sub(look.name, 1, 1) })
			end
		elseif look.slot == "mark" then
			local ring = Ui.new("Frame", { Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Parent = box })
			Ui.corner(ring, 20)
			Ui.stroke(ring, color, 5, true)
		elseif look.slot == "dye" then
			for i = 0, 1 do
				Ui.new("Frame", { Size = UDim2.fromOffset(80, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(28, 20 + i * 20), Rotation = -20, BackgroundColor3 = color:Lerp(Color3.new(0, 0, 0), i * 0.2), Parent = box })
			end
		else
			local paper = Ui.new("Frame", { Size = UDim2.fromOffset(48, 24), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = -4, BackgroundColor3 = T.PAPER, Parent = box })
			Ui.corner(paper, 4)
			Ui.text(paper, { Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 18, TextColor3 = T.INK, NoStroke = true, Text = "Aa" })
		end
	end

	local function renderLooks(d: any)
		clear(grid)
		for id, b in slotButtons do
			b.BackgroundColor3 = if slot == id then T.PAPER else T.PANEL_HI
			b.TextColor3 = if slot == id then T.INK else T.STEEL
		end
		local cos = shop(d).cosmetics or { owned = {}, equipped = {} }
		local koban = s.koban()
		for i, look in Cosmetics.list do
			if look.slot ~= slot then
				continue
			end
			local has = owned(d, look)
			-- A pass look shows once its pass is on sale or owned (never a card for an id of 0).
			if look.source == "pass" and not has and not live[look.pass] then
				continue
			end
			local on = cos.equipped[slot] == look.id and has
			local f = Ui.new("Frame", { Name = look.id, BackgroundColor3 = T.PANEL_HI, LayoutOrder = (if has then 0 else 1000) + i, Parent = grid })
			Ui.corner(f, 10)
			if on then
				Ui.stroke(f, T.PAPER, 3, true)
			end
			swatch(f, look)
			Ui.text(f, { Name = "Name", Size = UDim2.new(1, -8, 0, 34), Position = UDim2.fromOffset(4, 64), Text = look.name, TextSize = 14, TextWrapped = true })
			local label, kind, tap = "", "indigo", nil :: (() -> ())?
			local off = false
			if on then
				label, kind = "EQUIPPED", "ink"
				tap = function()
					s.request("LooksEquip", { slot, "" }, function()
						cos.equipped[look.slot] = nil
					end)
				end
			elseif has then
				label, kind = "EQUIP", "go"
				tap = function()
					s.request("LooksEquip", { look.slot, look.id }, function()
						cos.equipped[look.slot] = look.id
						Ui.audio.play("equip")
					end)
				end
			elseif look.source == "koban" then
				label, kind, off = `{Shell.commas(look.price)} koban`, "gold", koban < look.price
				tap = function()
					if koban < look.price then
						s.toast(`Short {Shell.commas(look.price - koban)} koban`, "error")
						return
					end
					s.request("LooksBuy", { look.id }, function()
						cos.owned[look.id] = true
						d.wallet.koban -= look.price
						Ui.audio.play("coinGain")
					end)
				end
			elseif look.source == "unlock" then
				label, off = `Clan Level {levelOf(look) or "?"}`, true
			elseif look.source == "path" then
				label, off = "Clan Path", true
			else
				label, kind = "PASS", "gold"
				tap = function()
					s.setTab("PASSES")
				end
			end
			local b = Ui.button(f, label, B[kind][1], B[kind][2], { Name = "Action", Size = UDim2.new(1, -8, 0, 52), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), TextSize = 15 })
			s.enable(b, not off and not s.busy, kind)
			b.Activated:Connect(function()
				if tap and not s.busy then
					tap()
				end
			end)
		end
	end

	-- PASSES and BOOSTS only exist while something live, or a banked charge, is behind them.
	local function sections(d: any)
		local anyPass, anyBoost = false, false
		for _, row in Shop.rows do
			if live[row.key] and Shop.sold(row) then
				anyPass = anyPass or row.tab == "passes"
				anyBoost = anyBoost or row.tab == "boosts"
			end
		end
		for _, boost in Boosts.list do
			local charges, left = banked(d, boost.id)
			anyBoost = anyBoost or charges > 0 or left > 0
		end
		s.setHidden("PASSES", not anyPass)
		s.setHidden("BOOSTS", not anyBoost)
	end

	s.onRender = function(_tab: string)
		local d = s.data()
		sections(d)
		-- sections() may have hidden the tab that was asked for
		if s.hidden[s.tab] then
			s.tab = "LOOKS"
			s.render()
			return
		end
		passes.Visible = s.tab == "PASSES"
		boosts.Visible = s.tab == "BOOSTS"
		looks.Visible = s.tab == "LOOKS"
		if passes.Visible then
			renderPasses(d)
		elseif boosts.Visible then
			renderBoosts(d)
		else
			renderLooks(d)
		end
	end

	s.onSize = function(w: number, h: number, c: boolean)
		bw, bh = w, h
		local cw = if c then 134 else 176
		cells.CellSize = UDim2.fromOffset(cw, 156)
		local chip = if c then 130 else 150
		for _, id in Cosmetics.SLOTS do
			slotButtons[id].Size = UDim2.fromOffset(chip, 56)
		end
		Ui.fitStrip(slotRow, 0, 0, math.min(#Cosmetics.SLOTS * (chip + 8) - 8, w), 56)
	end
	s.onOpen = function()
		s.fetch("MarketGet", {}, function(reply)
			table.clear(live)
			for _, row in type(reply) == "table" and reply.rows or {} do
				live[row.key] = row
			end
		end)
	end
	s.ready()

	task.spawn(function()
		local granted = remotes:WaitForChild("ShopGranted", 60)
		if not granted then
			return
		end
		granted.OnClientEvent:Connect(function(key: string)
			local row = live[key]
			if row then
				pending[row.id] = nil
			end
			local def = Shop.byKey[key]
			s.toast(`{if def then def.name else "Your purchase"} arrived`, "reward")
			if s.sheet.Visible then
				s.render()
			end
		end)
	end)

	-- opts: a tab id.
	function panel.open(tab: string?)
		s.open(tab)
	end
	function panel.close()
		odds.close()
		s.close()
	end
	return panel
end

return Panel
