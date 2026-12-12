-- Oni health bars (ui-system 2.8): element disc 14 at the left end, always shown.
-- The bar shows after the first hit: Gaki and Kakeri 64 x 8, Dozan and bosses 88 x 10.
-- A small slow mark shows while the oni is slowed. Reads Hp, MaxHp, Element, Type, Slowed.
local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Ui)
local T = Ui.T

local LARGE = { dozan = true, boss = true }

local function attach(model: Model)
	local head = model:WaitForChild("Head", 5) :: BasePart?
	if not head then
		return
	end
	local large = LARGE[model:GetAttribute("Type") or ""] == true
	local w, h = if large then 88 else 64, if large then 10 else 8
	local disc = 14
	local gui = Instance.new("BillboardGui")
	gui.Name = "OniBar"
	gui.Size = UDim2.fromOffset(disc + 4 + w + 16, disc)
	gui.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y / 2 + 1.6, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 140
	gui.AlwaysOnTop = false
	gui.Adornee = head
	Ui.billboardScale(gui, disc + 4 + w + 16, disc)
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
	local slow = Ui.mark(gui, "Slow", 12, T.element.Water.bright, {
		Position = UDim2.new(0, disc + 4 + w + 3, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		Visible = false,
	})
	gui.Parent = model

	local function refresh()
		local hp, max = model:GetAttribute("Hp") or 1, model:GetAttribute("MaxHp") or 1
		if hp < max then
			track.Visible = true
		end
		TweenService:Create(fill, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(math.clamp(hp / max, 0, 1), 1) }):Play()
		slow.Visible = model:GetAttribute("Slowed") == true
	end
	model:GetAttributeChangedSignal("Hp"):Connect(refresh)
	-- A dead oni stays a moment for its death effect (Dying); its bar goes at once.
	model:GetAttributeChangedSignal("Dying"):Connect(function()
		gui.Enabled = false
	end)
	model:GetAttributeChangedSignal("Slowed"):Connect(refresh)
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
