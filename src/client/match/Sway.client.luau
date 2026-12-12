-- Idle sway for character pieces tagged "Sway" by Rig (scarf tails, band tails, sash tails,
-- the boss flag): each rocks +- its `Sway` degrees over 1.6 s about its top edge.
-- Client only, local visual. Off with Low detail or Reduce motion (m3-spec 5.1).
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Parent.Core.Ui)
local Prefs = require(script.Parent.Parent.Core.Prefs)

local PERIOD = 1.6
local FAR = require(game:GetService("ReplicatedStorage").Shared.Config).PERF.swayDistance -- studs: beyond this nobody sees a tail move

type Entry = { part: BasePart, weld: Weld, base: CFrame, deg: number, half: number, phase: number }
local entries: { [BasePart]: Entry } = {}

local function add(part: Instance)
	if not part:IsA("BasePart") or not part:IsDescendantOf(workspace) then
		return
	end
	local weld = part:FindFirstChild("SwayWeld")
	if not weld or not weld:IsA("Weld") then
		return
	end
	entries[part] = {
		part = part,
		weld = weld,
		base = weld.C0,
		deg = tonumber(part:GetAttribute("Sway")) or 6,
		half = part.Size.Y / 2,
		-- Different phase per piece so a row of oni does not wave in step.
		phase = (part.Position.X * 0.37 + part.Position.Z * 0.21) % (math.pi * 2),
	}
end

local function remove(part: Instance)
	local e = entries[part :: BasePart]
	if e and e.weld.Parent then
		e.weld.C0 = e.base
	end
	entries[part :: BasePart] = nil
end

local function enabled(): boolean
	return not Prefs.get("lowDetail") and not Ui.reducedMotion()
end

CollectionService:GetInstanceAddedSignal("Sway"):Connect(function(p)
	task.defer(add, p) -- after the clone is parented and its weld set
end)
CollectionService:GetInstanceRemovedSignal("Sway"):Connect(remove)
for _, p in CollectionService:GetTagged("Sway") do
	add(p)
end

local was = true
RunService.RenderStepped:Connect(function()
	local on = enabled()
	if not on then
		if was then
			for _, e in entries do
				if e.weld.Parent then
					e.weld.C0 = e.base
				end
			end
		end
		was = false
		return
	end
	was = true
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position or Vector3.zero
	local t = os.clock() * (math.pi * 2 / PERIOD)
	for part, e in entries do
		if not part.Parent or not e.weld.Parent then
			entries[part] = nil
		elseif (part.Position - camPos).Magnitude < FAR then
			local a = math.rad(e.deg * math.sin(t + e.phase))
			-- Pivot about the piece's top edge so tails swing, not spin.
			e.weld.C0 = e.base * CFrame.new(0, e.half, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, -e.half, 0)
		end
	end
end)
