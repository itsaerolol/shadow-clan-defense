-- Top HUD (gate HP, wave line, timer) and the results screen.
-- Results follow Aether's beat: a tilted white card pops in, turns black, holds,
-- then two diagonal stripes wipe across (lime on a win, red on a loss) and reveal the content.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Parent.Core.Ui)
local Placement = require(ReplicatedStorage.Shared.Placement)
local Config = require(ReplicatedStorage.Shared.Config)
local EarlyCall = require(ReplicatedStorage.Shared.EarlyCall)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) -- keys 1-5 belong to the hotbar
end)

local function attr(name: string, default: any): any
	local v = workspace:GetAttribute(name)
	return if v == nil then default else v
end

local function clock(seconds: number): string
	return string.format("%02d:%02d", seconds // 60, seconds % 60)
end

-- ── Top: gate HP bar, wave line, timer ─────────────────────────────────────
-- Regular: 480 x 26 du bar at y 6 with the wave line and timer under it (Hud layer).
-- Compact: wave pill, 280 x 22 bar, timer pill in one row (418 du) in the top bar strip
-- when it is 430 du or wider, else at y 4 on the Hud layer (m3-spec 2.4).
local top = Ui.new("Frame", {
	Name = "Top",
	Size = UDim2.fromOffset(480, 60),
	Position = UDim2.new(0.5, 0, 0, 6),
	AnchorPoint = Vector2.new(0.5, 0),
	BackgroundTransparency = 1,
	Parent = Ui.layer("Hud"),
})
local bar = Ui.new("Frame", { Name = "ShrineBar", Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Ui.INK, Parent = top })
Ui.corner(bar, 13)
Ui.stroke(bar, Ui.INK, 2.5, true)
local fill = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.WHITE, Parent = bar })
Ui.corner(fill, 13)
Ui.gradient(fill, Color3.fromRGB(120, 240, 60), Color3.fromRGB(40, 170, 30))
local hpText = Ui.text(bar, { Size = UDim2.fromScale(1, 1), TextSize = 17, ZIndex = 2 })
local waveText = Ui.text(top, { Name = "Wave", Size = UDim2.fromOffset(240, 24), Position = UDim2.fromOffset(16, 28), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left })
local timerText = Ui.text(top, { Name = "Timer", Size = UDim2.fromOffset(120, 24), Position = UDim2.new(1, -136, 0, 28), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right })
local refreshTop -- forward: rewrites the wave text for the current set
local function layoutTop()
	local compact = Ui.compact()
	local stripDu = Ui.screen("Topbar").AbsoluteSize.X / Ui.scale()
	for _, t in { waveText, timerText } do
		t.BackgroundColor3 = Ui.INK
		t.BackgroundTransparency = if compact then 0.35 else 1
		if not t:FindFirstChildOfClass("UICorner") then
			Ui.corner(t, 11)
		end
		t:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, if compact then 11 else 0)
	end
	if compact then
		top.Parent = if stripDu >= 430 then Ui.layer("Topbar") else Ui.layer("Hud")
		top.Size = UDim2.fromOffset(418, 22)
		top.AnchorPoint = if stripDu >= 430 then Vector2.new(0.5, 0.5) else Vector2.new(0.5, 0)
		top.Position = if stripDu >= 430 then UDim2.fromScale(0.5, 0.5) else UDim2.new(0.5, 0, 0, 4)
		bar.Size = UDim2.fromOffset(280, 22)
		bar.Position = UDim2.fromOffset(69, 0)
		hpText.TextSize = 14
		waveText.Size, waveText.Position, waveText.TextSize = UDim2.fromOffset(66, 22), UDim2.fromOffset(0, 0), 14
		waveText.TextXAlignment = Enum.TextXAlignment.Center
		timerText.Size, timerText.Position, timerText.TextSize = UDim2.fromOffset(60, 22), UDim2.new(1, -60, 0, 0), 14
		timerText.TextXAlignment = Enum.TextXAlignment.Center
	else
		top.Parent = Ui.layer("Hud")
		top.Size, top.AnchorPoint, top.Position = UDim2.fromOffset(480, 60), Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 6)
		bar.Size, bar.Position = UDim2.new(1, 0, 0, 26), UDim2.new()
		hpText.TextSize = 17
		waveText.Size, waveText.Position, waveText.TextSize = UDim2.fromOffset(240, 24), UDim2.fromOffset(16, 28), 20
		waveText.TextXAlignment = Enum.TextXAlignment.Left
		timerText.Size, timerText.Position, timerText.TextSize = UDim2.fromOffset(120, 24), UDim2.new(1, -136, 0, 28), 20
		timerText.TextXAlignment = Enum.TextXAlignment.Right
	end
	if refreshTop then
		refreshTop()
	end
end
Ui.onLayout(layoutTop)
task.defer(function()
	Ui.screen("Topbar"):GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutTop)
	layoutTop()
end)

local replayPill = Ui.button(Ui.gui, "REPLAY", Ui.LIME, Color3.fromRGB(60, 160, 20), {
	Size = UDim2.fromOffset(150, 44),
	Position = UDim2.new(0.5, 0, 0, 74),
	AnchorPoint = Vector2.new(0.5, 0),
	TextSize = 22,
	Visible = false,
})
replayPill.Activated:Connect(function()
	remotes.Vote:FireServer("Replay")
end)

-- ── Bank list (co-op): top right, 150 wide, 22 per player. Hidden when solo.
local bankList = Ui.new("Frame", {
	Name = "BankList",
	Size = UDim2.fromOffset(150, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Position = UDim2.new(1, -70, 0, 8),
	AnchorPoint = Vector2.new(1, 0),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = Ui.layer("Hud"),
})
Ui.new("UIListLayout", { Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder, Parent = bankList })
-- Rows are built when the player list changes; a coin change only sets that row's text.
local bankConns = {}
local function watchBanks()
	for _, c in bankConns do
		c:Disconnect()
	end
	table.clear(bankConns)
	for _, c in bankList:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local list = Players:GetPlayers()
	bankList.Visible = #list > 1 and not Ui.compact() -- compact: shown in Settings as Team (S4)
	if #list <= 1 then
		return
	end
	for i, p in list do
		local row = Ui.new("Frame", { Size = UDim2.fromOffset(150, 22), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.45, LayoutOrder = i, Parent = bankList })
		Ui.text(row, { Text = p.DisplayName, TextSize = 13, Size = UDim2.fromOffset(84, 22), Position = UDim2.fromOffset(6, 0), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = if p == player then Ui.GOLD else Ui.WHITE })
		Ui.coin(row, 12, UDim2.fromOffset(92, 5))
		local coins = Ui.text(row, { Text = tostring(p:GetAttribute("Coins") or 0), TextSize = 13, Size = UDim2.fromOffset(44, 22), Position = UDim2.fromOffset(106, 0), TextXAlignment = Enum.TextXAlignment.Left })
		table.insert(bankConns, p:GetAttributeChangedSignal("Coins"):Connect(function()
			coins.Text = tostring(p:GetAttribute("Coins") or 0)
		end))
	end
end
Players.PlayerAdded:Connect(watchBanks)
Ui.onLayout(function()
	bankList.Visible = #Players:GetPlayers() > 1 and not Ui.compact()
end)
Players.PlayerRemoving:Connect(function()
	task.defer(watchBanks)
end)
watchBanks()

-- ── Vote card (ui-system 2.6): 330 x 58 at top centre y 70. One pip per player, lit when voted.
local T = Ui.T
local holder: Frame -- results card, built below
local VOTE_TEXT = {
	Start = { title = "READY UP", button = "READY" },
	Skip = { title = "NEXT WAVE EARLY", short = "SEND EARLY", button = "SEND IT" },
	Replay = { title = "PLAY AGAIN", button = "AGAIN" },
}
local voteCard = Ui.new("Frame", {
	Name = "VoteCard",
	Size = UDim2.fromOffset(330, 58),
	Position = UDim2.new(0.5, 0, 0, 70),
	AnchorPoint = Vector2.new(0.5, 0),
	BackgroundColor3 = T.color.INK,
	BackgroundTransparency = 0.2,
	Visible = false,
	Parent = Ui.layer("Hud"),
})
Ui.corner(voteCard, 14)
Ui.stroke(voteCard, T.color.LINE, 2, true)
local voteTitle = Ui.text(voteCard, { Font = T.font.display, TextSize = 20, TextColor3 = T.color.GOLD, Size = UDim2.fromOffset(170, 24), Position = UDim2.fromOffset(16, 6), TextXAlignment = Enum.TextXAlignment.Left })
local voteBonus = Ui.text(voteCard, { TextSize = 16, TextColor3 = T.color.GOLD, Size = UDim2.fromOffset(60, 20), Position = UDim2.fromOffset(16, 32), TextXAlignment = Enum.TextXAlignment.Left, Visible = false })
local pipRow = Ui.new("Frame", { Size = UDim2.fromOffset(150, 12), Position = UDim2.fromOffset(16, 36), BackgroundTransparency = 1, Parent = voteCard })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Center, Parent = pipRow })
local voteBtn = Ui.button(voteCard, "READY", T.button.go[1], T.button.go[2], {
	Name = "Button",
	Size = UDim2.fromOffset(120, 50),
	Position = UDim2.new(1, -4, 0.5, 0),
	AnchorPoint = Vector2.new(1, 0.5),
	TextSize = 20,
})
voteBtn:SetAttribute("Sfx", "vote")

-- Regular: 330 x 58 top centre y 70, button 120 x 50 on the right.
-- Compact: 150 x 106 on the right edge, centre at 42% height, button 150 x 56 under the title
-- (m3-spec 2.4, 2.7 say 50 du; 56 keeps 44 px at the lowest compact s, 0.8).
-- Compact with the manage panel open: docked to the left edge, top at 30% height, above the
-- left reserve (M3-12). Compact while placing: hidden (refreshVote).
local function layoutVote()
	if Ui.compact() then
		voteCard.Size = UDim2.fromOffset(150, 106)
		if Ui.state.panel then
			voteCard.AnchorPoint, voteCard.Position = Vector2.new(0, 0), UDim2.new(0, 8, 0.3, 0)
		else
			voteCard.AnchorPoint, voteCard.Position = Vector2.new(1, 0.5), UDim2.new(1, -8, 0.42, 0)
		end
		voteTitle.Size, voteTitle.Position, voteTitle.TextSize = UDim2.fromOffset(134, 22), UDim2.fromOffset(8, 4), 17
		voteBonus.Position = UDim2.fromOffset(96, 26) -- right of the pips, under the title
		pipRow.Size = UDim2.fromOffset(84, 12) -- inside the 150 card (T1 offSafe); refreshVote places it
		voteBtn.Size, voteBtn.AnchorPoint, voteBtn.Position = UDim2.fromOffset(150, 56), Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, 0)
	else
		voteCard.Size, voteCard.AnchorPoint, voteCard.Position = UDim2.fromOffset(330, 58), Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 70)
		voteTitle.Size, voteTitle.Position, voteTitle.TextSize = UDim2.fromOffset(170, 24), UDim2.fromOffset(16, 6), 20
		voteBonus.Position = UDim2.fromOffset(16, 32)
		pipRow.Size = UDim2.fromOffset(150, 12)
		voteBtn.Size, voteBtn.AnchorPoint, voteBtn.Position = UDim2.fromOffset(120, 50), Vector2.new(1, 0.5), UDim2.new(1, -4, 0.5, 0)
	end
end
Ui.onLayout(layoutVote)
layoutVote()
local refreshVoteFwd
Ui.onState(function()
	layoutVote()
	if refreshVoteFwd then
		refreshVoteFwd()
	end
end)

voteBtn.Activated:Connect(function()
	local k = attr("VoteKind", "")
	if k ~= "" and not player:GetAttribute("Voted") then
		remotes.Vote:FireServer(k)
	end
end)

local function earlyCall(): number
	if attr("MatchState", "") ~= "Wave" or attr("EnemiesLeft", 0) <= 0 then
		return 0
	end
	-- Same sum the server pays each player: capped, then this team size's bonus share.
	local left = attr("TimerEnds", 0) - workspace:GetServerTimeNow()
	return EarlyCall.each(left, attr("TeamSize", 1))
end

local function refreshVote()
	local k = attr("VoteKind", "")
	local text = VOTE_TEXT[k]
	local show = text ~= nil and not (k == "Replay" and holder and holder.Visible)
	voteCard.Visible = show and not (Ui.compact() and Ui.state.placing)
	Ui.setToastOffset(if show or attr("BossName", "") ~= "" then 134 else 74)
	if not text then
		return
	end
	voteTitle.Text = if Ui.compact() and text.short then text.short else text.title
	local voted = player:GetAttribute("Voted") == true
	voteBtn.Text = if voted then "WAITING" else text.button
	local fillKind = if voted then T.button.steel else T.button.go
	Ui.setButtonColors(voteBtn, fillKind[1], fillKind[2])
	local players, yes = attr("VotePlayers", 1), attr("VoteYes", 0)
	for _, c in pipRow:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	for i = 1, players do
		local pip = Ui.new("Frame", { Size = UDim2.fromOffset(10, 10), Rotation = 45, BackgroundColor3 = if i <= yes then T.color.LIME else T.color.STEEL_DK, Parent = pipRow })
		Ui.corner(pip, 1)
	end
	local bonus = if k == "Skip" then earlyCall() else 0
	voteBonus.Visible = bonus > 0
	voteBonus.Text = `+{bonus}`
	if Ui.compact() then
		pipRow.Position = UDim2.fromOffset(8, 30)
	else
		pipRow.Position = UDim2.fromOffset(if bonus > 0 then 64 else 16, 36)
	end
end
refreshVoteFwd = refreshVote
for _, a in { "VoteKind", "VoteYes", "VoteNeed", "VotePlayers", "MatchState", "BossName" } do
	workspace:GetAttributeChangedSignal(a):Connect(refreshVote)
end
player:GetAttributeChangedSignal("Voted"):Connect(refreshVote)
task.spawn(function()
	while true do
		task.wait(1)
		if attr("VoteKind", "") == "Skip" then
			refreshVote()
		end
	end
end)

-- Wave line: "WAVE 3/12 . 9 oni". Timer counts down to TimerEnds (server time); warning colour under 10 s.
function refreshTop()
	local hp, max = attr("BaseHP", 0), attr("BaseMax", 1)
	TweenService:Create(fill, TweenInfo.new(0.2), { Size = UDim2.fromScale(math.clamp(hp / max, 0, 1), 1) }):Play()
	fill.Visible = hp > 0
	hpText.Text = `{hp} / {max}`
	local wave, total = attr("Wave", 0), attr("WaveMax", 12)
	local state = attr("MatchState", "Vote")
	if Ui.compact() then
		waveText.Text = `W {if state == "Vote" then 0 else wave}/{total}`
	elseif state == "Vote" then
		waveText.Text = `WAVE 0/{total}`
	else
		waveText.Text = `WAVE {wave}/{total} . {attr("EnemiesLeft", 0)} oni`
	end
end
for _, a in { "BaseHP", "BaseMax", "MatchState", "Wave", "WaveMax", "EnemiesLeft" } do
	workspace:GetAttributeChangedSignal(a):Connect(refreshTop)
end
refreshTop()
RunService.Heartbeat:Connect(function()
	local ends = attr("TimerEnds", 0)
	local state = attr("MatchState", "")
	if ends <= 0 or state == "Won" or state == "Lost" then
		timerText.Visible = false
		return
	end
	local left = math.max(0, math.ceil(ends - workspace:GetServerTimeNow()))
	timerText.Visible = true
	timerText.Text = clock(left)
	timerText.TextColor3 = if left < 10 then Color3.fromRGB(255, 208, 64) else Ui.WHITE
end)

-- ── Results ────────────────────────────────────────────────────────────────
local W, H = 760, 420
holder = Ui.new("Frame", {
	Name = "Results",
	Size = UDim2.fromOffset(W, H),
	Position = UDim2.fromScale(0.5, 0.47),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = Ui.layer("Panels"),
})
local popScale = Ui.new("UIScale", { Parent = holder })
-- Dim behind the results: the card is modal, so taps never fall through to the hotbar.
local resultsDim = Ui.new("TextButton", { Name = "ResultsDim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, Text = "", AutoButtonColor = false, Visible = false, Parent = Ui.screen("Backdrop") })
holder:GetPropertyChangedSignal("Visible"):Connect(function()
	resultsDim.Visible = holder.Visible
end)

local card = Ui.new("CanvasGroup", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Ui.WHITE,
	Parent = holder,
})
Ui.corner(card, 14)
local border = Ui.stroke(holder, Ui.RED, 4, true)
local holderCorner = Ui.corner(holder, 14)
holderCorner.Parent = holder

local content = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = card })

local function box(x, y, w, h)
	local b = Ui.new("Frame", { Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(x, y), BackgroundColor3 = Color3.fromRGB(8, 8, 10), Parent = content })
	Ui.corner(b, 10)
	Ui.stroke(b, Color3.fromRGB(60, 60, 66), 2, true)
	return b
end

-- Top-left: map, result, playtime.
local info = box(24, 24, 456, 150)
local mapText = Ui.text(info, { Size = UDim2.fromOffset(420, 26), Position = UDim2.fromOffset(16, 12), TextSize = 22, TextColor3 = Color3.fromRGB(150, 255, 70), TextXAlignment = Enum.TextXAlignment.Left })
local resultText = Ui.text(info, { Size = UDim2.fromOffset(420, 18), Position = UDim2.fromOffset(16, 36), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left })
local playText = Ui.text(info, { Size = UDim2.fromOffset(420, 34), Position = UDim2.fromOffset(16, 72), TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left })
local gateText = Ui.text(info, { Size = UDim2.fromOffset(420, 20), Position = UDim2.fromOffset(16, 112), TextSize = 17, TextColor3 = Color3.fromRGB(200, 200, 210), TextXAlignment = Enum.TextXAlignment.Left })

-- Reward tiles.
local reward = box(24, 186, 456, 130)
Ui.text(reward, { Size = UDim2.fromOffset(200, 22), Position = UDim2.fromOffset(16, 10), Text = "REWARD", TextSize = 18, TextColor3 = Color3.fromRGB(200, 200, 210), TextXAlignment = Enum.TextXAlignment.Left })
local function tile(x, label, top, bottom)
	local t = Ui.new("Frame", { Size = UDim2.fromOffset(80, 80), Position = UDim2.fromOffset(x, 40), BackgroundColor3 = Ui.WHITE, Parent = reward })
	Ui.corner(t, 8)
	Ui.gradient(t, top, bottom, 45)
	Ui.stroke(t, Ui.INK, 2, true)
	Ui.text(t, { Size = UDim2.new(1, -8, 0, 16), Position = UDim2.new(0, 5, 1, -18), Text = label, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left })
	local count = Ui.text(t, { Name = "Count", Size = UDim2.new(1, -8, 0, 16), Position = UDim2.fromOffset(5, 3), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3 })
	return t, count
end
local coinTile, coinCount = tile(16, "Coins", Color3.fromRGB(255, 214, 90), Color3.fromRGB(190, 120, 20))
Ui.coin(coinTile, 40, UDim2.fromOffset(20, 12))
local oniTile, oniCount = tile(108, "Oni", Color3.fromRGB(230, 90, 80), Color3.fromRGB(120, 20, 30))
Ui.text(oniTile, { Size = UDim2.fromOffset(80, 50), Text = "鬼", Font = Enum.Font.GothamBlack, TextSize = 38 })

-- Buttons.
local replayBtn = Ui.button(content, "REPLAY", Color3.fromRGB(150, 245, 40), Color3.fromRGB(60, 190, 20), { Size = UDim2.fromOffset(200, 52), Position = UDim2.fromOffset(36, 340), TextSize = 28 })
local exitBtn = Ui.button(content, "EXIT", Color3.fromRGB(230, 40, 70), Color3.fromRGB(220, 40, 150), { Size = UDim2.fromOffset(200, 52), Position = UDim2.fromOffset(268, 340), TextSize = 28 })

-- Right: one row per unit with its share of the damage.
local unitsBox = box(500, 24, 236, 372)
local unitList = Ui.new("ScrollingFrame", {
	Size = UDim2.new(1, -16, 1, -16),
	Position = UDim2.fromOffset(8, 8),
	BackgroundTransparency = 1,
	ScrollBarThickness = 4,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = unitsBox,
})
Ui.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = unitList })

local function unitRow(model: Model, maxDamage: number, order: number)
	local unit = Placement.unit(model:GetAttribute("UnitId"))
	local dmg = model:GetAttribute("Damage") or 0
	local r = Ui.new("Frame", { Size = UDim2.new(1, -6, 0, 58), BackgroundTransparency = 1, LayoutOrder = order, Parent = unitList })
	Ui.portrait(r, unit.id, { Size = UDim2.fromOffset(52, 58) })
	Ui.text(r, { Size = UDim2.new(1, -60, 0, 16), Position = UDim2.fromOffset(58, 2), Text = unit.name, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left })
	Ui.text(r, { Size = UDim2.new(1, -60, 0, 14), Position = UDim2.fromOffset(58, 18), Text = `Lv. {model:GetAttribute("Level") or 1}`, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left })
	Ui.text(r, { Size = UDim2.new(1, -60, 0, 14), Position = UDim2.fromOffset(58, 32), Text = `+{dmg} damage`, TextSize = 13, TextColor3 = Color3.fromRGB(255, 220, 60), TextXAlignment = Enum.TextXAlignment.Left })
	local track = Ui.new("Frame", { Size = UDim2.new(1, -62, 0, 8), Position = UDim2.fromOffset(58, 48), BackgroundColor3 = Color3.fromRGB(50, 50, 56), Parent = r })
	Ui.corner(track, 4)
	local f = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(255, 214, 40), Parent = track })
	Ui.corner(f, 4)
	return f, if maxDamage > 0 then dmg / maxDamage else 0
end

-- Regular 760 x 420 du; compact 700 x 330 du with the same three boxes packed tighter and
-- the buttons 150 x 56 at the bottom left (m3-spec 2.10).
local closeX: TextButton -- built below
local function layoutResults()
	if Ui.compact() then
		-- 316 du tall leaves room for the pop overshoot on a 297 px tall phone; the buttons sit
		-- bottom centre, between the thumb reserves.
		holder.Size, holder.Position = UDim2.fromOffset(700, 316), UDim2.fromScale(0.5, 0.5)
		coinTile.Size, coinTile.Position = UDim2.fromOffset(72, 72), UDim2.fromOffset(16, 32)
		oniTile.Size, oniTile.Position = UDim2.fromOffset(72, 72), UDim2.fromOffset(100, 32)
		closeX.Position = UDim2.new(1, -28, 0, 28)
		info.Size, info.Position = UDim2.fromOffset(420, 108), UDim2.fromOffset(16, 12)
		playText.Position, playText.TextSize = UDim2.fromOffset(16, 54), 24
		gateText.Position, gateText.TextSize = UDim2.fromOffset(16, 82), 15
		reward.Size, reward.Position = UDim2.fromOffset(420, 112), UDim2.fromOffset(16, 126)
		replayBtn.Size, replayBtn.Position, replayBtn.TextSize = UDim2.fromOffset(150, 56), UDim2.fromOffset(192, 250), 24
		exitBtn.Size, exitBtn.Position, exitBtn.TextSize = UDim2.fromOffset(150, 56), UDim2.fromOffset(358, 250), 24
		unitsBox.Size, unitsBox.Position = UDim2.fromOffset(240, 200), UDim2.fromOffset(448, 12) -- clear of the jump reserve
	else
		holder.Size, holder.Position = UDim2.fromOffset(W, H), UDim2.fromScale(0.5, 0.47)
		coinTile.Size, coinTile.Position = UDim2.fromOffset(80, 80), UDim2.fromOffset(16, 40)
		oniTile.Size, oniTile.Position = UDim2.fromOffset(80, 80), UDim2.fromOffset(108, 40)
		closeX.Position = UDim2.new(1, -8, 0, 8)
		info.Size, info.Position = UDim2.fromOffset(456, 150), UDim2.fromOffset(24, 24)
		playText.Position, playText.TextSize = UDim2.fromOffset(16, 72), 28
		gateText.Position, gateText.TextSize = UDim2.fromOffset(16, 112), 17
		reward.Size, reward.Position = UDim2.fromOffset(456, 130), UDim2.fromOffset(24, 186)
		replayBtn.Size, replayBtn.Position, replayBtn.TextSize = UDim2.fromOffset(200, 52), UDim2.fromOffset(36, 340), 28
		exitBtn.Size, exitBtn.Position, exitBtn.TextSize = UDim2.fromOffset(200, 52), UDim2.fromOffset(268, 340), 28
		unitsBox.Size, unitsBox.Position = UDim2.fromOffset(236, 372), UDim2.fromOffset(500, 24)
	end
end
closeX = Ui.button(holder, "X", Ui.RED, Color3.fromRGB(170, 20, 40), {
	Size = UDim2.fromOffset(56, 56),
	Position = UDim2.new(1, -8, 0, 8),
	AnchorPoint = Vector2.new(0.5, 0.5),
	TextSize = 24,
	ZIndex = 5,
	Visible = false,
})
closeX:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
Ui.onLayout(layoutResults)
layoutResults()

-- Two diagonal stripes for the wipe.
local stripes = {}
for i = 1, 2 do
	stripes[i] = Ui.new("Frame", {
		Size = UDim2.new(0, 190, 1.6, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = 18,
		BackgroundColor3 = Ui.RED,
		Visible = false,
		ZIndex = 4,
		Parent = card,
	})
end

local showing = false
local runToken = 0

local function fill_(state: string)
	local won = state == "Won"
	mapText.Text = attr("MapName", "Crow Pine Pass")
	resultText.Text = if won then "VICTORY" else "DEFEAT"
	resultText.TextColor3 = if won then Color3.fromRGB(150, 255, 70) else Color3.fromRGB(255, 70, 80)
	playText.Text = `Playtime: {clock(attr("Playtime", 0))}`
	gateText.Text = `Wave {attr("Wave", 0)}/{attr("WaveMax", 12)} . Shrine {attr("BaseHP", 0)}/{attr("BaseMax", 0)} . Gate coins paid {player:GetAttribute("GatePaid") or 0}`
	coinCount.Text = `{player:GetAttribute("Earned") or 0}x`
	oniCount.Text = `{attr("Kills", 0)}x`

	for _, c in unitList:GetChildren() do
		if c:IsA("GuiObject") then -- unit rows and the empty line from an earlier match
			c:Destroy()
		end
	end
	local towers = workspace:FindFirstChild("Match") and workspace.Match:FindFirstChild("Towers")
	local models = {}
	local maxDamage = 0
	for _, m in (if towers then towers:GetChildren() else {}) do
		if m:GetAttribute("Owner") == player.UserId and not m:GetAttribute("Sold") then
			table.insert(models, m)
			maxDamage = math.max(maxDamage, m:GetAttribute("Damage") or 0)
		end
	end
	table.sort(models, function(a, b)
		return (a:GetAttribute("Damage") or 0) > (b:GetAttribute("Damage") or 0)
	end)
	local bars = {}
	for i, m in models do
		local f, frac = unitRow(m, maxDamage, i)
		table.insert(bars, { f, frac })
	end
	if #models == 0 then
		Ui.text(unitList, { Name = "Empty", Size = UDim2.new(1, 0, 0, 40), Text = "No units deployed", TextSize = 16, TextColor3 = Color3.fromRGB(160, 160, 170) })
	end
	return bars
end

local function hide(instant: boolean?)
	runToken += 1
	showing = false
	closeX.Visible = false
	if instant then
		holder.Visible = false
		return
	end
	local token = runToken
	if Ui.reducedMotion() then
		-- Reduce motion (m3 review M3): a plain fade, no tilt, drop or stripes.
		TweenService:Create(card, TweenInfo.new(0.2), { GroupTransparency = 1 }):Play()
		TweenService:Create(border, TweenInfo.new(0.2), { Transparency = 1 }):Play()
		task.delay(0.2, function()
			if token == runToken then
				holder.Visible = false
			end
		end)
		return
	end
	local color = border.Color
	for i, s in stripes do
		s.BackgroundColor3 = color
		s.Visible = true
		s.Position = UDim2.new(-0.3 - (i - 1) * 0.28, 0, 0.5, 0)
		TweenService:Create(s, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0.5 + (i - 1) * 0.2, 0, 0.5, 0) }):Play()
	end
	TweenService:Create(holder, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Rotation = -4, Position = UDim2.fromScale(0.5, 0.62) }):Play()
	TweenService:Create(popScale, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.85 }):Play()
	TweenService:Create(card, TweenInfo.new(0.4), { GroupTransparency = 1 }):Play()
	TweenService:Create(border, TweenInfo.new(0.4), { Transparency = 1 }):Play()
	task.delay(0.4, function()
		if token == runToken then
			holder.Visible = false
		end
	end)
end

local function show(state: string)
	runToken += 1
	local token = runToken
	showing = true
	local won = state == "Won"
	local accent = if won then Color3.fromRGB(150, 245, 40) else Ui.RED
	local bars = fill_(state)

	Ui.audio.play("results")
	if Ui.reducedMotion() then
		-- Reduce motion (m3 review M3): the finished card fades in, no tilt, pop or stripe wipe.
		holder.Visible = true
		holder.Rotation = 0
		holder.Position = if Ui.compact() then UDim2.fromScale(0.5, 0.5) else UDim2.fromScale(0.5, 0.47)
		popScale.Scale = 1
		card.BackgroundColor3 = Color3.fromRGB(14, 14, 16)
		card.GroupTransparency = 1
		border.Color = accent
		border.Transparency = 1
		content.Visible = true
		closeX.Visible = true
		for _, s in stripes do
			s.Visible = false
		end
		for _, b in bars do
			b[1].Size = UDim2.fromScale(b[2], 1)
		end
		TweenService:Create(card, TweenInfo.new(0.2), { GroupTransparency = 0 }):Play()
		TweenService:Create(border, TweenInfo.new(0.2), { Transparency = 0 }):Play()
		return
	end
	-- 1. Pop in: translucent white card, tilted, scale 0.94 to 1 in 170 ms. Whoosh at 0 and at the wipe.
	holder.Visible = true
	holder.Rotation = -3
	holder.Position = if Ui.compact() then UDim2.fromScale(0.5, 0.5) else UDim2.fromScale(0.5, 0.47)
	popScale.Scale = 0.94
	card.GroupTransparency = 0.35
	card.BackgroundColor3 = Ui.WHITE
	border.Color = accent
	border.Transparency = 1
	content.Visible = false
	closeX.Visible = false
	for _, s in stripes do
		s.Visible = false
	end
	TweenService:Create(popScale, TweenInfo.new(0.17, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(holder, TweenInfo.new(0.17, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Rotation = 0 }):Play()

	task.delay(0.17, function()
		if token ~= runToken then
			return
		end
		-- 2. Turns black and holds empty for a beat.
		card.BackgroundColor3 = Color3.fromRGB(14, 14, 16)
		card.GroupTransparency = 0
		border.Transparency = 0
		task.wait(0.6)
		if token ~= runToken then
			return
		end
		-- 3. Two diagonal stripes wipe across and reveal the content.
		for i, s in stripes do
			s.BackgroundColor3 = accent
			s.Visible = true
			s.Position = UDim2.new(-0.3 - (i - 1) * 0.28, 0, 0.5, 0)
			TweenService:Create(s, TweenInfo.new(0.29, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Position = UDim2.new(1.3 + (1 - (i - 1)) * 0.28, 0, 0.5, 0) }):Play()
		end
		task.wait(0.13)
		content.Visible = true
		task.wait(0.16)
		for _, s in stripes do
			s.Visible = false
		end
		closeX.Visible = true
		for _, b in bars do
			TweenService:Create(b[1], TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = UDim2.fromScale(b[2], 1) }):Play()
		end
	end)
end

replayBtn.Activated:Connect(function()
	remotes.Vote:FireServer("Replay")
end)
exitBtn.Activated:Connect(function()
	hide()
end)
closeX.Activated:Connect(function()
	hide()
end)

local function onState()
	local state = attr("MatchState", "Vote")
	local ended = state == "Won" or state == "Lost"
	replayPill.Visible = false
	if ended and not showing and not holder.Visible then
		show(state)
	elseif not ended and holder.Visible then
		hide(true)
	end
	if not ended then
		replayPill.Visible = false
	end
end
workspace:GetAttributeChangedSignal("MatchState"):Connect(onState)
holder:GetPropertyChangedSignal("Visible"):Connect(function()
	local state = attr("MatchState", "")
	replayPill.Visible = false
	refreshVote()
end)
onState()
refreshVote() -- a player who joins during a vote sees the card at once
