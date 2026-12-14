-- Far ninjas wear the cheap build (shared/FarBuild): the R15 body and small cloth are hidden on
-- this client only and six blocks stand in. Near ninjas are never touched. Config.FAR_UNITS holds
-- the numbers; Low detail brings the switch closer and allows fewer full builds.
-- Attribute `Far` (client side) is set on a swapped ninja, so Pose leaves it still.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local FarBuild = require(ReplicatedStorage.Shared.FarBuild)
local Prefs = require(script.Parent.Parent.Core.Prefs)

local CFG = Config.FAR_UNITS
local player = Players.LocalPlayer

type Swap = {
	far: boolean,
	hidden: { [Instance]: number }, -- part or decal -> its own transparency
	tails: { BasePart }, -- hidden cloth taken out of the sway runner
	blocks: { BasePart }?,
}

local units: { [Model]: Swap } = {}
local folder: Folder? = nil

local function blockFolder(): Folder
	local f = folder
	if not f or not f.Parent then
		f = Instance.new("Folder")
		f.Name = "FarUnits"
		f.Parent = workspace
		folder = f
	end
	return f :: Folder
end

local function longest(p: BasePart): number
	return math.max(p.Size.X, p.Size.Y, p.Size.Z)
end

-- Six blocks in the pose the rig holds now. Units do not walk, so they are anchored and never move.
local function build(model: Model): { BasePart }
	local out = {}
	for _, row in FarBuild.BLOCKS do
		local found = {}
		for _, name in row.from do
			local p = model:FindFirstChild(name)
			if p and p:IsA("BasePart") then
				table.insert(found, p)
			end
		end
		if #found == 0 then
			continue
		end
		local first = found[1]
		local size, at = first.Size, first.CFrame
		local color = first.Color
		local cover = row.cover and model:FindFirstChild(row.cover)
		if cover and cover:IsA("BasePart") then
			size, at, color = cover.Size * 0.9, cover.CFrame, cover.Color
		elseif #found > 1 then
			local mid, tall = Vector3.zero, 0
			for _, p in found do
				mid += p.Position
				tall += p.Size.Y
			end
			size = Vector3.new(size.X, tall, size.Z)
			at = first.CFrame.Rotation + mid / #found
		end
		local b = Instance.new("Part")
		b.Name = row.name
		b.Size = size
		b.CFrame = at
		b.Color = color
		b.Material = Enum.Material.SmoothPlastic
		b.Anchored = true
		b.CanCollide, b.CanQuery, b.CanTouch = false, false, false
		b.CastShadow = false
		table.insert(out, b)
	end
	return out
end

-- The unit ring Fx draws (its part stays as the tap target).
local function ring(model: Model, on: boolean)
	for _, c in model:GetChildren() do
		if c.Name == "Ring" then
			local gui = c:FindFirstChild("UnitRing")
			if gui and gui:IsA("SurfaceGui") then
				gui.Enabled = on
			end
		end
	end
end

local function hide(s: Swap, inst: Instance)
	local x = inst :: any
	if x.Transparency < 1 then
		s.hidden[inst] = x.Transparency
		x.Transparency = 1
	end
end

local function makeFar(model: Model, s: Swap)
	s.blocks = s.blocks or build(model) -- before hiding, so the pose is read off the live rig
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and not FarBuild.keeps(d.Name, longest(d), d:GetAttribute("TierPiece") == true) then
			hide(s, d)
			for _, c in d:GetChildren() do
				if c:IsA("Decal") then
					hide(s, c)
				end
			end
			if CollectionService:HasTag(d, "Sway") then
				CollectionService:RemoveTag(d, "Sway") -- its sway budget goes to ninjas you can see
				table.insert(s.tails, d)
			end
		end
	end
	for _, b in s.blocks :: { BasePart } do
		b.Parent = blockFolder()
	end
	s.far = true
	model:SetAttribute("Far", true)
	if not CFG.ring then
		ring(model, false)
	end
end

local function makeNear(model: Model, s: Swap)
	for inst, was in s.hidden do
		(inst :: any).Transparency = was
	end
	table.clear(s.hidden)
	for _, part in s.tails do
		if part.Parent then
			CollectionService:AddTag(part, "Sway")
		end
	end
	table.clear(s.tails)
	for _, b in s.blocks or {} do
		b.Parent = nil
	end
	s.far = false
	model:SetAttribute("Far", nil)
	ring(model, true)
end

local function forget(model: Model)
	local s = units[model]
	if s then
		units[model] = nil
		for _, b in s.blocks or {} do
			b:Destroy()
		end
	end
end

local function watch(model: Instance)
	if not model:IsA("Model") or units[model] then
		return
	end
	local s: Swap = { far = false, hidden = {}, tails = {}, blocks = nil }
	units[model] = s
	model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then
			forget(model)
		end
	end)
	model:GetAttributeChangedSignal("Sold"):Connect(function()
		if model:GetAttribute("Sold") and s.far then
			makeNear(model, s) -- the sell puff fades the real rig
		end
	end)
	-- A moving ninja throws with the real rig, and the anchored blocks of the old spot are no use.
	model:GetAttributeChangedSignal("Moving"):Connect(function()
		if s.far then
			makeNear(model, s)
		end
		for _, b in s.blocks or {} do
			b:Destroy()
		end
		s.blocks = nil
	end)
end

local function bind(match: Instance)
	local towers = match:WaitForChild("Towers", 20)
	if not towers then
		return
	end
	towers.ChildAdded:Connect(watch)
	for _, m in towers:GetChildren() do
		watch(m)
	end
end

local match = workspace:FindFirstChild("Match")
if match then
	task.spawn(bind, match)
end
workspace.ChildAdded:Connect(function(c)
	if c.Name == "Match" then
		task.spawn(bind, c)
	end
end)

local function step()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local off = not CFG.enabled or player:GetAttribute("DevNoFar") == true
	local models, items = {}, {}
	local watched, shown = 0, 0
	local view = cam.ViewportSize
	local aspect = view.X / math.max(view.Y, 1)
	for model, s in units do
		watched += 1
		-- Wait until the whole rig is here, and leave a unit that is being sold.
		if model:FindFirstChild("UpperTorso") and not model:GetAttribute("Sold") then
			local at = model:GetPivot().Position
			local seen = FarBuild.inView(cam.CFrame, cam.FieldOfView, aspect, at, CFG.viewReach)
			if seen then
				shown += 1
			end
			table.insert(models, model)
			table.insert(items, {
				dist = (at - cam.CFrame.Position).Magnitude,
				far = s.far,
				picked = model:GetAttribute("Picked") == true or model:GetAttribute("Moving") ~= nil,
				seen = seen,
			})
		end
	end
	-- For farPerf: how many the loop sees and how many are ready, set before anything can fail.
	script:SetAttribute("Watched", watched)
	script:SetAttribute("Ready", #models)
	script:SetAttribute("Seen", shown)
	local most = player:GetAttribute("DevFarFull") -- farSweep tries caps without a rebuild
	local far = if off then {} else FarBuild.choose(items, Prefs.get("lowDetail") == true, most)
	-- The swaps a check can afford go to ninjas on screen first.
	local swaps, count = 0, 0
	for _, pass in { true, false } do
		for i, model in models do
			local s = units[model]
			local want = far[i] == true
			if items[i].seen == pass and want ~= s.far and (swaps < CFG.maxSwaps or items[i].picked or off) then
				swaps += 1
				if want then
					makeFar(model, s)
				else
					makeNear(model, s)
				end
			end
		end
	end
	for _, model in models do
		local s = units[model]
		if s.far then
			count += 1
			if not CFG.ring then
				ring(model, false) -- Fx makes the ring after the placement flash
			end
		end
	end
	script:SetAttribute("Far", count)
	script:SetAttribute("Full", #models - count)
	local drawn = 0 -- full and on screen: the ones that cost
	for i, model in models do
		if items[i].seen and not units[model].far then
			drawn += 1
		end
	end
	script:SetAttribute("FullSeen", drawn)
end

-- An error must not end the loop for good: keep it where farPerf can read it, and go on.
local lastError: string? = nil
task.spawn(function()
	while true do
		local ok, err = xpcall(step, debug.traceback)
		if not ok and err ~= lastError then
			lastError = err
			script:SetAttribute("Error", err)
			warn(`[far] {err}`)
		end
		task.wait(CFG.checkEvery)
	end
end)
