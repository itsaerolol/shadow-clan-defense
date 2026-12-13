-- All UI motion (U2-5, ui-v2 section 5). Arrivals are springs with the presets in Config.UI_MOTION;
-- exits are short ease-in tweens. With Reduce motion on there are only fades: nothing scales,
-- slides, staggers or shines. Whole panels fade child by child, never through a CanvasGroup (U2-7).
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Spring = require(ReplicatedStorage.Shared.Spring) -- swap for vendored spr here
local Audio = require(script.Parent.Audio)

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

-- Press feedback: down to 0.96 on press, `pop` back on release. `resting` is for a control whose
-- size at rest is not 1 (a selected seal).
function Motion.press(button: GuiButton, resting: (() -> number)?)
	local scale = Motion.scaleOf(button)
	local function rest(): number
		return if resting then resting() else 1
	end
	-- Hover tick, mouse only: a tap also fires MouseEnter.
	button.MouseEnter:Connect(function()
		if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
			Audio.play("hover")
		end
	end)
	button.MouseButton1Down:Connect(function()
		if not Motion.reduced() then
			Spring.stop(scale)
			tween(scale, M.press, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Scale = rest() * M.pressScale })
		end
	end)
	local function up()
		if scale.Scale ~= rest() then
			Motion.to(scale, "pop", { Scale = rest() })
		end
	end
	button.MouseButton1Up:Connect(up)
	button.MouseLeave:Connect(up)
end

-- ── Fading a whole subtree ─────────────────────────────────────────────────
local TEXT = { "TextTransparency", "TextStrokeTransparency" }

-- These tables are keyed by instances and must be ordinary, never weak: Luau can collect the
-- wrapper that keys a weak table while the instance lives on, and a fade then loses the part's
-- resting transparency and leaves it invisible. An entry goes when its instance is destroyed.
local rest = {} :: any -- [instance] = { prop = its own value }
local ticket = {} :: any -- [root] = the latest open or close
local leaving = {} :: any -- [root] = the close's scale tween
local fading = {} :: any -- [instance] = its last fade tween
local counts = {} :: any -- [label] = { shown, ticket }
local watched = {} :: any -- [instance] = its Destroying connection

local function watch(o: Instance)
	if not watched[o] then
		watched[o] = o.Destroying:Connect(function()
			rest[o], ticket[o], leaving[o], fading[o], counts[o], watched[o] = nil, nil, nil, nil, nil, nil
		end)
	end
end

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
			watch(o)
		end
		-- Only what has somewhere to go gets a tween: a panel holds hundreds of clear frames.
		local goals = {}
		for _, p in props do
			local now = (o :: any)[p]
			if visible then
				if now == own[p] and now ~= 1 then
					(o :: any)[p], now = 1, 1
				end
				if now ~= own[p] then
					goals[p] = own[p]
				end
			elseif now ~= 1 then
				goals[p] = 1
			end
		end
		if not next(goals) then
			if visible then
				rest[o] = nil
			end
			continue
		end
		local t = tween(o, seconds or M.fade, Enum.EasingStyle.Quad, if visible then Enum.EasingDirection.Out else Enum.EasingDirection.In, goals)
		fading[o] = t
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

-- Puts every part under root back to its resting transparency at once. Call before redrawing a
-- surface that may still be closing, so the redraw is not undone by an old resting value.
function Motion.restore(root: Instance)
	local all = root:GetDescendants()
	table.insert(all, root)
	for _, o in all do
		-- A fade out that has not written its last step yet would undo the values put back.
		if fading[o] then
			fading[o]:Cancel()
			fading[o] = nil
		end
		for p, v in rest[o] or {} do
			(o :: any)[p] = v
		end
		rest[o] = nil
	end
end

-- A surface arrives: fade in, and spring up from `from` of its size (`morph` by default).
function Motion.open(root: GuiObject, preset: string?, from: number?)
	watch(root)
	ticket[root] = (ticket[root] or 0) + 1
	if leaving[root] then
		leaving[root]:Cancel()
		leaving[root] = nil
	end
	local scale = Motion.scaleOf(root)
	if not root.Visible and not Motion.reduced() then
		scale.Scale = from or M.openFrom
	end
	root.Visible = true
	Motion.fade(root, true)
	Motion.to(scale, preset or "morph", { Scale = 1 })
end

-- A surface leaves in 180 ms (`dismiss`, or `seconds`), then hides. A later open cancels the hiding.
-- `still`: fade only, for a full screen shade that must not shrink. `shrink` is the scale it leaves
-- at (M.closeTo). Never tween that scale from outside: `open` could not call it off.
function Motion.close(root: GuiObject, done: (() -> ())?, seconds: number?, still: boolean?, shrink: number?)
	local leave = seconds or M.dismiss
	watch(root)
	ticket[root] = (ticket[root] or 0) + 1
	local mine = ticket[root]
	if not (still or Motion.reduced()) then
		local scale = Motion.scaleOf(root)
		Spring.stop(scale)
		leaving[root] = tween(scale, leave, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Scale = shrink or M.closeTo })
	end
	Motion.fade(root, false, leave)
	task.delay(leave, function()
		if ticket[root] ~= mine then
			return
		end
		root.Visible = false
		Motion.restore(root)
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

-- A number counts to its new value in M.count seconds, and `icon` (if any) stamps once.
function Motion.count(label: TextLabel, value: number, format: ((number) -> string)?, icon: GuiObject?)
	local show = format or function(n: number): string
		return tostring(n)
	end
	label:SetAttribute("CountTo", show(value))
	local c = counts[label]
	if not c then
		c = { shown = value, ticket = 0 }
		counts[label] = c
		watch(label)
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

-- What a counting label will read when it is done (Studio checks).
function Motion.target(label: TextLabel): string
	return label:GetAttribute("CountTo") or label.Text
end

-- Low detail sweeps glints half as often. Ui sets this to the Prefs probe.
Motion.lowDetail = function(): boolean
	return false
end

-- A portrait reacting (the `hop` preset, ui-v2 5): up M.hopRise du, then springs home. Its home
-- is the Position it had the first time. Nothing under Reduce motion.
function Motion.hop(obj: GuiObject)
	if Motion.reduced() then
		return
	end
	local home = obj:GetAttribute("HopHome")
	if typeof(home) ~= "UDim2" then
		home = obj.Position
		obj:SetAttribute("HopHome", home)
	end
	Spring.stop(obj, "Position")
	obj.Position = home - UDim2.fromOffset(0, M.hopRise)
	Spring.target(obj, M.presets.hop.ratio, M.presets.hop.freq, { Position = home })
end

-- An idle glint on an Epic or Legendary card: a tinted band sweeps across it every
-- M.glint[rarity].every seconds (jittered so a row of cards never sweeps as one). Skipped while
-- the card is hidden or off screen, and under Reduce motion. `z` puts the band under the labels.
function Motion.glint(card: GuiObject, rarity: string, tint: Color3, z: number?)
	local spec = M.glint[rarity]
	if not spec then
		return
	end
	local band = Instance.new("Frame")
	band.Name = "Glint"
	band.Size = UDim2.fromScale(1, 1)
	band.BackgroundColor3 = tint
	band.BorderSizePixel = 0
	band.ZIndex = z or 2
	band.Visible = false
	local corner = card:FindFirstChildOfClass("UICorner")
	if corner then
		corner:Clone().Parent = band
	end
	local g = Instance.new("UIGradient")
	g.Rotation = 25
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.4, 1),
		NumberSequenceKeypoint.new(0.5, spec.peak),
		NumberSequenceKeypoint.new(0.6, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = band
	band.Parent = card
	task.spawn(function()
		task.wait(math.random() * spec.every)
		while band.Parent do
			if not Motion.reduced() and card.Visible and card.AbsoluteSize.X > 0 then
				local gui = card:FindFirstAncestorWhichIsA("LayerCollector")
				if gui and gui.Enabled then
					g.Offset = Vector2.new(-1, 0)
					band.Visible = true
					tween(g, spec.sweep, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, { Offset = Vector2.new(1, 0) })
					task.wait(spec.sweep)
					band.Visible = false
				end
			end
			task.wait(spec.every * (if Motion.lowDetail() then 2 else 1) * (0.85 + math.random() * 0.3))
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
	band.ZIndex = 2 -- under the label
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
