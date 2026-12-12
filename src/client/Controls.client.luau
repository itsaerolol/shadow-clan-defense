-- Touch controls and the start camera (m3-spec 2.1, 2.2; decision M3-1).
-- The fixed thumbstick and the zoom range are also set in default.project.json (StarterPlayer);
-- this script sets them on the player too so a place file without them still behaves.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local ZOOM_START, ZOOM_MIN, ZOOM_MAX = 30, 12, 70
local PITCH = math.rad(38)

pcall(function()
	player.DevTouchMovementMode = Enum.DevTouchMovementMode.Thumbstick
end)
player.CameraMinZoomDistance = ZOOM_MIN
player.CameraMaxZoomDistance = ZOOM_MAX

local pg = player:WaitForChild("PlayerGui")
pg.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor

-- Zoom 30 and pitch 38 degrees once when the character spawns. Never moved again.
local function startCamera(char: Model)
	local root = char:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not root then
		return
	end
	RunService.RenderStepped:Wait()
	player.CameraMinZoomDistance = ZOOM_START
	player.CameraMaxZoomDistance = ZOOM_START
	RunService.RenderStepped:Wait()
	local cam = workspace.CurrentCamera
	local flat = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if flat.Magnitude < 0.01 then
		flat = Vector3.new(0, 0, -1)
	end
	local dir = (CFrame.lookAt(Vector3.zero, flat.Unit) * CFrame.Angles(-PITCH, 0, 0)).LookVector
	local focus = root.Position + Vector3.new(0, 1.5, 0)
	cam.CFrame = CFrame.lookAt(focus - dir * ZOOM_START, focus)
	RunService.RenderStepped:Wait()
	player.CameraMinZoomDistance = ZOOM_MIN
	player.CameraMaxZoomDistance = ZOOM_MAX
end

player.CharacterAdded:Connect(startCamera)
if player.Character then
	task.spawn(startCamera, player.Character)
end
