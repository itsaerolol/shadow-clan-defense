-- Gate bars, pad labels and gate effects (m2-spec §12, ui-system 2.8).
-- Bar: billboard 120 x 14 over each gate with the fill, "HP / max" and fortify level pips.
-- Shown while below full HP or while the player is within Config.GATE_BAR_RADIUS studs. A broken gate shows no bar.
-- Pad labels: fortify pad shows its title, level "2/5" and coins left; the rebuild pad its coins left.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Ui)
local MapData = require(ReplicatedStorage.Shared.MapData)
local Config = require(ReplicatedStorage.Shared.Config)
local T = Ui.T
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local LEVELS = MapData.gate.levels

local views = {} -- [gateId] = { model, bar, fill, text, pips, fortifyLabel, rebuildLabel }

local function healthFill(frac: number)
	if frac > 0.5 then
		return T.health.healthy
	elseif frac > 0.25 then
		return T.health.hurt
	end
	return T.health.critical
end

local function padLabel(pad: BasePart, title: string)
	local gui = Ui.new("BillboardGui", {
		Name = "PadLabel",
		Size = UDim2.fromOffset(150, 58),
		StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 90,
		Adornee = pad,
		Parent = pad,
	})
	local t = Ui.text(gui, { Name = "Title", Font = T.font.display, TextSize = 18, TextColor3 = T.color.PAPER, Size = UDim2.new(1, 0, 0, 20), Text = title })
	Ui.billboardScale(gui, 150, 58)
	local level = Ui.text(gui, { Name = "Level", TextSize = 14, TextColor3 = T.color.MUTE, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 20) })
	local row = Ui.new("Frame", { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 35), BackgroundTransparency = 1, Parent = gui })
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), Parent = row })
	Ui.coin(row, 16)
	local cost = Ui.text(row, { Name = "Cost", Font = T.font.display, TextSize = 20, TextColor3 = T.color.GOLD, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 22) })
	return { gui = gui, title = t, level = level, cost = cost }
end

local function build(model: Model)
	if not model:GetAttribute("GateId") then
		model:GetAttributeChangedSignal("GateId"):Wait()
	end
	local id = model:GetAttribute("GateId")
	if views[id] then
		return
	end
	local wall = model:WaitForChild("Standing"):WaitForChild("Wall") :: BasePart
	local bar = Ui.new("BillboardGui", {
		Name = "GateBar",
		Size = UDim2.fromOffset(150, 30),
		StudsOffsetWorldSpace = Vector3.new(0, 7.5, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 220,
		Adornee = wall,
		Parent = model,
	})
	local track = Ui.new("Frame", { Size = UDim2.fromOffset(120, 14), Position = UDim2.fromOffset(16, 8), BackgroundColor3 = T.color.INK, Parent = bar })
	Ui.corner(track, 4)
	Ui.stroke(track, T.color.INK, 2, true)
	local fill = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.color.WHITE, Parent = track })
	Ui.corner(fill, 4)
	local grad = Ui.gradient(fill, T.health.healthy[1], T.health.healthy[2])
	Ui.billboardScale(bar, 150, 30)
	local text = Ui.text(track, { TextSize = 14, Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	Ui.mark(bar, "Gate", 14, T.color.STEEL, { Position = UDim2.fromOffset(0, 8) })
	local pips = Ui.new("Frame", { Size = UDim2.fromOffset(120, 6), Position = UDim2.fromOffset(16, 0), BackgroundTransparency = 1, Parent = bar })
	Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 4), Parent = pips })
	local pipList = {}
	for i = 1, LEVELS do
		local p = Ui.new("Frame", { Size = UDim2.fromOffset(6, 6), Rotation = 45, BackgroundColor3 = T.color.STEEL_DK, LayoutOrder = i, Parent = pips })
		Ui.corner(p, 1)
		pipList[i] = p
	end
	local v = {
		model = model,
		wall = wall,
		bar = bar,
		fill = fill,
		grad = grad,
		text = text,
		pips = pipList,
		fortify = padLabel(model:WaitForChild("FortifyPad") :: BasePart, "FORTIFY"),
		rebuild = padLabel(model:WaitForChild("RebuildPad") :: BasePart, "REBUILD"),
	}
	views[id] = v

	local function refresh()
		local hp, max = model:GetAttribute("Hp") or 0, model:GetAttribute("Max") or 1
		local level = model:GetAttribute("Level") or 0
		local broken = model:GetAttribute("Broken") == true
		local frac = math.clamp(hp / max, 0, 1)
		TweenService:Create(fill, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(frac, 1) }):Play()
		local c = healthFill(frac)
		grad.Color = ColorSequence.new(c[1], c[2])
		text.Text = `{hp} / {max}`
		for i, p in pipList do
			p.BackgroundColor3 = if i <= level then T.color.GOLD else T.color.STEEL_DK
		end
		local repair = model:GetAttribute("Repair") == true
		v.fortify.gui.Enabled = not broken
		v.fortify.title.Text = if repair then "REPAIR" else "FORTIFY"
		v.fortify.level.Text = if repair then `{v.model:GetAttribute("GateName")} . max level` else `{v.model:GetAttribute("GateName")} . level {level}/{LEVELS}`
		v.fortify.cost.Text = tostring((model:GetAttribute("Price") or 0) - (model:GetAttribute("Paid") or 0))
		v.rebuild.gui.Enabled = broken
		v.rebuild.level.Text = v.model:GetAttribute("GateName") or ""
		v.rebuild.cost.Text = tostring((model:GetAttribute("RebuildPrice") or 0) - (model:GetAttribute("RebuildPaid") or 0))
	end
	model.AttributeChanged:Connect(refresh)
	refresh()
end

local function flash(id: string, color: Color3, time: number)
	local v = views[id]
	if not v then
		return
	end
	local h = Instance.new("Highlight")
	h.FillColor = color
	h.FillTransparency = 0.3
	h.OutlineTransparency = 1
	h.Adornee = v.model:FindFirstChild("Standing")
	h.Parent = v.model
	TweenService:Create(h, TweenInfo.new(time), { FillTransparency = 1 }):Play()
	task.delay(time + 0.05, function()
		h:Destroy()
	end)
end

-- Bar visibility: below full HP, or the player within Config.GATE_BAR_RADIUS studs. Never on a broken gate.
RunService.Heartbeat:Connect(function()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	for _, v in views do
		local broken = v.model:GetAttribute("Broken") == true
		local hurt = (v.model:GetAttribute("Hp") or 0) < (v.model:GetAttribute("Max") or 0)
		local near = root ~= nil and (root.Position - v.wall.Position).Magnitude <= Config.GATE_BAR_RADIUS
		v.bar.Enabled = not broken and (hurt or near)
	end
end)

remotes:WaitForChild("GateHit").OnClientEvent:Connect(function(id)
	flash(id, Color3.fromRGB(255, 60, 60), 0.3)
end)
remotes:WaitForChild("Fortified").OnClientEvent:Connect(function(id)
	flash(id, Color3.fromRGB(110, 255, 120), 0.6)
end)
remotes:WaitForChild("GateRebuilt").OnClientEvent:Connect(function(id)
	flash(id, Color3.fromRGB(244, 236, 220), 0.6)
end)
remotes:WaitForChild("GateBroken").OnClientEvent:Connect(function(id)
	-- A burst of planks thrown from where the wall stood.
	local v = views[id]
	if not v then
		return
	end
	local at = v.wall.Position
	for i = 1, 8 do
		local p = Instance.new("Part")
		p.Size = Vector3.new(1.6, 0.3, 0.6)
		p.Color = Color3.fromRGB(120, 84, 52)
		p.Material = Enum.Material.WoodPlanks
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CFrame = CFrame.new(at + Vector3.new(math.random(-3, 3), math.random(0, 4), math.random(-1, 1))) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		p.AssemblyLinearVelocity = Vector3.new(math.random(-14, 14), math.random(10, 22), math.random(-14, 14))
		p.Parent = workspace:FindFirstChild("Fx") or workspace
		task.delay(1.2 + i * 0.05, function()
			p:Destroy()
		end)
	end
end)

local function watch(match: Instance)
	local folder = match:WaitForChild("Gates")
	folder.ChildAdded:Connect(function(m)
		task.spawn(build, m)
	end)
	for _, m in folder:GetChildren() do
		task.spawn(build, m)
	end
end
watch(workspace:WaitForChild("Match"))
