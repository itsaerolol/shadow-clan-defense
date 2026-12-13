-- The road glyph (clan-map-spec 6.1): an arena's real road, thinned and fitted into a box, drawn
-- with rotated frames. A bar across the road at each gate, a red diamond at the shrine, an ink dot
-- at each portal. The same picture is used on the map node, the curtain and the pre-battle screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maps = require(ReplicatedStorage.Shared.Maps)
local Road = require(ReplicatedStorage.Shared.Road)

local Glyph = {}
Glyph.SEGMENTS = 24

local SEAL = Color3.fromRGB(214, 48, 38)
local INK = Color3.fromRGB(36, 34, 40)

export type Fit = {
	lanes: { { id: string, points: { Vector2 } } },
	gates: { { at: Vector2, angle: number } },
	portals: { Vector2 },
	shrine: Vector2,
	scale: number,
}

local fits: { [string]: Fit } = {}

-- The arena's lanes in a `box` x `box` square: x is world X, y is world Z, aspect kept.
function Glyph.fit(arena: string, box: number): Fit
	local key = `{arena}:{box}`
	if fits[key] then
		return fits[key]
	end
	local data = Maps.data(arena)
	local raw, lanes, totals = {}, {}, {}
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	for _, lane in Maps.lanes(data) do
		local l = lane :: any
		local total = l.total or Maps.length(l.points)
		local points = {}
		for i = 0, Glyph.SEGMENTS do
			local p = Road.pose(l, total * i / Glyph.SEGMENTS)
			table.insert(points, p)
			minX, maxX = math.min(minX, p.X), math.max(maxX, p.X)
			minZ, maxZ = math.min(minZ, p.Z), math.max(maxZ, p.Z)
		end
		table.insert(raw, { id = l.id, points = points })
		lanes[l.id], totals[l.id] = l, total
	end
	local w, h = maxX - minX, maxZ - minZ
	local scale = box / math.max(w, h, 1)
	local offX, offY = (box - w * scale) / 2, (box - h * scale) / 2
	local function to(p: Vector3): Vector2
		return Vector2.new(offX + (p.X - minX) * scale, offY + (p.Z - minZ) * scale)
	end
	local out: Fit = { lanes = {}, gates = {}, portals = {}, shrine = Vector2.zero, scale = scale }
	for _, r in raw do
		local points = {}
		for i, p in r.points do
			points[i] = to(p)
		end
		table.insert(out.lanes, { id = r.id, points = points })
		table.insert(out.portals, points[1])
		out.shrine = points[#points]
	end
	local first = out.lanes[1].id
	for _, gate in data.gates do
		local id = if gate.lane and lanes[gate.lane] then gate.lane else first
		local a, b = to(Road.pose(lanes[id], gate.d - 1)), to(Road.pose(lanes[id], math.min(totals[id], gate.d + 1)))
		table.insert(out.gates, { at = a:Lerp(b, 0.5), angle = math.deg(math.atan2(b.Y - a.Y, b.X - a.X)) })
	end
	fits[key] = out
	return out
end

local function frame(parent: Instance, name: string, at: Vector2, w: number, h: number, rot: number, color: Color3, round: boolean)
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(at.X, at.Y)
	f.Size = UDim2.fromOffset(w, h)
	f.Rotation = rot
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = f
	end
	f.Parent = parent
	return f
end

local templates: { [string]: Frame } = {}

-- A glyph `box` du square with a `stroke` du road. Built once per arena and size, then cloned.
function Glyph.draw(parent: Instance, arena: string, box: number, stroke: number, color: Color3): Frame
	local key = `{arena}:{box}:{stroke}`
	local t = templates[key]
	if not t then
		t = Instance.new("Frame")
		t.Name = "Glyph"
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromOffset(box, box)
		local fit = Glyph.fit(arena, box)
		for _, lane in fit.lanes do
			for i = 1, #lane.points - 1 do
				local a, b = lane.points[i], lane.points[i + 1]
				local d = b - a
				frame(t, "Road", a:Lerp(b, 0.5), d.Magnitude + stroke, stroke, math.deg(math.atan2(d.Y, d.X)), INK, true)
			end
		end
		for _, gate in fit.gates do
			frame(t, "Gate", gate.at, stroke * 3, math.max(1.5, stroke * 0.7), gate.angle + 90, INK, false)
		end
		for _, at in fit.portals do
			frame(t, "Portal", at, stroke * 2.2, stroke * 2.2, 0, INK, true)
		end
		frame(t, "Shrine", fit.shrine, stroke * 2.6, stroke * 2.6, 45, SEAL, false)
		templates[key] = t
	end
	local g = t:Clone()
	Glyph.tint(g, color)
	g.Parent = parent
	return g
end

-- The road and gate bars take `color`; the portal and shrine keep theirs.
function Glyph.tint(glyph: Instance, color: Color3)
	for _, f in glyph:GetChildren() do
		if f:IsA("Frame") and (f.Name == "Road" or f.Name == "Gate") then
			f.BackgroundColor3 = color
		end
	end
end

-- T32, run on the client: `require(Glyph).selfTest()`. Lines of PASS or FAIL.
function Glyph.selfTest(): { string }
	local out = {}
	for _, map in Maps.list do
		for _, box in { 60, 34 } do
			local fit = Glyph.fit(map.id, box)
			local inside, most = true, 0
			local w, h = 0, 0
			local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
			for _, lane in fit.lanes do
				most = math.max(most, #lane.points - 1)
				for _, p in lane.points do
					inside = inside and p.X >= -0.01 and p.Y >= -0.01 and p.X <= box + 0.01 and p.Y <= box + 0.01
					minX, maxX, minY, maxY = math.min(minX, p.X), math.max(maxX, p.X), math.min(minY, p.Y), math.max(maxY, p.Y)
				end
			end
			w, h = (maxX - minX) / fit.scale, (maxY - minY) / fit.scale
			local rawMinX, rawMaxX, rawMinZ, rawMaxZ = math.huge, -math.huge, math.huge, -math.huge
			local data = Maps.data(map.id)
			for _, lane in Maps.lanes(data) do
				local l = lane :: any
				local total = l.total or Maps.length(l.points)
				for i = 0, Glyph.SEGMENTS do
					local p = Road.pose(l, total * i / Glyph.SEGMENTS)
					rawMinX, rawMaxX, rawMinZ, rawMaxZ = math.min(rawMinX, p.X), math.max(rawMaxX, p.X), math.min(rawMinZ, p.Z), math.max(rawMaxZ, p.Z)
				end
			end
			local aspect = math.abs((w / h) / ((rawMaxX - rawMinX) / (rawMaxZ - rawMinZ)) - 1) < 0.01
			local shared = true
			if #fit.lanes == 2 then
				local a, b = fit.lanes[1].points, fit.lanes[2].points
				shared = (a[#a] - b[#b]).Magnitude < 0.5 and (a[#a - 5] - b[#b - 5]).Magnitude < 0.5
			end
			local lanesOk = map.id ~= "ember_pass" or #fit.lanes == 2
			table.insert(out, `{if inside and most <= 24 and aspect and shared and lanesOk then "PASS" else "FAIL"} glyph/T32 {map.id} {box}: inside {inside}, segments {most}, aspect {aspect}, lanes {#fit.lanes}, shared tail {shared}`)
		end
	end
	return out
end

return Glyph
