-- Lane helpers for the map 2 and 3 art. They read a lane's waypoints, so they work on corner
-- polylines and on sampled roads alike.
local CollectionService = game:GetService("CollectionService")

local Common = require(script.Parent.Common)
local part = Common.part

local V = Vector3.new

local ArtLane = {}

-- Point and unit direction at path distance d. d may run past either end.
function ArtLane.pose(points: { Vector3 }, d: number): (Vector3, Vector3)
	local acc = 0
	local i = 2
	while i < #points and acc + (points[i] - points[i - 1]).Magnitude < d do
		acc += (points[i] - points[i - 1]).Magnitude
		i += 1
	end
	local a, b = points[i - 1], points[i]
	local u = (b - a).Unit
	return a + u * (d - acc), u
end

function ArtLane.length(points: { Vector3 }): number
	local total = 0
	for i = 2, #points do
		total += (points[i] - points[i - 1]).Magnitude
	end
	return total
end

-- The direction of the lane segment nearest `pos` (XZ).
function ArtLane.dirAt(points: { Vector3 }, pos: Vector3): Vector3
	local best, dir = math.huge, Vector3.xAxis
	local p = V(pos.X, 0, pos.Z)
	for i = 2, #points do
		local a, b = V(points[i - 1].X, 0, points[i - 1].Z), V(points[i].X, 0, points[i].Z)
		local ab = b - a
		local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
		local dist = (a + ab * t - p).Magnitude
		if dist < best then
			best, dir = dist, ab.Unit
		end
	end
	return dir
end

-- TEMPORARY lane surface until the walkway and flagstone are laid on the road strips
-- (world-pass-spec 2.9): one Part per run of waypoints that stays within 12 degrees.
function ArtLane.strip(parent: Instance, points: { Vector3 }, top: number, width: number, color: Color3, material: Enum.Material, collide: boolean)
	local i, n = 1, 0
	local overlap = if #points < 20 then width else 1.6 -- square corners need a full width
	while i < #points do
		local from = points[i]
		local first = (points[i + 1] - from).Unit
		local j = i + 1
		while j < #points and (points[j + 1] - points[j]).Unit:Dot(first) > math.cos(math.rad(12)) do
			j += 1
		end
		local to = points[j]
		n += 1
		local y = top - 0.15 + (n % 2) * 0.004 -- overlapping ends never share a face
		local mid = (from + to) / 2
		part(parent, V(width, 0.3, (to - from).Magnitude + overlap), CFrame.lookAt(V(mid.X, y, mid.Z), V(to.X, y, to.Z)), color, material, { name = "Lane", collide = collide, shadow = false })
		i = j
	end
end

-- Marks a Model or Part for the world motion runner (world-pass-spec 3.1).
function ArtLane.ambient(inst: Instance, kind: string)
	inst:SetAttribute("Kind", kind)
	CollectionService:AddTag(inst, "Ambient")
end

return ArtLane
