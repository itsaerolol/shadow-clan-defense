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
local Progress = require(ReplicatedStorage.Shared.Progress)
local Difficulties = require(ReplicatedStorage.Shared.Difficulties)
local Omens = require(ReplicatedStorage.Shared.Omens)
local Forge = require(ReplicatedStorage.Shared.Forge)
local Islands = require(ReplicatedStorage.Shared.Islands)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Items = require(script.Parent.Parent.Parent:WaitForChild("UI"):WaitForChild("kit"):WaitForChild("Items"))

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

-- What the gate panel must not cover: the top row, the vote card and the bank list.
local avoidGate = require(script.Parent.Parent.Parent:WaitForChild("UI"):WaitForChild("panels"):WaitForChild("GatePanel")).avoid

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
	Parent = Ui.layer("Hud", "Match"),
})
avoidGate(top)
local bar = Ui.new("Frame", { Name = "ShrineBar", Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Ui.INK, Parent = top })
Ui.corner(bar, 8)
Ui.stroke(bar, Ui.INK, 2.5, true)
-- Under the fill: what was just lost, waiting 0.35 s and then shrinking (ui-system 2, Base gate).
local ghost = Ui.new("Frame", { Name = "Ghost", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.T.color.PAPER, BackgroundTransparency = 0.3, Visible = false, ZIndex = 1, Parent = bar })
Ui.corner(ghost, 8)
local fill = Ui.new("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.WHITE, ZIndex = 2, Parent = bar })
Ui.corner(fill, 8)
local fillColors = Ui.gradient(fill, Color3.fromRGB(120, 240, 60), Color3.fromRGB(40, 170, 30))
for _, at in { 0.25, 0.5, 0.75 } do
	Ui.new("Frame", { Name = "Tick", Size = UDim2.new(0, 2, 1, 0), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(at, 0), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 3, Parent = bar })
end
local hpText = Ui.text(bar, { Size = UDim2.fromScale(1, 1), TextSize = 17, ZIndex = 4 })
local gateSeal = Ui.new("Frame", { Name = "GateSeal", Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(-14, -7), BackgroundColor3 = Ui.T.color.STEEL, ZIndex = 5, Parent = bar })
Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = gateSeal })
Ui.stroke(gateSeal, Ui.INK, 2.5, true)
local gateMark = Ui.mark(gateSeal, "Gate", 24, Ui.WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, Ui.T.color.STEEL)

-- Fill colour by state, and the damage ghost. Reduce motion: the fill jumps and the ghost fades.
local showShrine
do
	local HEALTH = {
		{ Color3.fromRGB(120, 240, 60), Color3.fromRGB(40, 170, 30) }, -- over half
		{ Color3.fromRGB(255, 208, 64), Color3.fromRGB(214, 130, 16) }, -- hurt, 25 to 50%
		{ Color3.fromRGB(255, 92, 92), Color3.fromRGB(196, 16, 30) }, -- critical, under 25%
	}
	local shown: number? = nil
	local token = 0
	function showShrine(hp: number, max: number)
		local frac = math.clamp(hp / math.max(1, max), 0, 1)
		if frac == shown then
			return
		end
		local before = shown
		shown = frac
		local colors = HEALTH[if frac > 0.5 then 1 elseif frac >= 0.25 then 2 else 3]
		fillColors.Color = ColorSequence.new(colors[1], colors[2])
		fill.Visible = hp > 0
		token += 1
		local mine = token
		local size = UDim2.fromScale(frac, 1)
		local reduced = Ui.reducedMotion()
		if reduced then
			fill.Size = size
		else
			TweenService:Create(fill, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = size }):Play()
		end
		if not before or frac >= before then
			ghost.Visible, ghost.Size = false, size
			return
		end
		if not ghost.Visible then
			ghost.Size = UDim2.fromScale(before, 1)
		end
		ghost.BackgroundTransparency, ghost.Visible = 0.3, true
		task.delay(0.35, function()
			if mine ~= token then
				return
			end
			local out = if reduced
				then TweenService:Create(ghost, TweenInfo.new(0.15, Enum.EasingStyle.Linear), { BackgroundTransparency = 1 })
				else TweenService:Create(ghost, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = size })
			out.Completed:Connect(function(state)
				if state == Enum.PlaybackState.Completed and mine == token then
					ghost.Visible, ghost.Size = false, size
				end
			end)
			out:Play()
		end)
	end
end
local waveText = Ui.text(top, { Name = "Wave", Size = UDim2.fromOffset(240, 24), Position = UDim2.fromOffset(16, 28), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left })
local timerText = Ui.text(top, { Name = "Timer", Size = UDim2.fromOffset(120, 24), Position = UDim2.new(1, -136, 0, 28), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right })
-- Omen seals beside the wave counter (m6-spec 7.3): 28 du seals in 56 du tap areas (44.8 px at
-- the smallest compact scale); a tap shows the rule as a toast. Read from the `Omens` attribute.
local omenRow = Ui.new("Frame", { Name = "Omens", Size = UDim2.fromOffset(112, 56), BackgroundTransparency = 1, Parent = top })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder, Parent = omenRow })
-- Boost chips after the omens (m7-spec 10.6): "drum:29,wind:3" is id and minutes left.
local Boosts = require(ReplicatedStorage.Shared.Boosts)
local CHIP = { drum = Color3.fromRGB(150, 40, 40), wind = Color3.fromRGB(30, 110, 110), bell = Color3.fromRGB(150, 110, 20) }
local function boostChips(): number
	local n = 0
	for _, part in string.split(attr("Boosts", ""), ",") do
		local id, minutes = string.match(part, "^(%a+):(%d+)$")
		local boost = id and Boosts.byId[id]
		if boost then
			n += 1
			local hit = Ui.new("TextButton", { Name = boost.id, Text = "", Size = UDim2.fromOffset(56, 56), BackgroundTransparency = 1, AutoButtonColor = false, LayoutOrder = 10 + n, Parent = omenRow })
			local seal = Ui.new("Frame", { Name = "Seal", Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = CHIP[boost.id], Parent = hit })
			Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = seal })
			Ui.stroke(seal, Ui.GOLD, 2, true)
			Ui.text(seal, { Text = `{minutes}m`, TextSize = 14, Size = UDim2.fromScale(1, 1) })
			hit.Activated:Connect(function()
				Ui.toast(`{boost.name}: {minutes} min left`, "info")
			end)
		end
	end
	return n
end
local function refreshOmens()
	for _, c in omenRow:GetChildren() do
		if c:IsA("GuiButton") then
			c:Destroy()
		end
	end
	local list = string.split(attr("Omens", ""), ",")
	local omens = 0
	for i, id in list do
		local o = Omens.get(id)
		if o then
			omens += 1
			local hit = Ui.new("TextButton", { Name = o.name, Text = "", Size = UDim2.fromOffset(56, 56), BackgroundTransparency = 1, AutoButtonColor = false, LayoutOrder = i, Parent = omenRow })
			local seal = Ui.new("Frame", { Name = "Seal", Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(120, 24, 36), Parent = hit })
			Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = seal })
			Ui.stroke(seal, Ui.INK, 2, true)
			Ui.mark(seal, o.name, 18, Ui.WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, Color3.fromRGB(120, 24, 36))
			hit.Activated:Connect(function()
				Ui.toast(`{o.name}: {o.line}`, "info")
			end)
		end
	end
	omenRow.Size = UDim2.fromOffset(56 * math.max(2, omens + boostChips()), 56)
end
workspace:GetAttributeChangedSignal("Boosts"):Connect(refreshOmens)
workspace:GetAttributeChangedSignal("Omens"):Connect(refreshOmens)
refreshOmens()
local refreshTop -- forward: rewrites the wave text for the current set
-- The next wave's element marks, during the break (QL-1). Beside the wave counter; on compact
-- under the gate bar, since the omens hang below the counter there. The pill grows with its
-- marks and wraps them onto more lines at its widest, so it holds any number.
local nextRow = Ui.new("Frame", { Name = "NextWave", Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.35, Visible = false, ZIndex = 6, Parent = top })
Ui.corner(nextRow, 12)
local nextMax = Ui.new("UISizeConstraint", { Parent = nextRow })
Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 2), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = nextRow })
Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), Parent = nextRow })
Ui.text(nextRow, { Name = "Label", Text = Strings["hud.next"], Font = Ui.DISPLAY, TextSize = 14, TextColor3 = Ui.GOLD, Size = UDim2.fromOffset(40, 20), LayoutOrder = 0 })
local function refreshNext()
	for _, c in nextRow:GetChildren() do
		if c.Name == "ElementDisc" then
			c:Destroy()
		end
	end
	local list = attr("NextElements", "")
	nextRow.Visible = list ~= ""
	if list ~= "" then
		for i, element in string.split(list, ",") do
			Ui.elementDisc(nextRow, element, 20, { LayoutOrder = i, ZIndex = 6 })
		end
	end
end
workspace:GetAttributeChangedSignal("NextElements"):Connect(refreshNext)
refreshNext()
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
		top.Parent = if stripDu >= 430 then Ui.layer("Topbar", "Match") else Ui.layer("Hud", "Match")
		top.Size = UDim2.fromOffset(418, 22)
		top.AnchorPoint = if stripDu >= 430 then Vector2.new(0.5, 0.5) else Vector2.new(0.5, 0)
		top.Position = if stripDu >= 430 then UDim2.fromScale(0.5, 0.5) else UDim2.new(0.5, 0, 0, 4)
		bar.Size = UDim2.fromOffset(280, 22)
		bar.Position = UDim2.fromOffset(69, 0)
		hpText.TextSize = 14
		gateSeal.Size, gateSeal.Position = UDim2.fromOffset(30, 30), UDim2.fromOffset(-4, -4)
		gateMark.Size = UDim2.fromOffset(18, 18)
		waveText.Size, waveText.Position, waveText.TextSize = UDim2.fromOffset(66, 22), UDim2.fromOffset(0, 0), 14
		waveText.TextXAlignment = Enum.TextXAlignment.Center
		timerText.Size, timerText.Position, timerText.TextSize = UDim2.fromOffset(60, 22), UDim2.new(1, -60, 0, 0), 14
		timerText.TextXAlignment = Enum.TextXAlignment.Center
		-- Under the wave pill, tap areas hanging below the strip.
		omenRow.AnchorPoint, omenRow.Position = Vector2.new(0, 0), UDim2.fromOffset(-17, 12)
		nextRow.AnchorPoint, nextRow.Position = Vector2.new(0.5, 0), UDim2.fromOffset(209, 26)
		nextMax.MaxSize = Vector2.new(228, math.huge) * Ui.scale() -- clear of the omens on the left
	else
		top.Parent = Ui.layer("Hud", "Match")
		top.Size, top.AnchorPoint, top.Position = UDim2.fromOffset(480, 60), Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 6)
		bar.Size, bar.Position = UDim2.new(1, 0, 0, 26), UDim2.new()
		hpText.TextSize = 17
		gateSeal.Size, gateSeal.Position = UDim2.fromOffset(40, 40), UDim2.fromOffset(-14, -7)
		gateMark.Size = UDim2.fromOffset(24, 24)
		waveText.Size, waveText.Position, waveText.TextSize = UDim2.fromOffset(240, 24), UDim2.fromOffset(16, 28), 20
		waveText.TextXAlignment = Enum.TextXAlignment.Left
		timerText.Size, timerText.Position, timerText.TextSize = UDim2.fromOffset(120, 24), UDim2.new(1, -136, 0, 28), 20
		timerText.TextXAlignment = Enum.TextXAlignment.Right
		-- Left of the shrine bar and its seal, level with them.
		omenRow.AnchorPoint, omenRow.Position = Vector2.new(1, 0), UDim2.fromOffset(-18, -15)
		nextRow.AnchorPoint, nextRow.Position = Vector2.new(0, 0), UDim2.fromOffset(224, 28)
		nextMax.MaxSize = Vector2.new(184, math.huge) * Ui.scale() -- short of the timer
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

local replayPill = Ui.button(Ui.screen("Hud", "Match"), "REPLAY", Ui.LIME, Color3.fromRGB(60, 160, 20), {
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
	Parent = Ui.layer("Hud", "Match"),
})
Ui.new("UIListLayout", { Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder, Parent = bankList })
avoidGate(bankList)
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
	Parent = Ui.layer("Hud", "Match"),
})
Ui.corner(voteCard, 14)
avoidGate(voteCard)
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
Ui.shine(voteBtn)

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
	if k == "Start" and attr("Gathering", false) then
		return -- the team is still arriving (review M1); the server refuses it too
	end
	if k ~= "" and not player:GetAttribute("Voted") then
		remotes.Vote:FireServer(k)
	end
end)

local function earlyCall(): number
	if attr("MatchState", "") ~= "Wave" or attr("EnemiesLeft", 0) <= 0 then
		return 0
	end
	-- Same sum the server pays each player: capped, then this team size's bonus share.
	-- TimerEnds is real time; at 2x Speed the server still pays by match seconds.
	local left = (attr("TimerEnds", 0) - workspace:GetServerTimeNow()) * attr("MatchSpeed", 1)
	return EarlyCall.each(left, attr("TeamSize", 1))
end

-- The vote pill rises in, and drops 8 du as it fades when the vote is over.
local voteShown = false
local voteDrop: Tween? = nil
local function showVote(on: boolean)
	if on == voteShown then
		return
	end
	voteShown = on
	if voteDrop then
		voteDrop:Cancel()
		voteDrop = nil
	end
	local seconds = Config.UI_MOTION.exit * 0.75 -- 120 ms (ui-v2 section 5)
	if on then
		layoutVote()
		Ui.motion.open(voteCard, "rise")
		return
	end
	Ui.motion.close(voteCard, layoutVote, seconds)
	if not Ui.reducedMotion() then
		local drop = TweenService:Create(voteCard, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = voteCard.Position + UDim2.fromOffset(0, 8) })
		voteDrop = drop
		drop:Play()
	end
end

local function refreshVote()
	local k = attr("VoteKind", "")
	local text = VOTE_TEXT[k]
	local show = text ~= nil and not (k == "Replay" and holder and holder.Visible)
	showVote(show and not (Ui.compact() and Ui.state.placing))
	Ui.setToastOffset(if show or attr("BossName", "") ~= "" then 134 else 74)
	if not text then
		return
	end
	voteTitle.Text = if Ui.compact() and text.short then text.short else text.title
	local voted = player:GetAttribute("Voted") == true
	local gathering = k == "Start" and attr("Gathering", false) == true
	voteBtn.Text = if voted or gathering then "WAITING" else text.button
	local fillKind = if voted or gathering then T.button.ink else T.button.go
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
for _, a in { "VoteKind", "VoteYes", "VoteNeed", "VotePlayers", "MatchState", "BossName", "Gathering" } do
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
	showShrine(hp, max)
	hpText.Text = `{hp} / {max}`
	local wave, total = attr("Wave", 0), attr("WaveMax", 12)
	local state = attr("MatchState", "Vote")
	local of = if total > 0 then `/{total}` else "" -- an Endless run has no last wave
	if Ui.compact() then
		waveText.Text = `W {if state == "Vote" then 0 else wave}{of}`
	elseif state == "Vote" then
		waveText.Text = `WAVE 0{of}`
	else
		waveText.Text = `WAVE {wave}{of} . {attr("EnemiesLeft", 0)} oni`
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
-- M4 layout (ui-system 4.4, m4-spec 10): verdict stamp, then three boxes (Mission, Spoils,
-- Best ninjas), RETURN and AGAIN bottom right. Spoils and the unit XP bars come from the
-- server's MatchResult (m4-spec 7.5); the grant has already happened when it arrives.
local T = Ui.T.color
local W, H = 760, 420
holder = Ui.new("Frame", {
	Name = "Results",
	Size = UDim2.fromOffset(W, H),
	Position = UDim2.fromScale(0.5, 0.47),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = Ui.layer("Panels", "Match"),
})
local popScale = Ui.new("UIScale", { Parent = holder })
-- Dim behind the results: the card is modal, so taps never fall through to the hotbar.
local resultsDim = Ui.new("TextButton", { Name = "ResultsDim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, Text = "", AutoButtonColor = false, Visible = false, Parent = Ui.screen("Backdrop", "Match") })
holder:GetPropertyChangedSignal("Visible"):Connect(function()
	resultsDim.Visible = holder.Visible
	Ui.modal("Results", "Match", holder.Visible)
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
Ui.panelArt(content, "panel_reward")

local function box(title: string)
	local b = Ui.new("Frame", { Name = title, BackgroundColor3 = T.PANEL_LO, Parent = content })
	Ui.corner(b, 10)
	Ui.stroke(b, Color3.fromRGB(60, 60, 66), 2, true)
	Ui.text(b, { Name = "Title", Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(12, 8), Text = string.upper(title), TextSize = 14, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })
	return b
end

-- Verdict stamp: a seal tilted -6, revealed after the wipe.
-- M7: your crest and title, top left (m7-spec 10.3).
local Cosmetics = require(ReplicatedStorage.Shared.Cosmetics)
local mine = Ui.new("Frame", { Name = "MyLook", Size = UDim2.fromOffset(250, 40), Position = UDim2.fromOffset(14, 12), BackgroundTransparency = 1, Visible = false, Parent = content })
local mineSeal = Ui.new("Frame", { Name = "Crest", Size = UDim2.fromOffset(36, 36), BackgroundColor3 = Ui.INK, Parent = mine })
Ui.corner(mineSeal, 18)
local mineRing = Ui.stroke(mineSeal, Ui.LINE, 2, true)
local mineTitle = Ui.fitName(Ui.text(mine, { Name = "Title", Text = "", TextSize = 16, TextColor3 = T.GOLD, Position = UDim2.fromOffset(44, 8), Size = UDim2.fromOffset(200, 20), TextXAlignment = Enum.TextXAlignment.Left }))
local minePatron = Ui.hanko(mine, 18, "Star") -- Clan Patron (m7-spec 10.3)
minePatron.Name, minePatron.Position = "Patron", UDim2.fromOffset(24, 22)
local function refreshMine()
	for _, c in mineSeal:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local crest = Cosmetics.byId[player:GetAttribute("LookCrest") or ""]
	local title = Cosmetics.byId[player:GetAttribute("LookTitle") or ""]
	local patron = player:GetAttribute("Patron") == true
	local oaths = player:GetAttribute("Oaths") or 0
	minePatron.Visible = patron
	mine.Visible = crest ~= nil or title ~= nil or patron or oaths > 0
	mineSeal.Visible = crest ~= nil or oaths > 0
	mineTitle.Position = UDim2.fromOffset(44 + Ui.oathRings(mineSeal, oaths), 8) -- after the Frame sweep above
	mineTitle.Text = if title then title.name else ""
	if crest and crest.shape then
		mineRing.Color = crest.color
		Ui.mark(mineSeal, "Crest_" .. crest.shape, 26, crest.color, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	end
end
player:GetAttributeChangedSignal("LookCrest"):Connect(refreshMine)
player:GetAttributeChangedSignal("LookTitle"):Connect(refreshMine)
player:GetAttributeChangedSignal("Patron"):Connect(refreshMine)
player:GetAttributeChangedSignal("Oaths"):Connect(refreshMine)
refreshMine()

local stamp = Ui.new("Frame", { Name = "Stamp", Size = UDim2.fromOffset(220, 64), Position = UDim2.new(0.5, 0, 0, 40), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = -6, BackgroundColor3 = T.SEAL, Parent = content })
Ui.corner(stamp, 10)
Ui.stroke(stamp, T.PAPER, 3, true)
local stampScale = Ui.new("UIScale", { Parent = stamp })
local stampText = Ui.text(stamp, { Size = UDim2.fromScale(1, 1), Text = "VICTORY", Font = Ui.DISPLAY, TextSize = 36, TextColor3 = T.PAPER })

-- Mission: map, difficulty, time, gate, waves.
local mission = box("Mission")
local mapText = Ui.fitName(Ui.text(mission, { Size = UDim2.new(1, -24, 0, 26), Position = UDim2.fromOffset(12, 32), TextSize = 22, TextColor3 = Color3.fromRGB(150, 255, 70), TextXAlignment = Enum.TextXAlignment.Left }), 13)
local diffText = Ui.text(mission, { Size = UDim2.new(1, -24, 0, 20), Position = UDim2.fromOffset(12, 58), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left })
local playText = Ui.text(mission, { Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(12, 92), TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left })
local gateText = Ui.text(mission, { Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(12, 114), TextSize = 16, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })
local waveText = Ui.text(mission, { Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(12, 136), TextSize = 16, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })
local gatePaidText = Ui.text(mission, { Name = "GatePaid", Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(12, 158), TextSize = 16, TextColor3 = T.MUTE, TextXAlignment = Enum.TextXAlignment.Left })

-- Spoils: koban and clan XP tiles that count up, bonus lines, a thin clan bar.
local spoils = box("Spoils")
local function tile(x: number, label: string, top: Color3, bottom: Color3)
	-- The slot carries the phone size, so the tile's own scale stays free for its stamp.
	local slot = Ui.new("Frame", { Name = label .. "Slot", Size = UDim2.fromOffset(72, 72), Position = UDim2.fromOffset(x, 34), BackgroundTransparency = 1, Parent = spoils })
	Ui.new("UIScale", { Name = "Fit", Parent = slot }) -- smaller on a phone, so three bonus lines fit
	local t = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.WHITE, Parent = slot })
	Ui.corner(t, 8)
	Ui.gradient(t, top, bottom, 45)
	Ui.stroke(t, Ui.INK, 2, true)
	Ui.text(t, { Size = UDim2.new(1, -8, 0, 14), Position = UDim2.new(0, 5, 1, -16), Text = label, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left })
	local count = Ui.text(spoils, { Name = label .. "Count", Size = UDim2.fromOffset(96, 26), Position = UDim2.fromOffset(x - 12, 108), Text = "+0", Font = Ui.DISPLAY, TextSize = 24, TextColor3 = T.GOLD })
	return t, count
end
local kobanTile, kobanCount = tile(24, "Koban", Color3.fromRGB(255, 214, 90), Color3.fromRGB(190, 120, 20))
Ui.koban(kobanTile, 34, UDim2.fromOffset(19, 8))
local xpTile, xpCount = tile(124, "Clan XP", Color3.fromRGB(120, 200, 255), Color3.fromRGB(30, 80, 190))
local xpWord = Ui.text(xpTile, { Size = UDim2.new(1, 0, 0, 44), Text = "XP", Font = Ui.DISPLAY, TextSize = 30 })
local scrollArt = Ui.art(xpTile, "xp_scroll", { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(14, 6) })
if scrollArt then
	Ui.swap(scrollArt, function(loaded)
		xpWord.Visible = not loaded
	end)
end
xpCount.TextColor3 = Color3.fromRGB(140, 210, 255)
local bonusText = Ui.fitName(Ui.text(spoils, { Name = "Bonus", Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(12, 138), Text = "", TextSize = 14, TextColor3 = T.GOLD, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextXAlignment = Enum.TextXAlignment.Left }), 9)
local clanLine = Ui.text(spoils, { Name = "ClanLine", Size = UDim2.new(1, -24, 0, 16), Position = UDim2.new(0, 12, 1, -40), Text = "", TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left })
local clanTrack = Ui.new("Frame", { Name = "ClanBar", Size = UDim2.new(1, -24, 0, 8), Position = UDim2.new(0, 12, 1, -20), BackgroundColor3 = Color3.fromRGB(50, 50, 56), Parent = spoils })
Ui.corner(clanTrack, 4)
local clanFill = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(110, 190, 255), Parent = clanTrack })
Ui.corner(clanFill, 4)

-- M7 (m7-spec 10.6, 12): the share on top, on each boosted tile.
local function bonusTag(t: GuiObject, at: UDim2?): (number) -> ()
	local tag = Ui.new("Frame", { Name = "BonusTag", Size = UDim2.fromOffset(46, 18), AnchorPoint = Vector2.new(1, 0), Position = at or UDim2.new(1, 8, 0, -7), BackgroundColor3 = Ui.INK, ZIndex = 4, Visible = false, Parent = t })
	Ui.corner(tag, 6)
	Ui.stroke(tag, T.GOLD, 1.5, true)
	local word = Ui.text(tag, { Name = "Share", Size = UDim2.fromScale(1, 1), Font = Ui.DISPLAY, TextSize = 13, TextColor3 = T.GOLD, ZIndex = 4, Text = "" })
	return function(share: number)
		tag.Visible = share > 0.001
		word.Text = `+{math.floor(share * 100 + 0.5)}%`
	end
end
local kobanTag, xpTag = bonusTag(kobanTile), bonusTag(xpTile)

-- Best ninjas: one row per saved unit that earned XP.
local ninjas = box("Best ninjas")
local unitList = Ui.new("ScrollingFrame", {
	Name = "List",
	Size = UDim2.new(1, -16, 1, -38),
	Position = UDim2.fromOffset(8, 32),
	BackgroundTransparency = 1,
	ScrollBarThickness = 4,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = ninjas,
})
Ui.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = unitList })

-- M6 materials (m6-spec 9.2): small tiles under Spoils, counting up, one per material paid. More
-- than the row holds scroll. The room above the tiles is for their bonus tags.
local matRow = Ui.strip(content, 6, nil, { Name = "Materials", Visible = false })
local matList = matRow:FindFirstChildOfClass("UIListLayout") :: UIListLayout
matList.VerticalAlignment = Enum.VerticalAlignment.Bottom
local function placeMaterials(x: number, y: number, w: number)
	matRow.Position, matRow.Size = UDim2.fromOffset(x - 3, y - 10), UDim2.fromOffset(w + 6, 62)
end

-- Buttons, bottom right: leaving is neutral steel, playing again is go (ui-system 4.4).
local B = Ui.T.button
local returnBtn = Ui.button(content, "RETURN", B.paper[1], B.paper[2], { Name = "Return", Size = UDim2.fromOffset(160, 48), TextSize = 24 })
returnBtn.Text = Strings["results.toMap"]
local againBtn = Ui.button(content, "AGAIN", B.go[1], B.go[2], { Name = "Again", Size = UDim2.fromOffset(200, 56), TextSize = 28 })
Ui.shine(againBtn)
-- INVITE (m7-spec 9.5): top right, between the stamp and the close seal (your crest has the top
-- left); only when this player may send invites.
local inviteBtn = Ui.button(content, "INVITE", B.info[1], B.info[2], { Name = "Invite", AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(130, 48), TextSize = 20, Visible = false })
task.spawn(function()
	local SocialService = game:GetService("SocialService")
	local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	if ok and can then
		inviteBtn.Visible = true
		inviteBtn.Activated:Connect(function()
			pcall(SocialService.PromptGameInvite, SocialService, player)
		end)
	end
end)

-- Co-op replay (m2-spec 12, m3-spec 2.7): the vote card hides under this one, so the button
-- carries the count, and reads WAITING once this player has voted.
local function refreshAgain()
	local co = attr("VoteKind", "") == "Replay" and attr("VotePlayers", 1) > 1
	local voted = co and player:GetAttribute("Voted") == true
	local word = if voted then "WAITING" else "AGAIN"
	againBtn.Text = if co then `{word} {attr("VoteYes", 0)}/{attr("VoteNeed", 0)}` else word
	againBtn.TextSize = (if Ui.compact() then 24 else 28) - (if co then 6 else 0)
	local fill = if voted then B.ink else B.go
	Ui.setButtonColors(againBtn, fill[1], fill[2])
end
for _, a in { "VoteKind", "VoteYes", "VoteNeed", "VotePlayers" } do
	workspace:GetAttributeChangedSignal(a):Connect(refreshAgain)
end
player:GetAttributeChangedSignal("Voted"):Connect(refreshAgain)

local rowH = 58
local closeX: TextButton -- built below
local function layoutResults()
	if Ui.compact() then
		-- 316 du tall leaves room for the pop overshoot on a 297 px tall phone.
		holder.Size, holder.Position = UDim2.fromOffset(700, 316), UDim2.fromScale(0.5, 0.5)
		stamp.Size, stamp.Position = UDim2.fromOffset(180, 50), UDim2.new(0.5, 0, 0, 30)
		stampText.TextSize = 28
		mission.Size, mission.Position = UDim2.fromOffset(210, 186), UDim2.fromOffset(12, 60)
		spoils.Size, spoils.Position = UDim2.fromOffset(210, 186), UDim2.fromOffset(234, 60)
		ninjas.Size, ninjas.Position = UDim2.fromOffset(240, 186), UDim2.fromOffset(456, 60)
		returnBtn.Size, returnBtn.Position, returnBtn.TextSize = UDim2.fromOffset(150, 50), UDim2.fromOffset(372, 256), 22
		againBtn.Size, againBtn.Position, againBtn.TextSize = UDim2.fromOffset(150, 50), UDim2.fromOffset(534, 256), 24
		closeX.Position = UDim2.new(1, -28, 0, 28)
		inviteBtn.Size, inviteBtn.Position = UDim2.fromOffset(120, 44), UDim2.new(1, -64, 0, 8)
		placeMaterials(12, 254, 348)
		rowH = 50
	else
		holder.Size, holder.Position = UDim2.fromOffset(W, H), UDim2.fromScale(0.5, 0.47)
		stamp.Size, stamp.Position = UDim2.fromOffset(220, 64), UDim2.new(0.5, 0, 0, 40)
		stampText.TextSize = 36
		mission.Size, mission.Position = UDim2.fromOffset(220, 240), UDim2.fromOffset(24, 80)
		spoils.Size, spoils.Position = UDim2.fromOffset(220, 240), UDim2.fromOffset(270, 80)
		ninjas.Size, ninjas.Position = UDim2.fromOffset(220, 240), UDim2.fromOffset(516, 80)
		returnBtn.Size, returnBtn.Position, returnBtn.TextSize = UDim2.fromOffset(160, 48), UDim2.fromOffset(364, 344), 24
		againBtn.Size, againBtn.Position, againBtn.TextSize = UDim2.fromOffset(200, 56), UDim2.fromOffset(536, 340), 28
		closeX.Position = UDim2.new(1, -8, 0, 8)
		inviteBtn.Size, inviteBtn.Position = UDim2.fromOffset(130, 48), UDim2.new(1, -64, 0, 16)
		placeMaterials(24, 338, 330)
		rowH = 58
	end
	-- Compact boxes are 186 tall: the bonus line moves up under the counts.
	local c = Ui.compact()
	for i, t in { kobanTile, xpTile } do
		local slot = t.Parent :: Frame
		slot.Position = UDim2.fromOffset((i - 1) * 100 + (if c then 32 else 24), if c then 30 else 34)
		;(slot:FindFirstChild("Fit") :: UIScale).Scale = if c then 0.78 else 1
	end
	kobanCount.Position = UDim2.fromOffset(12, if c then 87 else 108)
	xpCount.Position = UDim2.fromOffset(112, if c then 87 else 108)
	bonusText.Position = UDim2.fromOffset(12, if c then 113 else 138)
	bonusText.Size = UDim2.new(1, -24, 0, if c then 32 else 58)
	refreshAgain() -- the text size follows the layout
end
closeX = Ui.seal(holder, {
	Position = UDim2.new(1, -8, 0, 8),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Visible = false,
})
Ui.onLayout(layoutResults)
layoutResults()

-- Four brush strokes for the wipe (ui-v2 section 9): a solid leading end and a dry tail, each
-- a little behind the one above.
local stripes = {}
for i = 1, 4 do
	local s = Ui.new("Frame", {
		Name = "Stroke",
		Size = UDim2.new(0.75, 0, 0.27, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = -3,
		BackgroundColor3 = Ui.RED,
		Visible = false,
		ZIndex = 4,
		Parent = card,
	})
	Ui.corner(s, 40)
	Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.35), NumberSequenceKeypoint.new(0.55, 0), NumberSequenceKeypoint.new(1, 0) }), Parent = s })
	stripes[i] = s
end
local function strokeRow(i: number): number
	return (i - 0.5) / 4
end

local showing = false
local runToken = 0
local lastResult: any = nil -- the latest MatchResult payload
local revealed = false -- the wipe has finished for the card on screen
local filledFor: string? = nil -- matchId the spoils were filled from
local shownFor: any = nil -- MatchId of the card on screen

-- Counts from `from` to `to` over `dur`, "+N" text. Instant under Reduce Motion.
local function countUp(label: TextLabel, to: number, dur: number, token: number)
	if Ui.reducedMotion() or to <= 0 then
		label.Text = `+{to}`
		return
	end
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function() -- Heartbeat: runs with the window minimized too
		if token ~= runToken then
			conn:Disconnect()
			return
		end
		local a = math.min(1, (os.clock() - t0) / dur)
		local e = 1 - (1 - a) ^ 3
		label.Text = `+{math.floor(to * e + 0.5)}`
		if a >= 1 then
			conn:Disconnect()
		end
	end)
end

-- Moves a bar's fill to `target` over `dur` on Heartbeat (eased out), then sets it exactly.
local function slide(fill: Frame, target: number, dur: number, token: number)
	local from = fill.Size.X.Scale
	local t0 = os.clock()
	while true do
		local a = math.min(1, (os.clock() - t0) / dur)
		if token ~= runToken then
			return
		end
		fill.Size = UDim2.fromScale(from + (target - from) * (1 - (1 - a) ^ 2), 1)
		if a >= 1 then
			return
		end
		RunService.Heartbeat:Wait()
	end
end

-- Fills an XP bar from before to after, emptying once per level gained. Segments share `dur`.
local function rollBar(fill: Frame, levelBefore: number, xpBefore: number, levelAfter: number, xpAfter: number, needOf: (number) -> number, cap: number?, dur: number, token: number, onLevel: (() -> ())?)
	local function frac(level: number, xp: number): number
		if cap and level >= cap then
			return 1
		end
		local need = needOf(level)
		return if need > 0 then math.clamp(xp / need, 0, 1) else 1
	end
	local startF = frac(levelBefore, xpBefore)
	local endF = frac(levelAfter, xpAfter)
	if Ui.reducedMotion() then
		fill.Size = UDim2.fromScale(endF, 1)
		return
	end
	fill.Size = UDim2.fromScale(startF, 1)
	local steps = {}
	if levelAfter > levelBefore then
		for _ = levelBefore, levelAfter - 1 do
			table.insert(steps, 1)
		end
	end
	table.insert(steps, endF)
	local per = dur / #steps
	task.spawn(function()
		for i, target in steps do
			if token ~= runToken then
				return
			end
			if i > 1 then
				fill.Size = UDim2.fromScale(0, 1)
			end
			slide(fill, target, per, token)
			if target == 1 and i < #steps and onLevel then
				onLevel()
			end
		end
	end)
end

local function unitRow(u: any, order: number, share: number)
	local unit = Placement.unit(u.id)
	local r = Ui.new("Frame", { Name = u.uid, Size = UDim2.new(1, -6, 0, rowH), BackgroundTransparency = 1, LayoutOrder = order, Parent = unitList })
	Ui.portrait(r, u.id, { Size = UDim2.fromOffset(rowH - 6, rowH) })
	local x = rowH
	local tagged = share > 0.001 and u.xp > 0
	if tagged then
		bonusTag(r, UDim2.new(1, -2, 0, 0))(share)
	end
	Ui.text(r, { Size = UDim2.new(1, -x - (if tagged then 50 else 0), 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(x, 0), Text = if unit then unit.name else u.id, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left })
	local levelLine = if u.levelAfter >= Progress.UNIT_LEVEL_CAP and u.xp == 0 then `Level {u.levelAfter} (max)`
		elseif u.levelAfter > u.levelBefore then `Level {u.levelBefore} > {u.levelAfter}   +{u.xp} XP`
		else `Level {u.levelAfter}   +{u.xp} XP`
	Ui.text(r, { Name = "Xp", Size = UDim2.new(1, -x, 0, 14), Position = UDim2.fromOffset(x, 16), Text = levelLine, TextSize = 13, TextColor3 = if u.levelAfter > u.levelBefore then T.NEXT else T.WHITE, TextXAlignment = Enum.TextXAlignment.Left })
	Ui.text(r, { Size = UDim2.new(1, -x, 0, 14), Position = UDim2.fromOffset(x, 30), Text = `{u.damage} damage`, TextSize = 13, TextColor3 = T.GOLD, TextXAlignment = Enum.TextXAlignment.Left })
	local track = Ui.new("Frame", { Size = UDim2.new(1, -x - 4, 0, 6), Position = UDim2.new(0, x, 1, -8), BackgroundColor3 = Color3.fromRGB(50, 50, 56), Parent = r })
	Ui.corner(track, 3)
	local f = Ui.new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.GOLD, Parent = track })
	Ui.corner(f, 3)
	return f
end

local function fillMission(state: string)
	local won = state == "Won"
	local endless = attr("Mode", "") == "endless"
	mapText.Text = attr("MapName", "Crow Pine")
	local diff = Difficulties.get(attr("Difficulty", "normal")) or Difficulties.byId.normal
	diffText.Text = if endless then Strings["endless.name"] else diff.name
	stampText.Text = if endless then Strings["endless.run"] elseif won then "VICTORY" else "DEFEAT"
	returnBtn.Text = Strings[if endless then "results.toLobby" else "results.toMap"]
	stamp.BackgroundColor3 = if won then Color3.fromRGB(40, 110, 20) else T.SEAL
	playText.Text = `Time {clock(attr("Playtime", 0))}`
	gateText.Text = `Shrine {attr("BaseHP", 0)} / {attr("BaseMax", 0)}`
	waveText.Text = if endless then string.format(Strings["endless.cleared"], attr("Cleared", 0)) else `Waves {attr("Wave", 0)} / {attr("WaveMax", 12)}`
	gatePaidText.Text = `Gate coins paid {player:GetAttribute("GatePaid") or 0}`
end

local function fillMaterials(mats: any?, bonus: any, token: number)
	for _, c in matRow:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	matList.Padding = UDim.new(0, if Ui.compact() then 6 else 3)
	local i = 0
	for _, m in Forge.MATERIALS do
		local n = mats and mats[m.id]
		if n and n > 0 then
			local t = Items.material(Ui, matRow, m.id, 52, "+0", { LayoutOrder = i })
			countUp(t:FindFirstChild("Count") :: TextLabel, n, 0.8, token)
			-- Iron Sand takes Tailwind and Tithe, the map's material Tailwind; horns take neither.
			local share = if m.boss then 0 else (bonus.wind or 0) + (if m.id == "iron" then bonus.tithe or 0 else 0)
			if share > 0 then
				bonusTag(t, UDim2.new(0.5, 23, 0, -7))(share)
			end
			i += 1
		end
	end
	matRow.Visible = i > 0
end

-- Spoils and the ninja list from a MatchResult (or empty when there is none).
local function fillSpoils(r: any?, token: number)
	for _, c in unitList:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local lines = {}
	if r and r.friendBonus and r.friendBonus > 0 then
		table.insert(lines, `Friend bonus +{math.floor(r.friendBonus * 100 + 0.5)}%`)
	end
	if r and r.firstClear and r.firstClear > 0 then
		table.insert(lines, `First clear +{r.firstClear}`)
	end
	local reward = Islands.rewardText(r and r.bundle)
	if reward ~= "" then
		table.insert(lines, string.format(Strings["results.island"], reward))
	end
	if r and r.mode == "endless" and r.best and r.best > 0 then
		table.insert(lines, 1, string.format(Strings[if r.newBest then "endless.newBest" else "endless.bestLine"], r.best))
	end
	bonusText.Text = table.concat(lines, "\n")
	local b = (r and r.bonus) or {}
	kobanTag((b.friend or 0) + (b.purse or 0) + (b.oath or 0) + (b.bell or 0))
	xpTag((b.drum or 0) + (b.patron or 0) + (b.lore or 0))
	countUp(kobanCount, if r then r.koban else 0, 0.8, token)
	countUp(xpCount, if r then r.clan.xp else 0, 0.8, token)
	if r then
		local c = r.clan
		clanLine.Text = if c.levelAfter > c.levelBefore then `Clan Level {c.levelBefore} > {c.levelAfter}` else `Clan Level {c.levelAfter}`
		clanLine.TextColor3 = if c.levelAfter > c.levelBefore then T.NEXT else T.MUTE
		task.delay(if Ui.reducedMotion() then 0 else 0.8, function()
			if token ~= runToken then
				return
			end
			rollBar(clanFill, c.levelBefore, c.xpBefore, c.levelAfter, c.xpAfter, Progress.clanNeed, nil, 0.6, token, function()
				clanFill.BackgroundColor3 = T.WHITE
				task.delay(0.12, function()
					clanFill.BackgroundColor3 = Color3.fromRGB(110, 190, 255)
				end)
			end)
		end)
	else
		clanLine.Text = ""
		clanFill.Size = UDim2.fromScale(0, 1)
	end
	local units = if r then r.units else {}
	local shown = {}
	for _, u in units do
		if u.xp > 0 or u.levelAfter >= Progress.UNIT_LEVEL_CAP then
			table.insert(shown, u)
		end
	end
	table.sort(shown, function(a, b)
		return a.damage > b.damage
	end)
	for i, u in shown do
		local f = unitRow(u, i, (b.drum or 0) + (b.patron or 0) + (b.study or 0))
		task.delay(if Ui.reducedMotion() then 0 else 1.0 + (i - 1) * 0.12, function()
			if token == runToken then
				rollBar(f, u.levelBefore, u.xpBefore, u.levelAfter, u.xpAfter, Progress.unitNeed, Progress.UNIT_LEVEL_CAP, 0.6, token)
			end
		end)
	end
	if #shown == 0 then
		Ui.text(unitList, { Name = "Empty", Size = UDim2.new(1, 0, 0, 40), Text = "No XP this match", TextSize = 15, TextColor3 = T.GREY })
	end
	fillMaterials(r and r.mats, b, token)
	filledFor = r and r.matchId
end

local function currentResult(): any?
	if lastResult and lastResult.matchId == workspace:GetAttribute("MatchId") then
		return lastResult
	end
	return nil
end

local function reveal(token: number)
	revealed = true
	content.Visible = true
	fillSpoils(currentResult(), token)
	if Ui.reducedMotion() then
		stampScale.Scale = 1
		return
	end
	stampScale.Scale = 1.4
	Ui.motion.to(stampScale, if workspace:GetAttribute("MatchState") == "Won" then "cheer" else "stamp", { Scale = 1 })
	-- The reward tiles stamp in one after another, then the material tiles.
	local tiles: { GuiObject } = { kobanTile, xpTile }
	for _, c in matRow:GetChildren() do
		if c:IsA("GuiObject") then
			table.insert(tiles, c)
		end
	end
	for i, t in tiles do
		local scale = Ui.motion.scaleOf(t)
		scale.Scale = 0.3
		task.delay((i - 1) * 0.06, function()
			Ui.motion.to(scale, "stamp", { Scale = 1 })
		end)
	end
	local rows: { GuiObject } = {}
	for _, c in unitList:GetChildren() do
		if c:IsA("Frame") then
			table.insert(rows, c)
		end
	end
	Ui.arrive(rows, true)
end

remotes:WaitForChild("MatchResult").OnClientEvent:Connect(function(r)
	if type(r) ~= "table" then
		return
	end
	lastResult = r
	-- Arrived after the wipe: fill now.
	if revealed and holder.Visible and filledFor ~= r.matchId and r.matchId == workspace:GetAttribute("MatchId") then
		fillSpoils(r, runToken)
	end
end)

local function hide(instant: boolean?)
	runToken += 1
	showing = false
	revealed = false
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
		s.Position = UDim2.fromScale(-0.4 - (i % 2) * 0.12, strokeRow(i))
		TweenService:Create(s, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(0.5 + (i % 2) * 0.1, strokeRow(i)) }):Play()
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
	revealed = false
	local won = state == "Won"
	local accent = if won then Color3.fromRGB(150, 245, 40) else Ui.RED
	fillMission(state)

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
		closeX.Visible = true
		for _, s in stripes do
			s.Visible = false
		end
		reveal(token)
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
	-- Buttons are live from the start (m4-spec 10): the grant already happened.
	closeX.Visible = true
	for _, s in stripes do
		s.Visible = false
	end
	Ui.motion.to(popScale, "morph", { Scale = 1 })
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
		-- 3. Brush strokes wipe left to right and reveal the content (0.3 s).
		for i, s in stripes do
			s.BackgroundColor3 = accent
			s.Visible = true
			s.Position = UDim2.fromScale(-0.45, strokeRow(i))
			TweenService:Create(s, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 0, false, (i - 1) * 0.02), { Position = UDim2.fromScale(1.45, strokeRow(i)) }):Play()
		end
		task.wait(0.13)
		if token ~= runToken then
			return
		end
		reveal(token)
		task.wait(0.16)
		for _, s in stripes do
			s.Visible = false
		end
	end)
end

-- RETURN (or the close seal) travels back to the lobby at once, alone (m4-spec 9.5).
local Results = { onReturn = function()
	hide()
	task.spawn(function()
		local ok, text = remotes:WaitForChild("ReturnToLobby"):InvokeServer()
		if not ok and text then
			Ui.toast(text, "error")
		end
	end)
end }
againBtn.Activated:Connect(function()
	remotes.Vote:FireServer("Replay")
end)
returnBtn.Activated:Connect(function()
	Results.onReturn()
end)
closeX.Activated:Connect(function()
	Results.onReturn()
end)

local function onState()
	local state = attr("MatchState", "Vote")
	local ended = state == "Won" or state == "Lost"
	replayPill.Visible = false
	-- Keyed on MatchId too: a new match that ends before the client sees its Vote state
	-- (attribute changes in one frame) still gets its own card.
	local id = workspace:GetAttribute("MatchId")
	if ended and ((not showing and not holder.Visible) or id ~= shownFor) then
		shownFor = id
		show(state)
	elseif not ended and holder.Visible then
		hide(true)
	end
	if not ended then
		replayPill.Visible = false
	end
end
workspace:GetAttributeChangedSignal("MatchState"):Connect(onState)
workspace:GetAttributeChangedSignal("MatchId"):Connect(onState) -- a win right after a win
holder:GetPropertyChangedSignal("Visible"):Connect(function()
	local state = attr("MatchState", "")
	replayPill.Visible = false
	refreshVote()
end)
onState()
refreshVote() -- a player who joins during a vote sees the card at once

-- The match HUD rises after loading: held while the curtain is up, then 0.25 s after the world
-- is uncovered it grows in like the lobby's (ui-system 3, curtain "Order"; A193).
do
	local function parts(): { GuiObject }
		local out: { GuiObject } = { top }
		for _, item in { Ui.layer("Hud", "Match"):FindFirstChild("Hotbar"), bankList } do
			table.insert(out, item)
		end
		return out
	end
	task.spawn(function()
		local held = false
		while true do
			if Ui.curtain.isUp() and player:GetAttribute("Scene") == "Match" then
				held = true
				for _, item in parts() do
					Ui.motion.scaleOf(item).Scale = 0.001 -- again each pass: parts can arrive late
				end
			elseif held and not Ui.curtain.isUp() then
				held = false
				task.wait(0.25)
				local items = parts()
				local reduced = Ui.reducedMotion()
				if reduced then
					for _, item in items do
						Ui.motion.scaleOf(item).Scale = 1
					end
				end
				Ui.motion.stagger(items, 0.7) -- Reduce motion: the fade alone
				if not reduced then
					for _, item in items do
						Ui.motion.fade(item, true)
					end
				end
			end
			task.wait(0.1)
		end
	end)
end
