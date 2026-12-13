-- A small 3D picture of a gate for cards, panels and the odds sheet: the body and its kit built
-- from shared/GateLooks inside a ViewportFrame. `locked` draws the silhouette.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GateLooks = require(ReplicatedStorage.Shared.GateLooks)
local GateRoster = require(ReplicatedStorage.Shared.GateRoster)

local GatePortrait = {}

function GatePortrait.new(parent: Instance, gateId: string, props: { [string]: any }?, locked: boolean?): ViewportFrame
	local vp = Instance.new("ViewportFrame")
	vp.Name = "GatePortrait"
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.Ambient = Color3.fromRGB(170, 170, 180)
	vp.LightColor = Color3.fromRGB(255, 244, 230)
	vp.LightDirection = Vector3.new(-0.5, -1, 0.6)
	for k, v in props or {} do
		(vp :: any)[k] = v
	end
	local row = GateRoster.get(gateId) or GateRoster.get(GateRoster.STARTER)
	local model = Instance.new("Model")
	GateLooks.make(model, CFrame.new(), GateLooks.body(row))
	GateLooks.make(model, CFrame.new(), GateLooks.parts(row))
	model.Parent = vp
	local camera = Instance.new("Camera")
	camera.FieldOfView = 28
	camera.CFrame = CFrame.lookAt(Vector3.new(-9, 10, -27), Vector3.new(0, 5.4, 0))
	camera.Parent = vp
	vp.CurrentCamera = camera
	if locked then
		vp.ImageColor3 = Color3.fromRGB(24, 24, 30)
	end
	vp.Parent = parent
	return vp
end

return GatePortrait
