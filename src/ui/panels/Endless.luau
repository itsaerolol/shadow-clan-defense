-- The Endless gate's sheet (EN-1): the party picks a map the leader has opened, sees the best
-- waves and starts. A small sheet of its own, not the Clan Map. It draws the PartyState view and
-- sends the party remotes the server already guards; closing it leaves the party.
-- Every list here (maps, party places, best waves) is built from its data and scrolls, so a
-- fourth map or a bigger party needs no layout change.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = require(Shared:WaitForChild("Maps"))
local Ranks = require(Shared:WaitForChild("Ranks"))
local Strings = require(Shared:WaitForChild("Strings"))

local Endless = {}

local MAP_CARD = Vector2.new(176, 56)
local SLOT = Vector2.new(74, 56)
local GAP = 8
local PAD = 8 -- inside a scrolling row: room for rims, corner badges and the scroll bar

function Endless.build(Ui: any, ProfileView: any, remotes: Instance, scene: string)
	local T = Ui.T.color
	local B = Ui.T.button
	local player = Players.LocalPlayer
	local p: any = { state = nil }
	local armed: number? = nil -- the member a first tap asked to remove
	local board: { any }? = nil -- nil: not read yet

	local backdrop = Ui.new("TextButton", { Name = "EndlessBackdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Visible = false, Parent = Ui.screen("Backdrop", scene) })
	local sheet = Ui.new("Frame", { Name = "Endless", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(720, 420), BackgroundColor3 = T.PANEL, BackgroundTransparency = 0.02, Visible = false, Active = true, ZIndex = 5, Parent = Ui.layer("Panels", scene) })
	Ui.corner(sheet, 14)
	Ui.stroke(sheet, T.LINE, 2, true)
	Ui.panelArt(sheet, "panel_lacquer")
	local header = Ui.header(sheet, Strings["endless.title"], Ui.T.header.default, "Gate")
	local close = Ui.seal(sheet, { Position = UDim2.new(1, -8, 0, 4) })

	local function invoke(name: string, ...)
		local args = { ... }
		task.spawn(function()
			local ok, text = remotes:WaitForChild(name):InvokeServer(table.unpack(args))
			if not ok and text then
				Ui.toast(text, "error")
			end
		end)
	end
	local function isLeader(): boolean
		return p.state ~= nil and p.state.leader == player.UserId
	end

	-- A scrolling strip: one row (X) or one column (Y) of fixed-size items.
	local function scroller(name: string, direction: Enum.ScrollingDirection, gap: number): ScrollingFrame
		local x = direction == Enum.ScrollingDirection.X
		local f = Ui.new("ScrollingFrame", {
			Name = name, BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
			ScrollingDirection = direction, CanvasSize = UDim2.new(),
			AutomaticCanvasSize = if x then Enum.AutomaticSize.X else Enum.AutomaticSize.Y,
			ZIndex = 6, Parent = sheet,
		})
		Ui.new("UIListLayout", { FillDirection = if x then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, gap), Parent = f })
		if x then
			Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, PAD), Parent = f })
		end
		return f
	end

	-- A symbol on a button's corner (crown: leader, check: ready, lock, cross): never a word
	-- beside a name. `right` picks the corner.
	local function badge(b: GuiObject, name: string, mark: string, color: Color3, right: boolean): Frame
		local f = Ui.new("Frame", { Name = name, Size = UDim2.fromOffset(20, 20), AnchorPoint = Vector2.new(0.5, 0.5), Position = if right then UDim2.new(1, -7, 0, 3) else UDim2.fromOffset(7, 3), BackgroundColor3 = T.INK, ZIndex = 10, Visible = false, Parent = b })
		Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = f })
		Ui.stroke(f, color, 1.5, true)
		local m = Ui.mark(f, mark, 14, color, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 11 }, T.INK)
		for _, part in m:GetDescendants() do
			if part:IsA("GuiObject") then
				part.ZIndex += 11
			end
		end
		return f
	end

	-- A button's words, kept off its edges and on one line.
	local function oneLine(b: TextButton)
		b.TextTruncate = Enum.TextTruncate.AtEnd
		local words = b:FindFirstChild("Face") :: TextLabel?
		if words then
			words.Position, words.Size = UDim2.fromOffset(5, 0), UDim2.new(1, -10, 1, 0)
		end
	end

	-- The maps, in their data order.
	local maps = scroller("Maps", Enum.ScrollingDirection.X, GAP)
	local mapButtons: { [string]: { button: TextButton, lock: Frame } } = {}
	for i, row in Maps.list do
		local b = Ui.button(maps, string.upper(row.name), B.ink[1], B.ink[2], { Name = row.id, Size = UDim2.fromOffset(MAP_CARD.X, MAP_CARD.Y), LayoutOrder = i, TextSize = 20, ZIndex = 6 })
		oneLine(b)
		mapButtons[row.id] = { button = b, lock = badge(b, "Lock", "Lock", T.GOLD, true) }
		b.Activated:Connect(function()
			local s = p.state
			if not s then
				return
			end
			if not s.mapsOpen[row.id] then
				local before = row.unlock and Maps.row(row.unlock)
				Ui.toast(string.format(Strings["endless.locked"], if before then before.name else row.name), "info")
			elseif not isLeader() then
				Ui.toast(Strings["endless.leaderPicks"], "info")
			elseif s.map ~= row.id then
				invoke("PartySetMap", row.id)
			end
		end)
	end

	local function label(name: string, size: number, color: Color3, props: { [string]: any }?): TextLabel
		local t = Ui.text(sheet, { Name = name, Text = "", TextSize = size, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 })
		for k, v in props or {} do
			(t :: any)[k] = v
		end
		return t
	end
	local rules = label("Rules", 15, T.MUTE, { TextWrapped = true, Text = Strings["endless.rules"], TextYAlignment = Enum.TextYAlignment.Top })
	local best = label("Best", 20, T.GOLD, { Font = Ui.DISPLAY })

	-- The party: as many places as it holds. The leader taps a member twice to remove them; an
	-- open place invites.
	local party = scroller("Party", Enum.ScrollingDirection.X, 6)
	local slots: { any } = {}
	local function slot(i: number): any
		if slots[i] then
			return slots[i]
		end
		local b = Ui.button(party, "", B.indigo[1], B.indigo[2], { Name = `Member{i}`, Size = UDim2.fromOffset(SLOT.X, SLOT.Y), LayoutOrder = i, TextSize = 14, ZIndex = 6 })
		oneLine(b)
		local plus = Ui.mark(b, "Plus", 22, Ui.WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 8 })
		for _, part in plus:GetDescendants() do
			if part:IsA("GuiObject") then
				part.ZIndex += 8
			end
		end
		slots[i] = { button = b, plus = plus, leader = badge(b, "Leader", "Crown", T.GOLD, false), ready = badge(b, "Ready", "Check", T.NEXT, true), remove = badge(b, "Remove", "Close", Ui.WHITE, true) }
		b.Activated:Connect(function()
			local s = p.state
			local m = s and s.members[i]
			if not s then
				return
			end
			if not m then
				p.openInvites()
			elseif isLeader() and m.userId ~= player.UserId then
				if armed ~= m.userId then
					armed = m.userId
					p.render()
					task.delay(3, function()
						if armed == m.userId then
							armed = nil
							p.render()
						end
					end)
				else
					armed = nil
					invoke("PartyKick", m.userId)
				end
			end
		end)
		return slots[i]
	end

	local boardTitle = label("BoardTitle", 16, T.PAPER, { Font = Ui.DISPLAY, Text = Strings["endless.board"] })
	local boardList = scroller("Board", Enum.ScrollingDirection.Y, 3)
	local boardRows: { { frame: Frame, name: TextLabel, wave: TextLabel } } = {}
	local rowHeight = 28
	local function boardRow(i: number): any
		if not boardRows[i] then
			local f = Ui.new("Frame", { Name = `Rank{i}`, BackgroundColor3 = T.PANEL_HI, BackgroundTransparency = 0.2, LayoutOrder = i, ZIndex = 6, Parent = boardList })
			Ui.corner(f, 4)
			local name = Ui.text(f, { Size = UDim2.new(1, -56, 1, 0), Position = UDim2.fromOffset(8, 0), Text = "", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7 })
			local wave = Ui.text(f, { Size = UDim2.new(0, 44, 1, 0), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Text = "", Font = Ui.DISPLAY, TextSize = 15, TextColor3 = T.GOLD, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 7 })
			boardRows[i] = { frame = f, name = name, wave = wave }
		end
		boardRows[i].frame.Size = UDim2.new(1, -6, 0, rowHeight)
		return boardRows[i]
	end
	local boardNote = label("BoardNote", 14, T.MUTE, { TextWrapped = true })

	local invite = Ui.button(sheet, Strings["endless.invite"], B.indigo[1], B.indigo[2], { Name = "Invite", TextSize = 20, ZIndex = 6 })
	local privacy = Ui.button(sheet, Strings["endless.open"], B.indigo[1], B.indigo[2], { Name = "Privacy", TextSize = 20, ZIndex = 6 })
	local start = Ui.button(sheet, Strings["endless.start"], B.go[1], B.go[2], { Name = "Start", TextSize = 26, ZIndex = 6 })
	Ui.shine(start)

	function p.openInvites()
		local mission = Ui.panels and Ui.panels.mission
		if mission then
			mission.actions.openInvites() -- the party's invite sheet (PartyInvite)
		end
	end

	local function renderBoard()
		local rows = board or {}
		for i, row in rows do
			local r = boardRow(i)
			r.frame.Visible = true
			r.name.Text = `{row.rank}. {row.name}`
			r.wave.Text = tostring(row.score)
		end
		for i = #rows + 1, #boardRows do
			boardRows[i].frame.Visible = false
		end
		boardNote.Visible = #rows == 0
		boardNote.Text = Strings[if board == nil then "endless.boardWait" else "endless.boardEmpty"]
	end

	function p.render()
		local s = p.state
		if not s then
			return
		end
		for id, card in mapButtons do
			local open = s.mapsOpen[id]
			local fill = if s.map == id then B.go else B.ink
			Ui.setButtonColors(card.button, fill[1], fill[2])
			Ui.dimButton(card.button, not open)
			card.button.TextColor3 = if open then Ui.WHITE else T.MUTE
			card.lock.Visible = not open
		end
		local data = ProfileView.data
		local mine = data and data.progress and data.progress.endless and data.progress.endless.best or 0
		best.Text = if mine > 0 then string.format(Strings["endless.best"], mine) else Strings["endless.noBest"]
		local places = math.max(s.max, #s.members)
		for i = 1, places do
			local c, m = slot(i), s.members[i]
			local removing = m ~= nil and armed == m.userId
			c.button.Visible = true
			c.button.Text = if m then m.name else ""
			c.plus.Visible = m == nil
			c.leader.Visible = m ~= nil and m.leader
			c.ready.Visible = m ~= nil and m.ready and not m.leader and not removing
			c.remove.Visible = removing
			local fill = if removing then B.danger elseif m then B.ink else B.indigo
			Ui.setButtonColors(c.button, fill[1], fill[2])
		end
		for i = places + 1, #slots do
			slots[i].button.Visible = false
		end
		renderBoard()
		privacy.Text = Strings[if s.privacy == "Friends" then "endless.friends" else "endless.open"]
		Ui.dimButton(privacy, not isLeader())
		local quiet = if isLeader() then B.indigo else B.indigoOff
		Ui.setButtonColors(privacy, quiet[1], quiet[2])
		privacy.TextColor3 = if isLeader() then Ui.WHITE else T.MUTE
		local me
		for _, m in s.members do
			if m.userId == player.UserId then
				me = m
			end
		end
		local text, fill
		if s.state ~= "Forming" then
			local left = math.ceil(s.departLeft or s.departIn or 0)
			-- A member who un-readies stops the countdown, so their button says that.
			text = if isLeader() then string.format(Strings["endless.departing"], left) else Strings["endless.unready"]
			fill = B.ink
		elseif isLeader() then
			text = Strings[if s.canStart then "endless.start" else "endless.waiting"]
			fill = if s.canStart then B.go else B.disabled
		else
			local ready = me ~= nil and me.ready
			text = Strings[if ready then "endless.unready" else "endless.ready"]
			fill = if ready then B.ink else B.go
		end
		start.Text = text
		start.TextSize = if #text > 12 then 20 else 26
		Ui.setButtonColors(start, fill[1], fill[2])
	end

	invite.Activated:Connect(function()
		p.openInvites()
	end)
	privacy.Activated:Connect(function()
		if isLeader() then
			invoke("PartySetPrivacy", if p.state.privacy == "Open" then "Friends" else "Open")
		end
	end)
	start.Activated:Connect(function()
		local s = p.state
		if not s then
			return
		end
		if isLeader() then
			if s.state == "Departing" then
				invoke("PartyReady", false)
			elseif s.canStart then
				invoke("PartyStart")
			else
				Ui.toast(Strings["endless.waiting"], "info")
			end
			return
		end
		for _, m in s.members do
			if m.userId == player.UserId then
				invoke("PartyReady", not m.ready)
			end
		end
	end)
	close.Activated:Connect(function()
		invoke("PartyLeave")
	end)

	local function layout()
		local c = Ui.compact()
		local w, h = 720, 440
		if c then
			w, h = 690, Ui.panelHeight(sheet.Parent :: GuiObject, 354)
		end
		sheet.Size = UDim2.fromOffset(w, h)
		Ui.headerFit(header, 180, c)
		local edge = 16
		local top = if c then 54 else 70
		local stripH = MAP_CARD.Y + 2 * PAD
		maps.Position, maps.Size = UDim2.fromOffset(edge - 4, top), UDim2.fromOffset(w - 2 * edge + 8, stripH)
		local y = top + stripH + (if c then 2 else 14)
		local colW = math.floor(w / 2) - edge - 6
		local rightX = math.floor(w / 2) + 6
		local foot = h - 56 - 10
		rules.Position, rules.Size = UDim2.fromOffset(edge, y), UDim2.fromOffset(colW, 34)
		best.Position, best.Size = UDim2.fromOffset(edge, y + (if c then 36 else 50)), UDim2.fromOffset(colW, 24)
		party.Position, party.Size = UDim2.fromOffset(edge - 4, y + (if c then 60 else 96)), UDim2.fromOffset(colW + 8, SLOT.Y + 2 * PAD)
		boardTitle.Position, boardTitle.Size = UDim2.fromOffset(rightX, y), UDim2.fromOffset(colW, 18)
		rowHeight = if c then 22 else 28
		boardList.Position, boardList.Size = UDim2.fromOffset(rightX, y + 22), UDim2.fromOffset(colW, math.max(44, foot - (y + 22) - 8))
		boardNote.Position, boardNote.Size = UDim2.fromOffset(rightX, y + 24), UDim2.fromOffset(colW, 36)
		invite.Position, invite.Size = UDim2.fromOffset(edge, foot), UDim2.fromOffset(150, 56)
		privacy.Position, privacy.Size = UDim2.fromOffset(edge + 158, foot), UDim2.fromOffset(150, 56)
		start.Position, start.Size = UDim2.fromOffset(w - edge - 260, foot), UDim2.fromOffset(260, 56)
		p.render()
	end
	Ui.onLayout(layout)
	;(sheet.Parent :: GuiObject):GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	ProfileView.changed:Connect(function()
		if sheet.Visible then
			p.render()
		end
	end)

	local function readBoard()
		task.spawn(function()
			local ok, _, _, reply = remotes:WaitForChild("RanksGet"):InvokeServer(Ranks.byId.endless.id, "world")
			if ok and type(reply) == "table" then
				board = reply.rows
			else
				board = board or {}
			end
			renderBoard()
		end)
	end

	function p.open(state: any)
		p.state = state
		if Ui.panelOpen(sheet) then
			p.render()
			return
		end
		armed = nil
		Ui.showPanel(sheet, { backdrop = backdrop, scene = scene, home = UDim2.fromScale(0.5, 0.5), render = p.render })
		task.defer(function()
			layout() -- the layer has its size once shown
			-- Bring the picked map into view; canvas positions are in screen pixels.
			for i, row in Maps.list do
				if p.state and row.id == p.state.map then
					local px = maps.AbsoluteSize.X / math.max(1, maps.Size.X.Offset)
					maps.CanvasPosition = Vector2.new(math.max(0, (i - 1) * (MAP_CARD.X + GAP) + MAP_CARD.X + GAP - maps.Size.X.Offset) * px, 0)
				end
			end
		end)
		readBoard()
	end
	function p.close()
		p.state = nil
		if Ui.panelOpen(sheet) then
			Ui.hidePanel(sheet)
		end
	end
	return p
end

return Endless
