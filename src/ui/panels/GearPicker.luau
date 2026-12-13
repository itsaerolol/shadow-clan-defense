-- The ninja picker for one gear piece (m6-spec 9.6): a sheet inside the Forge with Mini unit
-- cards for owned ninjas that fit, 5 per row, the wearer marked, and a NONE tile to take it off.
-- It only reports the pick; the Forge sends GearEquip.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Units = require(ReplicatedStorage.Shared.Units)
local Gear = require(ReplicatedStorage.Shared.Gear)

local GearPicker = {}

local PER_ROW = 5

function GearPicker.build(Ui: any, parent: GuiObject, onPick: (string) -> ())
	local T = Ui.T.color
	local picker = {}
	local cards: { [string]: GuiButton } = {}
	local current: { pieceUid: string?, wearer: string?, list: { string } } = { list = {} }

	local shade = Ui.new("TextButton", { Name = "PickerShade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 10, Parent = parent })
	Ui.corner(shade, 14)
	-- A button so a tap on its blank space does not reach the shade, which closes.
	local box = Ui.new("TextButton", { Text = "", AutoButtonColor = false, Name = "Picker", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.PANEL, Active = true, ZIndex = 11, Parent = shade })
	Ui.corner(box, 12)
	Ui.stroke(box, T.LINE, 2, true)
	local title = Ui.fitName(Ui.text(box, { Name = "Title", Text = "WHO WEARS IT?", Font = Ui.DISPLAY, TextSize = 20, Size = UDim2.new(1, -90, 0, 40), Position = UDim2.fromOffset(14, 8), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 }))
	local close = Ui.seal(box, { Position = UDim2.new(1, -6, 0, 4), ZIndex = 12 })
	local grid = Ui.new("ScrollingFrame", { Name = "Grid", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Position = UDim2.fromOffset(12, 64), ZIndex = 12, Parent = box })
	local layout = Ui.new("UIGridLayout", { CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	Ui.new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), Parent = grid })

	local function size()
		local compact = Ui.compact()
		local cw, ch = if compact then 96 else 112, if compact then 112 else 132
		local w = PER_ROW * cw + (PER_ROW - 1) * 8 + 32
		-- It sits inside the Forge panel, which is shorter under a phone's insets.
		local h = if compact then math.min(370, Ui.panelHeight(parent.Parent :: GuiObject, 396) - 12) else 470
		box.Size = UDim2.fromOffset(w, h)
		grid.Size = UDim2.fromOffset(w - 24, h - 76)
		layout.CellSize = UDim2.fromOffset(cw, ch)
	end
	Ui.onLayout(size)
	size()

	local function card(key: string, order: number): GuiButton
		local c = Ui.new("TextButton", { Name = key, Text = "", AutoButtonColor = true, BackgroundColor3 = T.PANEL_HI, LayoutOrder = order, ClipsDescendants = true, ZIndex = 12, Parent = grid })
		Ui.corner(c, 10)
		Ui.motion.press(c)
		c.Activated:Connect(function()
			Ui.audio.play("click")
			local uid = if key == "none" then "" else key
			picker.close()
			onPick(uid)
		end)
		return c
	end

	-- data: the profile view. prefer: a unit uid to show first and outline (from the Ninjas detail).
	function picker.open(data: any, pieceUid: string, prefer: string?)
		local piece = data.items.gear[pieceUid]
		local def = piece and Gear.get(piece.id)
		if not def then
			return
		end
		for _, c in cards do
			c:Destroy()
		end
		table.clear(cards)
		table.clear(current.list)
		current.pieceUid, current.wearer = pieceUid, nil
		title.Text = `WHO WEARS THE {string.upper(def.name)}?`
		local list = {}
		for uid, x in data.units.owned do
			local u = Units.get(x.id)
			local g = x.gear
			if g and g[def.slot] == pieceUid then
				current.wearer = uid
			end
			if u and Gear.fits(piece.id, u.element) then
				table.insert(list, { uid = uid, unit = u, gear = g })
			end
		end
		table.sort(list, function(a, b)
			local pa, pb = a.uid == prefer, b.uid == prefer
			if pa ~= pb then
				return pa
			end
			return a.unit.name < b.unit.name
		end)
		local none = card("none", 0)
		cards.none = none
		Ui.text(none, { Size = UDim2.fromScale(1, 1), Text = "NONE", Font = Ui.DISPLAY, TextSize = 20, TextColor3 = T.MUTE, ZIndex = 13 })
		for i, row in list do
			local c = card(row.uid, i)
			cards[row.uid] = c
			table.insert(current.list, row.uid)
			local tone = Ui.T.element[row.unit.element]
			Ui.stroke(c, if row.uid == prefer then T.GOLD else tone.bright, if row.uid == prefer then 4 else 2, true)
			local vp = Ui.portrait(c, row.unit.id, { Name = "Portrait", Size = UDim2.new(1, 0, 1, -38), ZIndex = 12 })
			vp.Active = false
			Ui.fitName(Ui.text(c, { Name = "Name", Position = UDim2.new(0, 4, 1, -38), Size = UDim2.new(1, -8, 0, 18), Text = row.unit.name, Font = Ui.DISPLAY, TextSize = 15, ZIndex = 13 }))
			local worn = row.gear and row.gear[def.slot]
			local other = worn and data.items.gear[worn]
			local od = other and Gear.get(other.id)
			-- The wearer takes a seal with a check, never a word under the name.
			if od then
				Ui.text(c, { Name = "Has", Position = UDim2.new(0, 4, 1, -20), Size = UDim2.new(1, -8, 0, 16), Text = `{od.name} +{other.level}`, TextSize = 14, TextColor3 = if row.uid == current.wearer then T.GOLD else T.MUTE, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 13 })
			else
				Ui.mark(c, "Plus", 14, T.GREY, { Name = "Has", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -19), ZIndex = 13 }, T.PANEL_HI)
			end
			if row.uid == current.wearer then
				local seal = Ui.hanko(c, 24, "Check")
				seal.Name, seal.AnchorPoint, seal.Position, seal.ZIndex = "Wearing", Vector2.new(1, 0), UDim2.new(1, -4, 0, 4), 14
			end
		end
		Ui.showPanel(box, { backdrop = shade, home = UDim2.fromScale(0.5, 0.5) })
		local tiles: { GuiObject } = {}
		for _, c in cards do
			table.insert(tiles, c)
		end
		Ui.arrive(tiles)
	end

	function picker.close()
		Ui.hidePanel(box)
	end
	function picker.isOpen(): boolean
		return Ui.panelOpen(box)
	end
	function picker.wearer(): string?
		return current.wearer
	end
	-- Studio checks.
	function picker.snapshot()
		return { open = picker.isOpen(), title = title.Text, wearer = current.wearer, ninjas = table.clone(current.list) }
	end

	close.Activated:Connect(picker.close)
	shade.Activated:Connect(picker.close)
	return picker
end

return GearPicker
