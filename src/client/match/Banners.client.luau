-- Wave banner (ui-system 2.7) and server toasts.
-- Wave banner: brush banner 520 x 64 at 24% of the screen height, "WAVE 5" plus the element
-- marks of that wave's oni. Sweeps in from the left (0.22 s), holds 1.2 s, leaves right (0.18 s).
-- The last wave reads "LAST WAVE" on a seal-red fill. Never blocks input.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Parent.Core.Ui)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Endless = require(ReplicatedStorage.Shared.Endless)
-- The wave rows of the map in play (MapId; map 1 before the server sets it).
local function waveRows(): any
	local id = workspace:GetAttribute("MapId")
	return Maps.waves(if Maps.row(id) then id else Maps.first)
end
local T = Ui.T
local remotes = ReplicatedStorage:WaitForChild("Remotes")

-- The session setting or the Roblox setting (m3 review M3): one source, Ui.reducedMotion.
local function reduced(): boolean
	return Ui.reducedMotion()
end

local holder = Ui.new("Frame", {
	Name = "WaveBanner",
	Size = UDim2.fromOffset(520, 64),
	Position = UDim2.fromScale(0.5, 0.24),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Visible = false,
	Active = false,
	ZIndex = 30,
	Parent = Ui.layer("Overlay", "Match"),
})
local GatePanel = require(script.Parent.Parent.Parent:WaitForChild("UI"):WaitForChild("panels"):WaitForChild("GatePanel"))
GatePanel.avoid(holder)
local group = Ui.new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = holder })
-- Brush banner: body plus a dry-brush tail of three bars on the right.
local body = Ui.new("Frame", { Name = "Body", Size = UDim2.new(1, -60, 1, 0), BackgroundColor3 = T.color.INK, BackgroundTransparency = 0.1, Rotation = -3, Parent = group })
Ui.corner(body, 4)
local edge = Ui.new("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = T.color.PAPER, Parent = body })
local tails = {}
for i, len in { 1, 0.88, 0.72 } do
	local bar = Ui.new("Frame", {
		Size = UDim2.new(0, 60 * len, 1 / 3, 0),
		Position = UDim2.new(1, 0, (i - 1) / 3, 0),
		BackgroundColor3 = T.color.INK,
		BackgroundTransparency = if i == 1 then 0.1 else 0.25,
		Parent = body,
	})
	Ui.corner(bar, 4)
	table.insert(tails, bar)
end
local title = Ui.text(body, { Font = T.font.display, TextSize = 34, Size = UDim2.new(1, 0, 0, 38), Position = UDim2.fromOffset(30, 4), TextXAlignment = Enum.TextXAlignment.Center })
local marks = Ui.new("Frame", { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 30, 0, 40), BackgroundTransparency = 1, Parent = body })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), Parent = marks })

local token = 0
local function show(wave: number)
	local WaveData = waveRows()
	local endless = workspace:GetAttribute("Mode") == "endless"
	local row = if endless then Endless.row(WaveData, wave) else WaveData[wave]
	if not row then
		return
	end
	token += 1
	local my = token
	local last = not endless and wave == #WaveData
	local fillColor = if last then T.color.SEAL else T.color.INK
	body.BackgroundColor3 = fillColor
	for _, b in tails do
		b.BackgroundColor3 = fillColor
	end
	edge.Visible = true
	title.Text = if last then "LAST WAVE" else `WAVE {wave}`
	for _, c in marks:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local seen = {}
	for _, g in row.groups do
		if not seen[g.element] then
			seen[g.element] = true
			Ui.elementDisc(marks, g.element, 20)
		end
	end
	holder.Visible = true
	if reduced() then
		group.Position = UDim2.new()
		group.GroupTransparency = 1
		TweenService:Create(group, TweenInfo.new(0.15), { GroupTransparency = 0 }):Play()
	else
		group.GroupTransparency = 0
		group.Position = UDim2.new(-1.2, 0, 0, 0)
		TweenService:Create(group, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Position = UDim2.new() }):Play()
	end
	task.delay(0.22 + 1.2, function()
		if my ~= token then
			return
		end
		if reduced() then
			TweenService:Create(group, TweenInfo.new(0.15), { GroupTransparency = 1 }):Play()
		else
			TweenService:Create(group, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(1.2, 0, 0, 0) }):Play()
		end
		task.wait(0.2)
		if my == token then
			holder.Visible = false
		end
	end)
end

local lastWave = 0
local function onWave()
	local w = workspace:GetAttribute("Wave") or 0
	if workspace:GetAttribute("MatchState") == "Wave" and w ~= lastWave and w > 0 then
		lastWave = w
		show(w)
	elseif w == 0 then
		lastWave = 0
	end
end
workspace:GetAttributeChangedSignal("Wave"):Connect(onWave)
workspace:GetAttributeChangedSignal("MatchState"):Connect(onWave)

-- ── Boss banner and boss bar ───────────────────────────────────────────────
-- Banner: 440 x 84 card in the boss element's colour. Lands at 30% height (scale 1.2 to 1),
-- holds 1.6 s, then shrinks to 0.7 and docks at the top slot (y 70) for the rest of the warning.
-- A bar along the bottom drains to the spawn time. When the boss is out it becomes the boss bar:
-- 360 x 16 at y 70, element seal 28 at the left, name above, HP number at the right.
local Oni = require(ReplicatedStorage.Shared.Oni)
local Elements = require(ReplicatedStorage.Shared.Elements)

local bossHolder = Ui.new("Frame", {
	Name = "BossBanner",
	Size = UDim2.fromOffset(440, 84),
	Position = UDim2.fromScale(0.5, 0.3),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 30,
	Parent = Ui.layer("Overlay", "Match"),
})
local bossScale = Ui.new("UIScale", { Parent = bossHolder })
local bossCard = Ui.new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.color.PANEL, Parent = bossHolder })
Ui.corner(bossCard, 14)
local bossStroke = Ui.stroke(bossHolder, T.color.WHITE, 3, true)
Ui.corner(bossHolder, 14)
local seal = Ui.new("Frame", { Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(12, 12), Rotation = 5, BackgroundColor3 = T.color.SEAL, Parent = bossCard })
Ui.corner(seal, 6)
local sealLine = Ui.new("Frame", { Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3), BackgroundTransparency = 1, Parent = seal })
Ui.corner(sealLine, 4)
Ui.stroke(sealLine, T.color.PAPER, 2, true)
Ui.text(bossCard, { Text = "BOSS INCOMING", Font = T.font.display, TextSize = 15, TextColor3 = T.color.MUTE, Size = UDim2.fromOffset(340, 16), Position = UDim2.fromOffset(86, 6), TextXAlignment = Enum.TextXAlignment.Left })
local bossName = Ui.text(bossCard, { Font = T.font.display, TextSize = 26, Size = UDim2.fromOffset(340, 28), Position = UDim2.fromOffset(86, 22), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
local weakRow = Ui.new("Frame", { Size = UDim2.fromOffset(340, 20), Position = UDim2.fromOffset(86, 52), BackgroundTransparency = 1, Parent = bossCard })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), Parent = weakRow })
Ui.text(weakRow, { Text = "WEAK TO", TextSize = 16, TextColor3 = T.color.MUTE, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), LayoutOrder = 1 })
local weakName = Ui.text(weakRow, { TextSize = 16, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), LayoutOrder = 3 })
local drain = Ui.new("Frame", { Size = UDim2.new(1, 0, 0, 6), Position = UDim2.new(0, 0, 1, -6), BackgroundColor3 = T.color.WHITE, Parent = bossCard })
-- M6 rule line under WEAK TO (m6-spec 6.2 to 6.4); the card grows 20 du when it has one.
local ruleLine = Ui.text(bossCard, { TextSize = 14, TextColor3 = T.color.PAPER, Size = UDim2.fromOffset(340, 18), Position = UDim2.fromOffset(86, 74), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Visible = false })

-- Compact with a ninja's panel open (320 du at the right edge): how far left a centred strip
-- of this width moves to stay clear of it.
local function aside(of: GuiObject, width: number): number
	local root = of.Parent :: GuiObject
	if not (Ui.compact() and Ui.state.manage) or root.AbsoluteSize.X < 2 then
		return 0
	end
	return math.min(0, math.floor(root.AbsoluteSize.X / Ui.scale() / 2 - 340 - width / 2))
end

-- Boss bar.
local bossBar = Ui.new("Frame", {
	Name = "BossBar",
	Size = UDim2.fromOffset(360, 16),
	Position = UDim2.new(0.5, 0, 0, 88),
	AnchorPoint = Vector2.new(0.5, 0),
	BackgroundColor3 = T.color.INK,
	Visible = false,
	Parent = Ui.layer("Hud", "Match"),
})
Ui.corner(bossBar, 4)
Ui.stroke(bossBar, T.color.INK, 2, true)
local bossFill = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.color.WHITE, Parent = bossBar })
Ui.corner(bossFill, 4)
Ui.gradient(bossFill, T.health.oni[1], T.health.oni[2])
-- Shell line (m6-spec 6.3): a thin cyan bar just above the boss bar while the boss has a shell.
local shellTrack = Ui.new("Frame", { Name = "Shell", Size = UDim2.new(1, 0, 0, 5), Position = UDim2.new(0, 0, 0, -8), BackgroundColor3 = T.color.INK, Visible = false, Parent = bossBar })
Ui.corner(shellTrack, 2)
local shellFill = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(90, 220, 240), Parent = shellTrack })
Ui.corner(shellFill, 2)
local bossBarName = Ui.text(bossBar, { Font = T.font.display, TextSize = 15, Size = UDim2.fromOffset(300, 16), Position = UDim2.fromOffset(20, -18), TextXAlignment = Enum.TextXAlignment.Left })
local bossBarHp = Ui.text(bossBar, { TextSize = 13, Size = UDim2.new(1, -8, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3 })
local barSeal = Ui.new("Frame", { Size = UDim2.fromOffset(28, 28), Position = UDim2.new(0, -14, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 5, BackgroundColor3 = T.color.SEAL, ZIndex = 4, Parent = bossBar })
-- Regular: 360 x 16 du under the top bar, name above. Compact: 260 x 15 du at top centre y 4,
-- name inside the bar on the left (m3-spec 2.4). A ninja's panel pushes it left, and down clear
-- of the omen seals.
local function layoutBossBar()
	if Ui.compact() then
		local x = aside(bossBar, 260)
		bossBar.Size, bossBar.Position = UDim2.fromOffset(260, 15), UDim2.new(0.5, x, 0, if x < 0 then 14 else 4)
		bossBarName.Size, bossBarName.Position, bossBarName.TextSize, bossBarName.ZIndex = UDim2.new(1, -60, 1, 0), UDim2.fromOffset(16, 0), 14, 3
		bossBarHp.TextSize = 14 -- 11 px floor down to s 0.8
		barSeal.Size = UDim2.fromOffset(20, 20)
	else
		bossBar.Size, bossBar.Position = UDim2.fromOffset(360, 16), UDim2.new(0.5, 0, 0, 88)
		bossBarName.Size, bossBarName.Position, bossBarName.TextSize = UDim2.fromOffset(300, 16), UDim2.fromOffset(20, -18), 15
		bossBarHp.TextSize = 13
		barSeal.Size = UDim2.fromOffset(28, 28)
	end
end
Ui.onLayout(layoutBossBar)
layoutBossBar()
GatePanel.avoid(bossBar)
GatePanel.avoid(bossBarName)
GatePanel.avoid(bossHolder)
-- The banner's place once it shrinks into the top slot: 440 du at 0.7.
local docked = false
local function dockAt(): UDim2
	return UDim2.new(0.5, aside(bossHolder, 308), 0, 70)
end
Ui.onState(function(key: string)
	if key ~= "manage" then
		return
	end
	layoutBossBar()
	if docked and bossHolder.Visible then
		bossHolder.Position = dockAt()
	end
end)
Ui.corner(barSeal, 6)

local function setMark(holder: GuiObject, element: string, size: number)
	for _, c in holder:GetChildren() do
		if c:IsA("Frame") and c.Name:find("Mark$") then
			c:Destroy()
		end
	end
	Ui.mark(holder, element, size, T.color.PAPER, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = holder.ZIndex + 1 })
end

local bossToken = 0
remotes:WaitForChild("BossWarn").OnClientEvent:Connect(function(bossId: string, element: string, spawnsAt: number)
	bossToken += 1
	local my = bossToken
	local def = Oni.bosses[bossId]
	local colors = T.element[element]
	local weak = Elements.weakTo[element]
	bossName.Text = string.upper(if def then def.title else bossId)
	local rule = Strings[`boss.{bossId}.line`]
	if bossId == "gan" and workspace:GetAttribute("MapId") == "ember_pass" then
		rule = Strings["boss.gan.gateLine"]
	end
	ruleLine.Text = rule or ""
	ruleLine.Visible = rule ~= nil
	bossHolder.Size = UDim2.fromOffset(440, if rule then 104 else 84)
	bossStroke.Color = colors.bright
	seal.BackgroundColor3 = colors.dark
	setMark(seal, element, 36)
	for _, c in weakRow:GetChildren() do
		if c.Name == "ElementDisc" then
			c:Destroy()
		end
	end
	local disc = Ui.elementDisc(weakRow, weak, 20)
	disc.LayoutOrder = 2
	weakName.Text = string.upper(weak)
	weakName.TextColor3 = T.element[weak].bright
	drain.BackgroundColor3 = colors.bright
	local total = math.max(0.1, spawnsAt - workspace:GetServerTimeNow())
	drain.Size = UDim2.new(1, 0, 0, 6)
	TweenService:Create(drain, TweenInfo.new(total, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 6) }):Play()

	docked = false
	bossHolder.Visible = true
	bossHolder.Position = UDim2.fromScale(0.5, 0.3)
	bossHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	if reduced() then
		bossScale.Scale = 1
		bossCard.GroupTransparency = 1
		TweenService:Create(bossCard, TweenInfo.new(0.15), { GroupTransparency = 0 }):Play()
	else
		bossCard.GroupTransparency = 0
		bossScale.Scale = 1.2
		TweenService:Create(bossScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	Ui.setToastOffset(134)
	task.delay(0.2 + 1.6, function()
		if my ~= bossToken then
			return
		end
		-- Dock at the top slot, shrunk to 0.7.
		local info = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
		docked = true
		bossHolder.AnchorPoint = Vector2.new(0.5, 0)
		bossHolder.Position = UDim2.new(0.5, 0, 0.3, -42)
		TweenService:Create(bossHolder, info, { Position = dockAt() }):Play()
		TweenService:Create(bossScale, info, { Scale = 0.7 }):Play()
	end)
	task.delay(total, function()
		if my == bossToken then
			bossHolder.Visible = false
		end
	end)
end)

local function refreshBoss()
	local name = workspace:GetAttribute("BossName") or ""
	local hp, max = workspace:GetAttribute("BossHP") or 0, workspace:GetAttribute("BossMax") or 1
	local show = name ~= ""
	bossBar.Visible = show
	if show then
		bossHolder.Visible = false
		-- The server clears BossElement to "" just before BossName: fall back while that lands.
		local element = workspace:GetAttribute("BossElement")
		if not T.element[element or ""] then
			element = "Fire"
		end
		bossBarName.Text = string.upper(name)
		barSeal.BackgroundColor3 = T.element[element].dark
		if not barSeal:FindFirstChild(element .. "Mark") then
			setMark(barSeal, element, 18)
		end
		bossBarHp.Text = string.format("%d", hp)
		local sh, shMax = workspace:GetAttribute("BossShield") or 0, workspace:GetAttribute("BossShieldMax") or 0
		shellTrack.Visible = shMax > 0
		if shMax > 0 then
			local frac = math.clamp(sh / shMax, 0, 1)
			if frac >= 1 and shellFill.Size.X.Scale < 0.99 and not reduced() then
				-- Regrow pulse: the track flashes cyan, then settles.
				shellTrack.BackgroundColor3 = Color3.fromRGB(200, 250, 255)
				TweenService:Create(shellTrack, TweenInfo.new(0.4), { BackgroundColor3 = T.color.INK }):Play()
			end
			TweenService:Create(shellFill, TweenInfo.new(0.15), { Size = UDim2.fromScale(frac, 1) }):Play()
		end
		TweenService:Create(bossFill, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(math.clamp(hp / math.max(1, max), 0, 1), 1) }):Play()
	end
	Ui.setToastOffset(if show or (workspace:GetAttribute("VoteKind") or "") ~= "" or bossHolder.Visible then 134 else 74)
end
for _, a in { "BossName", "BossHP", "BossMax", "BossElement", "BossShield", "BossShieldMax" } do
	workspace:GetAttributeChangedSignal(a):Connect(refreshBoss)
end
refreshBoss()
