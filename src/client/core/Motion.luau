-- All UI motion (U2-5, ui-v2 section 5). Arrivals are springs with the presets in Config.UI_MOTION;
-- exits are short ease-in tweens. With Reduce motion on there are only fades: nothing scales,
-- slides, staggers or shines. Whole panels fade child by child, never through a CanvasGroup (U2-7).
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Spring = require(ReplicatedStorage.Shared.Spring) -- swap for vendored spr here

local M = Config.UI_MOTION
local Motion = {}

-- Ui sets this to its own probe, which also reads the Settings toggle.
Motion.reduced = function(): boolean
	local ok, v = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	return ok and v == true
end

local function tween(obj: Instance, seconds: number, style: Enum.EasingStyle, direction: Enum.EasingDirection, goals: { [string]: any }): Tween
	local t = TweenService:Create(obj, TweenInfo.new(seconds, style, direction), goals)
	t:Play()
	return t
end

-- Springs obj to goals with a named preset. Safe to call again at any time.
function Motion.to(obj: Instance, preset: string, goals: { [string]: any })
	local p = assert(M.presets[preset], preset)
	local spring, fade, instant = Spring.split(goals, Motion.reduced())
	for prop, v in instant do
		Spring.stop(obj, prop)
		;(obj :: any)[prop] = v
	end
	if next(fade) then
		tween(obj, M.fade, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, fade)
	end
	if next(spring) then
		Spring.target(obj, p.ratio, p.freq, spring)
	end
end

-- The UIScale that motion moves. Made on first use, so layout code never sees it.
function Motion.scaleOf(obj: Instance): UIScale
	local s = obj:FindFirstChild("Motion")
	if not s then
		local new = Instance.new("UIScale")
		new.Name = "Motion"
		new.Parent = obj
		s = new
	end
	return s :: UIScale
end

-- Press feedback: down to 0.96 on press, `pop` back on release.
function Motion.press(button: GuiButton)
	local scale = Motion.scaleOf(button)
	button.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) and not Motion.reduced() then
			Spring.stop(scale)
			tween(scale, M.press, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Scale = M.pressScale })
		end
	end)
	local function up()
		if scale.Scale ~= 1 then
			Motion.to(scale, "pop", { Scale = 1 })
		end
	end
	button.InputEnded:Connect(up)
	button.MouseLeave:Connect(up)
end

-- ── Fading a whole subtree ─────────────────────────────────────────────────
local TEXT = { "TextTransparency", "TextStrokeTransparency" }
local rest = setmetatable({}, { __mode = "k" }) :: any -- [instance] = { prop = its own value }

local function propsOf(o: Instance): { string }
	local out = {}
	if o:IsA("GuiObject") then
		table.insert(out, "BackgroundTransparency")
	end
	if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
		for _, p in TEXT do
			table.insert(out, p)
		end
	end
	if o:IsA("ImageLabel") or o:IsA("ImageButton") or o:IsA("ViewportFrame") then
		table.insert(out, "ImageTransparency")
	end
	if o:IsA("UIStroke") then
		table.insert(out, "Transparency")
	end
	return out
end

-- Fades everything under (and including) root in or out. Each part keeps its own resting
-- transparency, so a fade that is turned round half way still ends right.
function Motion.fade(root: Instance, visible: boolean, seconds: number?)
	local all = root:GetDescendants()
	table.insert(all, root)
	for _, o in all do
		local props = propsOf(o)
		if #props == 0 then
			continue
		end
		local own = rest[o]
		if not own then
			own = {}
			for _, p in props do
				own[p] = (o :: any)[p]
			end
			rest[o] = own
		end
		local goals = {}
		for _, p in props do
			if visible then
				(o :: any)[p] = if (o :: any)[p] == own[p] then 1 else (o :: any)[p]
				goals[p] = own[p]
			else
				goals[p] = 1
			end
		end
		local t = tween(o, seconds or M.fade, Enum.EasingStyle.Quad, if visible then Enum.EasingDirection.Out else Enum.EasingDirection.In, goals)
		if visible then
			-- Back at rest: forget, so later changes to a part's transparency are respected.
			t.Completed:Connect(function(state)
				if state == Enum.PlaybackState.Completed then
					rest[o] = nil
				end
			end)
		end
	end
end

local ticket = setmetatable({}, { __mode = "k" }) :: any -- the latest open or close of each root

-- A surface arrives: fade in, and spring up from `from` of its size (`morph` by default).
function Motion.open(root: GuiObject, preset: string?, from: number?)
	ticket[root] = (ticket[root] or 0) + 1
	local scale = Motion.scaleOf(root)
	if not root.Visible and not Motion.reduced() then
		scale.Scale = from or M.openFrom
	end
	root.Visible = true
	Motion.fade(root, true)
	Motion.to(scale, preset or "morph", { Scale = 1 })
end

-- A surface leaves in 180 ms (`dismiss`), then hides. A later open cancels the hiding.
function Motion.close(root: GuiObject, done: (() -> ())?)
	ticket[root] = (ticket[root] or 0) + 1
	local mine = ticket[root]
	local reduced = Motion.reduced()
	if not reduced then
		local scale = Motion.scaleOf(root)
		Spring.stop(scale)
		tween(scale, M.dismiss, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Scale = M.closeTo })
	end
	Motion.fade(root, false, M.dismiss)
	task.delay(M.dismiss, function()
		if ticket[root] ~= mine then
			return
		end
		root.Visible = false
		local all = root:GetDescendants()
		table.insert(all, root)
		for _, o in all do
			for p, v in rest[o] or {} do
				(o :: any)[p] = v
			end
			rest[o] = nil
		end
		if done then
			done()
		end
	end)
end

-- Tiles and rows arrive one after another: `rise` from `from`, the first M.staggerCap of them.
function Motion.stagger(items: { GuiObject }, from: number?, after: number?)
	if Motion.reduced() then
		for _, item in items do
			Motion.fade(item, true)
		end
		return
	end
	for i, item in items do
		local scale = Motion.scaleOf(item)
		if i > M.staggerCap then
			scale.Scale = 1
			continue
		end
		scale.Scale = from or M.staggerFrom
		task.delay((after or 0) + (i - 1) * M.stagger, function()
			if item.Parent then
				Motion.to(scale, "rise", { Scale = 1 })
			end
		end)
	end
end

local counts = setmetatable({}, { __mode = "k" }) :: any -- [label] = { shown, ticket }

-- A number counts to its new value in M.count seconds, and `icon` (if any) stamps once.
function Motion.count(label: TextLabel, value: number, format: ((number) -> string)?, icon: GuiObject?)
	local show = format or function(n: number): string
		return tostring(n)
	end
	local c = counts[label]
	if not c then
		c = { shown = value, ticket = 0 }
		counts[label] = c
		label.Text = show(value)
		return
	end
	c.ticket += 1
	local mine, from = c.ticket, c.shown
	if from == value or Motion.reduced() then
		c.shown = value
		label.Text = show(value)
		return
	end
	if icon and value > from then
		local s = Motion.scaleOf(icon)
		s.Scale = M.pressScale
		Motion.to(s, "stamp", { Scale = 1 })
	end
	task.spawn(function()
		local t0 = os.clock()
		while c.ticket == mine and label.Parent do
			local k = math.min(1, (os.clock() - t0) / M.count)
			c.shown = math.floor(from + (value - from) * (1 - (1 - k) ^ 3) + 0.5)
			label.Text = show(c.shown)
			if k >= 1 then
				break
			end
			task.wait()
		end
	end)
end

-- A light sweep across a primary button every M.shineEvery seconds (UIGradient on a white band).
function Motion.shine(button: GuiObject)
	local band = Instance.new("Frame")
	band.Name = "Shine"
	band.Size = UDim2.fromScale(1, 1)
	band.BackgroundColor3 = Color3.new(1, 1, 1)
	band.BorderSizePixel = 0
	band.ZIndex = button.ZIndex + 1
	band.Visible = false
	local corner = button:FindFirstChildOfClass("UICorner")
	if corner then
		corner:Clone().Parent = band
	end
	local g = Instance.new("UIGradient")
	g.Rotation = 20
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.42, 1),
		NumberSequenceKeypoint.new(0.5, 0.45),
		NumberSequenceKeypoint.new(0.58, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = band
	band.Parent = button
	task.spawn(function()
		while band.Parent do
			task.wait(M.shineEvery)
			if Motion.reduced() or not button.Visible or (button:IsA("GuiButton") and button:GetAttribute("Disabled")) then
				continue
			end
			g.Offset = Vector2.new(-1, 0)
			band.Visible = true
			tween(g, M.shine, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, { Offset = Vector2.new(1, 0) }).Completed:Wait()
			band.Visible = false
		end
	end)
end

return Motion
