-- A thin ring in the Fire bright colour under every rallied unit (m5-spec 9.5). Client only:
-- the server sets the unit's Rallied attribute when it places, upgrades or sells.
local Ui = require(script.Parent.Parent.Core.Ui)

local COLOR = Ui.T.element.Fire.bright

local function ringFor(model: Model)
	local ring: Part? = nil
	local function refresh()
		local on = model:GetAttribute("Rallied") == true and not model:GetAttribute("Sold") and not model:GetAttribute("Moving")
		if on and not ring then
			local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not root then
				return
			end
			local r = Instance.new("Part")
			r.Name = "RallyRing"
			r.Shape = Enum.PartType.Cylinder
			r.Size = Vector3.new(0.06, 5.2, 5.2)
			r.Color = COLOR
			r.Material = Enum.Material.SmoothPlastic
			r.Transparency = 0.25
			r.Anchored = true
			r.CanCollide, r.CanTouch, r.CanQuery, r.CastShadow = false, false, false, false
			local stand = model:GetAttribute("StandY") or 3
			r.CFrame = CFrame.new(model:GetPivot().Position - Vector3.new(0, stand - 0.08, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			r.Parent = model
			ring = r
		elseif not on and ring then
			ring:Destroy()
			ring = nil
		end
	end
	model:GetAttributeChangedSignal("Rallied"):Connect(refresh)
	model:GetAttributeChangedSignal("Sold"):Connect(refresh)
	-- The ring is rebuilt where the ninja lands (deferred: the model has moved by then).
	model:GetAttributeChangedSignal("Moving"):Connect(function()
		task.defer(refresh)
	end)
	refresh()
end

local function watch(folder: Instance)
	folder.ChildAdded:Connect(function(m)
		if m:IsA("Model") then
			ringFor(m)
		end
	end)
	for _, m in folder:GetChildren() do
		if m:IsA("Model") then
			ringFor(m)
		end
	end
end

local match = workspace:WaitForChild("Match")
watch(match:WaitForChild("Towers"))
workspace.ChildAdded:Connect(function(c)
	if c.Name == "Match" then
		watch(c:WaitForChild("Towers"))
	end
end)
