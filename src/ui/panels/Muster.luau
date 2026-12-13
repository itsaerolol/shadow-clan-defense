-- The pre-battle screen (clan-map-spec 5): text and banners on the world, no panel chrome. The
-- island's name and what comes over the wall on top, your squad on the left, the team top right,
-- DEPLOY and EXIT TO MAP bottom right. The controller (client/match/Muster) feeds it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maps = require(ReplicatedStorage.Shared.Maps)
local Islands = require(ReplicatedStorage.Shared.Islands)
local Units = require(ReplicatedStorage.Shared.Units)
local Gear = require(ReplicatedStorage.Shared.Gear)
local Strings = require(ReplicatedStorage.Shared.Strings)
local MapNode = require(script.Parent.Parent:WaitForChild("kit"):WaitForChild("MapNode"))

local Muster = {}

-- The first trait the unit's level one row has, as a drawn mark.
local TRAITS = { { "burn", "Burn" }, { "chain", "Chain" }, { "stun", "Stun" }, { "mark", "Soak" }, { "aura", "Rally" }, { "splash", "Splash" }, { "slow", "Slow" } }

-- on = { deploy(), exit(), slot(i) }. `slot` nil: the squad cannot be changed here.
function Muster.build(Ui: any, ProfileView: any, scene: string, on: any)
	local T = Ui.T.color
	local B = Ui.T.button
	local player = Players.LocalPlayer
	local m: any = {}

	-- Soft dark vignette on the top and left edges.
	local shade = Ui.new("Frame", { Name = "MusterShade", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = Ui.screen("Backdrop", scene) })
	local function vignette(size: UDim2, rotation: number)
		local f = Ui.new("Frame", { Size = size, BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = shade })
		Ui.new("UIGradient", { Rotation = rotation, Transparency = NumberSequence.new(0.35, 1), Parent = f })
	end
	vignette(UDim2.fromScale(1, 0.3), 90)
	vignette(UDim2.fromScale(0.34, 1), 0)

	local root = Ui.new("Frame", { Name = "Muster", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = Ui.layer("Panels", scene) })
	local name = Ui.text(root, { Name = "Island", AnchorPoint = Vector2.new(0.5, 0), Font = Ui.DISPLAY, Text = "" })
	local function row(rowName: string, parent: Instance, align: Enum.HorizontalAlignment): Frame
		local f = Ui.new("Frame", { Name = rowName, BackgroundTransparency = 1, Parent = parent })
		Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = align, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = f })
		return f
	end
	local foes = row("Foes", root, Enum.HorizontalAlignment.Center)
	foes.AnchorPoint = Vector2.new(0.5, 0)
	local chips = row("Team", root, Enum.HorizontalAlignment.Right)
	chips.AnchorPoint = Vector2.new(1, 0)
	local squadLabel = Ui.text(root, { Name = "SquadLabel", Text = Strings["muster.squad"], Font = Ui.DISPLAY, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left })
	local squad = Ui.new("Frame", { Name = "Squad", BackgroundTransparency = 1, Parent = root })
	local status = Ui.text(root, { Name = "Status", AnchorPoint = Vector2.new(1, 1), TextXAlignment = Enum.TextXAlignment.Right, Text = "" })
	local deploy = Ui.button(root, Strings["muster.deploy"], B.go[1], B.go[2], { Name = "Deploy", AnchorPoint = Vector2.new(1, 1), TextSize = 30 })
	Ui.shine(deploy)
	local exit = Ui.button(root, Strings["muster.exit"], B.steel[1], B.steel[2], { Name = "Exit", AnchorPoint = Vector2.new(1, 1), TextSize = 20 })
	deploy.Activated:Connect(on.deploy)
	exit.Activated:Connect(on.exit)

	local function clear(holder: Instance)
		for _, c in holder:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
	end

	-- What comes: every oni and boss of the arena, then the omens in play.
	local function renderFoes(compact: boolean)
		clear(foes)
		local island = Islands.get(workspace:GetAttribute("IslandId")) or Islands.of(workspace:GetAttribute("MapId"))
		if not island then
			name.Text = ""
			return
		end
		local endless = workspace:GetAttribute("Mode") == "endless"
		name.Text = if endless then string.format(Strings["endless.muster"], string.upper(island.name)) else string.upper(island.name)
		local size = if compact then 24 else 36
		for i, foe in Maps.roster(island.map) do
			MapNode.head(Ui, foes, foe.id, foe.boss, size).LayoutOrder = i
		end
		local difficulty = workspace:GetAttribute("Difficulty") or "normal"
		for i, id in Islands.omens(island.id, difficulty) do
			local seal = MapNode.omenSeal(Ui, foes, id, if compact then 24 else 28)
			if seal then
				seal.LayoutOrder = 100 + i
			end
		end
	end

	local function banner(i: number, compact: boolean)
		local data = ProfileView.data
		local uid = data and data.loadout.slots[i] or ""
		local u = uid ~= "" and data.units.owned[uid]
		local unit = u and Units.get(u.id)
		local w, h, face = if compact then 170 else 300, if compact then 50 else 64, if compact then 44 else 56
		local card = Ui.new("TextButton", { Name = `Slot{i}`, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(0, (i - 1) * (h + (if compact then 4 else 8))), Parent = squad })
		if on.slot then
			Ui.motion.press(card)
			card.Activated:Connect(function()
				on.slot(i)
			end)
		end
		if not unit then
			local box = Ui.new("Frame", { Size = UDim2.fromOffset(h, h), BackgroundColor3 = T.PANEL, BackgroundTransparency = 0.5, Parent = card })
			Ui.corner(box, 8)
			Ui.stroke(box, T.PAPER, 1.5, true)
			Ui.text(box, { Size = UDim2.fromScale(1, 1), Text = Strings["muster.open"], TextSize = 12, TextWrapped = true })
			return
		end
		local element = Ui.T.element[unit.element].bright
		-- What the banner carries decides how long it is: a thin build, a short banner.
		local marks = {}
		local items = data.items and data.items.gear
		for _, slot in Gear.SLOTS do
			local piece = u.gear and u.gear[slot] and items and items[u.gear[slot]]
			if piece then
				table.insert(marks, if slot == "weapon" then "Kunai" else "Charm")
			end
		end
		local first = unit.levels and unit.levels[1]
		for _, t in TRAITS do
			if first and first[t[1]] then
				table.insert(marks, t[2])
				break
			end
		end
		local mark = if compact then 16 else 28
		local tail = (if compact then 20 else 28) + (if compact then 66 else 100) + #marks * (mark + 2)
		local flag = Ui.new("Frame", { Name = "Tail", Position = UDim2.fromOffset(face - 8, 6), Size = UDim2.fromOffset(math.min(tail, w - face + 8), h - 12), BackgroundColor3 = T.PANEL, BackgroundTransparency = 0.15, Parent = card })
		Ui.corner(flag, 6)
		Ui.stroke(flag, element, 2, true)
		local disc = if compact then 20 else 28
		Ui.elementDisc(flag, unit.element, disc, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0) })
		local x = 16 + disc
		local stars = u.stars or 0
		Ui.text(flag, { Name = "Level", Position = UDim2.fromOffset(x, 0), Size = UDim2.new(0, 46, if stars > 0 then 0.55 else 1, 0), Text = `Lv {u.level}`, TextSize = if compact then 13 else 16, TextXAlignment = Enum.TextXAlignment.Left })
		for s = 1, math.min(stars, 5) do
			Ui.mark(flag, "Star", if compact then 9 else 12, T.GOLD, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, x + (s - 1) * (if compact then 9 else 11), 1, -3) })
		end
		x += if compact then 46 else 56
		for n, id in marks do
			Ui.mark(flag, id, mark, T.PAPER, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, x + (n - 1) * (mark + 2), 0.5, 0) }, T.PANEL)
		end
		local holder = Ui.new("Frame", { Name = "Face", Size = UDim2.fromOffset(face, face), Position = UDim2.fromOffset(0, (h - face) / 2), BackgroundColor3 = T.PANEL_HI, ZIndex = 3, Parent = card })
		Ui.corner(holder, 8)
		Ui.stroke(holder, element, 2, true)
		Ui.portrait(holder, u.id, { Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	end

	function m.renderSquad()
		local compact = Ui.compact()
		clear(squad)
		for i = 1, 5 do
			banner(i, compact)
		end
	end

	function m.renderTeam()
		local compact = Ui.compact()
		clear(chips)
		local n = 0
		for _, p in Players:GetPlayers() do
			if p:GetAttribute("Scene") ~= "Match" or n >= 4 then
				continue
			end
			n += 1
			local mustering = p:GetAttribute("Mustering") == true
			local chip = Ui.new("Frame", { Name = p.Name, Size = UDim2.fromOffset(if compact then 44 else 150, 44), BackgroundColor3 = T.PANEL, BackgroundTransparency = 0.15, LayoutOrder = if p == player then 0 else n, Parent = chips })
			Ui.corner(chip, 8)
			local head = Ui.new("ImageLabel", { Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = T.INK, Image = if p.UserId > 0 then `rbxthumb://type=AvatarHeadShot&id={p.UserId}&w=48&h=48` else "", Parent = chip })
			Ui.corner(head, 8)
			local dot = Ui.new("Frame", { Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(30, 30), BackgroundColor3 = if mustering then T.GOLD else T.NEXT, ZIndex = 3, Parent = chip })
			Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dot })
			if not compact then
				Ui.text(chip, { Position = UDim2.fromOffset(46, 4), Size = UDim2.fromOffset(100, 18), Text = p.DisplayName, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
				Ui.text(chip, { Position = UDim2.fromOffset(46, 22), Size = UDim2.fromOffset(100, 18), Text = Strings[if mustering then "muster.mustering" else "muster.field"], TextSize = 12, TextColor3 = if mustering then T.GOLD else T.NEXT, TextXAlignment = Enum.TextXAlignment.Left })
			end
		end
	end

	function m.setStatus(text: string)
		status.Text = text
	end
	function m.setArmed(armed: boolean)
		local back = if workspace:GetAttribute("Mode") == "endless" then "muster.exitLobby" else "muster.exit"
		exit.Text = Strings[if armed then "muster.exitArm" else back]
		exit.TextSize = if armed then 15 else 20
	end

	local function layout()
		local c = Ui.compact()
		local edge = if c then 8 else 16
		name.Position, name.Size, name.TextSize = UDim2.new(0.5, 0, 0, if c then 4 else 24), UDim2.fromOffset(if c then 320 else 620, if c then 28 else 50), if c then 24 else 44
		foes.Position, foes.Size = UDim2.new(0.5, 0, 0, if c then 32 else 76), UDim2.fromOffset(if c then 360 else 620, if c then 26 else 38)
		chips.Position, chips.Size = UDim2.new(1, -edge, 0, edge), UDim2.fromOffset(if c then 200 else 620, 44)
		squadLabel.Visible = not c
		squadLabel.Position, squadLabel.Size = UDim2.fromOffset(24, 200), UDim2.fromOffset(200, 20)
		squad.Position, squad.Size = UDim2.fromOffset(if c then 8 else 24, if c then 62 else 226), UDim2.fromOffset(if c then 170 else 300, if c then 266 else 352)
		deploy.Size, deploy.Position = UDim2.fromOffset(if c then 150 else 240, if c then 50 else 72), UDim2.new(1, -edge, 1, -edge)
		exit.Size, exit.Position = UDim2.fromOffset(if c then 130 else 200, if c then 50 else 56), UDim2.new(1, -edge - (if c then 158 else 252), 1, -edge)
		status.Position, status.Size, status.TextSize = UDim2.new(1, -edge, 1, -edge - (if c then 56 else 80)), UDim2.fromOffset(360, 20), if c then 13 else 15
		if root.Visible then
			m.render()
		end
	end

	function m.render()
		renderFoes(Ui.compact())
		m.renderSquad()
		m.renderTeam()
	end

	function m.open()
		shade.Visible = true
		root.Visible = true
		m.setArmed(false)
		m.render()
	end
	-- The name rises, the banners follow, then the buttons (M8). Reduce motion: nothing moves.
	function m.arrive()
		if Ui.reducedMotion() then
			return
		end
		local items: { GuiObject } = { name }
		for _, c in squad:GetChildren() do
			if c:IsA("GuiObject") then
				table.insert(items, c)
			end
		end
		table.insert(items, exit)
		table.insert(items, deploy)
		Ui.motion.stagger(items, 0.7, 0.25)
	end
	function m.close()
		shade.Visible = false
		root.Visible = false
	end

	Ui.onLayout(layout)
	layout()
	return m
end

return Muster
