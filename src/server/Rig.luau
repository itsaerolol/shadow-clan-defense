--!strict
-- Builds a character from a Look: stock R15 body from a HumanoidDescription,
-- then each piece welded on. Server only.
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
	part.Massless = true

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = parent
	weld.Part1 = part
	weld.Parent = part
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
function Rig.spawn(look: Looks.Look, ground: Vector3, facing: number, parent: Instance, opts: Options?): Model
	local o: Options = opts or {}
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = look.body.head
	desc.TorsoColor = look.body.torso
	desc.LeftArmColor = look.body.arms
	desc.RightArmColor = look.body.arms
	desc.LeftLegColor = look.body.legs
	desc.RightLegColor = look.body.legs

	local model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	model.Name = look.name
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	root.Anchored = true

	local function place()
		local y = hum.HipHeight + root.Size.Y / 2
		model:PivotTo(CFrame.new(ground + Vector3.new(0, y, 0)) * CFrame.Angles(0, facing, 0))
	end

	place()
	model.Parent = parent
	RunService.Heartbeat:Wait() -- let the rig settle its joints before welding pieces

	local head = model:FindFirstChild("Head")
	if look.noFace and head then
		local face = head:FindFirstChildOfClass("Decal")
		if face then
			face:Destroy()
		end
	end

	local made: { [string]: BasePart } = {}
	for _, spec in look.pieces do
		addPiece(model, spec, made)
	end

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
