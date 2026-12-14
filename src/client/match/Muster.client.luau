-- Pre-battle controller (clan-map-spec 5): while the local player is `Mustering` the camera orbits
-- the map, the HUD and the touch stick step aside and the Muster screen is up. DEPLOY eases the
-- camera back behind the player. The server owns the state (Match/Muster).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Core = script.Parent.Parent.Core
local Ui = require(Core.Ui)
local ProfileView = require(Core.ProfileView)
local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Strings)
local panels = script.Parent.Parent.Parent:WaitForChild("UI"):WaitForChild("panels")
local Muster = require(panels:WaitForChild("Muster"))

local M = Config.MUSTER
local SCENE = "Match"
local HUD = { "HudMatch", "TopbarMatch" } -- ScreenGuis that step aside
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local up = false
local armed = 0 -- token of the armed EXIT
local orbit: RBXScriptConnection? = nil
local ease: Tween? = nil
local fov = 70
local sheet: any = nil
local view: any

local function controls(on: boolean)
	pcall(function()
		GuiService.TouchControlsEnabled = on
	end)
	pcall(function()
		-- Never wait here: some Studio setups have no PlayerModule, and the screen must still open.
		local scripts = player:FindFirstChild("PlayerScripts")
		local found = scripts and scripts:FindFirstChild("PlayerModule")
		if not found then
			return
		end
		local module = require(found) :: any
		local c = module:GetControls()
		if on then
			c:Enable()
		else
			c:Disable()
		end
	end)
end

local function hud(on: boolean)
	local pg = player:WaitForChild("PlayerGui")
	for _, name in HUD do
		local g = pg:FindFirstChild(name)
		if g then
			(g :: ScreenGui).Enabled = on and player:GetAttribute("Scene") == SCENE
		end
	end
end

local function mapCamera(): (Vector3?, Vector3?)
	local id = workspace:GetAttribute("MapId")
	local module = id and ReplicatedStorage.Shared.maps:FindFirstChild(id)
	local data = module and require(module) :: any
	local c = data and data.camera
	if not c then
		return nil, nil
	end
	return c.focus, c.offset
end

local function stopOrbit()
	if orbit then
		orbit:Disconnect()
		orbit = nil
	end
end

-- The turntable. Reduce motion: the camera holds still at the map's own focus and offset.
local function startOrbit()
	stopOrbit()
	if ease then
		ease:Cancel()
		ease = nil
	end
	local camera = workspace.CurrentCamera
	local t = 0
	orbit = RunService.RenderStepped:Connect(function(dt)
		local focus, offset = mapCamera()
		if not focus or not offset then
			return
		end
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = M.fov
		if Ui.reducedMotion() then
			camera.CFrame = CFrame.lookAt(focus + offset, focus)
			return
		end
		t += dt
		local a = math.atan2(offset.X, offset.Z) + math.rad(M.orbitDegPerSec) * t
		local radius = Vector2.new(offset.X, offset.Z).Magnitude * 1.15
		camera.CFrame = CFrame.lookAt(focus + Vector3.new(math.sin(a) * radius, offset.Y * 0.9, math.cos(a) * radius), focus)
	end)
end

-- Back to the player's own camera: 0.6 s to behind them, or a cut with Reduce motion.
local function release()
	stopOrbit()
	local camera = workspace.CurrentCamera
	local function done()
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = fov
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or Ui.reducedMotion() or player:GetAttribute("Scene") ~= SCENE then
		done()
		return
	end
	local ahead = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	ahead = if ahead.Magnitude > 0.01 then ahead.Unit else Vector3.zAxis * -1
	local pitch = math.rad(38)
	local at = root.Position - ahead * 30 * math.cos(pitch) + Vector3.new(0, 30 * math.sin(pitch), 0)
	local t = TweenService:Create(camera, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { CFrame = CFrame.lookAt(at, root.Position), FieldOfView = fov })
	ease = t
	t.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed and not up then
			done()
		end
	end)
	t:Play()
end

local function statusText(): string
	if workspace:GetAttribute("Gathering") == true then
		return string.format(Strings["muster.waiting"], "your team")
	end
	if workspace:GetAttribute("Muster") == true then
		return Strings["muster.hold"]
	end
	local left = (workspace:GetAttribute("TimerEnds") or 0) - workspace:GetServerTimeNow()
	return if left > 0 then string.format(Strings["muster.count"], math.ceil(left)) else ""
end

local function close()
	if not up then
		return
	end
	up = false
	armed += 1
	view.close()
	if sheet then
		sheet.close()
	end
	Ui.modal("Muster", SCENE, false, true)
	hud(true)
	controls(true)
	release()
end

local function open()
	if up then
		return
	end
	up = true
	local camera = workspace.CurrentCamera
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		fov = camera.FieldOfView
	end
	Ui.modal("Muster", SCENE, true, true)
	hud(false)
	controls(false)
	startOrbit()
	view.open()
	task.spawn(function()
		while up and Ui.curtain.isUp() do
			task.wait(0.05)
		end
		if up then
			view.arrive()
		end
		while up do
			view.setStatus(statusText())
			hud(false) -- a HUD built or a scene set after the screen opened stays aside
			task.wait(0.25)
		end
	end)
end

local function deploy()
	local ok, text = remotes:WaitForChild("MusterDeploy"):InvokeServer()
	if not ok and text then
		Ui.toast(text, "error")
	end
end

-- The first tap arms it for exitArm seconds, the second leaves.
local armedNow = false
local function exit()
	if not armedNow then
		armedNow = true
		armed += 1
		local mine = armed
		view.setArmed(true)
		task.delay(M.exitArm, function()
			if mine == armed then
				armedNow = false
				view.setArmed(false)
			end
		end)
		return
	end
	armedNow = false
	armed += 1
	view.setArmed(false)
	local ok, text = remotes:WaitForChild("ExitToMap"):InvokeServer()
	if not ok and text then
		Ui.toast(text, "error")
	end
end

local swapModule = panels:FindFirstChild("MusterSwap")
local onSlot = nil
if M.swap and swapModule then
	sheet = (require(swapModule) :: any).build(Ui, ProfileView, remotes, SCENE, function()
		if up then
			view.renderSquad()
		end
	end)
	onSlot = sheet.open
end
view = Muster.build(Ui, ProfileView, SCENE, { deploy = deploy, exit = exit, slot = onSlot })

local function follow()
	if player:GetAttribute("Mustering") == true and player:GetAttribute("Scene") == SCENE then
		armedNow = false
		open()
	else
		close()
	end
end
player:GetAttributeChangedSignal("Mustering"):Connect(follow)
player:GetAttributeChangedSignal("Scene"):Connect(follow)

local function watch(p: Player)
	p:GetAttributeChangedSignal("Mustering"):Connect(function()
		if up then
			view.renderTeam()
		end
	end)
end
Players.PlayerAdded:Connect(watch)
for _, p in Players:GetPlayers() do
	watch(p)
end
for _, attribute in { "IslandId", "Difficulty" } do
	workspace:GetAttributeChangedSignal(attribute):Connect(function()
		if up then
			view.render()
		end
	end)
end
ProfileView.changed:Connect(function()
	if up then
		view.renderSquad()
	end
end)
follow()
