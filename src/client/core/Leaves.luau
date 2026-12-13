-- Falling leaves from canopies (world-pass 3.3), shared by match Life and the lobby courtyard.
-- A leaf drops from a tagged canopy, pad or stalk under `root`, sways down 8 studs with the wind
-- over 3 s and fades in its last 0.5 s. Pooled wedges, at most Config.MOTION.leaves at once.
-- The caller decides when it runs (never in Low detail or with Reduce motion).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local CFG = Config.MOTION
local TAU = math.pi * 2
local HIDE = CFrame.new(0, -500, 0)
local SOURCES = { canopy = true, pad = true, stalk = true }

export type Options = {
	folder: Instance, -- where the leaf parts live
	root: () -> Instance?, -- only canopies under this drop leaves
	colours: () -> { Color3 },
	keep: ((Vector3) -> boolean)?, -- false: no leaves from this canopy (too near a lane)
}

type Leaf = { part: BasePart, t0: number, from: CFrame, spin: number }

local Leaves = {}
Leaves.__index = Leaves

function Leaves.new(o: Options)
	return setmetatable({ o = o, live = {} :: { Leaf }, pool = {} :: { BasePart }, rng = Random.new() }, Leaves)
end

local function wind(): Vector3
	local w = workspace.GlobalWind
	local flat = Vector3.new(w.X, 0, w.Z)
	return if flat.Magnitude > 1e-3 then flat.Unit else Vector3.xAxis
end

function Leaves:sources(): { Vector3 }
	local out = {}
	local root = self.o.root()
	if not root then
		return out
	end
	for _, m in CollectionService:GetTagged("Ambient") do
		if m:IsA("Model") and SOURCES[m:GetAttribute("Kind") or ""] and m:IsDescendantOf(root) then
			local p = m:GetPivot().Position
			if not self.o.keep or self.o.keep(p) then
				table.insert(out, p)
			end
		end
	end
	return out
end

-- One leaf, if fewer than the limit are falling. `touch` uses the touch limit.
function Leaves:drop(now: number, touch: boolean)
	local max = if touch then CFG.leaves.touch else CFG.leaves.full
	if #self.live >= max then
		return
	end
	local from = self:sources()
	if #from == 0 then
		return
	end
	local rng = self.rng
	local p = from[rng:NextInteger(1, #from)] + Vector3.new(rng:NextNumber(-1.5, 1.5), rng:NextNumber(-0.5, 1), rng:NextNumber(-1.5, 1.5))
	local colours = self.o.colours()
	local part = table.remove(self.pool)
	if not part then
		local w = Instance.new("WedgePart")
		w.Size = Vector3.new(0.5, 0.05, 0.3)
		w.Material = Enum.Material.SmoothPlastic
		w.Anchored = true
		w.CanCollide = false
		w.CanQuery = false
		w.CanTouch = false
		w.CastShadow = false
		w.Parent = self.o.folder
		part = w
	end
	local leaf = part :: BasePart
	leaf.Color = colours[rng:NextInteger(1, #colours)]
	leaf.Transparency = 0
	table.insert(self.live, { part = leaf, t0 = now, from = CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, TAU), 0), spin = rng:NextNumber(2, 4) })
end

function Leaves:step(now: number)
	local drift = wind() * 3
	for i = #self.live, 1, -1 do
		local l = self.live[i]
		local k = (now - l.t0) / 3
		if k >= 1 then
			l.part.CFrame = HIDE
			table.insert(self.pool, l.part)
			table.remove(self.live, i)
		else
			local sway = math.sin(k * TAU * 1.5) * 0.8
			local pos = l.from.Position + drift * k + Vector3.new(sway, -8 * k, 0)
			l.part.CFrame = CFrame.new(pos) * l.from.Rotation * CFrame.Angles(math.sin(k * TAU * l.spin) * 0.9, k * l.spin * 2, math.cos(k * TAU) * 0.5)
			l.part.Transparency = math.clamp((k - 5 / 6) * 6, 0, 1) -- fades in the last 0.5 s
		end
	end
end

function Leaves:clear()
	for _, l in self.live do
		l.part.CFrame = HIDE
		table.insert(self.pool, l.part)
	end
	table.clear(self.live)
end

function Leaves:count(): number
	return #self.live
end

return Leaves
