-- First-frame loading curtain (m4-spec 8, ui-system 4.14). Runs from ReplicatedFirst before the
-- kit has replicated, so it is self-contained, with its own copies of a few token values: the one
-- allowed exception to ui-system rule 7.4.1. It replaces Roblox's default loading screen and builds
-- the ScreenGui `Curtain` that `Ui.curtain` (src/ui/kit/Curtain.luau) adopts later.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

ReplicatedFirst:RemoveDefaultLoadingScreen()

local C = Color3.fromRGB
local PAPER, STEEL, SEAL, INK, MUTE = C(244, 236, 220), C(150, 158, 178), C(214, 48, 38), C(12, 12, 16), C(200, 200, 210)
local DISPLAY, BODY = Enum.Font.LuckiestGuy, Enum.Font.FredokaOne

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "Curtain"
gui.DisplayOrder = 100
gui.ScreenInsets = Enum.ScreenInsets.None
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local root = Instance.new("CanvasGroup")
root.Name = "Root"
root.Size = UDim2.fromScale(1, 1)
root.BackgroundColor3 = Color3.new(1, 1, 1)
root.Parent = gui
local grad = Instance.new("UIGradient")
grad.Rotation = 90
grad.Color = ColorSequence.new(C(16, 17, 26), C(6, 6, 8))
grad.Parent = root

-- Everything sits in a 1280 x 720 du stage scaled to the screen height.
local stage = Instance.new("Frame")
stage.Name = "Stage"
stage.AnchorPoint = Vector2.new(0.5, 0.5)
stage.Position = UDim2.fromScale(0.5, 0.5)
stage.Size = UDim2.fromOffset(1280, 720)
stage.BackgroundTransparency = 1
stage.Parent = root
local scale = Instance.new("UIScale")
scale.Parent = stage
local function fit()
	local cam = workspace.CurrentCamera
	local v = cam and cam.ViewportSize or Vector2.new(1280, 720)
	scale.Scale = math.clamp(math.min(v.Y / 720, v.X / 1280), 0.4, 3)
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

local function text(name: string, t: string, font: Enum.Font, size: number, color: Color3, y: number, stroke: number?)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.new(0.5, 0, 0, y)
	l.Size = UDim2.fromOffset(900, size + 10)
	l.BackgroundTransparency = 1
	l.Font = font
	l.TextSize = size
	l.TextColor3 = color
	l.Text = t
	if stroke then
		local s = Instance.new("UIStroke")
		s.Thickness = stroke
		s.Color = INK
		s.Parent = l
	end
	l.Parent = stage
	return l
end

-- The clan stroke, very faint: an open ring of 40 dabs, 420 across.
local stroke = Instance.new("Frame")
stroke.Name = "Stroke"
stroke.AnchorPoint = Vector2.new(0.5, 0.5)
stroke.Position = UDim2.new(0.5, 0, 0, 290)
stroke.Size = UDim2.fromOffset(420, 420)
stroke.BackgroundTransparency = 1
stroke.Parent = stage
for i = 1, 40 do
	local a = math.rad(60 + i * 8)
	local d = Instance.new("Frame")
	d.AnchorPoint = Vector2.new(0.5, 0.5)
	d.Position = UDim2.new(0.5, math.cos(a) * 200, 0.5, math.sin(a) * 200)
	d.Size = UDim2.fromOffset(30 - i * 0.4, 16)
	d.Rotation = math.deg(a) + 90
	d.BackgroundColor3 = PAPER
	d.BackgroundTransparency = 0.94
	d.BorderSizePixel = 0
	d.Parent = stroke
end

local title = text("Title", "SHADOW CLAN", DISPLAY, 72, PAPER, 274, 5)
local sub = text("Sub", "D E F E N S E", DISPLAY, 26, STEEL, 330, 2)
local seal = Instance.new("Frame")
seal.Name = "Seal"
seal.AnchorPoint = Vector2.new(0.5, 0.5)
seal.Position = UDim2.new(0.5, 150, 0, 330)
seal.Size = UDim2.fromOffset(56, 56)
seal.Rotation = 8
seal.BackgroundColor3 = SEAL
seal.Parent = stage
local sc = Instance.new("UICorner")
sc.CornerRadius = UDim.new(0, 10)
sc.Parent = seal
local crest = Instance.new("Frame")
crest.AnchorPoint = Vector2.new(0.5, 0.5)
crest.Position = UDim2.fromScale(0.5, 0.5)
crest.Size = UDim2.fromOffset(22, 22)
crest.Rotation = 45
crest.BackgroundColor3 = PAPER
crest.BorderSizePixel = 0
crest.Parent = seal
local sealScale = Instance.new("UIScale")
sealScale.Parent = seal

local enso = Instance.new("Frame")
enso.Name = "Enso"
enso.AnchorPoint = Vector2.new(0.5, 0.5)
enso.Position = UDim2.new(0.5, 0, 0, 490)
enso.Size = UDim2.fromOffset(56, 56)
enso.BackgroundTransparency = 1
enso.Parent = stage
for i = 1, 12 do
	local a = (i - 1) / 12 * 2 * math.pi
	local d = Instance.new("Frame")
	d.AnchorPoint = Vector2.new(0.5, 0.5)
	d.Position = UDim2.new(0.5, math.cos(a) * 22, 0.5, math.sin(a) * 22)
	d.Size = UDim2.fromOffset(7, 7)
	d.BackgroundColor3 = PAPER
	d.BackgroundTransparency = 0.15 + i * 0.06
	d.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = d
	d.Parent = enso
end
local tip = text("Tip", "", BODY, 18, MUTE, 590)
tip.Size = UDim2.fromOffset(560, 48)
tip.TextWrapped = true

-- Arriving by teleport the same picture was just on screen (SetTeleportGui): no beat, all shown.
local arriving = false
pcall(function()
	local old = game:GetService("TeleportService"):GetArrivingTeleportGui()
	arriving = old ~= nil
	-- The node row (clan-map-spec 4) was drawn by the kit; keep that picture until the curtain hides.
	local row = old and old:FindFirstChild("NodeRow", true)
	if row then
		row:Clone().Parent = stage
		for _, name in { "Enso", "Tip" } do
			local was = old:FindFirstChild(name, true)
			local mine = stage:FindFirstChild(name)
			if was and mine then
				(mine :: GuiObject).Position = (was :: GuiObject).Position
			end
		end
	end
end)
gui:SetAttribute("Arriving", arriving)

-- The beat: title in 0.25 s (fading and growing from 0.85), the seal slams from 1.8 at +1.0 s,
-- then the enso and the tip. Reduce motion (the Roblox setting; the saved one is not loaded yet):
-- the title only fades and the seal appears without the slam.
local reduced = false
pcall(function()
	reduced = game:GetService("GuiService").ReducedMotionEnabled
end)
local titleScale = Instance.new("UIScale")
titleScale.Scale = if reduced or arriving then 1 else 0.85 -- arriving: the still frame already showed it
titleScale.Parent = title
title.TextTransparency = 1
sub.TextTransparency = 1
seal.Visible = false
enso.Visible = false
tip.Visible = false
gui:SetAttribute("ShownAt", os.clock())
gui:SetAttribute("Up", true)
gui.Parent = playerGui

TweenService:Create(title, TweenInfo.new(0.25), { TextTransparency = 0 }):Play()
TweenService:Create(sub, TweenInfo.new(0.25), { TextTransparency = 0 }):Play()
TweenService:Create(titleScale, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
task.delay(0.25, function()
	title.TextTransparency, sub.TextTransparency, titleScale.Scale = 0, 0, 1 -- tweens may pause while minimized
end)
task.delay(if arriving then 0 else 1.0, function()
	seal.Visible = true
	if not reduced and not arriving then
		sealScale.Scale = 1.8
		TweenService:Create(sealScale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	task.delay(0.12, function()
		sealScale.Scale = 1
		enso.Visible = true
		tip.Visible = true
		gui:SetAttribute("SealAt", os.clock())
	end)
end)

-- The loading sting (Shared.Sounds `loading`), once, as the seal lands. Shared may still be
-- replicating this early, so it waits off the main thread; too late for the curtain, it is dropped.
task.spawn(function()
	local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local row = require(shared:WaitForChild("Sounds")).loading
	local sting = Instance.new("Sound")
	sting.Name = "LoadingSting"
	sting.SoundId = row.id
	sting.Volume = row.volume
	sting.Parent = game:GetService("SoundService")
	game:GetService("ContentProvider"):PreloadAsync({ sting })
	if not gui:GetAttribute("SealAt") then
		gui:GetAttributeChangedSignal("SealAt"):Wait()
	end
	if gui.Enabled then
		sting:Play()
		gui:SetAttribute("StingAt", os.clock())
	end
end)

-- The enso turns while the curtain is up (the kit keeps it turning after it adopts the gui).
RunService.Heartbeat:Connect(function(dt)
	if gui.Enabled then
		enso.Rotation = (enso.Rotation + dt * 180) % 360
	end
end)
