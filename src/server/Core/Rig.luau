--!strict
-- Builds a character from a Look: stock R15 body from a HumanoidDescription,
-- then each piece welded on. Server only.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Looks)

local Rig = {}

local IDLE_ANIM = "rbxassetid://507766388" -- Roblox's default R15 idle
Rig.WALK_ANIM = "rbxassetid://507777826" -- Roblox's default R15 walk

local function addPiece(model: Model, spec: Looks.Piece, made: { [string]: BasePart })
	local parent = made[spec.on] or model:FindFirstChild(spec.on)
	assert(parent and parent:IsA("BasePart"), `Look piece {spec.name}: no part named {spec.on}`)

	local part: BasePart
	if spec.shape == "Wedge" then
		part = Instance.new("WedgePart")
	else
		local p = Instance.new("Part")
		if spec.shape == "Cylinder" then
			p.Shape = Enum.PartType.Cylinder
		elseif spec.shape == "Ball" then
			p.Shape = Enum.PartType.Ball
		end
		part = p
	end

	local at = spec.at or CFrame.identity
	part.Name = spec.name
	part.Size = if spec.fit then parent.Size * spec.size else spec.size
	part.CFrame = parent.CFrame * CFrame.new(parent.Size * at.Position) * at.Rotation
	part.Color = spec.color
	part.Material = (Enum.Material :: any)[spec.mat or "SmoothPlastic"]
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false -- 30 oni on screen must stay cheap (m3-spec 5.1)
	part.Massless = true

	if spec.sway then
		-- A Weld (not a WeldConstraint) so the client can rock it by C0 (Ambient.client).
		local weld = Instance.new("Weld")
		weld.Name = "SwayWeld"
		weld.Part0 = parent
		weld.Part1 = part
		weld.C0 = parent.CFrame:ToObjectSpace(part.CFrame)
		weld.Parent = part
		part:SetAttribute("Sway", spec.sway)
		CollectionService:AddTag(part, "Sway")
	else
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = parent
		weld.Part1 = part
		weld.Parent = part
	end
	part.Parent = model
	made[spec.name] = part
end

local function label(model: Model, text: string)
	local head = model:FindFirstChild("Head") :: BasePart
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(180, 34)
	gui.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y + 1.2, 0)
	gui.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.2
	t.Text = text
	t.Parent = gui
	gui.Parent = head
end

export type Options = { label: boolean?, anim: string?, animSpeed: number?, still: boolean? }

-- Builds the look, stands it on the ground at `ground` facing `facing` (radians about Y).
-- Yields one frame. Options: label (default true), anim id (default idle), animSpeed, still (no animation).
local SLOT_FIELD = {
	Hair = "HairAccessory",
	Hat = "HatAccessory",
	Face = "FaceAccessory",
	Neck = "NeckAccessory",
	Shoulders = "ShouldersAccessory",
	Front = "FrontAccessory",
	Back = "BackAccessory",
	Waist = "WaistAccessory",
}

-- The description for a look. `blank` drops every catalog id (the retry after a failed load),
-- so only body colours, scales and the Part fallbacks remain.
local function describe(look: Looks.Look, blank: boolean): HumanoidDescription
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = look.body.head
	desc.TorsoColor = look.body.torso
	desc.LeftArmColor = look.body.arms
	desc.RightArmColor = look.body.arms
	desc.LeftLegColor = look.body.legs
	desc.RightLegColor = look.body.legs
	local a = look.avatar
	desc.HeightScale = a.height
	desc.WidthScale = a.width
	desc.DepthScale = a.depth
	desc.HeadScale = a.head
	desc.BodyTypeScale = a.bodyType
	desc.ProportionScale = a.proportion
	if not blank then
		desc.Shirt = look.shirt
		desc.Pants = look.pants
		desc.Face = look.face
		local bySlot: { [string]: { string } } = {}
		for _, w in look.wear do
			if w.id ~= 0 and SLOT_FIELD[w.slot] then
				bySlot[w.slot] = bySlot[w.slot] or {}
				table.insert(bySlot[w.slot], tostring(w.id))
			end
		end
		for slot, ids in bySlot do
			(desc :: any)[SLOT_FIELD[slot]] = table.concat(ids, ",")
		end
	end
	return desc
end

-- Humanoid states an NPC never needs (m3-spec 5.1): cheaper with 30 oni on screen.
local OFF_STATES = {
	Enum.HumanoidStateType.Climbing,
	Enum.HumanoidStateType.Swimming,
	Enum.HumanoidStateType.Jumping,
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Ragdoll,
	Enum.HumanoidStateType.GettingUp,
	Enum.HumanoidStateType.Seated,
	Enum.HumanoidStateType.Flying,
	Enum.HumanoidStateType.Freefall,
	Enum.HumanoidStateType.PlatformStanding,
}

local function create(desc: HumanoidDescription): Model
	local ok, model = pcall(function()
		return (Players :: any):CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
	end)
	if ok and model then
		return model
	end
	-- Older engines: the deprecated call. A real failure throws here and trySpawn retries.
	return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
end

-- Faceless rigs (oni) swap the dynamic head MeshPart (about 1,800 triangles, a WrapTarget and
-- FaceControls) for a classic Head mesh on a Part of the same size (m3 S11, A70). 60 oni save
-- about 100k triangles. Joints and attachments move across, so the neck and the animations hold.
local function classicHead(model: Model, old: BasePart): BasePart
	local new = Instance.new("Part")
	new.Name = "Head"
	new.Size = old.Size
	new.CFrame = old.CFrame
	new.Color = old.Color
	new.Material = old.Material
	new.CanCollide = old.CanCollide
	new.CanQuery = old.CanQuery
	new.CanTouch = old.CanTouch
	new.CastShadow = old.CastShadow
	new.Massless = old.Massless
	new.TopSurface = Enum.SurfaceType.Smooth
	new.BottomSurface = Enum.SurfaceType.Smooth
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Parent = new
	for _, c in old:GetChildren() do
		if not (c:IsA("WrapTarget") or c:IsA("FaceControls") or c:IsA("Decal")) then
			c.Parent = new
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("NoCollisionConstraint") or d:IsA("WeldConstraint") or d:IsA("JointInstance") then
			local j = d :: any
			if j.Part0 == old then
				j.Part0 = new
			end
			if j.Part1 == old then
				j.Part1 = new
			end
		end
	end
	new.Parent = model
	old:Destroy()
	return new
end

function Rig.spawn(look: Looks.Look, ground: Vector3, facing: number, parent: Instance, opts: Options?): Model
	local o: Options = opts or {}
	local ok, made = pcall(create, describe(look, false))
	if not ok then
		-- A missing or failing catalog asset must never break a match: retry with no ids.
		warn(`[rig] {look.name} with catalog ids failed ({made}); building the Part fallbacks`)
		made = create(describe(look, true))
	end
	local model = made :: Model
	model.Name = look.name
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	for _, st in OFF_STATES do
		hum:SetStateEnabled(st, false)
	end
	root.Anchored = true
	local dynamicHead = model:FindFirstChild("Head")
	if look.noFace and dynamicHead and dynamicHead:IsA("MeshPart") then
		classicHead(model, dynamicHead) -- before parenting, so clients never see the old head
	end

	local function place()
		local y = hum.HipHeight + root.Size.Y / 2
		model:PivotTo(CFrame.new(ground + Vector3.new(0, y, 0)) * CFrame.Angles(0, facing, 0))
	end

	place()
	model.Parent = parent
	RunService.Heartbeat:Wait() -- let the rig settle its joints before welding pieces

	local head = model:FindFirstChild("Head")
	if look.noFace and head then
		-- Classic heads carry the face as a Decal; the Async call's dynamic head (a MeshPart)
		-- has it in its texture and FaceControls. Oni wear their own Neon eyes instead.
		local face = head:FindFirstChildOfClass("Decal")
		if face then
			face:Destroy()
		end
		if head:IsA("MeshPart") then
			head.TextureID = ""
		end
		local controls = head:FindFirstChildOfClass("FaceControls")
		if controls then
			controls:Destroy()
		end
	end

	local built: { [string]: BasePart } = {}
	for _, spec in Looks.built(look) do
		addPiece(model, spec, built)
	end
	model:SetAttribute("Pieces", #Looks.built(look))

	if look.scale ~= 1 then
		model:ScaleTo(look.scale)
		place()
	end
	if o.label ~= false then
		label(model, look.label)
	end

	if not o.still then
		Rig.animate(model, o.anim, o.animSpeed)
	end
	return model
end

-- Studio tests only: the next n spawns throw, as a failed avatar web call would.
Rig.failNext = 0

-- Rig.spawn that never throws: tries up to `tries` times (default 3), logs each failure.
-- Returns the model, or nil and the last error.
function Rig.trySpawn(look: Looks.Look, ground: Vector3, facing: number, parent: Instance, opts: Options?, tries: number?): (Model?, string?)
	local err = ""
	for attempt = 1, tries or 3 do
		local ok, result = pcall(function()
			if Rig.failNext > 0 and RunService:IsStudio() then
				Rig.failNext -= 1
				error("forced test failure")
			end
			return Rig.spawn(look, ground, facing, parent, opts)
		end)
		if ok then
			return result
		end
		err = tostring(result)
		warn(`[rig] build of {look.name} failed (try {attempt}): {err}`)
	end
	return nil, err
end

-- Plays a looped animation (default idle) on a rig.
function Rig.animate(model: Model, animId: string?, speed: number?)
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	local anim = Instance.new("Animation")
	anim.AnimationId = animId or IDLE_ANIM
	local track = (animator :: Animator):LoadAnimation(anim)
	track.Looped = true
	track:Play()
	if speed then
		track:AdjustSpeed(speed)
	end
end

return Rig
