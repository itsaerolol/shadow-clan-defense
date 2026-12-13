-- The recruit reveal (m5-spec 9.4, ui-system 4.7): paper strips unroll over the dimmed panel, the
-- ninja shows as an INK silhouette, a rarity seal slams, colour floods in, then name, tag and the
-- end card. The result is already final on the server; this only plays it. Tap anywhere before
-- the end card to skip to the final state. Reduced Motion: strips fade in final, end card at 0.6 s.
-- The stage (backdrop, row, end card) is built at lobby load so the first call has no pop-in.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Units = require(ReplicatedStorage.Shared.Units)
local Rarity = require(ReplicatedStorage.Shared.Rarity)
local Recruit = require(ReplicatedStorage.Shared.Recruit)
local Squad = require(ReplicatedStorage.Shared.Squad)
local Strings = require(ReplicatedStorage.Shared.Strings)

local Reveal = {}

local ROD = Color3.fromRGB(70, 46, 30)
local RARE_BLUE = Color3.fromRGB(60, 130, 230)

-- Beat times for one call (9.4). Legendary: slower unroll, longer hold, 3.8 s total.
-- The numbers live in Config.REVEAL (review L6).
local ONE = require(ReplicatedStorage.Shared.Config).REVEAL
local LEGEND_EXTRA = ONE.legendExtra

-- What a ninja call shows and does. GateCallTab passes its own kit with the same fields.
local function ninjaKit(Ui: any, ProfileView: any, panel: any, remotes: Instance): any
	local kit = { name = "RecruitReveal", price = Recruit.PRICE, addText = "ADD TO SQUAD", viewText = "NINJAS" }
	function kit.idOf(r: any): string
		return r.unitId
	end
	function kit.nameOf(id: string): string
		local u = Units.get(id)
		return u and u.name or id
	end
	function kit.element(id: string): string?
		local u = Units.get(id)
		return u and u.element
	end
	function kit.portrait(parent: Instance, id: string, props: any): ViewportFrame
		return Ui.portrait(parent, id, props)
	end
	function kit.canAdd(): boolean
		local d = ProfileView.data
		if not d then
			return false
		end
		for i = 1, Squad.SIZE do
			if (d.loadout.slots[i] or "") == "" then
				return true
			end
		end
		return false
	end
	-- ADD TO SQUAD: one LoadoutSet with the new ninja in the first empty slot, then close.
	function kit.add(unitId: string, _results: { any }, hide: () -> (), close: () -> ())
		local d = ProfileView.data
		if not d then
			return
		end
		local uid
		for k, x in d.units.owned do
			if x.id == unitId then
				uid = k
			end
		end
		if not uid then
			Ui.toast(Strings["code.NO_ANSWER"], "error")
			return
		end
		local slots = table.clone(d.loadout.slots)
		for i = 1, Squad.SIZE do
			if (slots[i] or "") == "" then
				slots[i] = uid
				break
			end
		end
		hide()
		task.spawn(function()
			local ok, code, text = (remotes:WaitForChild("LoadoutSet") :: RemoteFunction):InvokeServer(slots)
			if ok then
				Ui.audio.play("squad.add")
				Ui.toast(`{kit.nameOf(unitId)} joined the squad`, "info")
				close()
			else
				Ui.toast(text or Strings[`code.{code}`] or "Not right now", "error")
			end
		end)
	end
	function kit.view(id: string)
		local nin = Ui.panels and Ui.panels.ninjas
		if nin then
			panel.close()
			nin.open()
			nin.tapCard(id)
		end
	end
	return kit
end

function Reveal.build(Ui: any, ProfileView: any, scene: string, panel: any, custom: any?)
	local T = Ui.T.color
	local B = Ui.T.button
	local Audio = Ui.audio
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local reveal = {}
	local kit = custom or ninjaKit(Ui, ProfileView, panel, remotes)

	local layer = Ui.layer("Overlay", scene)
	local stage = Ui.new("TextButton", { Name = kit.name, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 40, Parent = layer })
	local row = Ui.new("Frame", { Name = "Strips", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), BackgroundTransparency = 1, ZIndex = 41, Parent = stage })
	local endCard = Ui.new("Frame", { Name = "EndCard", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -24, 0, 96), BackgroundTransparency = 1, Visible = false, ZIndex = 41, Parent = stage })
	local endGroup = Ui.new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 41, Parent = endCard })
	local totals = Ui.text(endGroup, { Name = "Totals", Size = UDim2.new(1, 0, 0, 24), Text = "", Font = Ui.DISPLAY, TextSize = 18, ZIndex = 42 })
	local btnRow = Ui.new("Frame", { Name = "Buttons", Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 34), BackgroundTransparency = 1, ZIndex = 42, Parent = endGroup })
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = btnRow })
	local bReturn = Ui.button(btnRow, "RETURN", B.paper[1], B.paper[2], { Name = "Return", Size = UDim2.fromOffset(170, 56), LayoutOrder = 1, TextSize = 20, ZIndex = 43 })
	local bAdd = Ui.button(btnRow, kit.addText, B.go[1], B.go[2], { Name = "AddToSquad", Size = UDim2.fromOffset(200, 56), LayoutOrder = 2, TextSize = 19, ZIndex = 43 })
	local bNinjas = Ui.button(btnRow, kit.viewText, B.info[1], B.info[2], { Name = "Ninjas", Size = UDim2.fromOffset(170, 56), LayoutOrder = 3, TextSize = 20, ZIndex = 43 })
	-- A call is a paid random item (koban can be bought): the odds are one tap away from CALL AGAIN too.
	local bOdds = Ui.button(btnRow, "ODDS", B.indigo[1], B.indigo[2], { Name = "Odds", Size = UDim2.fromOffset(80, 56), LayoutOrder = 4, TextSize = 18, ZIndex = 43 })
	local bAgain = Ui.button(btnRow, "CALL AGAIN", B.gold[1], B.gold[2], { Name = "CallAgain", Size = UDim2.fromOffset(210, 56), LayoutOrder = 5, TextSize = 19, ZIndex = 43 })

	-- One run of the reveal. Every timed step checks run.id so a skip or a new run stops it.
	local run = { id = 0, strips = {}, tweens = {}, data = nil :: any, count = 1, ended = true, started = 0, newIds = {} :: { string } }

	local function tween(obj: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
		local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
		table.insert(run.tweens, tw)
		tw:Play()
		return tw
	end
	local function at(id: number, t: number, fn: () -> ())
		task.delay(t, function()
			if run.id == id and not run.ended then
				fn()
			end
		end)
	end

	-- ── One strip ─────────────────────────────────────────────────────────────
	local function makeStrip(r: any, i: number, w: number, h: number)
		local id = kit.idOf(r)
		local element = kit.element(id)
		local rc = Ui.RARITY[r.rarity] or T.PAPER
		local holder = Ui.new("Frame", { Name = `Strip{i}`, Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, LayoutOrder = i, ZIndex = 41, Parent = row })
		local group = Ui.new("CanvasGroup", { Name = "Group", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 41, Parent = holder })
		-- The paper grows down from the top rod.
		local paper = Ui.new("Frame", { Name = "Paper", Size = UDim2.new(1, -12, 0, 0), Position = UDim2.fromOffset(6, 5), BackgroundColor3 = T.PAPER, ClipsDescendants = true, ZIndex = 42, Parent = group })
		local inner = Ui.new("Frame", { Name = "Inner", Size = UDim2.fromOffset(w - 12, h - 10), BackgroundTransparency = 1, ZIndex = 42, Parent = paper })
		local painted = Ui.art(inner, "panel_paper", { ZIndex = 41 }) -- on `inner`, so it unrolls with the strip
		if painted then
			Ui.swap(painted, function(loaded)
				paper.BackgroundTransparency = if loaded then 1 else 0
			end)
		end
		if r.rarity == "Epic" or r.rarity == "Legendary" then
			local line = Ui.new("Frame", { Name = "EpicLine", Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(6, 6), BackgroundTransparency = 1, ZIndex = 42, Parent = inner })
			Ui.corner(line, 4)
			Ui.stroke(line, rc, 2, true)
		end
		local rodTop = Ui.new("Frame", { Name = "RodTop", Size = UDim2.new(1, 0, 0, 10), BackgroundColor3 = ROD, ZIndex = 44, Parent = group })
		Ui.corner(rodTop, 5)
		local rodBottom = Ui.new("Frame", { Name = "RodBottom", Size = UDim2.new(1, 0, 0, 10), Position = UDim2.fromOffset(0, 0), BackgroundColor3 = ROD, ZIndex = 44, Parent = group })
		Ui.corner(rodBottom, 5)
		local ph = math.floor(h * 0.5)
		local vp = kit.portrait(inner, id, { Name = "Portrait", Size = UDim2.fromOffset(w - 32, ph), Position = UDim2.fromOffset(10, 12), ZIndex = 43 })
		vp.BackgroundTransparency = 1
		vp.ImageColor3 = T.INK
		vp.ImageTransparency = 1
		-- Text block: name, element, pips, rarity word.
		local info = Ui.new("CanvasGroup", { Name = "Info", Size = UDim2.fromOffset(w - 24, 56), Position = UDim2.fromOffset(6, ph + 16), BackgroundTransparency = 1, GroupTransparency = 1, ZIndex = 43, Parent = inner })
		local small = w < 200
		Ui.fitName(Ui.text(info, { Name = "Name", Size = UDim2.new(1, 0, 0, if small then 20 else 28), Text = kit.nameOf(id), Font = Ui.DISPLAY, TextSize = if small then 18 else 26, TextColor3 = T.INK, NoStroke = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44 }))
		local meta = Ui.new("Frame", { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, if small then 22 else 30), BackgroundTransparency = 1, ZIndex = 44, Parent = info })
		Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 2), VerticalAlignment = Enum.VerticalAlignment.Center, Parent = meta })
		if element and Ui.T.element[element] then
			Ui.elementDisc(meta, element, 18, { LayoutOrder = 0, ZIndex = 44 })
		end
		for p = 1, Rarity.rank[r.rarity] or 1 do
			Ui.mark(meta, "Pip", 10, rc, { LayoutOrder = p, ZIndex = 44 })
		end
		local word = Ui.text(meta, { Name = "Rarity", Size = UDim2.fromOffset(if small then 60 else 110, 20), Text = Strings[`rarity.{r.rarity}`] or string.upper(r.rarity), Font = Ui.DISPLAY, TextSize = if small then 13 else 15, TextColor3 = rc, LayoutOrder = 9, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44 })
		local ws = word:FindFirstChildOfClass("UIStroke")
		if ws then
			ws.Color, ws.Thickness = T.INK, 1.6
		end
		-- The rarity seal, slammed onto the lower corner.
		local sealSize = if small then 40 else 56
		local seal = Ui.new("Frame", { Name = "Seal", Size = UDim2.fromOffset(sealSize, sealSize), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(w - 12 - sealSize * 0.7, h - 10 - sealSize * 0.7), Rotation = 8, BackgroundColor3 = if r.rarity == "Rare" then RARE_BLUE else rc, Visible = false, ZIndex = 45, Parent = inner })
		Ui.corner(seal, 10)
		Ui.stroke(seal, T.INK, 2, true)
		Ui.mark(seal, "Pip", math.floor(sealSize * 0.5), T.PAPER, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 46 })
		local sealScale = Ui.new("UIScale", { Scale = 1.8, Parent = seal })
		-- The result tag: NEW, COPY +1 with star diamonds, or the koban amount.
		local tag = Ui.new("Frame", { Name = "Tag", Size = UDim2.fromOffset(if small then 110 else 150, 26), AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(8, h - 10 - 36), Rotation = -3, BackgroundColor3 = if r.kind == "new" then T.SEAL else T.INK, Visible = false, ZIndex = 45, Parent = inner })
		Ui.corner(tag, 6)
		local tagScale = Ui.new("UIScale", { Scale = 0.94, Parent = tag })
		local tagText = if r.kind == "new" then "NEW" elseif r.kind == "koban" then `+{r.koban} koban` else "COPY +1"
		Ui.text(tag, { Name = "Text", Size = UDim2.fromScale(1, 1), Text = tagText, Font = Ui.DISPLAY, TextSize = if small then 14 else 16, ZIndex = 46 })
		local diamonds = {}
		if r.kind == "copy" or r.kind == "star" then
			local drow = Ui.new("Frame", { Name = "Stars", Size = UDim2.fromOffset(5 * 15, 14), Position = UDim2.fromOffset(8, h - 10 - 54), BackgroundTransparency = 1, Visible = false, ZIndex = 45, Parent = inner })
			Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 1), Parent = drow })
			local lit = if r.kind == "star" then r.stars - 1 else r.stars
			for s = 1, Rarity.MAX_STARS do
				diamonds[s] = Ui.mark(drow, "Star", 14, if s <= lit then T.GOLD else T.GREY, { LayoutOrder = s, ZIndex = 46 })
			end
			diamonds.row = drow
		end
		-- Legendary: the ink slash and one sheen pass.
		local slash, sheen
		if r.rarity == "Legendary" then
			slash = Ui.new("Frame", { Name = "Slash", Size = UDim2.new(0, 0, 0, 6), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -10, 0.45, 0), Rotation = -28, BackgroundColor3 = T.INK, ZIndex = 47, Parent = inner })
			sheen = Ui.new("Frame", { Name = "Sheen", Size = UDim2.new(0, 40, 1.4, 0), Position = UDim2.new(0, -60, -0.2, 0), Rotation = 20, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.6, ZIndex = 47, Parent = inner })
		end
		return { r = r, holder = holder, group = group, paper = paper, rodBottom = rodBottom, vp = vp, info = info, seal = seal, sealScale = sealScale, tag = tag, tagScale = tagScale, diamonds = diamonds, slash = slash, sheen = sheen, w = w, h = h, final = false }
	end

	-- Puts a strip in its final look, instantly.
	local function finalize(s: any)
		s.paper.Size = UDim2.new(1, -12, 0, s.h - 10)
		s.rodBottom.Position = UDim2.fromOffset(0, s.h - 10)
		s.group.GroupTransparency = 0
		s.vp.ImageTransparency = 0
		s.vp.ImageColor3 = Ui.WHITE
		s.info.GroupTransparency = 0
		s.seal.Visible = true
		s.sealScale.Scale = 1
		s.tag.Visible = true
		s.tagScale.Scale = 1
		if s.diamonds.row then
			s.diamonds.row.Visible = true
			if s.r.kind == "star" then
				Ui.tintMark(s.diamonds[s.r.stars], T.GOLD)
			end
		end
		if s.slash then
			s.slash.Size = UDim2.new(1.3, 0, 0, 6)
		end
		if s.sheen then
			s.sheen.Visible = false
		end
		s.final = true
	end

	local function inkBurst(s: any)
		for k = 1, 6 do
			local a = (k / 6) * math.pi * 2
			local f = Ui.new("Frame", { Size = UDim2.fromOffset(6, 6), AnchorPoint = Vector2.new(0.5, 0.5), Position = s.seal.Position, BackgroundColor3 = T.INK, ZIndex = 44, Parent = s.seal.Parent })
			Ui.corner(f, 3)
			local tw = tween(f, 0.3, { Position = s.seal.Position + UDim2.fromOffset(math.cos(a) * 36, math.sin(a) * 36), BackgroundTransparency = 1 })
			tw.Completed:Connect(function()
				f:Destroy()
			end)
		end
	end

	-- ── Totals line and end card ──────────────────────────────────────────────
	local function totalsText(results: { any }): string
		local new, copies, stars, koban = 0, 0, 0, 0
		for _, r in results do
			if r.kind == "new" then
				new += 1
			elseif r.kind == "koban" then
				koban += r.koban
			else
				copies += 1
				if r.kind == "star" then
					stars += 1
				end
			end
		end
		local parts = {}
		if new > 0 then
			table.insert(parts, `{new} new.`)
		end
		if copies > 0 then
			table.insert(parts, `{copies} {if copies == 1 then "copy" else "copies"}.`)
		end
		if stars > 0 then
			table.insert(parts, `{stars} {if stars == 1 then "star" else "stars"}.`)
		end
		if koban > 0 then
			table.insert(parts, `{koban} koban back.`)
		end
		return table.concat(parts, " ")
	end

	local function showEnd()
		if run.ended then
			return
		end
		run.ended = true
		for _, tw in run.tweens do
			tw:Cancel()
		end
		table.clear(run.tweens)
		for _, s in run.strips do
			finalize(s)
		end
		panel.releaseHeld()
		local results = run.data.results
		totals.Text = if #results > 1 then totalsText(results) else ""
		local news = run.newIds
		bAdd.Visible = #news == 1 and kit.canAdd()
		bNinjas.Visible = #news > 0 and not bAdd.Visible
		local price = kit.price[run.count]
		local koban = (run.data.state and run.data.state.koban) or 0
		bAgain.Visible = koban >= price
		bAgain.Text = `CALL AGAIN  {price}`
		bOdds.Visible = bAgain.Visible
		endCard.Visible = true
		endGroup.GroupTransparency = if Ui.reducedMotion() then 0 else 1
		if not Ui.reducedMotion() then
			TweenService:Create(endGroup, TweenInfo.new(0.15), { GroupTransparency = 0 }):Play()
		end
		reveal.endedAt = os.clock() - run.started
	end

	function reveal.close()
		run.id += 1
		run.ended = true
		for _, tw in run.tweens do
			tw:Cancel()
		end
		table.clear(run.tweens)
		stage.Visible = false
		endCard.Visible = false
		panel.releaseHeld()
	end

	-- ── Play ──────────────────────────────────────────────────────────────────
	function reveal.play(data: any, count: number)
		run.id += 1
		local id = run.id
		for _, c in row:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		table.clear(run.strips)
		table.clear(run.tweens)
		run.data, run.count, run.ended, run.started = data, count, false, os.clock()
		run.newIds = {}
		for _, r in data.results do
			if r.kind == "new" then
				table.insert(run.newIds, kit.idOf(r))
			end
		end
		reveal.endedAt = nil
		local compact = Ui.compact()
		local results = data.results
		local w, h
		if #results > 1 then
			w, h = if compact then 120 else 150, if compact then 200 else 250
		else
			w, h = if compact then 180 else 240, if compact then 290 else 400
		end
		local gap = 12
		row.Size = UDim2.fromOffset(#results * w + (#results - 1) * gap, h)
		row.Position = UDim2.fromScale(0.5, if compact then 0.4 else 0.44)
		local layout = row:FindFirstChildOfClass("UIListLayout") or Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
		layout.Padding = UDim.new(0, gap)
		for i, r in results do
			run.strips[i] = makeStrip(r, i, w, h)
		end
		endCard.Visible = false
		stage.Visible = true
		stage.BackgroundTransparency = 1

		if Ui.reducedMotion() then
			stage.BackgroundTransparency = 0.35
			for _, s in run.strips do
				finalize(s)
				s.group.GroupTransparency = 1
				tween(s.group, 0.15, { GroupTransparency = 0 }, Enum.EasingStyle.Linear)
			end
			panel.spendKoban()
			at(id, ONE.reducedEnd, showEnd)
			return
		end

		tween(stage, ONE.dim, { BackgroundTransparency = 0.35 }, Enum.EasingStyle.Linear)
		local batch = #results > 1
		local hasLegend = false
		for _, r in results do
			hasLegend = hasLegend or r.rarity == "Legendary"
		end
		-- Slam order: left to right, a Legendary strip last.
		local order = {}
		for i, s in run.strips do
			table.insert(order, { s = s, i = i, legend = s.r.rarity == "Legendary" })
		end
		table.sort(order, function(a, b)
			if a.legend ~= b.legend then
				return not a.legend
			end
			return a.i < b.i
		end)
		local extra = if hasLegend and not batch then LEGEND_EXTRA else 0
		local lastSlam = 0
		at(id, ONE.dim, function()
			Audio.play("recruit.unroll")
			panel.spendKoban()
		end)
		for i, s in run.strips do
			local unrollAt = ONE.dim + (if batch then (i - 1) * ONE.batchStagger else 0)
			local unrollT = if s.r.rarity == "Legendary" and not batch then 0.4 else ONE.unroll
			at(id, unrollAt, function()
				tween(s.paper, unrollT, { Size = UDim2.new(1, -12, 0, s.h - 10) })
				tween(s.rodBottom, unrollT, { Position = UDim2.fromOffset(0, s.h - 10) })
			end)
			at(id, unrollAt + unrollT, function()
				s.vp.ImageTransparency = 0 -- the INK silhouette
			end)
		end
		for k, o in order do
			local s = o.s
			local slamAt = ONE.slam + extra + (if batch then (k - 1) * ONE.batchStagger else 0)
			lastSlam = math.max(lastSlam, slamAt)
			at(id, slamAt, function()
				s.seal.Visible = true
				tween(s.sealScale, 0.12, { Scale = 1 }, Enum.EasingStyle.Back)
				Audio.play(`recruit.slam.{string.lower(s.r.rarity)}`)
				if s.r.rarity == "Rare" then
					inkBurst(s)
				end
				if s.slash then
					tween(s.slash, 0.12, { Size = UDim2.new(1.3, 0, 0, 6) })
				end
			end)
			at(id, slamAt + 0.12, function()
				tween(s.vp, 0.3, { ImageColor3 = Ui.WHITE })
				if s.sheen then
					tween(s.sheen, 0.6, { Position = UDim2.new(1, 20, -0.2, 0) })
				end
			end)
			at(id, slamAt + 0.42, function()
				tween(s.info, 0.15, { GroupTransparency = 0 })
			end)
		end
		local tagAt = if batch then math.max(2.0, lastSlam + 0.45) else ONE.tag + extra
		at(id, tagAt, function()
			local playedNew, playedCopy = false, false
			for _, s in run.strips do
				s.tag.Visible = true
				tween(s.tagScale, 0.16, { Scale = 1 })
				if s.diamonds.row then
					s.diamonds.row.Visible = true
				end
				if s.r.kind == "new" and not playedNew then
					Audio.play("recruit.new")
					playedNew = true
				elseif s.r.kind ~= "new" and not playedCopy then
					Audio.play("recruit.copy")
					playedCopy = true
				end
			end
		end)
		at(id, tagAt + 0.2, function()
			for _, s in run.strips do
				if s.r.kind == "star" then
					local m = s.diamonds[s.r.stars]
					Ui.tintMark(m, T.GOLD)
					local sc = Ui.new("UIScale", { Scale = 1.6, Parent = m })
					tween(sc, 0.12, { Scale = 1 }, Enum.EasingStyle.Back)
					Audio.play("recruit.star")
				end
			end
		end)
		at(id, tagAt + 0.4, function()
			panel.releaseHeld() -- the Oath Card stamps or clears behind the strips
		end)
		-- One Legendary: 3.8 s (0.4 s slower unroll and hold, 9.4). A batch: 3.6 s.
		local total = if batch then ONE.batchTotal + math.max(0, tagAt - 2.0) elseif hasLegend then ONE.legendTotal else ONE.total
		at(id, total - 0.15, showEnd)
	end

	-- Tap anywhere: before the end card it skips; after it, it returns.
	stage.Activated:Connect(function()
		if not run.ended then
			showEnd()
		else
			reveal.close()
		end
	end)
	bReturn.Activated:Connect(reveal.close)
	bOdds.Activated:Connect(function()
		reveal.close()
		panel.openOdds()
	end)
	bNinjas.Activated:Connect(function()
		local id = run.newIds[1]
		reveal.close()
		if id then
			kit.view(id)
		end
	end)
	bAdd.Activated:Connect(function()
		reveal.addToSquad()
	end)
	bAgain.Activated:Connect(function()
		local count = run.count
		reveal.close()
		panel.call(count)
	end)

	-- The kit's add button (ADD TO SQUAD, or ADD TO RACK for a gate).
	function reveal.addToSquad()
		local id = run.newIds[1]
		if not id then
			return
		end
		kit.add(id, run.data.results, function()
			bAdd.Visible = false
		end, reveal.close)
	end

	function reveal.isOpen(): boolean
		return stage.Visible
	end

	-- Studio checks.
	function reveal.snapshot()
		local strips = {}
		for _, s in run.strips do
			table.insert(strips, {
				unitId = kit.idOf(s.r),
				rarity = s.r.rarity,
				kind = s.r.kind,
				seal = s.seal.Visible,
				tag = s.tag.Visible,
				colour = s.vp.ImageColor3 == Ui.WHITE,
				silhouette = s.vp.ImageColor3 == T.INK and s.vp.ImageTransparency == 0,
				size = { s.w, s.h },
				final = s.final,
			})
		end
		local buttons = {}
		for _, b in { bReturn, bAdd, bNinjas, bOdds, bAgain } do
			if b.Visible then
				table.insert(buttons, b.Name)
			end
		end
		return { open = stage.Visible, ended = run.ended, endCard = endCard.Visible, totals = totals.Text, buttons = buttons, again = bAgain.Text, strips = strips, endedAt = reveal.endedAt, elapsed = os.clock() - run.started, reduced = Ui.reducedMotion() }
	end

	function reveal.skip()
		if stage.Visible and not run.ended then
			showEnd()
		end
	end
	return reveal
end

return Reveal
