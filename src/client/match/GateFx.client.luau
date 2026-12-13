-- Gate power effects the oni's own states do not already show: Flare and Gust (the server fires
-- GatePower). Burn, stun, slow and soak use the oni effects the match already has.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Parent.Core.Ui)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local STYLE = {
	flare = { color = Color3.fromRGB(255, 130, 40), sound = "attackFire", from = 4, to = 18 },
	gust = { color = Color3.fromRGB(170, 240, 225), sound = "attackWind", from = 6, to = 14 },
}

local function gateModel(id: string): Model?
	local match = workspace:FindFirstChild("Match")
	local gates = match and match:FindFirstChild("Gates")
	for _, m in (if gates then gates:GetChildren() else {}) do
		if m:GetAttribute("GateId") == id then
			return m :: Model
		end
	end
	return nil
end

remotes:WaitForChild("GatePower").OnClientEvent:Connect(function(id: string, kind: string)
	local style = STYLE[kind]
	local model = style and gateModel(id)
	if not model or player:GetAttribute("Scene") ~= "Match" then
		return
	end
	local pivot = model:GetPivot()
	Ui.audio.play(style.sound, pivot.Position)
	if Ui.reducedMotion() then
		return
	end
	-- A flat ring on the road in front of the gate that spreads and fades.
	local ring = Instance.new("Part")
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = style.color
	ring.Transparency = 0.4
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.2, style.from, style.from)
	ring.CFrame = CFrame.new(pivot.Position + pivot.LookVector * 4 + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = workspace
	local tween = TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.2, style.to, style.to), Transparency = 1 })
	tween.Completed:Once(function()
		ring:Destroy()
	end)
	tween:Play()
end)
