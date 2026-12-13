-- The road (world-pass-spec 2.9): curved strips on an edge band, kerb stones, and chevrons that
-- follow the curve. Built from the lanes' pieces, so a road two lanes share is laid once.
-- `lanes` = { { id, points, step, total, segs } }, as `Maps.data(id).lanes` or `Map.build` give.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Road = require(ReplicatedStorage.Shared.Road)
local Common = require(script.Parent.Common)
local part = Common.part

local R = Config.ROAD
local M = Enum.Material
local rad = math.rad
local V = Vector3.new

local TOP, BAND_TOP = 0.12, 0.06 -- studs above the ground
local ENDS, END_STUDS, TAIL = 10, 8, 2 -- wider mouths, and the last strip runs on into the yard
local OWN = 14 -- studs of road either way that count as the same pass

export type Style = {
	color: Color3,
	material: Enum.Material,
	width: number?, -- default Config.ROAD.width
	ends: number?, -- width of the first and last 8 studs (default 10)
	thickness: number?, -- default 0.3
	collide: boolean?,
	edge: { color: Color3, material: Enum.Material }?, -- the band under the strips; nil: none
	kerbs: { color: Color3, rock: Color3 }?, -- nil: none
}

local Roads = {}

local function flatDistance(p: Vector3, a: Vector3, b: Vector3): (number, number)
	local ex, ez = b.X - a.X, b.Z - a.Z
	local len2 = ex * ex + ez * ez
	local t = if len2 > 0 then math.clamp(((p.X - a.X) * ex + (p.Z - a.Z) * ez) / len2, 0, 1) else 0
	return math.sqrt((p.X - a.X - ex * t) ^ 2 + (p.Z - a.Z - ez * t) ^ 2), t
end

-- The pieces of every lane, a shared one once, in lane order.
local function pieces(lanes: { any }): { { lane: any, seg: any } }
	local out, seen = {}, {}
	for _, lane in lanes do
		for _, s in lane.segs do
			local key = string.format("%.2f %.2f %.3f %.3f %.4f", s.x, s.z, s.th, s.len, s.turn)
			if not seen[key] then
				seen[key] = true
				table.insert(out, { lane = lane, seg = s })
			end
		end
	end
	return out
end

-- Strips of one piece: { a, b (lane d), width, turn (radians per strip) }. A piece splits where the
-- wide mouths end, and an arc into strips of `stripTurnDeg` at most.
local function cut(lane: any, s: any, width: number, ends: number): { any }
	local marks = { s.d }
	for _, d in { END_STUDS, lane.total - END_STUDS } do
		if d > s.d + 0.01 and d < s.d + s.len - 0.01 then
			table.insert(marks, d)
		end
	end
	table.insert(marks, s.d + s.len)
	local out = {}
	for i = 1, #marks - 1 do
		local a, b = marks[i], marks[i + 1]
		local turn = math.abs(s.turn) * (b - a) / s.len
		local n = if turn == 0 then 1 else math.ceil(math.deg(turn) / R.stripTurnDeg - 1e-4)
		local mouth = b <= END_STUDS + 0.01 or a >= lane.total - END_STUDS - 0.01
		for k = 0, n - 1 do
			table.insert(out, { a = a + (b - a) * k / n, b = a + (b - a) * (k + 1) / n, width = if mouth then ends else width, turn = turn / n })
		end
	end
	return out
end

-- Lays the strips, their band and the kerb stones into `f`.
function Roads.lay(f: Instance, lanes: { any }, y: number, style: Style)
	local width = style.width or R.width
	local ends = style.ends or ENDS
	local thick = style.thickness or 0.3
	local laid: { any } = {} -- { pos, d, lane, lift } samples of the strips so far
	local count = 0

	-- A point of an earlier strip is on another pass if it is far along the road, or on another
	-- lane's own road.
	local function otherPass(d: number, lane: any, q: any): boolean
		if math.abs(d - q.d) > OWN then
			return true
		end
		if q.lane == lane then
			return false
		end
		local here = Road.pose(lane, q.d)
		return (here - q.pos).Magnitude > 0.1
	end

	for _, piece in pieces(lanes) do
		local lane = piece.lane
		for _, strip in cut(lane, piece.seg, width, ends) do
			count += 1
			local a, b = strip.a, strip.b
			local p0, dir = Road.pose(lane, a)
			local p1 = Road.pose(lane, b)
			local chord = p1 - p0
			local along = if chord.Magnitude > 0.01 then chord.Unit else dir
			local len = chord.Magnitude + (if strip.turn == 0 then 0.4 else (strip.width + 1) * math.tan(strip.turn / 2))
			local mid = (p0 + p1) / 2
			if b >= lane.total - 0.01 then
				len += TAIL
				mid += along * (TAIL / 2)
			end

			-- A strip over an earlier pass sits crossLift higher than it (2.6).
			local samples = {}
			local lift = 0
			local n = math.max(1, math.ceil(b - a))
			for k = 0, n do
				local d = a + (b - a) * k / n
				local pos = Road.pose(lane, d)
				for _, q in laid do
					if q.lift >= lift and (pos - q.pos).Magnitude < strip.width and otherPass(d, lane, q) then
						lift = q.lift + R.crossLift
					end
				end
				table.insert(samples, { pos = pos, d = d, lane = lane })
			end
			for _, q in samples do
				q.lift = lift
				table.insert(laid, q)
			end

			local up = y + lift + (count % 2) * 0.004 -- neighbours never share a face
			local centre = V(mid.X, 0, mid.Z)
			local function at(top: number, t: number): CFrame
				local c = centre + V(0, up + top - t / 2, 0)
				return CFrame.lookAt(c, c + along)
			end
			part(f, V(strip.width, thick, len), at(TOP, thick), style.color, style.material, { name = "Path", collide = style.collide })
			if style.edge then
				part(f, V(strip.width + 1, 0.3, len + 0.2), at(BAND_TOP, 0.3), style.edge.color, style.edge.material, { name = "PathEdge" })
			end
		end
	end

	local kerbs = style.kerbs
	if not kerbs then
		return
	end
	-- A stone that would lie in the road of another pass is left out (2.6).
	local reach = width / 2 + 0.6
	local function inRoad(pos: Vector3, d: number, lane: any): boolean
		for _, other in lanes do
			local pts = other.points
			for i = 1, #pts - 1 do
				local off, t = flatDistance(pos, pts[i], pts[i + 1])
				if off <= reach then
					local there = (i - 1 + t) * other.step
					local own = math.abs(there - d) <= OWN and (other == lane or (lane.points[i] ~= nil and (lane.points[i] - pts[i]).Magnitude < 0.1))
					if not own then
						return true
					end
				end
			end
		end
		return false
	end
	local rng = Random.new(7)
	local stone = 0
	for _, piece in pieces(lanes) do
		local lane, s = piece.lane, piece.seg
		local first = math.ceil((s.d - R.kerbEvery / 2) / R.kerbEvery)
		for k = first, math.huge do
			local d = R.kerbEvery / 2 + k * R.kerbEvery
			if d >= s.d + s.len then
				break
			end
			local half = if d < END_STUDS or d > lane.total - END_STUDS then ends / 2 else width / 2
			local _, dir = Road.pose(lane, d)
			for _, side in { -1, 1 } do
				local pos = Road.beside(lane, d, side, half + 0.4)
				if inRoad(pos, d, lane) then
					continue
				end
				stone += 1
				local size = if stone % 2 == 0 then V(0.8, 0.35, 1.2) else V(0.7, 0.3, 0.9)
				local c = V(pos.X, y + BAND_TOP + size.Y / 2 - 0.1, pos.Z)
				part(f, size, CFrame.lookAt(c, c + dir) * CFrame.Angles(0, rad(rng:NextNumber(-8, 8)), 0), if stone % 3 == 0 then kerbs.rock else kerbs.color, M.Slate, { name = "Kerb", shadow = false })
			end
		end
	end
end

-- Chevron sets: 3 Neon Vs that follow the curve, at the d values in `sets[lane.id]`. The client
-- pulses them and slides each along the road from its `D` (core/Ambient.client).
function Roads.chevrons(f: Instance, lanes: { any }, sets: { [string]: { number } }, y: number, color: Color3)
	local set = 0
	for _, lane in lanes do
		for _, d in sets[lane.id] or {} do
			set += 1
			for k = 0, 2 do
				local at = d + k * 1.5
				local pos, dir = Road.pose(lane, at)
				local foot = V(pos.X, y + 0.14, pos.Z)
				local look = CFrame.lookAt(foot, foot + dir)
				for _, s in { -1, 1 } do
					local c = part(f, V(0.5, 0.05, 2.6), look * CFrame.Angles(0, rad(35 * s), 0) * CFrame.new(0, 0, 1.1), color, M.Neon, { name = "Chevron", shadow = false })
					c:SetAttribute("Set", set)
					c:SetAttribute("Step", k)
					c:SetAttribute("D", at)
					c:SetAttribute("Lane", lane.id)
				end
			end
		end
	end
end

return Roads
