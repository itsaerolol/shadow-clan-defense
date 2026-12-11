-- M1 HUD: gate HP, wave status, coin pill, win or loss panel. Native Roblox UI built in code.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local FONT = Enum.Font.FredokaOne
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(20, 20, 24)

local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function text(parent, size, pos, anchor, str, px)
	local t = Instance.new("TextLabel")
	t.Size = size
	t.Position = pos
	t.AnchorPoint = anchor
	t.BackgroundTransparency = 1
	t.Font = FONT
	t.TextSize = px
	t.TextColor3 = WHITE
	t.TextStrokeColor3 = INK
	t.TextStrokeTransparency = 0
	t.Text = str
	t.Parent = parent
	return t
end

local function corner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

-- Gate HP bar, top centre.
local bar = Instance.new("Frame")
bar.Size = UDim2.fromOffset(360, 26)
bar.Position = UDim2.new(0.5, 0, 0, 12)
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.BackgroundColor3 = INK
bar.BackgroundTransparency = 0.25
bar.Parent = gui
corner(bar, 8)
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(1, 1)
fill.BackgroundColor3 = Color3.fromRGB(96, 200, 80)
fill.Parent = bar
corner(fill, 8)
local hpText = text(bar, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), "", 18)
hpText.ZIndex = 2
local status = text(gui, UDim2.fromOffset(360, 30), UDim2.new(0.5, 0, 0, 42), Vector2.new(0.5, 0), "", 22)

-- Coin pill, top right.
local pill = Instance.new("Frame")
pill.Size = UDim2.fromOffset(150, 48)
pill.Position = UDim2.new(1, -16, 0, 12)
pill.AnchorPoint = Vector2.new(1, 0)
pill.BackgroundColor3 = INK
pill.BackgroundTransparency = 0.25
pill.Parent = gui
corner(pill, 24)
local coinIcon = Instance.new("Frame")
coinIcon.Size = UDim2.fromOffset(30, 30)
coinIcon.Position = UDim2.fromOffset(10, 9)
coinIcon.BackgroundColor3 = Color3.fromRGB(240, 196, 70)
coinIcon.Parent = pill
corner(coinIcon, 15)
local coinText = text(pill, UDim2.new(1, -52, 1, 0), UDim2.fromOffset(48, 0), Vector2.zero, "0", 28)
coinText.TextXAlignment = Enum.TextXAlignment.Left

-- Result panel, centre.
local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(380, 220)
panel.Position = UDim2.fromScale(0.5, 0.45)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.BackgroundColor3 = INK
panel.BackgroundTransparency = 0.1
panel.Visible = false
panel.Parent = gui
corner(panel, 16)
local title = text(panel, UDim2.new(1, 0, 0, 70), UDim2.new(0.5, 0, 0, 18), Vector2.new(0.5, 0), "", 56)
local sub = text(panel, UDim2.new(1, -40, 0, 30), UDim2.new(0.5, 0, 0, 92), Vector2.new(0.5, 0), "", 20)
local again = Instance.new("TextButton")
again.Size = UDim2.fromOffset(220, 56)
again.Position = UDim2.new(0.5, 0, 1, -20)
again.AnchorPoint = Vector2.new(0.5, 1)
again.BackgroundColor3 = Color3.fromRGB(90, 200, 70)
again.Font = FONT
again.TextSize = 26
again.TextColor3 = WHITE
again.TextStrokeColor3 = INK
again.TextStrokeTransparency = 0
again.Text = "Play again"
again.Parent = panel
corner(again, 12)
again.Activated:Connect(function()
	remotes.PlayAgain:FireServer()
end)

local function refresh()
	local hp = workspace:GetAttribute("BaseHP") or 0
	local max = workspace:GetAttribute("BaseMax") or 1
	fill.Size = UDim2.fromScale(math.clamp(hp / max, 0, 1), 1)
	hpText.Text = `Gate {hp}/{max}`

	local state = workspace:GetAttribute("MatchState")
	if state == "Build" then
		status.Text = `Oni arrive in {workspace:GetAttribute("Countdown") or 0}`
	elseif state == "Wave" then
		status.Text = `Oni left: {workspace:GetAttribute("EnemiesLeft") or 0}`
	else
		status.Text = ""
	end

	local ended = state == "Won" or state == "Lost"
	if ended and not panel.Visible then
		title.Text = if state == "Won" then "Victory" else "Defeat"
		title.TextColor3 = if state == "Won" then Color3.fromRGB(150, 235, 120) else Color3.fromRGB(240, 90, 80)
		sub.Text = if state == "Won" then `The gate held with {hp} HP` else "The oni broke the gate"
		panel.Size = UDim2.fromOffset(330, 190)
		panel.Visible = true
		TweenService:Create(panel, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(380, 220) }):Play()
	elseif not ended then
		panel.Visible = false
	end
end

for _, a in { "BaseHP", "BaseMax", "MatchState", "Countdown", "EnemiesLeft" } do
	workspace:GetAttributeChangedSignal(a):Connect(refresh)
end
refresh()

-- Coin counter: value changes per coin, tints green on gain and red on spend for ~200 ms.
local lastCoins = player:GetAttribute("Coins") or 0
local tintToken = 0
local function coins()
	local n = player:GetAttribute("Coins") or 0
	coinText.Text = tostring(n)
	if n ~= lastCoins then
		coinText.TextColor3 = if n > lastCoins then Color3.fromRGB(140, 240, 110) else Color3.fromRGB(255, 110, 100)
		tintToken += 1
		local mine = tintToken
		task.delay(0.2, function()
			if mine == tintToken then
				coinText.TextColor3 = WHITE
			end
		end)
	end
	lastCoins = n
end
player:GetAttributeChangedSignal("Coins"):Connect(coins)
coins()
