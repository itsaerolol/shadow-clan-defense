-- The Endless gate's sheet (EN-1): the party picks a map the leader has opened, sees the best
-- waves and starts. A small sheet of its own, not the Clan Map. It draws the PartyState view and
-- sends the party remotes the server already guards; closing it leaves the party.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = require(Shared:WaitForChild("Maps"))
local Ranks = require(Shared:WaitForChild("Ranks"))
local Strings = require(Shared:WaitForChild("Strings"))

local Endless = {}

local ROWS = 5 -- names on the board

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

	local mapButtons: { [string]: TextButton } = {}
	for _, row in Maps.list do
		local b = Ui.button(sheet, string.upper(row.name), B.steel[1], B.steel[2], { Name = row.id, TextSize = 22, ZIndex = 6 })
		mapButtons[row.id] = b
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

	-- The team: four places. The leader taps a member twice to remove them; an open one invites.
	local chips: { TextButton } = {}
	for i = 1, 4 do
		local b = Ui.button(sheet, "+", B.steel[1], B.steel[2], { Name = `Member{i}`, TextSize = 14, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6 })
		chips[i] = b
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
	end

	local boardTitle = label("BoardTitle", 16, T.PAPER, { Font = Ui.DISPLAY, Text = Strings["endless.board"] })
	local boardRows: { { frame: Frame, name: TextLabel, wave: TextLabel } } = {}
	for i = 1, ROWS do
		local f = Ui.new("Frame", { Name = `Rank{i}`, BackgroundColor3 = T.PANEL_HI, BackgroundTransparency = 0.2, ZIndex = 6, Parent = sheet })
		Ui.corner(f, 4)
		local name = Ui.text(f, { Size = UDim2.new(1, -56, 1, 0), Position = UDim2.fromOffset(8, 0), Text = "", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7 })
		local wave = Ui.text(f, { Size = UDim2.new(0, 44, 1, 0), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Text = "", Font = Ui.DISPLAY, TextSize = 15, TextColor3 = T.GOLD, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 7 })
		boardRows[i] = { frame = f, name = name, wave = wave }
	end
	local boardNote = label("BoardNote", 14, T.MUTE, { TextWrapped = true })

	local invite = Ui.button(sheet, Strings["endless.invite"], B.info[1], B.info[2], { Name = "Invite", TextSize = 20, ZIndex = 6 })
	local privacy = Ui.button(sheet, Strings["endless.open"], B.steel[1], B.steel[2], { Name = "Privacy", TextSize = 20, ZIndex = 6 })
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
		for i, r in boardRows do
			local row = rows[i]
			r.frame.Visible = row ~= nil
			if row then
				r.name.Text = `{row.rank}. {row.name}`
				r.wave.Text = tostring(row.score)
			end
		end
		boardNote.Visible = #rows == 0
		boardNote.Text = Strings[if board == nil then "endless.boardWait" else "endless.boardEmpty"]
	end

	function p.render()
		local s = p.state
		if not s then
			return
		end
		for id, b in mapButtons do
			local fill = if s.map == id then B.go else B.steel
			Ui.setButtonColors(b, fill[1], fill[2])
			local open = s.mapsOpen[id]
			Ui.dimButton(b, not open)
			local name = string.upper((Maps.row(id) :: any).name)
			b.Text = if open then name else `{name}\n{Strings["endless.lockedTag"]}`
			b.TextSize = if open then 22 else 17
			b.TextColor3 = if open then Ui.WHITE else T.MUTE
		end
		local data = ProfileView.data
		local mine = data and data.progress and data.progress.endless and data.progress.endless.best or 0
		best.Text = if mine > 0 then string.format(Strings["endless.best"], mine) else Strings["endless.noBest"]
		for i, b in chips do
			local m = s.members[i]
			if m then
				local word = if armed == m.userId then Strings["endless.kick"] elseif m.leader then Strings["endless.leader"] elseif m.ready then Strings["endless.in"] else Strings["endless.notIn"]
				b.Text = `{m.name}\n{word}`
				local fill = if armed == m.userId then B.danger elseif m.ready then B.go else B.steel
				Ui.setButtonColors(b, fill[1], fill[2])
			else
				b.Text = "+"
				Ui.setButtonColors(b, B.steel[1], B.steel[2])
			end
			b.TextSize = if m then 14 else 26
		end
		renderBoard()
		privacy.Text = Strings[if s.privacy == "Friends" then "endless.friends" else "endless.open"]
		Ui.dimButton(privacy, not isLeader())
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
			text = if isLeader() then string.format(Strings["endless.departing"], left) else Strings["endless.start"]
			fill = B.steel
		elseif isLeader() then
			text = Strings[if s.canStart then "endless.start" else "endless.waiting"]
			fill = if s.canStart then B.go else B.steel
		else
			local ready = me ~= nil and me.ready
			text = Strings[if ready then "endless.unready" else "endless.ready"]
			fill = if ready then B.steel else B.go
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
		local w, h = 720, 430
		if c then
			w, h = 690, Ui.panelHeight(sheet.Parent :: GuiObject, 350)
		end
		sheet.Size = UDim2.fromOffset(w, h)
		Ui.headerFit(header, 180, c)
		local edge, gap = 16, 8
		local top = if c then 62 else 74
		local mapW = math.floor((w - 2 * edge - (#Maps.list - 1) * gap) / #Maps.list)
		for i, row in Maps.list do
			local b = mapButtons[row.id]
			b.Position, b.Size = UDim2.fromOffset(edge + (i - 1) * (mapW + gap), top), UDim2.fromOffset(mapW, 56)
		end
		local y = top + 56 + (if c then 8 else 18)
		local colW = math.floor(w / 2) - edge - 6
		local rightX = math.floor(w / 2) + 6
		rules.Position, rules.Size = UDim2.fromOffset(edge, y), UDim2.fromOffset(colW, 34)
		best.Position, best.Size = UDim2.fromOffset(edge, y + (if c then 36 else 54)), UDim2.fromOffset(colW, 24)
		local chipW = math.floor((colW - 3 * 4) / 4)
		for i, b in chips do
			b.Position, b.Size = UDim2.fromOffset(edge + (i - 1) * (chipW + 4), y + (if c then 62 else 110)), UDim2.fromOffset(chipW, 56)
		end
		local rowH, rowGap = if c then 20 else 28, if c then 2 else 4
		boardTitle.Position, boardTitle.Size = UDim2.fromOffset(rightX, y), UDim2.fromOffset(colW, 18)
		for i, r in boardRows do
			r.frame.Position, r.frame.Size = UDim2.fromOffset(rightX, y + 20 + (i - 1) * (rowH + rowGap)), UDim2.fromOffset(colW, rowH)
		end
		boardNote.Position, boardNote.Size = UDim2.fromOffset(rightX, y + 24), UDim2.fromOffset(colW, 36)
		local foot = h - 56 - 10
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
		task.defer(layout) -- the layer has its size once shown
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
