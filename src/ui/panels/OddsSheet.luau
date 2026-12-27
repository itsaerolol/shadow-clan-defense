-- The ODDS sheet (m5-spec 6.8, 9.2): every ninja with its chance on the table the player's next
-- call uses, then on each table a later call can use, from the same Recruit.luau tables the server
-- rolls. Koban can be bought, so this is the paid random item disclosure. Always free to open.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Units = require(ReplicatedStorage.Shared.Units)
local GateDraft = require(ReplicatedStorage.Shared.GateDraft)
local GateRoster = require(ReplicatedStorage.Shared.GateRoster)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Recruit = require(ReplicatedStorage.Shared.Recruit)
local Strings = require(ReplicatedStorage.Shared.Strings)

local GatePortrait = require(script.Parent.Parent:WaitForChild("kit"):WaitForChild("GatePortrait"))

local OddsSheet = {}

-- mode "gates" draws the gate call's tables from GateDraft; anything else the ninja tables.
function OddsSheet.build(Ui: any, scene: string, mode: string?)
	local T = Ui.T.color
	local gates = mode == "gates"
	local name = if gates then "GateOdds" else "Odds"
	local sheet = {}
	local backdrop = Ui.new("TextButton", { Name = `{name}Backdrop`, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 30, Parent = Ui.layer("Overlay", scene) })
	local frame = Ui.new("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(560, 530), BackgroundColor3 = T.PANEL, Visible = false, ZIndex = 31, Parent = Ui.layer("Overlay", scene) })
	Ui.corner(frame, 14)
	Ui.stroke(frame, T.LINE, 2, true)
	Ui.text(frame, { Name = "Title", Text = "ODDS", Font = Ui.DISPLAY, TextSize = 26, Size = UDim2.fromOffset(200, 36), Position = UDim2.fromOffset(18, 10), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32 })
	local close = Ui.seal(frame, { Position = UDim2.new(1, -8, 0, 4), ZIndex = 33 })
	Ui.panelArt(frame, "panel_lacquer")
	local nextLine = Ui.text(frame, { Name = "Next", Text = "", Font = Ui.DISPLAY, TextSize = 17, TextColor3 = T.GOLD, Size = UDim2.new(1, -36, 0, 22), Position = UDim2.fromOffset(18, 62), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32 })
	local rules = Ui.text(frame, { Name = "Rules", Text = Strings[if gates then "gates.rules" else "recruit.rules"], TextSize = 13, TextWrapped = true, TextColor3 = T.MUTE, Size = UDim2.new(1, -36, 0, 34), Position = UDim2.fromOffset(18, 86), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 32 })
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
		local line = Strings[`recruit.next.{state.next}`] or ""
		if gates then
			line = string.format(Strings["gates.odds"], Strings[`gates.next.{state.next}`] or "")
		end
		nextLine.Text = if state.lucky then string.format(Strings[if state.preview then "recruit.luckyPreview" else "recruit.lucky"], line) else line
		local order = 0
		-- One table: a head per rarity, a row per ninja. `main` is the next call's table: all its rows,
		-- kept for the checks. The others follow it, without their zero rows.
		local function draw(odds: { any }, prefix: string, main: boolean)
			local pct = if gates then GateDraft.percentList(odds) else Recruit.percentList(odds)
			local byRarity: { [string]: { any } } = {}
			for i, row in pct do
				local u = if gates then GateRoster.get(row.gateId) else Units.get(row.unitId)
				if u and (main or odds[i].bp > 0) then
					byRarity[u.rarity] = byRarity[u.rarity] or {}
					table.insert(byRarity[u.rarity], { u = u, row = row })
				end
			end
			for ri = #Rarity.ORDER, 1, -1 do
				local rarity = Rarity.ORDER[ri]
				if not byRarity[rarity] then
					continue
				end
				order += 1
				Ui.text(list, { Name = `{prefix}Head{rarity}`, LayoutOrder = order, Size = UDim2.new(1, -12, 0, 24), Text = Strings[`rarity.{rarity}`] or rarity, Font = Ui.DISPLAY, TextSize = 15, TextColor3 = Ui.RARITY[rarity], TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 33 })
				for _, x in byRarity[rarity] do
					order += 1
					local tall = gates and main
					local r = Ui.new("Frame", { Name = prefix .. x.u.id, LayoutOrder = order, Size = UDim2.new(1, -12, 0, if tall then 40 else 28), BackgroundColor3 = T.PANEL_LO, ZIndex = 33, Parent = list })
					Ui.corner(r, 6)
					if tall then
						GatePortrait.new(r, x.u.id, { Size = UDim2.fromOffset(38, 38), Position = UDim2.fromOffset(2, 1), ZIndex = 34 })
					else
						Ui.mark(r, x.u.element, 20, Ui.T.element[x.u.element].bright, { Position = UDim2.fromOffset(6, 4), ZIndex = 34 })
					end
					Ui.text(r, { Name = "Name", Text = x.u.name, TextTruncate = Enum.TextTruncate.AtEnd, TextSize = 15, Size = UDim2.new(1, -200, 1, 0), Position = UDim2.fromOffset(if tall then 46 else 34, 0), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 34 })
					if gates then
						Ui.text(r, { Name = "Pips", Text = string.rep("◆", Rarity.rank[x.u.rarity]), TextSize = 13, TextColor3 = Ui.RARITY[x.u.rarity], Size = UDim2.new(0, 56, 1, 0), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -108, 0, 0), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 34 })
					end
					Ui.text(r, { Name = "Pct", Text = x.row.text, Font = Ui.DISPLAY, TextSize = 16, Size = UDim2.new(0, 96, 1, 0), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 34 })
					if main then
						table.insert(rows, { unitId = x.u.id, text = x.row.text })
					end
				end
			end
		end
		draw(state.odds, "", true)
		-- Every other table a later call can use (the first call's never comes back).
		for _, id in { "standard", "oath", "legend" } do
			if id ~= state.next then
				order += 1
				Ui.text(list, { Name = `Table{id}`, LayoutOrder = order, Size = UDim2.new(1, -12, 0, 30), Text = Strings[`recruit.table.{id}`], Font = Ui.DISPLAY, TextSize = 16, TextColor3 = T.GOLD, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 33 })
				local odds = if gates then GateDraft.oddsList(id, state.scrollId) else Recruit.oddsList(id, state.scrollId, state.lucky)
				draw(odds, `{id}_`, false)
			end
		end
	end

	local function layout()
		local c = Ui.compact()
		local h = if c then Ui.panelHeight(frame.Parent :: GuiObject, 380) else 530
		frame.Size = UDim2.fromOffset(560, h)
		list.Position, list.Size = UDim2.fromOffset(12, 124), UDim2.fromOffset(536, h - 124 - 30)
		footer.Position = UDim2.fromOffset(18, h - 26)
	end
	Ui.onLayout(layout)
	layout()
	;(frame.Parent :: GuiObject):GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	function sheet.open(state: any)
		local was = sheet.isOpen()
		Ui.showPanel(frame, { backdrop = backdrop, home = UDim2.fromScale(0.5, 0.5), render = function()
			sheet.render(state)
		end })
		if not was then
			local shown: { GuiObject } = {}
			for _, c in list:GetChildren() do
				if c:IsA("GuiObject") and c.LayoutOrder <= 12 then
					table.insert(shown, c) -- the first screenful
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
			total += tonumber(string.match(r.text, "^[%d%.]+")) or 0
		end
		return { next = nextLine.Text, rows = table.clone(rows), total = math.floor(total * 100 + 0.5), footer = footer.Text, rules = rules.Text }
	end
	close.Activated:Connect(sheet.close)
	backdrop.Activated:Connect(sheet.close)
	sheet.frame = frame
	return sheet
end

return OddsSheet
