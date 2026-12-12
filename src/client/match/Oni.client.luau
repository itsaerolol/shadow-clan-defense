-- Oni health bars (ui-system 2.8): element disc 14 at the left end, always shown.
-- The bar shows after the first hit: Gaki and Kakeri 64 x 8, Dozan and bosses 88 x 10.
-- A small slow mark shows while the oni is slowed. Reads Hp, MaxHp, Element, Type, Slowed.
-- Only the Config.PERF.maxOniBars oni nearest the camera show a bar (m3-spec 7.4 fix 4): each
-- BillboardGui costs draw calls, and 60 bars were a third of the stress scene. Bosses always show.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Parent.Core.Ui)
local FxPool = require(script.Parent.FxPool)
local T = Ui.T

local LARGE = { dozan = true, boss = true, kanabo = true }
type Bar = { gui: BillboardGui, head: BasePart, boss: boolean, dead: boolean, d: number }
local bars: { Bar } = {}
local dirty = false -- a new bar waits for the next budget pass

-- Arashi's Tailwind (m6-spec 6.2): wind streaks off him from the M3 pool, 4 bursts a second.
local function tailwind(model: Model, head: BasePart)
	task.spawn(function()
		while model.Parent and not model:GetAttribute("Dying") and not model:GetAttribute("Leaked") do
			if not FxPool.reduced() then
				local cf = head.CFrame * CFrame.new(0, -1.5, 1.5) * CFrame.Angles(math.rad(-90), 0, 0)
				FxPool.emit("streak", cf, 3, { Color = ColorSequence.new(Color3.fromRGB(220, 255, 240), T.element.Wind.bright) })
			end
			task.wait(0.25)
		end
	end)
end

local function attach(model: Model)
	local head = model:WaitForChild("Head", 5) :: BasePart?
	if not head then
		return
	end
	if model:GetAttribute("Type") == "boss" and model.Name == "Arashi" then
		tailwind(model, head)
	end
	local large = LARGE[model:GetAttribute("Type") or ""] == true
	local w, h = if large then 88 else 64, if large then 10 else 8
	local disc = 14
	local gui = Instance.new("BillboardGui")
	gui.Name = "OniBar"
	gui.Size = UDim2.fromOffset(disc + 4 + w + 16, disc)
	gui.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y / 2 + 1.6, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = Config.PERF.oniBarDistance
	gui.AlwaysOnTop = false
	gui.Adornee = head
	gui.Enabled = false -- the budget tick below turns it on if it is among the nearest (L8)
	Ui.billboardScale(gui, disc + 4 + w + 6 * 14 + 4, disc)
	Ui.elementDisc(gui, model:GetAttribute("Element") or "Fire", disc)
	local track = Ui.new("Frame", {
		Name = "Track",
		Size = UDim2.fromOffset(w, h),
		Position = UDim2.new(0, disc + 4, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = T.health.oniTrack,
		Visible = false,
		Parent = gui,
	})
	Ui.corner(track, 4)
	Ui.stroke(track, T.color.INK, 1.5, true)
	local fill = Ui.new("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.color.WHITE, Parent = track })
	Ui.corner(fill, 4)
	Ui.gradient(fill, T.health.oni[1], T.health.oni[2])
	-- Status marks after the bar, visible ones packed left (m5-spec 9.5): Slow, Burn, Stun, Soak.
	local row = Ui.new("Frame", { Name = "Marks", BackgroundTransparency = 1, Size = UDim2.fromOffset(6 * 14, 12), Position = UDim2.new(0, disc + 4 + w + 3, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), Parent = gui })
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	local STATUS = {
		{ attr = "Slowed", mark = "Slow", color = T.element.Water.bright },
		{ attr = "Burning", mark = "Burn", color = T.element.Fire.bright },
		{ attr = "Stunned", mark = "Stun", color = T.element.Earth.bright },
		{ attr = "Soaked", mark = "Soak", color = T.element.Water.bright },
		{ attr = "Leaping", mark = "Leap", color = T.element.Wind.bright }, -- M6 Tobi over a gate
		{ attr = "Hasted", mark = "Haste", color = T.element.Wind.bright }, -- M6 Arashi's Tailwind
	}
	local marks = {}
	for i, s in STATUS do
		marks[s.attr] = Ui.mark(row, s.mark, 12, s.color, { LayoutOrder = i, Visible = false })
	end
	gui.Parent = model
	local bar: Bar = { gui = gui, head = head, boss = model:GetAttribute("Type") == "boss", dead = false, d = 0 }
	table.insert(bars, bar)
	dirty = true
	model.Destroying:Connect(function()
		bar.dead = true
	end)

	local function refresh()
		local hp, max = model:GetAttribute("Hp") or 1, model:GetAttribute("MaxHp") or 1
		if hp < max then
			track.Visible = true
		end
		TweenService:Create(fill, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(math.clamp(hp / max, 0, 1), 1) }):Play()
		for name, m in marks do
			m.Visible = model:GetAttribute(name) == true
		end
	end
	model:GetAttributeChangedSignal("Hp"):Connect(refresh)
	-- A dead oni stays a moment for its death effect (Dying); its bar goes at once.
	model:GetAttributeChangedSignal("Dying"):Connect(function()
		bar.dead = true
		gui.Enabled = false
	end)
	for _, name in { "Slowed", "Burning", "Stunned", "Soaked", "Leaping", "Hasted" } do
		model:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()
end

local function watch(folder: Instance)
	folder.ChildAdded:Connect(function(m)
		if m:IsA("Model") then
			task.spawn(attach, m)
		end
	end)
	for _, m in folder:GetChildren() do
		if m:IsA("Model") then
			task.spawn(attach, m)
		end
	end
end

local match = workspace:WaitForChild("Match")
watch(match:WaitForChild("Oni"))
workspace.ChildAdded:Connect(function(c)
	if c.Name == "Match" then
		watch(c:WaitForChild("Oni"))
	end
end)

-- Nearest-first bar budget, 4 times a second, plus once on the next frame after a spawn so a new
-- bar never waits hidden or shows over budget (L8). Sorts the bar list in place: no tables per tick.
local acc = 0
local function budget()
	local cam = workspace.CurrentCamera.CFrame.Position
	for i = #bars, 1, -1 do
		local b = bars[i]
		if b.dead or not b.gui.Parent then
			b.gui.Enabled = false
			table.remove(bars, i)
		else
			b.d = if b.boss then -1 else (b.head.Position - cam).Magnitude
		end
	end
	table.sort(bars, function(x, y)
		return x.d < y.d
	end)
	for i, b in bars do
		b.gui.Enabled = i <= Config.PERF.maxOniBars
	end
end
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.25 and not dirty then
		return
	end
	acc, dirty = 0, false
	budget()
end)
