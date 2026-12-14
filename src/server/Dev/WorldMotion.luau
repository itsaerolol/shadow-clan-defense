-- World motion and tree checks (world-pass 5: WT1).
--   D:Invoke("run", "wt1data")   -- pure: every tree variant, its counts, shapes and motion rows
--   D:Invoke("run", "wt1map")    -- the map in play's Art folder: no round trees, landmarks
--   D:Invoke("trees")            -- the trees of the map in play, by variant
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Checks = require(script.Parent.Checks)
local Maps = require(ReplicatedStorage.Shared.Maps)
local Motion = require(ReplicatedStorage.Shared.Motion)
local Trees = require(ReplicatedStorage.Shared.Trees)

local line = Checks.line
local api, checks = {}, {}

function checks.wt1data()
	local out, bad, rows = {}, {}, {}
	for mapId, variants in Trees.maps do
		for name, v in variants do
			local where = `{mapId}/{name}`
			if #v.pieces ~= Trees.counts[mapId][name] then
				table.insert(bad, `{where}: {#v.pieces} parts, want {Trees.counts[mapId][name]}`)
			end
			for _, p in v.pieces do
				if p.kind ~= "Part" and p.kind ~= "Wedge" and p.kind ~= "CornerWedge" and not (p.kind == "Leaf" and Trees.shapes[p.leaf]) then
					table.insert(bad, `{where}: a {p.kind}`)
				end
				if not Trees.palette[mapId][p.colour] then
					table.insert(bad, `{where}: no colour {p.colour}`)
				end
			end
			for gname, g in v.groups do
				if not Motion.kinds[g.kind] then
					table.insert(bad, `{where}/{gname}: no motion row {g.kind}`)
				end
				if g.parent and not v.groups[g.parent] then
					table.insert(bad, `{where}/{gname}: no parent {g.parent}`)
				end
			end
			table.insert(rows, `{where} {#v.pieces}`)
		end
	end
	table.sort(rows)
	table.insert(out, line(#bad == 0, "wt1/data", if #bad == 0 then table.concat(rows, ", ") else table.concat(bad, "; ")))
	return out
end

-- The trees standing in the map in play.
local function standing(): { Model }
	local folder = workspace:FindFirstChild("Match")
	local art = folder and folder:FindFirstChild("Art")
	local out = {}
	for _, d in if art then art:GetDescendants() else {} do
		if d:IsA("Model") and d:GetAttribute("Tree") then
			table.insert(out, d)
		end
	end
	return out
end

local function laneDistance(data: any, pos: Vector3): number
	local best = math.huge
	for _, lane in Maps.lanes(data) do
		for i = 2, #lane.points do
			local a, b = lane.points[i - 1], lane.points[i]
			local ax, az, dx, dz = a.X, a.Z, b.X - a.X, b.Z - a.Z
			local t = math.clamp(((pos.X - ax) * dx + (pos.Z - az) * dz) / math.max(dx * dx + dz * dz, 1e-6), 0, 1)
			best = math.min(best, math.sqrt((pos.X - ax - dx * t) ^ 2 + (pos.Z - az - dz * t) ^ 2))
		end
	end
	return best
end

function api.trees()
	local n: { [string]: number } = {}
	local parts = 0
	for _, tree in standing() do
		local name = tree:GetAttribute("Tree") :: string
		n[name] = (n[name] or 0) + 1
		for _, d in tree:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
			end
		end
	end
	return { variants = n, parts = parts }
end

-- WT1 on the map in play: no Ball and no Cylinder in a tree, part counts as 4.2, the landmarks,
-- and no landmark within 10 studs of a lane (the Knot Pine, inside the loop, excepted).
function checks.wt1map()
	local mapId = workspace:GetAttribute("MapId") :: string
	local data = Maps.data(mapId)
	local bad, landmarks, total, parts = {}, {}, 0, 0
	for _, tree in standing() do
		local name = tree:GetAttribute("Tree") :: string
		total += 1
		local n = 0
		local low: BasePart? = nil
		for _, d in tree:GetDescendants() do
			if d:IsA("BasePart") then
				if not d:GetAttribute("Extra") then
					n += 1
				end
				if d:IsA("Part") and (d.Shape == Enum.PartType.Ball or d.Shape == Enum.PartType.Cylinder) then
					table.insert(bad, `{name}: a {d.Shape.Name}`)
				end
				if d.Name == "Trunk" and (not low or d.Position.Y < low.Position.Y) then
					low = d
				end
			end
		end
		parts += n
		local want = Trees.counts[mapId] and Trees.counts[mapId][name]
		if want ~= n then
			table.insert(bad, `{name}: {n} parts, want {tostring(want)}`)
		end
		if Trees.get(mapId, name).landmark and low then
			local d = laneDistance(data, low.Position)
			table.insert(landmarks, `{name} at ({math.floor(low.Position.X + 0.5)}, {math.floor(low.Position.Z + 0.5)}) {string.format("%.1f", d)} from the lane`)
		end
	end
	local wantLandmarks = ({ crow_pine_pass = 3, bamboo_marsh = 2, ember_pass = 3 })[mapId]
	return {
		line(#bad == 0 and total > 0, "wt1/trees", if #bad == 0 then `{total} trees, {parts} parts, none round` else table.concat(bad, "; ")),
		line(#landmarks == wantLandmarks, "wt1/landmarks", `{#landmarks} of {tostring(wantLandmarks)}: {table.concat(landmarks, "; ")}`),
	}
end

return { api = api, checks = checks, order = { "wt1data", "wt1map" } }
