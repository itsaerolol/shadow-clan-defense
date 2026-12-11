-- Wave banner (ui-system 2.7) and server toasts.
-- Wave banner: brush banner 520 x 64 at 24% of the screen height, "WAVE 5" plus the element
-- marks of that wave's oni. Sweeps in from the left (0.22 s), holds 1.2 s, leaves right (0.18 s).
-- The last wave reads "LAST WAVE" on a seal-red fill. Never blocks input.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Ui)
local WaveData = require(ReplicatedStorage.Shared.Waves)
local T = Ui.T
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local function reduced(): boolean
	local ok, v = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	return ok and v == true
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
	Parent = Ui.gui,
})
Ui.fit(holder, 600, 400)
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
	local row = WaveData[wave]
	if not row then
		return
	end
	token += 1
	local my = token
	local last = wave == #WaveData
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

-- Server toasts: rewards, team news, info.
remotes:WaitForChild("Toast").OnClientEvent:Connect(function(kind: string, text: string)
	Ui.toast(text, kind)
end)
