-- NINJAS, lite (m4-spec 4.5): the squad strip only. Each filled slot shows the unit card with
-- "Level N" and an XP bar "80 / 150". Tapping a card shows a detail box with the damage at the
-- unit's level. No grid, filters or swap buttons until M5 replaces the body (panel id "ninjas").
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Units = require(ReplicatedStorage.Shared.Units)
local Progress = require(ReplicatedStorage.Shared.Progress)
local Elements = require(ReplicatedStorage.Shared.Elements)

local NinjasLite = {}

function NinjasLite.build(Ui: any, ProfileView: any, scene: string)
	local T = Ui.T.color
	local panel = {}

	local backdrop = Ui.new("TextButton", { Name = "NinjasBackdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Visible = false, Parent = Ui.screen("Backdrop", scene) })
	local sheet = Ui.new("Frame", { Name = "Ninjas", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(560, 330), BackgroundColor3 = T.PANEL, BackgroundTransparency = 0.04, Visible = false, Parent = Ui.layer("Panels", scene) })
	Ui.corner(sheet, 14)
	Ui.stroke(sheet, T.LINE, 2, true)
	Ui.text(sheet, { Text = "NINJAS", Font = Ui.DISPLAY, TextSize = 26, Size = UDim2.new(1, -80, 0, 40), Position = UDim2.fromOffset(18, 8), TextXAlignment = Enum.TextXAlignment.Left })
	local close = Ui.button(sheet, "X", Ui.RED, Color3.fromRGB(170, 20, 40), { Name = "Close", Size = UDim2.fromOffset(56, 56), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), TextSize = 22 })
	close:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)

	local strip = Ui.new("Frame", { Name = "Squad", Position = UDim2.fromOffset(12, 64), Size = UDim2.new(1, -24, 0, 150), BackgroundColor3 = T.PANEL_LO, Parent = sheet })
	Ui.corner(strip, 8)
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = strip })

	local detail = Ui.new("Frame", { Name = "Detail", Position = UDim2.fromOffset(12, 224), Size = UDim2.new(1, -24, 0, 94), BackgroundColor3 = T.PANEL_LO, Parent = sheet })
	Ui.corner(detail, 8)
	local dName = Ui.text(detail, { Name = "Name", Size = UDim2.new(1, -24, 0, 26), Position = UDim2.fromOffset(12, 6), Font = Ui.DISPLAY, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, Text = "Tap a ninja" })
	local chipRow = Ui.new("Frame", { Size = UDim2.new(1, -24, 0, 40), Position = UDim2.fromOffset(12, 36), BackgroundTransparency = 1, Parent = detail })
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = chipRow })
	local function chip(label: string, order: number): TextLabel
		local c = Ui.new("Frame", { Size = UDim2.fromOffset(120, 40), BackgroundColor3 = T.INK, LayoutOrder = order, Parent = chipRow })
		Ui.corner(c, 8)
		Ui.text(c, { Size = UDim2.new(1, -10, 0, 14), Position = UDim2.fromOffset(6, 2), Text = label, TextSize = 13, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })
		return Ui.text(c, { Name = "Value", Size = UDim2.new(1, -10, 0, 20), Position = UDim2.fromOffset(6, 17), Text = "", TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left })
	end
	local vDamage = chip("Damage", 1)
	local vRange = chip("Range", 2)
	local vCooldown = chip("Cooldown", 3)
	local vMatch = Ui.text(detail, { Name = "Matchup", Size = UDim2.new(1, -24, 0, 14), Position = UDim2.fromOffset(12, 78), Text = "", TextSize = 13, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })
	chipRow.Visible = false

	local function showDetail(u: any)
		local unit = Units.get(u.id)
		if not unit then
			return
		end
		local lf = Progress.levelFactor(u.level)
		local base = unit.levels[1]
		dName.Text = `{unit.name}  Level {u.level}`
		vDamage.Text = tostring(Progress.round(base.damage * lf))
		vRange.Text = tostring(base.range)
		vCooldown.Text = `{base.cooldown}s`
		vMatch.Text = `Strong vs {Elements.beats[unit.element]}. Weak to {Elements.weakTo[unit.element]}`
		chipRow.Visible = true
	end
	panel.showDetail = showDetail

	local function card(slot: number, uid: string, data: any)
		local u = uid ~= "" and data.units.owned[uid]
		local c = Ui.new("TextButton", { Name = `Slot{slot}`, Size = UDim2.fromOffset(98, 138), BackgroundColor3 = Ui.WHITE, Text = "", AutoButtonColor = true, LayoutOrder = slot, Parent = strip })
		Ui.corner(c, 10)
		if not u then
			c.BackgroundColor3 = T.PANEL_HI
			Ui.text(c, { Size = UDim2.fromScale(1, 1), Text = "", TextSize = 13 })
			return
		end
		local unit = Units.get(u.id)
		local tone = unit and Ui.T.element[unit.element]
		Ui.gradient(c, Color3.fromRGB(96, 96, 108), Color3.fromRGB(34, 34, 40))
		Ui.stroke(c, if tone then tone.bright else T.LINE, 2.5, true)
		local templates = ReplicatedStorage:FindFirstChild("UnitTemplates")
		if templates and templates:FindFirstChild(u.id) then
			Ui.portrait(c, u.id, { Size = UDim2.new(1, 0, 0, 84) })
		elseif unit then
			-- Lobby build: no unit templates there yet (see docs/ideas.md); the element stands in.
			Ui.elementDisc(c, unit.element, 48, { Position = UDim2.fromOffset(25, 18) })
		end
		Ui.elementDisc(c, unit and unit.element or "Fire", 22, { Position = UDim2.fromOffset(4, 4), ZIndex = 3 })
		Ui.text(c, { Name = "Name", Size = UDim2.new(1, -8, 0, 16), Position = UDim2.fromOffset(4, 84), Text = unit and unit.name or u.id, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left })
		local capped = u.level >= Progress.UNIT_LEVEL_CAP
		local need = Progress.unitNeed(u.level)
		Ui.text(c, { Name = "Level", Size = UDim2.new(1, -8, 0, 14), Position = UDim2.fromOffset(4, 100), Text = `Level {u.level}`, TextSize = 13, TextColor3 = T.GOLD, TextXAlignment = Enum.TextXAlignment.Left })
		local track = Ui.new("Frame", { Size = UDim2.new(1, -8, 0, 6), Position = UDim2.fromOffset(4, 117), BackgroundColor3 = Color3.fromRGB(40, 40, 46), Parent = c })
		Ui.corner(track, 3)
		local fill = Ui.new("Frame", { Name = "Fill", Size = UDim2.fromScale(if capped then 1 else math.clamp(u.xp / need, 0, 1), 1), BackgroundColor3 = T.GOLD, Parent = track })
		Ui.corner(fill, 3)
		Ui.text(c, { Name = "Xp", Size = UDim2.new(1, -8, 0, 13), Position = UDim2.fromOffset(4, 124), Text = if capped then "MAX" else `{u.xp} / {need}`, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left })
		c.Activated:Connect(function()
			showDetail(u)
		end)
	end

	local function render()
		for _, ch in strip:GetChildren() do
			if ch:IsA("GuiObject") then
				ch:Destroy()
			end
		end
		local data = ProfileView.data
		if not data then
			return
		end
		for i = 1, 5 do
			card(i, data.loadout.slots[i] or "", data)
		end
	end
	ProfileView.changed:Connect(function()
		if sheet.Visible then
			render()
		end
	end)

	local function layout()
		if Ui.compact() then
			sheet.Size = UDim2.fromOffset(560, 300)
			detail.Position = UDim2.fromOffset(12, 218)
			detail.Size = UDim2.new(1, -24, 0, 76)
			vMatch.Visible = false
		else
			sheet.Size = UDim2.fromOffset(560, 330)
			detail.Position = UDim2.fromOffset(12, 224)
			detail.Size = UDim2.new(1, -24, 0, 94)
			vMatch.Visible = true
		end
	end
	Ui.onLayout(layout)
	layout()

	function panel.open()
		render()
		chipRow.Visible = false
		dName.Text = "Tap a ninja"
		vMatch.Text = ""
		backdrop.Visible = true
		sheet.Visible = true
	end
	panel.onClose = nil :: (() -> ())?
	function panel.close()
		backdrop.Visible = false
		sheet.Visible = false
		local fn = panel.onClose
		panel.onClose = nil
		if fn then
			fn()
		end
	end
	function panel.isOpen(): boolean
		return sheet.Visible
	end
	close.Activated:Connect(panel.close)
	backdrop.Activated:Connect(panel.close)
	panel.sheet = sheet
	local _ = Players
	return panel
end

return NinjasLite
