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
local CENTER_X = -8 -- the group's centre in the lobby, left of the panel
local SLOT_Z = 24 -- behind row; the viewer stands 3 studs closer to the camera
local SPACING = 5.5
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

	local function darken(model: Model)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Color = BLACK
				d.Material = Enum.Material.SmoothPlastic
				d.CastShadow = false
			elseif d:IsA("Decal") or d:IsA("Texture") or d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("SurfaceGui") then
				d:Destroy()
			end
		end
	end

	local function billboard(model: Model, name: string, w: number, h: number, y: number): BillboardGui
		local rootPart = model:FindFirstChild("HumanoidRootPart") :: BasePart?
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

	-- One rig standing at (x, z), facing the camera to the south.
	local function place(template: Model, x: number, z: number, dark: boolean): Model
		local clone = template:Clone()
		if dark then
			darken(clone)
		end
		local pivot = clone:GetPivot()
		local drop = pivot.Position.Y - GROUND_Y
		local eye = Vector3.new(x, GROUND_Y + drop, z)
		clone:PivotTo(CFrame.lookAt(eye, eye + Vector3.new(0, 0, 1)))
		idle(clone)
		clone.Parent = folder
		return clone
	end

	local function nameTag(model: Model, mem: any, onTap: (number) -> ())
		local bb = billboard(model, "NameTag", 3.6, 0.62, 3.6)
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

	local function plusTag(model: Model, seat: number, onInvite: (number) -> ())
		local bb = billboard(model, "InviteTag", 1.15, 1.15, 0.3)
		local b = Instance.new("TextButton")
		b.Name = "Invite"
		b.Text = "+"
		b.Font = Enum.Font.GothamBold
		b.TextSize = 52
		b.TextColor3 = Color3.new(1, 1, 1)
		b.TextStrokeTransparency = 0.5
		b.BackgroundColor3 = GREEN
		b.Size = UDim2.fromScale(1, 1)
		b.Parent = bb
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 10)
		c.Parent = b
		local s = Instance.new("UIStroke")
		s.Color = Color3.fromRGB(10, 20, 8)
		s.Thickness = 2
		s.Parent = b
		b.Activated:Connect(function()
			onInvite(seat)
		end)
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
			local ok, model = pcall(function()
				return Players:GetCharacterAppearanceAsync(uid)
			end)
			if not ok or not model then
				if uid == player.UserId and player.Character then
					model = player.Character:Clone()
				else
					model = nil
				end
			end
			print("PSDBG loaded", uid, ok, model ~= nil)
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
		local silhouette = viewer and templates[viewer.userId] or (members[1] and templates[members[1].userId])
		local behindCount = math.max(1, seatCount - 1)
		local seat = 0
		local function stand(x: number, z: number, mem: any?)
			seat += 1
			local dark = mem == nil
			local copy = mem and templates[mem.userId] or silhouette
			print("PSDBG stand", seat, mem ~= nil, copy ~= nil)
			if not copy then
				return
			end
			local rig = place(copy, x, z, dark)
			if mem then
				nameTag(rig, mem, onTapMember)
			else
				plusTag(rig, seat, onInvite)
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
			local eyeX = CENTER_X + (if compact then 17 else 13)
			local eye = Vector3.new(eyeX, 6.8, SLOT_Z + 25)
			local target = Vector3.new(eyeX, 3.1, SLOT_Z - 6)
			cam.CameraType = Enum.CameraType.Scriptable
			cam.FieldOfView = 55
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
