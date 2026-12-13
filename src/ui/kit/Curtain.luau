-- Ui.curtain (m4-spec 8, ui-system 4.14): adopts the first-frame `Curtain` ScreenGui and shows
-- it for every change of place. Minimum show time 1.2 s so the seal beat lands. After 20 s the
-- tip says "Still travelling..."; after 45 s a RETURN TO HOLD button appears (onEscape).
-- The beat (ui-system 3): an ink slash covers the screen (0.3 s Quad In), the title fades and
-- grows from 0.85 (0.25 s Quad Out), the seal slams from 1.8 at +1.0 s (0.12 s Back Out), then
-- the enso and the tip. Going down, the slash uncovers the world (0.3 s Quad Out). With Reduce
-- motion the curtain cross-fades in 0.2 s and nothing slides, grows or slams.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Curtain = {}
-- Ui sets this to its own probe, which also reads the Settings toggle.
Curtain.reduced = function(): boolean
	local ok, v = pcall(function()
		return game:GetService("GuiService").ReducedMotionEnabled
	end)
	return ok and v == true
end
Curtain.MIN = Config.TRAVEL.curtainMin
Curtain.STILL = Config.TRAVEL.curtainStill
Curtain.ESCAPE = Config.TRAVEL.curtainEscape
Curtain.onEscape = nil :: (() -> ())?
Curtain.log = {} :: { any } -- { event, t, shownFor? } for T14
Curtain.strings = { still = "Still travelling...", escape = "RETURN TO HOLD" }

local gui: ScreenGui? = nil
local parts: any = {}
local token = 0
local hiding = false

local function find(name: string): any
	return gui and gui:FindFirstChild(name, true)
end

local INK = Color3.fromRGB(12, 12, 16)
local SLASH_FROM, SLASH_TO = -1.3, 2.3 -- band centre, in screen widths, off either side

local function tween(obj: Instance, seconds: number, style: Enum.EasingStyle, direction: Enum.EasingDirection, goals: { [string]: any })
	TweenService:Create(obj, TweenInfo.new(seconds, style, direction), goals):Play()
end

-- The ink slash: a tilted band wider than the screen, feathered at both ends like a dry brush.
local function makeSlash(g: ScreenGui): Frame
	local band = Instance.new("Frame")
	band.Name = "Slash"
	band.AnchorPoint = Vector2.new(0.5, 0.5)
	band.Position = UDim2.fromScale(SLASH_FROM, 0.5)
	band.Size = UDim2.fromScale(1.8, 2.6)
	band.Rotation = -12
	band.BackgroundColor3 = INK
	band.BorderSizePixel = 0
	band.ZIndex = 10
	band.Visible = false
	local grad = Instance.new("UIGradient")
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.03, 0.35),
		NumberSequenceKeypoint.new(0.08, 0),
		NumberSequenceKeypoint.new(0.92, 0),
		NumberSequenceKeypoint.new(0.97, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	grad.Parent = band
	band.Parent = g
	return band
end

local function scaleOf(obj: Instance): UIScale
	local s = obj:FindFirstChildOfClass("UIScale")
	if not s then
		s = Instance.new("UIScale")
		s.Parent = obj
	end
	return s :: UIScale
end

function Curtain.adopt(): ScreenGui?
	if gui then
		return gui
	end
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = pg:WaitForChild("Curtain", 10) :: ScreenGui?
	if not gui then
		return nil
	end
	parts = { root = find("Root"), title = find("Title"), sub = find("Sub"), seal = find("Seal"), enso = find("Enso"), tip = find("Tip") }
	parts.slash = makeSlash(gui :: ScreenGui)
	parts.titleScale = scaleOf(parts.title)
	parts.sealScale = scaleOf(parts.seal)
	-- The escape button lives in the kit (the first-frame script does not need it).
	local esc = Instance.new("TextButton")
	esc.Name = "Escape"
	esc.AnchorPoint = Vector2.new(0.5, 0.5)
	esc.Position = UDim2.new(0.5, 0, 0, 660)
	esc.Size = UDim2.fromOffset(260, 56)
	esc.BackgroundColor3 = Color3.fromRGB(62, 68, 88)
	esc.Font = Enum.Font.LuckiestGuy
	esc.TextSize = 22
	esc.TextColor3 = Color3.new(1, 1, 1)
	esc.Text = Curtain.strings.escape
	esc.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = esc
	esc.Parent = find("Stage")
	esc.Activated:Connect(function()
		esc.Visible = false
		if Curtain.onEscape then
			Curtain.onEscape()
		end
	end)
	parts.escape = esc
	table.insert(Curtain.log, { event = "show", t = gui:GetAttribute("ShownAt") or os.clock(), first = true })
	Curtain._watch(token)
	return gui
end

function Curtain.isUp(): boolean
	return gui ~= nil and gui.Enabled and gui:GetAttribute("Up") == true
end

function Curtain.setTip(t: string)
	if parts.tip then
		parts.tip.Text = t
	end
end

-- Long-wait text and escape for the curtain shown at `tk`.
function Curtain._watch(tk: number)
	local shownAt = gui and gui:GetAttribute("ShownAt") or os.clock()
	task.spawn(function()
		while tk == token and Curtain.isUp() do
			local up = os.clock() - shownAt
			if up >= Curtain.STILL and parts.tip then
				parts.tip.Text = Curtain.strings.still
			end
			if up >= Curtain.ESCAPE and parts.escape then
				parts.escape.Visible = true
			end
			task.wait(0.5)
		end
	end)
end

-- Show (again). The beat replays: slash in, title, seal slam at +1.0 s, enso and tip.
function Curtain.show(tip: string?)
	if not Curtain.adopt() or not gui then
		return
	end
	token += 1
	hiding = false
	local tk = token
	local now = os.clock()
	local reduced = Curtain.reduced()
	gui:SetAttribute("ShownAt", now)
	gui:SetAttribute("Up", true)
	gui.Enabled = true
	parts.escape.Visible = false
	local row = find("NodeRow")
	if row then
		row:Destroy()
	end
	place(ENSO_Y, "Enso")
	place(TIP_Y, "Tip")
	if tip then
		Curtain.setTip(tip)
	end
	parts.seal.Visible = false
	parts.enso.Visible = false
	parts.tip.Visible = false
	parts.title.TextTransparency, parts.sub.TextTransparency = 1, 1
	parts.titleScale.Scale = if reduced then 1 else 0.85
	table.insert(Curtain.log, { event = "show", t = now })
	local function title()
		if tk ~= token then
			return
		end
		tween(parts.title, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { TextTransparency = 0 })
		tween(parts.sub, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { TextTransparency = 0 })
		tween(parts.titleScale, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Scale = 1 })
		task.delay(0.25, function() -- tweens may pause while minimized
			if tk == token then
				parts.title.TextTransparency, parts.sub.TextTransparency, parts.titleScale.Scale = 0, 0, 1
			end
		end)
	end
	if reduced then
		parts.slash.Visible = false
		parts.root.GroupTransparency = 1
		tween(parts.root, 0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, { GroupTransparency = 0 })
		task.delay(0.2, function()
			if tk == token then
				parts.root.GroupTransparency = 0
			end
		end)
		title()
	else
		-- The world stays in view until the slash has covered it, then the curtain is under it.
		parts.root.GroupTransparency = 1
		parts.slash.Position = UDim2.fromScale(SLASH_FROM, 0.5)
		parts.slash.Visible = true
		tween(parts.slash, 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Position = UDim2.fromScale(0.5, 0.5) })
		task.delay(0.3, function()
			if tk ~= token then
				return
			end
			parts.root.GroupTransparency = 0
			parts.slash.Visible = false
			title()
		end)
	end
	task.delay(1.0, function()
		if tk ~= token then
			return
		end
		parts.seal.Visible = true
		if not reduced then
			parts.sealScale.Scale = 1.8
			tween(parts.sealScale, 0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1 })
		end
		task.delay(0.12, function()
			if tk ~= token then
				return
			end
			parts.sealScale.Scale = 1
			parts.enso.Visible = true
			parts.tip.Visible = true
			gui:SetAttribute("SealAt", os.clock())
		end)
	end)
	Curtain._watch(tk)
end

local ENSO_Y, TIP_Y = 490, 590 -- du on the 720 stage; a compact screen moves them down for the row

local function place(y: number, name: string)
	local x = find(name)
	if x then
		(x :: GuiObject).Position = UDim2.new(0.5, 0, 0, y)
	end
end

-- The words of the node row and their ink edge, faded together.
local function words(row: Instance, shown: number, seconds: number)
	local text = row:FindFirstChild("Text", true) :: TextLabel?
	if not text then
		return
	end
	local stroke = text:FindFirstChildOfClass("UIStroke")
	if seconds > 0 then
		tween(text, seconds, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, { TextTransparency = 1 - shown })
		if stroke then
			tween(stroke, seconds, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, { Transparency = 1 - shown })
		end
	else
		text.TextTransparency = 1 - shown
		if stroke then
			stroke.Transparency = 1 - shown
		end
	end
end

-- The node row (clan-map-spec 4): the place being loaded. CurtainCtl builds it ("Plate" with a
-- UIScale, and "Text"); it sits on the stage, so the slash covers it. Call after `show`.
function Curtain.setRow(row: GuiObject, compact: boolean?)
	local stage = find("Stage")
	if not stage then
		row:Destroy()
		return
	end
	row.Name = "NodeRow"
	row.Visible = false
	row.Parent = stage
	place(if compact then 504 else ENSO_Y, "Enso")
	place(if compact then 605 else TIP_Y, "Tip")
	words(row, 0, 0)
	local tk = token
	local reduced = Curtain.reduced()
	-- 0.2 s after the slash has covered the screen.
	task.delay(if reduced then 0.2 else 0.5, function()
		if tk ~= token or not row.Parent then
			return
		end
		row.Visible = true
		words(row, 1, 0.18)
		local plate = row:FindFirstChild("Plate", true)
		local scale = plate and plate:FindFirstChildOfClass("UIScale")
		if scale and not reduced then
			scale.Scale = 1.8
			tween(scale, 0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1 })
		end
		task.delay(0.2, function() -- tweens may pause while minimized
			if tk == token and row.Parent then
				words(row, 1, 0)
				if scale then
					scale.Scale = 1
				end
			end
		end)
	end)
end

-- A copy of the curtain as it looks once the beat has landed, for TeleportService's still frame
-- (scripts in a teleport gui do not run, so it must not be caught mid slash).
function Curtain.still(): ScreenGui?
	if not gui then
		return nil
	end
	local c = gui:Clone()
	local root = c:FindFirstChild("Root") :: CanvasGroup?
	if root then
		root.GroupTransparency = 0
	end
	for _, name in { "Slash", "Escape" } do
		local x = c:FindFirstChild(name, true)
		if x then
			(x :: GuiObject).Visible = false
		end
	end
	for _, name in { "Title", "Sub" } do
		local x = c:FindFirstChild(name, true)
		if x then
			(x :: TextLabel).TextTransparency = 0
			local s = x:FindFirstChildOfClass("UIScale")
			if s then
				s.Scale = 1
			end
		end
	end
	local row = c:FindFirstChild("NodeRow", true) :: GuiObject?
	if row then
		row.Visible = true
		words(row, 1, 0)
		local plate = row:FindFirstChild("Plate", true)
		local scale = plate and plate:FindFirstChildOfClass("UIScale")
		if scale then
			scale.Scale = 1
		end
	end
	for _, name in { "Seal", "Enso", "Tip" } do
		local x = c:FindFirstChild(name, true)
		if x then
			(x :: GuiObject).Visible = true
			local s = x:FindFirstChildOfClass("UIScale")
			if s then
				s.Scale = 1
			end
		end
	end
	return c
end

-- Hide once it has been up at least MIN seconds. The slash uncovers the world in 0.3 s (a
-- cross-fade of 0.2 s with Reduce motion).
function Curtain.hide()
	if not gui or not Curtain.isUp() or hiding then
		return
	end
	hiding = true
	local tk = token
	local shownAt = gui:GetAttribute("ShownAt") or 0
	local wait = Curtain.MIN - (os.clock() - shownAt)
	if wait > 0 then
		task.wait(wait)
	end
	if tk ~= token then
		return
	end
	local g = gui :: ScreenGui
	if Curtain.reduced() then
		parts.slash.Visible = false
		tween(parts.root, 0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, { GroupTransparency = 1 })
		task.wait(0.2)
	else
		-- Closes cut (ui-system 3 rules): the slash is over the screen at once, then leaves.
		parts.slash.Position = UDim2.fromScale(0.5, 0.5)
		parts.slash.Visible = true
		parts.root.GroupTransparency = 1
		tween(parts.slash, 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Position = UDim2.fromScale(SLASH_TO, 0.5) })
		task.wait(0.3)
	end
	if tk ~= token then
		return
	end
	parts.slash.Visible = false
	parts.slash.Position = UDim2.fromScale(SLASH_FROM, 0.5)
	g:SetAttribute("Up", false)
	g.Enabled = false
	hiding = false
	table.insert(Curtain.log, { event = "hide", t = os.clock(), shownFor = os.clock() - shownAt, sealed = g:GetAttribute("SealAt") ~= nil and g:GetAttribute("SealAt") >= shownAt })
end

return Curtain
