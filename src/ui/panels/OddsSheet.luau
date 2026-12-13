-- The ODDS sheet (m5-spec 6.8, 9.2): every ninja with its chance on the table the player's next
-- call uses, from the same Recruit.luau tables the server rolls. Rounded to 2 places with largest
-- remainder, so the rows total exactly 100.00%. Always free to open.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Units = require(ReplicatedStorage.Shared.Units)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Recruit = require(ReplicatedStorage.Shared.Recruit)
local Strings = require(ReplicatedStorage.Shared.Strings)

local OddsSheet = {}

function OddsSheet.build(Ui: any, scene: string)
	local T = Ui.T.color
	local sheet = {}
	local backdrop = Ui.new("TextButton", { Name = "OddsBackdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 30, Parent = Ui.layer("Overlay", scene) })
	local frame = Ui.new("Frame", { Name = "Odds", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(560, 530), BackgroundColor3 = T.PANEL, Visible = false, ZIndex = 31, Parent = Ui.layer("Overlay", scene) })
	Ui.corner(frame, 14)
	Ui.stroke(frame, T.LINE, 2, true)
	Ui.text(frame, { Name = "Title", Text = "ODDS", Font = Ui.DISPLAY, TextSize = 26, Size = UDim2.fromOffset(200, 36), Position = UDim2.fromOffset(18, 10), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32 })
	local close = Ui.button(frame, "X", Ui.RED, Color3.fromRGB(170, 20, 40), { Name = "Close", Size = UDim2.fromOffset(56, 56), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), TextSize = 22, ZIndex = 33 })
	close:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
	local nextLine = Ui.text(frame, { Name = "Next", Text = "", Font = Ui.DISPLAY, TextSize = 17, TextColor3 = T.GOLD, Size = UDim2.new(1, -36, 0, 22), Position = UDim2.fromOffset(18, 62), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32 })
	local rules = Ui.text(frame, { Name = "Rules", Text = Strings["recruit.rules"], TextSize = 13, TextWrapped = true, TextColor3 = T.MUTE, Size = UDim2.new(1, -36, 0, 34), Position = UDim2.fromOffset(18, 86), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 32 })
	local list = Ui.new("ScrollingFrame", { Name = "Rows", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 32, Parent = frame })
	Ui.new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	local footer = Ui.text(frame, { Name = "Footer", Text = Strings["recruit.rounded"], TextSize = 13, TextColor3 = T.MUTE, Size = UDim2.new(1, -36, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32 })

	local rows: { { unitId: string, text: string } } = {}

	-- Draws the sheet for a RecruitGet state.
	function sheet.render(state: any)
		for _, c in list:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		table.clear(rows)
		if not state then
			return
		end
		nextLine.Text = Strings[`recruit.next.{state.next}`] or ""
		local pct = Recruit.percentList(state.odds)
		local byRarity: { [string]: { any } } = {}
		for _, row in pct do
			local u = Units.get(row.unitId)
			if u then
				byRarity[u.rarity] = byRarity[u.rarity] or {}
				table.insert(byRarity[u.rarity], { u = u, row = row })
			end
		end
		local order = 0
		for ri = #Rarity.ORDER, 1, -1 do
			local rarity = Rarity.ORDER[ri]
			order += 1
			Ui.text(list, { Name = `Head{rarity}`, LayoutOrder = order, Size = UDim2.new(1, -12, 0, 24), Text = Strings[`rarity.{rarity}`] or rarity, Font = Ui.DISPLAY, TextSize = 15, TextColor3 = Ui.RARITY[rarity], TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 33 })
			for _, x in byRarity[rarity] or {} do
				order += 1
				local r = Ui.new("Frame", { Name = x.u.id, LayoutOrder = order, Size = UDim2.new(1, -12, 0, 28), BackgroundColor3 = T.PANEL_LO, ZIndex = 33, Parent = list })
				Ui.corner(r, 6)
				Ui.mark(r, x.u.element, 20, Ui.T.element[x.u.element].bright, { Position = UDim2.fromOffset(6, 4), ZIndex = 34 })
				Ui.text(r, { Name = "Name", Text = x.u.name, TextSize = 15, Size = UDim2.new(1, -140, 1, 0), Position = UDim2.fromOffset(34, 0), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 34 })
				Ui.text(r, { Name = "Pct", Text = x.row.text, Font = Ui.DISPLAY, TextSize = 16, Size = UDim2.fromOffset(96, 28), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 34 })
				table.insert(rows, { unitId = x.u.id, text = x.row.text })
			end
		end
	end

	local function layout()
		local c = Ui.compact()
		local h = if c then 380 else 530
		frame.Size = UDim2.fromOffset(560, h)
		list.Position, list.Size = UDim2.fromOffset(12, 124), UDim2.fromOffset(536, h - 124 - 30)
		footer.Position = UDim2.fromOffset(18, h - 26)
	end
	Ui.onLayout(layout)
	layout()

	function sheet.open(state: any)
		local was = sheet.isOpen()
		Ui.showPanel(frame, { backdrop = backdrop, home = UDim2.fromScale(0.5, 0.5), render = function()
			sheet.render(state)
		end })
		if not was then
			local shown: { GuiObject } = {}
			for _, c in list:GetChildren() do
				if c:IsA("GuiObject") then
					table.insert(shown, c)
				end
			end
			Ui.arrive(shown, true)
		end
	end
	function sheet.close()
		Ui.hidePanel(frame)
	end
	function sheet.isOpen(): boolean
		return Ui.panelOpen(frame)
	end
	-- Studio checks: the rows as shown, and their total in hundredths.
	function sheet.snapshot()
		local total = 0
		for _, r in rows do
			local a, b = string.match(r.text, "^(%d+)%.(%d%d)%%$")
			total += (tonumber(a) or 0) * 100 + (tonumber(b) or 0)
		end
		return { next = nextLine.Text, rows = table.clone(rows), total = total, footer = footer.Text, rules = rules.Text }
	end
	close.Activated:Connect(sheet.close)
	backdrop.Activated:Connect(sheet.close)
	sheet.frame = frame
	return sheet
end

return OddsSheet
