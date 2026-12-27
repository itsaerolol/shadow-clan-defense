-- Shared HUD kit: one ScreenGui, fonts, colours, small builders and toasts.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Ui = {}

local UIFolder = script.Parent.Parent.Parent:WaitForChild("UI")
local Tokens = require(UIFolder:WaitForChild("Tokens"))
local Marks = require(UIFolder:WaitForChild("Marks"))
local Layout = require(UIFolder:WaitForChild("Layout"))
local Audio = require(script.Parent.Audio)
local Motion = require(script.Parent.Motion)
local UiAssets = require(game:GetService("ReplicatedStorage").Shared.UiAssets)
local Oath = require(game:GetService("ReplicatedStorage").Shared.Oath)
Ui.assets = UiAssets
Ui.T = Tokens
Ui.motion = Motion
Ui.audio = Audio

-- Layout state (src/ui/Layout.luau).
Ui.viewport = Layout.viewport
Ui.input = Layout.input
Ui.forceInput = Layout.forceInput
Ui.forceViewport = Layout.forceViewport -- Studio checks only (DevClient pixels, DevMission pixels)
Ui.onInput = Layout.onInput
Ui.onLayout = Layout.onLayout
Ui.compact = Layout.compact
Ui.scale = Layout.scale
Ui.reserve = Layout.reserve
Ui.inReserve = Layout.inReserve

-- HUD state shared between scripts: placing (a ghost is out), panel (a match side panel is open:
-- a ninja's or a gate's), manage (the ninja's), modal (a panel covers the scene), flagging (the
-- rally flag waits for a tap on a road).
Ui.state = { placing = false, panel = false, manage = false, modal = false, flagging = false }
local stateListeners = {}
function Ui.setState(key: string, value: any)
	if Ui.state[key] == value then
		return
	end
	Ui.state[key] = value
	for _, fn in stateListeners do
		task.spawn(fn, key, value)
	end
end
function Ui.onState(fn)
	table.insert(stateListeners, fn)
end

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

-- Layers (ui-system 7.2). Each is a ScreenGui with one root Frame sized 1/s of the screen
-- and a UIScale of s, so children use screen fractions for scale and du for offset.
local LAYERS = {
	Hud = { order = 10, insets = Enum.ScreenInsets.CoreUISafeInsets },
	Topbar = { order = 11, insets = Enum.ScreenInsets.TopbarSafeInsets },
	Backdrop = { order = 19, insets = Enum.ScreenInsets.None },
	Panels = { order = 20, insets = Enum.ScreenInsets.CoreUISafeInsets },
	Overlay = { order = 30, insets = Enum.ScreenInsets.CoreUISafeInsets },
	Curtain = { order = 100, insets = Enum.ScreenInsets.None },
}
local screens: { [string]: ScreenGui } = {}
local roots: { [string]: Frame } = {}

-- A layer for one scene (m4-spec 3.4) is its own ScreenGui with the same order, enabled only while
-- the local player's `Scene` attribute is that scene. Shared layers (no scene) always show.
local function screen(name: string, scene: string?): ScreenGui
	local key = if scene then `{name}.{scene}` else name
	if screens[key] then
		return screens[key]
	end
	local def = assert(LAYERS[name], `no layer {name}`)
	local g = Instance.new("ScreenGui")
	if scene then
		local lp = Players.LocalPlayer
		local function follow()
			g.Enabled = lp:GetAttribute("Scene") == scene
		end
		follow()
		lp:GetAttributeChangedSignal("Scene"):Connect(follow)
	end
	screens[key] = g
	g.Name = if scene then name .. scene else name
	g.ResetOnSpawn = false
	g.ScreenInsets = def.insets
	g.DisplayOrder = def.order
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return g
end

-- The ScreenGui of a layer. M2 code still builds straight on Ui.gui (the Hud layer) with Ui.fit.
function Ui.screen(name: string, scene: string?): ScreenGui
	return screen(name, scene)
end

-- Root Frame of a layer, scaled by s. With a scene, the layer shows only in that scene.
function Ui.layer(name: string, scene: string?): Frame
	local key = if scene then `{name}.{scene}` else name
	if roots[key] then
		return roots[key]
	end
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	local scale = Instance.new("UIScale")
	scale.Parent = root
	local function update()
		local s = Layout.scale()
		scale.Scale = s
		root.Size = UDim2.fromScale(1 / s, 1 / s)
	end
	update()
	Layout.onLayout(update)
	root.Parent = screen(name, scene)
	roots[key] = root
	return root
end

local gui = screen("Hud")
Ui.gui = gui

-- Applies a placement set { anchor: Vector2?, pos: UDim2?, size: UDim2? } for the current
-- layout (compact or regular) and again on every layout change. One set means both.
function Ui.place(obj: GuiObject, regular, compact)
	local function apply()
		local set = if Layout.compact() and compact then compact else regular
		if set.anchor then
			obj.AnchorPoint = set.anchor
		end
		if set.pos then
			obj.Position = set.pos
		end
		if set.size then
			obj.Size = set.size
		end
	end
	apply()
	Layout.onLayout(apply)
end

-- World billboards follow s: a UIScale on the gui and its Size grown to match (m3-spec 2.8, 2.10).
-- `w`, `h` are the du size. Disconnects when the gui is destroyed.
function Ui.billboardScale(gui: BillboardGui, w: number, h: number)
	local scale = Instance.new("UIScale")
	scale.Parent = gui
	local function apply()
		local s = Layout.scale()
		scale.Scale = s
		gui.Size = UDim2.fromOffset(w * s, h * s)
	end
	apply()
	local c = Layout.onLayout(apply)
	gui.Destroying:Connect(function()
		c.Disconnect()
	end)
end

-- Hit numbers on screen at once: 8 compact, 12 regular (m3-spec 2.10).
function Ui.maxHitNumbers(): number
	local n = require(game:GetService("ReplicatedStorage").Shared.Config).PERF.hitNumbers
	return if Layout.compact() then n.compact else n.regular
end

-- Reduce motion: the session setting (S4) or the Roblox setting.
Ui.prefs = { reduceMotion = nil :: boolean? }
function Ui.reducedMotion(): boolean
	if Ui.prefs.reduceMotion ~= nil then
		return Ui.prefs.reduceMotion
	end
	local ok, v = pcall(function()
		return game:GetService("GuiService").ReducedMotionEnabled
	end)
	return ok and v == true
end
Motion.reduced = Ui.reducedMotion
Motion.lowDetail = function(): boolean
	return require(script.Parent.Prefs).get("lowDetail") == true
end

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

-- One thin brass ring per Oath round a crest, up to Oath.MAX_RINGS (m7-spec 6.1). Round seals
-- grow outward and this returns how far past the seal's edge they reach. A square plate crest
-- passes its `corner` and gets them inside, returning 0.
function Ui.oathRings(crest: GuiObject, oaths: number, corner: number?): number
	for _, c in crest:GetChildren() do
		if c.Name == "OathRing" then
			c:Destroy()
		end
	end
	local n = math.clamp(oaths, 0, Oath.MAX_RINGS)
	for i = 1, n do
		local grow = if corner then -4 * i else 2 + 4 * i
		local ring = Ui.new("Frame", { Name = "OathRing", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, grow, 1, grow), BackgroundTransparency = 1, Parent = crest })
		Ui.new("UICorner", { CornerRadius = if corner then UDim.new(0, math.max(3, corner - i)) else UDim.new(1, 0), Parent = ring })
		Ui.stroke(ring, Tokens.color.BRASS, 1, true)
	end
	return if corner or n == 0 then 0 else 2 + 2 * n
end

function Ui.gradient(parent: Instance, a: Color3, b: Color3, rotation: number?)
	return Ui.new("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rotation or 90, Parent = parent })
end

-- ── Painted art (UI5). Every call leaves the code drawn look in place until there is an image. ──
-- An ImageLabel filling `parent`, or nil while the name has no id. Frames are 9-sliced.
function Ui.art(parent: Instance, name: string, props: { [string]: any }?): ImageLabel?
	local image = UiAssets.image(name)
	if not image then
		return nil
	end
	local label = Ui.new("ImageLabel", { Name = "Art", BackgroundTransparency = 1, Image = image, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Fit })
	local slice = UiAssets.slice(name)
	if slice then
		label.ScaleType = Enum.ScaleType.Slice
		label.SliceCenter = slice
		label.SliceScale = 0.3
	end
	for k, v in props or {} do
		(label :: any)[k] = v
	end
	label.Parent = parent
	return label
end

-- Calls hide(true) once the image is on screen, so a slow or refused upload never leaves a hole.
function Ui.swap(label: ImageLabel, hide: (boolean) -> ())
	local function apply()
		hide(label.IsLoaded)
	end
	apply()
	label:GetPropertyChangedSignal("IsLoaded"):Connect(apply)
	task.spawn(function()
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync({ label })
		end)
		apply()
	end)
end

-- A faint pattern behind a surface's content (UI6). "seigaiha": waves along the foot, for a parent
-- that clips. "asanoha": the hemp leaf's lines. Drawn with a few frames until there is an image.
function Ui.pattern(parent: Instance, kind: string, color: Color3, transparency: number, zindex: number?): Frame
	local holder = Ui.new("Frame", { Name = "Pattern", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = zindex or 0, Parent = parent })
	if kind == "seigaiha" then
		for _, p in { { 0, 1.02 }, { 0.5, 1.02 }, { 1, 1.02 }, { 0.25, 0.8 }, { 0.75, 0.8 } } do
			local ring = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromScale(0.46, 0.46), BackgroundTransparency = 1, Parent = holder })
			Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = ring })
			Ui.stroke(ring, color, 1.5, true).Transparency = transparency
		end
	else
		for _, turn in { 0, 60, 120 } do
			Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.86, 0, 0, 1), Rotation = turn, BackgroundColor3 = color, BackgroundTransparency = transparency, Parent = holder })
		end
	end
	local drawn = holder:GetChildren()
	local label = Ui.art(holder, `pattern_{kind}`, { ImageColor3 = color, ImageTransparency = transparency, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(48, if kind == "seigaiha" then 48 else 42) })
	if label then
		Ui.swap(label, function(loaded)
			for _, c in drawn do
				if c:IsA("GuiObject") then
					c.Visible = not loaded
				end
			end
		end)
	end
	return holder
end

-- A painted icon in place of a coloured seal and its mark.
function Ui.sealArt(seal: GuiObject, name: string)
	local shapes = {}
	for _, c in seal:GetChildren() do
		if c:IsA("Frame") then
			table.insert(shapes, c)
		end
	end
	local label = Ui.art(seal, name, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.3, 1.3), ZIndex = 3 })
	if label then
		Ui.swap(label, function(loaded)
			seal.BackgroundTransparency = if loaded then 1 else 0
			for _, f in shapes do
				f.Visible = not loaded
			end
		end)
	end
end

-- A painted panel body in place of a flat fill and its border lines.
function Ui.panelArt(frame: GuiObject, name: string)
	local label = Ui.art(frame, name, { ZIndex = 0 })
	if not label then
		return
	end
	local fill = frame.BackgroundTransparency
	Ui.swap(label, function(loaded)
		frame.BackgroundTransparency = if loaded then 1 else fill
		for _, c in frame:GetChildren() do
			if c:IsA("UIStroke") then
				c.Enabled = not loaded
			end
		end
	end)
end

-- A painted icon keeps its own colours. A muted mark (not owned, uncovered) darkens it.
local function artTint(color: Color3): Color3
	local _, s, v = color:ToHSV()
	if s < 0.25 and v < 0.75 then
		return color:Lerp(Color3.new(1, 1, 1), 0.35)
	end
	return Color3.new(1, 1, 1)
end

-- Paints a mark made of frames with its image, hiding the frames once it loads.
function Ui.markArt(holder: Instance, name: string, color: Color3)
	local shapes = {}
	for _, c in holder:GetChildren() do
		if c:IsA("Frame") then
			table.insert(shapes, c)
		end
	end
	local label = Ui.art(holder, name, { ImageColor3 = artTint(color), ZIndex = 3 })
	if label then
		Ui.swap(label, function(loaded)
			for _, f in shapes do
				f.Visible = not loaded
			end
		end)
	end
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

-- The lacquer gloss: a light band over the top half, then the two fill colours.
-- The quiet styles (ink, indigo, paper) only shine softly: no hard band, no gloss image.
local function soft(top: Color3): string?
	for _, name in { "ink", "inkOff", "indigo", "indigoOff", "paper", "paperOff" } do
		if Tokens.button[name][1] == top then
			return name
		end
	end
	return nil
end

local function gloss(top: Color3, bottom: Color3): ColorSequence
	if soft(top) then
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, top:Lerp(Color3.new(1, 1, 1), 0.22)),
			ColorSequenceKeypoint.new(0.6, top),
			ColorSequenceKeypoint.new(1, bottom),
		})
	end
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, top:Lerp(Color3.new(1, 1, 1), 0.34)),
		ColorSequenceKeypoint.new(0.47, top:Lerp(Color3.new(1, 1, 1), 0.08)),
		ColorSequenceKeypoint.new(0.5, top:Lerp(bottom, 0.55)),
		ColorSequenceKeypoint.new(1, bottom),
	})
end

-- A clear child that draws a border stroke `inset` du inside its parent and follows its corner.
local function rim(parent: GuiObject, inset: number, color: Color3, thickness: number, transparency: number?): Frame
	local f = Ui.new("Frame", {
		Name = "Rim",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(inset, inset),
		Size = UDim2.new(1, -2 * inset, 1, -2 * inset),
		ZIndex = 1,
		Parent = parent,
	})
	local own = parent:FindFirstChildOfClass("UICorner")
	if own then
		local c = Ui.corner(f, 0)
		local function follow()
			local r = own.CornerRadius
			c.CornerRadius = UDim.new(r.Scale, math.max(0, r.Offset - inset))
		end
		follow()
		own:GetPropertyChangedSignal("CornerRadius"):Connect(follow)
	end
	local stroke = Ui.stroke(f, color, thickness, true)
	stroke.Transparency = transparency or 0
	return f
end

-- A button's gradient would tint its own text, so the text is drawn by a white child label that
-- mirrors the button. Callers keep writing b.Text, b.TextSize and b.TextColor3.
local MIRRORED = { "Text", "FontFace", "TextSize", "TextColor3", "TextScaled", "TextWrapped", "RichText", "TextXAlignment", "TextYAlignment", "TextTruncate", "LineHeight" }
local function face(b: TextButton)
	local label = Ui.new("TextLabel", { Name = "Face", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = b })
	for _, prop in MIRRORED do
		(label :: any)[prop] = (b :: any)[prop]
		b:GetPropertyChangedSignal(prop):Connect(function()
			(label :: any)[prop] = (b :: any)[prop]
		end)
	end
	Ui.stroke(label, Ui.INK, 2.5)
	b.TextTransparency = 1
end

-- What a style changes besides the fill: the gloss image and, on paper, the words.
local function finish(b: TextButton, top: Color3)
	local style = soft(top)
	local shine = b:FindFirstChild("Gloss")
	if shine and shine:IsA("ImageLabel") then
		shine.ImageTransparency = if style then 1 else 0 -- the image is the hard band
		shine:SetAttribute("Rest", shine.ImageTransparency)
	end
	local paper = style == "paper" or style == "paperOff"
	if paper then
		b.TextColor3 = if style == "paper" then Tokens.paperText.on else Tokens.paperText.off
		b:SetAttribute("Paper", true)
	elseif b:GetAttribute("Paper") then
		b.TextColor3 = Ui.WHITE
		b:SetAttribute("Paper", nil)
	end
	local words = b:FindFirstChild("Face")
	local outline = words and words:FindFirstChildOfClass("UIStroke")
	if outline then
		outline.Enabled = not paper
	end
end

-- Big rounded button: lacquer gloss fill, ink edge, gold inner line, springs back on release.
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
	local g = Ui.new("UIGradient", { Name = "Fill", Color = gloss(top, bottom), Rotation = 90, Parent = b })
	g.Name = "Fill"
	rim(b, 0, Ui.INK, 2.5)
	rim(b, 3, Tokens.color.BRASS, 1, 0.35)
	Ui.art(b, "gloss_band", { Name = "Gloss", Size = UDim2.new(1, -8, 0.45, 0), Position = UDim2.fromOffset(4, 3), ZIndex = 2 })
	face(b)
	finish(b, top)
	Motion.press(b)
	-- Sound on press: the Sfx attribute names a Sounds row, default "click".
	b.Activated:Connect(function()
		Audio.play(b:GetAttribute("Sfx") or "click")
	end)
	return b
end

function Ui.setButtonColors(b: TextButton, top: Color3, bottom: Color3)
	(b:FindFirstChild("Fill") :: UIGradient).Color = gloss(top, bottom)
	finish(b, top)
end

-- Fades a small icon built by Ui.coin, painted or drawn.
function Ui.dim(icon: GuiObject, dim: boolean)
	local all = icon:GetDescendants()
	table.insert(all, icon)
	for _, o in all do
		local prop = if o:IsA("ImageLabel") then "ImageTransparency" elseif o:IsA("UIStroke") then "Transparency" elseif o:IsA("GuiObject") then "BackgroundTransparency" else nil
		-- A part at 1 is one the painted image has replaced: leave it.
		if prop and (o :: any)[prop] ~= 1 then
			local rest = o:GetAttribute("Rest") or (o :: any)[prop]
			o:SetAttribute("Rest", rest)
			;(o :: any)[prop] = if dim then 1 - (1 - rest) * 0.5 else rest
		end
	end
end

-- A button that cannot be used now: fill, rims and gloss fade together, so it reads as dimmed.
-- The words on it are the caller's to fade.
function Ui.dimButton(b: TextButton, dim: boolean)
	b.BackgroundTransparency = if dim then 0.5 else 0
	for _, c in b:GetChildren() do
		if c.Name == "Rim" then
			local s = c:FindFirstChildOfClass("UIStroke")
			if s then
				local rest = s:GetAttribute("Rest") or s.Transparency
				s:SetAttribute("Rest", rest)
				s.Transparency = if dim then 1 - (1 - rest) * 0.3 else rest
			end
		elseif c.Name == "Gloss" then
			local rest = c:GetAttribute("Rest") or 0
			;(c :: ImageLabel).ImageTransparency = if dim then math.max(rest, 0.7) else rest
		end
	end
end

-- A slow light sweep for the one main action on a screen.
function Ui.shine(b: GuiObject)
	Motion.shine(b)
end

-- Idle glint on an Epic or Legendary unit card; nothing for other rarities. `z` sits the band
-- under the card's labels.
function Ui.glint(card: GuiObject, rarity: string, z: number?)
	if rarity == "Legendary" then
		Motion.glint(card, rarity, Color3.fromRGB(255, 236, 170), z)
	elseif rarity == "Epic" then
		Motion.glint(card, rarity, Color3.fromRGB(236, 214, 255), z)
	end
end

-- A portrait reacting: a little jump that springs home (the `hop` preset).
function Ui.hop(portrait: GuiObject?)
	if portrait then
		Motion.hop(portrait)
	end
end

-- Lacquer plate: the black panel body with a brass inner rim and a coloured outline.
function Ui.plate(frame: GuiObject, radius: number?, outline: Color3?)
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	Ui.corner(frame, radius or 14)
	Ui.new("UIGradient", { Color = ColorSequence.new(Tokens.color.PANEL_HI, Tokens.color.PANEL_LO), Rotation = 90, Parent = frame })
	rim(frame, 0, outline or Tokens.color.LINE, 2)
	rim(frame, 5, Tokens.color.BRASS, 1, 0.55)
end

-- A vermilion hanko seal: a square stamp with a paper line inside it, pressed slightly crooked.
function Ui.hanko(parent: Instance, size: number, mark: string?): Frame
	local seal = Ui.new("Frame", { Name = "Hanko", Size = UDim2.fromOffset(size, size), BackgroundColor3 = Tokens.color.SEAL, Rotation = -5, ZIndex = 3, Parent = parent })
	Ui.corner(seal, math.floor(size * 0.18))
	rim(seal, 0, Ui.INK, 2)
	rim(seal, 3, Tokens.color.PAPER, 1.5, 0.25)
	if mark then
		local m = Ui.mark(seal, mark, math.floor(size * 0.62), Tokens.color.PAPER, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 3 }, Tokens.color.SEAL)
		m.ZIndex = 3
	end
	return seal
end

-- Header plate (U2 default): a lacquer plaque that hangs over the panel's top left corner, in the
-- panel's colour, with a hanko seal and the title. `art` paints a belt icon over the seal. Returns
-- the plate and its title label. Ui.headerFit sizes it to the panel's title row.
function Ui.header(sheet: GuiObject, title: string, colors: { Color3 }?, mark: string?, art: string?): (Frame, TextLabel)
	local c = colors or Tokens.header.default
	local plate = Ui.new("Frame", { Name = "Header", Position = UDim2.fromOffset(-6, -6), Size = UDim2.fromOffset(250, 52), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 4, Parent = sheet })
	Ui.corner(plate, 8)
	Ui.new("UIGradient", { Color = gloss(c[1], c[2]), Rotation = 90, Parent = plate })
	rim(plate, 0, Ui.INK, 2.5)
	rim(plate, 3, Tokens.color.BRASS, 1, 0.3)
	local kind = "slate"
	for key, pair in Tokens.header do
		if pair == c and key ~= "default" then
			kind = key
		end
	end
	local plaque = Ui.art(plate, `header_{kind}`, { ZIndex = 1 })
	if plaque then
		Ui.swap(plaque, function(loaded)
			plate.BackgroundTransparency = if loaded then 1 else 0
		end)
	end
	local seal = Ui.hanko(plate, 40, mark)
	if art then
		Ui.sealArt(seal, art)
	end
	local label = Ui.text(plate, { Name = "Title", Text = title, Font = Ui.DISPLAY, TextSize = 26, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 })
	Ui.new("UITextSizeConstraint", { MaxTextSize = 26, MinTextSize = 14, Parent = label })
	Ui.headerFit(plate, 250, false)
	return plate, label
end

-- The tabs in a panel's title row: short pills in one dark track, centred on the card. The button
-- behind each pill stays 56 du tall (44 px on a phone), so the short look costs no touch size.
Ui.TAB_Y = 17 -- top of the pills; the track starts under the panel art's gold line
Ui.TAB_H = 28
Ui.TAB_HIT_Y = Ui.TAB_Y + Ui.TAB_H / 2 - 28 -- where the buttons go

function Ui.tabTrack(sheet: GuiObject): Frame
	local track = Ui.new("Frame", { Name = "TabTrack", BackgroundColor3 = Ui.INK, ZIndex = 3, Parent = sheet })
	Ui.corner(track, 9)
	Ui.stroke(track, Tokens.color.BRASS, 1.5, true)
	return track
end

-- `width` du of tabs starting at x.
function Ui.fitTrack(track: Frame, x: number, width: number)
	track.Position, track.Size = UDim2.fromOffset(x - 3, Ui.TAB_Y - 3), UDim2.fromOffset(width + 6, Ui.TAB_H + 6)
end

function Ui.tabButton(sheet: GuiObject, name: string, text: string): (TextButton, TextLabel)
	local b = Ui.new("TextButton", { Name = name, Text = text, TextTransparency = 1, BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 4, Parent = sheet })
	local pill = Ui.new("TextLabel", { Name = "Pill", Text = text, Font = Ui.DISPLAY, TextScaled = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, Ui.TAB_H), ZIndex = 4, Parent = b })
	Ui.corner(pill, 6)
	Ui.new("UITextSizeConstraint", { MaxTextSize = 16, MinTextSize = 10, Parent = pill })
	Ui.new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), Parent = pill })
	b:GetPropertyChangedSignal("Text"):Connect(function()
		pill.Text = b.Text
	end)
	Ui.motion.press(b)
	return b, pill
end

-- Paper when picked, indigo when not.
function Ui.tabStyle(b: TextButton, on: boolean)
	local pill = b:FindFirstChild("Pill") :: TextLabel
	pill.BackgroundColor3 = if on then Tokens.color.PAPER else Tokens.button.indigoOff[1]
	pill.TextColor3 = if on then Tokens.color.INK else Tokens.color.PAPER
end

-- A row that scrolls sideways once its cells no longer fit, for anything whose count comes from
-- data. Cells keep their own size and are ordered by LayoutOrder. `align` holds while they all
-- fit; past that the row starts at the left, so no cell is out of reach. Place it with
-- `fitStrip`, which leaves 3 du round the cells so their outlines are not clipped.
local STRIP_PAD = 3
function Ui.strip(parent: Instance, gap: number, align: Enum.HorizontalAlignment?, props: { [string]: any }?): ScrollingFrame
	local f = Ui.new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Tokens.color.BRASS,
		Parent = parent,
	})
	for k, v in props or {} do
		(f :: any)[k] = v
	end
	local edge = UDim.new(0, STRIP_PAD)
	Ui.new("UIPadding", { PaddingLeft = edge, PaddingRight = edge, Parent = f })
	local list = Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = align or Enum.HorizontalAlignment.Left, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, gap), Parent = f })
	-- Only a row that overflows takes drags, so it never swallows its parent's scroll.
	local function fit()
		local fits = list.AbsoluteContentSize.X <= f.AbsoluteWindowSize.X - 2 * STRIP_PAD * Layout.scale() + 1
		f.ScrollingEnabled = not fits
		if align then
			list.HorizontalAlignment = if fits then align else Enum.HorizontalAlignment.Left
		end
	end
	list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	f:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(fit)
	return f
end

-- Puts a strip where a fixed row of `w` x `h` cells at (x, y) would be.
function Ui.fitStrip(f: ScrollingFrame, x: number, y: number, w: number, h: number)
	f.Position = UDim2.fromOffset(x - STRIP_PAD, y - STRIP_PAD)
	f.Size = UDim2.fromOffset(w + 2 * STRIP_PAD, h + 2 * STRIP_PAD)
end

-- For a name that can run long: it shrinks from its TextSize down to `min`, then ends in dots.
function Ui.fitName(label: any, min: number?): any
	local limit = Ui.new("UITextSizeConstraint", { MaxTextSize = label.TextSize, MinTextSize = math.min(min or 11, label.TextSize), Parent = label })
	label.TextScaled = true
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label:GetPropertyChangedSignal("TextSize"):Connect(function()
		limit.MaxTextSize = label.TextSize
	end)
	return label
end

-- `width` du of the panel's title row, lower in compact. The title shrinks rather than clips.
-- Compact does not hang over the sheet's top: a phone's sheet sits 2 px under the safe edge.
function Ui.headerFit(plate: Frame, width: number, compact: boolean)
	local h, size = if compact then 46 else 52, if compact then 32 else 40
	plate.Size, plate.Position = UDim2.fromOffset(width, h), UDim2.fromOffset(-6, if compact then 0 else -6)
	local seal = plate:FindFirstChild("Hanko") :: Frame
	seal.Size, seal.Position = UDim2.fromOffset(size, size), UDim2.fromOffset(8, (h - size) / 2)
	local label = plate:FindFirstChild("Title") :: TextLabel
	label.Size, label.Position = UDim2.new(1, -(size + 22), 0, h - 14), UDim2.fromOffset(size + 16, 7)
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint
	limit.MaxTextSize = if compact then 22 else 26
end

-- The close button: a seal stamp with an ink X that presses in like a stamp. 56 du square.
function Ui.seal(parent: Instance, props: { [string]: any }?): TextButton
	local b = Ui.new("TextButton", { Name = "Close", AutoButtonColor = false, BackgroundTransparency = 1, Text = "", Size = UDim2.fromOffset(56, 56), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), ZIndex = 5, Parent = parent })
	for k, v in props or {} do
		(b :: any)[k] = v
	end
	local seal = Ui.hanko(b, 46)
	seal.AnchorPoint = Vector2.new(0.5, 0.5)
	seal.Position = UDim2.fromScale(0.5, 0.5)
	Ui.mark(seal, "Close", 30, Ui.INK, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 3 }, Tokens.color.SEAL)
	local art = Ui.art(b, "close_seal", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(50, 50), ZIndex = 4 })
	if art then
		Ui.swap(art, function(loaded)
			seal.Visible = not loaded
		end)
	end
	Motion.press(b)
	b.Activated:Connect(function()
		Audio.play(b:GetAttribute("Sfx") or "click")
	end)
	return b
end

-- Small gold coin glyph. `art` picks the painted image (the match coin by default).
function Ui.coin(parent: Instance, size: number, pos: UDim2?, art: string?)
	local c = Ui.new("Frame", {
		Size = UDim2.fromOffset(size, size),
		Position = pos or UDim2.new(),
		BackgroundColor3 = Ui.GOLD,
		Parent = parent,
	})
	Ui.corner(c, size)
	local edge = Ui.stroke(c, Color3.fromRGB(150, 96, 10), math.max(1, size / 10))
	local shine = Ui.new("Frame", {
		Size = UDim2.fromScale(0.5, 0.5),
		Position = UDim2.fromScale(0.25, 0.25),
		BackgroundColor3 = Color3.fromRGB(255, 226, 120),
		Parent = c,
	})
	Ui.corner(shine, size)
	local label = Ui.art(c, art or "coin", { ZIndex = 2 })
	if label then
		Ui.swap(label, function(loaded)
			c.BackgroundTransparency = if loaded then 1 else 0
			edge.Enabled, shine.Visible = not loaded, not loaded
		end)
	end
	return c
end

function Ui.koban(parent: Instance, size: number, pos: UDim2?)
	return Ui.coin(parent, size, pos, "koban")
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
-- Toasts live on the Overlay layer (du). Regular: y 74, or 134 under the vote card and boss
-- bar, up to 4. Compact: y 20, up to 2 (m3-spec 2.4).
local toastList = Ui.new("Frame", {
	Name = "Toasts",
	Size = UDim2.fromOffset(420, 200),
	Position = UDim2.new(0.5, 0, 0, 74),
	AnchorPoint = Vector2.new(0.5, 0),
	BackgroundTransparency = 1,
	ZIndex = 20,
	Parent = Ui.layer("Overlay"),
})
local toastY = 74
local function toastMax(): number
	local n = require(game:GetService("ReplicatedStorage").Shared.Config).UI.toasts
	return if Layout.compact() then n.compact else n.regular
end
local function toastPos(): UDim2
	return UDim2.new(0.5, 0, 0, if Layout.compact() then 20 else toastY)
end
Ui.place(toastList, { size = UDim2.fromOffset(420, 4 * 36) }, { size = UDim2.fromOffset(420, 2 * 36) })
Layout.onLayout(function()
	toastList.Position = toastPos()
end)
Ui.new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = toastList })
local toastOrder = 0

-- Moves the toast stack down while the vote card or boss bar shows (y 134), back to y 74.
function Ui.setToastOffset(y: number)
	toastY = y
	TweenService:Create(toastList, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = toastPos() }):Play()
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
	for i = toastMax() + 1, #frames do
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
	if UiAssets.marks[name] then
		Ui.markArt(holder, UiAssets.marks[name], color)
	end
	return holder
end

-- Recolours a mark made by Ui.mark (cut-outs keep their colour).
function Ui.tintMark(holder: Instance, color: Color3)
	for _, f in holder:GetChildren() do
		if f:IsA("Frame") and not f:GetAttribute("Cut") then
			f.BackgroundColor3 = color
		elseif f:IsA("ImageLabel") then
			f.ImageColor3 = artTint(color)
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

-- ── Panels that open over the game (ui-v2 sections 2.9 and 5) ─────────────
local Lighting = game:GetService("Lighting")
local motionConfig = require(game:GetService("ReplicatedStorage").Shared.Config).UI_MOTION
local modals: { [string]: { scene: string, noBlur: boolean } } = {} -- [key] = what it covers
local blur: BlurEffect? = nil
local blurTween: Tween? = nil
local function applyModal()
	local scene = Players.LocalPlayer:GetAttribute("Scene")
	local on, blurred = false, false
	for _, x in modals do
		on = on or x.scene == scene
		blurred = blurred or (x.scene == scene and not x.noBlur)
	end
	if blurred and not blur then
		local b = Instance.new("BlurEffect")
		b.Name = "PanelBlur"
		b.Size = 0
		b.Parent = Lighting
		blur = b
	end
	if blur then
		if blurTween then
			blurTween:Cancel()
		end
		local t = TweenService:Create(blur, TweenInfo.new(motionConfig.blurTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = if blurred then motionConfig.blur else 0 })
		blurTween = t
		t:Play()
	end
	Ui.setState("modal", on)
end
Players.LocalPlayer:GetAttributeChangedSignal("Scene"):Connect(applyModal)

-- A panel that covers its scene: the world blurs (unless `noBlur`) and the bottom HUD steps aside
-- (state "modal").
function Ui.modal(key: string, scene: string, on: boolean, noBlur: boolean?)
	modals[key] = if on then { scene = scene, noBlur = noBlur == true } else nil
	applyModal()
end

export type PanelOptions = {
	backdrop: GuiObject?, -- the shade behind the panel
	scene: string?, -- set for a panel that covers the scene (blur, HUD hidden)
	home: UDim2?, -- the panel's resting position; it rises to it
	render: (() -> ())?, -- redraws the panel before it shows
}
local panelOptions = {} :: any -- [panel] = its options; ordinary, not weak (see Motion). Panels stay.

function Ui.panelOpen(sheet: GuiObject): boolean
	return sheet:GetAttribute("Open") == true
end

-- The panel fades in, grows from 0.92 and rises on `morph`. Reduce motion: the fade alone.
function Ui.showPanel(sheet: GuiObject, options: PanelOptions?)
	local o: PanelOptions = options or {}
	panelOptions[sheet] = o
	local shown = Ui.panelOpen(sheet) and sheet.Visible
	sheet:SetAttribute("Open", true)
	if not shown then
		Motion.restore(sheet)
		if o.backdrop then
			Motion.restore(o.backdrop)
		end
	end
	if o.render then
		o.render()
	end
	if shown then
		return
	end
	Audio.play("panelOpen")
	if o.scene then
		Ui.modal(sheet.Name, o.scene, true)
	end
	if o.backdrop then
		Motion.open(o.backdrop, nil, 1) -- size stays 1; `open` also calls off a pending close
	end
	sheet.Visible = false -- so it starts from the small size even half way through a close
	if o.home then
		sheet.Position = if Ui.reducedMotion() then o.home else o.home + UDim2.fromOffset(0, motionConfig.panelRise)
		if not Ui.reducedMotion() then
			Motion.to(sheet, "morph", { Position = o.home })
		end
	end
	Motion.open(sheet, "morph")
end

-- 180 ms out. `panelOpen` is false at once; the frames hide when the fade ends.
function Ui.hidePanel(sheet: GuiObject)
	local o: PanelOptions = panelOptions[sheet] or {}
	local shown = Ui.panelOpen(sheet) and sheet.Visible
	sheet:SetAttribute("Open", false)
	if o.scene then
		Ui.modal(sheet.Name, o.scene, false)
	end
	if not shown then
		sheet.Visible = false
		if o.backdrop then
			o.backdrop.Visible = false
		end
		return
	end
	Audio.play("panelClose")
	if o.backdrop then
		Motion.close(o.backdrop, nil, nil, true)
	end
	Motion.close(sheet)
end

-- Tiles (or rows) of a panel that has just opened arrive one after another.
function Ui.arrive(items: { GuiObject }, rows: boolean?)
	if Ui.reducedMotion() then
		return -- the panel's own fade is all
	end
	table.sort(items, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	Motion.stagger(items, if rows then motionConfig.rowFrom else nil, motionConfig.tileDelay)
end

-- Height in du for a compact panel on this layer: what the safe area allows, at most `full`. A
-- 667 x 375 phone leaves about 332 du under its insets, less than the 396 the panels are drawn at.
function Ui.panelHeight(layer: GuiObject, full: number): number
	local room = if layer.AbsoluteSize.Y > 1 then math.floor(layer.AbsoluteSize.Y / Ui.scale()) - 4 else full
	return math.clamp(room, 320, full)
end

-- AbsoluteSize as it will be once no motion scale is still growing it (Studio checks).
function Ui.restingSize(obj: GuiObject): Vector2
	local k = 1
	local o: Instance? = obj
	while o and o:IsA("GuiObject") do
		local m = o:FindFirstChild("Motion")
		k *= if m and m:IsA("UIScale") then m.Scale else 1
		o = o.Parent
	end
	return obj.AbsoluteSize / k
end

-- A match sheet: the dark rounded panel with a thin line, used by the manage panel.
function Ui.sheet(parent: Instance, props: { [string]: any }): Frame
	local s = Ui.new("Frame", { BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.08, Parent = parent })
	for k, v in props do
		(s :: any)[k] = v
	end
	Ui.corner(s, 12)
	Ui.stroke(s, Ui.LINE, 2, true)
	return s
end

-- Close seal: a 56 du clear hit box (44 px at s 0.8) with a 34 du round mark. It sits outside the
-- CanvasGroup so it is not clipped.
function Ui.closeSeal(parent: Instance): TextButton
	local b = Ui.new("TextButton", {
		Name = "Close",
		Size = UDim2.fromOffset(56, 56),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 5,
		Parent = parent,
	})
	local mark = Ui.new("Frame", { Size = UDim2.fromOffset(34, 34), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Ui.WHITE, ZIndex = 5, Parent = b })
	Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = mark })
	Ui.gradient(mark, Ui.RED, Color3.fromRGB(170, 20, 40))
	Ui.stroke(mark, Ui.INK, 2.5)
	Ui.text(mark, { Size = UDim2.fromScale(1, 1), Text = "X", Font = Ui.DISPLAY, TextSize = 20, ZIndex = 6 })
	local art = Ui.art(b, "close_seal", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40), ZIndex = 7 })
	if art then
		Ui.swap(art, function(loaded)
			mark.Visible = not loaded
		end)
	end
	Motion.press(b)
	b.Activated:Connect(function()
		Audio.play("click")
	end)
	return b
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

-- The loading curtain (m4-spec 8): adopts the first-frame ScreenGui from ReplicatedFirst.
Ui.curtain = require(UIFolder:WaitForChild("kit"):WaitForChild("Curtain"))
Ui.curtain.reduced = Ui.reducedMotion

return Ui
