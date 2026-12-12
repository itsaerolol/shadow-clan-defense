-- Shared HUD kit: one ScreenGui, fonts, colours, small builders and toasts.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Ui = {}

local UIFolder = script.Parent.Parent:WaitForChild("UI")
local Tokens = require(UIFolder:WaitForChild("Tokens"))
local Marks = require(UIFolder:WaitForChild("Marks"))
local Layout = require(UIFolder:WaitForChild("Layout"))
local Audio = require(script.Parent.Audio)
Ui.T = Tokens
Ui.audio = Audio

-- Layout state (src/ui/Layout.luau).
Ui.viewport = Layout.viewport
Ui.input = Layout.input
Ui.forceInput = Layout.forceInput
Ui.onInput = Layout.onInput
Ui.onLayout = Layout.onLayout
Ui.compact = Layout.compact
Ui.scale = Layout.scale
Ui.reserve = Layout.reserve
Ui.inReserve = Layout.inReserve

-- Handlers scripts expose for Studio checks (DevClient): tapWorld(pos), tapScreen(pt).
Ui.hooks = {}

Ui.DISPLAY = Enum.Font.LuckiestGuy
Ui.BODY = Enum.Font.FredokaOne
Ui.WHITE = Color3.new(1, 1, 1)
Ui.INK = Color3.fromRGB(12, 12, 16)
Ui.PANEL = Color3.fromRGB(18, 18, 22)
Ui.LINE = Color3.fromRGB(70, 70, 80)
Ui.GOLD = Color3.fromRGB(255, 196, 48)
Ui.LIME = Color3.fromRGB(120, 230, 40)
Ui.RED = Color3.fromRGB(230, 40, 60)
Ui.GREY = Color3.fromRGB(120, 120, 128)
Ui.RARITY = {
	Common = Color3.fromRGB(200, 200, 205),
	Rare = Color3.fromRGB(80, 150, 255),
	Epic = Color3.fromRGB(190, 90, 255),
	Legendary = Color3.fromRGB(255, 190, 40),
}

local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
Ui.gui = gui

-- Instance builder: Ui.new("Frame", { Size = ..., Parent = ... }).
function Ui.new(class: string, props: { [string]: any }?): any
	local o = Instance.new(class)
	local parent
	for k, v in props or {} do
		if k == "Parent" then
			parent = v
		else
			(o :: any)[k] = v
		end
	end
	if o:IsA("GuiObject") and (props == nil or props.BorderSizePixel == nil) then
		(o :: any).BorderSizePixel = 0
	end
	o.Parent = parent
	return o
end

function Ui.corner(parent: Instance, r: number)
	return Ui.new("UICorner", { CornerRadius = UDim.new(0, r), Parent = parent })
end

function Ui.stroke(parent: Instance, color: Color3, thickness: number, border: boolean?)
	return Ui.new("UIStroke", {
		Color = color,
		Thickness = thickness,
		ApplyStrokeMode = if border then Enum.ApplyStrokeMode.Border else Enum.ApplyStrokeMode.Contextual,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = parent,
	})
end

function Ui.gradient(parent: Instance, a: Color3, b: Color3, rotation: number?)
	return Ui.new("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rotation or 90, Parent = parent })
end

-- Text with the chunky dark outline used everywhere in the HUD.
function Ui.text(parent: Instance, props: { [string]: any })
	local t = Ui.new("TextLabel", {
		BackgroundTransparency = 1,
		Font = Ui.BODY,
		TextColor3 = Ui.WHITE,
		TextScaled = false,
		Parent = parent,
	})
	for k, v in props do
		if k ~= "NoStroke" then
			(t :: any)[k] = v
		end
	end
	if not props.NoStroke then
		Ui.stroke(t, Ui.INK, props.TextSize and props.TextSize >= 24 and 2.5 or 1.6)
	end
	return t
end

-- Big rounded button: gradient fill, display font, presses down slightly.
function Ui.button(parent: Instance, text: string, top: Color3, bottom: Color3, props: { [string]: any }?)
	local b = Ui.new("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Ui.WHITE,
		Font = Ui.DISPLAY,
		Text = text,
		TextSize = 26,
		TextColor3 = Ui.WHITE,
		Parent = parent,
	})
	for k, v in props or {} do
		(b :: any)[k] = v
	end
	Ui.corner(b, 10)
	b:SetAttribute("Top", top)
	local g = Ui.gradient(b, top, bottom)
	g.Name = "Fill"
	Ui.stroke(b, Ui.INK, 2.5)
	local scale = Ui.new("UIScale", { Parent = b })
	b.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.06), { Scale = 0.95 }):Play()
	end)
	local function up()
		TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	b.MouseButton1Up:Connect(up)
	b.MouseLeave:Connect(up)
	-- Sound on press: the Sfx attribute names a Sounds row, default "click".
	b.Activated:Connect(function()
		Audio.play(b:GetAttribute("Sfx") or "click")
	end)
	return b
end

function Ui.setButtonColors(b: TextButton, top: Color3, bottom: Color3)
	(b:FindFirstChild("Fill") :: UIGradient).Color = ColorSequence.new(top, bottom)
end

-- Small gold coin glyph.
function Ui.coin(parent: Instance, size: number, pos: UDim2?)
	local c = Ui.new("Frame", {
		Size = UDim2.fromOffset(size, size),
		Position = pos or UDim2.new(),
		BackgroundColor3 = Ui.GOLD,
		Parent = parent,
	})
	Ui.corner(c, size)
	Ui.stroke(c, Color3.fromRGB(150, 96, 10), math.max(1, size / 10))
	Ui.new("Frame", {
		Size = UDim2.fromScale(0.5, 0.5),
		Position = UDim2.fromScale(0.25, 0.25),
		BackgroundColor3 = Color3.fromRGB(255, 226, 120),
		Parent = c,
	})
	Ui.corner(c:FindFirstChildOfClass("Frame"), size)
	return c
end

-- Shows a still copy of a unit's template, framed on its head and chest.
function Ui.portrait(parent: Instance, unitId: string, props: { [string]: any })
	local vp = Ui.new("ViewportFrame", { BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 200, 200), LightColor = Color3.new(1, 1, 1), Parent = parent })
	for k, v in props do
		(vp :: any)[k] = v
	end
	local templates = game:GetService("ReplicatedStorage"):WaitForChild("UnitTemplates")
	local model = templates:WaitForChild(unitId):Clone()
	model.Parent = vp
	local cf, size = model:GetBoundingBox()
	local focus = cf.Position + Vector3.new(0, size.Y * 0.22, 0)
	local cam = Ui.new("Camera", { FieldOfView = 30, Parent = vp })
	cam.CFrame = CFrame.lookAt(focus + Vector3.new(size.Y * 0.35, size.Y * 0.08, -size.Y * 1.55), focus)
	vp.CurrentCamera = cam
	return vp
end

-- Toasts (ui-system 2.5): strips 420 x 32 under the top bar, hard left edge with a 4 du spine,
-- right 30% fades to clear. Newest on top, at most 4, 2.9 s each. Kinds: error, info, reward, team.
local toastList = Ui.new("Frame", {
	Name = "Toasts",
	Size = UDim2.fromOffset(420, 200),
	Position = UDim2.new(0.5, 0, 0, 74),
	AnchorPoint = Vector2.new(0.5, 0),
	BackgroundTransparency = 1,
	ZIndex = 20,
	Parent = gui,
})
Ui.new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = toastList })
local toastOrder = 0

-- Moves the toast stack down while the vote card or boss bar shows (y 134), back to y 74.
function Ui.setToastOffset(y: number)
	TweenService:Create(toastList, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, y) }):Play()
end

function Ui.toast(message: string, kind: string?)
	if kind == nil or kind == "error" then
		Audio.play("invalid")
	end
	toastOrder += 1
	local color = Tokens.toast[kind or "error"] or Tokens.toast.error
	local strip = Ui.new("Frame", {
		Name = kind or "error",
		Size = UDim2.fromOffset(420, 32),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.3,
		LayoutOrder = -toastOrder,
		Parent = toastList,
	})
	Ui.corner(strip, 6)
	Ui.new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.7, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = strip,
	})
	Ui.new("Frame", { Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.35), Parent = strip })
	local t = Ui.text(strip, { Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(16, 0), Text = message, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
	-- In: slide down 8 du plus fade, 0.12 s.
	local pad = Ui.new("UIPadding", { PaddingTop = UDim.new(0, -8), Parent = strip })
	strip.BackgroundTransparency = 1
	t.TextTransparency = 1
	TweenService:Create(pad, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { PaddingTop = UDim.new(0, 0) }):Play()
	TweenService:Create(strip, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.3 }):Play()
	TweenService:Create(t, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 0 }):Play()
	task.delay(2.6, function()
		if not strip.Parent then
			return
		end
		TweenService:Create(strip, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(t, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		for _, d in strip:GetDescendants() do
			if d:IsA("UIStroke") then
				TweenService:Create(d, TweenInfo.new(0.3), { Transparency = 1 }):Play()
			elseif d:IsA("Frame") then
				TweenService:Create(d, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			end
		end
		task.wait(0.3)
		strip:Destroy()
	end)
	local frames = {}
	for _, c in toastList:GetChildren() do
		if c:IsA("Frame") then
			table.insert(frames, c)
		end
	end
	table.sort(frames, function(x, y)
		return x.LayoutOrder < y.LayoutOrder
	end)
	for i = 5, #frames do
		frames[i]:Destroy()
	end
end

-- Draws a mark from src/ui/Marks.luau: a Frame `size` du square holding the shapes.
-- bg is the colour used for cut-outs (holes, slits). Default INK.
function Ui.mark(parent: Instance, name: string, size: number, color: Color3, props: { [string]: any }?, bg: Color3?)
	local holder = Ui.new("Frame", { Name = name .. "Mark", Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Parent = parent })
	for k, v in props or {} do
		(holder :: any)[k] = v
	end
	local k = 1 / 24
	for i, sh in Marks.shapes[name] or {} do
		local f = Ui.new("Frame", {
			Name = tostring(i),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromScale(sh.w * k, sh.h * k),
			Position = UDim2.fromScale((sh.x + sh.w / 2) * k, (sh.y + sh.h / 2) * k),
			Rotation = sh.rot or 0,
			BackgroundColor3 = if sh.cut then (bg or Tokens.color.INK) else color,
			ZIndex = if sh.cut then 2 else 1,
			Parent = holder,
		})
		f:SetAttribute("Cut", sh.cut == true)
		if sh.kind == "circle" or sh.r == "full" then
			Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = f })
		elseif sh.r and sh.r > 0 then
			Ui.new("UICorner", { CornerRadius = UDim.new(sh.r / math.min(sh.w, sh.h), 0), Parent = f })
		end
	end
	return holder
end

-- Recolours a mark made by Ui.mark (cut-outs keep their colour).
function Ui.tintMark(holder: Instance, color: Color3)
	for _, f in holder:GetChildren() do
		if f:IsA("Frame") and not f:GetAttribute("Cut") then
			f.BackgroundColor3 = color
		end
	end
end

-- Element disc: INK circle holding the element mark in its bright colour.
function Ui.elementDisc(parent: Instance, element: string, size: number, props: { [string]: any }?)
	local disc = Ui.new("Frame", { Name = "ElementDisc", Size = UDim2.fromOffset(size, size), BackgroundColor3 = Tokens.color.INK, Parent = parent })
	for k, v in props or {} do
		(disc :: any)[k] = v
	end
	Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = disc })
	local e = Tokens.element[element]
	if e then
		Ui.new("UIStroke", { Color = e.bright, Thickness = 1, Parent = disc })
		local m = Ui.mark(disc, element, math.floor(size * 0.72), e.bright, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
		})
	end
	return disc
end

-- Dashed white ring on the ground (range preview). Returns the model; move it with PivotTo.
function Ui.rangeRing(radius: number, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "RangeRing"
	local n = math.max(24, math.floor(radius * 2.4))
	for i = 1, n do
		local a = (i / n) * math.pi * 2
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Material = Enum.Material.Neon
		p.Color = Ui.WHITE
		p.Size = Vector3.new(0.35, 0.08, radius * math.pi * 2 / n * 0.55)
		p.CFrame = CFrame.new(math.cos(a) * radius, 0.15, math.sin(a) * radius) * CFrame.Angles(0, -a, 0)
		p.Parent = m
	end
	m.WorldPivot = CFrame.new()
	m.Parent = parent
	return m
end

function Ui.tintRing(m: Model, color: Color3)
	for _, p in m:GetChildren() do
		(p :: BasePart).Color = color
	end
end

-- Fits a fixed-size layout to small screens.
function Ui.fit(target: GuiObject, w: number, h: number)
	local scale = Ui.new("UIScale", { Parent = target })
	local cam = workspace.CurrentCamera
	local function update()
		local v = cam.ViewportSize
		scale.Scale = math.min(1, v.X / w, v.Y / h)
	end
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	update()
	return scale
end

return Ui
