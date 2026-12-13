-- The squad swap sheet on the pre-battle screen (clan-map-spec 5, S10): the ninjas you own as
-- read only cards. A tap puts that ninja in the slot through MusterSwap; the server checks it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Units = require(ReplicatedStorage.Shared.Units)

local MusterSwap = {}

-- changed(): the squad on the screen behind is redrawn.
function MusterSwap.build(Ui: any, ProfileView: any, remotes: Instance, scene: string, changed: () -> ())
	local T = Ui.T.color
	local B = Ui.T.button
	local s: any = {}
	local slot = 1
	local busy = false

	local sheet = Ui.new("Frame", { Name = "MusterSwap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T.PANEL, Visible = false, Active = true, ZIndex = 10, Parent = Ui.layer("Overlay", scene) })
	Ui.corner(sheet, 12)
	Ui.stroke(sheet, T.LINE, 2, true)
	local title = Ui.text(sheet, { Name = "Title", Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, -80, 0, 40), Font = Ui.DISPLAY, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left, Text = "", ZIndex = 11 })
	local close = Ui.seal(sheet, { Position = UDim2.new(1, -6, 0, 4), ZIndex = 11 })
	local list = Ui.new("ScrollingFrame", { Name = "List", Position = UDim2.fromOffset(12, 58), Size = UDim2.new(1, -24, 1, -126), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 11, Parent = sheet })
	Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(92, 108), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	local remove = Ui.button(sheet, "EMPTY SLOT", B.paper[1], B.paper[2], { Name = "Remove", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(200, 56), Position = UDim2.new(0.5, 0, 1, -8), TextSize = 20, ZIndex = 11 })

	local function swap(uid: string)
		if busy then
			return
		end
		busy = true
		local ok, _, text, data = remotes:WaitForChild("MusterSwap"):InvokeServer(slot, uid)
		busy = false
		if not ok then
			Ui.toast(text or "Can't swap", "error")
			return
		end
		if data and data.slots and ProfileView.data then
			ProfileView.data.loadout.slots = data.slots
		end
		s.close()
		changed()
	end

	local function fill()
		for _, c in list:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local data = ProfileView.data
		if not data then
			return
		end
		local inSlot = {}
		for i, uid in data.loadout.slots do
			inSlot[uid] = i
		end
		local owned = {}
		for uid, u in data.units.owned do
			local unit = Units.get(u.id)
			if unit then
				table.insert(owned, { uid = uid, u = u, unit = unit })
			end
		end
		table.sort(owned, function(a, b)
			if a.u.level ~= b.u.level then
				return a.u.level > b.u.level
			end
			return a.uid < b.uid
		end)
		for i, x in owned do
			local card = Ui.new("TextButton", { Name = x.u.id, Text = "", AutoButtonColor = false, BackgroundColor3 = T.PANEL_HI, LayoutOrder = i, ZIndex = 11, Parent = list })
			Ui.corner(card, 8)
			Ui.stroke(card, Ui.T.element[x.unit.element].bright, 2, true)
			Ui.motion.press(card)
			Ui.portrait(card, x.u.id, { Size = UDim2.new(1, 0, 1, -34), ZIndex = 12 })
			Ui.text(card, { Position = UDim2.new(0, 2, 1, -34), Size = UDim2.new(1, -4, 0, 16), Text = x.unit.name, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 12 })
			Ui.text(card, { Position = UDim2.new(0, 2, 1, -18), Size = UDim2.new(1, -4, 0, 16), Text = if inSlot[x.uid] then `Slot {inSlot[x.uid]}` else `Lv {x.u.level}`, TextSize = 12, TextColor3 = if inSlot[x.uid] then T.GOLD else T.MUTE, ZIndex = 12 })
			card.Activated:Connect(function()
				swap(x.uid)
			end)
		end
	end

	function s.open(i: number)
		slot = i
		title.Text = `SLOT {i}`
		sheet.Size = if Ui.compact() then UDim2.fromOffset(516, 320) else UDim2.fromOffset(628, 440)
		Ui.showPanel(sheet, { home = UDim2.fromScale(0.5, 0.5), render = fill })
	end
	function s.close()
		Ui.hidePanel(sheet)
	end
	close.Activated:Connect(s.close)
	remove.Activated:Connect(function()
		swap("")
	end)
	return s
end

return MusterSwap
