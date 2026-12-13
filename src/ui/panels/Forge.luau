-- FORGE (m6-spec 9.6, ui-system 4.8): three columns, left to right pick, see the change, pay.
-- Tabs CRAFT and TEMPER. The server owns every change (ForgeCraft, ForgeTemper, GearEquip); the
-- panel draws the reply. Regular 940 x 530, compact 730 x up to 396. Every tappable is 56 du or more.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Gear = require(ReplicatedStorage.Shared.Gear)
local Forge = require(ReplicatedStorage.Shared.Forge)
local Units = require(ReplicatedStorage.Shared.Units)
local Config = require(ReplicatedStorage.Shared.Config)

local Items = require(script.Parent.Parent:WaitForChild("kit"):WaitForChild("Items"))
local GearPicker = require(script.Parent:WaitForChild("GearPicker"))

local Panel = {}

local CAP = Config.FORGE.gearCap
local TIMEOUT = Config.UI.replyTimeout

local function commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

function Panel.build(Ui: any, ProfileView: any, scene: string)
	local T = Ui.T.color
	local B = Ui.T.button
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local panel = {}
	local st = {
		tab = "CRAFT",
		craft = nil :: string?, -- selected gear id
		temper = nil :: string?, -- selected piece uid
		slot = nil :: string?, -- TEMPER filter from the Ninjas detail
		prefer = nil :: string?, -- ninja uid to show first in the picker
		busy = false,
		token = 0,
		locked = false, -- party Departing or Traveling
		lastToast = nil :: string?,
		replies = 0,
	}

	-- ── Frame ─────────────────────────────────────────────────────────────────
	local backdrop = Ui.new("TextButton", { Name = "ForgeBackdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Visible = false, Parent = Ui.screen("Backdrop", scene) })
	local sheet = Ui.new("Frame", { Name = "Forge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(940, 530), BackgroundColor3 = T.PANEL, BackgroundTransparency = 0.02, Visible = false, Active = true, ZIndex = 5, Parent = Ui.layer("Panels", scene) }) -- over Ninjas
	Ui.corner(sheet, 14)
	Ui.stroke(sheet, T.LINE, 2, true)
	Ui.panelArt(sheet, "panel_lacquer")
	local header = Ui.header(sheet, "FORGE", Ui.T.header.forge, "Hammer", "belt_forge")
	local close = Ui.seal(sheet, { Position = UDim2.new(1, -8, 0, 4) })
	local pill = Ui.new("Frame", { Name = "Koban", Size = UDim2.fromOffset(120, 32), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = T.INK, Parent = sheet })
	Ui.corner(pill, 16)
	local pillCoin = Ui.koban(pill, 18, UDim2.fromOffset(8, 7))
	local kobanText = Ui.text(pill, { Name = "Amount", Size = UDim2.new(1, -34, 1, 0), Position = UDim2.fromOffset(30, 0), Font = Ui.DISPLAY, TextSize = 17, TextColor3 = T.GOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = "0" })

	local tabs: { [string]: TextButton } = {}
	for _, id in { "CRAFT", "TEMPER" } do
		local b = Ui.new("TextButton", { Name = id, Text = id, Font = Ui.DISPLAY, TextSize = 18, AutoButtonColor = true, BackgroundColor3 = T.PANEL_HI, TextColor3 = T.STEEL, Parent = sheet })
		Ui.corner(b, 8)
		Ui.motion.press(b)
		tabs[id] = b
	end

	-- ── Materials ─────────────────────────────────────────────────────────────
	local strip = Ui.strip(sheet, 5, nil, { Name = "Materials" }) -- one chip per material, then it scrolls
	local matBtn = Ui.button(sheet, "MATERIALS", B.indigo[1], B.indigo[2], { Name = "MaterialsButton", TextSize = 17 })
	local matShade = Ui.new("TextButton", { Name = "MaterialShade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 10, Parent = sheet })
	Ui.corner(matShade, 14)
	local matSheet = Ui.new("TextButton", { Text = "", AutoButtonColor = false, Name = "MaterialSheet", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(440, 250), BackgroundColor3 = T.PANEL, Active = true, ZIndex = 11, Parent = matShade })
	Ui.corner(matSheet, 12)
	Ui.stroke(matSheet, T.LINE, 2, true)
	-- Four to a row; a ninth material starts a third row and the sheet scrolls.
	local matGrid = Ui.new("ScrollingFrame", { Name = "Grid", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Size = UDim2.fromScale(1, 1), ZIndex = 12, Parent = matSheet })
	Ui.new("UIGridLayout", { CellSize = UDim2.fromOffset(100, 104), CellPadding = UDim2.fromOffset(5, 8), FillDirectionMaxCells = 4, SortOrder = Enum.SortOrder.LayoutOrder, Parent = matGrid })
	Ui.new("UIPadding", { PaddingTop = UDim.new(0, 16), PaddingLeft = UDim.new(0, 12), Parent = matGrid })
	local stripCounts: { [string]: TextLabel } = {}
	local sheetCounts: { [string]: TextLabel } = {}
	for i, m in Forge.MATERIALS do
		local cell = Ui.new("Frame", { Name = m.id, BackgroundColor3 = T.INK, Size = UDim2.fromOffset(108, 44), LayoutOrder = i, Parent = strip })
		Ui.corner(cell, 8)
		Items.material(Ui, cell, m.id, 40, nil, { Position = UDim2.fromOffset(2, 2) })
		stripCounts[m.id] = Ui.text(cell, { Name = "Count", Position = UDim2.fromOffset(48, 0), Size = UDim2.new(1, -52, 1, 0), Text = "0", Font = Ui.DISPLAY, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left })

		local box = Ui.new("Frame", { Name = m.id, BackgroundTransparency = 1, LayoutOrder = i, ZIndex = 12, Parent = matGrid })
		Items.material(Ui, box, m.id, 56, nil, { Position = UDim2.fromOffset(22, 0), ZIndex = 12 })
		sheetCounts[m.id] = Ui.text(box, { Name = "Count", Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 20), Text = "0", Font = Ui.DISPLAY, TextSize = 18, ZIndex = 13 })
		Ui.fitName(Ui.text(box, { Name = "Name", Position = UDim2.fromOffset(0, 80), Size = UDim2.new(1, 0, 0, 18), Text = m.name, TextSize = 15, TextColor3 = T.MUTE, ZIndex = 13 }))
	end

	-- ── Columns ───────────────────────────────────────────────────────────────
	local list = Ui.new("ScrollingFrame", { Name = "List", BackgroundColor3 = T.PANEL_LO, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = sheet })
	Ui.corner(list, 10)
	Ui.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = list })
	Ui.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), Parent = list })
	local emptyText = Ui.text(list, { Name = "Empty", Size = UDim2.new(1, -16, 0, 60), Text = "", TextSize = 16, TextWrapped = true, TextColor3 = T.MUTE, LayoutOrder = 999, Visible = false })

	local anvil = Ui.new("Frame", { Name = "Anvil", BackgroundColor3 = T.PANEL_LO, Parent = sheet })
	Ui.corner(anvil, 10)
	local tileHolder = Ui.new("Frame", { Name = "Tile", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Parent = anvil })
	local flash = Ui.new("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 5, Parent = tileHolder })
	Ui.corner(flash, 16)
	local stamp = Ui.new("Frame", { Name = "Stamp", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.9, 0.9), Size = UDim2.fromOffset(40, 40), Rotation = 8, BackgroundColor3 = T.SEAL, Visible = false, ZIndex = 6, Parent = tileHolder })
	Ui.corner(stamp, 10)
	local stampScale = Ui.new("UIScale", { Parent = stamp })
	Ui.mark(stamp, "Check", 28, T.WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 7 }, T.SEAL)
	local aName = Ui.fitName(Ui.text(anvil, { Name = "Name", Font = Ui.DISPLAY, TextSize = 24, Text = "" }), 13)
	local aLevel = Ui.text(anvil, { Name = "Level", Font = Ui.DISPLAY, TextSize = 20, TextColor3 = T.GOLD, Text = "" })
	local chip = Ui.new("Frame", { Name = "Chip", AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = T.INK, Parent = anvil })
	Ui.corner(chip, 8)
	local aStat = Ui.text(chip, { Name = "Stat", Size = UDim2.fromScale(1, 1), TextSize = 17, Text = "" })
	local aFits = Ui.text(anvil, { Name = "Fits", TextSize = 15, TextColor3 = T.MUTE, Text = "" })
	local wornBtn = Ui.new("TextButton", { Name = "WornBy", AnchorPoint = Vector2.new(0.5, 0), Text = "", AutoButtonColor = true, BackgroundColor3 = T.PANEL_HI, Parent = anvil })
	Ui.corner(wornBtn, 10)
	Ui.motion.press(wornBtn)
	local wornHead = Ui.new("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(6, 4), Parent = wornBtn })
	Ui.text(wornBtn, { Name = "Label", Position = UDim2.fromOffset(62, 6), Size = UDim2.new(1, -70, 0, 18), Text = "WORN BY", Font = Ui.DISPLAY, TextSize = 14, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })
	local wornName = Ui.fitName(Ui.text(wornBtn, { Name = "Who", Position = UDim2.fromOffset(62, 28), Size = UDim2.new(1, -70, 0, 22), Text = "Nobody", Font = Ui.DISPLAY, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left }))

	local needs = Ui.new("Frame", { Name = "Needs", BackgroundColor3 = T.PANEL_LO, Parent = sheet })
	Ui.corner(needs, 10)
	Ui.text(needs, { Name = "Heading", Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 18), Text = "NEEDS", Font = Ui.DISPLAY, TextSize = 15, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })
	-- One row per thing the recipe asks for, however many, scrolling above the summary.
	local needList = Ui.new("ScrollingFrame", { Name = "Rows", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = needs })
	local needRows = {}
	local function needRow(i: number)
		if needRows[i] then
			return needRows[i]
		end
		local r = Ui.new("Frame", { Name = `Need{i}`, BackgroundColor3 = T.INK, Visible = false, Parent = needList })
		Ui.corner(r, 8)
		local holder = Ui.new("Frame", { Name = "Tile", BackgroundTransparency = 1, Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(4, 4), Parent = r })
		local nameT = Ui.text(r, { Name = "Name", Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -130, 1, 0), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "" })
		local amount = Ui.text(r, { Name = "Amount", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.new(0, 84, 1, 0), Font = Ui.DISPLAY, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, Text = "" })
		needRows[i] = { frame = r, holder = holder, name = nameT, amount = amount, id = nil :: string?, size = 0 }
		return needRows[i]
	end
	local summary = Ui.fitName(Ui.text(needs, { Name = "Summary", TextSize = 15, TextColor3 = T.RED, TextWrapped = true, Text = "" }))
	local action = Ui.button(needs, "CRAFT", B.gold[1], B.gold[2], { Name = "Action", TextSize = 22 })

	local picker

	-- ── Data ──────────────────────────────────────────────────────────────────
	local function data(): any
		return ProfileView.data
	end
	local function items(): any
		local d = data()
		return d and d.items or { stacks = {}, gear = {} }
	end
	local function koban(): number
		local d = data()
		return d and d.wallet.koban or 0
	end
	local function pieceCount(): number
		local n = 0
		for _ in items().gear do
			n += 1
		end
		return n
	end
	local function wearerOf(pieceUid: string): (string?, any)
		local d = data()
		for uid, x in (d and d.units.owned or {}) do
			for _, gu in x.gear or {} do
				if gu == pieceUid then
					return uid, x
				end
			end
		end
		return nil, nil
	end
	local function ownedOf(gearId: string): number
		local n = 0
		for _, g in items().gear do
			if g.id == gearId then
				n += 1
			end
		end
		return n
	end
	-- An element recipe stays locked until the player has held its horn once (9.6, A174).
	local function lockedBy(p: any): string?
		if not p.element then
			return nil
		end
		local horn = Forge.horn(p.element)
		if items().stacks[horn] ~= nil then
			return nil
		end
		for _, g in items().gear do
			local d = Gear.get(g.id)
			if d and d.element == p.element then
				return nil
			end
		end
		return Forge.byId[horn].boss
	end
	local function temperList(): { string }
		local out = {}
		for uid, g in items().gear do
			local def = Gear.get(g.id)
			if def and (not st.slot or def.slot == st.slot) then
				table.insert(out, uid)
			end
		end
		local function rank(uid: string): number
			local w = wearerOf(uid)
			return if w and w == st.prefer then 0 elseif w then 1 else 2
		end
		local all = items().gear
		table.sort(out, function(a, b)
			local ra, rb = rank(a), rank(b)
			if ra ~= rb then
				return ra < rb
			end
			local oa, ob = Gear.get(all[a].id).order, Gear.get(all[b].id).order
			if oa ~= ob then
				return oa < ob
			end
			if all[a].level ~= all[b].level then
				return all[a].level > all[b].level
			end
			return a < b
		end)
		return out
	end

	-- What the selection would do: { gearId, level (current, -1 for craft), cost, can, short, why }.
	local function job(): any
		if not data() then
			return nil
		end
		local out: any
		if st.tab == "CRAFT" then
			local def = st.craft and Gear.get(st.craft)
			if not def then
				return nil
			end
			out = { def = def, level = -1, cost = Forge.cost(def.id, 0), locked = lockedBy(def) }
			if out.locked then
				out.why = `Beat {out.locked}`
			elseif pieceCount() >= CAP then
				out.why = `{CAP} / {CAP} pieces`
			end
		else
			local g = st.temper and items().gear[st.temper]
			local def = g and Gear.get(g.id)
			if not def then
				return nil
			end
			out = { def = def, level = g.level, piece = st.temper }
			if g.level >= Gear.MAX_LEVEL then
				out.why = "MAX"
			else
				out.cost = Forge.cost(def.id, g.level + 1)
			end
		end
		if out.cost then
			local _, short = Forge.can(items().stacks, koban(), out.cost)
			out.short = short
		else
			out.short = {}
		end
		return out
	end

	local function shortText(short: { any }): string
		local parts = {}
		for _, r in short do
			local name = if r.id == "koban" then "koban" else Forge.byId[r.id].name
			table.insert(parts, `{commas(r.need - r.have)} {name}`)
		end
		return if #parts > 0 then "Short " .. table.concat(parts, ", ") else ""
	end

	-- ── Rows ──────────────────────────────────────────────────────────────────
	local rows: { [string]: any } = {}
	local render: () -> ()

	local function makeRow(key: string)
		local b = Ui.new("TextButton", { Name = key, Text = "", AutoButtonColor = true, BackgroundColor3 = T.PANEL_HI, Parent = list })
		Ui.corner(b, 8)
		local stroke = Ui.stroke(b, T.PAPER, 2, true)
		local tile = Ui.new("Frame", { Name = "Tile", BackgroundTransparency = 1, Parent = b })
		local name = Ui.text(b, { Name = "Name", Font = Ui.DISPLAY, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "" })
		-- The compact column is narrower than some craft names at 16: shrink those instead of cutting them.
		name.TextScaled = true
		Ui.new("UITextSizeConstraint", { MaxTextSize = 16, MinTextSize = 12, Parent = name })
		local sub = Ui.text(b, { Name = "Sub", TextSize = 14, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = "" })
		local right = Ui.new("Frame", { Name = "Right", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(40, 40), Parent = b })
		Ui.motion.press(b)
		local row = { button = b, stroke = stroke, tile = tile, name = name, sub = sub, right = right, tileKey = "", rightKey = "" }
		rows[key] = row
		b.Activated:Connect(function()
			panel.tapRow(string.sub(key, 3))
		end)
		return row
	end

	local function setTile(row: any, key: string, build: () -> ())
		if row.tileKey ~= key then
			row.tileKey = key
			row.tile:ClearAllChildren()
			build()
		end
	end

	local function fillRow(row: any, gearId: string, size: number, level: number?)
		setTile(row, `{gearId}:{level}:{size}`, function()
			Items.gear(Ui, row.tile, gearId, size, level)
		end)
	end

	local function setRight(row: any, key: string, build: () -> ())
		if row.rightKey ~= key then
			row.rightKey = key
			row.right:ClearAllChildren()
			build()
		end
	end

	local function renderList()
		local compact = Ui.compact()
		local h, tile = if compact then 56 else 64, if compact then 40 else 48
		local shown: { [string]: boolean } = {}
		local function place(key: string, order: number, selected: boolean)
			local row = rows[key] or makeRow(key)
			shown[key] = true
			row.button.Visible = true
			row.button.LayoutOrder = order
			row.button.Size = UDim2.new(1, -12, 0, h)
			row.stroke.Enabled = selected
			row.tile.Size, row.tile.Position = UDim2.fromOffset(tile, tile), UDim2.fromOffset(6, math.floor((h - tile) / 2))
			row.name.Position, row.name.Size = UDim2.fromOffset(tile + 14, math.floor(h / 2) - 20), UDim2.new(1, -tile - 62, 0, 20)
			row.sub.Position, row.sub.Size = UDim2.fromOffset(tile + 14, math.floor(h / 2) + 2), UDim2.new(1, -tile - 62, 0, 18)
			return row
		end
		emptyText.Visible = false
		if st.tab == "CRAFT" then
			for i, p in Gear.list do
				local row = place(`c:{p.id}`, i, st.craft == p.id)
				fillRow(row, p.id, tile)
				row.name.Text = p.name
				local boss = lockedBy(p)
				local owned = ownedOf(p.id)
				row.sub.Text = if boss then `Beat {boss}` else (if p.slot == "weapon" then "Weapon" else "Charm") .. (if owned > 0 then ` . owned {owned}` else "")
				setRight(row, if boss then "lock" else "none", function()
					if boss then
						Ui.mark(row.right, "Lock", 24, T.GREY, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, T.PANEL_HI)
					end
				end)
			end
		else
			local temper = temperList()
			for i, uid in temper do
				local g = items().gear[uid]
				local def = Gear.get(g.id) :: any
				local row = place(`t:{uid}`, i, st.temper == uid)
				fillRow(row, g.id, tile, g.level)
				row.name.Text = def.name
				local _, x = wearerOf(uid)
				local u = x and Units.get(x.id)
				row.sub.Text = `+{g.level}` .. (if u then ` . {u.name}` else "")
				setRight(row, u and u.id or "none", function()
					if u then
						local vp = Ui.portrait(row.right, u.id, { Name = "Wearer", Size = UDim2.fromScale(1, 1) })
						vp.Active = false
					end
				end)
			end
			if #temper == 0 then
				emptyText.Visible = true
				emptyText.Text = if st.slot then `No {if st.slot == "weapon" then "weapon" else "charm"} yet. Craft one on the CRAFT tab.` else "No gear yet. Craft some on the CRAFT tab."
			end
		end
		for key, row in rows do
			if not shown[key] then
				row.button.Visible = false
			end
		end
	end

	-- ── Anvil and needs ───────────────────────────────────────────────────────
	-- Set by layout: the anvil's tile, and where the need rows start, their height and their gap.
	local anvilTile, needTop, needRh, needGap = 120, 28, 48, 4
	local anvilKey = ""
	local wornKey = ""

	local function renderAnvil(j: any)
		local size = anvilTile
		chip.Visible = j ~= nil
		tileHolder.Visible = j ~= nil
		if not j then
			aName.Text, aLevel.Text, aFits.Text, aStat.Text = "", "", "", ""
			wornBtn.Visible = false
			return
		end
		local level = math.max(0, j.level)
		local key = `{j.def.id}:{level}:{size}`
		if anvilKey ~= key then
			anvilKey = key
			local old = tileHolder:FindFirstChild("Gear")
			if old then
				old:Destroy()
			end
			local t = Items.gear(Ui, tileHolder, j.def.id, size, level)
			t.Name = "Gear"
		end
		aName.Text = j.def.name
		if j.level < 0 then
			aLevel.Text = "NEW +0"
			aStat.Text = Items.stat(j.def.id, 0)
		elseif j.level >= Gear.MAX_LEVEL then
			aLevel.Text = `+{j.level}`
			aStat.Text = Items.stat(j.def.id, j.level)
		else
			aLevel.Text = `+{j.level} > +{j.level + 1}`
			local nextV = string.match(Items.stat(j.def.id, j.level + 1), "^%a+ (.+)$")
			aStat.Text = `{Items.stat(j.def.id, j.level)} > {nextV}`
		end
		aFits.Text = `Fits: {j.def.element or "any"}`
		wornBtn.Visible = st.tab == "TEMPER"
		if wornBtn.Visible then
			local _, x = wearerOf(j.piece)
			local u = x and Units.get(x.id)
			wornName.Text = if u then u.name else "Nobody"
			local k = u and u.id or "none"
			if wornKey ~= k then
				wornKey = k
				wornHead:ClearAllChildren()
				if u then
					local vp = Ui.portrait(wornHead, u.id, { Name = "Portrait", Size = UDim2.fromScale(1, 1) })
					vp.Active = false
				else
					Ui.mark(wornHead, "Plus", 28, T.GREY, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, T.PANEL_HI)
				end
			end
		end
	end

	local function renderNeeds(j: any)
		local rh = needRh
		local mat = if rh < 32 then 26 else 32 -- the material tile in a row
		local cost = j and j.cost
		local need = {}
		if cost then
			for _, m in cost.mats do
				table.insert(need, { id = m.id, n = m.n })
			end
			table.insert(need, { id = "koban", n = cost.koban })
		end
		for i = 1, math.max(#need, #needRows) do
			local r = needRow(i)
			local n = need[i]
			r.frame.Visible = n ~= nil
			r.frame.Position, r.frame.Size = UDim2.fromOffset(6, (i - 1) * (rh + needGap)), UDim2.new(1, -12, 0, rh)
			if n then
				if r.id ~= n.id or r.size ~= mat then
					r.id, r.size = n.id, mat
					r.holder:ClearAllChildren()
					if n.id == "koban" then
						Ui.koban(r.holder, mat - 4, UDim2.fromOffset(2, 2))
					else
						Items.material(Ui, r.holder, n.id, mat)
					end
				end
				r.holder.Position = UDim2.fromOffset(4, math.floor((rh - mat) / 2))
				local have = if n.id == "koban" then koban() else items().stacks[n.id] or 0
				r.name.Text = if n.id == "koban" then "Koban" else Forge.byId[n.id].name
				r.amount.Text = `{commas(have)} / {commas(n.n)}`
				r.amount.TextColor3 = if have < n.n then T.RED else T.WHITE
			end
		end
		local why = j and (j.why or (if #j.short > 0 then shortText(j.short) else nil))
		if j and st.locked then
			why = "Party is leaving"
		end
		-- The summary names what is short; the button carries the other reasons.
		summary.Text = if j and not j.why and #j.short > 0 then shortText(j.short) else ""
		local label = if st.tab == "CRAFT" then "CRAFT" else "TEMPER"
		action.Visible = j ~= nil
		action:SetAttribute("Disabled", why ~= nil or st.busy)
		action.Text = if st.busy then "..." elseif j and j.why then j.why else label
		action.TextSize = if j and j.why then 18 else 22
		local on = why == nil and not st.busy
		Ui.setButtonColors(action, if on then B.gold[1] else B.inkOff[1], if on then B.gold[2] else B.inkOff[2])
	end

	-- ── Render ────────────────────────────────────────────────────────────────
	local function pickDefaults()
		if st.tab == "CRAFT" then
			if not st.craft or not Gear.get(st.craft) then
				st.craft = Gear.list[1].id
			end
		else
			local temper = temperList()
			if not st.temper or not table.find(temper, st.temper) then
				st.temper = temper[1]
			end
		end
	end

	render = function()
		for id, b in tabs do
			local on = st.tab == id
			b.BackgroundColor3 = if on then T.PAPER else T.PANEL_HI
			b.TextColor3 = if on then T.INK else T.STEEL
		end
		Ui.motion.count(kobanText, koban(), commas, pillCoin)
		for _, m in Forge.MATERIALS do
			local n = items().stacks[m.id] or 0
			Ui.motion.count(stripCounts[m.id], n, commas)
			Ui.motion.count(sheetCounts[m.id], n, commas)
		end
		pickDefaults()
		renderList()
		local j = job()
		renderAnvil(j)
		renderNeeds(j)
	end
	panel.render = render

	-- ── Requests ──────────────────────────────────────────────────────────────
	local function toast(msg: string, kind: string)
		st.lastToast = msg
		Ui.toast(msg, kind)
	end

	-- One request at a time; an answer after the timeout is ignored (the sync still arrives).
	local function request(name: string, args: { any }, done: (any) -> ())
		if st.busy then
			return
		end
		st.busy = true
		st.token += 1
		local token = st.token
		render()
		task.delay(TIMEOUT, function()
			if st.busy and st.token == token then
				st.busy = false
				toast("No answer. Try again.", "error")
				render()
			end
		end)
		task.spawn(function()
			local ok, code, text, reply = remotes:WaitForChild(name):InvokeServer(table.unpack(args))
			if st.token ~= token or not st.busy then
				return
			end
			st.busy = false
			st.replies += 1
			if ok and type(reply) == "table" then
				done(reply)
			else
				toast(text or code or "Not right now", "error")
				Ui.audio.play("invalid")
				render()
			end
		end)
	end

	-- The reply's parts go into the profile view; the next sync replaces the whole view.
	local function absorb(reply: any)
		local d = data()
		if not d then
			return
		end
		d.items = d.items or { stacks = {}, gear = {}, nextUid = 1 }
		if reply.stacks then
			d.items.stacks = reply.stacks
		end
		if reply.wallet then
			d.wallet = reply.wallet
		end
	end

	-- Three hammer flashes on the item, a seal lands, the level counts up. Reduce motion: one fade.
	local function celebrate(sound: string)
		if Ui.reducedMotion() then
			Ui.audio.play(sound)
			flash.BackgroundTransparency = 0.2
			TweenService:Create(flash, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
			return
		end
		task.spawn(function()
			for _ = 1, 3 do
				Ui.audio.play("forgeHammer")
				flash.BackgroundTransparency = 0.1
				TweenService:Create(flash, TweenInfo.new(0.12), { BackgroundTransparency = 1 }):Play()
				task.wait(0.18)
			end
			Ui.audio.play(sound)
			stamp.Visible = true
			stampScale.Scale = 1.8
			TweenService:Create(stampScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			local base = aLevel.TextSize
			aLevel.TextSize = math.floor(base * 1.3)
			TweenService:Create(aLevel, TweenInfo.new(0.4, Enum.EasingStyle.Quart), { TextSize = base }):Play()
			task.wait(1.1)
			stamp.Visible = false
		end)
	end

	function panel.tapAction()
		local j = job()
		if not j or st.busy or action:GetAttribute("Disabled") then
			return
		end
		if st.tab == "CRAFT" then
			request("ForgeCraft", { j.def.id }, function(reply)
				absorb(reply)
				local d = data()
				if d then
					d.items.gear[reply.gearUid] = reply.gear
				end
				st.temper = reply.gearUid
				render()
				celebrate("forgeDone")
			end)
		else
			local uid = j.piece
			request("ForgeTemper", { uid }, function(reply)
				absorb(reply)
				local d = data()
				if d and d.items.gear[uid] then
					d.items.gear[uid].level = reply.level
				end
				render()
				celebrate("temper")
			end)
		end
	end

	local function equip(unitUid: string)
		local pieceUid = st.temper
		local g = pieceUid and items().gear[pieceUid]
		local def = g and Gear.get(g.id)
		if not def then
			return
		end
		local target, gearArg = unitUid, pieceUid
		if unitUid == "" then
			local w = picker.wearer()
			if not w then
				return
			end
			target, gearArg = w, ""
		end
		request("GearEquip", { target, def.slot, gearArg }, function(reply)
			local d = data()
			for uid, worn in reply.changed do
				local x = d and d.units.owned[uid]
				if x then
					x.gear = if next(worn) then worn else nil
				end
			end
			Ui.audio.play("equip")
			render()
		end)
	end
	picker = GearPicker.build(Ui, sheet, equip)

	function panel.tapTab(id: string)
		st.tab = id
		if id == "CRAFT" then
			st.slot = nil
		end
		render()
	end
	function panel.tapRow(key: string)
		if st.tab == "CRAFT" then
			st.craft = key
		else
			st.temper = key
		end
		stamp.Visible = false
		render()
	end
	function panel.tapWorn()
		local d = data()
		if d and st.tab == "TEMPER" and st.temper and not st.busy and not st.locked then
			picker.open(d, st.temper, st.prefer)
		end
	end
	function panel.tapMaterials()
		if Ui.panelOpen(matSheet) then
			Ui.hidePanel(matSheet)
		else
			Ui.showPanel(matSheet, { backdrop = matShade, home = UDim2.fromScale(0.5, 0.5) })
		end
	end

	for id, b in tabs do
		b.Activated:Connect(function()
			Ui.audio.play("click")
			panel.tapTab(id)
		end)
	end
	action.Activated:Connect(panel.tapAction)
	wornBtn.Activated:Connect(panel.tapWorn)
	matBtn.Activated:Connect(panel.tapMaterials)
	matShade.Activated:Connect(panel.tapMaterials)

	ProfileView.changed:Connect(function()
		if sheet.Visible then
			render()
		end
	end)
	remotes:WaitForChild("PartyState").OnClientEvent:Connect(function(state)
		st.locked = state ~= nil and (state.state == "Departing" or state.state == "Traveling")
		if sheet.Visible then
			render()
		end
	end)

	-- ── Layout: regular Full 940 x 530, compact 730 x 396 ─────────────────────
	local function layout()
		local c = Ui.compact()
		local panelH = if c then Ui.panelHeight(sheet.Parent :: GuiObject, 396) else 530
		sheet.Size = UDim2.fromOffset(if c then 730 else 940, panelH)
		Ui.headerFit(header, if c then 152 else 194, c) -- the tabs start at 156 and 196
		tabs.CRAFT.Position, tabs.CRAFT.Size = UDim2.fromOffset(if c then 156 else 196, 4), UDim2.fromOffset(if c then 110 else 130, 56)
		tabs.TEMPER.Position, tabs.TEMPER.Size = UDim2.fromOffset(if c then 272 else 332, 4), UDim2.fromOffset(if c then 110 else 130, 56)
		pill.Position = UDim2.new(1, -72, 0, 16)
		strip.Visible = not c
		Ui.fitStrip(strip, 18, 68, 904, 44)
		matBtn.Visible = c
		matBtn.Position, matBtn.Size = UDim2.fromOffset(388, 4), UDim2.fromOffset(140, 56)
		if not c and Ui.panelOpen(matSheet) then
			Ui.hidePanel(matSheet)
		end
		local top = if c then 66 else 120
		local h = if c then panelH - 74 else 400
		local lw, aw, nw = if c then 220 else 260, if c then 260 else 340, if c then 218 else 276
		local x = if c then 8 else 16
		local gap = if c then 8 else 10
		list.Position, list.Size = UDim2.fromOffset(x, top), UDim2.fromOffset(lw, h)
		anvil.Position, anvil.Size = UDim2.fromOffset(x + lw + gap, top), UDim2.fromOffset(aw, h)
		needs.Position, needs.Size = UDim2.fromOffset(x + lw + aw + 2 * gap, top), UDim2.fromOffset(nw, h)

		-- A short column (a phone's insets) takes a smaller tile and lower need rows.
		local shortAnvil, shortNeeds = c and h < 278, c and h < 312
		local function pick(regular: number, compact: number, short: number): number
			return if not c then regular elseif shortAnvil then short else compact
		end
		anvilTile = pick(120, 80, 64)
		tileHolder.Size, tileHolder.Position = UDim2.fromOffset(anvilTile, anvilTile), UDim2.new(0.5, 0, 0, pick(12, 8, 6))
		aName.Position, aName.Size = UDim2.fromOffset(6, pick(142, 94, 74)), UDim2.new(1, -12, 0, pick(30, 24, 22))
		aName.TextSize = pick(24, 20, 18)
		aLevel.Position, aLevel.Size = UDim2.fromOffset(6, pick(174, 120, 96)), UDim2.new(1, -12, 0, pick(24, 24, 22))
		chip.Position, chip.Size = UDim2.new(0.5, 0, 0, pick(204, 148, 120)), UDim2.new(1, -24, 0, pick(44, 36, 32))
		aFits.Position, aFits.Size = UDim2.fromOffset(6, pick(256, 190, 154)), UDim2.new(1, -12, 0, pick(20, 20, 18))
		wornBtn.Position, wornBtn.Size = UDim2.new(0.5, 0, 0, pick(292, 216, 176)), UDim2.new(1, -24, 0, 60)

		needTop = if shortNeeds then 24 else 28
		needRh = if not c then 48 elseif shortNeeds then 28 else 40
		needGap = if shortNeeds then 2 else 4
		needList.Position = UDim2.fromOffset(0, needTop)
		needList.Size = UDim2.new(1, 0, 1, -(needTop + (if shortNeeds then 98 else 110)))
		action.Size, action.Position = UDim2.new(1, -16, 0, 56), UDim2.new(0, 8, 1, -64)
		summary.Size, summary.Position = UDim2.new(1, -16, 0, if shortNeeds then 30 else 40), UDim2.new(0, 8, 1, if shortNeeds then -96 else -108)
		anvilKey = ""
		if sheet.Visible then
			render()
		end
	end
	Ui.onLayout(layout)
	layout()
	;(sheet.Parent :: GuiObject):GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	-- ── Open and close ────────────────────────────────────────────────────────
	-- opts: { tab = "TEMPER", slot = "weapon" | "charm", unit = uid } from the Ninjas detail.
	function panel.open(opts: any?)
		local o = opts or {}
		st.tab = o.tab or st.tab
		st.slot = o.slot
		st.prefer = o.unit
		stamp.Visible = false
		if o.slot or o.unit then
			st.temper = nil
		end
		local was = panel.isOpen()
		Ui.showPanel(sheet, { backdrop = backdrop, scene = scene, home = UDim2.fromScale(0.5, 0.5), render = render })
		if not was then
			local shown: { GuiObject } = {}
			for _, row in rows do
				if row.button.Visible then
					table.insert(shown, row.button)
				end
			end
			Ui.arrive(shown, true)
		end
		-- Clears the belt badge on the server; the view arrives by ProfileSync.
		task.spawn(function()
			remotes:WaitForChild("ForgeGet"):InvokeServer()
		end)
	end
	panel.onClose = nil :: (() -> ())?
	function panel.close()
		picker.close()
		Ui.hidePanel(matSheet)
		Ui.hidePanel(sheet)
		local fn = panel.onClose
		panel.onClose = nil
		if fn then
			fn()
		end
	end
	function panel.isOpen(): boolean
		return sheet.Visible and Ui.panelOpen(sheet)
	end
	close.Activated:Connect(panel.close)
	backdrop.Activated:Connect(panel.close)
	panel.sheet = sheet
	panel.picker = picker
	panel.pick = equip

	-- Studio checks: what the panel shows, and the smallest visible tap target in px.
	function panel.snapshot()
		local shown = {}
		for key, row in rows do
			if row.button.Visible then
				table.insert(shown, { key = key, order = row.button.LayoutOrder, name = row.name.Text, sub = row.sub.Text })
			end
		end
		table.sort(shown, function(a, b)
			return a.order < b.order
		end)
		local need = {}
		for _, r in needRows do
			if r.frame.Visible then
				table.insert(need, { name = r.name.Text, amount = r.amount.Text, short = r.amount.TextColor3 == T.RED })
			end
		end
		local s = Ui.scale()
		local worst = math.huge
		for _, d in sheet:GetDescendants() do
			if d:IsA("GuiButton") and d.Visible and d.AbsoluteSize.X > 0 then
				local vis, a = true, d.Parent
				while a and a ~= sheet do
					if a:IsA("GuiObject") and not a.Visible then
						vis = false
					end
					a = a.Parent
				end
				if vis then
					local size = Ui.restingSize(d)
					worst = math.min(worst, math.min(size.X, size.Y))
				end
			end
		end
		return {
			tab = st.tab, slot = st.slot, rows = shown,
			name = aName.Text, level = aLevel.Text, stat = aStat.Text, fits = aFits.Text, wornBy = wornBtn.Visible and wornName.Text or nil,
			needs = need, summary = summary.Text, action = action.Visible and action.Text or nil, disabled = action:GetAttribute("Disabled"),
			koban = Ui.motion.target(kobanText), materials = Ui.panelOpen(matSheet), picker = picker.snapshot(),
			busy = st.busy, replies = st.replies, lastToast = st.lastToast,
			worstPx = math.floor((if worst == math.huge then 0 else worst) * 10) / 10, scale = s, compact = Ui.compact(),
		}
	end
	return panel
end

return Panel
