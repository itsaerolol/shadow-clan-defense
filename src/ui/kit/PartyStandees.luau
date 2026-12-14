-- The party in 3D for the Clan Map lobby screen (owner, 2026-12-13): real avatar rigs standing on
-- the lobby floor, not drawings. Each member's appearance loads from Roblox and stands in a small
-- group facing the camera; empty seats are the same rigs recoloured flat black with a green "+"
-- billboard to invite. The viewer stands front-centre, everyone else behind. While the screen is
-- up the camera is framed on the group and the player's own character hides, so the standees are
-- who you see. Everything here is client-local: only this player sees the standees.
--
-- local standees = PartyStandees.new()
-- standees.set(members, viewerUserId, seatCount, onInvite, onTapMember)
-- standees.setVisible(on)       -- folder in the workspace, or away
-- standees.setCamera(on, compact)
-- members: { { userId, name, leader?, ready? } }, any count. seatCount: total seats to draw.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PartyStandees = {}

local IDLE_ANIM = "rbxassetid://507766388" -- Roblox's default R15 idle, as in Core/Rig
local LobbyData = require(game:GetService("ReplicatedStorage").Shared.LobbyData)
local CENTER_X = LobbyData.ORIGIN.X - 8 -- the group's centre in the lobby, left of the panel
local SLOT_Z = 24 -- behind row; the viewer stands 3 studs closer to the camera
local SPACING = 4.8
local GROUND_Y = 0.1
local BLACK = Color3.fromRGB(5, 5, 9)
local GOLD = Color3.fromRGB(255, 196, 48)
local GREEN = Color3.fromRGB(140, 255, 46)

function PartyStandees.new()
	local player = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = "PartyStandees"
	local templates: { [number]: Model } = {}
	local pending: { [number]: boolean } = {}
	local lastSig = ""
	local current: any = nil
	local standees: any = {}

	local function idle(model: Model)
		local hum = model:FindFirstChildOfClass("Humanoid")
		local root = hum and hum:FindFirstChildOfClass("Animator")
		if root then
			local anim = Instance.new("Animation")
			anim.AnimationId = IDLE_ANIM
			local track = root:LoadAnimation(anim)
			track.Looped = true
			track:Play()
		end
	end

	local function billboard(model: Model, name: string, w: number, h: number, y: number): BillboardGui
		local rootPart = (model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart) :: BasePart?
		local bb = Instance.new("BillboardGui")
		bb.Name = name
		bb.Size = UDim2.fromScale(w, h)
		bb.StudsOffset = Vector3.new(0, y, 0)
		bb.MaxDistance = 300
		bb.LightInfluence = 0
		bb.AlwaysOnTop = false
		bb.Adornee = rootPart
		bb.Parent = model
		return bb
	end

	-- The white rim outline every figure carries in the reference.
	local function outline(model: Model)
		local hl = Instance.new("Highlight")
		hl.Name = "Outline"
		hl.FillTransparency = 1
		hl.OutlineColor = Color3.new(1, 1, 1)
		hl.OutlineTransparency = 0.08
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = model
	end

	-- One rig standing at (x, z), facing the camera to the south.
	local function place(template: Model, x: number, z: number): Model
		local clone = template:Clone()
		-- Feet on the floor, whatever height the template pivot sits at. The pivot is near
		-- the hips, so placing the pivot on the ground sank every rig to the waist.
		local bbCf, bbSize = clone:GetBoundingBox()
		local feetBelowPivot = clone:GetPivot().Position.Y - (bbCf.Position.Y - bbSize.Y / 2)
		local eye = Vector3.new(x, GROUND_Y + feetBelowPivot, z)
		clone:PivotTo(CFrame.lookAt(eye, eye + Vector3.new(0, 0, 1)))
		-- The clone's own Humanoid shows a "Player" name over its head; our tags replace it.
		local hum = clone:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
		-- Anchored: an unanchored character clone falls, dies and is cleaned up within seconds.
		for _, d in clone:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		clone.Parent = folder
		outline(clone)
		idle(clone)
		return clone
	end

	-- An empty seat: a real R6 rig (Roblox's old boxy proportions, built by Roblox from a
	-- description) recoloured completely black, posed at its joints. Poses cycle by seat
	-- so no two neighbours match. Angles are joint rotations in degrees: rx swings
	-- forward/back, ry across the body, rz out and up.
	local POSES = {
		{ shL = { 0, 0, -8 }, shR = { 0, 0, 168 }, hipL = { 0, 0, -3 }, hipR = { 0, 0, 3 }, neck = -5 }, -- one arm up (outer seat, visible)
		{ shL = { 0, 0, 0 }, shR = { 0, 0, 0 }, hipL = { 0, 0, 0 }, hipR = { 0, 0, 0 }, neck = 0 }, -- standing easy, natural stance
		{ shL = { -85, -35, 0 }, shR = { -85, 35, 0 }, hipL = { 0, 0, -5 }, hipR = { 0, 0, 5 }, neck = 4 }, -- arms folded front (rig front is -Z)
		{ shL = { 10, 0, -155 }, shR = { 10, 0, 155 }, hipL = { 0, 0, -5 }, hipR = { 0, 0, 5 }, neck = -3 }, -- both arms up wide
	}

	-- Build the R6 template once, off the main rebuild path, like member appearances.
	local dummyTemplate: Model? = nil
	local dummyPending = false
	local function loadDummyTemplate()
		if dummyTemplate or dummyPending then
			return
		end
		dummyPending = true
		task.spawn(function()
			local ok, mdl = pcall(function()
				local desc = Players:GetHumanoidDescriptionFromUserId(player.UserId)
				return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
			end)
			dummyPending = false
			if ok and mdl then
				dummyTemplate = mdl
				if current then
					lastSig = ""
					standees.set(current.members, current.viewer, current.seats, current.onInvite, current.onTap)
				end
			end
		end)
	end

	-- Rotate one limb part about its joint pivot.
	local function poseLimb(model: Model, torso: BasePart, jointName: string, partName: string, angles: { number })
		local j = torso:FindFirstChild(jointName)
		local part = model:FindFirstChild(partName)
		if not (j and part and j:IsA("Motor6D")) then
			return
		end
		local pivot = (torso.CFrame * j.C0).Position
		local rot = CFrame.Angles(math.rad(angles[1]), math.rad(angles[2]), math.rad(angles[3]))
		part.CFrame = CFrame.new(pivot) * rot * CFrame.new(-pivot) * part.CFrame
	end

	local function block(parent: Model, name: string, size: Vector3, cf: CFrame): BasePart
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = false
		p.Color = BLACK
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = parent
		return p
	end

	local function dummyAt(x: number, z: number, seat: number, onInvite: (number) -> ()): Model?
		if not dummyTemplate then
			loadDummyTemplate()
			return nil
		end
		local pose = POSES[(seat - 1) % #POSES + 1]
		local m = dummyTemplate:Clone()
		m.Name = "EmptySeat"
		-- Strip to the bare rig and take it completely black: no clothes, decals or face.
		local CORE = { Head = true, Torso = true, ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true, HumanoidRootPart = true }
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				if CORE[d.Name] then
					d.Color = BLACK
					d.Material = Enum.Material.SmoothPlastic
					d.CastShadow = false
					d.CanCollide = false
				else
					d:Destroy()
				end
			elseif d:IsA("Motor6D") or d:IsA("Humanoid") then
			else
				d:Destroy()
			end
		end
		local hum = m:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
		local torso = m:FindFirstChild("Torso") :: BasePart
		-- A narrower head than stock R6, like the reference silhouettes.
		local headPart = m:FindFirstChild("Head") :: BasePart?
		if headPart then
			headPart.Size = Vector3.new(1.3, 1.05, 1.05)
		end
		poseLimb(m, torso, "Neck", "Head", { 0, 0, pose.neck })
		poseLimb(m, torso, "Left Shoulder", "Left Arm", pose.shL)
		poseLimb(m, torso, "Right Shoulder", "Right Arm", pose.shR)
		poseLimb(m, torso, "Left Hip", "Left Leg", pose.hipL)
		poseLimb(m, torso, "Right Hip", "Right Leg", pose.hipR)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		-- Feet on the floor, facing the camera, like a member rig.
		local bbCf, bbSize = m:GetBoundingBox()
		local feetBelowPivot = m:GetPivot().Position.Y - (bbCf.Position.Y - bbSize.Y / 2)
		local eye = Vector3.new(x, GROUND_Y + feetBelowPivot, z)
		m:PivotTo(CFrame.lookAt(eye, eye + Vector3.new(0, 0, 1)))
		m.Parent = folder
		-- Parenting lets the Humanoid reapply the description's BodyColors; blacken again after.
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and CORE[d.Name] then
				d.Color = BLACK
				d.Material = Enum.Material.SmoothPlastic
			end
		end
		-- The invite plus is a UI badge floating over the chest (a billboard on the rig,
		-- like the name tags), not part of the body: a gradient tile, a white plus, and an
		-- invisible button over it for the tap.
		local bb = billboard(m, "InviteTag", 1.35, 1.35, 0)
		-- Not AlwaysOnTop: it does not paint. The offset floats the badge off the chest
		-- toward the camera, so ordinary depth testing keeps it in front of the torso.
		bb.StudsOffset = Vector3.new(0, 0.1, 1.25) -- world +Z is toward the camera
		local tile = Instance.new("Frame")
		tile.Size = UDim2.fromScale(1, 1)
		tile.BackgroundColor3 = Color3.new(1, 1, 1)
		tile.BorderSizePixel = 0
		tile.Parent = bb
		local fc = Instance.new("UICorner")
		fc.CornerRadius = UDim.new(0.22, 0)
		fc.Parent = tile
		local fg = Instance.new("UIGradient")
		fg.Color = ColorSequence.new(Color3.fromRGB(205, 255, 70), Color3.fromRGB(35, 210, 55))
		fg.Rotation = 45
		fg.Parent = tile
		local fs = Instance.new("UIStroke")
		fs.Color = Color3.fromRGB(8, 26, 10)
		fs.Thickness = 2
		fs.Parent = tile
		local plus = Instance.new("TextLabel")
		plus.Size = UDim2.fromScale(1, 1)
		plus.BackgroundTransparency = 1
		plus.Text = "+"
		plus.Font = Enum.Font.GothamBold
		plus.TextSize = 30
		plus.TextColor3 = Color3.new(1, 1, 1)
		plus.Parent = tile
		local hit = Instance.new("TextButton")
		hit.Name = "Invite"
		hit.Size = UDim2.fromScale(1, 1)
		hit.BackgroundTransparency = 1
		hit.Text = ""
		hit.ZIndex = 2
		hit.Parent = bb
		hit.Activated:Connect(function()
			onInvite(seat)
		end)
		outline(m)
		return m
	end

	local function nameTag(model: Model, mem: any, onTap: (number) -> ())
		local bb = billboard(model, "NameTag", 3.6, 0.62, 2.6)
		local hit = Instance.new("TextButton")
		hit.Name = "Hit"
		hit.Text = mem.name
		hit.Font = Enum.Font.GothamBold
		hit.TextSize = 20
		hit.TextColor3 = Color3.new(1, 1, 1)
		hit.TextStrokeTransparency = 0.35
		hit.BackgroundTransparency = 1
		hit.Size = UDim2.fromScale(1, 1)
		hit.Parent = bb
		hit.Activated:Connect(function()
			onTap(mem.userId)
		end)
		if mem.leader then
			local star = Instance.new("TextLabel")
			star.Name = "LeaderStar"
			star.Text = "★"
			star.Font = Enum.Font.GothamBold
			star.TextSize = 22
			star.TextColor3 = GOLD
			star.TextStrokeTransparency = 0.4
			star.BackgroundTransparency = 1
			star.Size = UDim2.fromOffset(26, 26)
			star.Position = UDim2.fromOffset(0, -20)
			star.AnchorPoint = Vector2.new(0.5, 0)
			star.Parent = hit
		elseif mem.ready then
			local dot = Instance.new("Frame")
			dot.Name = "Ready"
			dot.BackgroundColor3 = Color3.fromRGB(90, 230, 90)
			dot.Size = UDim2.fromOffset(12, 12)
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.fromOffset(-8, 0.5)
			dot.Parent = hit
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = dot
		end
	end

	-- Load (or reuse) a member's appearance template, then rebuild so it stands in.
	local function template(uid: number): Model?
		if templates[uid] then
			return templates[uid]
		end
		if pending[uid] then
			return nil
		end
		pending[uid] = true
		task.spawn(function()
			-- A real rig from the player's description (GetCharacterAppearanceAsync returns a
			-- thumbnail-scatter model, not a standing rig).
			local ok, model = pcall(function()
				local desc = Players:GetHumanoidDescriptionFromUserId(uid)
				return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
			end)
			if not ok or not model then
				if uid == player.UserId and player.Character then
					model = player.Character:Clone()
				else
					model = nil
				end
			end
			pending[uid] = nil
			if model then
				templates[uid] = model
			end
			if current then
				lastSig = ""
				standees.set(current.members, current.viewer, current.seats, current.onInvite, current.onTap)
			end
		end)
		return nil
	end

	function standees.set(members: { any }, viewerUserId: number, seatCount: number, onInvite: (number) -> (), onTapMember: (number) -> ())
		current = { members = members, viewer = viewerUserId, seats = seatCount, onInvite = onInvite, onTap = onTapMember }
		local parts = { tostring(viewerUserId), tostring(seatCount) }
		for _, mem in members do
			table.insert(parts, `{mem.userId}:{mem.name}:{if mem.leader then 1 else 0}:{if mem.ready then 1 else 0}`)
		end
		local sig = table.concat(parts, "|")
		if sig == lastSig then
			return
		end
		lastSig = sig
		folder:ClearAllChildren()
		local viewer = nil
		local behind: { any } = {}
		for _, mem in members do
			if mem.userId == viewerUserId and not viewer then
				viewer = mem
			else
				table.insert(behind, mem)
			end
		end
		-- Any template to warm up now, so the next rebuild has them.
		for _, mem in members do
			template(mem.userId)
		end
		local behindCount = math.max(1, seatCount - 1)
		local seat = 0
		local function stand(x: number, z: number, mem: any?)
			seat += 1
			if mem then
				local copy = templates[mem.userId]
				if not copy then
					return
				end
				nameTag(place(copy, x, z), mem, onTapMember)
			else
				dummyAt(x, z, seat, onInvite)
			end
		end
		for i = 1, behindCount do
			local x = CENTER_X + (i - (behindCount + 1) / 2) * SPACING
			stand(x, SLOT_Z, behind[i])
		end
		if viewer then
			stand(CENTER_X, SLOT_Z + 3, viewer)
		else
			stand(CENTER_X, SLOT_Z + 3, nil)
		end
	end

	function standees.setVisible(on: boolean)
		folder.Parent = if on then workspace else nil
	end

	-- The framed camera and the hidden real character.
	local saved: any = nil
	local conn: RBXScriptConnection? = nil
	function standees.setCamera(on: boolean, compact: boolean?)
		local cam = workspace.CurrentCamera
		local char = player.Character
		if on then
			if saved or not cam then
				return
			end
			saved = { type = cam.CameraType, subject = cam.CameraSubject, cf = cam.CFrame, fov = cam.FieldOfView, parts = {} }
			if char then
				for _, d in char:GetDescendants() do
					if d:IsA("BasePart") then
						saved.parts[d] = d.Transparency
						d.Transparency = 1
					end
				end
			end
			-- Frame from the real aspect: pull back until the whole row fits in the space left
			-- of the panel, then shift so that space centres the group. Close enough that the
			-- viewer stands large in front, like the reference.
			local aspect = if cam.ViewportSize.Y > 0 then cam.ViewportSize.X / cam.ViewportSize.Y else 1.8
			local leftFrac = if compact then 0.33 else 0.415
			local fov = 58
			local tanH = math.tan(math.rad(fov / 2)) * aspect
			local span = (2 * SPACING + 3.2) * 1.3 -- behind row of 3, plus body width and margin
			local camDist = math.max(15, span / (2 * tanH * leftFrac))
			-- Centre on the viewer (3 studs nearer than the back row), not the back row.
			local eyeX = CENTER_X + (camDist - 3) * tanH * (1 - leftFrac)
			local eye = Vector3.new(eyeX, 4.4, SLOT_Z + camDist)
			local target = Vector3.new(eyeX, 2.2, SLOT_Z - 6)
			cam.CameraType = Enum.CameraType.Scriptable
			cam.FieldOfView = fov
			cam.CFrame = CFrame.lookAt(eye, target)
			conn = RunService.RenderStepped:Connect(function()
				if saved then
					cam.CFrame = CFrame.lookAt(eye, target)
				end
			end)
		elseif saved then
			if conn then
				conn:Disconnect()
				conn = nil
			end
			for part, tr in saved.parts do
				if part.Parent then
					part.Transparency = tr
				end
			end
			cam.CameraType = saved.type
			cam.CameraSubject = saved.subject
			cam.CFrame = saved.cf
			cam.FieldOfView = saved.fov
			saved = nil
		end
	end

	return standees
end

return PartyStandees
